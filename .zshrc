export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME="pear-tree"
export VIRTUAL_ENV_DISABLE_PROMPT=1
plugins=( 
    git
    zsh-autosuggestions
    zsh-syntax-highlighting
)
source $ZSH/oh-my-zsh.sh

bindkey '^L' autosuggest-accept

export PATH="$HOME/.local/bin:$PATH"
alias proxy_on="
export HTTP_PROXY=http://127.0.0.1:7890
export HTTPS_PROXY=http://127.0.0.1:7890
export ALL_PROXY=socks5h://127.0.0.1:7890
export http_proxy=http://127.0.0.1:7890
export https_proxy=http://127.0.0.1:7890
export all_proxy=socks5h://127.0.0.1:7890
"
alias proxy_off="unset HTTP_PROXY HTTPS_PROXY ALL_PROXY http_proxy https_proxy all_proxy"
proxy_on

alias nvim='$HOME/.local/bin/nvim_app/AppRun'

# nvm
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"  # This loads nvm
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"  # This loads nvm bash_completion

# Set up fzf key bindings and fuzzy completion
source <(fzf --zsh)
[ -f ~/.config/fzf/fzf.zsh ] && source ~/.config/fzf/fzf.zsh

fpath=($HOME/.zsh-complete $fpath)
export RIPGREP_CONFIG_PATH=$HOME/.config/ripgrep.conf
# zoxide
eval "$(zoxide init zsh)"
alias cd='z'

# opencode
OPENCODE_ENABLE_EXA=1
export PATH=$HOME/.opencode/bin:$PATH

alias lg="lazygit"

alias nvim='$HOME/.local/bin/nvim_app/AppRun'

# zoxide
eval "$(zoxide init zsh)"
alias cd='z'

# opencode
OPENCODE_ENABLE_EXA=1
export PATH=$HOME/.opencode/bin:$PATH

# zoxide
eval "$(zoxide init zsh)"
alias cd='z'

# opencode
OPENCODE_ENABLE_EXA=1
export PATH=$HOME/.opencode/bin:$PATH

