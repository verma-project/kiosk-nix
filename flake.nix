# SPDX-FileCopyrightText: 2024-2026 The Virtual Electronic Repair Management Assistant Developers
#
# SPDX-License-Identifier: GPL-3.0-only
{
  description = "A very basic flake";

  inputs = {
    nixpkgs.url = "https://flakehub.com/f/NixOS/nixpkgs/*";
    nixpkgs-unstable.url = "github:nixos/nixpkgs?ref=nixos-unstable";
    nixos-hardware.url = "github:nixos/nixos-hardware";
    flake-compat.url = "https://flakehub.com/f/edolstra/flake-compat/1.tar.gz";
    devenv = {
      url = "github:cachix/devenv";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    systems.url = "github:nix-systems/default-linux";
    nix-github-actions.url = "github:nix-community/nix-github-actions";
    treefmt-nix.url = "github:numtide/treefmt-nix";
  };

  nixConfig = {
    substituters = [
      "https://kiosk-nix.cachix.org?priority=10"
      "https://cache.nixos.org?priority=15"
    ];
    trusted-public-keys = [
      "kiosk-nix.cachix.org-1:3PObJTqAZqXFU7Mdo3MfBNbGUWsAUgHksH8rXbPXAcY="
      "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
    ];
  };

  outputs = inputs: let
    inherit (inputs) self;
    treeFmtEachSystem = f:
      inputs.nixpkgs.lib.genAttrs (import inputs.systems) (
        system: f inputs.nixpkgs.legacyPackages.${system}
      );
    treeFmtEval = treeFmtEachSystem (pkgs: inputs.treefmt-nix.lib.evalModule pkgs ./nix/formatter.nix);

    forEachSystem = let
      genPkgs = system: let
        inherit (inputs) nixpkgs;
      in
        import nixpkgs {
          inherit system;
          config = {
            allowUnfree = true;
          };
        };
      systems = let
        inherit (inputs) systems;
      in
        import systems;
      inherit (inputs.nixpkgs.lib) genAttrs;
    in
      f: genAttrs systems (system: f (genPkgs system));
  in {
    packages = forEachSystem (pkgs:
      {
        devenv-up = self.devShells.${pkgs.stdenv.hostPlatform.system}.default.config.procfileScript;
        devenv-test = self.devShells.${pkgs.stdenv.hostPlatform.system}.default.config.test;
      }
      // import ./packages {
        inherit pkgs inputs self;
        inherit (pkgs.stdenv.hostPlatform) system;
      });

    devShells = forEachSystem (pkgs: {
      default = let
        inherit (inputs.devenv.lib) mkShell;
      in
        mkShell {
          inherit inputs pkgs;
          modules = [./devenv.nix];
        };
    });
    githubActions = inputs.nix-github-actions.lib.mkGithubMatrix {
      checks =
        inputs.nixpkgs.lib.genAttrs [
          "x86_64-linux"
          "aarch64-linux"
        ]
        self.checks;
    };
    checks = treeFmtEachSystem (pkgs: {
      formatting = treeFmtEval.${pkgs.stdenv.hostPlatform.system}.config.build.wrapper;
      inherit (self.devShells.${pkgs.stdenv.hostPlatform.system}.default) ci;
    });

    formatter = treeFmtEachSystem (pkgs: treeFmtEval.${pkgs.stdenv.hostPlatform.system}.config.build.wrapper);

    nixosModules = import ./modules {inherit inputs;};

    overlays.default = _: prev: self.packages.${prev.stdenv.hostPlatform.system} or {};
  };
}
