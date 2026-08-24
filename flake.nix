{
  description = "Charfreq";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    fenix = {
      url = "github:nix-community/fenix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      nixpkgs,
      fenix,
      ...
    }:
    let
      inherit (nixpkgs) lib;
      inherit (lib.attrsets) genAttrs;
      inherit (lib.strings) readFile;
      inherit (lib) fromTOML;

      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
      ];

      # Single source of truth for the version.
      version = (fromTOML <| readFile ./Cargo.toml).package.version;

      perSystem =
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};

          toolchain = fenix.packages.${system}.stable;
          rustPlatform = pkgs.makeRustPlatform {
            cargo = toolchain.cargo;
            rustc = toolchain.rustc;
          };

          charfreq = rustPlatform.buildRustPackage {
            pname = "charfreq";
            inherit version;

            src = ./.;
            cargoLock.lockFile = ./Cargo.lock;

            meta = {
              description = "Analyse character frequencies in a repository";
              homepage = "https://github.com/plumj-am/charfreq-rs";
              license = lib.licenses.mit;
              mainProgram = "charfreq";
              platforms = systems;
            };
          };
        in
        {
          packages = {
            inherit charfreq;
            default = charfreq;
          };

          devShells.default = pkgs.mkShell {
            buildInputs = [ fenix.packages.${system}.complete.toolchain ];
          };
        };
    in
    {
      packages = genAttrs systems (system: (perSystem system).packages);
      devShells = genAttrs systems (system: (perSystem system).devShells);
    };
}
