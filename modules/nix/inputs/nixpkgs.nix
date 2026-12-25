{inputs, ...}: {
  flake-file = {
    inputs = {
      nixpkgs.url = "github:nixos/nixpkgs/nixos-26.11";
      nixpkgs-stable.url = "github:nixos/nixpkgs/nixos-26.11";
      nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";
      nixpkgs-24-11.url = "github:nixos/nixpkgs/nixos-24.11";
    };
    nixConfig = {
      extra-substituters = ["https://nix-community.cachix.org"];
      extra-trusted-public-keys = ["nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="];
    };
  };
}
