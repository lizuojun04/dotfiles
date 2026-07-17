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

$USER_NAME=lizuojun
$BASE=/path/to/$USER_NAME

# install kitty
# TODO desktop integration on linux
curl -L https://sw.kovidgoyal.net/kitty/installer.sh | sh /dev/stdin

# 防止未创建
touch $HOME/.zshrc

cat << 'EOF' >> $HOME/.zshrc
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
source $HOME/.zshrc

# 防止首次运行 nvim，下载插件失败
mkdir -p $HOME/.ssh
# git config --global url."https://github.com/".insteadOf "git@github.com:"
# git config --global --unset url."https://github.com/".insteadOf
ssh-keyscan github.com >> $HOME/.ssh/known_hosts

# 下载并配置 oh-my-zsh
# TODO 会产生 $HOME/.oh-my-zsh/ 文件夹
# 是否需要挂载到持久化存储
sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
ZSH="$HOME/.oh-my-zsh"
source $ZSH/oh-my-zsh.sh
cp $BASE/pear-tree.zsh-theme $HOME/.oh-my-zsh/themes/pear-tree.zsh-theme
git clone https://github.com/zsh-users/zsh-autosuggestions $ZSH_CUSTOM/plugins/zsh-autosuggestions
git clone https://github.com/zsh-users/zsh-syntax-highlighting.git $ZSH_CUSTOM/plugins/zsh-syntax-highlighting
cat << 'EOF' >> $HOME/.zshrc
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

echo 'export PATH="$HOME/.local/bin:$PATH"' >> $HOME/.zshrc

# 下载并安装 nvim
curl -L -O https://github.com/neovim/neovim/releases/download/v0.11.7/nvim-linux-x86_64.appimage
chmod +x nvim-linux-x86_64.appimage
./nvim-linux-x86_64.appimage --appimage-extract
mv squashfs-root $HOME/.local/bin/nvim_app
cat << 'EOF' >> $HOME/.zshrc
alias nvim='$HOME/.local/bin/nvim_app/AppRun'

EOF

# 下载并安装 tree-sitter
curl -L -O https://github.com/tree-sitter/tree-sitter/releases/download/v0.25.10/tree-sitter-linux-x64.gz
gzip -d tree-sitter-linux-x64.gz
chmod +x tree-sitter-linux-x64
mv tree-sitter-linux-x64 $HOME/.local/bin/tree-sitter

# sudo apt install libtool
git clone https://github.com/bartp5/libtexprintf.git
cd libtexprintf
./autogen.sh
./configure --prefix=$HOME/.local
make
make install
cd ..
rm -rf libtexprintf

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
curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.5/install.sh | bash
cat << 'EOF' >> $HOME/.zshrc
# nvm
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"  # This loads nvm
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"  # This loads nvm bash_completion

EOF
source $HOME/.zshrc
nvm install 24

# 下载并安装 fzf
curl -O -L https://github.com/junegunn/fzf/releases/download/v0.67.0/fzf-0.67.0-linux_amd64.tar.gz
tar -xzf fzf-0.67.0-linux_amd64.tar.gz
chmod +x fzf
mv fzf $HOME/.local/bin/fzf
cat << 'EOF' >> $HOME/.zshrc
# Set up fzf key bindings and fuzzy completion
source <(fzf --zsh)
[ -f ~/.config/fzf/fzf.zsh ] && source ~/.config/fzf/fzf.zsh

EOF

# 下载并安装 zoxide
curl -sSfL https://raw.githubusercontent.com/ajeetdsouza/zoxide/main/install.sh | sh
cat << 'EOF' >> $HOME/.zshrc
# zoxide
eval "$(zoxide init zsh)"
alias cd='z'

EOF

# 下载并安装 opencode
# TODO 文件将被安装到 $HOME/.opencode 目录下
# 是否需要挂载到持久化存储
# 还有 opencode 的配置文件
curl -fsSL https://opencode.ai/install | bash
cat << 'EOF' >> $HOME/.zshrc
# opencode
OPENCODE_ENABLE_EXA=1
export PATH=$HOME/.opencode/bin:$PATH

EOF

# 下载并安装 bat
curl -L -O https://github.com/sharkdp/bat/releases/download/v0.26.1/bat-v0.26.1-x86_64-unknown-linux-gnu.tar.gz
tar -xf bat-v0.26.1-x86_64-unknown-linux-gnu.tar.gz
chmod +x bat-v0.26.1-x86_64-unknown-linux-gnu/bat
mv bat-v0.26.1-x86_64-unknown-linux-gnu/bat $HOME/.local/bin/bat
# 建立theme 缓存
bat cache --build
rm -r bat-v0.26.1-x86_64-unknown-linux-gnu

curl -L -O https://github.com/jesseduffield/lazygit/releases/download/v0.59.0/lazygit_0.59.0_linux_x86_64.tar.gz
mkdir lazygit
tar -xf lazygit_0.59.0_linux_x86_64.tar.gz -C lazygit
chmod +x lazygit/lazygit
mv lazygit/lazygit $HOME/.local/bin/lazygit
rm -r lazygit
cat << 'EOF' >> $HOME/.zshrc
alias lg="lazygit"

EOF

rm *.tar.gz

# TODO install font
# 这个应该不是在服务器上安装，而是在自己的电脑上安装
# 1. download JetBrainsMono Nerd AND FantasqueSansM Nerd Font 
# 2. install
# in ubuntu
# for font_file in *.ttf *.otf; do
#     sudo cp "$font_file" /usr/share/fonts/truetype/
#     sudo fc-cache -f -v
# done
