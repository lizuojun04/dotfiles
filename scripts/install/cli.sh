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

NVIM_VERSION=0.13.0
TREE_SITTER_VERSION=0.27.2

download_release() {
    local url="$1" file="$2" sha256="$3"
    require_tools sha256sum
    curl -fL --retry 3 -o "$file" "${GITHUB_PREFIX}$url"
    printf '%s  %s\n' "$sha256" "$file" | sha256sum -c -
}

configure_nvim_editor() {
    local rc="$HOME/.zshrc"
    # 只移除旧安装器写入的 AppRun 设置，保留用户自己的 EDITOR 和软链接。
    [ -e "$rc" ] || touch "$rc"
    if grep -qF 'nvim_app/AppRun' "$rc"; then
        sed -i --follow-symlinks \
            -e "\\|^alias nvim='\$HOME/\\.local/bin/nvim_app/AppRun'\$|d" \
            -e '\|^export EDITOR="$HOME/\.local/bin/nvim_app/AppRun"$|d' "$rc"
    fi
    if ! grep -Eq '^(export +)?EDITOR=' "$rc"; then
        printf '%s\n' 'export EDITOR="$HOME/.local/bin/nvim"' >> "$rc"
    fi
}

install_nvim() {
    local target="$HOME/.local/opt/nvim" link="$HOME/.local/bin/nvim"
    local archive=nvim-linux-x86_64.tar.gz version stage
    if [[ -e "$link" || -L "$link" ]] && [[ "$(readlink "$link")" != ../opt/nvim/bin/nvim ]]; then
        print_error "已有其他 Neovim 入口，未覆盖：$link"
        return 1
    fi
    if [[ -L "$target" || ( -e "$target" && ! -x "$target/bin/nvim" ) ]]; then
        print_error "安装目录冲突，未覆盖：$target"
        return 1
    fi
    if ! version=$("$target/bin/nvim" --version 2>/dev/null) || [[ ${version%%$'\n'*} != "NVIM v$NVIM_VERSION" ]]; then
        if [ -d "$target" ] && [ ! -L "$link" ]; then
            print_error "已有独立安装，未覆盖：$target"
            return 1
        fi
        download_release "https://github.com/neovim/neovim/releases/download/v$NVIM_VERSION/$archive" \
            "$archive" c5729f72f4e1928b5a986237f6b9e0751471724734389c3d6110dab857a805a0
        mkdir -p "$HOME/.local/opt"
        stage=$(mktemp -d "$HOME/.local/opt/.nvim.XXXXXXXX")
        if ! tar -xzf "$archive" -C "$stage" ||
           ! "$stage/nvim-linux-x86_64/bin/nvim" --clean --headless +qa; then
            rm -r -- "$stage"
            return 1
        fi
        if [ -d "$target" ]; then
            mv "$target" "$stage/previous"
        fi
        if ! mv -T "$stage/nvim-linux-x86_64" "$target"; then
            [ ! -d "$stage/previous" ] || mv "$stage/previous" "$target"
            return 1
        fi
        rm -r -- "$stage"
    fi
    [ -L "$link" ] || ln -sT ../opt/nvim/bin/nvim "$link"
    "$link" --version
    configure_nvim_editor
}

tree_sitter_version_ok() {
    local output
    # 部分 glibc 版本下程序返回 0，但会先打印动态链接器警告。
    output=$("$1" --version 2>&1) && [[ "$output " == "tree-sitter $TREE_SITTER_VERSION "* ]]
}

install_treesitter() {
    local target="$HOME/.local/bin/tree-sitter" archive=tree-sitter-linux-x64.gz
    if tree_sitter_version_ok "$target"; then
        "$target" --version
        return
    fi
    download_release "https://github.com/tree-sitter/tree-sitter/releases/download/v$TREE_SITTER_VERSION/$archive" \
        "$archive" 7ed56d152c52437397b9fcaa43cf341f49933cecc1ca291843f0d347c6e2cb3a
    gzip -dc "$archive" > tree-sitter
    chmod +x tree-sitter
    if ! tree_sitter_version_ok ./tree-sitter; then
        print_info "官方二进制与当前运行库不匹配，使用 Cargo 编译 tree-sitter $TREE_SITTER_VERSION"
        export PATH="${CARGO_HOME:-$HOME/.cargo}/bin:$PATH"
        require_tools cargo rustc cc
        cargo install --locked --version "=$TREE_SITTER_VERSION" --root "$PWD/build" tree-sitter-cli
        mv build/bin/tree-sitter ./tree-sitter
        if ! tree_sitter_version_ok ./tree-sitter; then
            print_error "tree-sitter $TREE_SITTER_VERSION 验证失败"
            return 1
        fi
    fi
    mv -fT ./tree-sitter "$target"
    "$target" --version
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
        print_info "install codex ----------------------------------------------------"
        curl -fsSL https://chatgpt.com/codex/install.sh | CODEX_NON_INTERACTIVE=1 sh
        codex --version
        persist_directory "$HOME/.codex"
    else
        print_success "codex installed"
    fi

    # Let Codex merge these keys into the user's TOML, including an existing [tui].
    timeout 30s python3 - <<'PY'
import json
import subprocess

settings = {
    "notifications": ["agent-turn-complete"],
    "notification_method": "osc777",
    "notification_condition": "always",
}
edits = [{"keyPath": "tui." + key, "value": value, "mergeStrategy": "replace"}
         for key, value in settings.items()]
with subprocess.Popen(["codex", "app-server"], stdin=subprocess.PIPE,
                      stdout=subprocess.PIPE, text=True) as server:
    def request(number, method, params):
        print(json.dumps(dict(id=number, method=method, params=params)), file=server.stdin, flush=True)
        for line in server.stdout:
            reply = json.loads(line)
            if reply.get("id") == number:
                if "error" in reply:
                    raise SystemExit(reply["error"]["message"])
                return
        raise SystemExit("Codex exited before confirming " + method)

    try:
        request(1, "initialize", {"clientInfo": {"name": "dotfiles", "version": "1"}})
        print('{"method":"initialized","params":{}}', file=server.stdin, flush=True)
        request(2, "config/batchWrite", {"edits": edits})
    finally:
        server.terminate()
PY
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
