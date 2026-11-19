#!/usr/bin/env bash
set -euo pipefail
# Waybar 0.9.24 retains old JSON values on SIGUSR2; restart to reread them.
exec 9>"${XDG_RUNTIME_DIR:?}/waybar-reload.lock"
flock -n 9 || exit 0
pkill -TERM -u "$UID" -x waybar || true
for ((i=0; i<50; i++)); do
    pgrep -u "$UID" -x waybar >/dev/null || break
    sleep 0.1
done
if pgrep -u "$UID" -x waybar >/dev/null; then
    echo 'Waybar has not exited; please check its process before restarting.' >&2
    exit 1
fi
mkdir -p "$HOME/.local/state/waybar"
nohup "$HOME/.config/waybar/scripts/start.sh" \
    >"$HOME/.local/state/waybar/waybar.log" 2>&1 9>&- &
