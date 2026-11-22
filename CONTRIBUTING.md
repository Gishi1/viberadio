# Contributing to VibeRadio

Thanks for taking the time to improve VibeRadio.

## Repository layout

```
src/            application code; src/ui/ holds the egui panels
tests/fixtures/ short audio files used by the decoder and fingerprint tests
assets/         fonts and the in-app help text, embedded at build time
packaging/      desktop entry, icon and the Debian build Dockerfile
flatpak/        Flatpak manifest, AppStream metadata and offline cargo sources
scripts/        every build and packaging entry point (release, AppImage,
                Debian, macOS, Windows, Flatpak sources)
docs/           project website (GitHub Pages) and RELEASE.md
```

## Toolchain

`rust-toolchain.toml` pins the toolchain (Rust 1.86.0 with clippy and
rustfmt), matching `rust-version` in `Cargo.toml` and CI. With rustup it is
selected automatically inside the checkout. With Nix, `nix develop` reads the
same file; `nix-shell` uses the Rust from your nixpkgs channel instead.

On Debian/Ubuntu, also install the system libraries:

```bash
sudo apt install build-essential pkg-config libasound2-dev \
  libxkbcommon-dev libwayland-dev libx11-dev libgl1-mesa-dev
```

## Build, test and lint

```bash
cargo build
cargo test
cargo fmt --all -- --check
cargo clippy --all-targets -- -D warnings
```

CI runs all four and fails on any formatting difference or clippy warning.
The default suite is offline. Tests that need outbound network are marked
`#[ignore]`; run them explicitly with `cargo test -- --ignored`.

## Pull requests

- Keep a change focused and explain the reason in the commit subject.
- Add or update tests for behaviour changes.
- Do not commit recordings, databases, API keys or generated Flatpak sources
  unless the dependency set changed.
- Run the test, format and clippy commands above before opening the pull
  request.

## Reporting bugs

Include the VibeRadio version, the station URL if it is relevant, and the
relevant log lines. The log (`viberadio.log`), any crash record
(`viberadio-crash.log`), the database and the recordings live in
`~/.local/share/VibeRadio/` (or the folder set by `VIBERADIO_DATA_DIR`).
