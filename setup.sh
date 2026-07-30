USER_NAME=lizuojun

BASE=/path/to/$USER_NAME
chown -R $USER_NAME:$USER_NAME $BASE

ln -s $BASE/.tmux.conf $HOME/.tmux.conf
ln -s $BASE/.config $HOME/.config
mkdir $BASE/.cache
ln -s $BASE/.cache $HOME/.cache
mkdir $BASE/.local
ln -s $BASE/.local $HOME/.local
mkdir $BASE/Codespace
ln -s $BASE/Codespace $HOME/Codespace
# TODO 下面的这些文件夹不确定能否提前创建
# .oh-my-zsh 是不行的
# mkdir $BASE/.nvm
# ln -s $BASE/.nvm $HOME/.nvm
# mkdir $BASE/.opencode
# ln -s $BASE/.opencode $HOME/.opencode
# mkdir $BASE/.oh-my-zsh
# ln -s $BASE/.oh-my-zsh $HOME/.oh-my-zsh

