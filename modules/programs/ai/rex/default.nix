{
  flake.modules.homeManager.rex = {
    pkgs,
    config,
    ...
  }: {
    programs.rex.enable = true;
    services.rex.enable = pkgs.stdenv.hostPlatform.isLinux;

    xdg.configFile = let
      mkSymlink = config.lib.file.mkOutOfStoreSymlink;
      configPath = "${config.home.homeDirectory}/.dotfiles/modules/programs/ai/rex/_conf";
    in {
      "rex".source = mkSymlink configPath;
    };
  };
}
