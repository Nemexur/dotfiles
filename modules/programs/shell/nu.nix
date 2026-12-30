{
  flake.modules.homeManager.nu = {
    lib,
    pkgs,
    config,
    ...
  }: let
    nu-scripts = "${pkgs.unstable.nu_scripts}/share/nu_scripts";
    envVariables = {
      DOTFILES = "${config.home.homeDirectory}/.dotfiles";
      EDITOR = "nvim";
      FZF_DEFAULT_OPTS = "--bind=ctrl-n:down,ctrl-p:up,ctrl-y:accept";
      LANG = "en_US.UTF-8";
      LS_COLORS = "exfxcxdxbxegedabagacad";
      MANPAGER = "nvim +Man!";
      NU_EXPERIMENTAL_OPTIONS = "native-clip,dc-glob";
      SHELL = "${lib.getExe' pkgs.unstable.nushell "nu"}";
    };
    aliases =
      {
        a = "^awk";
        c = "cd";
        cat = "^bat";
        clr = "^clear";
        d = "^docker";
        df = "^duf";
        dig = "^doggo";
        f = "^fd";
        g = "^rg";
        ga = "^git add";
        gc = "^git commit";
        gco = "^git checkout";
        gcp = "^git cherry-pick";
        gdiff = "^git diff";
        gl = "^git prettylog";
        gp = "^git push";
        gs = "^git status";
        gt = "^git tag";
        icat = "^kitty icat --align left";
        jd = "^jj desc";
        jf = "^jj git fetch";
        jn = "^jj new";
        jp = "^jj git push";
        js = "^jj st";
        k = "^kubectl";
        kctx = "^kubectx";
        kns = "^kubens";
        la = "ls -a";
        lgit = "^lazygit";
        ll = "ls -l";
        ns = "^nix-shell -I nixpkgs=channel:nixos-unstable --command 'exec nu'";
        p = "^podman";
        pass = "^gopass";
        rm = "^trash";
        s = "^sed";
        tssh = "^tmux-ssh";
        x = "^eza --icons --color always";
        xa = "^eza --icons --all --color always";
        xl = "^eza --long --color always";
        xla = "^eza --long --all --color always";
        xt = "^eza --icons --tree --color always";
        xta = "^eza --icons --tree --all --color always";
      }
      // (
        if pkgs.stdenv.hostPlatform.isDarwin
        then {
          pbc = "^pbcopy";
          pbp = "^pbpaste";
          pinentry = "^pinentry-mac";
          tnotif = "^terminal-notifier";
        }
        else {
          pbc = "^wl-copy";
          pbp = "^wl-paste";
        }
      );
    sockets = pkgs.writeTextDir "sockets.nu" ''
      export def main [--abbreviate-java-class-paths (-j)] {
        let input = (^lsof +c 0xFFFF -i -n -P)

        let header = (
          $input
          | lines
          | take 1
          | each { str lowercase | str replace --regex ' name$' ' name state' }
        )

        let body = (
          $input
          | lines
          | skip 1
          | each {
              str replace --regex '([^)])$' '$1 (NONE)'
              | str replace --regex ' \((.+)\)$' ' $1'
            }
        )

        [$header]
        | append $body
        | to text
        | detect columns
        | where {|row| ($row.pid? | is-not-empty) }
        | upsert pid { |r| $r.pid | into int }
        | rename --column { name: connection }
        | reject command
        | join (ps -l) pid pid
        | if $abbreviate_java_class_paths {
            upsert classpath { |r| $r.command | java-cmd classpath }
            | upsert command { |r| $r.command | java-cmd abbreviate-classpath }
          } else {
            $in
          }
      }

      export def 'java-cmd classpath' [] {
        str replace --regex '.* -classpath +(.+\.jar) +.*' '$1'
        | split row ':'
      }

      export def 'java-cmd abbreviate-classpath' [] {
        str replace --regex '[^ ]*\.jar' '*.jar'
      }
    '';
  in {
    programs.nushell = {
      enable = true;
      package = pkgs.unstable.nushell;
      environmentVariables = envVariables;
      shellAliases = aliases;
      loadSessionVariables = true;
      settings = {
        show_banner = false;
        highlight_resolved_externals = true;
        edit_mode = "emacs";
        history = {
          file_format = "sqlite";
          sync_on_enter = true;
          isolation = false;
          max_size = 100000;
        };
        completions = {
          quick = true;
          partial = true;
          case_sensitive = false;
          algorithm = "fuzzy";
        };
      };
      completions = ["ani-cli" "croc" "curl" "just" "pre-commit" "rg" "uv"];
      plugins = with pkgs.unstable.nushellPlugins; [formats polars query];
      extraConfig = let
        nuScripts = lib.mkOrder 500 ''
          use ${sockets}/sockets.nu
          use ${nu-scripts}/modules/jc
          use ${nu-scripts}/modules/network/ssh.nu

          source ${./gopass-completions.nu}
        '';
        completionMenu = lib.mkOrder 600 ''
          let carapace_completer = {|place|
            carapace $place.command.0 nushell ...$place.command | from json
          }
          let fish_completer = {|place|
            ${lib.getExe pkgs.fish} --command $"complete '--do-complete=($place.command | str replace --all "'" "\\'" | str join ' ')'"
            | from tsv --flexible --noheaders
            | rename value description
            | update value {|row|
              let value = $row.value
              let need_quote = ['\' ',' '[' ']' '(' ')' ' ' '\t' "'" '"' "`"] | any {$in in $value}
              if ($need_quote and ($value | path exists)) {
                let expanded_path = if ($value starts-with '~') {$value | path expand --no-symlink} else {$value}
                $'"($expanded_path | str replace --all "\"" "\\\"")"'
              } else {$value}
            }
          }
          let rex_completer = {|place|
              # Nushell 0.116 and later pass a record and keep the words in place.command.
              # Earlier releases pass that word list directly as the first argument. Naming
              # the parameter place matters, since 0.116 warns that any other positional
              # input is deprecated.
              let spans = if ($place | describe | str starts-with "list") {
                  $place
              } else {
                  $place.command
              }

              if (($spans | is-empty) or $spans.0 != "rex") {
                  null
              } else {
                  # Nushell includes the partial word as the final span, including an empty
                  # span after a space. Cobra's completion protocol expects exactly that.
                  let args = ($spans | skip 1)
                  let result = (^rex __complete ...$args | complete)
                  let lines = ($result.stdout | lines)
                  let directive = ($lines | last | str replace ':' ''' | into int)

                  # A record list already suppresses file completion, so only Cobra's error
                  # bit needs special handling here. The final line is protocol metadata.
                  if ($directive bit-and 1) != 0 {
                      []
                  } else {
                      $lines
                      | drop 1
                      | each {|line|
                          let fields = ($line | split row "\t")
                          {
                              value: ($fields | first)
                              description: ($fields | get -o 1 | default "")
                          }
                      }
                  }
              }
          }
          let multiple_completers = {|place|
            match $place.command.0 {
                git => $fish_completer
                rex => $rex_completer
                _ => $carapace_completer
            } | do $in $place
          }
          $env.config.completions.external.completer = $multiple_completers

          $env.config.menus ++= [{
            name: completion_menu
            only_buffer_difference: false
            marker: "| "

            type: {
              layout: columnar
              columns: 4
              col_padding: 2
            }

            style: {
              text: "#e9e9f4"
              selected_text: { fg: "#f8f8f2", bg: "#55545d" }
              description_text: "#bfc0c8"

              match_text: { fg: "#e9e9f4", attr: "u" }
              selected_match_text: { fg: "#f8f8f2", bg: "#55545d", attr: "u" }
            }
          }]
          $env.config.keybindings ++= [{
            name: completion_menu_confirm_ctrl_y
            modifier: control
            keycode: char_y
            mode: emacs
            event: {
              until: [
                { send: menuaccept }
                { edit: pastecutbufferbefore }
              ]
            }
          }]
        '';
        gpgTty = lib.mkOrder 1000 ''
          if (is-terminal --stdin) {
            $env.GPG_TTY = (tty)
          }
        '';
        loadEnvFile = lib.mkOrder 1000 ''
          let agenix_dir = ${
            if pkgs.stdenv.hostPlatform.isDarwin
            then ''(^${lib.getExe pkgs.getconf} DARWIN_USER_TEMP_DIR | path join "agenix")''
            else ''($env.XDG_RUNTIME_DIR | path join "agenix")''
          }

          def load-env-file [path: string] {
            if ($path | path exists) {
              open --raw $path
              | lines
              | where ($it | str starts-with "export")
              | reduce --fold {} {|line, acc|
                  let assignment = ($line | str trim | str replace --regex "^export " "" | str replace --regex " *#.*$" "")
                  let parts = ($assignment | split row "=")
                  let env_name = ($parts | first)
                  let env_value = ($parts | skip 1 | str join "=" | str trim --char '"' | str trim --char "'")
                  $acc | insert $env_name $env_value
                }
            } else { {} }
          }
        '';
      in
        lib.mkMerge [nuScripts completionMenu gpgTty loadEnvFile];
    };

    programs = {
      fzf.enableNushellIntegration = true;
      zoxide.enableNushellIntegration = true;
      starship.enableNushellIntegration = true;
      nix-index.enableNushellIntegration = true;
      devenv.enableNushellIntegration = true;
      carapace.enableNushellIntegration = false;
    };
  };
}
