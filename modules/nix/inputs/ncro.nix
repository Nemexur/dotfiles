{inputs, ...}: {
  flake-file.inputs = {
    ncro = {
      url = "github:manic-systems/ncro";
    };
  };

  flake.modules.nixos.ncro = {
    imports = [inputs.ncro.nixosModules.ncro];
  };
  flake.modules.darwin.ncro = {
    imports = [inputs.ncro.darwinModules.ncro];
  };
}
