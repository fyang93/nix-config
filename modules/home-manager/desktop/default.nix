{ pkgs, ... }:
{
  imports = [
    ./terminal
    ./fcitx5
    ./xdg.nix
    ./obs.nix
    ./mpv.nix
  ];

  # On COSMIC, WeChat's emoji picker fails to open with its Wayland default
  # (text-input-unstable-v3). Use Fcitx only for WeChat, not all Qt apps.
  xdg.desktopEntries.wechat = {
    name = "WeChat";
    icon = "wechat";
    exec = "env QT_IM_MODULE=fcitx ${pkgs.wechat}/bin/wechat %U";
    categories = [ "Utility" ];
    startupNotify = true;
    settings."Name[zh_CN]" = "微信";
  };

  home.packages = with pkgs; [
    # browser
    google-chrome

    # work
    herdr-desktop
    wechat
    remmina
  ];
}
