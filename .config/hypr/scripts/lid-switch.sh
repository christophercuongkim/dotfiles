#!/usr/bin/env bash
# Handle lid switch. Only disable eDP-1 when an external monitor is present;
# disabling the sole output leaves Hyprland unable to reliably re-enable it on
# lid open (black screen). With no external monitor, leave the display alone
# and let logind hibernate (see modules/features/power/logind.nix).

source "$(dirname "${BASH_SOURCE[0]}")/hypr-lib.sh"

action="$1"   # "close" or "open"

# Count monitors that are not the laptop panel.
externals=$(hyprctl monitors -j | jq -r '[.[] | select(.name != "eDP-1")] | length')

# Is lid-close hibernate inhibited? (toggle-lid.sh "Keep-awake ON")
lid_inhibited() {
    local pf="/tmp/lid-inhibit.pid"
    [[ -f "$pf" ]] && kill -0 "$(cat "$pf")" 2>/dev/null
}

case "$action" in
    close)
        if [ "$externals" -gt 0 ]; then
            # External present: fully disable panel so workspaces relocate.
            hypr_monitor_disable eDP-1
        elif lid_inhibited; then
            # Sole panel + keep-awake ON: logind won't hibernate, so leave the
            # panel on. Blanking here would strand a running machine black.
            # lid-closed-watchdog hibernates it after 2 minutes regardless.
            :
        else
            # Sole panel: dpms off (reliably restores), never disable.
            # logind hibernates right after.
            hypr_dpms off eDP-1
        fi
        ;;
    open)
        hypr_monitor eDP-1 preferred 0x0 1.5
        hypr_dpms on eDP-1
        ;;
esac
