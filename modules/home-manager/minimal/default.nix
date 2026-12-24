{ pkgs, ... }:
{
  imports = [ ../core ];

  home.packages = with pkgs; [
    poppler-utils # pdftotext, pdfinfo, etc.

    # Archive
    zip
    unzip
    _7zz
  ];

  programs = {
    fish.shellAbbrs.y = "yazi";

    neovim = {
      enable = true;
      vimAlias = true;
      waylandSupport = pkgs.stdenv.hostPlatform.isLinux;
      extraConfig = ''
        set clipboard+=unnamedplus
      '';
    };

    yazi = {
      enable = true;
      enableFishIntegration = true;
    };
  };
}
