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
# TODO .opencode 和 .nvm 不确定是先安装再移动还是可以直接先创建文件夹
# mkdir $BASE/.nvm
# ln -s $BASE/.nvm $HOME/.nvm
# mkdir $BASE/.opencode
# ln -s $BASE/.opencode $HOME/.opencode
# ln -s $BASE/.zshrc $HOME/.zshrc
# ln -s $BASE/.bashrc $HOME/.bashrc

