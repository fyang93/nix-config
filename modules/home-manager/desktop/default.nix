{ pkgs, ... }:
{
  imports = [
    # ../custom
    ./terminal
    ./fcitx5
    ./xdg.nix
    ./obs.nix
    ./mpv.nix
  ];

  home.packages = with pkgs; [
    # browser
    google-chrome

    # work
    herdr-desktop
    wechat
    remmina
  ];
}
