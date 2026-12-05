{inputs, ...}: {
  flake.nixosConfigurations.junkmage = inputs.nixpkgs.lib.nixosSystem {
    system = "x86_64-linux";
    modules = [
      inputs.self.modules.nixos.linux-workstation
      inputs.self.modules.nixos.users-nicole
      inputs.self.modules.nixos.sway
      inputs.self.modules.nixos.display-greetd
      inputs.hardware.nixosModules.framework-12th-gen-intel
      ../../hardware/junkmage.nix
      {
        limonene.autologinUser = "nicole";
        limonene.defaultSession = "sway";

        home-manager.users.nicole.imports = [inputs.self.modules.homeManager.nicole-desktop];

        # Prevent overheating on framework
        services.throttled.enable = true;
        networking.hostName = "junkmage";
        networking.firewall.enable = false;
        system.stateVersion = "25.05";
      }
    ];
    specialArgs = {inherit inputs;};
  };
}
