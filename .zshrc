# If you come from bash you might have to change your $PATH.
# export PATH=$HOME/bin:/usr/local/bin:$PATH

export ZSH="$HOME/.oh-my-zsh"

# ZSH_THEME="agnosterzak"
ZSH_THEME="pear-tree"
export VIRTUAL_ENV_DISABLE_PROMPT=1

plugins=( 
    git
    zsh-autosuggestions
    zsh-syntax-highlighting
)

source $ZSH/oh-my-zsh.sh

# zsh-autosuggestions keybind
bindkey '^L' autosuggest-accept
# bindkey '^H' forward-word

# Display Pokemon-colorscripts
# Project page: https://gitlab.com/phoneybadger/pokemon-colorscripts#on-other-distros-and-macos
# pokemon-colorscripts --no-title -s -r #without fastfetch
# pokemon-colorscripts --no-title -s -r | fastfetch -c $HOME/.config/fastfetch/config-pokemon.jsonc --logo-type file-raw --logo-height 10 --logo-width 5 --logo -

# for task
() {
    local last_run_file="$HOME/.task/zsh_task_last_run"
    local last_run_dir=$(dirname "$last_run_file")

    [[ -d "$last_run_dir" ]] || mkdir -p "$last_run_dir"

    local today=$(date +%Y-%m-%d)
    local last_run_date=""
    if [[ -f "$last_run_file" ]]; then
        last_run_date=$(<"$last_run_file")
    fi

    if [[ "$today" != "$last_run_date" ]]; then
        command pokemon-colorscripts --no-title -s -r | fastfetch -c $HOME/.config/fastfetch/config-pokemon.jsonc --logo-type file-raw --logo-height 10 --logo-width 5 --logo -
        command task
        echo "$today" > "$last_run_file"
    fi
}


# fastfetch. Will be disabled if above colorscript was chosen to install
#fastfetch -c $HOME/.config/fastfetch/config-compact.jsonc

# Set-up icons for files/directories in terminal using lsd
alias ls='lsd'
alias l='ls -l'
alias la='ls -a'
alias lla='ls -la'
alias lt='ls --tree'

source /opt/clash/script/common.sh && source /opt/clash/script/clashctl.sh && watch_proxy
alias proxy_on="export HTTP_PROXY=http://127.0.0.1:7890 HTTPS_PROXY=http://127.0.0.1:7890 ALL_PROXY=socks5h://127.0.0.1:7890"
alias proxy_off="unset HTTP_PROXY HTTPS_PROXY ALL_PROXY"
proxy_on

# >>> conda initialize >>>
# !! Contents within this block are managed by 'conda init' !!
__conda_setup="$('$HOME/App/miniconda3/bin/conda' 'shell.bash' 'hook' 2> /dev/null)"
if [ $? -eq 0 ]; then
    eval "$__conda_setup"
else
    if [ -f "$HOME/App/miniconda3/etc/profile.d/conda.sh" ]; then
        . "$HOME/App/miniconda3/etc/profile.d/conda.sh"
    else
        export PATH="$HOME/App/miniconda3/bin:$PATH"
    fi
fi
unset __conda_setup
# <<< conda initialize <<<

# for computer organization
# export PATH=$HOME/App/riscv64-unknown-elf-gcc-10.1.0-2020.08.2-x86_64-linux-ubuntu14/bin:$PATH
# export PATH=$HOME/App/riscv-qemu-5.1.0-2020.08.1-x86_64-linux-ubuntu14/bin:$PATH

# for operation system
export PATH="$HOME/App/qemu-7.0.0/build/:$PATH"
export PATH="$HOME/App/qemu-7.0.0/build/riscv64-softmmu:$PATH"
export PATH="$HOME/App/qemu-7.0.0/build/riscv64-linux-user:$PATH"
# export PATH="$HOME/App/riscv64-unknown-elf-gcc-8.3.0-2020.04.1-x86_64-linux-ubuntu14/bin:$PATH"

# app alias
# alias planify='flatpak run io.github.alainm23.planify'
alias opencomic='flatpak run app.opencomic.OpenComic'
alias opencomic-x11='flatpak run app.opencomic.OpenComic --ozone-platform=x11'
alias readest='flatpak run com.bilingify.readest'
alias cc='wl-copy'
# alias firefox-wayland='firefox --enable-features=UseOzonePlatform --ozone-platform=wayland --enable-wayland-ime'
alias fzfp="fzf --style full --preview 'fzf-preview.sh {}' --bind 'focus:transform-header:file --brief {}'"
alias wemeet="flatpak run com.tencent.wemeet"
alias lg="lazygit"
function cpic() {
    if [ -z "$1" ]; then
        echo "cpic <filename>, without extension"
    return 1
    fi
    FILENAME="$1"
    wl-paste -t image/png | convert - "$FILENAME.png"
    echo "success"
}
# yazi
function y() {
	local tmp="$(mktemp -t "yazi-cwd.XXXXXX")" cwd
	command yazi "$@" --cwd-file="$tmp"
	IFS= read -r -d '' cwd < "$tmp"
	[ "$cwd" != "$PWD" ] && [ -d "$cwd" ] && builtin cd -- "$cwd"
	rm -f -- "$tmp"
}

# vivado environment variable
# export XILINX_PROJECT_NAME='~/Documents/vivado_logs'

# for clash config
# clash is also set as a startup application
# export HTTP_PROXY="http://127.0.0.1:7890"
# export http_proxy="http://127.0.0.1:7890"
# export HTTPS_PROXY="http://127.0.0.1:7890"
# export https_proxy="http://127.0.0.1:7890"
# export ALL_PROXY="socks5h://127.0.0.1:7890"
# export all_proxy="socks5h://127.0.0.1:7890"
# export NO_PROXY="localhost,127.0.0.1,::1"
# export no_proxy="localhost,127.0.0.1,::1"
. "$HOME/.cargo/env"

# for go installed by hyprland, old path is $HOME
export GOMODCACHE=$HOME/.cache/go-pkg/pkg/mod
export GOPATH="$HOME/.local/share/go"

# for ags lib
export GI_TYPELIB_PATH="/usr/local/lib/x86_64-linux-gnu/girepository-1.0:$GI_TYPELIB_PATH"

# for vi mode
# set -o vi

# Set up fzf key bindings and fuzzy completion
source <(fzf --zsh)
[ -f ~/.config/fzf/fzf.zsh ] && source ~/.config/fzf/fzf.zsh

# opencode
OPENCODE_ENABLE_EXA=1
export PATH=$HOME/.opencode/bin:$PATH

export EDITOR=nvim

# pnpm
export PNPM_HOME="$HOME/.local/share/pnpm"
case ":$PATH:" in
  *":$PNPM_HOME:"*) ;;
  *) export PATH="$PNPM_HOME:$PATH" ;;
esac
# pnpm end

# nvm
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"  # This loads nvm
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"  # This loads nvm bash_completion

# zoxide
eval "$(zoxide init zsh)"
alias cd='z'


. "$HOME/.local/bin/env"

export PATH="$HOME/App/oss-cad-suite/bin:$PATH"

