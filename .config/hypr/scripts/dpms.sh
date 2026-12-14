#!/usr/bin/env bash
# dpms.sh <on|off|toggle> [monitor|external]
#
# "external" means every monitor except the laptop panel.
#
# Exists so hypridle.conf can drive DPMS without caring which Hyprland config
# manager is live. `hyprctl dispatch dpms off` is a Lua syntax error under a
# Lua config; hypr-lib.sh picks the right form.
source "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/hypr-lib.sh"
if [ "${2:-}" = external ]; then
    for m in $(hyprctl monitors -j | jq -r '.[] | select(.name != "eDP-1") | .name'); do
        hypr_dpms "$1" "$m"
    done
else
    hypr_dpms "$@"
fi
