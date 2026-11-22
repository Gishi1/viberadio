#!/usr/bin/env bash
# Drive VibeRadio on a private headless X display (Xvfb :77) with Mesa
# software rendering. Never touches the user's real desktop or data folder.
#
#   driver.sh prepare [--empty]   copy the user's library into RUN_DIR (or start empty)
#   driver.sh start               build, start Xvfb and the app (waits for the window)
#   driver.sh shot NAME           screenshot -> $RUN_DIR/shots/NAME.png
#   driver.sh move X Y            move the pointer (park it at 1300 850 before a shot)
#   driver.sh click X Y           left click at window coordinates
#   driver.sh rclick X Y          right click (context menus)
#   driver.sh scroll X Y up|down N
#   driver.sh key KEY...          xdotool key names: Down Return End Prior m ctrl+r
#   driver.sh type TEXT           type into the focused field
#   driver.sh sql "SQL"           run SQL against the scratch database
#   driver.sh log                 tail the app log
#   driver.sh stop                stop the app and Xvfb
#
# Run from the repository root. RUN_DIR defaults to /tmp/viberadio-run.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
RUN_DIR="${RUN_DIR:-/tmp/viberadio-run}"
DISPLAY_NUM=:77
X_TOOLS=(nixpkgs#xorg.xvfb nixpkgs#xdotool nixpkgs#imagemagick)

mkdir -p "$RUN_DIR/shots"

# Run a command with Xvfb/xdotool/imagemagick on PATH.
with_x() { nix shell "${X_TOOLS[@]}" --command "$@"; }

# xdotool against the app window; activates it first so keys land there.
xdo() {
    with_x env DISPLAY="$DISPLAY_NUM" bash -c '
        w=$(xdotool search --name "^VibeRadio$" | head -1)
        [ -n "$w" ] || { echo "no VibeRadio window; run start first" >&2; exit 1; }
        xdotool windowactivate --sync "$w" 2>/dev/null || xdotool windowfocus "$w"
        xdotool "$@"' xdo "$@"
}

# Mesa from the same nixpkgs revision as flake.lock. The system driver in
# /run/opengl-driver is built against a newer glibc and fails to load inside
# the dev shell, which surfaces as "Found no glutin configs".
mesa_path() {
    local rev
    rev=$(python3 -I -c "import json,sys;print(json.load(open(sys.argv[1]))['nodes']['nixpkgs']['locked']['rev'])" "$ROOT/flake.lock")
    nix build --no-link --print-out-paths "github:NixOS/nixpkgs/$rev#mesa"
}

cmd="${1:-}"; shift || true
case "$cmd" in
prepare)
    rm -rf "${RUN_DIR:?}/data"
    mkdir -p "$RUN_DIR/data"
    src="$HOME/.local/share/VibeRadio/viberadio.db"
    if [ "${1:-}" != "--empty" ] && [ -f "$src" ]; then
        cp "$src" "$RUN_DIR/data/viberadio.db"
        # Unwatch stations and disable schedules so nothing streams or records
        # in the background; reset view prefs so the run starts from defaults.
        python3 -I - "$RUN_DIR/data/viberadio.db" "$RUN_DIR/data/recordings" <<'EOF'
import sqlite3, sys
c = sqlite3.connect(sys.argv[1])
c.execute("UPDATE stations SET watched = 0")
c.execute("UPDATE schedules SET enabled = 0")
c.execute("INSERT OR REPLACE INTO settings(key, value) VALUES ('recording_dir', ?)", (sys.argv[2],))
c.execute("DELETE FROM settings WHERE key IN ('ui_theme','ui_sort','ui_sort_ascending','window_size')")
c.commit()
print("scratch library:", c.execute("SELECT COUNT(*) FROM stations").fetchone()[0], "stations")
EOF
    else
        echo "scratch library: empty"
    fi
    ;;
start)
    [ -d "$RUN_DIR/data" ] || "$0" prepare
    mesa=$(mesa_path)
    # No sound card or PulseAudio socket here: route ALSA's default device to
    # a null sink so streams decode and reach Live. The app gets a private
    # HOME for that .asoundrc only.
    mkdir -p "$RUN_DIR/home"
    printf 'pcm.!default { type null }\nctl.!default { type hw card 0 }\n' >"$RUN_DIR/home/.asoundrc"
    (cd "$ROOT" && nix develop --command cargo build 2>&1 | tail -1)
    with_x bash -c "Xvfb $DISPLAY_NUM -screen 0 1400x900x24 >'$RUN_DIR/xvfb.log' 2>&1 & echo \$! >'$RUN_DIR/xvfb.pid'"
    sleep 1
    # The dev shell supplies alsa and the winit runtime libraries; Mesa and
    # the EGL vendor file come from the pinned nixpkgs.
    (cd "$ROOT" && nix develop --command bash -c "
        export DISPLAY=$DISPLAY_NUM
        unset WAYLAND_DISPLAY
        export LIBGL_ALWAYS_SOFTWARE=1
        export __EGL_VENDOR_LIBRARY_DIRS=$mesa/share/glvnd/egl_vendor.d
        export LIBGL_DRIVERS_PATH=$mesa/lib/dri
        export LD_LIBRARY_PATH=$mesa/lib:\$LD_LIBRARY_PATH
        export VIBERADIO_DATA_DIR='$RUN_DIR/data'
        HOME='$RUN_DIR/home' ./target/debug/viberadio >'$RUN_DIR/app.log' 2>&1 &
        echo \$! >'$RUN_DIR/app.pid'")
    for _ in $(seq 1 30); do
        if with_x env DISPLAY="$DISPLAY_NUM" xdotool search --name '^VibeRadio$' >/dev/null 2>&1; then
            sleep 2  # first frames with a large library
            echo "VibeRadio is up on $DISPLAY_NUM (log: $RUN_DIR/app.log)"
            exit 0
        fi
        sleep 1
    done
    echo "the window did not appear; last log lines:" >&2
    tail -5 "$RUN_DIR/app.log" >&2
    exit 1
    ;;
shot)
    name="${1:?shot NAME}"
    sleep 1  # let egui repaint after the last input
    with_x env DISPLAY="$DISPLAY_NUM" import -window root "$RUN_DIR/shots/$name.png"
    echo "$RUN_DIR/shots/$name.png"
    ;;
move) xdo mousemove "${1:?X}" "${2:?Y}" ;;
click) xdo mousemove "${1:?X}" "${2:?Y}" click 1 ;;
rclick) xdo mousemove "${1:?X}" "${2:?Y}" click 3 ;;
scroll)
    button=4; [ "${3:?up|down}" = down ] && button=5
    args=(mousemove "${1:?X}" "${2:?Y}")
    for _ in $(seq 1 "${4:-5}"); do args+=(click "$button"); done
    xdo "${args[@]}"
    ;;
key) xdo key "$@" ;;
type) xdo type --delay 30 "${1:?TEXT}" ;;
sql)
    python3 -I - "$RUN_DIR/data/viberadio.db" "${1:?SQL}" <<'EOF'
import sqlite3, sys
c = sqlite3.connect(sys.argv[1])
for row in c.execute(sys.argv[2]):
    print(row)
c.commit()
EOF
    ;;
log) tail -n "${1:-20}" "$RUN_DIR/app.log" ;;
stop)
    for pid in app xvfb; do
        [ -f "$RUN_DIR/$pid.pid" ] && kill "$(cat "$RUN_DIR/$pid.pid")" 2>/dev/null || true
        rm -f "$RUN_DIR/$pid.pid"
    done
    echo stopped
    ;;
*)
    sed -n '2,18p' "$0"
    exit 1
    ;;
esac
