{inputs, ...}: {
  flake-file = {
    inputs.nix-gaming.url = "github:fufexan/nix-gaming";
    nixConfig = {
      extra-substituters = ["https://nix-gaming.cachix.org"];
      extra-trusted-public-keys = ["nix-gaming.cachix.org-1:nbjlureqMbRAxR1gJ/f3hxemL9svXaZF/Ees8vCUUs4="];
    };
  };

  flake.modules.nixos.gaming = {
    imports = [
      inputs.nix-gaming.nixosModules.pipewireLowLatency
      inputs.nix-gaming.nixosModules.platformOptimizations
    ];
  };
}
