{
  lib,
  config,
  ...
}: {
  options.flake.configurations = {
    nixos = lib.mkOption {
      type = lib.types.attrs;
      default = {};
    };
    darwin = lib.mkOption {
      type = lib.types.attrs;
      default = {};
    };
    homeManager = lib.mkOption {
      type = lib.types.attrs;
      default = {};
    };
  };

  config.flake = {
    nixosConfigurations = config.flake.configurations.nixos;
    darwinConfigurations = config.flake.configurations.darwin;
    homeConfigurations = config.flake.configurations.homeManager;

    checks =
      {
        nixos = config.flake.nixosConfigurations or {};
        darwin = config.flake.darwinConfigurations or {};
      }
      |> lib.mapAttrsToList (
        kind: configurations:
          lib.mapAttrsToList (
            name: host: {
              ${host.config.nixpkgs.hostPlatform.system} = {
                "configurations:${kind}:${name}" = host.config.system.build.toplevel;
              };
            }
          )
          configurations
      )
      |> lib.concatLists
      |> lib.mkMerge;
  };
}
