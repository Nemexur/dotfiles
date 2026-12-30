{inputs, ...}: {
  flake-file.inputs = {
    nixpkgs-darwin = {
      url = "github:nixos/nixpkgs/nixos-26.11";
      group = "pkgs";
    };
    nix-darwin = {
      url = "github:LnL7/nix-darwin/nix-darwin-26.11";
      inputs.nixpkgs.follows = "nixpkgs-darwin";
      group = "pkgs";
    };
  };
}
