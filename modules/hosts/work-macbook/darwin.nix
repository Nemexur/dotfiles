{inputs, ...}: {
  flake.modules.darwin.work-macbook = let
    workCert = "/etc/ssl/certs/work-bundle.crt";
  in {
    nix.settings.ssl-cert-file = workCert;
    security.pki.certificateFiles = [workCert];
    environment.variables.NIX_SSL_CERT_FILE = workCert;

    imports = let
      generic = with inputs.self.modules.generic; [systemConstants pkgs-by-name llm-agents];
      darwin = with inputs.self.modules.darwin; [
        # Secrets
        agenix
        age-rekey

        # Minimal
        home-manager
        ncro
        nix
        systemPackages

        # System Settings
        docker
        fonts
        locale
        russianTypeWriterLayout
        systemSettings

        # Services
        aerospace
        karabiner

        # Programs
        brew
        manpage
        yubikey
      ];
      options = {
        brewSettings = {
          enable = true;
          casks = ["karabiner-elements"];
          masApps = {
            Dropover = 1355679052;
            "Dropzone 4" = 1485052491;
            Endel = 1346247457;
            Exporter = 1099120373;
            Infuse = 1136220934;
            "MarginNote 4" = 1531657269;
            Notability = 360593530;
            Twingate = 1501592214;
            UpNote = 1398373917;
            WireGuard = 1451685025;
          };
        };
      };
    in
      generic ++ darwin ++ [options];
  };
}
