#!/usr/bin/env bash
# server = 公共工具；desktop = 公共工具 + Hyprland、satty、kd 和桌面 Shell 工具。
set -o pipefail
DOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
PROFILE=server
PRIVILEGE=none
USE_MIRROR=0
USE_PROXY=0
DRY_RUN=0
HYPRLAND_REF="${HYPRLAND_REF:-v0.52.2}"
HYPRLAND_SOURCE="${HYPRLAND_SOURCE:-}"
SATTY_VERSION="${SATTY_VERSION:-v0.20.0}"
BASE=""
GITHUB_PREFIX=""
# shellcheck source=scripts/install/common.sh
source "$DOT_DIR/scripts/install/common.sh"
# shellcheck source=scripts/install/system.sh
source "$DOT_DIR/scripts/install/system.sh"
# shellcheck source=scripts/install/cli.sh
source "$DOT_DIR/scripts/install/cli.sh"
# shellcheck source=scripts/install/desktop.sh
source "$DOT_DIR/scripts/install/desktop.sh"

print_help() {
    cat <<'EOF'
Usage: bash install.sh [options]
  --profile server|desktop  默认 server；desktop 额外安装 Hyprland、satty、kd 和桌面 Shell 工具
  --sudo                    允许安装系统依赖（需要 sudo 或 root）
  --no-sudo                 只安装用户目录工具，缺失依赖时跳过（默认）
  --base PATH               可选持久化目录，必须已存在且可写
  --use-mirror              GitHub 使用 gh-proxy.com，仅影响本次安装
  --use-proxy               使用 127.0.0.1:7890 的 HTTP/SOCKS 代理
  --dry-run                 显示计划，不下载、不写配置、不执行 sudo
  --hyprland-source PATH    使用已有 Hyprland 源码，不切换分支或更新仓库
  --hyprland-ref REF        官方 tag（默认 v0.52.2；其他版本需自行匹配依赖）
  --satty-version VERSION   satty 官方 release（默认 v0.20.0，兼容 Ubuntu 24.04）
  -h, --help                显示帮助
EOF
}
main() {
    while [ "$#" -gt 0 ]; do
        case "$1" in
            -h|--help) print_help; return 0 ;;
            --profile|--base|--hyprland-source|--hyprland-ref|--satty-version)
                if [ "$#" -lt 2 ] || [[ "$2" == --* ]] || [ -z "$2" ]; then
                    print_error "$1 需要一个值"; return 2
                fi
                case "$1" in
                    --profile) PROFILE="$2" ;;
                    --hyprland-ref) HYPRLAND_REF="$2" ;;
                    --satty-version) SATTY_VERSION="$2" ;;
                    --hyprland-source)
                        HYPRLAND_SOURCE="$(realpath -e -- "$2")" || return 2
                        if [ ! -f "$HYPRLAND_SOURCE/CMakeLists.txt" ]; then
                            print_error "Hyprland 源码目录缺少 CMakeLists.txt"; return 2
                        fi ;;
                    --base)
                        BASE="$(realpath -e -- "$2")" || return 2
                        if [ ! -d "$BASE" ] || [ ! -w "$BASE" ]; then
                            print_error "--base 必须是已有且可写的目录"; return 2
                        fi ;;
                esac
                shift 2 ;;
            --sudo) PRIVILEGE=sudo; shift ;;
            --no-sudo) PRIVILEGE=none; shift ;;
            --use-mirror) USE_MIRROR=1; shift ;;
            --use-proxy) USE_PROXY=1; shift ;;
            --dry-run) DRY_RUN=1; shift ;;
            *) print_error "未知参数：$1"; return 2 ;;
        esac
    done
    case "$PROFILE" in
        server|desktop) ;;
        *) print_error "profile 只能是 server 或 desktop"; return 2 ;;
    esac
    if [ "$PROFILE" = desktop ] && [ "$PRIVILEGE" != sudo ]; then
        print_error "desktop 模式需要 --sudo"; return 2
    fi
    if [ "$(uname -s)" != Linux ] || [ "$(uname -m)" != x86_64 ]; then
        print_error "当前 CLI 下载包只支持 Linux x86_64"; return 2
    fi
    detect_package_manager
    print_info "环境=$PROFILE 权限=$PRIVILEGE 包管理器=$PACKAGE_MANAGER"
    print_info "持久化目录=${BASE:-未启用}"
    if [ "$DRY_RUN" -eq 1 ]; then
        print_plan; return 0
    fi
    setup_network
    if [ "$PROFILE" = desktop ]; then
        desktop_preflight || return 1
    fi
    if [ "$PRIVILEGE" = sudo ]; then
        setup_privilege || return 1
        install_system_dependencies || return 1
    fi
    export PATH="$HOME/.local/bin:$HOME/.local/kitty.app/bin:$HOME/.opencode/bin:$PATH"
    local tool
    for tool in curl git tar gzip; do
        if ! command -v "$tool" >/dev/null 2>&1; then
            print_error "缺少基础命令 $tool；请预装，或使用 --sudo"; return 1
        fi
    done
    mkdir -p "$HOME/.local/bin" || return 1
    WORK_DIR="$(mktemp -d /tmp/dotfiles-install.XXXXXXXX)" || return 1
    trap cleanup_workdir EXIT
    trap 'exit 130' INT
    trap 'exit 143' TERM
    install_cli
    run_step system-tools install_system_tools
    if [ "$PROFILE" = desktop ]; then
        install_desktop
    fi
    print_summary
    [ "${#FAILED[@]}" -eq 0 ]
}
if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
    main "$@"
fi
