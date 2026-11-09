# herdr terminal multiplexer (tmux alternative with AI-agent awareness)
#
# Config lives in .config/herdr/config.toml and is symlinked in symlinks.nix.
# herdr keeps its own state (session.json, logs) next to the config, so only
# the config file is symlinked, not the whole directory.
{ ... }:
{
  flake.modules.nixos.herdr = { pkgs, ... }: {
    environment.systemPackages = with pkgs; [ herdr ];
  };
}
