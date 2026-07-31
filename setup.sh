USER_NAME=$(whoami)

BASE=/path/to/$USER_NAME
# chown -R $USER_NAME:$USER_NAME $BASE

DOT_DIR="$(dirname "$(realpath "${BASH_SOURCE[0]}")")"
echo "$DOT_DIR"

cp "$DOT_DIR/.tmux.conf"          "$BASE/.tmux.conf"
cp -r "$DOT_DIR/.config"          "$BASE/.config"

ln -s "$BASE/.tmux.conf"    "$HOME/.tmux.conf"
ln -s "$BASE/.config"       "$HOME/.config"
mkdir "$BASE/.cache"
ln -s "$BASE/.cache"        "$HOME/.cache"
mkdir "$BASE/.local"
ln -s "$BASE/.local"        "$HOME/.local"
mkdir "$BASE/Codespace"
ln -s "$BASE/Codespace"     "$HOME/Codespace"
mkdir "$BASE/.zsh-complete"
ln -s "$BASE/.zsh-complete" "$HOME/.zsh-complete"
# TODO 下面的这些文件夹不确定能否提前创建
# .oh-my-zsh 是不行的
# mkdir $BASE/.nvm
# ln -s $BASE/.nvm $HOME/.nvm
# mkdir $BASE/.opencode
# ln -s $BASE/.opencode $HOME/.opencode
# mkdir $BASE/.oh-my-zsh
# ln -s $BASE/.oh-my-zsh $HOME/.oh-my-zsh


