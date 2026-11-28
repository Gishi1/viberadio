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
      rustPlatform = pkgs.makeRustPlatform {
        cargo = rust;
        rustc = rust;
      };
      cargoToml = builtins.fromTOML (builtins.readFile ./Cargo.toml);
    in {
      # `nix build` / `nix profile install .` — a release build with the
      # dlopen'd window libraries baked into the binary's RPATH, so it runs
      # from a launcher without a wrapper or LD_LIBRARY_PATH.
      packages.${system}.default = rustPlatform.buildRustPackage {
        pname = "viberadio";
        version = cargoToml.package.version;
        src = pkgs.lib.cleanSource ./.;
        cargoLock.lockFile = ./Cargo.lock;

        nativeBuildInputs = [ pkgs.pkg-config pkgs.patchelf ];
        buildInputs = [ pkgs.alsa-lib ];

        # The test suite runs in the dev shell and CI.
        doCheck = false;

        postInstall = ''
          install -Dm644 packaging/viberadio.desktop \
            $out/share/applications/viberadio.desktop
          install -Dm644 packaging/viberadio.svg \
            $out/share/icons/hicolor/scalable/apps/viberadio.svg
        '';

        postFixup = ''
          patchelf --add-rpath ${pkgs.lib.makeLibraryPath runtimeLibs} \
            $out/bin/viberadio
        '';

        meta = {
          description = cargoToml.package.description or "Internet radio client";
          license = pkgs.lib.licenses.mit;
          mainProgram = "viberadio";
          platforms = [ system ];
        };
      };

      devShells.${system}.default = pkgs.mkShell {
        nativeBuildInputs = [ rust pkgs.pkg-config ];
        buildInputs = [ pkgs.alsa-lib ];
        LD_LIBRARY_PATH = pkgs.lib.makeLibraryPath runtimeLibs;
      };
    };
}
