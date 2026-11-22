#!/usr/bin/env bash
set -euo pipefail
export PATH="$HOME/.local/bin:$PATH"
unset LD_LIBRARY_PATH
state=$(hyprctl -j getoption animations:enabled | jq -er '.int | select(. == 0 or . == 1)')
next=$((1-state))
hyprctl keyword animations:enabled "$next" >/dev/null
if [[ "$next" == 0 ]]; then
    message='❌Animations disabled'
else
    message='✅Animations enabled'
fi
notify-send -a Hyprland -t 2500 'Animations' "$message" || true
