#!/usr/bin/env bash
set -euo pipefail
export PATH="$HOME/.local/bin:$PATH"
layout=$(hyprctl -j getoption general:layout | jq -r '.str')
if [[ "$layout" == master ]]; then layout=dwindle; else layout=master; fi
hyprctl keyword general:layout "$layout" >/dev/null
