{ inputs, ... }: {
  flake.modules.homeManager.easyeffects = { lib, pkgs, ... }: let
    outputPreset = file: (builtins.fromJSON (builtins.readFile file)).output;
  in {
    services.easyeffects = {
      enable = true;
      # Match the PipeWire 1.6.11 client library used by the system service.
      package = pkgs.unstable.easyeffects;
      preset = "Hifiman Aryas";
      extraPresets = {
        "Hifiman Aryas" = {
          output = outputPreset ./presets/hifiman-aryas.json;
        };
        "Truthear Gates" = {
          output = outputPreset ./presets/truthear-gates.json;
        };
        "No Eq" = {
          output = outputPreset ./presets/no-eq.json;
        };
      };
    };

    # EasyEffects treats a PipeWire core error (e.g. "unknown resource" while
    # a USB card is unplugged) as fatal. Restart immediately instead of after
    # the upstream 5s, and allow repeated restarts while a device flaps.
    systemd.user.services.easyeffects = {
      Unit = {
        StartLimitIntervalSec = 60;
        StartLimitBurst = 20;
      };
      Service = {
        Restart = lib.mkForce "always";
        RestartSec = lib.mkForce 1;
      };
    };
  };
}
