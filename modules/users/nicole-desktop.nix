{ inputs, ... }: {
  flake.modules.homeManager.nicole-desktop = {lib, pkgs, ...}: {
    imports = [
      inputs.self.modules.homeManager.nicoleSway
      inputs.self.modules.homeManager.wallust
      inputs.self.modules.homeManager.desktopApps
      inputs.self.modules.homeManager.gaming
      inputs.self.modules.homeManager.music
      inputs.self.modules.homeManager.easyeffects
      inputs.self.modules.homeManager.firefox
      inputs.self.modules.homeManager.productivity
      inputs.self.modules.homeManager.githubNotifications
      inputs.self.modules.homeManager.olympus
      inputs.self.modules.homeManager.meshcore
    ];

    xdg.desktopEntries.cheogram = {
      name = "Cheogram";
      comment = "Phone calls, SMS, and MMS via JMP";
      exec = "${lib.getExe' pkgs.ungoogled-chromium "chromium"} --app=https://app.cheogram.com/";
      categories = ["Network" "Telephony"];
    };

    home.sessionVariables.TERMINAL = "kitty";
  };
}
