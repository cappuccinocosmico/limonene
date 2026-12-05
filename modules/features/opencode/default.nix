{inputs, ...}: {
  flake.modules.homeManager.opencode = {
    config,
    lib,
    pkgs,
    ...
  }: let
    cfg = config.limonene.opencode;

    # Helper to build the fish init snippet for a single secret.
    mkFishInit = varName: ''
      if test -f "${config.sops.secrets.${varName}.path}"
        set -gx ${varName} (cat "${config.sops.secrets.${varName}.path}")
      end
    '';

    # Every runtime plugin lives in one npm project so the (large) OpenCode SDK
    # dependency tree is shared instead of duplicated per plugin.
    #
    # To add/update a plugin, from modules/features/opencode/plugins:
    #   ./update.sh <plugin>@<version>   # adds the dep and refreshes npmDepsHash
    # The dependency names in package.json are exactly the plugin set.
    pluginProject = pkgs.buildNpmPackage {
      pname = "opencode-plugins";
      version = "0.1.0";
      src = ./plugins;
      npmDepsHash = "sha256-LV0dDMrrVpCDhJH7WP6APON0/xaY5lxL8A8o9HF1ZCE=";
      dontNpmBuild = true;
    };

    pluginNames = builtins.attrNames (
      (builtins.fromJSON (builtins.readFile ./plugins/package.json)).dependencies or {}
    );

    pluginPath = name: "${pluginProject}/lib/node_modules/opencode-plugins/node_modules/${name}";

    # Plugins that only expose a TUI part belong in cli.json instead.
    # Add the name here after adding it to plugins/package.json.
    tuiPluginNames = [];
  in {
    options.limonene.opencode = {
      sopsFile = lib.mkOption {
        type = lib.types.path;
        default = ../../../secrets/nicole-secrets.yaml;
        description = "sops file holding the OpenCode provider keys.";
      };
      secretEnvVars = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [
          "OPENROUTER_API_KEY"
          "OPENCODE_ZEN_API_KEY"
        ];
        description = "sops keys exported into the fish shell as env vars.";
      };
    };

    imports = [inputs.sops-nix.homeManagerModules.sops];

    config = {
      sops.age.keyFile = "${config.home.homeDirectory}/.config/sops/age/keys.txt";

      # Generates the sops.secrets attrset from the list of names.
      sops.secrets = lib.genAttrs cfg.secretEnvVars (_: {
        sopsFile = cfg.sopsFile;
      });

      # Generates the fish shell exports for all listed secrets.
      programs.fish.interactiveShellInit = lib.concatStringsSep "\n" (map mkFishInit cfg.secretEnvVars);

      programs.opencode = {
        enable = true;
        package = pkgs.unstable.opencode;

        # OpenCode ships with its own JSON schemas; let the module validate both
        # generated config files at build time.
        validateFiles = {
          config = true;
          cli = true;
        };

        settings = {
          providers.ollama = {
            settings.baseURL = "http://vermissian:11434/v1";
            models.bonsai-2-64k = {
              name = "Bonsai 2 27B (64K ctx)";
              limit = {
                context = 65536;
                output = 8192;
              };
            };
          };

          # Absolute store paths, so OpenCode never hits the npm registry.
          plugins = map pluginPath pluginNames;
        };

        cli =
          {
            theme.name = "vercel";
            diffs.wrap = "word";
            session = {
              sidebar = "auto";
              scrollbar = false;
              thinking = "show";
              verbosity = "medium";
            };
            animations = true;
          }
          // lib.optionalAttrs (tuiPluginNames != []) {
            plugins = map pluginPath tuiPluginNames;
          };
      };
    };
  };
}
