#!/usr/bin/env bash
# 仅在临时目录验证控制流程；不安装应用、不改用户配置。
set -e -o pipefail
repo="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
test_dir="$(mktemp -d /tmp/dotfiles-installer-tests.XXXXXXXX)"
trap 'rm -r -- "$test_dir"' EXIT
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

# 即使传入 --sudo，dry-run 也不得调用提权或执行安装。
sudo() { fail "测试不应调用 sudo"; }
export -f sudo fail
bash "$repo/install.sh" --profile server --sudo --dry-run > "$test_dir/server"
bash "$repo/install.sh" --profile server --no-sudo --dry-run > "$test_dir/no-sudo"
bash "$repo/install.sh" --profile desktop --sudo --dry-run > "$test_dir/desktop"
grep -q 'Hyprland satty' "$test_dir/desktop"
if grep -q '桌面额外' "$test_dir/server"; then fail "server 包含桌面应用"; fi
for args in '--unknown' '--profile' '--profile bad' '--profile desktop --no-sudo' '--base /nonexistent-dotfiles-path'; do
    read -ra argv <<< "$args"
    if bash "$repo/install.sh" "${argv[@]}" --dry-run > /dev/null 2>&1; then
        fail "非法参数没有失败：$args"
    fi
done

# source 入口只加载函数，不执行安装。
source "$repo/install.sh"
WORK_DIR="$test_dir/work"
mkdir -p "$WORK_DIR"
succeed() { touch "$WORK_DIR/success"; }
stop_on_failure() { false; touch "$WORK_DIR/should-not-exist"; }
skip_missing() { require_tools dotfiles-test-nonexistent-command; }
set +e
run_step good succeed
run_step bad stop_on_failure
run_step missing skip_missing
run_step after succeed
set -e
[ "${#SUCCEEDED[@]}" -eq 2 ] || fail "失败后未继续执行"
[ "${FAILED[*]}" = bad ] || fail "失败项未记录"
[ "${SKIPPED[*]}" = missing ] || fail "依赖缺失未跳过"
[ ! -e "$WORK_DIR/should-not-exist" ] || fail "失败步骤继续执行了后续语句"

# --no-sudo 分支只检查依赖，不能调用系统包管理器。
PRIVILEGE=none
install_packages() { fail "--no-sudo 调用了系统包安装"; }
set +e
run_step system-check install_system_tools
set -e

# 持久化重复运行应保持原 symlink；目标冲突不得覆盖已有数据。
BASE="$test_dir/base"
mkdir -p "$BASE" "$test_dir/source-one"
touch "$test_dir/source-one/data"
persist_directory "$test_dir/source-one"
[ -L "$test_dir/source-one" ] && [ -e "$BASE/source-one/data" ] || fail "持久化失败"
persist_directory "$test_dir/source-one"
mkdir -p "$test_dir/source-two" "$BASE/source-two"
touch "$BASE/source-two/keep"
if persist_directory "$test_dir/source-two"; then fail "覆盖了冲突目录"; fi
[ -f "$BASE/source-two/keep" ] && [ -d "$test_dir/source-two" ] || fail "冲突数据丢失"

# 镜像仅修改当前子进程配置，不写全局 git 配置。
(
    USE_MIRROR=1 GIT_CONFIG_COUNT=1
    export GIT_CONFIG_KEY_0=test.preserved GIT_CONFIG_VALUE_0=yes
    setup_mirror
    [ "$GIT_CONFIG_COUNT" -eq 2 ] || fail "未保留已有进程 git 配置"
    [ "$GIT_CONFIG_VALUE_0" = yes ] || fail "已有进程 git 配置被覆盖"
    [ "$GIT_CONFIG_VALUE_1" = https://github.com/ ] || fail "镜像未设置"
)

# 使用离线测试包模拟旧版升级、重复安装和 glibc 警告。
(
    export HOME="$test_dir/home"
    mkdir -p "$HOME/.local/bin" "$test_dir/editors"
    cd "$test_dir/editors"
    cat > "$HOME/zshrc" <<'ZSH'
alias nvim='$HOME/.local/bin/nvim_app/AppRun'
alias nvim='$HOME/.local/bin/nvim_app/AppRun'
export EDITOR="$HOME/.local/bin/nvim_app/AppRun"
alias keep='true'
ZSH
    ln -s zshrc "$HOME/.zshrc"
    fake_binary() {
        printf '#!/bin/sh\necho "%s"\n' "$2" > "$1"
        chmod +x "$1"
    }
    fake_binary "$HOME/.local/bin/tree-sitter" 'tree-sitter 0.25.10'
    # 下载内容与预期的 SHA-256 不匹配时应失败。
    curl() { printf 'bad archive' > "$5"; }
    if download_release "https://github.com/test" bad.gz "$(printf '%064d' 0)" > /dev/null 2>&1; then
        fail "未拒绝损坏的下载"
    fi
    [ -f bad.gz ]

    download_release() {
        case "$2" in
            nvim-*.tar.gz)
                mkdir -p package/nvim-linux-x86_64/bin
                fake_binary package/nvim-linux-x86_64/bin/nvim "NVIM v$NVIM_VERSION"
                tar -czf "$2" -C package nvim-linux-x86_64 ;;
            tree-sitter-*.gz)
                printf '#!/bin/sh\necho "glibc warning" >&2\necho "tree-sitter %s"\n' "$TREE_SITTER_VERSION" | gzip > "$2" ;;
            *) fail "意外下载 $1" ;;
        esac
    }
    cargo() {
        [[ " $* " == *" --locked --version =$TREE_SITTER_VERSION "* ]] || fail "Cargo 版本未固定"
        mkdir -p build/bin
        fake_binary build/bin/tree-sitter "tree-sitter $TREE_SITTER_VERSION"
        touch built
    }
    rustc() { :; }
    cc() { :; }
    install_nvim
    install_treesitter
    [ -e built ] || fail "未处理 CLI 运行库警告"
    [ -L "$HOME/.zshrc" ] || fail "破坏了 .zshrc 软链接"
    [ "$(readlink "$HOME/.local/bin/nvim")" = ../opt/nvim/bin/nvim ]
    tree_sitter_version_ok "$HOME/.local/bin/tree-sitter"
    download_release() { fail "重复安装不应下载"; }
    install_nvim
    install_treesitter
    if grep -q nvim_app "$HOME/.zshrc"; then fail "残留 AppRun"; fi
    [ "$(grep -c '^export EDITOR=' "$HOME/.zshrc")" -eq 1 ]
    grep -q '^alias keep=' "$HOME/.zshrc"
    ln -sfn /usr/bin/true "$HOME/.local/bin/nvim"
    if install_nvim; then fail "覆盖了其他 Neovim 入口"; fi
    [ "$(readlink "$HOME/.local/bin/nvim")" = /usr/bin/true ]
)

# 启动包装器应选择独立前缀下的工具，并原样传递参数。
prefix="$test_dir/prefix"
mkdir -p "$prefix/bin" "$test_dir/bin"
install -m755 "$repo/scripts/install/hyprland-launcher.sh" "$prefix/launcher"
ln -s "$(type -P printf)" "$prefix/bin/hyprctl"
ln -s "$prefix/launcher" "$test_dir/bin/hyprctl"
result="$("$test_dir/bin/hyprctl" '%s' 'argument with spaces')"
[ "$result" = 'argument with spaces' ] || fail "启动包装器参数传递失败"
printf 'PASS: 参数、权限分支、失败处理、持久化、镜像、Neovim、Tree-sitter 和桌面启动包装器\n'
