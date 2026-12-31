let
  ageCfg = localStorageDir: {lib, ...}: {
    storageMode = lib.mkDefault "local";
    masterIdentities = lib.mkDefault [
      {
        identity = ../../secrets/yubikey-identity.pub;
        pubkey =
          builtins.readFile ../../secrets/yubikey-identity-recipient.pub
          |> lib.removeSuffix "\n";
      }
    ];
    extraEncryptionPubkeys = lib.mkDefault [../../secrets/recovery-recipient.pub];
    localStorageDir = lib.mkDefault localStorageDir;
  };
in {
  flake.modules = {
    nixos.age-rekey = {config, ...} @ args: {
      age.rekey = ageCfg (../../secrets/rekeyed/system/${config.networking.hostName}) args;
    };
    darwin.age-rekey = {config, ...} @ args: {
      age.rekey = ageCfg (../../secrets/rekeyed/system/${config.networking.hostName}) args;
    };
    homeManager.age-rekey = {config, ...} @ args: {
      age.rekey = ageCfg (../../secrets/rekeyed/home/${config.networking.hostName}) args;
    };
  };
}
