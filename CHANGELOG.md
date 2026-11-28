# Changelog

All notable changes to VibeRadio are recorded here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project uses
[Semantic Versioning](https://semver.org/).

## [Unreleased]

## [0.1.3] - 2026-11-28

### Added
- Keyboard navigation in the station list: Up/Down, PgUp/PgDn, Home/End move
  the selection (the list scrolls to follow), and Enter plays it.
- Mute: click the speaker in the player bar, or press M. Muting does not
  overwrite the station's saved volume. Volume sliders follow the scroll wheel
  and show the level as a percentage.
- The theme, sort column and direction, and window size (including maximised)
  are remembered between runs.
- "Keep running when the window is closed" (Settings > Window): closing the
  window minimises VibeRadio so playback, recordings and watched stations
  continue; quit from the tray menu.
- Copy the current title from the Now playing panel; right-click a recently
  played row to copy it or add it to the wishlist; hover shows the full text.
- The sidebar lists genres largest first, with the top 25 shown until "Show
  all genres" is clicked.
- `flake.nix` exposes the app as `packages.default`, so `nix build` and
  `nix profile add .` install it with its desktop entry and icon. The
  window-system libraries are in the binary's RPATH, so it runs from a
  launcher without a wrapper.

### Fixed
- Wishes set to "record + activate" now record. The coordinator, the
  wishlist-only recorder and the wish verifier only recognised "record", so
  those wishes tuned in but never kept a file.
- AcoustID live identification no longer fails with "expected i64" when a
  recording's length is sent as a float, and AcoustID lengths are read as
  seconds rather than milliseconds, so the identified song length is used for
  the split.
- Station idents in the middle of a song (for example "40.200 Radio Villa A",
  or "1HITS - NUMBER ONE" on 1HITS) no longer split the recording, so the song
  is not cut in two and no "Station - Station" fragment files are created.
- Space no longer only stops when a watched station is running in the
  background; it starts playback when nothing audible is playing.
  Ctrl+Left/Right no longer get stuck on background streams.
- Esc in the display view or the station-info window no longer also clears
  the search field.
- Bitrates reported in bits per second (`128000`) by a directory or a
  stream header are converted to kbps, so those stations no longer top every
  bitrate sort with "128000 kbps".
- A long status or error in the player bar no longer pushes the bitrate pill
  under the transport buttons; the title and pills now share the width the
  controls leave, and the full error shows on hover.
- A missing or busy audio output device no longer counts as a station
  failure, so it cannot mark working stations broken and hide them.
- Provider playlist times with an offset (`06:52:13 +0100`) are shown in local
  time and sorted correctly against live history.
- Artists with a hyphen in their name ("Jay-Z", "a-ha", "Blink-182") are no
  longer split inside the name; titles split on the spaced " - " separator.
  This affects wish matching, recording filenames and history.
- "Split latest recording" names each file after its own song; previously
  every file carried the next song's name and the last two songs were merged.
- HLS streams with raw AAC/MP3 segments no longer fall silent after a stray
  MPEG-TS sync pattern; the layout is detected per segment. M2TS packets no
  longer include the next packet's timestamp bytes.
- Failed AcoustID lookups are retried from the stored fingerprint instead of
  being left unidentified for good.
- Stations with a custom tag format no longer leave stray fragment files when
  a scheduled or wish recording splits.
- A watched station that stays down long enough to exhaust its reconnect
  attempts is watched again once it returns, instead of never.
- Opus decode errors are skipped instead of playing a burst of silence, and
  returning the gain trim to 0 dB no longer clicks.
- HTTPS streams that never answer time out instead of staying in
  Connecting; HLS segment size limits are enforced while downloading.
- Repeating schedules that start weeks ahead show a countdown.
- `icy-br` headers such as `128,128` are read; header-less PLS playlists are
  recognised; the radio-browser import falls back to other mirrors.
- Continuous recordings and untitled tracks are no longer named
  "Station -  -.mp3"; empty template fields drop their separators.
- VibeRadio shows up in the application menu again. The user-level desktop
  entry wrote `TryExec` as a quoted path, which desktops treat as missing, so
  they hid the entry. Packaged installs (Nix, `.deb`) no longer write that
  entry at all, because it masked the package's own entry and pinned a path
  that upgrades remove.

### Changed
- The player bar's main button stops the selected station while it plays, and
  the volume slider has a smaller knob.
- Genres are cleaned of surrounding punctuation and grouped case-insensitively;
  punctuation-only genres such as "#" are no longer listed.
- Sorting by name ignores leading punctuation ("# 100 Greatest" sorts under
  "1"), and stations missing the sorted value sort last in either direction.
- The bitrate column's "kbps" suffix is vertically centred.
- Splitting a recording runs in the background, so the window stays
  responsive for long recordings.
- Every request sends a versioned `VibeRadio/<version>` user agent.
- Ignored titles (jingles, ads) no longer trigger catalog lookups.
- CI formatting and clippy checks are now required.
- `rust-toolchain.toml` pins Rust 1.86.0 with clippy and rustfmt for rustup,
  and `flake.nix` (now on nixos-25.05, with a committed `flake.lock`) reads
  the same file; both Nix shells provide the window system's runtime libraries.
- All build and packaging entry points live in `scripts/`: the Debian scripts
  moved there as `package-deb.sh` and `package-deb-docker.sh` and write to
  `dist/`; the duplicate `packaging/build-appimage.sh` was removed in favour of
  `scripts/package-appimage.sh`.

## [0.1.1] - 2026-11-11

### Fixed
- AcoustID lookups no longer overflow the request line; the compressed
  fingerprint is sent as a POST form.
- Long and multi-byte recording and verified filenames are cut on a character
  boundary so they stay within filesystem limits.
- HLS stations from radio.net and radio-browser are no longer discarded.
- A watched station's background stream shows a "Watching" label instead of a
  stop button that did nothing.
- The AcoustID key is saved when the settings window closes rather than on
  every keystroke.

## [0.1.2] - 2026-11-16

### Added
- Fullscreen media-centre display mode (F11 or the ⛶ button; Esc exits), with
  scaled artwork, transport, volume and recent tracks.
- Station info window with genre, country, city, codec, bitrate, source,
  added and last-played dates, play count, tags, comment, a website link and
  stream URL copy.
- A background coordinator runs schedules and wish captures independently of
  the window, so recordings start and stop while minimised or hidden.
- Per-file recording gap reporting: a file that lost audio is kept, marked
  incomplete and excluded from fingerprinting and the `verified/` tree.
- Editable watch buffer size.

### Changed
- The player bar, sidebar, table and now-playing panel use a shared type and
  spacing scale; rows show a playing dot and a clearer selection bar.
- SQLite runs in WAL mode with `synchronous=NORMAL`; history is pruned to 365
  days at startup.
- The table caches lowercase sort and search keys and no longer rebuilds on
  every ICY title change outside the recently-played filter.

### Fixed
- A stalled output device no longer blocks the network reader or the recorder;
  playback bytes are dropped and the status shows "Audio stalled".
- Scheduled recordings respect the disk-space floor and the recording quality
  filters, and deleting or disabling a schedule stops its running window.
- The "Library actions" footer no longer collides with the player bar.
- The bitrate and REC pills no longer overlap.
- The row-wide stream URL tooltip was removed because it covered the next row.

## [0.1.0] - 2026-11-11

### Added
- Native Rust/egui radio client with a station library, favorites, sessions,
  schedules, mini player, tray icon and MPRIS media keys.
- radio.net and radio-browser import, M3U import/export and manual stations.
- MP3, AAC-LC, FLAC, Vorbis and WAV playback with ICY metadata and artwork.
- Split recording per song, scheduled and live boundaries, background
  record-only streams, disk-space guard and wishlist-only mode.
- Chromaprint fingerprinting, optional AcoustID identification, tagged
  `verified/<artist>/<album>/` copies and duplicate removal.
- Wishlist matching with record/activate rules, watched stations with a rolling
  pre-roll buffer, watch history and JSON import/export.
- Broken-station detection with bulk removal, multi-select and bitrate probing.
- Flatpak manifest, release script, GitHub Actions and GitLab CI packaging.

[0.1.3]: https://github.com/Gishi1/viberadio/releases/tag/v0.1.3
[0.1.2]: https://github.com/Gishi1/viberadio/releases/tag/v0.1.2
[0.1.1]: https://github.com/Gishi1/viberadio/releases/tag/v0.1.1
[0.1.0]: https://github.com/Gishi1/viberadio/releases/tag/v0.1.0
