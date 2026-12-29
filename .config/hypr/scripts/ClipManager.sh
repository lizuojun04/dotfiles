#!/usr/bin/env bash
set -euo pipefail
export PATH="$HOME/.local/bin:$PATH"
unset LD_LIBRARY_PATH
script_dir=$(dirname -- "$(readlink -f -- "$0")")
case "${1:-}" in
    --store) exec python3 "$script_dir/clipboard.py" store "$2" ;;
    --ui)
        # Kitty executes this script directly, without an interactive shell.
        export PATH="$HOME/.local/kitty.app/bin:$PATH"
        # fzf needs color escapes for both bat and Kitty image placeholders.
        unset NO_COLOR
        export FZF_DEFAULT_OPTS="${FZF_DEFAULT_OPTS:-}"
        fzf_config="${XDG_CONFIG_HOME:-$HOME/.config}/fzf/fzf.bash"
        if [[ -r "$fzf_config" ]]; then
            source "$fzf_config"
        fi
        exec python3 "$script_dir/clipboard.py" ui
        ;;
    --watch)
        exec 9>"${XDG_RUNTIME_DIR:?}/hypr-clipboard-watch.lock"
        flock -n 9 || exit 0
        wl-paste --type text --watch "$0" --store 'text/plain;charset=utf-8' &
        text_pid=$!
        wl-paste --type image --watch "$0" --store image &
        image_pid=$!
        wl-paste --type application/x-ptv-original --watch "$0" --store original &
        original_pid=$!
        trap 'kill "$text_pid" "$image_pid" "$original_pid" 2>/dev/null || true' EXIT
        trap 'exit 0' TERM INT
        wait
        ;;
    *) exec "$HOME/.local/bin/kitty" --class clipboard-manager --title 'Clipboard History' "$0" --ui ;;
esac
