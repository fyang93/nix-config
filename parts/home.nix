{ inputs, secrets, ... }:
let
  yangGit = {
    programs.git.settings.user.email = "norepfy@gmail.com";
  };
in
{
  flake.homeConfigurations = {
    "amy@mac" = inputs.home-manager.lib.homeManagerConfiguration {
      pkgs = inputs.nixpkgs.legacyPackages."aarch64-darwin";
      extraSpecialArgs = {
        username = "bytedance";
        inherit secrets inputs;
      };
      modules = [
        ../modules/home-manager/minimal
        ../modules/home-manager/core/shell/zsh-fish.nix
        {
          home.homeDirectory = "/Users/bytedance";
          programs.git.settings.user = {
            name = "amy";
            email = "shixiaoyuamy@gmail.com";
          };
        }
      ];
    };
    "deck@steamdeck" = inputs.home-manager.lib.homeManagerConfiguration {
      pkgs = inputs.nixpkgs.legacyPackages."x86_64-linux";
      extraSpecialArgs = {
        username = "deck";
        inherit secrets inputs;
      };
      modules = [
        { programs.git.settings.user.email = "deck@steamdeck"; }
        ../modules/home-manager/minimal
        ../modules/home-manager/core/shell/bash-fish.nix
      ];
    };
    "yang@nii" = inputs.home-manager.lib.homeManagerConfiguration {
      pkgs = inputs.nixpkgs.legacyPackages."x86_64-linux";
      extraSpecialArgs = {
        username = "yang";
        inherit secrets inputs;
      };
      modules = [
        yangGit
        ../modules/home-manager/core
        ../modules/home-manager/core/shell/bash-fish.nix
        {
          home.sessionVariables = {
            EDITOR = "vim";
            HF_HOME = "$HOME/link/.cache/huggingface";
            UV_TOOL_DIR = "$HOME/.local/share/uv/tools";
            UV_PYTHON_INSTALL_DIR = "$HOME/.local/share/uv/python";
          };
        }
      ];
    };
    "yang@wsl" = inputs.home-manager.lib.homeManagerConfiguration {
      pkgs = inputs.nixpkgs.legacyPackages."x86_64-linux";
      extraSpecialArgs = {
        username = "yang";
        inherit secrets inputs;
      };
      modules = [
        yangGit
        ../modules/home-manager/minimal
      ];
    };
    "yang@home" = inputs.home-manager.lib.homeManagerConfiguration {
      pkgs = inputs.nixpkgs.legacyPackages."x86_64-linux";
      extraSpecialArgs = {
        username = "yang";
        inherit secrets inputs;
      };
      modules = [
        yangGit
        ../modules/home-manager/minimal
        ../modules/home-manager/desktop
        ({ pkgs, ... }: {
          home.packages = with pkgs; [
            cloudflared
            wemeet
            feishu
            whatsapp-electron
	    godot
	    blender
	    ffmpeg
            (callPackage ../packages/tern { })
          ];
        })
      ];
    };
    "yang@nas" = inputs.home-manager.lib.homeManagerConfiguration {
      pkgs = inputs.nixpkgs.legacyPackages."x86_64-linux";
      extraSpecialArgs = {
        username = "yang";
        inherit secrets inputs;
      };
      modules = [
        yangGit
        ../modules/home-manager/minimal
        ../modules/home-manager/desktop
      ];
    };
    "guest@nas" = inputs.home-manager.lib.homeManagerConfiguration {
      pkgs = inputs.nixpkgs.legacyPackages."x86_64-linux";
      extraSpecialArgs = {
        username = "guest";
        inherit secrets inputs;
      };
      modules = [
        { programs.git.settings.user.email = "guest@mail.com"; }
        ../modules/home-manager/minimal
      ];
    };
  };
}
