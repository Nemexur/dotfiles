{inputs, ...}: {
  flake-file.inputs = {
    rex = {
      url = "https://pkgs.superlogical.com/rex/nix/stable.tar.gz";
    };
  };

  flake.modules.homeManager.rex = {
    imports = [
      inputs.rex.homeManagerModules.default
    ];
  };
}
