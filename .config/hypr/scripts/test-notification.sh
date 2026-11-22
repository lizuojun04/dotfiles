#!/usr/bin/env bash
set -euo pipefail

if [[ "${1:-}" == "--help" || "${1:-}" == "-h" ]]; then
    echo "Usage: $0 [TITLE] [BODY] [DURATION_MS]"
    echo "Example: $0 'WeChat notification test' 'This is a test message' 10000"
    echo "If no duration is specified, the timeout from the SwayNC configuration is used."
    exit 0
fi

title="${1:-Notification position test}"
body="${2:-This is a test notification for checking popup position and style.}"
duration="${3:-}"

if [[ $# -gt 3 || ( -n "$duration" && ! "$duration" =~ ^[0-9]+$ ) ]]; then
    echo "Invalid arguments. Usage: $0 [TITLE] [BODY] [DURATION_MS]" >&2
    exit 1
fi

if ! command -v notify-send >/dev/null 2>&1; then
    echo "notify-send is missing. Install the libnotify command-line tools first." >&2
    exit 1
fi

args=(--app-name='Notification test' --urgency=normal)
if [[ -n "$duration" ]]; then
    args+=(--expire-time="$duration")
fi
notify-send "${args[@]}" -- "$title" "$body"
