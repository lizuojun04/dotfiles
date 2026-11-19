#!/usr/bin/env bash
set -euo pipefail
export PATH="$HOME/.local/bin:$PATH"
unset LD_LIBRARY_PATH

# Ubuntu 24.04 Waybar 0.9.24 expects Hyprland sockets under /tmp/hypr.
# Hyprland 0.52 stores them under XDG_RUNTIME_DIR/hypr instead.
if [[ "$(/usr/bin/waybar --version)" == *'0.9.24'* ]]; then
    : "${XDG_RUNTIME_DIR:?}" "${HYPRLAND_INSTANCE_SIGNATURE:?}"
    runtime_session="$XDG_RUNTIME_DIR/hypr/$HYPRLAND_INSTANCE_SIGNATURE"
    [[ -S "$runtime_session/.socket.sock" ]]
    if [[ ! -e /tmp/hypr ]]; then
        mkdir -m 700 /tmp/hypr
    fi
    [[ -d /tmp/hypr && ! -L /tmp/hypr && -O /tmp/hypr ]] || {
        echo 'Cannot safely create the legacy Hyprland socket path.' >&2
        exit 1
    }
    legacy_session="/tmp/hypr/$HYPRLAND_INSTANCE_SIGNATURE"
    if [[ ! -e "$legacy_session" && ! -L "$legacy_session" ]]; then
        ln -s "$runtime_session" "$legacy_session"
    fi
    [[ "$(readlink -f "$legacy_session")" == "$runtime_session" ]]
fi

exec /usr/bin/waybar -c "$HOME/.config/waybar/configs/waybar-pear-tree" \
    -s "$HOME/.config/waybar/style/waybar-pear-tree.css"
