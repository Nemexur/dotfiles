{
  flake.modules.nixos.ssh = {
    services.openssh = {
      enable = true;
      settings.X11Forwarding = true;
      openFirewall = true;
    };
    programs.ssh.startAgent = true;

    # Add terminfo database of all known terminals to the system profile.
    # https://github.com/NixOS/nixpkgs/blob/nixos-26.05/nixos/modules/config/terminfo.nix
    environment.enableAllTerminfo = true;
  };

  flake.modules.darwin.ssh = {
    services.openssh.enable = true;
  };

  flake.modules.homeManager.ssh = {
    programs.ssh = {
      enable = true;
      enableDefaultConfig = false;

      settings."*" = {
        # Security
        ForwardAgent = false;
        AddKeysToAgent = "1h";
        HashKnownHosts = true;
        StrictHostKeyChecking = "ask";

        # Connection reliability
        ServerAliveInterval = 30;
        ServerAliveCountMax = 3;
        ConnectTimeout = 10;

        # Performance
        Compression = false;
        ControlMaster = "auto";
        ControlPath = "~/.ssh/cm-%C";
        ControlPersist = "10m";
      };
    };
  };
}
