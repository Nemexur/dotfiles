{
  self,
  inputs,
  ...
}: {
  flake.modules.darwin.work-macbook = {
    lib,
    pkgs,
    config,
    ...
  }: let
    username = "a.n.milogradskiy";
  in {
    imports = [
      inputs.self.modules.darwin."${username}"
      (self.factory.shell.nushell username)
    ];

    home-manager.users."${username}" = {
      imports = let
        generic = with inputs.self.modules.generic; [systemConstants];
        home = with inputs.self.modules.homeManager; [
          # Secrets
          agenix
          age-rekey

          # Host
          work-macbook

          # Browsers
          chromium
          zen-browser

          # Programs
          git
          k8s
          localBin
          media
          neovim
          nix-index-database
          terminal
          tmux
          tools

          # Shell
          carapace
          nu
          shell-secrets
          zsh

          # AI
          agent-skills
          ai-tools
          claude-code
          herdr
          opencode
          pi-coding-agent
          rex

          # Services
          cron
          gnupg
          karabiner
          ssh
        ];
        options = {
          homeZenBrowser = {
            enableVaapi = false;
            useWayland = false;
            disableGpuCompositing = false;
          };
        };
      in
        generic ++ home ++ [options];
    };
  };
}
