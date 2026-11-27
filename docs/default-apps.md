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
