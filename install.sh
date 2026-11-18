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
DOT_DIR="$(dirname "$(realpath "${BASH_SOURCE[0]}")")"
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

print_info() {
    local str="$1"
    local COLOR_BLUE="\033[34m"
    local COLOR_RESET="\033[0m"
    printf "${COLOR_BLUE}[INFO]${COLOR_RESET} %s\n" "$str"
}
print_success() {
    local str="$1"
    local COLOR_GREEN="\033[32m"
    local COLOR_RESET="\033[0m"
    printf "${COLOR_GREEN}[SUCCESS]${COLOR_RESET} %s\n" "$str"
}
print_error() {
    local str="$1"
    local COLOR_RED="\033[31m"
    local COLOR_RESET="\033[0m"
    printf "${COLOR_RED}[ERROR]${COLOR_RESET} %s\n" "$str"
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
        print_info "install kitty ---------------------------------------------------"
        curl -L https://sw.kovidgoyal.net/kitty/installer.sh | sh /dev/stdin
    else
        print_success "kitty installed"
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
    # if ! command -v omz &> /dev/null; then
    if ! [ -d "$HOME/.oh-my-zsh" ]; then
        print_info "install omz ---------------------------------------------------"
        sh -c "$(curl -fsSL ${GITHUB_PREFIX}https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended
        ZSH="$HOME/.oh-my-zsh"
        ZSH_CUSTOM="$HOME/.oh-my-zsh/custom"
        if [ -e "$DOT_DIR/pear-tree.zsh-theme" ]; then
            cp "$DOT_DIR/pear-tree.zsh-theme" "$HOME/.oh-my-zsh/themes/pear-tree.zsh-theme"
        else
            print_error "$DOT_DIR/pear-tree.zsh-theme not found"
        fi
        if ! [ -e "$ZSH_CUSTOM/plugins/zsh-autosuggestions" ]; then
            git clone https://github.com/zsh-users/zsh-autosuggestions "$ZSH_CUSTOM/plugins/zsh-autosuggestions"
        fi
        if ! [ -e "$ZSH_CUSTOM/plugins/zsh-syntax-highlighting" ]; then
            git clone https://github.com/zsh-users/zsh-syntax-highlighting.git "$ZSH_CUSTOM/plugins/zsh-syntax-highlighting"
        fi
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
        if [ -d "$BASE" ] &> /dev/null; then
            mv "$HOME/.oh-my-zsh" "$BASE"
            ln -s "$BASE/.oh-my-zsh" "$HOME/.oh-my-zsh"
        fi
    else
        print_success "omz installed"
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
        if ! command -v mihomo &> /dev/null; then
            print_info "install mihomo ---------------------------------------------------"
            if ! [ -e "./mihomo-linux-amd64-v1.19.20.gz" ]; then
                curl -L -O ${GITHUB_PREFIX}https://github.com/MetaCubeX/mihomo/releases/download/v1.19.20/mihomo-linux-amd64-v1.19.20.gz
            fi
            if command -v gzip &> /dev/null; then
                gzip -d mihomo-linux-amd64-v1.19.20.gz
                chmod +x mihomo-linux-amd64-v1.19.20
                mv mihomo-linux-amd64-v1.19.20 "$HOME/.local/bin/mihomo"
                mkdir -p "$HOME/.config/mihomo"
                if ! [ -e "$HOME/.config/mihomo/geoip.metadb" ]; then
                    curl -L -O ${GITHUB_PREFIX}https://github.com/MetaCubeX/meta-rules-dat/releases/download/latest/geoip.dat  
                    mv geoip.dat "$HOME/.config/mihomo/geoip.metadb"
                fi
                if ! [ -e "$HOME/.config/mihomo/geosite.dat" ]; then
                    curl -L -O ${GITHUB_PREFIX}https://gh-proxy.com/https://github.com/MetaCubeX/meta-rules-dat/releases/download/latest/geosite.dat
                    mv geosite.dat "$HOME/.config/mihomo/geosite.dat"
                fi
            else
                print_error "gzip not found, please install gzip first"
            fi
        else
            print_success "mihomo installed"
        fi
    fi

    # 下载并安装 nvim
    if ! [ -f "$HOME/.local/bin/nvim_app/AppRun" ] && ! command -v nvim &> /dev/null; then
        print_info "install nvim ---------------------------------------------------"
        if ! [ -e "./nvim-linux-x86_64.appimage" ]; then
            curl -L -O ${GITHUB_PREFIX}https://github.com/neovim/neovim/releases/download/v0.11.7/nvim-linux-x86_64.appimage
        fi
        chmod +x nvim-linux-x86_64.appimage
        ./nvim-linux-x86_64.appimage --appimage-extract
        mv squashfs-root "$HOME/.local/bin/nvim_app"
        cat << 'EOF' >> "$HOME/.zshrc"
alias nvim='$HOME/.local/bin/nvim_app/AppRun'
export EDITOR="$HOME/.local/bin/nvim_app/AppRun"

EOF
        rm -rf nvim-linux-x86_64.appimage
    else
        print_success "nvim installed"
    fi
    
    # 下载并安装 tree-sitter
    if ! command -v tree-sitter &> /dev/null; then
        print_info "install tree-sitter ---------------------------------------------------"
        if ! [ -e "./tree-sitter-linux-x64.gz" ]; then
            curl -L -O ${GITHUB_PREFIX}https://github.com/tree-sitter/tree-sitter/releases/download/v0.25.10/tree-sitter-linux-x64.gz
        fi
        if command -v gzip &> /dev/null; then
            gzip -d tree-sitter-linux-x64.gz
            chmod +x tree-sitter-linux-x64
            mv tree-sitter-linux-x64 "$HOME/.local/bin/tree-sitter"
            rm -rf tree-sitter-linux-x64.gz
        else
            print_error "gzip not found, please install gzip first"
        fi
    else
        print_success "tree-sitter installed"
    fi

    if ! command -v utftex &> /dev/null; then
        print_info "install utftex ---------------------------------------------------"
        # sudo apt install libtool-bin
        if command -v libtool &> /dev/null; then
            if ! [ -d "./libtexprintf" ] &> /dev/null; then
                git clone https://github.com/bartp5/libtexprintf.git
            fi
            if (
                cd libtexprintf &&
                ./autogen.sh &&
                ./configure --prefix="$HOME/.local" &&
                make &&
                make install
            ) &> /dev/null; then
                rm -rf libtexprintf
            else
                print_error "utftex install failed"
            fi
        else
            print_error "libtool not installed, use sudo apt install libtool-bin"
        fi
    else
        print_success "utftex installed"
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
    export NVM_DIR="${NVM_DIR:-$HOME/.nvm}"
    [ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
    if ! command -v nvm &> /dev/null; then
        print_info "install nvm ---------------------------------------------------"
        curl -o- ${GITHUB_PREFIX}https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.5/install.sh | bash
        cat << 'EOF' >> "$HOME/.zshrc"
# nvm
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"  # This loads nvm
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"  # This loads nvm bash_completion

EOF
        [ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
        if [ -d "$BASE" ] &> /dev/null; then
            mv "$HOME/.nvm" "$BASE"
            ln -s "$BASE/.nvm" "$HOME/.nvm"
        fi
    else
        print_success "nvm installed"
    fi

    if ! nvm ls 24 | grep -q 'v24' &> /dev/null; then
        print_info "install node ---------------------------------------------------"
        nvm install 24
        if [ -d "$BASE" ] &> /dev/null; then
            mv "$HOME/.nvm" "$BASE"
            ln -s "$BASE/.nvm" "$HOME/.nvm"
        fi
    else
        print_success "node 24 installed"
    fi

    # 下载并安装 fzf
    if ! command -v fzf &> /dev/null; then
        print_info "install fzf ---------------------------------------------------"
        if ! [ -e "./fzf-0.67.0-linux_amd64.tar.gz" ]; then
            curl -O -L ${GITHUB_PREFIX}https://github.com/junegunn/fzf/releases/download/v0.67.0/fzf-0.67.0-linux_amd64.tar.gz
        fi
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
        print_success "fzf installed"
    fi

    # 下载并安装 ripgrep
    # bash 自动补全需要别的配置
    if ! command -v rg &> /dev/null; then
        print_info "install ripgrep ---------------------------------------------------"
        if ! [ -e "./ripgrep-15.1.0-x86_64-unknown-linux-musl.tar.gz" ]; then
            curl -L -O ${GITHUB_PREFIX}https://github.com/BurntSushi/ripgrep/releases/download/15.1.0/ripgrep-15.1.0-x86_64-unknown-linux-musl.tar.gz
        fi
        tar -xzf ripgrep-15.1.0-x86_64-unknown-linux-musl.tar.gz
        chmod +x ./ripgrep-15.1.0-x86_64-unknown-linux-musl/rg
        dir="$HOME/.zsh-complete"
        if ! [ -d "$dir" ]; then
            mkdir -p "$dir"
            ./ripgrep-15.1.0-x86_64-unknown-linux-musl/rg --generate complete-zsh > "$dir/_rg"
            if ! grep -q 'fpath=($HOME/.zsh-complete $fpath)' "$HOME/.zshrc" &> /dev/null; then
                echo 'fpath=($HOME/.zsh-complete $fpath)' >> "$HOME/.zshrc"
            fi
            if ! grep -q 'export RIPGREP_CONFIG_PATH=$HOME/.config/.ripgreprc' "$HOME/.zshrc" &> /dev/null; then
                echo 'export RIPGREP_CONFIG_PATH=$HOME/.config/.ripgreprc' >> "$HOME/.zshrc"
            fi
        fi
        if [ -d "$BASE" ] &> /dev/null; then
            mv "$HOME/.zsh-complete" "$BASE"
            ln -s "$BASE/.zsh-complete" "$HOME/.zsh-complete"
        fi
        if ! grep -q 'function rg()' "$HOME/.zshrc" &> /dev/null; then
            cat << 'EOF' >> "$HOME/.zshrc"
#rg
function rg() {
    command rg "$@" --context-separator="$(printf "%.0s─" $(seq 1 ${COLUMNS:-20}))" 
}

EOF
        fi
        mv ripgrep-15.1.0-x86_64-unknown-linux-musl/rg "$HOME/.local/bin/rg"
        rm -rf ripgrep-15.1.0-x86_64-unknown-linux-musl
        rm -rf ripgrep-15.1.0-x86_64-unknown-linux-musl.tar.gz
    else
        print_success "ripgrep installed"
    fi

    # 下载并安装 zoxide
    if ! command -v zoxide &> /dev/null; then
        print_info "install zoxide ---------------------------------------------------"
        curl -sSfL ${GITHUB_PREFIX}https://raw.githubusercontent.com/ajeetdsouza/zoxide/main/install.sh | sh
        cat << 'EOF' >> "$HOME/.zshrc"
# zoxide
eval "$(zoxide init zsh)"
alias cd='z'

EOF
    else
        print_success "zoxide installed"
    fi

    # 下载并安装 opencode
    # TODO 文件将被安装到 $HOME/.opencode 目录下
    # 是否需要挂载到持久化存储
    # 还有 opencode 的配置文件
#     if ! command -v opencode &> /dev/null; then
#         print_info "install opencode ---------------------------------------------------"
#         curl -fsSL https://opencode.ai/install | bash
#         cat << 'EOF' >> "$HOME/.zshrc"
# # opencode
# OPENCODE_ENABLE_EXA=1
# export PATH=$HOME/.opencode/bin:$PATH
#
# EOF
#         if [ -d "$BASE" ] &> /dev/null; then
#             mv "$HOME/.opencode" "$BASE"
#             ln -s "$BASE/.opencode" "$HOME/.opencode"
#         fi
#     else
#         print_success "opencode installed"
#     fi
    if ! command -v codex &> /dev/null; then
        print_info "install codex ---------------------------------------------------"
        curl -fsSL https://opencode.ai/install | bash
        curl -fsSL https://chatgpt.com/codex/install.sh | CODEX_RELEASE=0.159.3 CODEX_NON_INTERACTIVE=1 sh
        if [ -d "$BASE" ] &> /dev/null; then
            mv "$HOME/.codex" "$BASE"
            ln -s "$BASE/.codex" "$HOME/.codex"
        fi
    else
        print_success "codex installed"
    fi

    # 下载并安装 bat
    if ! command -v bat &> /dev/null; then
        print_info "install bat ---------------------------------------------------"
        if ! [ -e "./bat-v0.26.1-x86_64-unknown-linux-gnu.tar.gz" ]; then
            curl -L -O ${GITHUB_PREFIX}https://github.com/sharkdp/bat/releases/download/v0.26.1/bat-v0.26.1-x86_64-unknown-linux-gnu.tar.gz
        fi
        tar -xf bat-v0.26.1-x86_64-unknown-linux-gnu.tar.gz
        chmod +x bat-v0.26.1-x86_64-unknown-linux-gnu/bat
        # 建立theme 缓存
        ./bat-v0.26.1-x86_64-unknown-linux-gnu/bat cache --build
        mv bat-v0.26.1-x86_64-unknown-linux-gnu/bat "$HOME/.local/bin/bat"
        rm -r bat-v0.26.1-x86_64-unknown-linux-gnu
        rm -rf bat-v0.26.1-x86_64-unknown-linux-gnu.tar.gz
    else
        print_success "bat installed"
    fi

    # 下载并安装 lazygit
    if ! command -v lazygit &> /dev/null; then
        print_info "install lazygit ---------------------------------------------------"
        if ! [ -e "./lazygit_0.59.0_linux_x86_64.tar.gz" ]; then
            curl -L -O ${GITHUB_PREFIX}https://github.com/jesseduffield/lazygit/releases/download/v0.59.0/lazygit_0.59.0_linux_x86_64.tar.gz
        fi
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
        print_success "lazygit installed"
    fi

    if ! command -v yazi &> /dev/null; then
        print_info "install yazi ---------------------------------------------------"
        if ! [ -e "./yazi-x86_64-unknown-linux-musl.zip" ]; then
            curl -L -O ${GITHUB_PREFIX}https://github.com/sxyazi/yazi/releases/download/v26.1.4/yazi-x86_64-unknown-linux-musl.zip
        fi
        unzip yazi-x86_64-unknown-linux-musl.zip
        chmod +x yazi-x86_64-unknown-linux-musl/yazi
        chmod +x yazi-x86_64-unknown-linux-musl/ya
        mv yazi-x86_64-unknown-linux-musl/yazi "$HOME/.local/bin/yazi"
        mv yazi-x86_64-unknown-linux-musl/ya "$HOME/.local/bin/ya"
        if ! [ -e "$HOME/.config/yazi/flavors/modus-vivendi.yazi/" ]; then
            git clone https://github.com/azzamsa/modus-vivendi.yazi.git "$HOME/.config/yazi/flavors/modus-vivendi.yazi"
        fi
        if ! [ -e "$HOME/.config/yazi/flavors/tokyo-night.yazi/" ]; then
            git clone https://github.com/BennyOe/tokyo-night.yazi.git "$HOME/.config/yazi/flavors/tokyo-night.yazi"
        fi
        if ! grep -q 'function y()' "$HOME/.zshrc" &> /dev/null; then
            cat << 'EOF' >> "$HOME/.zshrc"
# yazi
function y() {
	local tmp="$(mktemp -t "yazi-cwd.XXXXXX")" cwd
	command yazi "$@" --cwd-file="$tmp"
	IFS= read -r -d '' cwd < "$tmp"
	[ "$cwd" != "$PWD" ] && [ -d "$cwd" ] && builtin cd -- "$cwd"
	rm -f -- "$tmp"
}

EOF
        fi
        rm -rf yazi-x86_64-unknown-linux-musl.zip
        rm -rf yazi-x86_64-unknown-linux-musl
    else
        print_success "yazi installed"
    fi

    # timg 用来看图片和看视频
    # 1.5.2 适用于 ubuntu24
    # 在 ubuntu22 中没有直接的 deb 包，也不可以直接解压，无法运行
    # 需要从 github 里面下载，然后手动编译安装
    if ! [ -f "$HOME/.local/bin/timg_app/usr/bin/timg" ] && ! command -v timg &> /dev/null; then
        print_info "install timg ---------------------------------------------------"
        if ! [ -e "timg_1.5.2-1build2_amd64.deb" ]; then
            apt download timg=1.5.2-1build2
        fi
        mkdir -p timg_app
        dpkg-deb -x timg_1.5.2-1build2_amd64.deb timg_app
        mv timg_app/usr/bin/timg "$HOME/.local/bin/timg"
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

    cleanup_mirror
}

main "$@"

