{
  flake.modules.homeManager.pi-coding-agent = {
    pkgs,
    config,
    ...
  }: let
    configDir = "${config.xdg.configHome}/pi/agent";
  in {
    programs.npm.enable = true;
    programs.pi-coding-agent = {
      inherit configDir;

      enable = true;
      package = pkgs.llm-agents.pi;
      mutableSettings = true;
      settings = {
        "$schema" = "https://pi.dev/schemas/settings.schema.json";
        packages = [
          "npm:@tintinweb/pi-subagents"
          "npm:pi-web-access"
          "npm:pi-observational-memory"
          "npm:@juicesharp/rpiv-ask-user-question"
          "npm:@juicesharp/rpiv-todo"
          "npm:@juicesharp/rpiv-btw"
          "npm:@juicesharp/rpiv-advisor"
          "npm:@gotgenes/pi-permission-system"
          "npm:@narumitw/pi-goal"
          "npm:@dietrichgebert/ponytail"
          "npm:pi-vim-editor"
        ];
        defaultProvider = "openai-codex";
        defaultModel = "gpt-6-luna";
        defaultThinkingLevel = "medium";
        theme = "dark";
        quietStartup = true;
        treeFilterMode = "user-only";
        observational-memory = {
          observeAfterTokens = 10000;
          reflectAfterTokens = 20000;
          compactAfterTokens = 81000;
          observationsPoolMaxTokens = 20000;
          observationsPoolTargetTokens = 10000;
          agentMaxTurns = 16;
          model = {
            provider = "openai-codex";
            id = "gpt-5.6-luna";
            thinking = "low";
          };
          passive = false;
          debugLog = false;
        };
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
      configPath = "${configDir}/extensions/pi-permission-system/config.json";
      jsonFormat = pkgs.formats.json {};
      path = "pi-coding-agent-permission-system.json";
      policy = {
        "$schema" = "https://raw.githubusercontent.com/gotgenes/pi-permission-system/main/schemas/permissions.schema.json";
        debugLog = false;
        permissionReviewLog = true;
        piInfrastructureReadPaths = [];
        permission = {
          "*" = "allow";
          read = "allow";
          write = "ask";
          edit = "ask";
          path = {
            "*" = "allow";
            "*.env" = "deny";
            "*.env.*" = "deny";
          };
          bash = {
            "*" = "ask";
            "rm -rf *" = "deny";
            "sudo *" = "ask";
          };
          mcp.mcp_status = "allow";
          skill."*" = "ask";
          external_directory = "ask";
        };
      };
    in {
      "${configPath}".source = jsonFormat.generate path policy;
    };

    home.sessionVariables = {
      PONYTAIL_HIDE_STATUS = "true";
    };
  };
}
