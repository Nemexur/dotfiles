{inputs, ...}: let
  home-manager-config.home-manager = {
    verbose = true;
    useGlobalPkgs = true;
    useUserPackages = true;
    backupFileExtension = "home-manager.backup";
  };
in {
  flake-file = {
    inputs = {
      home-manager = {
        url = "github:nix-community/home-manager/release-26.11";
        inputs.nixpkgs.follows = "nixpkgs";
      };
    };

    tack = {
      allFollow = {
        home-manager = "home-manager";
      };
    };
  };

  imports = [
    inputs.home-manager.flakeModules.home-manager
  ];

  flake.modules.nixos.home-manager = {
    imports = [
      inputs.home-manager.nixosModules.home-manager
      home-manager-config
    ];
  };
  flake.modules.darwin.home-manager = {
    imports = [
      inputs.home-manager.darwinModules.home-manager
      home-manager-config
    ];
  };
}
