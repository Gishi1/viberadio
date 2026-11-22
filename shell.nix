# Quick development shell from the system nixpkgs channel, for machines
# without flakes. `nix develop` (flake.nix) pins the exact toolchain from
# rust-toolchain.toml; this shell uses whatever Rust the channel ships.
{ pkgs ? import <nixpkgs> {} }:

pkgs.mkShell {
  nativeBuildInputs = with pkgs; [ pkg-config rustc cargo clippy rustfmt ];
  buildInputs = with pkgs; [ alsa-lib ];
  # winit and glow open these with dlopen at runtime, so `cargo run` needs them
  # on the library path to create a window.
  LD_LIBRARY_PATH = with pkgs; lib.makeLibraryPath [
    libGL
    libxkbcommon
    wayland
    xorg.libX11
    xorg.libXcursor
    xorg.libXrandr
    xorg.libXi
  ];
}
