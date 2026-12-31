{
  flake.modules.homeManager.pi-coding-agent = {
    pkgs,
    config,
    ...
  }: let
    configDir = "${config.xdg.configHome}/pi/agent";
  in {
    home.sessionVariables.PONYTAIL_HIDE_STATUS = "true";

    programs.npm.enable = true;
    programs.pi-coding-agent = {
      inherit configDir;

      enable = true;
      package = pkgs.llm-agents.pi;
      mutableSettings = true;
      settings = {
        "$schema" = "https://pi.dev/schemas/settings.schema.json";
        packages = [
          "npm:pi-web-access"
          "npm:billion-context"
          "npm:@tintinweb/pi-subagents"
          "npm:@juicesharp/rpiv-ask-user-question"
          "npm:@juicesharp/rpiv-todo"
          "npm:@juicesharp/rpiv-btw"
          "npm:@juicesharp/rpiv-advisor"
          "npm:@gotgenes/pi-permission-system"
          "npm:@narumitw/pi-goal"
          "npm:@dietrichgebert/ponytail"
          "npm:pi-vim-editor"
        ];
        defaultTools = ["+codemode"];
        defaultProvider = "openai-codex";
        defaultModel = "gpt-6-luna";
        defaultThinkingLevel = "medium";
        theme = "dark";
        quietStartup = true;
        treeFilterMode = "user-only";
        hideThinkingBlock = false;
        notices = {
          cacheMisses = true;
          cacheWarming = true;
          compactionCosts = true;
          reasoningDrops = true;
        };
      };
    };
    home.file = let
      homeDir = config.home.homeDirectory;
      configPath = "${configDir}/extensions/pi-permission-system/config.json";
      jsonFormat = pkgs.formats.json {};
      path = "pi-coding-agent-permission-system.json";
      policy = {
        "$schema" = "https://raw.githubusercontent.com/gotgenes/pi-packages/main/packages/pi-permission-system/schemas/permissions.schema.json";
        permission = {
          "*" = "ask";
          read = "allow";
          write = "allow";
          edit = "allow";
          codemode = "allow";
          todo = "allow";
          path = {
            "*" = "allow";
            "*.agekey" = "deny";
            "*.env" = "deny";
            "*.env.*" = "deny";
          };
          bash = {
            "*" = "allow";
            "bash -c *" = "deny";
            "zsh -c *" = "deny";
            "sh -c *" = "deny";
            "nu -c *" = "deny";
            "rm -rf *" = "deny";
            "parallel *" = "deny";
            "sudo *" = "deny";
          };
          mcp."*" = "allow";
          skill."*" = "allow";
          external_directory_read = {
            "*" = "deny";
            "/nix/store" = "allow";
            "/nix/store/*" = "allow";
            "${homeDir}/.cache" = "allow";
            "${homeDir}/.cache/*" = "allow";
            "${homeDir}/.agents/skills" = "allow";
            "${homeDir}/.agents/skills/*" = "allow";
          };
          external_directory_write = {
            "*" = "deny";
            "${homeDir}/.agents/skills" = "allow";
            "${homeDir}/.agents/skills/*" = "allow";
          };
        };
      };
    in {
      "${configPath}".source = jsonFormat.generate path policy;
    };
  };
}
