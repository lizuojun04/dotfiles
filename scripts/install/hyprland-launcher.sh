#!/usr/bin/env bash
# 通过 ~/.local/bin 中不同名称的符号链接复用此入口。
set -e
prefix="$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")"
tool="$(basename -- "${BASH_SOURCE[0]}")"
export PATH="$prefix/bin:$PATH"
export LD_LIBRARY_PATH="$prefix/lib:$prefix/toolchain/lib64:${LD_LIBRARY_PATH:-}"
exec "$prefix/bin/$tool" "$@"
