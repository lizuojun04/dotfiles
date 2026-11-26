#!/usr/bin/env bash
export PATH="$HOME/.local/bin:$PATH"

if [[ ${1:-} != --ui ]]; then
    exec kitty --class kd-lookup --title 'KD Dictionary' "$0" --ui
fi

while IFS= read -er -p 'kd> ' query; do
    [[ $query =~ [^[:space:]] ]] || continue
    history -s -- "$query"
    # Parse the input exactly as a command line starting with "kd ".
    bash -c "kd $query"
    printf '\n'
done
