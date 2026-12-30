{
  inputs,
  config,
  ...
}: {
  flake-file = {
    inputs = {
      flake-compat = {
        url = "github:nixos/flake-compat";
        group = "core";
      };
      flake-parts = {
        url = "github:hercules-ci/flake-parts";
        group = "core";
      };
      flake-file = {
        url = "github:denful/flake-file";
        group = "core";
      };
      import-tree = {
        url = "github:denful/import-tree";
        group = "core";
      };
      tack = {
        url = "github:manic-systems/tack";
        group = "core";
      };
      systems = {
        url = "github:nix-systems/default";
        group = "core";
      };
    };

    tack = {
      package = pkgs: inputs.tack.packages.${pkgs.stdenv.hostPlatform.system}.default;
      allFollow = {
        flake-compat = "flake-compat";
        flake-parts = "flake-parts";
        systems = "systems";
      };
    };
  };

  imports = [
    inputs.flake-parts.flakeModules.modules
    inputs.flake-file.flakeModules.tack
  ];

  systems = import inputs.systems;

  perSystem = {pkgs, ...}: {
    checks.check-tack = config.flake-file.check-tack pkgs;
    packages.write-tack = config.flake-file.apps.write-tack pkgs;
    packages.write-lock = config.flake-file.apps.write-lock pkgs;
  };
}
