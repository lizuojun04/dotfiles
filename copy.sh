#!/bin/zsh

# 还有在 .bashrc 中 fzf, zoxide
cp -r ~/.config/fzf     ./.config/
cp -r ~/.config/hypr    ./.config/
cp -r ~/.config/kitty   ./.config/
cp -r ~/.config/nvim    ./.config/
cp -r ~/.config/satty   ./.config/
cp -r ~/.config/serie   ./.config/
cp -r ~/.config/waybar  ./.config/
cp -r ~/.config/yazi    ./.config/
cp -r ~/.config/bat     ./.config/
cp -r ~/.config/lazygit ./.config/

cp ~/.bashrc .
cp ~/.zshrc  .
cp ~/.oh-my-zsh/themes/pear-tree.zsh-theme .
cp ~/.tmux.conf .
# TODO 还有 .opencode

rm -rf ./.config/yazi/flavors

