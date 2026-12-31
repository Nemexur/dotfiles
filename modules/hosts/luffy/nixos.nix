{inputs, ...}: {
  flake.modules.nixos.luffy = {
    imports = let
      generic = with inputs.self.modules.generic; [systemConstants pkgs-by-name llm-agents];
      nixos = with inputs.self.modules.nixos; [
        # Secrets
        agenix
        age-rekey

        # Minimal
        home-manager
        ncro
        nix
        systemPackages

        # System Settings
        audio
        bluetooth
        boot
        fingerprint
        firmware
        fonts
        gaming
        greeter
        locale
        networkmanager
        podman
        printing
        sysprof
        trackpoint
        xdg
        zram

        # Services
        gnupg
        kanata
        security
        ssh
        v2raya

        # Programs
        gnome
        manpage
        niri
        thunar
        wayland
        yubikey
      ];
      extra = [inputs.nixos-hardware.nixosModules.lenovo-thinkpad-p14s-amd-gen6];
      options = {
        power-optim.service = "tlp";
      };
    in
      generic ++ nixos ++ extra ++ [options];
  };
}
