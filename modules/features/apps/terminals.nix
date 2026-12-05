# Terminal emulators
{ inputs, ... }:
{
  flake.modules.nixos.terminals = { pkgs, ... }: {
    environment.systemPackages = with pkgs; [
      kitty
      ghostty
      # Client only: it attaches to a Rex server and does not install one.
      inputs.rex-rune.packages.${pkgs.stdenv.hostPlatform.system}.default
    ];
  };

  # Kitty is required for default Hyprland config
  flake.modules.homeManager.terminals = {
    programs.kitty.enable = true;
  };
}
