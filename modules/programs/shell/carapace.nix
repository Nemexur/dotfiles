{
  flake.modules.homeManager.carapace = {pkgs, ...}: {
    programs.carapace = {
      enable = true;
      package = pkgs.unstable.carapace;
      environment.CARAPACE_BRIDGES = "fish,zsh,bash,inshellisense";
      extraPackages = with pkgs; [inshellisense fish];
    };
  };
}
