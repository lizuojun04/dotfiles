# 安装说明

统一入口是 `install.sh`，模块位于 `scripts/install/`：

- `common.sh`：日志、网络设置、逐项执行、持久化、安装汇总。
- `system.sh`：sudo/root 权限和发行版系统依赖。
- `cli.sh`：原脚本的公共工具，安装到用户目录。
- `desktop.sh`：Ubuntu 24.04 的 Hyprland 源码编译、satty、kd 和桌面 Zsh 工具安装。
- `hyprland-launcher.sh`：为独立编译目录设置运行库路径。

## 三种使用场景

```bash
# 远程服务器，有 sudo
bash install.sh --profile server --sudo

# 远程服务器，无 sudo
bash install.sh --profile server --no-sudo

# 本地 Ubuntu 24.04，有 sudo
bash install.sh --profile desktop --sudo
```

默认场景为 `server --no-sudo`，避免普通执行意外安装系统包。
`desktop` 包含全部公共 CLI，额外安装 Hyprland、satty、Yazi 文件选择器后端、kd、桌面 Zsh 工具及其依赖。
要让 Firefox 等应用使用 Yazi 打开和保存文件，安装后按 [Yazi 文件选择器配置](default-apps.md#用-yazi-作为打开和保存文件的选择器) 部署用户配置。
安装器会将 `fzf-preview.sh`、`github-contrib` 和 `mp` 放到 `~/.local/bin/`，将桌面函数、别名和 kd 补全直接写入 `~/.zshrc`。打开新的 Zsh 即可使用 `fzfp`、`contrib`、`cpic` 和 kd 补全。贡献图沿用本机的 `~/Person/key/github` 凭据，每天首次成功显示后记录日期。

kd 使用 [lizuojun04/kd 的安装脚本](https://github.com/lizuojun04/kd/blob/main/scripts/install.sh)，下载该 fork 的最新 release 到 `~/.local/bin/kd`。本机已有支持 Zsh 补全的 kd 时跳过下载。

Hyprland 配置按原有流程另行同步。使用仓库的 `.config/hypr/` 后可按 **Super + Shift + K** 打开 kd 浮窗。 目录、PDF、图片和视频的打开方式见 [Yazi 与默认应用](default-apps.md)。

公共工具包括 kitty、oh-my-zsh、Neovim、tree-sitter、utftex、
nvm/Node 24、fzf、ripgrep、zoxide、opencode、Codex、bat、lazygit、yazi。
需要 VPN 时，先手动配置并连接，再运行安装器。

### 剪贴板预览与媒体保存

同步仓库的 `.config/hypr/` 后，按 **Super + Alt + V** 打开历史。用 ↑ 和 ↓ 选择记录，**Ctrl + /** 切换右侧预览，Enter 复制原内容并退出，Ctrl + D 删除选中项，Ctrl + X 确认后清空历史。

预览使用 Kitty 和 fzf 0.67.0。文本通过 bat 高亮，图片和单个本地文件复用 `fzfp` 的 `fzf-preview.sh`。安装 Pillow 后，图片标题会显示像素尺寸。多选文件时显示路径列表，超过 8 MiB 的单个文件只显示路径。

在目标目录运行 [mp](../.local/bin/mp) 命令，例如 `mp cover`。它会按原格式保存剪贴板里的单个图片、视频或音频，自动补上扩展名，例如 `cover.png`。剪贴板只有文字时，`mp` 会从历史里查找最近的媒体。已有同名文件时会提示换名。

## 权限和依赖

`--sudo` 使用系统包管理器安装下载、解压、zsh、编译相关依赖，并安装
timg、ImageMagick、rsvg-convert、bubblewrap。系统依赖映射支持
Debian/Ubuntu、Arch 系、Fedora/RHEL 系；各发行版的软件仓库可能缺少部分包，
缺包会报告失败。桌面编译方案专门针对 Ubuntu 24.04。

`--no-sudo` 不调用 sudo，不安装系统包。需要系统预先具备 Bash、curl、git、tar、
gzip 等基础命令；缺少基础命令时在下载前退出。缺少 zsh 会跳过 oh-my-zsh，
缺少编译工具会跳过 utftex，缺少 unzip 会跳过 yazi。已有依赖时仍可在用户目录
安装对应工具。
其他运行库不兼容造成的错误会作为安装失败报告，不会显示为安装成功。

只有失败项会使脚本返回非零退出码；跳过项单独汇总，补齐依赖后可重新执行。
失败时保留 `/tmp/dotfiles-install.*` 中的下载目录与逐项日志，成功时清理本次目录。

脚本不会自动切换登录 shell。需要时在确认 zsh 安装完成后自行执行 `chsh -s "$(command -v zsh)"`。
当前自动写入的 shell 集成仍以 `.zshrc` 为主。

## Neovim 与 Tree-sitter

两个 profile 共用以下版本。安装器校验官方压缩包的 SHA-256，重复执行时跳过已符合版本的程序。

| 组件 | 版本 | 安装位置 |
| --- | --- | --- |
| [Neovim](https://github.com/neovim/neovim/releases/tag/v0.13.0) | 0.13.0 | `~/.local/opt/nvim`，`~/.local/bin/nvim` 软链接到 `../opt/nvim/bin/nvim` |
| [Tree-sitter CLI](https://github.com/lizuojun04/tree-sitter/releases/tag/cli-v0.27.2) | 0.27.2 | `~/.local/bin/tree-sitter` |
| [nvim-treesitter](https://github.com/nvim-treesitter/nvim-treesitter/tree/194492ac65136f5ad94e1815624cc8c2c59851c1) | `main` 固定到 `194492ac` | 由 lazy.nvim 管理，解析器安装到 `~/.local/share/nvim/site` |

1. 准备 `sha256sum`，以及编译解析器所需的 C 编译器和 `make`。安装器从 `lizuojun04/tree-sitter` 的 Release 下载在 Ubuntu 22.04 上编译的 Linux x86_64 可执行文件，校验 SHA-256 后安装。Ubuntu 22.04 和 24.04 可共用这份文件，无需安装 Rust。
2. 按上文选择 profile 运行 `install.sh`。Neovim 使用 Linux x86_64 的 tar.gz 包，无需 FUSE。Neovim 安装步骤只安装程序并创建软链接，保留现有的别名和 `EDITOR` 设置。
3. 确认仓库的 [Neovim 配置](../.config/nvim/) 已部署到 `~/.config/nvim`。`install.sh` 只安装工具，配置由 `setup.sh` 或手动同步。新机器上还没有该目录时，可以在仓库根目录执行以下命令。

```bash
mkdir -p "$HOME/.config"
if [ ! -e "$HOME/.config/nvim" ] && [ ! -L "$HOME/.config/nvim" ]; then
    cp -R .config/nvim "$HOME/.config/"
fi
```

如果有指向旧版本的 `nvim` 别名或 `EDITOR` 设置，请手动调整。打开新的 Zsh 或执行 `exec zsh`，再检查版本。

```bash
nvim --version
tree-sitter --version
nvim docs/install.md
```

首次启动需要联网下载插件和编译解析器。等待安装完成后重启 Neovim，运行
`:checkhealth nvim-treesitter render-markdown`，确认本文的 Bash 代码块高亮正常。
Verilog 和 SystemVerilog 共用 `systemverilog` 解析器。

升级 CLI 时，先在 fork 中发布标签为 `cli-v<版本号>` 的 Release，上传 `tree-sitter-linux-x86_64`，再更新 `scripts/install/cli.sh` 中的 `TREE_SITTER_VERSION` 和 `TREE_SITTER_SHA256`。插件提交固定在
[`nvim-treesitter.lua`](../.config/nvim/lua/plugins/nvim-treesitter.lua)，
修改 `commit` 后执行 `:Lazy update nvim-treesitter` 和 `:TSUpdate`，验证通过后连同 `lazy-lock.json` 一起提交。

## Ubuntu 24.04 桌面

Hyprland 默认使用 **v0.52.2**：这是相对原机器 v0.39.1 较新的固定版本，并非最新版本。
脚本从官方仓库获取源码，Hypr 配套库的 SHA 对齐此 tag 的官方 `flake.lock`。
另外编译 Wayland 1.24.0、wayland-protocols 1.45、libinput 1.28.1，
使用独立编译的 GCC/G++ 15.2，以及独立 Python venv 中的 CMake 3.31.6、Meson 1.7.2。
GCC 源码包使用 GNU 官方 SHA-512 校验，安装在独立前缀的 `toolchain/` 下，不替换系统编译器。
首次编译 GCC 会显著增加安装耗时和磁盘占用。
默认编译并发为 2，可通过 `BUILD_JOBS` 调整。
编译需要启用 Ubuntu 24.04 的 universe 和 updates 仓库，并保留足够内存、磁盘空间和下载时间。

新的库和程序安装到 `~/.local/opt/hyprland-v0.52.2/`。
`~/.local/bin/` 中的启动链接加载该目录中的库；不替换系统的 Wayland、libinput 等共享库。
登录会话文件安装到 `/usr/share/wayland-sessions/hyprland-dotfiles.desktop`。
默认不会重装或升级 PATH 中已存在的 Hyprland，也不自动迁移旧版 Hyprland 配置。
新版本的图形驱动、硬件兼容性和现有配置需要在目标机器登录会话后验证。

satty 默认使用 **v0.20.0 官方 x86_64 二进制**。该版本已在当前 Ubuntu 24.04 环境
通过 `--version` 检查。v0.22.0 官方二进制实际要求 GLIBC_2.43，不能直接用于该环境。
下载后先检查程序能运行，再安装程序、应用入口和图标到用户目录。

```bash
# 只看计划，不下载、不提权、不写用户配置
bash install.sh --profile desktop --sudo --dry-run

# 限制编译并发，减少内存使用
BUILD_JOBS=2 bash install.sh --profile desktop --sudo

# 使用已有官方源码，不更新或切换仓库分支
bash install.sh --profile desktop --sudo --hyprland-source /path/to/Hyprland
```

`--hyprland-source` 应指向实际包含 `CMakeLists.txt` 的官方源码目录，
例如旧安装仓库下的 `Hyprland/`，不是 JaKooLit 安装器根目录。
构建仍会生成源码侧的版本信息和协议文件；不要在有未保存改动的源码中构建。

`--hyprland-ref` 和 `--satty-version` 可覆盖默认版本；更换版本时必须重新核对工具链、
编译依赖和系统运行库。当前自动构建的依赖组合针对 Hyprland v0.52.2，
不能保证跟踪 `main` 或其他 tag 时仍然适用。

## 网络与持久化

```bash
bash install.sh --profile server --no-sudo --use-mirror
bash install.sh --profile server --sudo --base /existing/persistent/directory
```

`--use-mirror` 仅为本次运行设置 GitHub URL 和进程级 git 配置，不修改全局 git 配置。
GitLab 源码和 PyPI 工具链下载仍使用各自的官方服务。

默认不移动用户目录。指定 `--base` 后，将新安装的 `.oh-my-zsh`、`.nvm`、
`.opencode`、`.codex`、`.zsh-complete` 移到持久化目录并建立符号链接。
如果源目录已经是符号链接则跳过；目标已存在时报告错误，不覆盖或合并已有数据。

## 验证范围

```bash
bash tests/install.sh
```

测试验证参数和权限分支、dry-run、失败后继续执行、依赖跳过、目录冲突保护、
镜像、Neovim 安装时保留 Shell 配置、Tree-sitter 下载地址和升级、重复安装及桌面启动包装器。离线测试仅使用临时目录和模拟安装包。
本次重构没有在干净的 Ubuntu 24.04 上完整执行 Hyprland 编译，也未验证图形会话；
需要在目标机器实际安装后完成这部分验证。出现错误时按保留日志定位依赖或编译问题。

版本依据：[Hyprland 0.52 官方编译要求](https://wiki.hypr.land/0.52.0/getting-started/installation/)、
[v0.52.2 依赖锁定文件](https://github.com/hyprwm/Hyprland/blob/v0.52.2/flake.lock)、
[GCC 15.2 官方校验摘要](https://gcc.gnu.org/pub/gcc/releases/gcc-15.2.0/sha512.sum)、
[satty v0.20.0 官方 release](https://github.com/Satty-org/Satty/releases/tag/v0.20.0)。
