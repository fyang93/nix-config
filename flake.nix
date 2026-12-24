rec {
  description = "NixOS Flake (Migrated to flake-parts)";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    flake-parts.url = "github:hercules-ci/flake-parts";
    nixos-wsl = {
      url = "github:nix-community/NixOS-WSL/main";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      # Keep Home Manager aligned with the selected NixOS release.
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # daeuniverse.url = "github:daeuniverse/flake.nix";
  };

  outputs =
    inputs@{ flake-parts, ... }:
    let
      secrets = builtins.fromTOML (builtins.readFile ./secrets.toml);
    in
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
      ];

      imports = [
        ./parts/nixos.nix
        ./parts/home.nix
      ];

      _module.args = { inherit secrets nixConfig; };
    };

  nixConfig = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];
    # Keep cache.nixos.org (priority 40) and any user-configured caches.
    extra-substituters = [
      "https://nix-community.cachix.org"
      "https://mirrors.tuna.tsinghua.edu.cn/nix-channels/store?priority=50"
      "https://mirrors.ustc.edu.cn/nix-channels/store?priority=51"
      "https://mirror.sjtu.edu.cn/nix-channels/store?priority=52"
    ];
    extra-trusted-public-keys = [
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
    ];
  };
}
