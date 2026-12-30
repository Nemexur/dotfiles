{inputs, ...}: {
  flake-file.inputs = {
    mattpocock-skills = {
      url = "github:mattpocock/skills";
      flake = false;
      group = "skills";
    };
    gstack = {
      url = "github:garrytan/gstack";
      flake = false;
      group = "skills";
    };
  };
}
