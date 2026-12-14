{
  description = "Smells Strongly of Oranges";

  outputs = inputs: inputs.flake-parts.lib.mkFlake {inherit inputs;} (inputs.import-tree ./modules);

  inputs = {
    nixpkgs = {
      url = "github:nixos/nixpkgs/nixos-26.11";
    };
    # Waybar built from ~/Documents/forks/Waybar (branch feat/display-volume-as-db),
    # which adds the {volume_db} format token to the pulseaudio module so the bar can
    # show the level in dB. Temporary: drop once it lands upstream + in nixpkgs.
    # Path input, so that directory must exist wherever this flake is evaluated.
    waybar-fork.url = "github:cappuccinocosmico/Waybar/feat/display-volume-as-db";

    nixpkgs-unstable = {
      url = "github:nixos/nixpkgs/nixos-unstable";
    };

    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-darwin = {
      url = "github:nix-darwin/nix-darwin/nix-darwin-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    hardware.url = "github:NixOS/nixos-hardware";

    rust-overlay = {
      url = "github:oxalica/rust-overlay";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };

    nix-vscode-extensions = {
      url = "github:nix-community/nix-vscode-extensions";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nvf = {
      url = "github:notashelf/nvf";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    spacebar = {
      url = "github:cmacrae/spacebar/v1.4.0";
      # No nixpkgs follows: spacebar v1.4.0 uses darwin.apple_sdk, which was
      # removed in nixpkgs 26.05; its own pinned nixpkgs still provides it.
    };

    import-tree = {
      url = "github:vic/import-tree";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nur = {
      url = "github:nix-community/nur";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    vpn-confinement = {
      url = "github:Maroka-chan/VPN-Confinement";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    mesh-client = {
      url = "github:Colorado-Mesh/mesh-client";
    };

    # BEGIN LLM GENERATED CODE CHANGE
    # Keep amon-sul on the OS nixpkgs it already runs while updating fortress.
    nixpkgs-amon.url = "github:nixos/nixpkgs/e554fab72f81915600f3f449b786fd9af40439a5";
    fortress = {
      url = "git+https://codeberg.org/proletariat/fortress?ref=llmg-get-it-working-locally-on-a-test-machine";
      inputs.nixpkgs.follows = "nixpkgs-amon";
    };
    # END LLM GENERATED CODE CHANGE
  };
}
