#!/usr/bin/env zsh
export PATH="$HOME/.local/bin:$PATH"

if [[ ${1:-} != --ui ]]; then
    exec kitty --class kd-lookup --title 'KD Dictionary' "$0" --ui
fi

# Hyprland launches this script without loading interactive Zsh settings.
export EDITOR="${EDITOR:-$HOME/.local/bin/nvim}"
autoload -Uz edit-command-line
kd_edit_command_line() {
    # Neovim starts bashls for the temporary .zsh file. Load Node only on demand.
    if ! command -v node >/dev/null; then
        export NVM_DIR="${NVM_DIR:-$HOME/.nvm}"
        if [[ -s "$NVM_DIR/nvm.sh" ]]; then
            source "$NVM_DIR/nvm.sh" --no-use && nvm use --silent default
        fi
    fi
    edit-command-line
}
zle -N edit-command-line kd_edit_command_line
bindkey '^X^E' edit-command-line

read_input() {
    # ZLE keeps embedded newlines when Kitty pastes a block of text.
    REPLY=''
    if [[ -t 0 ]]; then
        vared -he -p "$1" REPLY
    else
        IFS= read -r REPLY
    fi
}

needs_more_input() {
    local error
    # Ask Bash to parse the command without executing it.
    error=$(LC_ALL=C bash -n -c "kd $1" 2>&1) && return 1
    [[ $error == *"unexpected EOF while looking for matching"* ||
       $error == *"syntax error: unexpected end of file"* ]]
}

while read_input 'kd> '; do
    query=$REPLY
    [[ $query =~ [^[:space:]] ]] || continue
    while needs_more_input "$query"; do
        read_input '> ' || { printf '\n'; continue 2; }
        query+=$'\n'"$REPLY"
    done
    print -s -- "$query"
    # Parse the input exactly as a command line starting with "kd ".
    bash -c "kd $query"
    printf '\n'
done
