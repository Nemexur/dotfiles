{
  flake.modules.darwin.work-macbook = {
    age = {
      identityPaths = ["/var/lib/agenix/system.agekey"];
      rekey = {
        hostPubkey = ../../../secrets/work-macbook/system-recipient.pub;
        localStorageDir = ../../../secrets/rekeyed/system/work-macbook;
      };
    };
  };

  flake.modules.homeManager.work-macbook-secret = {
    lib,
    config,
    ...
  }: {
    age = {
      identityPaths = ["${config.home.homeDirectory}/.config/agenix/home.agekey"];
      rekey = {
        hostPubkey = ../../../secrets/work-macbook/home-recipient.pub;
        localStorageDir = ../../../secrets/rekeyed/home/work-macbook;
      };
      secrets.work-envs.rekeyFile = ./work-envs.age;
    };

    programs.zsh.initContent = lib.mkOrder 1100 ''
      if [ -f ${config.age.secrets.work-envs.path} ]; then
        source ${config.age.secrets.work-envs.path}
      fi
    '';
    programs.nushell.extraConfig = lib.mkOrder 1100 ''
      load-env (load-env-file ($agenix_dir | path join "work-envs"))
    '';
  };
}
