{
  description = "VibeRadio — Rust/egui internet radio client";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-25.05";
    rust-overlay = {
      url = "github:oxalica/rust-overlay";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, rust-overlay }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs {
        inherit system;
        overlays = [ rust-overlay.overlays.default ];
      };
      # Exactly the toolchain in rust-toolchain.toml (compiler, clippy and
      # rustfmt), independent of which Rust the nixpkgs revision ships.
      rust = pkgs.rust-bin.fromRustupToolchainFile ./rust-toolchain.toml;
      # winit and glow open these with dlopen at runtime, so `cargo run` needs
      # them on the library path to create a window.
      runtimeLibs = with pkgs; [
        libGL
        libxkbcommon
        wayland
        xorg.libX11
        xorg.libXcursor
        xorg.libXrandr
        xorg.libXi
      ];
    in {
      devShells.${system}.default = pkgs.mkShell {
        nativeBuildInputs = [ rust pkgs.pkg-config ];
        buildInputs = [ pkgs.alsa-lib ];
        LD_LIBRARY_PATH = pkgs.lib.makeLibraryPath runtimeLibs;
      };
    };
}
