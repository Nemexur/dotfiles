{inputs, ...}: {
  flake-file.inputs = {
    mattpocock-skills = {
      url = "github:mattpocock/skills";
      flake = false;
    };
    gstack = {
      url = "github:garrytan/gstack";
      flake = false;
    };
  };
}
