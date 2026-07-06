# fino-time.zsh-theme

# Use with a dark background and 256-color terminal!
# Meant for people with RVM and git. Tested only on OS X 10.7.

# You can set your computer name in the ~/.box-name file if you want.

# Borrowing shamelessly from these oh-my-zsh themes:
#   bira
#   robbyrussell
#
# Also borrowing from http://stevelosh.com/blog/2010/02/my-extravagant-zsh-prompt/

function virtualenv_info {
    [ $CONDA_DEFAULT_ENV ] && echo " ($CONDA_DEFAULT_ENV)"
    [ $VIRTUAL_ENV ] && echo ' ('`basename $VIRTUAL_ENV`')'
}

# function prompt_char {
    # git branch >/dev/null 2>/dev/null && echo '' && return
    # echo '○'
# }
EXIT_CODE_LAST=0
function save_exit_code() {
    EXIT_CODE_LAST=$?
}
precmd_functions+=(save_exit_code)
function prompt_char() {
    local EXIT_CODE=$EXIT_CODE_LAST
    local COLOR_SUCCESS="%{$FG[045]%}"
    local COLOR_FAILURE="%{$FG[160]%}"
    local RESET_COLOR="%{$reset_color%}"

    if [[ $EXIT_CODE -eq 0 ]]; then
        echo "${COLOR_SUCCESS}${RESET_COLOR}"
    else
        echo "${COLOR_FAILURE}${RESET_COLOR}"
    fi
}

function box_name {
  local box="${SHORT_HOST:-$HOST}"
  [[ -f ~/.box-name ]] && box="$(< ~/.box-name)"
  echo "${box:gs/%/%%}"
}
# ┤●✘✔226⊙⊗
# PROMPT="╭─%{$FG[040]%}%n%{$reset_color%} %{$FG[239]%}in%{$reset_color%} %{$terminfo[bold]$FG[039]%}%~%{$reset_color%}\$(virtualenv_info)\$(git_prompt_info)\$(ruby_prompt_info) %{$FG[243]%}%*%{$reset_color%}
# ╰─\$(prompt_char) "
PROMPT="╭─┤ %{$terminfo[bold]$FG[039]%}%~%{$reset_color%}\$(virtualenv_info)\$(git_prompt_info)\$(ruby_prompt_info) %{$FG[243]%}%*%{$reset_color%}
╰─\$(prompt_char) "


ZSH_THEME_GIT_PROMPT_PREFIX=" %{$FG[239]%}on%{$reset_color%}  %{$FG[045]%}"
ZSH_THEME_GIT_PROMPT_SUFFIX="%{$reset_color%}"
ZSH_THEME_GIT_PROMPT_DIRTY="%{$FG[202]%} "
ZSH_THEME_GIT_PROMPT_CLEAN="%{$FG[040]%} "
ZSH_THEME_RUBY_PROMPT_PREFIX=" %{$FG[239]%}using%{$FG[243]%} ‹"
ZSH_THEME_RUBY_PROMPT_SUFFIX="›%{$reset_color%}"
