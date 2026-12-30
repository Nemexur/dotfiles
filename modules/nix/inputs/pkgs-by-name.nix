{
  inputs,
  withSystem,
  ...
}: {
  flake-file.inputs = {
    pkgs-by-name-for-flake-parts = {
      url = "github:drupol/pkgs-by-name-for-flake-parts";
      group = "pkgs";
    };
    packages = {
      url = "path:./packages";
      flake = false;
    };
  };

  imports = [
    inputs.pkgs-by-name-for-flake-parts.flakeModule
  ];

  perSystem = {system, ...}: {
    pkgsDirectory = inputs.packages;
  };

  flake = {
    overlays.default = _final: prev: {
      local = withSystem prev.stdenv.hostPlatform.system ({config, ...}: config.packages);
    };
  };

  flake.modules.generic.pkgs-by-name = {pkgs, ...}: {
    nixpkgs.overlays = [
      inputs.self.overlays.default
    ];
  };
}
