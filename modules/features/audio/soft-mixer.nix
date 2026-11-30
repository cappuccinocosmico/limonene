{inputs, ...}: {
  # Keep the hardware mixer out of the volume path for the internal PCI audio
  # card, so volume/mute are done by PipeWire in software. This avoids the
  # Framework's hardware mixer mapping collapsing low volumes and lets the
  # EasyEffects autogain/limiter see a consistent signal level.
  flake.modules.nixos.audio-soft-mixer = _: {
    services.pipewire.wireplumber.extraConfig."51-alsa-soft-mixer" = {
      monitor.alsa.rules = [
        {
          matches = [
            {
              "device.name" = "~alsa_card\\.pci-.*";
            }
          ];
          actions = {
            update-props = {
              "api.alsa.soft-mixer" = true;
            };
          };
        }
      ];
    };
  };
}
