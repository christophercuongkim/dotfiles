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
{ config, ... }:
let
  username = config.username;
in
{
  flake.modules.nixos.logind = { pkgs, ... }:
    let
      # Backstop for a closed lid that logind did not act on. logind handles
      # the common case itself: with the lid closed it hibernates as soon as
      # the external display goes away (seen 2026-12-01). It does nothing
      # while the keep-awake toggle (toggle-lid.sh) holds its inhibitor, and
      # on 2026-11-16 the journal shows "Lid closed" with no sleep after it
      # and the machine awake in a backpack for 35 minutes, cause unknown.
      # This loop covers those.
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

      # Runs dpms.sh in the user's Hyprland session from a system unit.
      # Exits quietly when no Hyprland is running.
      externalsDpms = pkgs.writeShellScript "externals-dpms" ''
        export XDG_RUNTIME_DIR=/run/user/$(id -u)
        sig=$(ls -t "$XDG_RUNTIME_DIR/hypr" 2>/dev/null | head -1)
        [ -n "$sig" ] || exit 0
        export HYPRLAND_INSTANCE_SIGNATURE=$sig
        exec "$HOME/.config/hypr/scripts/dpms.sh" "$@"
      '';
    in
    {
      # Turn the external monitors off before any sleep and back on after.
      # amdgpu fails to restore the dock's two video streams on resume and
      # leaves a monitor black until the dock moves to another USB-C port
      # (CHR-582, 2026-12-13 after suspend and 2026-12-14 after hibernate).
      # With the streams already off there is nothing to restore.
      #
      # A system unit, not hypridle's before_sleep_cmd, because the idle
      # toggle (toggle-idle.sh) stops hypridle and the hook with it.
      # ExecStop runs after resume, when sleep.target stops.
      systemd.services.externals-off-for-sleep = {
        description = "Turn external monitors off before sleep and on after resume";
        wantedBy = [ "sleep.target" ];
        before = [ "sleep.target" ];
        unitConfig.StopWhenUnneeded = true;
        path = [ "/run/current-system/sw" ];
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
          User = username;
          ExecStart = "-${externalsDpms} off external";
          ExecStop = "-${externalsDpms} on external";
        };
      };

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

      # Wait before hibernating so a dock unplug finishes tearing down first.
      # logind hibernates within 100 ms of the dock going away when the lid is
      # already closed. 2026-12-01: entry 1.3 s after the unplug hung with the
      # machine powered on; entry 4 s after an unplug worked. One sample each,
      # so raise this if it hangs again.
      systemd.services.systemd-hibernate.serviceConfig.ExecStartPre =
        "${pkgs.coreutils}/bin/sleep 4";

      # Without this, polkit refuses the watchdog's --check-inhibitors=no
      # ("does not allow root to ignore inhibitors", 2026-12-01).
      security.polkit.extraConfig = ''
        polkit.addRule(function(action, subject) {
          if (action.id == "org.freedesktop.login1.hibernate-ignore-inhibit" &&
              subject.user == "root") {
            return polkit.Result.YES;
          }
        });
      '';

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
