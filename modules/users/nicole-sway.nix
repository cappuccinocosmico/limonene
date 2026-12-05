{inputs, ...}: {
  flake.modules.homeManager.nicoleSway = {
    lib,
    pkgs,
    config,
    ...
  }: let
    caffeine-toggle = pkgs.writeShellScriptBin "caffeine-toggle" ''
      if systemctl --user is-active --quiet swayidle; then
        systemctl --user stop swayidle
        echo 'systemctl --user start swayidle' | at now + 2 hours
        echo "☕"
      else
        systemctl --user start swayidle
        echo "💤"
      fi
    '';

    caffeine-status = pkgs.writeShellScriptBin "caffeine-status" ''
      if systemctl --user is-active --quiet swayidle; then
        echo "💤"
      else
        echo "☕"
      fi
    '';

    clipboard-type = pkgs.writeShellScriptBin "clipboard-type" ''
      ${pkgs.wl-clipboard}/bin/wl-paste | ${pkgs.wtype}/bin/wtype -
    '';

    # Under autologin (greetd initial_session) PAM never supplies a password, so
    # the gnome-keyring login keyring would stay locked and Secret Service apps
    # (e.g. protonmail-bridge) fail with "prompt timed out". We rely on LUKS FDE as
    # the security boundary and instead seed the login keyring with an *empty*
    # password, which gnome-keyring auto-unlocks on startup (see Arch wiki:
    # "automatic unlocking with automatic login ... set a blank password").
    # `--login` reads the password from stdin (empty here) to create/unlock the
    # login keyring, exactly as pam_gnome_keyring does for normal logins.
    keyring-init = pkgs.writeShellScriptBin "keyring-init" ''
      ${pkgs.gnome-keyring}/bin/gnome-keyring-daemon --daemonize --login <<< ""
      ${pkgs.gnome-keyring}/bin/gnome-keyring-daemon --start --components=secrets
    '';
  in {
    imports = [inputs.self.modules.homeManager.sway];

    home.packages = [caffeine-toggle caffeine-status clipboard-type];

    wayland.windowManager.sway = {
      enable = true;
      checkConfig = false;
      systemd.enable = true;
      config = rec {
        assigns = {
          "10" = [
            {class = "vlc";}
            {app_id = "vlc";}
            {class = "electron";}
            {app_id = "electron";}
          ];
          "9" = [
            {class = "Signal";}
            {app_id = "signal";}
            {class = "Thunderbird";}
            {app_id = "thunderbird";}
          ];
          "8" = [
            {class = "easyeffects";}
            {app_id = "com.github.wwmm.easyeffects";}
          ];
          "5" = [
            {app_id = "firefox";}
            {class = "firefox";}
          ];
        };
        output = {
          eDP-1 = {};
        };
        # TODO: remove once the touchpad is replaced. Or keep it idc - nic
        input = {
          "type:touchpad" = {
            tap = "enabled";
          };
        };
        startup = [
          {command = "ensure-wallust-colors";}
          {command = "${pkgs.wl-clipboard-x11}/bin/wl-clipboard-x11";}
          {command = "swaymsg 'workspace 1; exec kitty --single-instance'";}
          {command = "swaymsg 'workspace 5; exec firefox'";}
          {command = "swaymsg 'workspace 8; exec easyeffects'";}
          {command = "swaymsg 'workspace 9; exec fractal'";}
          {command = "swaymsg 'workspace 9; exec thunderbird'";}
          {command = "swaymsg 'workspace 10; exec signal-desktop'";}
          {command = "swaymsg 'workspace 10; exec vlc'";}
        ];
        modifier = "Mod1";
        terminal = "kitty --single-instance";
        menu = "fuzzel";
        gaps.inner = 4;
        gaps.outer = 10;
        bars = [];
        keybindings = let
          mod = config.wayland.windowManager.sway.config.modifier;
          suspendBindings = lib.optionalAttrs (!config.limonene.machineBehaviors.disableSleep.enable) {
            "${mod}+Shift+p" = "exec systemctl suspend";
            "${mod}+Shift+h" = "exec systemctl hibernate";
          };
        in
          lib.mkOptionDefault (suspendBindings
            // {
              "XF86AudioRaiseVolume" = "exec wpctl set-volume @DEFAULT_AUDIO_SINK@ 2%+ --limit 1.0";
              "XF86AudioLowerVolume" = "exec wpctl set-volume @DEFAULT_AUDIO_SINK@ 2%-";
              "${mod}+equal" = "exec wpctl set-volume @DEFAULT_AUDIO_SINK@ 2%+ --limit 1.0";
              "${mod}+minus" = "exec wpctl set-volume @DEFAULT_AUDIO_SINK@ 2%-";
              # Slack runs in Firefox now (see startup above); no Electron app.
              "${mod}+Shift+s" = "exec firefox --new-window https://app.slack.com/client";
              "XF86AudioMute" = "exec wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle";
              "XF86MonBrightnessDown" = "exec brightnessctl -n 1 set 5%-";
              "XF86MonBrightnessUp" = "exec brightnessctl set 5%+";
              "XF86AudioPlay" = "exec mpc toggle -q";
              "XF86AudioNext" = "exec mpc -q seek +5% && mpc toggle -q && mpc toggle -q";
              "XF86AudioPrev" = "exec mpc -q seek -5% && mpc toggle -q && mpc toggle -q";
              "Print" = "exec grimshot savecopy area";
              "Ctrl+Print" = "exec grimshot savecopy active";
              "${mod}+q" = "kill";
              "${mod}+Right" = "workspace next";
              "${mod}+Left" = "workspace prev";
              "${mod}+p" = "exec wlogout";
              "Ctrl+Shift+${mod}+v" = "exec clipboard-type";
              # "${mod}+g" = "exec ${config.limonene.productivity.productivityBin}/bin/productivity goals toggle-interactive";
              # "${mod}+Shift+g" = "exec kitty --class daily-goals-add -e ${config.limonene.productivity.productivityBin}/bin/productivity goals add-interactive";
              # "${mod}+n" = "exec kitty --class pomodoro-panel -e ${config.limonene.productivity.productivityBin}/bin/productivity panel";
            });
      };
      extraConfig = ''
        input "9494:303:Cooler_Master_Technology_Inc._MM710_Gaming_Mouse" {
          accel_profile flat
          pointer_accel -0.6
        }
        input "1267:13037:ELAN0130:00_04F3:32ED_Touchpad" {
          dwt enabled
          tap enabled
          middle_emulation enabled
        }
        input "1:1:AT_Translated_Set_2_keyboard" {
          events disabled
        }
        seat seat0 xcursor_theme default 48
        output eDP-1 scale 1
        output * background #1e1e2e solid_color
        for_window [app_id="daily-ritual"] fullscreen enable
        for_window [app_id="daily-goals-add"] floating enable, resize set 800 100
        for_window [app_id="pomodoro-panel"] floating enable, resize set 700 350
        exec ${pkgs.dbus}/bin/dbus-update-activation-environment --systemd DISPLAY WAYLAND_DISPLAY SWAYSOCK XDG_CURRENT_DESKTOP
        exec ${keyring-init}/bin/keyring-init
        exec mako
        exec blueman-applet
        exec random-wallpaper

        exec_always ${pkgs.writeShellScript "check-4k-display" ''
          external_4k=$(${pkgs.sway}/bin/swaymsg -t get_outputs -r | ${pkgs.jq}/bin/jq -r '.[] | select(.name != "eDP-1") | select(.current_mode.width >= 3840 and .current_mode.height >= 2160) | .name')

          if [ -n "$external_4k" ]; then
            ${pkgs.sway}/bin/swaymsg output eDP-1 disable
          else
            ${pkgs.sway}/bin/swaymsg output eDP-1 enable
          fi
        ''}
      '';
    };

    programs.waybar.settings = [
      {
        layer = "top";
        position = "top";
        height = 50;
        "margin-top" = 8;
        "margin-right" = 8;
        "margin-left" = 8;
        "modules-left" = ["tray" "sway/workspaces"];
        "modules-center" = ["clock" "custom/pomodoro" "custom/goals"];
        "modules-right" = ["backlight" "pulseaudio" "network" "custom/caffeine" "battery" "memory" "cpu" "disk"];

        "sway/workspaces" = {
          format = "{name} {windows}";
          "format-window-separator" = " ";
          "window-rewrite-default" = "";
          "window-rewrite" = {
            "class<kitty>" = "";
            "class<foot>" = "";
            "class<element-desktop>" = "󰘨";
            "class<Element Desktop>" = "󰘨";
            "class<Element>" = "󰘨";
            "class<element>" = "󰘨";
            "class<fractal>" = "󰘨";
            "class<electron>" = "󰘨";
            "class<minecraft>" = "󰍳";
            "class<java>" = "󰍳";
            "class<Minecraft>" = "󰍳";
            "class<thunderbird>" = "";
            "class<Thunderbird>" = "";
            "class<firefox>" = "󰈹";
            "class<Firefox>" = "󰈹";
            "class<signal>" = "󰭹";
            "class<Signal>" = "󰭹";
            "class<vlc>" = "󰕼";
            "class<easyeffects>" = "󰓃";
            "class<com.github.wwmm.easyeffects>" = "󰓃";
            "class<code>" = "󰨞";
            "class<Code>" = "󰨞";
            "class<thunar>" = "";
            "class<Thunar>" = "";
            "class<nautilus>" = "";
            "class<Nautilus>" = "";
            "class<discord>" = "󰙯";
            "class<Discord>" = "󰙯";
          };
        };

        "custom/nix" = {
          format = " ";
          "on-click" = "fuzzel";
        };

        "custom/song" = {
          format = "{}";
          exec = "playerctl metadata -f '{{markup_escape(title)}} - {{markup_escape(artist)}}' -F";
          "on-click" = "playerctl play-pause";
        };

        tray = {};

        backlight = {
          format = "{percent}% {icon}";
          "format-icons" = ["" "" "" "" "" "" "" "" "" "" "" "" "" ""];
        };

        memory = {
          format = " {percentage}%";
          interval = 5;
        };

        cpu = {
          format = " {usage}%";
          interval = 5;
        };

        disk = {
          format = "󰋊 {percentage_used}%";
          interval = 300;
          path = "/";
        };

        pulseaudio = {
          format = "{volume_db:.1f} dB {icon}";
          "format-muted" = "🔇";
          "tooltip-format" = "{desc} — {volume}% ({volume_db:.2f} dB)";
          "format-icons" = {default = ["󰕿" "󰖀" "󰕾"];};
          "ignored-sinks" = ["Easy Effects Sink"];
          # Each output keeps its own sink volume; open the mixer to trim or
          # mute individual devices (e.g. the speakers) independently.
          "on-click" = "pwvucontrol";
        };

        mpd = {
          format = "▶ : {album} - {title}";
          "format-paused" = "⏸ : {album} - {title}";
        };

        "custom/caffeine" = {
          format = "{}";
          exec = "${caffeine-status}/bin/caffeine-status";
          "on-click" = "${caffeine-toggle}/bin/caffeine-toggle";
          interval = 5;
        };

        network = {
          "format-wifi" = "{essid} {icon}";
          "format-icons" = ["󰤟" "󰤢" "󰤥" "󰤨"];
          "format-ethernet" = "󰈀";
          "format-disconnected" = "";
        };
        battery = {
          format = "{capacity}% {icon}";
          "format-full" = "{capacity}% 󱟢";
          "format-charging" = "{capacity}% 󰂄";
          "format-plugged" = "{capacity}% 󰂃"; # plugged, charging or below full-at threshold
          "format-icons" = ["󰁺" "󰁻" "󰁼" "󰁽" "󰁾" "󰁿" "󰂀" "󰂁" "󰂂"];
          "full-at" = 90; # treat ≥90% as "full" — triggers format-full when plugged & not actively charging
          states = {
            warning = 40;
            critical = 20;
          };
          "on-click" = "wlogout";
        };

        clock = {
          interval = 1;
          format = "{:%H:%M:%S}";
          "tooltip-format" = "<tt><small>{calendar}</small></tt>";
          calendar = {
            mode = "year";
            "mode-mon-col" = 3;
            "weeks-pos" = "right";
            "on-scroll" = 1;
            "on-click-right" = "mode";
            format = {
              months = "<span color='#ffead3'><b>{}</b></span>";
              days = "<span color='#ecc6d9'><b>{}</b></span>";
              weeks = "<span color='#99ffdd'><b>W{}</b></span>";
              weekdays = "<span color='#ffcc66'><b>{}</b></span>";
              today = "<span color='#ff6699'><b><u>{}</u></b></span>";
            };
          };
          actions = {"on-click-right" = "mode";};
        };
      }
    ];

    services.swayidle.events = lib.mkIf (!config.limonene.machineBehaviors.disableSleep.enable) {
      "after-resume" = "random-wallpaper; sleep 2;";
    };
  };
}
