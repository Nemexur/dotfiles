{
  flake.modules.homeManager.claude-code = {pkgs, ...}: {
    programs.npm.enable = true;
    programs.claude-code = {
      enable = true;
      package = pkgs.llm-agents.claude-code;
    };
  };
}
