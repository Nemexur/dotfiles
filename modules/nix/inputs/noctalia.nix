{inputs, ...}: {
  flake-file = {
    inputs = {
      noctalia-shell = {
        url = "github:noctalia-dev/noctalia";
        group = "noctalia";
      };
      noctalia-greeter = {
        url = "github:noctalia-dev/noctalia-greeter";
        group = "noctalia";
      };
    };
  };

  flake.modules.homeManager.noctalia = {
    imports = [
      inputs.noctalia-shell.homeModules.default
    ];
  };
}
