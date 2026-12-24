{ pkgs, username, lib, ... }:
{
  imports = [
    ./shell
    ./git.nix
  ];

  nixpkgs.config.allowUnfree = true;
  programs.home-manager.enable = true;

  home.packages = with pkgs; [
    ripgrep
    fd
    jq
    (callPackage ../../../packages/pi-auth { })

    just
    uv
    bun
    fnm

    herdr # Herdr TUI
  ];

  home.username = username;
  home.homeDirectory = lib.mkDefault "/home/${username}";

  home.stateVersion = "26.05";
}
