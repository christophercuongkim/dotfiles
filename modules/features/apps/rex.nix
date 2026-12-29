# Rex server (CHR-583)
#
# A terminal whose sessions live on a server. rex-rune (apps/terminals.nix) is
# only a client: its local host entry needs a server on this machine's socket,
# /run/user/1000/rex/server.sock. This runs one as a user service, with no
# root daemon. The same setup is on nixvps and commodore-64
# (chriskim-nix-vps, modules/features/rex.nix).
{ config, inputs, ... }:
{
  flake.modules.nixos.rex = { pkgs, ... }:
    let
      rex = inputs.rex.packages.${pkgs.stdenv.hostPlatform.system}.rex;
    in
    {
      home-manager.users.${config.username} = {
        imports = [ inputs.rex.homeManagerModules.default ];
        programs.rex.enable = true;
        services.rex.enable = true;
        # The module adds its ssh guard through home-manager's programs.ssh.
        # ~/.ssh/config here is a symlink from dotfiles, so the guard is in
        # the system config below.
        programs.rex.sshGuard = false;
      };
      # Rex's guard: ssh from a Rex terminal to a host with no xterm-rex
      # terminfo entry announces xterm-256color, so curses programs work there.
      programs.ssh.extraConfig = "Include ${rex}/share/rex/ssh_config.d/50-rex.conf";
    };
}
