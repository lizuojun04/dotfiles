# nvim 安装
# 需要修改的地方
# - zsh -> bash
# - base_option 中关于剪切板的配置
# fzf 安装
# - 修改 .bashrc
# zoxiede 安装
# - 修改 .bashrc
# treesitter 安装
# version 0.25.10
# nvm 使用国内镜像安装
# mihomo
# mihomo -d ~/.config/mihomo 进行初始化
# 使用 ssh -L 7890:127.0.0.1:7890 inf02
# 然后在浏览器中使用 yacd 连接切换节点
# https://www.naomi.plus/code/server/09.mihomo-server.html
# nohup mihomo &
# https://fanqiang.gitbook.io/fanqiang/linux
# export all_proxy="http://127.0.0.1:7890"
# export http_proxy="http://127.0.0.1:7890"
# export https_proxy="http://127.0.0.1:7890"
# curl -I https://google.com
# 修改 copilot.lua 里面 nvm 的版本

USE_MIRROR=0
USE_PROXY=0
GITHUB_PREFIX=""
USER_NAME=$(whoami)
BASE="/path/to/$USER_NAME"

print_help() {
    cat << 'EOF'
usage: bash install.sh [options]

options:
    --use-mirror
    --use-proxy
EOF
}

setup_mirror() {
    if [ "$USE_MIRROR" -eq 1 ]; then
        # git config --global url."https://github.com/".insteadOf "git@github.com:"
        export GITHUB_PREFIX="https://gh-proxy.com/"
        git config --global url."${GITHUB_PREFIX}https://github.com/".insteadOf "https://github.com/"
    fi
}
cleanup_mirror() {
    if [ "$USE_MIRROR" -eq 1 ]; then
        # git config --global --unset url."https://github.com/".insteadOf
        git config --global --unset url."${GITHUB_PREFIX}https://github.com/".insteadOf
    fi
}

while [ "$#" -gt 0 ]; do
    case "$1" in
        -h|--help)
            print_help
            exit 0
            ;;
        --use-mirror)
            USE_MIRROR=1
            shift
            ;;
        --use-proxy)
            USE_PROXY=1
            shift
            ;;
        --base)
            if [ -z "${2:-}" ]; then
                echo "--base need a specific path"
                exit 1
            fi
            if ! [ -d "${2:-}" ]; then
                echo "dir path no exit"
                exit 1
            fi
            BASE="${2:-}"
            shift 2
            ;;
    esac
done

main() {
    setup_mirror

    # install kitty
    # TODO desktop integration on linux
    if ! command -v kitty &> /dev/null; then
        curl -L https://sw.kovidgoyal.net/kitty/installer.sh | sh /dev/stdin
    else
        echo "[SUCCESS] kitty installed"
    fi

    # 防止未创建
    if ! [ -e "$HOME/.zshrc" ]; then
        touch "$HOME/.zshrc"
    fi

    # 防止未创建
    if ! [ -d "$HOME/.local/bin/" ]; then
        mkdir -p "$HOME/.local/bin"
    fi

    if [ "$USE_PROXY" -eq 1 ]; then
        export HTTP_PROXY=http://127.0.0.1:7890
        export HTTPS_PROXY=http://127.0.0.1:7890
        export ALL_PROXY=socks5h://127.0.0.1:7890
        export http_proxy=http://127.0.0.1:7890
        export https_proxy=http://127.0.0.1:7890
        export all_proxy=socks5h://127.0.0.1:7890
    fi

    # 下载并配置 oh-my-zsh
    # TODO 会产生 $HOME/.oh-my-zsh/ 文件夹
    # 是否需要挂载到持久化存储
    # if ! command -v omz &> /dev/null; then
    if ! [ -d "$HOME/.oh-my-zsh" ]; then
        sh -c "$(curl -fsSL ${GITHUB_PREFIX}https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
        ZSH="$HOME/.oh-my-zsh"
        ZSH_CUSTOM="$HOME/.oh-my-zsh/custom"
        if [ -e "$BASE/pear-tree.zsh-theme" ]; then
            cp "$BASE/pear-tree.zsh-theme" "$HOME/.oh-my-zsh/themes/pear-tree.zsh-theme"
        else
            echo "[ERROR] $BASE/pear-tree.zsh-theme not found"
        fi
        git clone https://github.com/zsh-users/zsh-autosuggestions "$ZSH_CUSTOM/plugins/zsh-autosuggestions"
        git clone https://github.com/zsh-users/zsh-syntax-highlighting.git "$ZSH_CUSTOM/plugins/zsh-syntax-highlighting"
        cat << 'EOF' >> "$HOME/.zshrc"
export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME="pear-tree"
export VIRTUAL_ENV_DISABLE_PROMPT=1
plugins=( 
    git
    zsh-autosuggestions
    zsh-syntax-highlighting
)
source $ZSH/oh-my-zsh.sh

bindkey '^L' autosuggest-accept

EOF
        if [ -d "$BASE" ]; then
            mv "$HOME/.oh-my-zsh" "$BASE"
            ln -s "$BASE/.oh-my-zsh" "$HOME/.oh-my-zsh"
        fi
    else
        echo "[SUCCESS] omz installed"
    fi

    # omz 会备份覆盖原本的 .zshrc
    # 需要将所有对 .zshrc 的修改放在 omz 之后
    if ! grep -q 'export PATH="$HOME/.local/bin:$PATH"' "$HOME/.zshrc" &> /dev/null; then
        echo 'export PATH="$HOME/.local/bin:$PATH"' >> "$HOME/.zshrc"
    fi

    if [ "$USE_PROXY" -eq 1 ]; then
        if ! grep -q -E "proxy_on|proxy_off" "$HOME/.zshrc" &> /dev/null; then
            cat << 'EOF' >> "$HOME/.zshrc"
alias proxy_on="
export HTTP_PROXY=http://127.0.0.1:7890
export HTTPS_PROXY=http://127.0.0.1:7890
export ALL_PROXY=socks5h://127.0.0.1:7890
export http_proxy=http://127.0.0.1:7890
export https_proxy=http://127.0.0.1:7890
export all_proxy=socks5h://127.0.0.1:7890
"
alias proxy_off="unset HTTP_PROXY HTTPS_PROXY ALL_PROXY http_proxy https_proxy all_proxy"
proxy_on

EOF
        fi
    fi

    # 下载并安装 nvim
    if ! [ -f "$HOME/.local/bin/nvim_app/AppRun" ]; then
        curl -L -O ${GITHUB_PREFIX}https://github.com/neovim/neovim/releases/download/v0.11.7/nvim-linux-x86_64.appimage
        chmod +x nvim-linux-x86_64.appimage
        ./nvim-linux-x86_64.appimage --appimage-extract
        mv squashfs-root "$HOME/.local/bin/nvim_app"
        cat << 'EOF' >> "$HOME/.zshrc"
alias nvim='$HOME/.local/bin/nvim_app/AppRun'

EOF
        rm -rf nvim-linux-x86_64.appimage
    else
        echo "[SUCCESS] nvim installed"
    fi
    
    # 下载并安装 tree-sitter
    if ! command -v tree-sitter &> /dev/null; then
        curl -L -O ${GITHUB_PREFIX}https://github.com/tree-sitter/tree-sitter/releases/download/v0.25.10/tree-sitter-linux-x64.gz
        if ! command -v gzip &> /dev/null; then
            gzip -d tree-sitter-linux-x64.gz
            chmod +x tree-sitter-linux-x64
            mv tree-sitter-linux-x64 "$HOME/.local/bin/tree-sitter"
        else
            echo "[ERROR] gzip not found, please install gzip first"
        fi
        rm -rf tree-sitter-linux-x64.gz
    else
        echo "[SUCCESS] tree-sitter installed"
    fi

    if ! command -v utftex &> /dev/null; then
        # sudo apt install libtool
        if git clone https://github.com/bartp5/libtexprintf.git; then
            cd libtexprintf &&
            ./autogen.sh &&
            ./configure --prefix="$HOME/.local" &&
            make &&
            make install

            cd ..
            rm -rf libtexprintf
        else
            echo "[ERROR] libtexprintf clone failed"
        fi
    else
        echo "[SUCCESS] utftex installed"
    fi

    # 下载安装 imagemagick，mdmath.nvim 插件
    # TODO 一定要使用 apt 安装吗
    # curl -L -O https://github.com/ImageMagick/ImageMagick/releases/download/7.1.2-27/ImageMagick-7.1.2-27-gcc-x86_64.AppImage
    # chmod +x ImageMagick-7.1.2-27-gcc-x86_64.AppImage
    # ./ImageMagick-7.1.2-27-gcc-x86_64.AppImage --appimage-extract
    # mv squashfs-root $HOME/.local/bin/imagemagick_app
    # cat << 'EOF' >> $HOME/.zshrc
    # alias imagemagick='$HOME/.local/bin/imagemagick_app/AppRun'
    #
    # EOF
    # sudo apt install -y imagemagick

    # 下载并安装 rsvg-convert，mdmath.nvim 插件
    # TODO 一定要使用 apt 安装吗
    # sudo apt install -y librsvg2-bin

    # 下载并安装 nvm npm
    # 各种语言服务器以及 opencode 的安装都需要 npm
    # TODO 会有 .nvm 文件夹，是否需要移动到 BASE
    export NVM_DIR="${NVM_DIR:-$HOME/.nvm}"
    [ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
    if ! command -v nvm &> /dev/null; then
        curl -o- ${GITHUB_PREFIX}https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.5/install.sh | bash
        cat << 'EOF' >> "$HOME/.zshrc"
# nvm
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"  # This loads nvm
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"  # This loads nvm bash_completion

EOF
        [ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
    else
        echo "[SUCCESS] nvm installed"
    fi

    if ! nvm ls 24 | grep -q 'v24' &> /dev/null; then
        nvm install 24
    else
        echo "[SUCCESS] node 24 installed"
    fi

    # 下载并安装 fzf
    if ! command -v fzf &> /dev/null; then
        curl -O -L ${GITHUB_PREFIX}https://github.com/junegunn/fzf/releases/download/v0.67.0/fzf-0.67.0-linux_amd64.tar.gz
        tar -xzf fzf-0.67.0-linux_amd64.tar.gz
        chmod +x fzf
        mv fzf "$HOME/.local/bin/fzf"
        cat << 'EOF' >> "$HOME/.zshrc"
# Set up fzf key bindings and fuzzy completion
source <(fzf --zsh)
[ -f ~/.config/fzf/fzf.zsh ] && source ~/.config/fzf/fzf.zsh

EOF
        rm -rf fzf-0.67.0-linux_amd64.tar.gz
    else
        echo "[SUCCESS] fzf installed"
    fi

    # 下载并安装 ripgrep
    # bash 自动补全需要别的配置
    if ! command -v rg &> /dev/null; then
        curl -L -O ${GITHUB_PREFIX}https://github.com/BurntSushi/ripgrep/releases/download/15.1.0/ripgrep-15.1.0-x86_64-unknown-linux-musl.tar.gz
        tar -xzf ripgrep-15.1.0-x86_64-unknown-linux-musl.tar.gz
        chmod +x ./ripgrep-15.1.0-x86_64-unknown-linux-musl/rg
        dir="$HOME/.zsh-complete"
        if ! [ -d "$dir" ]; then
            mkdir -p "$dir"
            ./ripgrep-15.1.0-x86_64-unknown-linux-musl/rg --generate complete-zsh > "$dir/_rg"
            if ! grep -q 'fpath=($HOME/.zsh-complete $fpath)' "$HOME/.zshrc" &> /dev/null; then
                echo 'fpath=($HOME/.zsh-complete $fpath)' >> "$HOME/.zshrc"
            fi
            if ! grep -q 'export RIPGREP_CONFIG_PATH=$HOME/.config/ripgrep.conf' "$HOME/.zshrc" &> /dev/null; then
                echo 'export RIPGREP_CONFIG_PATH=$HOME/.config/ripgrep.conf' >> "$HOME/.zshrc"
            fi
        fi
        mv ripgrep-15.1.0-x86_64-unknown-linux-musl/rg "$HOME/.local/bin/rg"
        rm -rf ripgrep-15.1.0-x86_64-unknown-linux-musl
        rm -rf ripgrep-15.1.0-x86_64-unknown-linux-musl.tar.gz
    else
        echo "[SUCCESS] ripgrep installed"
    fi

    # 下载并安装 zoxide
    if ! command -v zoxide &> /dev/null; then
        curl -sSfL ${GITHUB_PREFIX}https://raw.githubusercontent.com/ajeetdsouza/zoxide/main/install.sh | sh
        cat << 'EOF' >> "$HOME/.zshrc"
# zoxide
eval "$(zoxide init zsh)"
alias cd='z'

EOF
    else
        echo "[SUCCESS] zoxide installed"
    fi

    # 下载并安装 opencode
    # TODO 文件将被安装到 $HOME/.opencode 目录下
    # 是否需要挂载到持久化存储
    # 还有 opencode 的配置文件
    if ! command -v opencode &> /dev/null; then
        curl -fsSL https://opencode.ai/install | bash
        cat << 'EOF' >> "$HOME/.zshrc"
# opencode
OPENCODE_ENABLE_EXA=1
export PATH=$HOME/.opencode/bin:$PATH

EOF
    else
        echo "[SUCCESS] opencode installed"
    fi

    # 下载并安装 bat
    if ! command -v bat &> /dev/null; then
        curl -L -O ${GITHUB_PREFIX}https://github.com/sharkdp/bat/releases/download/v0.26.1/bat-v0.26.1-x86_64-unknown-linux-gnu.tar.gz
        tar -xf bat-v0.26.1-x86_64-unknown-linux-gnu.tar.gz
        chmod +x bat-v0.26.1-x86_64-unknown-linux-gnu/bat
        mv bat-v0.26.1-x86_64-unknown-linux-gnu/bat "$HOME/.local/bin/bat"
        # 建立theme 缓存
        bat cache --build
        rm -r bat-v0.26.1-x86_64-unknown-linux-gnu
        rm -rf bat-v0.26.1-x86_64-unknown-linux-gnu.tar.gz
    else
        echo "[SUCCESS] bat installed"
    fi

    # 下载并安装 lazygit
    if ! command -v lazygit &> /dev/null; then
        curl -L -O ${GITHUB_PREFIX}https://github.com/jesseduffield/lazygit/releases/download/v0.59.0/lazygit_0.59.0_linux_x86_64.tar.gz
        mkdir lazygit
        tar -xf lazygit_0.59.0_linux_x86_64.tar.gz -C lazygit
        chmod +x lazygit/lazygit
        mv lazygit/lazygit "$HOME/.local/bin/lazygit"
        cat << 'EOF' >> "$HOME/.zshrc"
alias lg="lazygit"

EOF
        rm -r lazygit
        rm -rf lazygit_0.59.0_linux_x86_64.tar.gz
    else
        echo "[SUCCESS] lazygit installed"
    fi

    # TODO install font
    # 这个应该不是在服务器上安装，而是在自己的电脑上安装
    # 1. download JetBrainsMono Nerd AND FantasqueSansM Nerd Font 
    # 2. install
    # in ubuntu
    # for font_file in *.ttf *.otf; do
    #     sudo cp "$font_file" /usr/share/fonts/truetype/
    #     sudo fc-cache -f -v
    # done

    rm -f -- *.tar.gz
    rm -f -- *.gz

    cleanup_mirror
}

main "$@"

