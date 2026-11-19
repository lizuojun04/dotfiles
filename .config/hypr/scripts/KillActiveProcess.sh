#!/usr/bin/env bash
# Preserve the old shortcut's behavior: SIGTERM to the active window's process.
set -euo pipefail
export PATH="$HOME/.local/bin:$PATH"
active_pid=$(hyprctl -j activewindow | jq -r '.pid // empty')
# An empty workspace must never turn into a signal to PID 0 / a process group.
[[ "$active_pid" =~ ^[0-9]+$ ]] && (( active_pid > 1 )) || exit 0
kill -TERM -- "$active_pid"
