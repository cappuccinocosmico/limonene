{...}: {
  flake.modules.homeManager.opencode-brad = {
    config,
    ...
  }: {
    # Brad's own keys, but the shared opencode module (and its plugins) from userCommon.
    limonene.opencode = {
      sopsFile = ../../secrets/brad-secrets.yaml;
      secretEnvVars = ["OPENCODE_ZEN_API_KEY"];
    };

    # Regular install so new OSS models show up without a rebuild.
    home.sessionPath = ["$HOME/.opencode/bin"];

    # Read the key from the sops-decrypted file, so it never enters the shell environment.
    programs.opencode.settings.providers.go.settings.apiKey =
      "{file:${config.sops.secrets.OPENCODE_ZEN_API_KEY.path}}";
  };
}
