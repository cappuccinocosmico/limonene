{inputs, ...}: {
  flake.modules.nixos.linux-workstation = {
    inputs,
    config,
    pkgs,
    lib,
    ...
  }: {
    fonts.fontconfig.enable = true;

    nix.settings = {
      keep-derivations = false;
      auto-optimise-store = true;
      extra-substituters = [
        "https://devenv.cachix.org"
      ];
      extra-trusted-public-keys = [
        "devenv.cachix.org-1:w1cLUi8dv3hnoSPGAuibQv+f9TZLr6cv/Hm9XgU50cw="
      ];
    };

    nix.gc = {
      automatic = true;
      # Not Monday 00:00: a ~1.5 GiB / 16 GiB-IO GC run under an active desktop
      # session tripped systemd-oomd on this 7 GiB machine.
      dates = "Sun 03:00";
      options = "--delete-older-than 7d";
    };

    nix.optimise.automatic = true;
    nixpkgs = {
      overlays = [
        inputs.rust-overlay.overlays.default
        inputs.nix-vscode-extensions.overlays.default
        inputs.nur.overlays.default
        (final: prev: {
          unstable = import inputs.nixpkgs-unstable {
            inherit (final) system config;
          };
        })
        (_: prev: {
          openldap = prev.openldap.overrideAttrs {
            doCheck = !prev.stdenv.hostPlatform.isi686;
          };
        })
      ];
      config = {
        allowUnfree = true;
      };
    };
    imports = with inputs.self.modules.nixos; [
      workstation-behavior
      rustDev
      nixld
      inputs.nix-index-database.nixosModules.default
      inputs.home-manager.nixosModules.home-manager
    ];
    home-manager.useUserPackages = true;
    home-manager.useGlobalPkgs = true;

    hardware.bluetooth = {
      enable = true;
      powerOnBoot = true;
    };

    hardware.graphics = {
      enable = true;
      enable32Bit = true;
      package = pkgs.mesa;
      package32 = pkgs.pkgsi686Linux.mesa;
    };

    boot.loader.systemd-boot.enable = true;
    boot.loader.efi.canTouchEfiVariables = true;

    i18n.defaultLocale = "en_US.UTF-8";
    i18n.extraLocaleSettings = {
      LC_ADDRESS = "en_US.UTF-8";
      LC_IDENTIFICATION = "en_US.UTF-8";
      LC_MEASUREMENT = "en_US.UTF-8";
      LC_MONETARY = "en_US.UTF-8";
      LC_NAME = "en_US.UTF-8";
      LC_NUMERIC = "en_US.UTF-8";
      LC_PAPER = "en_US.UTF-8";
      LC_TELEPHONE = "en_US.UTF-8";
      LC_TIME = "en_US.UTF-8";
    };

    services.xserver.xkb = {
      layout = "us";
      variant = "";
    };

    environment.etc."nixos/limonene".source = ../..;

    programs.appimage = {
      enable = true;
      binfmt = true;
    };
    environment.systemPackages = with pkgs; [
      (import ../../helpers/regular-linux-shell.nix {inherit pkgs;})
      qpwgraph
      sshpass
      libclang
      pkg-config
      openssl
      brightnessctl
      # same waybar programs.waybar runs (from nicole's fork, {volume_db})
      inputs.waybar-fork.packages.${pkgs.stdenv.hostPlatform.system}.waybar
      stress
      phoronix-test-suite
      lutris
      winetricks
      wineWow64Packages.stable
      yggdrasil
      python314
      postgresql_17
      nix-ld
      unstable.heroic
      feather
      devenv
      gnome-disk-utility
      git
      gcc
      glibc
      msr-tools
      parted
      emissary
      nix-update
      nixpkgs-review
      # cococoir "NixOS-in-OCI" spike tooling (arion + docker-compose).
      unstable.arion
      docker-compose
    ];
    services.i2pd = {
      enable = true;
      settings = {
        bandwidth = 4096; # increase bandwidth limit to 4Mb/s instead of 32kb/s
        # proto.httpProxy.enable = true;
        # proto.http.enable = true;
        # proto.socksProxy.enable = true;
      };
    };

    boot.binfmt.emulatedSystems = ["aarch64-linux"];
    boot.binfmt.registrations."aarch64-linux".fixBinary = true;

    services.openssh = {
      enable = true;
      settings.PasswordAuthentication = false;
    };

    networking.hosts."127.0.0.1" = [
      "jellyfin.vmtest.local"
      "auth.vmtest.local"
      "cryptpad.vmtest.local"
      "*.vmtest.local"
    ];
    programs.ssh.extraConfig = ''
      Host testvm
        Hostname 127.0.0.1
        Port 2222
        StrictHostKeyChecking no
        UserKnownHostsFile /dev/null
    '';

    services.atd.enable = true;
    # Disabled: fwupd's firmware probe (GET_REPORT) against the Framework
    # Audio Expansion Card times out and triggers the upstream UAC2 clock
    # negotiation bug (see FrameworkComputer/SoftwareFirmwareIssueTracker
    # #161/#203). If you're reading this a year+ later, try re-enabling it;
    # the upstream fix is expected to land eventually.
    # mkForce because the framework-16 hardware module enables it.
    services.fwupd.enable = true;
    # services.mainsail.enable = true;
    # services.moonraker.enable = true;

    services.udev.extraRules = ''
      ACTION=="add", SUBSYSTEM=="serio", KERNEL=="serio0", ATTR{power/wakeup}="disabled"
    '';

    # Container runtime for the cococoir "NixOS-in-OCI" spike (arion
    # full-NixOS). Podman with the docker-compatible socket, since
    # docker + cgroupsv2 can't run a full NixOS guest. waydroid stays
    # off.
    virtualisation.waydroid.enable = true;
    # linuxPackages_latest (7.3.6) ships no legacy iptables tables, so the
    # default iptables net script fails. The nftables build uses nf_tables.
    virtualisation.waydroid.package = pkgs.waydroid-nftables;
    virtualisation.podman = {
      enable = true;
      dockerSocket.enable = true;
      defaultNetwork.settings.dns_enabled = true;
    };
    services.tailscale.enable = true;

    networking.networkmanager = {
      enable = true;
      dns = "systemd-resolved";
    };

    services.resolved = {
      enable = true;
      settings.Resolve.DNS = ["1.1.1.1" "1.0.0.1"];
    };

    hardware.enableAllFirmware = true;
    # boot.kernelPackages = pkgs.unstable.linuxPackages_latest;
    boot.kernelPackages = pkgs.linuxPackages_latest;

    boot.kernel.sysctl."net.ipv4.ip_unprivileged_port_start" = 80;

    # time.timeZone = "America/Los_Angeles";
    time.timeZone = "America/Denver";
    programs.dconf.enable = true;
    services.gnome.gnome-keyring.enable = true;

    # Autodiscover printers
    services.avahi = {
      enable = true;
      nssmdns4 = true;
      openFirewall = true;
    };

    services.printing = {
      enable = true;
      drivers = with pkgs; [
        cups-filters
        cups-browsed
      ];
    };
    services.upower.enable = true;
    services.pulseaudio.enable = false;
    security.rtkit.enable = true;
    services.pipewire = {
      enable = true;
      # 1.6.6 crashes (SIGBUS in spa_alsa_write) when a USB audio card is
      # hot-unplugged; keep pipewire/wireplumber matched from unstable.
      package = pkgs.unstable.pipewire;
      alsa.enable = true;
      alsa.support32Bit = true;
      pulse.enable = true;
      wireplumber.package = pkgs.unstable.wireplumber;
    };

    programs.fish.enable = true;

    programs.nix-index-database.comma.enable = true;

    nixpkgs.config.permittedInsecurePackages = [
      "libsoup-2.74.3"
      "electron-38.8.4"
      "electron-39.8.10"
      "electron-41.9.1"
    ];

    nix = {
      distributedBuilds = true;
      buildMachines = [
        # {
        #   # Log in as the unprivileged `nicole` user rather than root; the
        #   # nix-daemon (root) authenticates with a dedicated, builder-only key.
        #   hostName = "vermissian";
        #   protocol = "ssh-ng";
        #   sshUser = "nicole";
        #   sshKey = "/home/nicole/.ssh/id_ed25519_nix_builder";
        #   # base64 of vermissian's ed25519 host key, so root's known_hosts
        #   # isn't required on every building machine.
        #   publicHostKey = "dmVybWlzc2lhbiBzc2gtZWQyNTUxOSBBQUFBQzNOemFDMWxaREkxTlRFNUFBQUFJRzRKU2tnSk5JNnRsdDA3NDlBT2c2NUdsOWJ3WVl1MFRqd3JXOVpKa0M1cQo=";
        #   system = "x86_64-linux";
        #   maxJobs = 16;
        #   supportedFeatures = ["nixos-test" "benchmark" "big-parallel"];
        # }
      ];
      settings.trusted-users = ["root"];
      extraOptions = ''
        experimental-features = nix-command flakes
        extra-substituters = https://devenv.cachix.org
        extra-trusted-public-keys = devenv.cachix.org-1:w1cLUi8dv3hnoSPGAuibQv+f9TZLr6cv/Hm9XgU50cw=
      '';
    };
  };
}
