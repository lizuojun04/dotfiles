#!/usr/bin/env bash
# 用户目录中的工具；由 install.sh 加载，不单独执行。

install_kitty() {
    # install kitty
    # TODO desktop integration on linux
    if ! command -v kitty &> /dev/null; then
        print_info "install kitty ---------------------------------------------------"
        curl -fL https://sw.kovidgoyal.net/kitty/installer.sh -o kitty-install.sh
        sh kitty-install.sh launch=n
        kitty --version
    else
        print_success "kitty installed"
    fi
}

install_shell() {
    # 防止未创建
    if ! [ -e "$HOME/.zshrc" ]; then
        touch "$HOME/.zshrc"
    fi

    # 防止未创建
    if ! [ -d "$HOME/.local/bin/" ]; then
        mkdir -p "$HOME/.local/bin"
    fi

    require_tools zsh git curl

    # 下载并配置 oh-my-zsh
    # if ! command -v omz &> /dev/null; then
    if ! [ -d "$HOME/.oh-my-zsh" ]; then
        print_info "install omz ---------------------------------------------------"
        curl -fsSL "${GITHUB_PREFIX}https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh" -o omz-install.sh
        sh omz-install.sh --unattended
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
        persist_directory "$HOME/.oh-my-zsh"
    else
        print_success "omz installed"
    fi

    # omz 会备份覆盖原本的 .zshrc
    # 需要将所有对 .zshrc 的修改放在 omz 之后
    configure_shell_path
}

configure_shell_path() {
    local line='export PATH="$HOME/.local/bin:$HOME/.local/kitty.app/bin:$HOME/.opencode/bin:$PATH"'
    touch "$HOME/.zshrc"
    if ! grep -qF "$line" "$HOME/.zshrc"; then
        printf '%s\n' "$line" >> "$HOME/.zshrc"
    fi
}

install_proxy() {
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
                curl -fL -O ${GITHUB_PREFIX}https://github.com/MetaCubeX/mihomo/releases/download/v1.19.20/mihomo-linux-amd64-v1.19.20.gz
            fi
            if command -v gzip &> /dev/null; then
                gzip -d mihomo-linux-amd64-v1.19.20.gz
                chmod +x mihomo-linux-amd64-v1.19.20
                mv mihomo-linux-amd64-v1.19.20 "$HOME/.local/bin/mihomo"
                mkdir -p "$HOME/.config/mihomo"
                if ! [ -e "$HOME/.config/mihomo/geoip.metadb" ]; then
                    curl -fL -O ${GITHUB_PREFIX}https://github.com/MetaCubeX/meta-rules-dat/releases/download/latest/geoip.dat
                    mv geoip.dat "$HOME/.config/mihomo/geoip.metadb"
                fi
                if ! [ -e "$HOME/.config/mihomo/geosite.dat" ]; then
                    curl -fL -O ${GITHUB_PREFIX}https://github.com/MetaCubeX/meta-rules-dat/releases/download/latest/geosite.dat
                    mv geosite.dat "$HOME/.config/mihomo/geosite.dat"
                fi
            else
                print_error "gzip not found, please install gzip first"
            fi
        else
            print_success "mihomo installed"
        fi
    fi
}

install_nvim() {
    # 下载并安装 nvim
    if ! [ -f "$HOME/.local/bin/nvim_app/AppRun" ] && ! command -v nvim &> /dev/null; then
        print_info "install nvim ---------------------------------------------------"
        if ! [ -e "./nvim-linux-x86_64.appimage" ]; then
            curl -fL -O ${GITHUB_PREFIX}https://github.com/neovim/neovim/releases/download/v0.11.7/nvim-linux-x86_64.appimage
        fi
        chmod +x nvim-linux-x86_64.appimage
        ./nvim-linux-x86_64.appimage --appimage-extract
        ./squashfs-root/AppRun --version > /dev/null
        mv squashfs-root "$HOME/.local/bin/nvim_app"
        cat << 'EOF' >> "$HOME/.zshrc"
alias nvim='$HOME/.local/bin/nvim_app/AppRun'
export EDITOR="$HOME/.local/bin/nvim_app/AppRun"

EOF
        rm -rf nvim-linux-x86_64.appimage
    else
        print_success "nvim installed"
    fi
}

install_treesitter() {
    # 下载并安装 tree-sitter
    if ! command -v tree-sitter &> /dev/null; then
        print_info "install tree-sitter ---------------------------------------------------"
        if ! [ -e "./tree-sitter-linux-x64.gz" ]; then
            curl -fL -O ${GITHUB_PREFIX}https://github.com/tree-sitter/tree-sitter/releases/download/v0.25.10/tree-sitter-linux-x64.gz
        fi
        if command -v gzip &> /dev/null; then
            gzip -d tree-sitter-linux-x64.gz
            chmod +x tree-sitter-linux-x64
            ./tree-sitter-linux-x64 --version
            mv tree-sitter-linux-x64 "$HOME/.local/bin/tree-sitter"
            rm -rf tree-sitter-linux-x64.gz
        else
            print_error "gzip not found, please install gzip first"
        fi
    else
        print_success "tree-sitter installed"
    fi
}

install_utftex() {
    if ! command -v utftex &> /dev/null; then
        print_info "install utftex ---------------------------------------------------"
        require_tools libtool autoconf automake make cc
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
            ); then
                rm -rf libtexprintf
            else
                print_error "utftex install failed"
                return 1
            fi
        else
            print_error "libtool not installed, use sudo apt install libtool-bin"
        fi
    else
        print_success "utftex installed"
    fi


}

install_node() {
    # 下载并安装 nvm npm
    # 各种语言服务器以及 opencode 的安装都需要 npm
    export NVM_DIR="${NVM_DIR:-$HOME/.nvm}"
    [ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh" --no-use
    if ! command -v nvm &> /dev/null; then
        print_info "install nvm ---------------------------------------------------"
        curl -fsSL "${GITHUB_PREFIX}https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.5/install.sh" -o nvm-install.sh
        PROFILE=/dev/null bash nvm-install.sh
        cat << 'EOF' >> "$HOME/.zshrc"
# nvm
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"  # This loads nvm
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"  # This loads nvm bash_completion

EOF
        [ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh" --no-use
        persist_directory "$HOME/.nvm"
    else
        print_success "nvm installed"
    fi

    if ! nvm version 24 | grep -q 'v24'; then
        print_info "install node ---------------------------------------------------"
        nvm install 24
        persist_directory "$HOME/.nvm"
    else
        print_success "node 24 installed"
    fi
    nvm use 24
    nvm alias default 24
}

install_fzf() {
    # 下载并安装 fzf
    if ! command -v fzf &> /dev/null; then
        print_info "install fzf ---------------------------------------------------"
        if ! [ -e "./fzf-0.67.0-linux_amd64.tar.gz" ]; then
            curl -fL -O ${GITHUB_PREFIX}https://github.com/junegunn/fzf/releases/download/v0.67.0/fzf-0.67.0-linux_amd64.tar.gz
        fi
        tar -xzf fzf-0.67.0-linux_amd64.tar.gz
        chmod +x fzf
        ./fzf --version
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
}

install_ripgrep() {
    # 下载并安装 ripgrep
    # bash 自动补全需要别的配置
    if ! command -v rg &> /dev/null; then
        print_info "install ripgrep ---------------------------------------------------"
        if ! [ -e "./ripgrep-15.1.0-x86_64-unknown-linux-musl.tar.gz" ]; then
            curl -fL -O ${GITHUB_PREFIX}https://github.com/BurntSushi/ripgrep/releases/download/15.1.0/ripgrep-15.1.0-x86_64-unknown-linux-musl.tar.gz
        fi
        tar -xzf ripgrep-15.1.0-x86_64-unknown-linux-musl.tar.gz
        chmod +x ./ripgrep-15.1.0-x86_64-unknown-linux-musl/rg
        ./ripgrep-15.1.0-x86_64-unknown-linux-musl/rg --version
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
        persist_directory "$HOME/.zsh-complete"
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
}

install_zoxide() {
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
}

install_opencode() {
    if ! command -v opencode &> /dev/null; then
        curl -fsSL https://opencode.ai/install | bash
        "$HOME/.opencode/bin/opencode" --version
        persist_directory "$HOME/.opencode"
    fi
}

install_codex() {
    if ! command -v codex &> /dev/null; then
        print_info "install codex ---------------------------------------------------"
        curl -fsSL https://chatgpt.com/codex/install.sh | CODEX_RELEASE=0.159.3 CODEX_NON_INTERACTIVE=1 sh
        codex --version
        persist_directory "$HOME/.codex"
    else
        print_success "codex installed"
    fi
}

install_bat() {
    # 下载并安装 bat
    if ! command -v bat &> /dev/null; then
        print_info "install bat ---------------------------------------------------"
        if ! [ -e "./bat-v0.26.1-x86_64-unknown-linux-gnu.tar.gz" ]; then
            curl -fL -O ${GITHUB_PREFIX}https://github.com/sharkdp/bat/releases/download/v0.26.1/bat-v0.26.1-x86_64-unknown-linux-gnu.tar.gz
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
}

install_lazygit() {
    # 下载并安装 lazygit
    if ! command -v lazygit &> /dev/null; then
        print_info "install lazygit ---------------------------------------------------"
        if ! [ -e "./lazygit_0.59.0_linux_x86_64.tar.gz" ]; then
            curl -fL -O ${GITHUB_PREFIX}https://github.com/jesseduffield/lazygit/releases/download/v0.59.0/lazygit_0.59.0_linux_x86_64.tar.gz
        fi
        mkdir lazygit
        tar -xf lazygit_0.59.0_linux_x86_64.tar.gz -C lazygit
        chmod +x lazygit/lazygit
        lazygit/lazygit --version
        mv lazygit/lazygit "$HOME/.local/bin/lazygit"
        cat << 'EOF' >> "$HOME/.zshrc"
alias lg="lazygit"

EOF
        rm -r lazygit
        rm -rf lazygit_0.59.0_linux_x86_64.tar.gz
    else
        print_success "lazygit installed"
    fi
}

install_yazi() {
    if ! command -v yazi &> /dev/null; then
        require_tools unzip
        print_info "install yazi ---------------------------------------------------"
        if ! [ -e "./yazi-x86_64-unknown-linux-musl.zip" ]; then
            curl -fL -O ${GITHUB_PREFIX}https://github.com/sxyazi/yazi/releases/download/v26.1.4/yazi-x86_64-unknown-linux-musl.zip
        fi
        unzip yazi-x86_64-unknown-linux-musl.zip
        chmod +x yazi-x86_64-unknown-linux-musl/yazi
        chmod +x yazi-x86_64-unknown-linux-musl/ya
        yazi-x86_64-unknown-linux-musl/yazi --version
        yazi-x86_64-unknown-linux-musl/ya --version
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
}

install_dust() {
    if ! command -v dust &> /dev/null; then
        curl -sSfL https://raw.githubusercontent.com/bootandy/dust/refs/heads/master/install.sh | sh
    else
        print_success "dust installed"
    fi
}

install_cli() {
    run_step kitty install_kitty
    run_step oh-my-zsh install_shell
    run_step shell-path configure_shell_path
    if [ "$USE_PROXY" -eq 1 ]; then
        run_step proxy install_proxy
    fi
    run_step neovim install_nvim
    run_step tree-sitter install_treesitter
    run_step utftex install_utftex
    run_step node-24 install_node
    run_step fzf install_fzf
    run_step ripgrep install_ripgrep
    run_step zoxide install_zoxide
    run_step opencode install_opencode
    run_step codex install_codex
    run_step bat install_bat
    run_step lazygit install_lazygit
    run_step yazi install_yazi
    run_step dust install_dust
}
