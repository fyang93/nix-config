{ pkgs, ... }:
{
  programs.steam = {
    enable = true;
    gamescopeSession.enable = true;
    remotePlay.openFirewall = true; # Open ports in the firewall for Steam Remote Play
    dedicatedServer.openFirewall = true; # Open ports in the firewall for Source Dedicated Server
    localNetworkGameTransfers.openFirewall = true; # Open ports in the firewall for Steam Local Network Game Transfers

    package = pkgs.steam.override {
      # https://github.com/NixOS/nixpkgs/issues/279893
      extraProfile = ''
        unset TZ

        if [ "''${XDG_CURRENT_DESKTOP:-}" = COSMIC ]; then
          # Steam uses SDL3 under Xwayland, which reports 96 DPI on COSMIC.
          if [ -z "''${SDL_VIDEO_X11_SCALING_FACTOR:-}" ]; then
            scale=$(${pkgs.cosmic-randr}/bin/cosmic-randr list --kdl | ${pkgs.gawk}/bin/awk '
              $1 == "output" { enabled = /enabled=#true/ }
              enabled && $1 == "scale" { scale = $2; if (!first) first = scale }
              enabled && $1 == "xwayland_primary" && $2 == "#true" { primary = scale }
              END { if (first) print primary ? primary : first }
            ')
            if [ -n "$scale" ]; then
              export SDL_VIDEO_X11_SCALING_FACTOR="$scale"
            fi
          fi

          # Xwayland supplies the cursor theme and size. Cosmic inherits Pop.
          export XCURSOR_PATH="${pkgs.cosmic-icons}/share/icons:${pkgs.pop-icon-theme}/share/icons''${XCURSOR_PATH:+:$XCURSOR_PATH}"
        fi
      '';
    };
  };

  programs.gamemode.enable = true;

  # Duckov: 9050
  networking.firewall.allowedTCPPorts = [ 9050 ];
  networking.firewall.allowedUDPPorts = [ 9050 ];
}
