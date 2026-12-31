set shell := ["nu", "-c"]

nh := "nix shell nixpkgs#nh --command nh"

# List available commands.
default:
    @just --list

# Run this flake's checks.
check:
    nix flake check

# Format Nix files.
fmt:
    nix shell nixpkgs#nixfmt --command bash -c 'find . -name "*.nix" -not -path "./.git/*" -print0 | xargs -0 nixfmt'

# Regenerate tack inputs.
write-lock:
    bash -c 'nix run ".#write-lock" --option access-tokens github.com=$(gh auth token) -- no-update || true'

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
