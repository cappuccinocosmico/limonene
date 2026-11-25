{...}: {
  flake.modules.homeManager.languages = {pkgs, ...}: {
    home.packages = with pkgs; [
      pkgs.unstable.whisperx
      ffmpeg
      # nix language development stuff:
      mcp-nixos

      # JavaScript/TypeScript
      tailwindcss_4
      pnpm
      bun

      # Julia
      julia

      # Python
      uv
      black
      prettierd
      pyright

      # Extra Git stuff
      git-town
      git-filter-repo

      # Zig
      zig

      # Java
      jdk

      # Lua
      lua

      # Lean theorem prover
      elan

      # Go Ecosystem
      go
      air
    ];
  };
}
