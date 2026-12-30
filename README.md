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

Install [Nix](https://nixos.org/download/) with `nix-command` and `flakes`
enabled. Open a temporary shell with Git, `just`, and Nushell (`nu`):

```sh
nix shell nixpkgs#git nixpkgs#gh nixpkgs#just nixpkgs#nushell
```

Run the clone and setup commands below from that shell. The Justfile supplies
`nh` through `nix shell`. `just write-lock` also requires an authenticated
GitHub CLI (`gh`).

## Install or apply

1. Clone the repository to the configured location:

   ```sh
   git clone https://github.com/Nemexur/dotfiles.git ~/.dotfiles
   cd ~/.dotfiles
   ```

2. On the target host, use `switch-*` to build and activate the configuration
   in one step. Use `build-*` only if you want to build without activating.

   | Host | Build and activate | Build only (optional) |
   | --- | --- | --- |
   | `luffy` | `just switch-nixos luffy` | `just build-nixos luffy` |
   | `work-macbook` | `just switch-darwin work-macbook` | `just build-darwin work-macbook` |

   Before switching, provision the [host's secret identities](#secrets-and-adding-hosts)
   and review what will change. Switching applies both system and Home Manager
   settings and may require elevation.

## Daily use

```sh
just                 # list recipes
just check           # run the flake checks and evaluate both host derivations
just fmt             # format Nix files
just write-lock      # regenerate pinned .tack input lock data
just clean           # clean old Nix generations via nh
just switch-nixos    # build and activate the NixOS configuration
just switch-darwin   # build and activate the Darwin configuration
```

Run `just check` after changing shared modules or pins. It does not
replace a build on the target host. To pass extra flags, call `nh` directly:

```sh
nh os switch -H luffy --show-trace
```

## Secrets and adding hosts

Secrets are managed with `agenix` and `agenix-rekey`. Before activation, make
sure the host has its rekeyed secret files and matching private identities:

- System: `/var/lib/agenix/system.agekey`, readable by root.
- Home Manager: `~/.config/agenix/home.agekey` in the configured user's home,
  readable by that user.

Keep both files private. The paths are the same on both hosts, but the keys are
host-specific. Matching recipient public keys are under `secrets/<host>/`;
configuration is in `modules/hosts/<host>/age.nix`.

To add a host, add its host/user recipients and age configuration, create the
host modules under `modules/hosts/<host>/`, and expose the configuration from
its `flake-parts.nix`. Then run `agenix rekey -a`, and activate with `just switch-* <host>`.
Keep the required private identity and secret source material available; never copy
another host's encrypted secrets or private keys.
