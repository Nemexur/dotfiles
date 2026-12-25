{
  flake.modules.homeManager.shell-secrets = {
    lib,
    config,
    ...
  }: {
    age.secrets.home-envs.rekeyFile = ./home-envs.age;

    programs.zsh.initContent = lib.mkOrder 1100 ''
      if [ -f ${config.age.secrets.home-envs.path} ]; then
        source ${config.age.secrets.home-envs.path}
      fi
    '';
    programs.nushell.extraConfig = lib.mkOrder 1100 ''
      load-env (load-env-file ($agenix_dir | path join "home-envs"))
    '';
  };
}
