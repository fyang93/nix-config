{ username, lib, ... }:
{
  programs = {
    git = {
      enable = true;
      lfs.enable = true;
      settings.user.name = lib.mkDefault username;
    };

    gh = {
      enable = true;
      gitCredentialHelper = {
        enable = true;
      };
    };
  };
}
