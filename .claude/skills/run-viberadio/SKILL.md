---
name: run-viberadio
description: Run, launch, start, screenshot or live-check the VibeRadio egui desktop app headlessly (Xvfb + Mesa software GL) and drive it with clicks, keys, scrolling and typing. Use to verify GUI changes, reproduce UI bugs, or look at the app against a copy of the user's library without touching their real data or desktop.
---

# Run VibeRadio

VibeRadio is a Rust/egui desktop app. Agents drive it with
`.claude/skills/run-viberadio/driver.sh`. The driver runs the debug build on
a private Xvfb display (`:77`) with Mesa software rendering, sends input
with `xdotool` and saves screenshots with ImageMagick. Paths here are
relative to the repository root. Run every command from there.

## Prerequisites

This is a NixOS machine with flakes enabled. Nothing is installed
globally: the driver fetches Xvfb, xdotool and ImageMagick with
`nix shell`, Mesa from the nixpkgs pinned in `flake.lock`, and builds inside
`nix develop`. The first `start` downloads these packages, so it is slow.

## Run (agent path)

```bash
D=.claude/skills/run-viberadio/driver.sh
$D prepare            # copy ~/.local/share/VibeRadio/viberadio.db into /tmp/viberadio-run/data
$D start              # cargo build, start Xvfb :77 and the app; waits for the window
$D shot 01-start      # -> /tmp/viberadio-run/shots/01-start.png  (Read it to look)
$D click 330 459      # select a row (screen = window coordinates, see Gotchas)
$D move 1300 850      # park the pointer outside the window before a clean shot
$D key Down Down Down # xdotool key names: Return End Prior Next Escape slash m ctrl+r
$D scroll 100 600 down 20
$D key slash && $D type "jazz"   # focus search and type
$D rclick 330 203     # station context menu
$D sql "SELECT key, value FROM settings WHERE key LIKE 'ui_%'"
$D log 20             # tail /tmp/viberadio-run/app.log
$D stop
```

- `prepare --empty` starts with no stations and shows the "No stations yet"
  screen.
- `prepare` makes the copy safe to run. It unwatches every station,
  disables every schedule and points `recording_dir` into the run folder, so
  nothing streams or records in the background. It also clears the saved
  theme, sort and window size so the run starts from defaults.
- `prepare` replaces the run folder's data. A `stop` followed by `start`
  keeps it, so settings saved during the run (theme, sort) survive the
  restart. Use that to test persistence.
- Set `RUN_DIR=/some/dir` to use another folder.
- The window is 1200×800 at the top-left of the 1400×900 screen. Useful
  spots in that layout: the sidebar is at x 0–200, the table rows start at
  y≈138 and are 32 px tall, the column headers are at y≈102 (Bitrate at
  x≈730), the player-bar speaker is at ≈(1073, 742) and the theme toggle at
  ≈(175, 22).

## Run (human path)

```bash
nix develop
cargo run
```

On this machine that path only works from a real terminal. From an agent's
sandboxed shell, the window fails with the glutin error listed below.

## Test

```bash
nix develop --command cargo test --locked
nix develop --command cargo clippy --locked --all-targets -- -D warnings
nix develop --command cargo fmt --all -- --check
```

## Gotchas

- **The system GL driver cannot be used.** `flake.nix` pins nixos-25.05,
  but `/run/opengl-driver` holds Mesa from the newer system release, built
  against a newer glibc. Inside `nix develop` it fails to load silently and
  eframe reports `Found no glutin configs`. The driver builds Mesa from the
  `flake.lock` revision and sets `LD_LIBRARY_PATH`, `LIBGL_DRIVERS_PATH` and
  `__EGL_VENDOR_LIBRARY_DIRS` to it.
- **The agent sandbox blocks the user's Wayland/X display**
  (`provided display handle is not supported`). A private Xvfb works.
  `WAYLAND_DISPLAY` is unset so winit picks X11.
- **There is no sound card, so audio goes to a null sink.** `start` gives the
  app a private `HOME` whose `.asoundrc` maps ALSA's default PCM to
  `type null`. Streams then decode and go Live with titles, cover art and
  Now Playing actions, and network access works. Without that file the log
  shows `audio: cannot open the default output device: NoDevice` and every
  play ends in Error.
- **Playing a station:** `$D key slash && $D type "CLUBFLASHH"`, then
  `$D click 330 139 && $D key Return`. Wait about 15 s for the title and
  artwork. Esc clears the search, so do not press it before clicking the
  row.
- **Screenshots for docs:** park the pointer with `$D move 1300 850` first,
  so no hover highlight shows. F11 switches to the display view; without a
  window manager it stays 1200×800 instead of going fullscreen.
- **There is no window manager.** The window sits at (0, 0), so screen
  coordinates equal window coordinates. Without a WM nothing sends
  `WM_DELETE_WINDOW`, so `stop` kills the process and `Drop` never runs.
  Anything saved only on exit, such as the window size, cannot be checked
  this way. Theme and sort are saved as they change, so they can.
- **egui repaints lazily.** `shot` sleeps one second before capturing. If a
  screenshot shows the state from before your input, take it again.
- **xdotool needs the window active** for keys to land. The driver
  activates it before every command.
- Some station names show as □ boxes because Xvfb has no font for that
  script (one Ethiopic or Thai name sorts last by name). That is the
  environment, not a VibeRadio bug.
- The scratch database belongs to this run only. `sql` writes to it, for
  example to reset a station:
  `$D sql "UPDATE stations SET broken=0, failure_count=0 WHERE name LIKE 'WHJE%'"`.

## Troubleshooting

- **`Found no glutin configs … provided display handle is not supported`**
  in `/tmp/viberadio-run/app.log`: the app was started outside the driver,
  or with the system Mesa. Use `$D start`.
- **`the window did not appear`**: read `$D log`. If Xvfb is still running
  from an earlier run, `$D stop` and then `$D start`.
- **`no VibeRadio window; run start first`**: the app exited, often after a
  panic. Check `$D log 50`.
- **`cargo build` fails with `pkg-config command could not be found`**
  (alsa-sys): cargo was run outside `nix develop`. The driver always builds
  inside it.
