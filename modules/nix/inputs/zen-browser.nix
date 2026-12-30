{inputs, ...}: {
  flake-file.inputs = {
    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
    };
  };

  flake.modules.homeManager.zen-browser = {
    imports = [
      inputs.zen-browser.homeModules.default
    ];
  };
}
