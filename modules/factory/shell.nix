{
  config.flake.factory.shell = {
    bash = username: {
      lib,
      pkgs,
      ...
    }: {
      programs.bash.enable = true;
      environment.shells = lib.mkAfter [pkgs.bashInteractive];
      users.users."${username}".shell = lib.mkForce pkgs.bashInteractive;
    };
    zsh = username: {
      lib,
      pkgs,
      ...
    }: {
      programs.zsh.enable = true;
      environment.shells = lib.mkAfter [pkgs.zsh];
      users.users."${username}".shell = lib.mkForce pkgs.zsh;
    };
    nushell = username: {
      lib,
      pkgs,
      ...
    }: {
      environment.shells = lib.mkAfter [pkgs.unstable.nushell];
      environment.systemPackages = lib.mkAfter [pkgs.unstable.nushell];
      programs.bash.interactiveShellInit = ''
        if ! [ "$TERM" = "dumb" ] && [ -z "$BASH_EXECUTION_STRING" ]; then
          exec nu --experimental-options "native-clip,dc-glob"
        fi
      '';
      users.users."${username}".shell = lib.mkForce pkgs.bashInteractive;
    };
  };
}
