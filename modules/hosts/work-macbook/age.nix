{
  flake.modules.darwin.work-macbook = {
    age.rekey = {
      hostPubkey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIENGD3l2lJ369yQ5GGQ5pnHnBq8RulzQlbFGAJMl1zN0";
      localStorageDir = ../../../secrets/rekeyed/work-macbook;
    };
  };

  flake.modules.homeManager.work-macbook-secret = {
    lib,
    config,
    ...
  }: {
    age = {
      identityPaths = ["${config.home.homeDirectory}/.ssh/agenix"];
      rekey = {
        hostPubkey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDad9sqVYn5NAwkAjSfpGmp6n9wie1HaqsshE5yUZIV8";
        localStorageDir = ../../../secrets/rekeyed/home-work-macbook;
      };
      secrets = {
        work-envs.rekeyFile = ./work-envs.age;
        opencode-config.rekeyFile = ./opencode-config.age;
        "pi-agent-work-provider.ts".rekeyFile = ./pi-agent-work-provider.ts.age;
      };
    };

    programs.zsh.initContent = lib.mkOrder 1100 ''
      if [ -f ${config.age.secrets.work-envs.path} ]; then
        source ${config.age.secrets.work-envs.path}
      fi
      if [ -f ${config.age.secrets.opencode-config.path} ]; then
        export OPENCODE_CONFIG="${config.age.secrets.opencode-config.path}"
      fi
      if [ -f ${config.age.secrets."pi-agent-work-provider.ts".path} ]; then
        export PI_WORK_PROVIDER="${config.age.secrets."pi-agent-work-provider.ts".path}"
      fi
    '';
    programs.nushell.extraConfig = lib.mkOrder 1100 ''
      load-env (load-env-file ($agenix_dir | path join "work-envs"))
      let opencode_config = ($agenix_dir | path join "opencode-config")
      if ($opencode_config | path exists) {
        $env.OPENCODE_CONFIG = $opencode_config
      }
      let pi_provider = ($agenix_dir | path join "pi-agent-work-provider.ts")
      if ($pi_provider | path exists) {
        $env.PI_WORK_PROVIDER = $pi_provider
      }
    '';
  };
}
