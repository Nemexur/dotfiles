{inputs, ...}: let
  devenv = {
    programs.devenv.enable = true;
  };
  fzf = {
    programs.fzf = {
      enable = true;
      tmux.enableShellIntegration = true;
    };
  };
  nh = {config, ...}: {
    programs.nh = {
      enable = true;
      clean = {
        enable = true;
        extraArgs = "--keep-since 7d --keep 5";
      };
      flake = "${config.home.homeDirectory}/.dotfiles";
    };
  };
  starship = {
    programs.starship = {
      enable = true;
      settings = {
        # Get editor completions based on the config schema
        "$schema" = "https://starship.rs/config-schema.json";

        add_newline = true;

        character = {
          success_symbol = "[➜](bold green)";
          error_symbol = "[➜](bold red)";
        };

        battery.disabled = true;
        git_status.disabled = true;
        python.disabled = true;
        aws.disabled = true;
        gcloud.disabled = true;
        kubernetes.disabled = true;
        os.disabled = false;
      };
    };
  };
  tealdeer = {
    programs.tealdeer = {
      enable = true;
      settings.updates.auto_update = true;
    };
  };
  zoxide = {
    programs.zoxide = {
      enable = true;
      options = ["--cmd cd"];
    };
  };
  jujutsu = {
    programs.jujutsu.enable = true;
  };
  nix-index = {
    programs.nix-index.enable = true;
  };
  nix-index-database = {
    programs.nix-index-database.comma.enable = true;
  };
in {
  flake.modules.homeManager = {
    inherit devenv fzf nh starship tealdeer zoxide jujutsu nix-index nix-index-database;

    homePackages = {pkgs, ...}: {
      home.packages = with pkgs.unstable;
        [
          # Tools
          eza
          bat
          gopass
          manix
          trash-cli
          fd
          yazi
          miller
          onefetch
          moreutils
          imagemagick
          go-jsonnet
          python314Packages.ipython
          (lib.hiPrio parallel)
          (ripgrep.override {withPCRE2 = true;})

          # Compression
          zip
          xz
          zstd
          unzipNLS
          p7zip

          # File Transfers
          s5cmd
          rsync
          croc

          # Misc
          ctop
          plantuml
          vault
          ffmpeg
          pre-commit
          ani-cli
          (slidev-cli.overrideAttrs (old: {
            buildPhase =
              builtins.replaceStrings
              ["pnpm run test"]
              ["pnpm run test --exclude '**/node/syntax/integration.test.ts'"]
              old.buildPhase;
          }))
          pkgs.local.opendataloader-pdf

          # GUI Apps
          obsidian
          dbeaver-bin
          winbox4
          pkgs.stable.sioyek
          pkgs.stable.discord
        ]
        ++ lib.optionals pkgs.stdenv.hostPlatform.isLinux [telegram-desktop]
        ++ lib.optionals pkgs.stdenv.hostPlatform.isDarwin [
          # Tools
          m-cli
          numi
          pkgs.brewCasks.stats

          # GUI Apps
          pkgs.stable.terminal-notifier
          pinentry_mac

          # Brew
          pkgs.brewCasks.alfred
          pkgs.brewCasks.neohtop
          pkgs.brewCasks.mac-mouse-fix
          pkgs.brewCasks.telegram
          (pkgs.brewCasks.raindropio.overrideAttrs (o: {
            unpackPhase = let
              volumeName = "Raindrop.io ${o.version}-${pkgs.stdenv.hostPlatform.darwinArch}";
            in ''
              # Since the .dmg is using APFS we can't use undmg.
              # I also tried to use _7zz but it corrupts the .app.
              /usr/bin/hdiutil attach $src
              cp -r "/Volumes/${volumeName}/Raindrop.io.app" .
              /usr/bin/hdiutil detach "/Volumes/${volumeName}"
            '';
            installPhase = ''
              mkdir -p "$out/Applications/${o.sourceRoot}"
              cp -R . "$out/Applications/${o.sourceRoot}"
            '';
          }))
        ];
    };

    tools = {pkgs, ...}: {
      imports =
        [devenv fzf nh starship tealdeer zoxide jujutsu nix-index]
        ++ [inputs.self.modules.homeManager.homePackages];
    };
  };
}
