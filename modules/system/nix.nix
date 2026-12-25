{inputs, ...}: let
  genericPkg = {pkgs, ...}: {
    nixpkgs.overlays = [
      (final: _prev: {
        stable = import inputs.nixpkgs-stable {
          inherit (final) config;
          system = pkgs.stdenv.hostPlatform.system;
        };
        unstable = import inputs.nixpkgs-unstable {
          inherit (final) config;
          system = pkgs.stdenv.hostPlatform.system;
        };
      })
    ];

    # Allow unfree packages
    nixpkgs.config.allowUnfree = true;

    nix.package = pkgs.nix;

    nix.settings = {
      experimental-features = ["nix-command" "flakes"];
      extra-experimental-features = ["pipe-operators"];
      builders-use-substitutes = true;
      trusted-users =
        ["root"]
        ++ (
          if pkgs.stdenv.hostPlatform.isDarwin
          then ["@admin"]
          else ["@wheel"]
        );
    };
  };
in {
  flake.modules.nixos.nix = genericPkg;
  flake.modules.darwin.nix = {
    imports = [genericPkg];

    nixpkgs.overlays = [
      inputs.brew-nix.overlays.default
    ];
  };
}
