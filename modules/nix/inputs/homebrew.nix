{inputs, ...}: {
  flake-file.inputs = {
    brew-nix = {
      url = "github:BatteredBunny/brew-nix";
      inputs = {
        nix-darwin.follows = "nix-darwin";
        brew-api.follows = "brew-api";
        nixpkgs.follows = "nixpkgs";
      };
      group = "brew";
    };
    brew-api = {
      url = "github:BatteredBunny/brew-api";
      flake = false;
      group = "brew";
    };
  };
}
