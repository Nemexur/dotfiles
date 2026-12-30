# Dotfiles

Personal Nix configuration for NixOS and macOS, built from composable NixOS,
nix-darwin, and Home Manager modules.

> This is a personal configuration, not a generic installer. It contains
> host-specific settings and encrypted secrets. Read and adapt the relevant
> host and user modules before applying it on another machine.

## Hosts

| Host           | Platform      | Configuration        |
| -------------- | ------------- | -------------------- |
| `luffy`        | x86_64 Linux  | NixOS desktop/laptop |
| `work-macbook` | Apple Silicon | nix-darwin work host |

## Layout

- `flake.nix` and `default.nix` — flake entry point and output construction.
- `.tack/` — pinned flake inputs and lock data; input declarations live in
  `modules/nix/inputs/`.
- `modules/hosts/` — per-host configuration, users, and secrets.
- `modules/factory/` — reusable host/user configuration factories.
- `modules/system/` — shared OS and system settings.
- `modules/programs/` — shared applications and Home Manager programs.
- `modules/services/` — shared service configuration.
- `secrets/` — public age recipient keys and encrypted host-specific material.
- `packages/` — local package sources.

## Prerequisites

Install [Nix](https://nixos.org/download/) with flakes enabled, plus `git`,
`just`, and GitHub CLI (`gh`) authenticated for lock regeneration. `nh` is
provided by the Justfile through `nix shell` when it is not already installed.

For a temporary `just` shell:

```sh
nix-shell -p just
```

## Install or apply

1. Clone the repository to the configured location:

   ```sh
   git clone https://github.com/Nemexur/dotfiles.git ~/.dotfiles
   cd ~/.dotfiles
   ```

2. Build and activate the configuration for the target host:

   ```sh
   just
   just build-nixos luffy
   just switch-nixos luffy
   ```

   On macOS, use the Darwin recipes for the configured work host:

   ```sh
   just build-darwin work-macbook
   just switch-darwin work-macbook
   ```

   `switch-*` uses `nh` and may require elevation. Review changes and ensure
   the required secrets are available before activation.

## Daily use

```sh
just                 # list recipes
just check           # evaluate flake checks
just fmt             # format Nix files
just write-lock      # regenerate pinned .tack input lock data
just clean           # clean old Nix generations via nh
```

Build before switching when you only want to validate a change. Extra Nix build
options can be passed after `--`:

```sh
just build-nixos luffy -- --show-trace
```

## Secrets and adding hosts

Secrets are managed with `agenix` and `agenix-rekey`. Activation requires the
appropriate age identity (normally `~/.ssh/agenix`) and the host's rekeyed
secret files. Host and user recipient public keys are maintained under
`secrets/`; host-specific age configuration is in `modules/hosts/<host>/age.nix`.

To add a host, add its host/user recipients and age configuration, create the
host modules under `modules/hosts/<host>/`, and expose the configuration from
its `flake-parts.nix`. Then run `agenix-rekey`, build with the matching
`just build-* <host>` recipe, and activate with `just switch-* <host>`. Keep the
required private identity and secret source material available; never copy
another host's encrypted secrets or private keys.
