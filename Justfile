set shell := ["nu", "-c"]

nh := "nix shell nixpkgs#nh --command nh"

# List available commands.
default:
    @just --list

# Run this flake's checks.
check:
    nix flake check
    nix eval .#nixosConfigurations.luffy.config.system.build.toplevel.drvPath
    nix eval .#darwinConfigurations.work-macbook.config.system.build.toplevel.drvPath

# Format Nix files.
fmt:
    nix shell nixpkgs#nixfmt --command bash -c 'find . -name "*.nix" -not -path "./.git/*" -print0 | xargs -0 nixfmt'

# Regenerate tack inputs.
write-lock:
    #!/usr/bin/env nu
    let token = gh auth token | str trim -c '"';
    nix run ".#write-lock" --option access-tokens github.com=($token)

# Build a NixOS configuration without activating it.
build-nixos host="luffy":
    {{ nh }} os build . --hostname {{ host }}

# Build and activate a NixOS configuration.
switch-nixos host="luffy":
    {{ nh }} os switch . --hostname {{ host }}

# Build a nix-darwin configuration without activating it.
build-darwin host="work-macbook":
    {{ nh }} darwin build . --hostname {{ host }}

# Build and activate a nix-darwin configuration.
switch-darwin host="work-macbook":
    {{ nh }} darwin switch . --hostname {{ host }}

# Remove old Nix generations and unused store paths.
clean:
    {{ nh }} clean all
