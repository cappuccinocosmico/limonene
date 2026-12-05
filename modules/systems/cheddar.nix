{inputs, ...}: {
  flake.darwinConfigurations.cheddar = inputs.nix-darwin.lib.darwinSystem {
    system = "aarch64-darwin";
    modules = [
      inputs.self.modules.darwin.darwinWm
      inputs.home-manager.darwinModules.home-manager
      inputs.self.modules.darwin.users-brad
      inputs.self.modules.darwin.users-nicole
      inputs.self.modules.darwin.homebrew
      {
        nixpkgs.overlays = [
          inputs.rust-overlay.overlays.default
          # Same unstable overlay as linux-workstation: shared home-manager
          # features (languages, cli-tools) reference pkgs.unstable.
          (final: prev: {
            unstable = import inputs.nixpkgs-unstable {
              inherit (final) system config;
            };
          })
          (final: prev: {
            mcp-nixos = prev.mcp-nixos.overridePythonAttrs (old: {
              doCheck = false;
            });
          })
        ];

        nix.enable = false;

        environment.systemPackages = [
          inputs.nixpkgs.legacyPackages.aarch64-darwin.pkg-config
          inputs.nixpkgs.legacyPackages.aarch64-darwin.openssl
        ];

        environment.shellAliases = {
          nrs = "sudo darwin-rebuild switch --flake /Users/nicole/limonene#cheddar";
        };

        nixpkgs.config.allowUnfree = true;

        system.primaryUser = "nicole";

        home-manager.useGlobalPkgs = true;
        home-manager.backupFileExtension = "backup";

        system.stateVersion = 5;
      }
    ];
    specialArgs = {inherit inputs;};
  };
}
