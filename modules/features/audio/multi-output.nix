{...}: {
  # Mirror audio onto every connected hardware output (built-in speakers, USB-C
  # DACs/headsets, the Framework Audio Expansion Cards, HDMI, Bluetooth) at
  # once, while keeping an independent volume per device. Mute the outputs you
  # don't want to hear (e.g. the speakers) and leave the rest alone.
  #
  # This is pure configuration: PipeWire's built-in combine-stream module owns
  # the virtual sink and its member streams, so there is no daemon, no polling,
  # and no bookkeeping process. The module re-evaluates its match rules as
  # devices are hotplugged, so unplugging/replugging headsets is safe.
  #
  # Select "All Outputs" to play through every hardware output; its slider is
  # the master and each member keeps its own volume/mute. Selecting a specific
  # output is ordinary exclusive routing — the combine sink receives nothing.
  flake.modules.nixos.audio-multi-output = _: {
    services.pipewire.extraConfig.pipewire."10-all-outputs" = {
      "context.modules" = [
        {
          name = "libpipewire-module-combine-stream";
          args = {
            "combine.mode" = "sink";
            "node.name" = "all_outputs";
            "node.description" = "All Outputs";
            "combine.latency-compensate" = false;
            "combine.props" = {
              "audio.position" = ["FL" "FR"];
            };
            "stream.props" = {};
            "stream.rules" = [
              {
                matches = [
                  {
                    "media.class" = "Audio/Sink";
                    # Real hardware outputs only. Virtual sinks (Easy Effects,
                    # All Outputs itself, Steam/Sunshine, ...) don't match.
                    "node.name" = "~(alsa_output|bluez_output)[.].*";
                  }
                ];
                "actions.create-stream" = {};
              }
            ];
          };
        }
      ];
    };
  };
}
