{...}: {
  # Mirror audio onto every connected hardware output (built-in speakers, USB-C
  # DACs/headsets, the Framework Audio Expansion Cards, HDMI, Bluetooth) at
  # once, while keeping an independent volume per device. Mute the outputs you
  # don't want to hear (e.g. the speakers) and leave the rest alone.
  #
  # This is deliberately *not* a combined sink and does not use the
  # PulseAudio interface: a small reconciler re-derives the links from the
  # native PipeWire graph, like a patchbay that re-plugs itself. That makes
  # unplugging/replugging headsets safe.
  #
  # Select "All Outputs" to play through every hardware output; each receiving
  # device keeps its own volume slider, and the "All Outputs" slider acts as a
  # master. Selecting any specific output instead is normal, exclusive routing.
  #
  # The daemon also owns the "All Outputs" sink itself: PipeWire does not merge
  # `context.objects` from config drop-ins, so creating it here is both simpler
  # and self-healing across PipeWire restarts.
  flake.modules.nixos.audio-multi-output = {pkgs, ...}: let
    fanout = pkgs.writers.writePython3Bin "audio-fanout" {doCheck = false;} (builtins.readFile ./fanout.py);
  in {
    systemd.user.services.audio-fanout = {
      description = "Fan the default output out to every hardware output";
      wantedBy = ["default.target"];
      after = ["pipewire.service" "wireplumber.service"];
      path = [pkgs.pipewire];
      serviceConfig = {
        ExecStart = "${fanout}/bin/audio-fanout";
        Restart = "always";
        RestartSec = 2;
      };
    };
  };
}
