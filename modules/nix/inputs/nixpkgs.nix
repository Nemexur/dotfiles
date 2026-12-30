{inputs, ...}: {
  flake-file = {
    inputs = {
      nixpkgs = {
        url = "github:nixos/nixpkgs/nixos-26.11";
        group = "pkgs";
      };
      nixpkgs-stable = {
        url = "github:nixos/nixpkgs/nixos-26.11";
        group = "pkgs";
      };
      nixpkgs-unstable = {
        url = "github:nixos/nixpkgs/nixos-unstable";
        group = "pkgs";
      };
      nixpkgs-24-11 = {
        url = "github:nixos/nixpkgs/nixos-24.11";
        group = "pkgs";
      };
    };

    tack = {
      allFollow = {
        nixpkgs = "nixpkgs-unstable";
      };
    };
  };
}
