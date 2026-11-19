#!/usr/bin/env bash
detect_package_manager() {
    PACKAGE_MANAGER=unsupported
    SYSTEM_PACKAGES=()
    SYSTEM_TOOLS=()
    local ID="" ID_LIKE=""
    [ ! -r /etc/os-release ] || source /etc/os-release
    case " $ID $ID_LIKE " in
        *" debian "*|*" ubuntu "*)
            PACKAGE_MANAGER=apt
            SYSTEM_PACKAGES=(ca-certificates curl git zsh tar gzip unzip xz-utils
                build-essential autoconf automake libtool-bin pkg-config)
            SYSTEM_TOOLS=(imagemagick librsvg2-bin timg bubblewrap) ;;
        *" arch "*)
            PACKAGE_MANAGER=pacman
            SYSTEM_PACKAGES=(ca-certificates curl git zsh tar gzip unzip xz
                base-devel autoconf automake libtool pkgconf)
            SYSTEM_TOOLS=(imagemagick librsvg timg bubblewrap) ;;
        *" fedora "*|*" rhel "*)
            PACKAGE_MANAGER=dnf
            SYSTEM_PACKAGES=(ca-certificates curl git zsh tar gzip unzip xz
                gcc gcc-c++ make autoconf automake libtool pkgconf-pkg-config)
            SYSTEM_TOOLS=(ImageMagick librsvg2-tools timg bubblewrap) ;;
    esac
}
setup_privilege() {
    SUDO=()
    if [ "$PACKAGE_MANAGER" = unsupported ]; then
        print_error "当前发行版尚未提供系统依赖安装方案；可使用 --no-sudo"; return 1
    fi
    if [ "$(id -u)" -ne 0 ]; then
        command -v sudo >/dev/null 2>&1 || {
            print_error "找不到 sudo，请使用 --no-sudo"; return 1
        }
        sudo -v || return 1
        SUDO=(sudo)
        if [ "$USE_PROXY" -eq 1 ]; then
            SUDO+=("--preserve-env=http_proxy,https_proxy,all_proxy,HTTP_PROXY,HTTPS_PROXY,ALL_PROXY")
        fi
    fi
}
apt_command() {
    local options=()
    if [ "$USE_PROXY" -eq 1 ]; then
        options=(-o Acquire::http::Proxy=http://127.0.0.1:7890
                 -o Acquire::https::Proxy=http://127.0.0.1:7890)
    fi
    "${SUDO[@]}" apt-get "${options[@]}" "$@"
}
install_packages() {
    case "$PACKAGE_MANAGER" in
        apt) apt_command install -y --no-install-recommends "$@" ;;
        pacman) "${SUDO[@]}" pacman -S --needed --noconfirm "$@" ;;
        dnf) "${SUDO[@]}" dnf install -y "$@" ;;
        *) print_error "不支持的包管理器"; return 1 ;;
    esac
}
install_system_dependencies() {
    if [ "$PACKAGE_MANAGER" = apt ]; then
        apt_command update || return 1
    fi
    install_packages "${SYSTEM_PACKAGES[@]}"
}
install_system_tools() {
    if [ "$PRIVILEGE" = sudo ]; then
        local package status=0
        for package in "${SYSTEM_TOOLS[@]}"; do
            install_packages "$package" || status=1
        done
        return "$status"
    fi
    require_tools timg rsvg-convert bwrap
    if ! command -v magick >/dev/null 2>&1 && ! command -v convert >/dev/null 2>&1; then
        print_info "跳过：缺少 ImageMagick，需要管理员安装"; return 77
    fi
}
