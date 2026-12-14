# Provides custom packages as flake outputs.
{ inputs, ... }:
{
  perSystem = { pkgs, system, ... }: {
    packages = {
      waybar = inputs.waybar.packages.${system}.waybar;
    };
  };
}
