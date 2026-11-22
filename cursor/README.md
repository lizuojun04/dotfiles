# Cursor：小骑士与大黄蜂光标

将 Windows 的“小骑士”和“大黄蜂（丝之歌）”光标转换为 Linux Xcursor 主题，适用于当前 Hyprland 桌面。保留原始图片和点击热点，无需重新绘制。

## 内容

- `themes/LittleKnight-Bordered/`：有边框、有吉欧版本；文本选择光标使用小骑士-pro A 版动画第 2 帧。
- `themes/LittleKnight/`：无边框、无吉欧版本；文本选择光标使用同一帧。
- `themes/LittleKnight-pro-A/`、`themes/LittleKnight-pro-B/`：新“小骑士-pro”的 A、B 两版，保留动画。
- `themes/SongOfSilk/`：文本选择光标替换为小骑士-pro A 版动画第 2 帧，其余保留大黄蜂原样。
- `themes/SongOfSilk-origin/`：未替换文本选择光标的大黄蜂原版。
- `cursor.conf`：Hyprland 光标模块，默认有边框版、64 像素。
- `scripts/ApplyCursor.sh`：同步 Hyprland、GTK 和 XWayland 的主题与大小。
- `scripts/firefox-startup`：Snap Firefox 启动适配。
- `scripts/feishu-startup`：飞书启动适配。
- `source/hollow_knight-cursor.zip`：替换文本选择光标后的“小骑士.zip”；原文件不再保留。原包中“文本选择”与“手写笔”共用一个 CUR，此处拆分为独立文件，以保留手写笔原图案。
- `source/hollow_knight_pro-cursor.zip`：原“小骑士-pro.zip”，保留 A、B 两版素材。
- `source/song_of_silk-cursor.zip`：替换文本选择光标后的“大黄蜂鼠标指针.zip”。
- `source/song_of_silk_origin-cursor.zip`：未修改的大黄蜂原始压缩包。
- `scripts/convert.py`：从以上原包重新生成主题；普通安装无需运行。

原始素材和作者声明保留在压缩包内，Windows 安装文件不需要执行。替换版压缩包修改了文本选择 CUR 和相应安装配置。

主题包含 15 类光标状态及常见别名，提供 24、32、48、64、96 尺寸。原小骑士为静态光标；小骑士-pro 和大黄蜂保留原始动画、帧顺序及播放间隔。素材权利归原作者，保留原始压缩包用于来源追溯。

## 安装

运行环境：Bash、Python 3、Hyprland（`hyprctl`）、`gsettings`、`xrdb`。已提供编译好的 Xcursor 文件，安装不需要 Pillow、ImageMagick 或 xcursorgen，也不需要 sudo。

```bash
cd ~/dotfiles/cursor
bash install.sh
```

如果还需要适配 Snap Firefox 和飞书：

```bash
bash install.sh --theme SongOfSilk --size 64 --firefox --feishu
```

所有主题共用一个安装脚本，一次安装六套主题；`--theme` 选择默认主题，`--size` 选择大小。省略这两个参数时保留现有配置，新安装默认 LittleKnight-Bordered / 64。`--firefox`、`--feishu` 可按需选择。脚本只安装主题和适配文件，不安装浏览器或飞书。

主题放在 `~/.local/share/icons/`，并在 `~/.icons/` 建立兼容链接。覆盖前，已有文件会备份到 `~/.local/state/cursor/backups/`。已有 `cursor.conf` 会保留，只更新命令行明确指定的主题和大小。

### 接入 Hyprland

在 `~/.config/hypr/hyprland.conf` 中添加一次：

```ini
source = ~/.config/hypr/cursor.conf
```

删除其他配置中重复的 `XCURSOR_THEME`、`XCURSOR_SIZE`、`HYPRCURSOR_SIZE` 设置，避免后加载的旧值覆盖此模块。

在现有 `~/.config/hypr/startup_apps.conf` 中添加一次：

```ini
exec-once = $HOME/.config/hypr/scripts/ApplyCursor.sh
```

确保主配置已引用 `startup_apps.conf`。没有这个模块时，可以将上述 `exec-once` 直接放入主配置。删除旧的固定尺寸 `hyprctl setcursor ...` 自启动行。

立即应用：

```bash
hyprctl reload
~/.config/hypr/scripts/ApplyCursor.sh
```

脚本会更新 GTK 设置、GNOME interface 设置和 XWayland 的 Xresources。部分运行中的应用会缓存光标，需要完全退出再启动；重新登录可刷新整个会话的环境。

## 切换样式和大小

修改 `~/.config/hypr/cursor.conf`：

```ini
env = XCURSOR_THEME,LittleKnight-Bordered
env = XCURSOR_SIZE,64
env = HYPRCURSOR_SIZE,64

cursor {
    enable_hyprcursor = false
}
```

主题可选：`LittleKnight`（小骑士无边框）、`LittleKnight-Bordered`（小骑士有边框）、`LittleKnight-pro-A`（小骑士-pro A 版）、`LittleKnight-pro-B`（小骑士-pro B 版）、`SongOfSilk`（替换文本光标后的大黄蜂）、`SongOfSilk-origin`（大黄蜂原版）。大小可选 24、32、48、64、96。这里使用 Xcursor 格式，因此关闭 Hyprcursor 格式的加载。

修改后执行：

```bash
hyprctl reload
~/.config/hypr/scripts/ApplyCursor.sh
```

仅临时预览（不保存、不保证所有应用同步）：

```bash
hyprctl setcursor SongOfSilk 64
```

## Firefox Snap

Snap 启动链会重设 `XCURSOR_PATH`，且无法直接读取用户主题目录。`--firefox` 会：

1. 将六套主题实际复制到 `~/snap/firefox/common/.icons/`，不使用指向沙箱外的链接。
2. 安装 `~/.local/bin/firefox-startup`，在 Snap 启动链之后补上主题路径和大小。
3. 创建当前用户的 Firefox 菜单入口，所有窗口/隐私窗口等动作均调用此脚本。

安装器根据当前用户的 `$HOME` 生成 `.desktop` 中的绝对路径，例如
`Exec=/home/alice/.local/bin/firefox-startup %u`，不会固定为原电脑的用户名。
普通路径不加引号，以兼容旧版 `xdg-open`；含空格等特殊字符的路径才按规范加引号。
`.desktop` 的 `Exec=` 不会展开 `~` 或 `$HOME`，不要直接替换成这两种写法。
在新电脑安装 Snap Firefox 后，运行 `bash cursor/install.sh --firefox` 即可生成该电脑的入口，
无需复制旧电脑生成的 `firefox_firefox.desktop`。

这是同一份 Snap Firefox，账号、书签、扩展、更新和沙箱不变。

完全退出 Firefox 后，从应用菜单打开，或执行：

```bash
~/.local/bin/firefox-startup
```

直接运行 `/snap/bin/firefox` 不经过这个适配脚本。

## 飞书

当前飞书运行于 XWayland。旧进程可能仍保留 `XCURSOR_SIZE=24`；只关闭窗口不会结束托盘后台进程。

`--feishu` 安装 `~/.local/bin/feishu-startup` 并更新用户菜单入口，启动时从 `cursor.conf` 读取主题和大小。请在飞书菜单中选择“退出”，再重新打开：

```bash
~/.local/bin/feishu-startup
```

脚本使用 `/usr/bin/bytedance-feishu-stable`，适用于官方 DEB 安装路径；其他安装方式需调整脚本末尾命令。Firefox 适配仅针对 Snap。

## 检查与恢复

```bash
hyprctl configerrors
xrdb -query | grep Xcursor
gsettings get org.gnome.desktop.interface cursor-theme
gsettings get org.gnome.desktop.interface cursor-size
```

如果某个应用仍显示旧光标，先完全退出，再通过适配入口启动。重命名启动脚本后，必须同步修改 `~/.local/share/applications/` 中对应 `.desktop` 文件的 `Exec=` 路径。

恢复系统主题：将 `cursor.conf` 的主题改为 `Adwaita`、大小改为 `24`，然后运行 `hyprctl reload` 和 `ApplyCursor.sh`。若想恢复安装前的自定义设置，请从备份目录恢复对应文件。安装器不会主动重启浏览器、飞书或桌面。

## 从原始素材重新生成（可选）

预生成主题已经随仓库提供。只有需要修改转换方式时才运行：

```bash
# 需要 Python Pillow 和 xcursorgen（Ubuntu 对应 python3-pil、x11-apps）
cd ~/dotfiles/cursor
python3 scripts/convert.py
bash install.sh --theme SongOfSilk --size 64 --firefox --feishu
```

转换脚本解析 CUR 热点、ANI 帧顺序和播放间隔，生成对应 PNG 帧后调用 xcursorgen。生成过程不修改原压缩包。
