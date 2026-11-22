#!/usr/bin/env bash
set -euo pipefail

# Audition local notification sounds. This script does not change swaync.
sounds=(
  freedesktop/stereo/complete.oga
  freedesktop/stereo/message.oga
  freedesktop/stereo/message-new-instant.oga
  freedesktop/stereo/bell.oga
  freedesktop/stereo/dialog-information.oga
  freedesktop/stereo/dialog-warning.oga
  freedesktop/stereo/device-added.oga
  freedesktop/stereo/service-login.oga
  Yaru/stereo/complete.oga
  Yaru/stereo/message.oga
  Yaru/stereo/message-new-instant.oga
  Yaru/stereo/bell.oga
  Yaru/stereo/dialog-question.oga
  Yaru/stereo/dialog-warning.oga
  Yaru/stereo/device-added.oga
  gnome/default/alerts/click.ogg
  gnome/default/alerts/string.ogg
  gnome/default/alerts/swing.ogg
  gnome/default/alerts/hum.ogg
)

sound_root=/usr/share/sounds
current_command=$(jq -r '.scripts["codex-complete-sound"].exec // ""' \
  "$HOME/.config/swaync/config.json" 2>/dev/null || true)
current_sound=${current_command##*"$sound_root"/}

list_sounds() {
  local i relative path duration current
  for i in "${!sounds[@]}"; do
    relative=${sounds[$i]}
    path=$sound_root/$relative
    [[ -f $path ]] || continue
    duration=$(ffprobe -v error -show_entries format=duration \
      -of default=noprint_wrappers=1:nokey=1 "$path" 2>/dev/null || true)
    if [[ -n $duration ]]; then
      printf -v duration '%.1fs' "$duration"
    else
      duration='?'
    fi
    current=''
    [[ $relative == "$current_sound" ]] && current=' [Current Codex notification sound]'
    printf '%02d  %-49s %5s%s\n' "$((i + 1))" "$relative" "$duration" "$current"
  done
}

play_sound() {
  local requested=$1 index relative path
  if [[ $requested =~ ^[0-9]+$ ]]; then
    index=$((10#$requested - 1))
    if (( index < 0 || index >= ${#sounds[@]} )); then
      printf 'Invalid number: %s\n' "$requested" >&2
      return 1
    fi
    relative=${sounds[$index]}
  else
    relative=$requested
    local matched=false item
    for item in "${sounds[@]}"; do
      if [[ $item == "$relative" ]]; then
        matched=true
        break
      fi
    done
    if [[ $matched == false ]]; then
      printf 'Unknown sound: %s\n' "$requested" >&2
      return 1
    fi
  fi
  path=$sound_root/$relative
  if [[ ! -f $path ]]; then
    printf 'Sound file not found: %s\n' "$path" >&2
    return 1
  fi
  printf 'Playing: %s\n' "$relative"
  pw-play "$path"
  printf 'File: %s\n' "$path"
}

case ${1:-} in
  --list)
    list_sounds
    exit
    ;;
  --play)
    if (( $# != 2 )); then
      printf 'Usage: %s --play NUMBER_OR_RELATIVE_PATH\n' "$0" >&2
      exit 2
    fi
    play_sound "$2"
    exit
    ;;
  --help|-h)
    printf 'Usage: %s [--list | --play NUMBER_OR_RELATIVE_PATH]\n' "$0"
    printf 'Run without arguments to open the sound preview menu. Press Esc or enter q to quit.\n'
    exit
    ;;
  '')
    ;;
  *)
    printf 'Unknown argument: %s\n' "$1" >&2
    exit 2
    ;;
esac

if [[ -t 0 && -t 1 ]] && command -v fzf >/dev/null 2>&1; then
  while choice=$(list_sounds | fzf --height=80% --layout=reverse \
    --prompt='Preview sound > ' --header='Enter to play; Esc to quit'); do
    number=${choice%% *}
    play_sound "$number"
  done
else
  while true; do
    list_sounds
    printf 'Enter a number to preview, or q to quit: '
    read -r choice || break
    [[ $choice == q || $choice == Q ]] && break
    play_sound "$choice" || true
    printf '\n'
  done
fi
