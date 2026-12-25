{inputs, ...}: {
  flake.modules.darwin.work-macbook = {
    lib,
    pkgs,
    config,
    ...
  }: {
    imports = [
      inputs.self.modules.darwin."a.n.milogradskiy"
    ];

    # Set nu as a default shell: https://wiki.nixos.org/wiki/Nushell
    environment.systemPackages = [pkgs.unstable.nushell];
    programs.bash.interactiveShellInit = ''
      if ! [ "$TERM" = "dumb" ] && [ -z "$BASH_EXECUTION_STRING" ]; then
        exec nu --experimental-options "native-clip,dc-glob"
      fi
    '';
    users.users."a.n.milogradskiy".shell = lib.mkForce pkgs.bashInteractive;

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
