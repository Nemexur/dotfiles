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
  }: {
    imports = [
      inputs.self.modules.darwin."a.n.milogradskiy"
      (self.factory.shell.nushell "a.n.milogradskiy")
    ];

    home-manager.users."a.n.milogradskiy" = {
      imports = with inputs.self.modules.homeManager;
        [
          # Secrets
          agenix
          age-rekey
          work-macbook-secret

          # Browsers
          chromium
          zen-browser

          # Programs
          tools
          localBin
          neovim
          git
          terminal
          tmux
          media
          k8s
          nix-index-database

          # Shell
          carapace
          nu
          shell-secrets
          zsh

          # AI
          ai-tools
          claude-code
          opencode
          pi-coding-agent
          agent-skills
          herdr
          rex

          # Services
          ssh
          cron
          gnupg
          karabiner
        ]
        ++ (with inputs.self.modules.generic; [
          systemConstants
        ])
        ++ [
          {
            homeZenBrowser = {
              enableVaapi = false;
              useWayland = false;
              disableGpuCompositing = false;
            };
          }
        ];
    };
  };
}
