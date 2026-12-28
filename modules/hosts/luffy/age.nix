{
  flake.modules.nixos.luffy = {
    age = {
      identityPaths = ["/var/lib/agenix/system.agekey"];
      rekey = {
        hostPubkey = ../../../secrets/luffy/system-recipient.pub;
        localStorageDir = ../../../secrets/rekeyed/system/luffy;
      };
    };
  };

  flake.modules.homeManager.luffy-secret = {
    lib,
    config,
    ...
  }: {
    age = {
      identityPaths = ["${config.home.homeDirectory}/.config/agenix/home.agekey"];
      rekey = {
        hostPubkey = ../../../secrets/luffy/home-recipient.pub;
        localStorageDir = ../../../secrets/rekeyed/home/luffy;
      };
    };
  };
}
