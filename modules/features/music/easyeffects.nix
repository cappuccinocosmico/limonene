{ inputs, ... }: {
  flake.modules.homeManager.easyeffects = { lib, pkgs, ... }: let
    outputPreset = file: (builtins.fromJSON (builtins.readFile file)).output;

    # EasyEffects identifies an autoload profile by the sink's node name and
    # route description: {node.name}:{route.description}.json. The fallback
    # preset below catches unknown outputs (Bluetooth, HDMI, ...).
    autoloadProfile = {
      device,
      description,
      profile,
      preset,
    }: let
      json = pkgs.formats.json {};
    in
      json.generate "${device}:${profile}.json" {
        device = device;
        device-description = description;
        device-profile = profile;
        preset-name = preset;
      };

    presets = {
      "AirPod Pro 3" = outputPreset ./presets/airpod-pro-3.json;
      "HD560S" = outputPreset ./presets/hd560s.json;
      "Hifiman Aryas" = outputPreset ./presets/hifiman-aryas.json;
      "No Eq" = outputPreset ./presets/no-eq.json;
      "Salnotes Zero" = outputPreset ./presets/salnotes-zero.json;
      "Truthear Gates" = outputPreset ./presets/truthear-gates.json;
    };
  in {
    services.easyeffects = {
      enable = true;
      # Match the PipeWire 1.6.11 client library used by the system service.
      package = pkgs.unstable.easyeffects;
      # Load the flat chain on startup; device autoloading replaces it below.
      preset = "No Eq";
      extraPresets = builtins.mapAttrs (_: output: {inherit output;}) presets;
      settings = {
        StreamOutputs.useDefaultOutputDevice = true;
        Window.outputAutoloadingUsesFallback = true;
        Window.outputAutoloadingFallbackPreset = "No Eq";
      };
    };

    # Internal speakers get the flat preset; the Framework Audio Expansion Card
    # (where the wired headphones live) gets the Arya correction. A single
    # analog output cannot tell different headphones apart, so switch those
    # presets manually.
    xdg.dataFile = {
      "easyeffects/autoload/output/alsa_output.pci-0000_c1_00.6.HiFi__Speaker__sink:Speaker.json".source =
        autoloadProfile {
          device = "alsa_output.pci-0000_c1_00.6.HiFi__Speaker__sink";
          description = "Ryzen HD Audio Controller Speaker";
          profile = "Speaker";
          preset = "No Eq";
        };
      "easyeffects/autoload/output/alsa_output.usb-Framework_Audio_Expansion_Card-00.analog-stereo:Analog Output.json".source =
        autoloadProfile {
          device = "alsa_output.usb-Framework_Audio_Expansion_Card-00.analog-stereo";
          description = "Audio Expansion Card Analog Stereo";
          profile = "Analog Output";
          preset = "Hifiman Aryas";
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
