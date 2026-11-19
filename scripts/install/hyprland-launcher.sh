#!/usr/bin/env bash
# 通过 ~/.local/bin 中不同名称的符号链接复用此入口。
set -e
prefix="$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")"
tool="$(basename -- "${BASH_SOURCE[0]}")"
export PATH="$HOME/.local/bin:$prefix/bin:$HOME/.local/kitty.app/bin:$PATH"
# Only Hyprland's own ELF process needs these newer libraries. Exporting
# LD_LIBRARY_PATH also affects launched applications (e.g. Fcitx5), which can
# crash when their system libraries are mixed with this private dependency stack.
library_path="$prefix/lib:$prefix/toolchain/lib64${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
unset LD_LIBRARY_PATH
exec /lib64/ld-linux-x86-64.so.2 --library-path "$library_path" "$prefix/bin/$tool" "$@"
