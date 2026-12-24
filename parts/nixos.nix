{
  inputs,
  secrets,
  nixConfig,
  ...
}:
let
  commonArgs = {
    username = "yang";
    inherit nixConfig;
  };
in
{
  flake.nixosConfigurations = {
    wsl = inputs.nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      specialArgs = commonArgs;
      modules = [
        inputs.nixos-wsl.nixosModules.default
        ../hosts/wsl
        ../modules/nixos/minimal
        ../modules/nixos/users/yang.nix
      ];
    };
    nas = inputs.nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      specialArgs = commonArgs // { inherit secrets; };
      modules = [
        ../hosts/nas
        ../modules/nixos/common/graphics.nix
        ../modules/nixos/common/networkmanager
        ../modules/nixos/minimal
        ../modules/nixos/desktop
        ../modules/nixos/users/yang.nix
        ../modules/nixos/users/guest.nix
      ];
    };
    home = inputs.nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      specialArgs = commonArgs // { inherit secrets; };
      modules = [
        ../hosts/home
        ../modules/nixos/common/graphics.nix
        ../modules/nixos/common/nvidia.nix
        ../modules/nixos/common/bluetooth.nix
        ../modules/nixos/common/gaming.nix
        ../modules/nixos/common/networkmanager
        ../modules/nixos/common/virtualisation
        ../modules/nixos/minimal
        ../modules/nixos/desktop
        ../modules/nixos/users/yang.nix
      ];
    };
  };
}
