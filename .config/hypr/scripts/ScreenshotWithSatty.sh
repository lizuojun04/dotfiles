#!/usr/bin/env bash
set -euo pipefail

output=${1:?Usage: ScreenshotWithSatty.sh OUTPUT_NAME}

# Satty opens fullscreen. Remember the original window so its fullscreen mode
# can be restored when the editor closes.
window=$({ hyprctl -j activewindow || true; } 2>/dev/null)
address=$(jq -r '.address // empty' <<< "$window")
fullscreen=$(jq -r '.fullscreen // 0' <<< "$window")
fullscreen_client=$(jq -r '.fullscreenClient // 0' <<< "$window")

restore_window() {
    [[ $fullscreen =~ ^[123]$ ]] || return 0

    # The window might have been closed while Satty was open.
    current=$(hyprctl -j clients | jq -r --arg address "$address" \
        '.[] | select(.address == $address) | .fullscreen')
    [[ $current == 0 ]] || return 0

    hyprctl dispatch focuswindow "address:$address" >/dev/null
    focused=$(hyprctl -j activewindow | jq -r '.address // empty')
    [[ $focused == "$address" ]] || return 0
    hyprctl dispatch fullscreenstate "$fullscreen" "$fullscreen_client" >/dev/null
}

trap restore_window EXIT
grim -o "$output" -t ppm - | satty --filename - -c "$HOME/.config/satty/satty_config"
