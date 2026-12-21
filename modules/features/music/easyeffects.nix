{inputs, ...}: {
  flake.modules.homeManager.easyeffects = {
    lib,
    pkgs,
    ...
  }: let
    outputPreset = file: (builtins.fromJSON (builtins.readFile file)).output;

    presets = {
      "AirPod Pro 3" = outputPreset ./presets/airpod-pro-3.json;
      "HD560S" = outputPreset ./presets/hd560s.json;
      "Hifiman Aryas" = outputPreset ./presets/hifiman-aryas.json;
      "No Eq" = outputPreset ./presets/no-eq.json;
      "Salnotes Zero" = outputPreset ./presets/salnotes-zero.json;
      "Truthear Gates" = outputPreset ./presets/truthear-gates.json;
      "Satyr 4" = outputPreset ./presets/satyr-4.json;
    };

    # EasyEffects matches autoload profiles on the exact sink node.name and
    # device route description, which differ per machine (PCI paths, USB
    # serials). Match on node.name + description instead and generate the
    # profile files from whatever sinks actually exist. First match wins.
    rules = [
      {
        match = "AC200D";
        preset = "Satyr 4";
      } # AB13X USB dongle
      {
        match = "Framework_Audio_Expansion_Card";
        preset = "Satyr 4";
      }
      {
        match = "AirPod";
        preset = "AirPod Pro 3";
      }
      {
        match = "HDMI";
        preset = "No Eq";
      }
      {
        match = "Ryzen HD Audio Controller";
        preset = "No Eq";
      } # on-board / S/PDIF
      {
        match = "Speaker";
        preset = "No Eq";
      }
    ];

    ruleCase =
      lib.concatMapStrings (rule: ''
        *${lib.replaceStrings [" "] [""] rule.match}*) preset=${lib.escapeShellArg rule.preset} ;;
      '')
      rules;

    autoload = pkgs.writeShellApplication {
      name = "easyeffects-autoload";
      runtimeInputs = with pkgs; [
        pulseaudio
        jq
        coreutils
      ];
      text = ''
        set -euo pipefail

        # The CLI still initializes Qt even when talking to the running
        # instance; without this it aborts on the missing xcb plugin and each
        # crash re-triggers this loop.
        export QT_QPA_PLATFORM=offscreen

        dir="''${EASYEFFECTS_AUTOLOAD_DIR:-$HOME/.local/share/easyeffects/autoload/output}"
        mkdir -p "$dir"

        preset_for() {
          # Strip spaces so case patterns stay valid shell words.
          case "''${1// /}''${2// /}" in
            ${ruleCase}
            *) preset="" ;;
          esac
          printf '%s' "$preset"
        }

        apply() {
          local name desc profile preset

          while IFS=$'\t' read -r name desc profile; do
            [ -n "$name" ] || continue
            preset=$(preset_for "$name" "$desc")
            [ -n "$preset" ] || continue
            jq -n --arg device "$name" --arg description "$desc" \
              --arg profile "$profile" --arg preset "$preset" \
              '{device: $device, "device-description": $description, "device-profile": $profile, "preset-name": $preset}' \
              > "$dir/$name:$profile.json"
          done < <(pactl -f json list sinks | jq -r '.[] | . as $s | ([.ports[]? | select(.name == ($s.active_port // "")) | .description][0] // "") as $p | [$s.name, $s.description, $p] | @tsv')

          # Apply to the current sink too, so this also fixes the preset at
          # login instead of waiting for the next device event.
          local current current_desc
          current=$(pactl get-default-sink 2>/dev/null || true)
          [ -n "$current" ] || return 0
          current_desc=$(pactl -f json list sinks | jq -r --arg n "$current" '.[] | select(.name == $n) | .description')
          preset=$(preset_for "$current" "$current_desc")
          [ -n "$preset" ] || return 0
          if [ "$(easyeffects -a output 2>/dev/null || true)" != "$preset" ]; then
            easyeffects -l "$preset" >/dev/null 2>&1 || true
          fi
        }

        # EasyEffects may still be starting; give it a moment so the first
        # apply isn't lost.
        for _ in $(seq 1 10); do
          easyeffects -a output >/dev/null 2>&1 && break
          sleep 1
        done

        apply
        pactl subscribe | while IFS= read -r event; do
          case "$event" in
            *"on sink"* | *"on server"* | *"on card"*)
              sleep 0.3
              apply
              ;;
          esac
        done
      '';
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

    home.packages = [autoload];

    systemd.user.services.easyeffects-autoload = {
      Unit = {
        Description = "Generate EasyEffects autoload profiles for connected sinks";
        After = ["pipewire-pulse.service" "easyeffects.service"];
      };
      Service = {
        Type = "simple";
        ExecStart = "${autoload}/bin/easyeffects-autoload";
        Restart = "always";
        RestartSec = "2s";
      };
      Install.WantedBy = ["default.target"];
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
