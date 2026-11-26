#!/usr/bin/env bash
SUCCEEDED=()
SKIPPED=()
FAILED=()
WORK_DIR=""
print_info() { printf '[INFO] %s\n' "$*"; }
print_success() { printf '[SUCCESS] %s\n' "$*"; }
print_error() { printf '[ERROR] %s\n' "$*" >&2; }

setup_network() {
    if [ "$USE_PROXY" -eq 1 ]; then
        export HTTP_PROXY=http://127.0.0.1:7890
        export HTTPS_PROXY="$HTTP_PROXY" ALL_PROXY=socks5h://127.0.0.1:7890
        export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY" all_proxy="$ALL_PROXY"
    fi
    if [ "$USE_MIRROR" -eq 1 ]; then
        GITHUB_PREFIX=https://gh-proxy.com/
        # 仅添加进程级 git 配置，保留用户已有配置。
        local count=${GIT_CONFIG_COUNT:-0}
        export "GIT_CONFIG_KEY_$count=url.${GITHUB_PREFIX}https://github.com/.insteadOf"
        export "GIT_CONFIG_VALUE_$count=https://github.com/"
        export GIT_CONFIG_COUNT=$((count + 1))
    fi
}
require_tools() {
    local tool missing=()
    for tool in "$@"; do
        command -v "$tool" >/dev/null 2>&1 || missing+=("$tool")
    done
    if [ "${#missing[@]}" -gt 0 ]; then
        print_info "跳过：缺少依赖 ${missing[*]}；可预装后重试或使用 --sudo"
        exit 77
    fi
}
persist_directory() {
    local source="$1" target
    [ -n "$BASE" ] || return 0
    [ -d "$source" ] || return 0
    [ ! -L "$source" ] || return 0
    target="$BASE/${source##*/}"
    [ "$source" != "$target" ] || return 0
    if [ -e "$target" ] || [ -L "$target" ]; then
        print_error "持久化目标已存在，未覆盖：$target"; return 1
    fi
    mv -- "$source" "$target" || return 1
    if ! ln -s -- "$target" "$source"; then
        mv -- "$target" "$source"
        return 1
    fi
}
run_step() {
    local name="$1" status
    shift
    print_info "安装/检查 $name"
    # 独立下载目录和子 shell；失败终止该步骤，继续处理其余工具。
    (
        set -e
        set -o pipefail
        mkdir -p "$WORK_DIR/$name"
        cd "$WORK_DIR/$name"
        "$@"
    ) 2>&1 | tee "$WORK_DIR/$name.log"
    status=$?
    case "$status" in
        0) SUCCEEDED+=("$name"); print_success "$name 就绪" ;;
        77) SKIPPED+=("$name") ;;
        *) FAILED+=("$name"); print_error "$name 失败（退出码 $status）" ;;
    esac
    return 0
}
cleanup_workdir() {
    if [ "${#FAILED[@]}" -gt 0 ]; then
        print_info "保留下载目录与安装日志：$WORK_DIR"
        return 0
    fi
    # 仅清理本次 mktemp 创建的下载目录。
    if [[ "$WORK_DIR" == /tmp/dotfiles-install.* ]] && [ -d "$WORK_DIR" ]; then
        rm -r -- "$WORK_DIR"
    fi
}
print_plan() {
    if [ "$PRIVILEGE" = sudo ]; then
        print_info "系统依赖：${SYSTEM_PACKAGES[*]}"
        print_info "系统工具：${SYSTEM_TOOLS[*]}"
    else
        print_info "不调用 sudo，不安装系统包；按已有依赖安装用户目录工具"
        print_info "检查系统工具：timg、ImageMagick、rsvg-convert、bubblewrap"
    fi
    print_info "公共工具：kitty oh-my-zsh mihomo(--use-proxy) neovim tree-sitter utftex"
    print_info "公共工具：nvm/node24 fzf ripgrep zoxide opencode codex bat lazygit yazi"
    if [ "$PROFILE" = desktop ]; then
        print_info "桌面额外应用：Hyprland satty kd fzfp github-contrib cpic"
        print_info "Hyprland：$HYPRLAND_REF 官方源码编译（已安装则跳过）"
        print_info "Hyprland 编译依赖：GCC 15.2 源码构建、独立 venv 中的 CMake/Meson、Wayland、libinput、libxkbcommon、xcb-util-errors、Hypr 配套库"
        print_info "satty：$SATTY_VERSION 官方 release 二进制（已安装则跳过）"
    fi
}
print_summary() {
    print_info "就绪：${SUCCEEDED[*]:-无}"
    print_info "跳过：${SKIPPED[*]:-无}"
    print_info "失败：${FAILED[*]:-无}"
    print_info "跳过项补齐依赖后可重试；失败项会使脚本返回非零退出码"
}
