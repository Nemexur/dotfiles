{
  flake.modules.homeManager.qutebrowser = {
    programs.qutebrowser = {
      enable = true;
      searchEngines = {
        "DEFAULT" = "https://search.brave.com/search?q={}";
      };
    };
  };
}
