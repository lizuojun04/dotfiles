# dotfiles — AGENTS.md

Owner: `lizuojun`. Personal dotfiles backup + server bootstrap. Focus on Linux (Hyprland desktop + remote server).

## Repo structure

- `/install.sh` — bootstrap script: installs kitty, oh-my-zsh, Neovim 0.13.0 (tar.gz), Tree-sitter CLI 0.27.2, nvm/node 24, fzf, ripgrep, zoxide, bat, lazygit, opencode. Supports `--use-mirror` (gh-proxy.com prefix).
- `/setup.sh` — symlinks `$HOME/{.tmux.conf,.config,.cache,.local,Codespace}` to persistent storage at `$BASE`. Run after `new_user.sh`.
- `/new_user.sh` — creates user + sudo + chowns `$BASE`. Run as root.
- `/copy.sh` — syncs current `~/.config/*`, `~/.zshrc`, `~/.bashrc`, `~/.tmux.conf`, theme back into this repo. **This is how configs are saved.**
- `/tmux-install-upgrade.sh` — builds tmux from source (`--target-version`, `--tmux-path` flags).
- `/add_sudo_proxy.sh` — writes apt proxy config.
- `/proxy.py` — minimal TCP proxy on 127.0.0.1:7890.
- `/.config/` — kitty, nvim, hypr, waybar, yazi, fzf, bat, lazygit, ripgrep, satty, serie.

## Bootstrap order (on a new server)

```sh
# as root
bash new_user.sh
# as user
bash setup.sh                   # symlinks to persistent storage
bash add_sudo_proxy.sh          # if apt needs proxy
sudo chsh -s $(which zsh)       # set default shell
# restart shell
bash install.sh                 # install all tools
```

## Before editing scripts

- `$USER_NAME` and `$BASE=/path/to/$USER_NAME` are hardcoded placeholders — the agent **must update these** when adapting for a different user.
- `install.sh` assumes `$BASE` is a persistent mount point. It will move `~/.oh-my-zsh` there and symlink back.

## Config sync workflow

1. Make changes in `~/.config/*` or `~/.zshrc` etc.
2. Run `/copy.sh` from this repo root to pull them back in.
3. Commit.

## Key config details

- **Shell**: zsh with oh-my-zsh, theme `pear-tree` (derived from fino-time), plugins: git, zsh-autosuggestions, zsh-syntax-highlighting.
- **Prefix**: `M-`` (alt+backtick) for tmux, not C-b. Vi-mode copy mode (`v` to select, `y` to yank).
- **Proxy**: proxy_on/proxy_off aliases in zshrc, defaults to `127.0.0.1:7890` (HTTP + SOCKS5h).
- **opencode**: custom provider `yuanyu` pointing at `https://yuanyuaicloud.cn/v1` with model `glm-5.2`. Config in `opencode.json`.
- **Neovim**: The installer links `~/.local/bin/nvim` to `../opt/nvim/bin/nvim`. See [installation notes](docs/install.md#neovim-与-tree-sitter) for the pinned parser setup.
- **fzf**: full-style preview with `fzf-preview.sh`, bound to zsh.
- **zoxide**: overrides `cd` — `alias cd='z'`.
- **yazi**: wrapper function `y()` for cwd tracking.
- **Ripgrep**: custom colors config at `~/.config/.ripgreprc`.
