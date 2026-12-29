#!/usr/bin/env bash

# 还有在 .bashrc 中 fzf, zoxide
for asset in .local/bin/fzf-preview.sh .local/bin/github-contrib .local/bin/mp .config/xdg-desktop-portal-termfilechooser/config; do
    if [[ -f "$HOME/$asset" ]]; then
        mkdir -p "./${asset%/*}" && cp -p "$HOME/$asset" "./$asset" || exit 1
    fi
done

echo fzf
cp -r ~/.config/fzf                ./.config/
echo hypr
cp -r ~/.config/hypr               ./.config/
echo kitty
cp -r ~/.config/kitty              ./.config/
echo nvim
cp -r ~/.config/nvim               ./.config/
echo satty
cp -r ~/.config/satty              ./.config/
echo serie
cp -r ~/.config/serie              ./.config/
echo waybar
cp -r ~/.config/waybar             ./.config/
echo swaync
cp -r ~/.config/swaync             ./.config/
echo fcitx5
cp -r ~/.config/fcitx5             ./.config/
echo yazi
cp -r ~/.config/yazi               ./.config/
echo bat
cp -r ~/.config/bat                ./.config/
echo lazygit
cp -r ~/.config/lazygit            ./.config/
echo ripgrep
cp ~/.config/.ripgreprc            ./.config/
echo xdg-desktop-portal
cp -r ~/.config/xdg-desktop-portal ./.config/

# echo .bashrc
# cp ~/.bashrc .
# echo .zshrc
# cp ~/.zshrc  .
echo pear-tree.zsh-theme
cp ~/.oh-my-zsh/themes/pear-tree.zsh-theme .
echo .tmux.conf
cp ~/.tmux.conf .
echo .vimrc
cp ~/.vimrc .
# TODO 还有 .opencode

rm -rf ./.config/yazi/flavors

