# Lid switch policy: closing the lid hibernates at once.
#
#   battery, no external display  -> hibernate
#   AC, no external display       -> hibernate
#   external display connected    -> ignore (clamshell mode keeps working)
#
# Hibernate, not suspend, because a suspended laptop can wake inside a bag
# (the lid Hall sensor is a wake source and a magnet can flip it) and a
# powered-off one cannot. Resume uses boot.resumeDevice / the swap partition
# (see hosts/AppleII-hardware.nix).
{ ... }:
{
  flake.modules.nixos.logind = { pkgs, ... }:
    let
      # logind acts on the lid only at the moment it closes. If that moment is
      # skipped, nothing asks again: the lid was closed while a monitor was
      # still plugged in and the cable pulled afterwards, or the keep-awake
      # toggle (toggle-lid.sh) was left on. On 2026-11-16 the journal shows
      # "Lid closed" with no sleep after it and the machine awake in a
      # backpack for 35 minutes. This loop is the second ask.
      #
      # It overrides inhibitors on purpose. Keep-awake with the lid closed
      # still works when an external display is connected.
      lidWatchdog = pkgs.writeShellScript "lid-closed-watchdog" ''
        ticks=0
        while sleep 30; do
          external=no
          for c in /sys/class/drm/card*-*; do
            case "$c" in *-eDP-*) continue ;; esac
            [ "$(cat "$c/status" 2>/dev/null)" = connected ] && external=yes
          done

          if grep -q closed /proc/acpi/button/lid/*/state 2>/dev/null && [ "$external" = no ]; then
            ticks=$((ticks + 1))
          else
            ticks=0
          fi

          # 4 ticks of 30s = closed and awake for 2 minutes.
          if [ "$ticks" -ge 4 ]; then
            echo "lid closed for 2 minutes with no external display and still awake, hibernating"
            systemctl hibernate --check-inhibitors=no || echo "hibernate request failed"
            ticks=0
          fi
        done
      '';
    in
    {
      services.logind.settings.Login = {
        HandleLidSwitch = "hibernate";
        HandleLidSwitchExternalPower = "hibernate";
        HandleLidSwitchDocked = "ignore";
      };

      # Write the image then power off (S5). The kernel default "platform"
      # (ACPI S4) fails to enter on this Framework/AMD board: the screen
      # blanks but the machine stays powered and no image is written
      # ("PM: Image not found" on next boot). "shutdown" mode is reliable.
      systemd.sleep.settings.Sleep.HibernateMode = "shutdown";

      systemd.services.lid-closed-watchdog = {
        description = "Hibernate when the lid stays closed and the machine stays awake";
        wantedBy = [ "multi-user.target" ];
        serviceConfig = {
          ExecStart = lidWatchdog;
          Restart = "always";
        };
      };
    };
}
