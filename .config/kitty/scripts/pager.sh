#!/usr/bin/env bash
set -eu

# Kitty launched by a display manager does not read the shell's PATH setup.
export PATH="$HOME/.local/bin:$PATH"

if [ "$#" -eq 3 ]; then
    INPUT_LINE_NUMBER=${1:-0}
    CURSOR_LINE=${2:-1}
    CURSOR_COLUMN=${3:-1}
    AUTOCMD_TERMCLOSE_CMD="call cursor(max([0,${INPUT_LINE_NUMBER}-1])+${CURSOR_LINE}, ${CURSOR_COLUMN})"
else
    AUTOCMD_TERMCLOSE_CMD="normal G"
fi
# IncSearch                                                                    guifg=#15161e guibg=#ff9e64
# exec nvim 63<&0 0</dev/null \
#     -u NONE \
#     -c "hi Visual guibg=#004040 guifg=NONE" \
#     -c "hi VisualNOS guibg=#004040 guifg=NONE" \
#     -c "hi Normal guibg=NONE ctermbg=NONE" \
#     -c "hi NonText guibg=NONE ctermbg=NONE" \
#     -c "hi Terminal guibg=NONE ctermbg=NONE" \
#     -c "map <silent> q :qa!<CR>" \
#     -c "set shell=bash scrollback=100000 termguicolors laststatus=0 clipboard+=unnamedplus" \
#     -c "autocmd TermEnter * stopinsert" \
#     -c "autocmd TermClose * ${AUTOCMD_TERMCLOSE_CMD}" \
#     -c 'terminal sed </dev/fd/63 -e "s/'$'\x1b'']8;;file:[^\]*[\]//g" && sleep 0.01 && printf "'$'\x1b'']2;"'

# exec "$HOME/.local/bin/nvim_app/AppRun" 63<&0 0</dev/null \
exec nvim 63<&0 0</dev/null \
    -u NONE \
    -c "set shell=bash scrollback=100000 termguicolors laststatus=0 cmdheight=0 noruler noshowcmd noshowmode clipboard+=unnamedplus" \
    -c "hi Normal guibg=NONE ctermbg=NONE | hi Visual guibg=#004040 guifg=NONE" \
    -c "hi VisualNOS guibg=#004040 guifg=NONE" \
    -c "autocmd VimEnter * hi CurSearch guifg=#15161e guibg=#ff9e64" \
    -c "autocmd VimEnter * hi Search guifg=#c0caf5 guibg=#3d59a1" \
    -c "map <silent> q :qa!<CR>" \
    -c "autocmd TextYankPost * if v:event.operator ==# 'y' | call timer_start(10, {-> execute('qa!')}) | endif" \
    -c "autocmd TermEnter * stopinsert" \
    -c "autocmd TermClose * ${AUTOCMD_TERMCLOSE_CMD}" \
    -c 'terminal sed </dev/fd/63 -e "s/'$'\x1b'']8;;file:[^\]*[\]//g" && sleep 0.01 && printf "'$'\x1b'']2;"'
