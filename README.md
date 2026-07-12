安装流程
```sh
# 创建用户，在持久化存储创建个人文件夹
bash new_user.sh

# 如果需要持久化存储
bash setup.sh

# 如果 sudo 连不了外面的网络
bash add_sudo_proxy.sh

# 设置 zsh 为默认的 shell
# 可能需要事先安装
# sudo apt install zsh
sudo chsh -s $(which zsh)
```

然后重启 shell
```sh
bash install.sh
```

更新 tmux 版本
要修改脚本里面的版本和原 tmux path 路径
```sh
chmod +x tmux-install-upgrade.sh
sudo -E ./tmux-install-upgrade.sh
```

记得修改所有脚本里面的 `$USER_NAME` 和 `$BASE`

使用
```sh
kitten ssh <remote-host>
```
会自动在服务器中下载 kitten
