{
  flake.modules.homeManager.ai-tools = {pkgs, ...}: {
    home.packages = with pkgs.llm-agents; [
      agent-browser
      amp
      docker-sbx
      dsh
      handy
      openresearch
    ];
  };
}
