{...}: {
  flake.modules.nixos.initrd-ssh = {
    config,
    lib,
    pkgs,
    ...
  }: {
    # Unlock LUKS over SSH during stage 1, so a headless box can be rebooted
    # without walking to its console. The passphrase still has to be typed, so
    # unlike a TPM keyslot the disk stays protected against someone who boots
    # the machine with their own kernel.

    boot.initrd.network = {
      enable = true;
      ssh = {
        enable = true;
        # Not 22: the real host key only exists on the encrypted root, so initrd
        # needs its own key, and two keys cannot share `host:22` in known_hosts.
        port = 2222;
        # Kept out of the repo and the nix store; generated below and appended
        # to the initrd on the ESP at every rebuild.
        hostKeys = ["/etc/secrets/initrd/ssh_host_ed25519_key"];
        # Any human with root on the running system has root in initrd. Keys
        # from keyFiles are unusable here: they live on the encrypted root.
        authorizedKeys = builtins.filter (key: !(lib.hasInfix "nix-builder" key)) (
          lib.concatMap (user: user.openssh.authorizedKeys.keys) (
            lib.filter (user: user.isNormalUser && lib.elem "wheel" user.extraGroups) (
              lib.attrValues config.users.users
            )
          )
        );
      };
    };

    # Stage-1 networkd copies the stage-2 network config, but NetworkManager
    # sets networking.useDHCP = false, so that copy is empty. DHCP any wired
    # link instead. WiFi is not available in initrd.
    boot.initrd.systemd.network.networks."20-wired-dhcp" = {
      matchConfig.Type = "ether";
      networkConfig.DHCP = "yes";
    };

    # nixpkgs includes no NIC drivers in the initrd by default. These cover the
    # Realtek/Intel/USB-C wired NICs here; if a box never answers on 2222, add
    # its driver to that host's hardware/*.nix.
    boot.initrd.availableKernelModules = ["r8169" "r8152" "e1000e" "igc" "virtio_net"];

    # Answer the LUKS prompt from an SSH session:
    #   ssh -p 2222 root@<host> systemd-tty-ask-password-agent --watch
    boot.initrd.systemd.extraBin.systemd-tty-ask-password-agent =
      lib.getExe' config.boot.initrd.systemd.package "systemd-tty-ask-password-agent";

    # The key must exist before switch-to-configuration installs the bootloader
    # (that is when the initrd and its secrets are written), and a pre-switch
    # check is the only hook that runs early enough. Otherwise a rebuild on a
    # remote box would silently produce an initrd that cannot start sshd.
    system.preSwitchChecks.initrd-ssh-host-key = ''
      ${pkgs.coreutils}/bin/install -d -m 700 /etc/secrets/initrd
      if [ ! -e /etc/secrets/initrd/ssh_host_ed25519_key ]; then
        ${lib.getExe' pkgs.openssh "ssh-keygen"} -t ed25519 -N "" \
          -f /etc/secrets/initrd/ssh_host_ed25519_key
      fi
    '';
  };
}
