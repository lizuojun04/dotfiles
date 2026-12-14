# clashpt

**直接从 GitHub 下载**

```sh
release=https://github.com/lizuojun04/clashpt/releases/download/pc-v0.1.1
pkg=clashpt-pc-v0.1.1-linux-x86_64-offline.tar.gz
curl -fL --retry 3 --connect-timeout 60 -O "$release/$pkg" &&
  curl -fL --retry 3 --connect-timeout 60 -O "$release/SHA256SUMS"
```

**国内网络通过网关加速下载**

直连 GitHub 较慢时，可以通过 `gh-proxy.org` 下载同一版本的两个文件。`--noproxy '*'` 让 curl 直连网关，即使终端里设置了本地代理也能使用。

```sh
GH_PROXY=https://gh-proxy.org
release=https://github.com/lizuojun04/clashpt/releases/download/pc-v0.1.1
pkg=clashpt-pc-v0.1.1-linux-x86_64-offline.tar.gz
curl --noproxy '*' -fL --progress-bar --retry 3 --connect-timeout 60 -o "$pkg" "$GH_PROXY/$release/$pkg" &&
  curl --noproxy '*' -fL --progress-bar --retry 3 --connect-timeout 60 -o SHA256SUMS "$GH_PROXY/$release/SHA256SUMS"
```

**校验并安装**

如果目标电脑网络较慢，可通过 `scp` 将这两个文件传到目标电脑的同一目录。在该目录校验、解压并安装：

```sh
sha256sum -c SHA256SUMS &&
  tar -xzf clashpt-pc-v0.1.1-linux-x86_64-offline.tar.gz &&
  sh clashpt-pc-v0.1.1-linux-x86_64-offline/install.sh
```

---

# 其他软件

安装入口已拆分为 `install.sh` + `scripts/install/`，完整说明见 [安装说明](docs/install.md)。

```sh
# 远程服务器：有 sudo / 无 sudo
bash install.sh --profile server --sudo
bash install.sh --profile server --no-sudo

# 本地 Ubuntu 24.04：公共工具 + Hyprland、satty、kd 和桌面 Zsh 工具
bash install.sh --profile desktop --sudo

# 只查看计划
bash install.sh --profile desktop --sudo --dry-run
```

`bash install.sh` 默认采用 `server --no-sudo`。需要持久化时显式传入 `--base /已有目录`。
安装器不会自动启动 zsh/Codex，也不会自动切换登录 shell。以下为原有初始化流程。

Neovim 0.13.0 与 Tree-sitter CLI 0.27.2 的依赖、升级和验证见 [Neovim 与 Tree-sitter](docs/install.md#neovim-与-tree-sitter)。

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
# 当前安装器不会自动修改默认 shell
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
>      - [x] 按 server/desktop 选择软件
>      - [x] 输出安装汇总信息
>      - [x] 单项安装使用 `set -e`，失败后继续并汇总


> [!WARNING]
> - [x] 在运行 `install.sh` 之前需要将 `.config` `.tmux.conf` `pear-tree.zsh-theme` 移动到 `BASE`
> - [x] 安装 omz 不再自动启动 zsh
> - [x] gzip 的问题
> - [x] z 的问题
> - [x] 不应该在脚本的最后添加一个 rm 所有的安装包，只有在安装成功的时候才需要 rm 对应的安装包
> - [ ] .cache .local 不懂为什么没有创建符号链接
> - [x] 日志输出信息
> - [x] install 区分持久化存储
>       默认不启用持久化，使用 `--base` 指定已有可写目录
> - [x] opencode 和 codex 分别检测、安装
> - [x] codex 非交互安装

```bash
curl -fsSL https://chatgpt.com/codex/install.sh | sh
sudo apt install bubblewrap
```

install font
```bash
mkdir -p ~/.local/share/fonts
cp /path/to/fonts/*.ttf /path/to/fonts/*.otf ~/.local/share/fonts/ 2>/dev/null || true
fc-cache -f -v
```
