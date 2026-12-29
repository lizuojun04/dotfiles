#!/usr/bin/env bash
# Ubuntu 24.04：编译固定的 Hyprland 栈，所有新库放到独立前缀。
desktop_preflight() {
    local ID="" VERSION_ID=""
    source /etc/os-release
    if [ "$ID" != ubuntu ] || [[ "$VERSION_ID" != 24.04* ]]; then
        print_error "桌面模块目前针对 Ubuntu 24.04；请先适配当前发行版依赖"
        return 1
    fi
    if [[ ! "$HYPRLAND_REF" =~ ^[a-zA-Z0-9._-]+$ ]] ||
       [[ ! "$SATTY_VERSION" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
        print_error "Hyprland ref 或 satty 版本格式不正确"
        return 1
    fi
    if [ -n "$HYPRLAND_SOURCE" ]; then
        HYPRLAND_SOURCE="$(realpath -e -- "$HYPRLAND_SOURCE")" || return 1
        if [ ! -f "$HYPRLAND_SOURCE/CMakeLists.txt" ]; then
            print_error "Hyprland 源码目录缺少 CMakeLists.txt"
            return 1
        fi
    fi
}

clone_source() {
    local url="$1" ref="$2" directory="$3"
    # 只操作本次工作目录中的全新 checkout。
    git init "$directory"
    git -C "$directory" fetch --depth 1 "$url" "$ref"
    git -C "$directory" checkout --detach FETCH_HEAD
    git -C "$directory" submodule update --init --recursive --depth 1
}

build_cmake_source() {
    local directory="$1"
    shift
    cmake -S "$directory" -B "$directory/dotfiles-build" \
        -DCMAKE_BUILD_TYPE=Release -DBUILD_TESTING=OFF \
        -DCMAKE_INSTALL_PREFIX="$BUILD_PREFIX" -DCMAKE_INSTALL_LIBDIR=lib \
        -DCMAKE_INSTALL_RPATH="$BUILD_PREFIX/lib" "$@"
    cmake --build "$directory/dotfiles-build" --parallel "${BUILD_JOBS:-2}"
    cmake --install "$directory/dotfiles-build"
}

build_meson_source() {
    local directory="$1"
    shift
    meson setup "$directory/dotfiles-build" "$directory" --buildtype=release \
        --prefix="$BUILD_PREFIX" --libdir=lib "$@"
    meson compile -C "$directory/dotfiles-build" -j "${BUILD_JOBS:-2}"
    meson install -C "$directory/dotfiles-build"
}

build_xcb_errors() {
    # Ubuntu 24.04 没有 libxcb-errors-dev；保留 XWayland，单独编译该依赖。
    # 使用自带 configure 的发行包，无需重新生成 Autotools 文件。
    curl -fL --retry 3 https://xcb.freedesktop.org/dist/xcb-util-errors-1.0.1.tar.xz \
        -o xcb-util-errors.tar.xz
    printf '%s  xcb-util-errors.tar.xz\n' \
        5628c87b984259ad927bacd8a42958319c36bdf4b065887803c9d820fb80f357 \
        | sha256sum -c -
    tar -xf xcb-util-errors.tar.xz
    (
        cd xcb-util-errors-1.0.1 || exit 1
        PYTHON=python3 ./configure --prefix="$BUILD_PREFIX" --libdir="$BUILD_PREFIX/lib" \
            --disable-static
        make -j "${BUILD_JOBS:-2}"
        make install
    )
}

build_hyprland_compiler() {
    # 0.52 使用 C++26，官方要求 GCC >= 15。Ubuntu 24.04 仓库版本不足。
    if [ -x "$BUILD_PREFIX/toolchain/bin/g++" ]; then
        return 0
    fi
    curl -fL --retry 3 https://ftp.gnu.org/gnu/gcc/gcc-15.2.0/gcc-15.2.0.tar.xz -o gcc.tar.xz
    # 来自 https://gcc.gnu.org/pub/gcc/releases/gcc-15.2.0/sha512.sum
    printf '%s  gcc.tar.xz\n' \
        89047a2e07bd9da265b507b516ed3635adb17491c7f4f67cf090f0bd5b3fc7f2ee6e4cc4008beef7ca884b6b71dffe2bb652b21f01a702e17b468cca2d10b2de \
        | sha512sum -c -
    tar -xf gcc.tar.xz
    mkdir gcc-build
    (
        cd gcc-build || exit 1
        CC=gcc CXX=g++ ../gcc-15.2.0/configure --prefix="$BUILD_PREFIX/toolchain" \
            --enable-languages=c,c++ --disable-bootstrap --disable-multilib \
            --disable-nls --disable-libsanitizer --disable-libquadmath \
            --disable-libgomp --with-system-zlib
        make -j "${BUILD_JOBS:-2}"
        make install
    )
}

install_hyprland() {
    if command -v Hyprland >/dev/null 2>&1; then
        print_success "Hyprland 已安装，跳过编译（不自动升级运行中的桌面）"
        return 0
    fi
    install_packages python3-venv python3-pip cmake meson ninja-build pkg-config \
        libgmp-dev libmpfr-dev libmpc-dev zlib1g-dev libzstd-dev flex bison texinfo \
        libwayland-dev wayland-protocols \
        libxkbcommon-dev xkb-data libx11-data libpixman-1-dev libcairo2-dev libpango1.0-dev \
        libdrm-dev libinput-dev hwdata libseat-dev libdisplay-info-dev \
        libliftoff-dev libudev-dev libgbm-dev libegl-dev libgles-dev libgl-dev \
        libvulkan-dev libopengl-dev libxcb1-dev libxcb-composite0-dev libxcb-dri3-dev \
        libxcb-ewmh-dev libxcb-icccm4-dev libxcb-present-dev libxcb-render0-dev \
        libxcb-render-util0-dev libxcb-res0-dev libxcb-shm0-dev libxcb-util-dev \
        libxcb-xfixes0-dev libxcb-xinput-dev libxcb-keysyms1-dev \
        xwayland x11proto-dev xcb-proto libx11-xcb-dev libx11-dev libxfixes-dev \
        libxrender-dev libxcursor-dev libxcomposite-dev libzip-dev librsvg2-dev \
        libtomlplusplus-dev libpugixml-dev libmagic-dev libjpeg-dev libwebp-dev \
        libpng-dev libre2-dev uuid-dev libffi-dev libexpat1-dev libxml2-dev \
        libevdev-dev libmtdev-dev libwacom-dev libgudev-1.0-dev

    # Ubuntu 24.04 的 CMake 3.28 不支持目标项目所需的 3.30+。
    # 只在本次构建的 venv 中安装，不修改系统 Python。
    python3 -m venv toolchain
    toolchain/bin/python -m pip install --disable-pip-version-check cmake==3.31.6 meson==1.7.2
    BUILD_PREFIX="$HOME/.local/opt/hyprland-$HYPRLAND_REF"
    mkdir -p "$BUILD_PREFIX"
    build_hyprland_compiler
    export CC="$BUILD_PREFIX/toolchain/bin/gcc" CXX="$BUILD_PREFIX/toolchain/bin/g++"
    export PATH="$PWD/toolchain/bin:$BUILD_PREFIX/bin:$BUILD_PREFIX/toolchain/bin:$PATH"
    export PKG_CONFIG_PATH="$BUILD_PREFIX/lib/pkgconfig:$BUILD_PREFIX/share/pkgconfig:${PKG_CONFIG_PATH:-}"
    export CMAKE_PREFIX_PATH="$BUILD_PREFIX:${CMAKE_PREFIX_PATH:-}"
    export LD_LIBRARY_PATH="$BUILD_PREFIX/lib:$BUILD_PREFIX/toolchain/lib64:${LD_LIBRARY_PATH:-}"
    export LDFLAGS="-Wl,-rpath,$BUILD_PREFIX/lib -Wl,-rpath,$BUILD_PREFIX/toolchain/lib64 ${LDFLAGS:-}"

    build_xcb_errors

    # Hyprland 0.52 使用 1.11+ 的 V2 keymap API；Ubuntu 24.04 只有 1.6。
    # 库放在独立前缀，但键盘布局和 Compose 数据仍使用系统文件。
    clone_source https://github.com/xkbcommon/libxkbcommon.git xkbcommon-1.11.0 libxkbcommon
    build_meson_source libxkbcommon \
        -Denable-docs=false -Denable-tools=false -Denable-x11=false \
        -Denable-wayland=false -Denable-xkbregistry=false \
        -Dxkb-config-root=/usr/share/X11/xkb -Dxkb-config-extra-path=/etc/xkb \
        -Dx-locale-root=/usr/share/X11/locale

    # Ubuntu 24.04 自带的 Wayland、协议及 libinput 版本过低。
    clone_source https://gitlab.freedesktop.org/wayland/wayland.git 1.24.0 wayland
    build_meson_source wayland -Ddocumentation=false -Dtests=false -Ddtd_validation=false
    clone_source https://gitlab.freedesktop.org/wayland/wayland-protocols.git 1.45 wayland-protocols
    build_meson_source wayland-protocols -Dtests=false
    clone_source https://gitlab.freedesktop.org/libinput/libinput.git 1.28.1 libinput
    build_meson_source libinput -Dtests=false -Ddocumentation=false -Ddebug-gui=false

    # 以下 SHA 来自 Hyprland v0.52.2 官方 flake.lock，依赖版本保持一致。
    clone_source https://github.com/hyprwm/hyprutils.git 2f2413801beee37303913fc3c964bbe92252a963 hyprutils
    build_cmake_source hyprutils
    clone_source https://github.com/hyprwm/hyprlang.git 0d00dc118981531aa731150b6ea551ef037acddd hyprlang
    build_cmake_source hyprlang
    clone_source https://github.com/hyprwm/hyprwayland-scanner.git f6cf414ca0e16a4d30198fd670ec86df3c89f671 hyprwayland-scanner
    build_cmake_source hyprwayland-scanner
    clone_source https://github.com/hyprwm/hyprgraphics.git 8f1bec691b2d198c60cccabca7a94add2df4ed1a hyprgraphics
    build_cmake_source hyprgraphics
    clone_source https://github.com/hyprwm/hyprcursor.git 44e91d467bdad8dcf8bbd2ac7cf49972540980a5 hyprcursor
    build_cmake_source hyprcursor
    clone_source https://github.com/hyprwm/aquamarine.git a43bedcceced5c21ad36578ed823e6099af78214 aquamarine
    # FindPkgConfig may resolve these libraries from /usr/lib before the newer
    # copies in BUILD_PREFIX, even though pkg-config found the local versions.
    build_cmake_source aquamarine \
        "-Dpkgcfg_lib_deps_input:FILEPATH=$BUILD_PREFIX/lib/libinput.so" \
        "-Dpkgcfg_lib_deps_wayland-client:FILEPATH=$BUILD_PREFIX/lib/libwayland-client.so"

    local source_dir="$HYPRLAND_SOURCE"
    if [ -z "$source_dir" ]; then
        clone_source https://github.com/hyprwm/Hyprland.git "$HYPRLAND_REF" Hyprland
        source_dir="$PWD/Hyprland"
    fi
    # 不清理已有源码；单独指定本次构建目录。
    cmake -S "$source_dir" -B "$PWD/hyprland-build" \
        -DCMAKE_BUILD_TYPE=Release -DBUILD_TESTING=OFF \
        -DCMAKE_INSTALL_PREFIX="$BUILD_PREFIX" -DCMAKE_INSTALL_LIBDIR=lib \
        -DCMAKE_INSTALL_RPATH="$BUILD_PREFIX/lib" -DNO_UWSM=ON \
        "-Dpkgcfg_lib_deps_xkbcommon:FILEPATH=$BUILD_PREFIX/lib/libxkbcommon.so" \
        "-Dpkgcfg_lib_deps_input:FILEPATH=$BUILD_PREFIX/lib/libinput.so" \
        "-Dpkgcfg_lib_deps_wayland-server:FILEPATH=$BUILD_PREFIX/lib/libwayland-server.so"
    cmake --build "$PWD/hyprland-build" --parallel "${BUILD_JOBS:-2}"
    cmake --install "$PWD/hyprland-build"
    # 不启动图形会话；只验证动态库可以解析。
    if ldd "$BUILD_PREFIX/bin/Hyprland" | grep -q 'not found'; then
        print_error "Hyprland 仍缺少运行库"
        return 1
    fi

    install -Dm755 "$DOT_DIR/scripts/install/hyprland-launcher.sh" "$BUILD_PREFIX/launcher"
    local tool
    for tool in Hyprland hyprctl hyprpm; do
        if [ -x "$BUILD_PREFIX/bin/$tool" ]; then
            ln -sfn "$BUILD_PREFIX/launcher" "$HOME/.local/bin/$tool"
        fi
    done
    # 安装登录会话入口；不更换显示管理器、不启动新会话。
    printf '[Desktop Entry]\nName=Hyprland (dotfiles)\nExec=%s\nType=Application\nDesktopNames=Hyprland\n' \
        "$HOME/.local/bin/Hyprland" > hyprland-dotfiles.desktop
    "${SUDO[@]}" install -Dm644 hyprland-dotfiles.desktop \
        /usr/share/wayland-sessions/hyprland-dotfiles.desktop
}

install_satty() {
    if command -v satty >/dev/null 2>&1; then
        satty --version
        return 0
    fi
    install_packages libgtk-4-1 libadwaita-1-0
    curl -fL --retry 3 \
        "${GITHUB_PREFIX}https://github.com/Satty-org/Satty/releases/download/$SATTY_VERSION/satty-x86_64-unknown-linux-gnu.tar.gz" \
        -o satty.tar.gz
    tar -xzf satty.tar.gz
    ./satty --version
    install -Dm755 satty "$HOME/.local/bin/satty"
    install -Dm644 satty.desktop "$HOME/.local/share/applications/satty.desktop"
    install -Dm644 assets/satty.svg "$HOME/.local/share/icons/hicolor/scalable/apps/satty.svg"
}

install_kd() {
    local kd="$HOME/.local/bin/kd"
    if [[ ! -x "$kd" ]] || ! "$kd" --completion zsh >/dev/null 2>&1; then
        curl -fsSL --retry 3 https://raw.githubusercontent.com/lizuojun04/kd/main/scripts/install.sh -o install-kd.sh
        bash install-kd.sh
    fi
    "$kd" --version
    if ! grep -qxF '(( $+commands[kd] )) && source <(kd --completion zsh)' "$HOME/.zshrc"; then
        cat <<'EOF' >> "$HOME/.zshrc"

# kd
(( $+commands[kd] )) && source <(kd --completion zsh)
EOF
    fi
}

install_desktop_shell() {
    install_packages wl-clipboard file go-mtpfs
    local name
    for name in fzf-preview.sh github-contrib mp; do
        install -Dm755 "$DOT_DIR/.local/bin/$name" "$HOME/.local/bin/$name"
    done
    if ! grep -qxF '# GitHub Contributions' "$HOME/.zshrc"; then
        cat <<'EOF' >> "$HOME/.zshrc"

# GitHub Contributions
contrib() {
    local GITHUB_USER="lizuojun04"
    local GITHUB_TOKEN
    [[ -r "$HOME/Person/key/github" ]] || return 1
    GITHUB_TOKEN="$(< "$HOME/Person/key/github")"
    export GITHUB_USER GITHUB_TOKEN
    python3 -B "$HOME/.local/bin/github-contrib" "$@"
}
() {
    [[ -o interactive ]] || return
    local cache_dir="$HOME/.cache/github-contrib"
    local today="$(date +%Y-%m-%d)"
    local marker="$cache_dir/last-shown"
    mkdir -p "$cache_dir" || return 1
    if [[ ! -f "$marker" || "$(< "$marker")" != "$today" ]]; then
        if contrib; then
            print -r -- "$today" > "$marker"
        fi
    fi
}
EOF
    fi
    if ! grep -Eq '^(function +)?cpic\(\) *\{' "$HOME/.zshrc"; then
        cat <<'EOF' >> "$HOME/.zshrc"

cpic() {
    if [[ -z $1 ]]; then
        print -u2 'Usage: cpic <filename without extension>'
        return 1
    fi
    setopt localoptions pipefail
    wl-paste -t image/png | convert - "$1.png" && print 'success'
}
EOF
    fi
    if ! grep -q '^alias fzfp=' "$HOME/.zshrc"; then
        cat <<'EOF' >> "$HOME/.zshrc"

alias fzfp="fzf --style full --preview 'fzf-preview.sh {}' --bind 'focus:transform-header:file --brief {}'"
EOF
    fi
}

install_filechooser_portal() {
    install_packages xdg-desktop-portal xdg-desktop-portal-gtk libinih-dev libsystemd-dev \
        meson ninja-build pkg-config
    local backend=xdg-desktop-portal-termfilechooser
    clone_source "https://github.com/hunkyburrito/$backend.git" \
        ed89c164c28f353d636a8ac68c7e35ce37f882bd "$backend"
    sed -i 's/3) Open the file\./3) Press Enter to save the file./' "$backend/src/filechooser/filechooser.c"
    meson setup build "$backend" --prefix=/usr/local -Dman-pages=disabled
    meson compile -C build
    "${SUDO[@]}" meson install -C build --no-rebuild
    # Ubuntu's portal service looks for backend descriptors in /usr/share.
    "${SUDO[@]}" ln -sfn /usr/local/share/xdg-desktop-portal/portals/termfilechooser.portal \
        /usr/share/xdg-desktop-portal/portals/termfilechooser.portal
}

install_desktop() {
    run_step hyprland install_hyprland
    run_step satty install_satty
    run_step filechooser-portal install_filechooser_portal
    run_step kd install_kd
    run_step desktop-shell install_desktop_shell
}
