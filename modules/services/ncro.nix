let
  upstreams = [
    {
      url = "https://cache.nixos.org";
      public_key = "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY=";
    }
    {
      url = "https://nix-community.cachix.org";
      public_key = "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs=";
    }
    {
      url = "https://cache.numtide.com";
      public_key = "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g=";
    }
    {
      url = "https://cache.manic.systems";
      public_key = "ache.manic.systems-1:s6OZanN8Us8vRi0jVivP3qlMn0cYHBjBALKrNe5nH8s=";
    }
    {
      url = "https://nix-gaming.cachix.org";
      public_key = "nix-gaming.cachix.org-1:nbjlureqMbRAxR1gJ/f3hxemL9svXaZF/Ees8vCUUs4=";
    }
    {
      url = "https://noctalia.cachix.org";
      public_key = "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4=";
    }
  ];
  genericPkg = {lib, ...}: {
    services.ncro = {
      enable = true;
      settings = {
        inherit upstreams;
        server.listen = "127.0.0.1:8081";
      };
    };

    nix.settings.substituters = lib.mkForce ["http://localhost:8081"];
  };
in {
  flake.modules.nixos.ncro = genericPkg;
  flake.modules.darwin.ncro = genericPkg;
}
