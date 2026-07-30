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

如果需要 github 的 https 下载
```bash
git config --global url."https://github.com/".insteadOf "git@github.com:"
git config --global --unset url."https://github.com/".insteadOf
```

如果需要代理
```bash
curl -L -O https://gh-proxy.com/https://github.com/****"
```


> [!TODO]
> - [ ] `install.sh` 脚本
>      - [x] 支持 `--use-mirror` 参数
>      - [ ] 支持选择当前的 `SHELL` 是 bash 还是 zsh
>      - [x] 支持不安装东西，但是能够修改 `.bash` 和 `.zsh`
>      - [x] 代理的问题
>      - [x] 镜像
>      - [ ] 不安装多余的软件
>      - [ ] 输出安装成功的信息
>      - [ ] `set -e`

