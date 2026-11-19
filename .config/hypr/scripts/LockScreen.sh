#!/usr/bin/env bash
set -euo pipefail
export PATH="$HOME/.local/bin:$PATH"
unset LD_LIBRARY_PATH
pgrep -u "$UID" -x hyprlock >/dev/null && exit 0
exec "$HOME/.local/bin/hyprlock" --config "$HOME/.config/hypr/hyprlock.conf"
