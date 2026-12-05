{ inputs, ... }: {
  flake.modules.homeManager.brad-desktop = { config, pkgs, ... }: {
    imports = [
      inputs.self.modules.homeManager.desktopApps
      inputs.self.modules.homeManager.gaming
      inputs.self.modules.homeManager.music
      inputs.self.modules.homeManager.firefox
      inputs.self.modules.homeManager.vscode
    ];

    home.packages = [ pkgs.bitwarden-desktop pkgs.vscodium-fhs ];

    home.sessionVariables.TERMINAL = "kitty";
  };
}
