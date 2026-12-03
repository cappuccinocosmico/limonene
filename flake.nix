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
      url = "github:nix-community/home-manager";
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

    # MeshCore LoRa client; nix-package branch adds a Linux package output
    # (flutter.buildFlutterApplication) consumed by modules/features/meshcore.nix.
    # No nixpkgs follows: the app's code needs a Flutter newer than 26.05's
    # flutter341 (ReorderableListView.onReorderItem), so it builds against its
    # own pinned nixpkgs-unstable (flutter 3.47.4).
    mesh-client = {
      url = "github:Colorado-Mesh/mesh-client";
    };

    # The fortress home-server product, consumed as a
    # module set (nixosModules.applier) plus its pkgs factory
    # (lib.mkPkgs). Deliberately does NOT follow limonene's nixpkgs:
    # the product pins nixos-unstable for its service versions
    # (e.g. Jellyfin 12), and lib.mkPkgs carries the jellarr/crane
    # build wiring the modules require. Only the baremetal boxes
    # (amon-sul, idol) import it; no other limonene module depends on
    # it.
    fortress = {
      # BEGIN LLM GENERATED CODE CHANGE
      # Track the runtime-migration branch until it merges: the applier host
      # module now declares the runtime identity (ADR-058 §11).
      url = "git+https://codeberg.org/proletariat/fortress?ref=replace-custom-wg-with-iroh";
      # END LLM GENERATED CODE CHANGE
    };
  };
}
