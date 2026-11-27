{...}: {
  flake.modules.homeManager.firefox = {
    pkgs,
    config,
    ...
  }: {
    programs.firefox = {
      configPath = "${config.xdg.configHome}/mozilla/firefox";
      enable = true;
      profiles.default = {
        isDefault = true;
        extensions.packages = with pkgs.nur.repos.rycee.firefox-addons; [
          # Adblockers/Enhancers
          ublock-origin
          sponsorblock
          bitwarden
          return-youtube-dislikes
          # Misc Productivity
          aw-watcher-web
          clearurls
          react-devtools
          onetab
          # Anti-Addiction Tools
          youtube-recommended-videos
          dearrow
          leechblock-ng
          # monochromate
          # tabliss
        ];
        settings = {
          "xpinstall.signatures.required" = false;
          "dom.webgpu.enabled" = true;
          # Keep Firefox's resident set in check on this 7 GiB machine: cap
          # content processes and unload long-idle tabs under memory pressure.
          "dom.ipc.processCount" = 4;
          "browser.tabs.unloadOnLowMemory" = true;
          "browser.tabs.min_inactive_duration_before_unload" = 600000;
          "browser.sessionstore.interval" = 300000;
          "extensions.autoDisableScopes" = 0;
          "extensions.activeThemeID" = "firefox-compact-dark@mozilla.org";
          # Let Firefox Sync transfer extension settings (LeechBlock etc.) without
          # letting it install/disable the home-manager-managed extensions.
          "services.sync.engine.addons" = false;
          "datareporting.healthreport.uploadEnabled" = false;
          "datareporting.policy.dataSubmissionEnabled" = false;
          "toolkit.telemetry.enabled" = false;
          "toolkit.telemetry.unified" = false;
          "browser.ping-centre.telemetry" = false;
        };
      };
    };
  };
}
