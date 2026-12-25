{
  flake.modules.homeManager.herdr = {pkgs, ...}: {
    home.packages = with pkgs.llm-agents; [herdr-core herdr-app];

    programs.npm.enable = true;
    programs.herdr = {
      enable = true;
      package = pkgs.llm-agents.herdr;
      mutableSettings = true;
      settings = {
        onboarding = false;
        ui = {
          toast.delivery = "system";
          status_indicators = "symbols";
        };
        keys = {
          prefix = "ctrl+space";
          copy_mode = "prefix+[";
          # Pane layout and management
          split_vertical = "prefix+v";
          split_horizontal = "prefix+s";
          close_pane = "prefix+q";
          zoom = "prefix+z";
        };
      };
    };
  };
}
