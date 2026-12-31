{
  self,
  inputs,
  ...
}: {
  flake.modules.nixos.luffy = {
    lib,
    config,
    ...
  }: let
    username = "nemexur";
  in {
    imports = [
      inputs.self.modules.nixos."${username}"
      (self.factory.shell.nushell username)
    ];

    users.users."${username}" = {
      description = config.systemConstants.userFullName;
      extraGroups = ["audio" "networkmanager" "podman"];
    };

    home-manager.users."${username}" = {
      home.sessionVariables = {
        "NIXOS_OZONE_WL" = "1"; # for any ozone-based browser & electron apps to run on wayland
        "ELECTRON_OZONE_PLATFORM_HINT" = "auto"; # enable native Wayland support for most Electron apps
      };

      imports = let
        generic = with inputs.self.modules.generic; [systemConstants];
        home = with inputs.self.modules.homeManager; [
          # Secrets
          agenix
          age-rekey

          # Host
          luffy

          # System
          gaming
          networkmanager

          # Browsers
          chromium
          firefox
          zen-browser
          qutebrowser

          # Programs
          git
          k8s
          localBin
          media
          neovim
          niri
          nix-index-database
          noctalia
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
          hypridle
          kdeconnect
          ssh

          # Settings
          xdg
        ];
        options = {
          homeXDGSettings = {
            terminal = ["com.mitchellh.ghostty.desktop" "kitty.desktop"];
            browser = ["zen-beta.desktop" "firefox.desktop" "google-chrome.desktop"];
            editor = ["nvim.desktop"];
            imageViewer = ["gwenview.desktop"];
            pdfViewer = ["sioyek.desktop"];
            video = ["mpv.desktop" "vlc.desktop"];
            inode = ["yazi.desktop"];
          };
          homeHypridleSettings = {
            lockCmd = "noctalia-shell ipc call lockScreen lock";
          };
        };
      in
        generic ++ home ++ [options];
    };
  };
}
