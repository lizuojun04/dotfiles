#!/usr/bin/env bash
set -euo pipefail

# The AMD and NVIDIA drivers can register their eDP connectors in either order.
panel=$(hyprctl -j monitors | jq -r 'first(.[] | select(.disabled != true) | .name | select(startswith("eDP-"))) // empty')
if [[ -z $panel ]]; then
    if [[ ${1:-} == screenshot ]]; then
        notify-send "Screenshot" "No active laptop display found."
        exit 1
    fi
    exit 0
fi

case ${1:-} in
    workspace)
        hyprctl keyword workspace "1, monitor:$panel" >/dev/null
        # Workspace 1 may already exist on the external screen at login.
        if hyprctl -j workspaces | jq -e --arg panel "$panel" 'any(.[]; .id == 1 and .monitor != $panel)' >/dev/null; then
            hyprctl dispatch moveworkspacetomonitor "1 $panel" >/dev/null
        fi
        ;;
    screenshot)
        exec "$(dirname -- "$0")/ScreenshotWithSatty.sh" "$panel"
        ;;
    *)
        echo "Usage: LaptopPanel.sh {workspace|screenshot}" >&2
        exit 2
        ;;
esac
