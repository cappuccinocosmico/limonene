{inputs, ...}: {
  flake.modules.darwin.users-nicole = {
    users.users.nicole = {
      name = "nicole";
      home = "/Users/nicole";
    };

    home-manager.users.nicole = {
      config,
      lib,
      ...
    }: {
      imports = [
        inputs.self.modules.homeManager.userCommon
        inputs.self.modules.homeManager.opencode
      ];

      home.sessionVariables = {
        NIXPKGS_ALLOW_UNFREE = "1";
        PNPM_HOME = "$HOME/.binaries/pnpm";
        SHELL = lib.getExe config.limonene.defaultShell;
      };

      home.sessionPath = [
        "$HOME/.binaries/pnpm"
      ];

      programs.fish = {
        shellInit = ''
          fish_add_path /run/current-system/sw/bin
          fish_add_path /nix/var/nix/profiles/default/bin
        '';
      };

      programs.git = {
        enable = true;
        lfs.enable = false;
        settings = {
          user = {
            name = "Nicole Venner";
            email = "nvenner@protonmail.ch";
          };
          init.defaultBranch = "main";
          pull.rebase = true;
        };
      };

      home = {
        username = "nicole";
        homeDirectory = "/Users/nicole";
        stateVersion = "25.05";
      };
    };
  };
}
