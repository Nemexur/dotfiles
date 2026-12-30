{inputs, ...}: {
  flake-file = {
    inputs.llm-agents = {
      url = "github:numtide/llm-agents.nix";
    };
  };

  flake.modules.generic.llm-agents = {pkgs, ...}: {
    nixpkgs.overlays = [
      inputs.llm-agents.overlays.shared-nixpkgs
    ];
  };
}
