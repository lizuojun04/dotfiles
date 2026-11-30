# Hyprland 下用 Yazi 打开目录，设置文件的默认应用

在这台 Ubuntu 桌面上，`Super + E` 在 Kitty 中启动 Yazi。运行 `xdg-open` 时，目录交给 Yazi，PDF 交给 Document Viewer（Evince），图片交给 Image Viewer（EOG），视频交给 mpv。快捷键由 Hyprland 管理，按文件类型选择应用由 XDG MIME 关联管理，这两处需要分别设置。

## 让 Super + E 打开 Yazi

在 `~/.config/hypr/hyprland.conf` 找到已有的 `$terminal` 和 `$fileManager`。按本仓库的安装布局，Kitty 和 Yazi 都在 `~/.local/bin/`，两行可以写成：

```ini
$terminal = $HOME/.local/bin/kitty
$fileManager = $terminal $HOME/.local/bin/yazi
```

`~/.config/hypr/keybinds.conf` 已有下面的绑定，修改变量后执行 `hyprctl reload` 即可。

```ini
bind = $mainMod, E, exec, $fileManager
```

## 让系统用 Yazi 打开目录

创建用户级桌面入口。下面的命令用当前机器的可执行文件路径生成 `Exec` 行，换用户名时也可以直接使用。`%f` 会将选中的本地目录传给 Yazi。

```bash
app_dir="$HOME/.local/share/applications"
mkdir -p "$app_dir"
kitty_bin=$(type -P kitty) && yazi_bin=$(type -P yazi) &&
cat > "$app_dir/yazi-kitty.desktop" <<DESKTOP
[Desktop Entry]
Type=Application
Name=Yazi
GenericName=File Manager
Exec=$kitty_bin $yazi_bin %f
Icon=system-file-manager
Terminal=false
Categories=System;FileManager;
MimeType=inode/directory;
DESKTOP
```

确认入口有效，然后注册目录关联：

```bash
desktop-file-validate "$app_dir/yazi-kitty.desktop" &&
  update-desktop-database "$app_dir" &&
  xdg-mime default yazi-kitty.desktop inode/directory
```

## 让 PDF、图片和视频使用各自的查看器

这台机器使用的桌面入口分别是 `org.gnome.Evince.desktop`、`org.gnome.eog.desktop` 和 `mpv.desktop`。在另一台 Ubuntu 电脑上，先确认已安装 `evince`、`eog`、`mpv`，再按需设置常用格式：

```bash
xdg-mime default org.gnome.Evince.desktop application/pdf application/x-bzpdf application/x-gzpdf application/x-xzpdf
xdg-mime default org.gnome.eog.desktop image/png image/jpeg image/gif image/webp image/bmp image/tiff image/svg+xml image/avif image/heic image/heif
xdg-mime default mpv.desktop video/mp4 video/x-matroska video/webm video/quicktime video/x-msvideo video/mpeg
```

完整关联保存在本机的 `~/.config/mimeapps.list`。要在另一台电脑上复刻全部格式，可将该文件中对应的目录、PDF、图片和视频条目合并到目标文件的 `[Default Applications]` 节。该文件依赖上一步创建的 `yazi-kitty.desktop`，迁移时两处都要准备好。

## 验证与排查

```bash
xdg-mime query default inode/directory   # yazi-kitty.desktop
xdg-mime query default application/pdf   # org.gnome.Evince.desktop
xdg-mime query default image/png         # org.gnome.eog.desktop
xdg-mime query default video/mp4         # mpv.desktop
xdg-open "$HOME/Documents"               # 在 Kitty 中用 Yazi 打开这个目录
```

如果只有某个文件仍被浏览器打开，先用 `xdg-mime query filetype "/实际文件路径"` 查出检测到的 MIME 类型，再用 `xdg-mime query default 类型名` 查询它的关联。即使扩展名相同，文件也可能被识别为不同类型。

## 用 Yazi 作为打开和保存文件的选择器

应用通过 XDG Desktop Portal 的 `FileChooser` 接口请求文件路径。Hyprland 将请求交给 `termfilechooser`，后端在 Kitty 浮窗中启动 Yazi，再把所选路径返回给应用。这和前面设置的 `inode/directory` 是两个独立入口。

### 1. 安装 Portal 和后端

在 Ubuntu 24.04 上，从 dotfiles 根目录运行：

```bash
bash install.sh --profile desktop --sudo
```

桌面安装步骤通过 APT 安装 `xdg-desktop-portal`、`xdg-desktop-portal-gtk` 和编译依赖，从已验证的提交 `ed89c164` 编译终端文件选择器并安装到 `/usr/local`。安装器将后端描述文件链接到 `/usr/share/xdg-desktop-portal/portals/termfilechooser.portal`，并把保存提示改为 **3) Press Enter to save the file.** [后端源码](https://github.com/hunkyburrito/xdg-desktop-portal-termfilechooser/tree/ed89c164c28f353d636a8ac68c7e35ce37f882bd)

### 2. 在 Hyprland 中选择后端

从 dotfiles 根目录将下列两份配置部署到用户目录。如果目标机已有自定义配置，将对应键合并到已有的节中。

| 仓库配置 | 部署位置与作用 |
|---|---|
| [hyprland-portals.conf](../.config/xdg-desktop-portal/hyprland-portals.conf) | `~/.config/xdg-desktop-portal/hyprland-portals.conf` 的 `[preferred]` 下设置 `org.freedesktop.impl.portal.FileChooser=termfilechooser`，同时保留 `org.freedesktop.impl.portal.Settings=gtk`，让 GTK 应用继续读取系统深色偏好。 |
| [termfilechooser config](../.config/xdg-desktop-portal-termfilechooser/config) | `~/.config/xdg-desktop-portal-termfilechooser/config` 的 `[filechooser]` 使用 `cmd=yazi-wrapper.sh`，通过 `TERMCMD` 启动类名为 `yazi-filechooser` 的 Kitty。`open_mode=suggested` 和 `save_mode=suggested` 优先使用应用建议的位置。 |

新机器没有这两份配置时可直接复制：

```bash
install -Dm644 .config/xdg-desktop-portal/hyprland-portals.conf ~/.config/xdg-desktop-portal/hyprland-portals.conf
install -Dm644 .config/xdg-desktop-portal-termfilechooser/config ~/.config/xdg-desktop-portal-termfilechooser/config
```

同步仓库中的 [window_rules.conf](../.config/hypr/window_rules.conf) 和 [decoration.conf](../.config/hypr/decoration.conf) 后，`yazi-filechooser` 会居中浮动，大小为 1400 × 900，使用普通 Kitty 的不透明度。完成文件传输和正在使用的屏幕共享后，在当前用户的 Hyprland 会话中加载配置：

```bash
systemctl --user daemon-reload
gdbus call --session --dest org.freedesktop.DBus --object-path /org/freedesktop/DBus --method org.freedesktop.DBus.ReloadConfig
systemctl --user restart xdg-desktop-portal-termfilechooser.service xdg-desktop-portal.service
hyprctl reload
```

### 3. 让 Firefox 调用系统文件选择器

在 Firefox 打开 `about:support`，找到「配置文件夹」（Profile Directory）并打开。在这个目录的 `user.js` 中加入下面一行。如果文件不存在就新建；如果已有同名设置，将值改为 `1`，保留其他偏好。

```javascript
user_pref("widget.use-xdg-desktop-portal.file-picker", 1);
```

本机使用 Snap 版 Firefox，修改的位置是 `~/snap/firefox/common/.mozilla/firefox/slcv8yzx.default/user.js`。另一台电脑以 `about:support` 显示的实际路径为准。值 `1` 要求 Firefox 使用 Portal。完全退出 Firefox 并重新启动后，按 **Ctrl+O** 测试打开文件，按 **Ctrl+S** 测试保存网页。

保存时，Yazi 会选中一个带建议名称的占位文件。需要换位置或改名时，先移动或重命名它，再按 **Enter** 将目标路径返回给应用；按 **q** 取消。选中其他已有文件确认，可能会覆盖该文件。

### 4. 判断其他应用是否支持

在终端运行下面的命令，再到目标应用（例如微信）点一次「另存为」：

```bash
dbus-monitor --session --profile "type='method_call',interface='org.freedesktop.portal.FileChooser'"
```

若看到 `SaveFile`，说明这次操作走系统 Portal；若保存窗口已经出现而监听不到调用，应检查应用本身的文件对话框设置。微信是否使用 Portal 需按具体版本和操作验证。
