{inputs, ...}: {
  flake.nixosConfigurations.idol = inputs.nixpkgs.lib.nixosSystem {
    system = "x86_64-linux";
    modules = [
      inputs.self.modules.nixos.base
      inputs.self.modules.nixos.common
      inputs.self.modules.nixos.general
      inputs.home-manager.nixosModules.home-manager
      {
        home-manager.useUserPackages = true;
        home-manager.useGlobalPkgs = true;
      }
      inputs.self.modules.nixos.users-nicole
      inputs.self.modules.nixos.sway
      inputs.self.modules.nixos.gaming
      inputs.self.modules.nixos.audio-multi-output
      inputs.self.modules.nixos.audio-soft-mixer
      inputs.self.modules.nixos.display-greetd
      inputs.hardware.nixosModules.framework-16-amd-ai-300-series
      inputs.self.modules.nixos.ollama
      # inputs.fortress.nixosModules.applier
      {
        # The fortress package takes `crane` as an argument; the host
        # keeps limonene's nixpkgs, so supply just that overlay.
        nixpkgs.overlays = [
          (final: prev: {crane = inputs.fortress.inputs.crane;})
        ];
        # fortress.applier.enable = true;
        # Local ingress listeners; firewall is a host fact (system-manager
        # evaluates networking.* but cannot apply it).
        networking.firewall.interfaces.wlp191s0.allowedTCPPorts = [80 443];
        # END LLM GENERATED CODE CHANGE
      }
      # inputs.hardware.nixosModules.common-cpu-amd
      # inputs.hardware.nixosModules.common-cpu-amd-pstate
      # inputs.hardware.nixosModules.common-gpu-amd
      # inputs.hardware.nixosModules.common-pc-ssd
      ../../hardware/idol.nix
      {
        limonene.autologinUser = "nicole";
        limonene.defaultSession = "sway";

        home-manager.users.nicole.imports = [inputs.self.modules.homeManager.nicole-desktop];

        networking.hostName = "idol";

        systemd = {
          oomd = {
            enableRootSlice = true;
            enableUserSlices = true;
            # Global oomd default (see oomd.conf(5)); slices without their own
            # duration inherit this. 30s was too eager on a 7 GiB machine.
            settings.OOM.DefaultMemoryPressureDurationSec = "60s";
          };
          # Only kill the session after sustained, near-total pressure. With
          # the default 80%/30s, a weekly nix-gc spike was enough to take out
          # the whole desktop session (see journal 2026-11-23 00:06).
          slices."user".sliceConfig.ManagedOOMMemoryPressureLimit = "90%";
        };
        # 7 GiB of RAM: let zram hold as much anonymous memory as it can
        # (zstd, ~3-4:1) instead of spilling to the LUKS disk swap early.
        zramSwap = {
          enable = true;
          memoryPercent = 100;
        };
        # zram is RAM-backed, so swapping is cheap and evicting page cache is
        # not; page-cluster 0 avoids useless read-around on zram.
        boot.kernel.sysctl = {
          "vm.swappiness" = 150;
          "vm.page-cluster" = 0;
        };

        boot.initrd.luks.devices."luks-099e44df-0372-4808-bf9a-74f2dba56f71".device = "/dev/disk/by-uuid/099e44df-0372-4808-bf9a-74f2dba56f71";
      }
    ];
    specialArgs = {inherit inputs;};
  };
}
