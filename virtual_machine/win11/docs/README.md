# 在 Ubuntu 上运行 Windows 11 家庭版

## 激活

需要等到 win11 虚拟机正常启动再激活
1. win+R 使用 powershell
2. Irm https://get.activated.win | iex 
3. 进行选择就可以，win 和 office 要分别激活

## 键位释放

`shift + F12`，然后按其他按键就可以

本机环境为 Ubuntu 24.04 LTS（x86-64）、KVM/QEMU、libvirt 和 Hyprland。虚拟机名为 `win11-personal`。首次部署按第 1–5 节操作，日常使用直接看第 4 节。

## 1. 准备 Linux 宿主机

在 BIOS/UEFI 中启用 Intel VT-x 或 AMD-V。在 Ubuntu 安装虚拟化软件、UEFI 固件和软件 TPM：

```bash
sudo apt update
sudo apt install qemu-system-x86 qemu-utils libvirt-daemon-system libvirt-clients \
  virtinst virt-manager virt-viewer ovmf swtpm swtpm-tools acl
sudo systemctl enable --now libvirtd
sudo usermod -aG libvirt,kvm "$USER"
```

退出 Linux 桌面会话并重新登录，让组权限生效。以下命令始终连接同一个系统级 libvirt 实例：

```bash
ls -l /dev/kvm
virt-host-validate qemu
virsh -c qemu:///system list --all
virsh -c qemu:///system net-list --all
```

确认 KVM 硬件加速检查通过。若网络列表中 `default` 为 inactive，执行 `virsh -c qemu:///system net-start default`。执行 `virsh -c qemu:///system net-autostart default` 让该 NAT 网络随 libvirt 启动。

## 2. 下载微软官方家庭版安装介质

用浏览器打开[微软 Windows 11 下载页](https://www.microsoft.com/zh-cn/software-download/windows11)，在“下载适用于 x64 设备的 Windows 11 磁盘映像 (ISO)”下选择 **Windows 11 多版本 ISO**，再选择**简体中文**并下载 64 位镜像。家庭版包含在这个多版本镜像内。将文件保存在 `~/Downloads/Windows11/`。

运行 `sha256sum`，与下载页“验证你的下载”中**同一版本、同一语言**的 SHA-256 比较。本机这次下载的文件记录如下，后续微软更新 ISO 后应使用当时官网公布的值：

```text
Windows11_26H2_zh-cn_x64.iso
b795b52d598bf8fdea5975844731f4a50c5713876cefc513884354272b023af0
```

## 3. 首次创建并安装 Windows

以下命令用于**新机器首次创建**。将 ISO 变量改为实际文件名。系统级 QEMU 以专用用户读取 ISO，下面的 ACL 仅授予遍历父目录和读取指定 ISO 的权限。

```bash
iso="$HOME/Downloads/Windows11/Windows11_26H2_zh-cn_x64.iso"
sha256sum "$iso"
setfacl -m u:libvirt-qemu:--x "$HOME" "$HOME/Downloads" "$HOME/Downloads/Windows11"
setfacl -m u:libvirt-qemu:r-- "$iso"
```

本机当前配置为 **8 vCPU（1 个插槽、8 个核心）、12 GiB 内存、96 GiB 动态 qcow2 系统盘**，使用 Q35、UEFI 和 TPM 2.0。

**在宿主机上找到现有系统盘：** 文件夹是 `/var/lib/libvirt/images/`，完整文件名是 `/var/lib/libvirt/images/win11-personal-1.qcow2`。它对应虚拟机的 `sda`，保存着已安装的 Windows、Office 和 C 盘数据。96 GiB 是虚拟容量，2026-11-24 核实时实际占用 28.51 GiB。清理 `~/Downloads/Windows11/` 中的安装介质后，这个文件仍是虚拟机的启动盘。

```bash
virsh -c qemu:///system domblklist win11-personal --inactive
sudo du -h /var/lib/libvirt/images/win11-personal-1.qcow2
```

下方命令用于在新机器上创建虚拟机，示例使用新磁盘文件名 `win11-personal.qcow2`。日常启动现有虚拟机请使用第 4 节的启动器。

```bash
virt-install --connect qemu:///system --name win11-personal \
  --memory 12288 --vcpus 8,sockets=1,cores=8,threads=1 --cpu host-passthrough --machine q35 \
  --boot uefi --osinfo win11 \
  --disk path=/var/lib/libvirt/images/win11-personal.qcow2,size=96,format=qcow2,bus=sata \
  --cdrom "$iso" --tpm emulator,version=2.0,model=tpm-crb \
  --network network=default,model=e1000e --graphics spice --video qxl
```

在打开的窗口中，如果出现从 CD/DVD 启动的提示，就按一次空格。在安装程序中选择 **Windows 11 家庭版**，将 Windows 安装到虚拟磁盘。安装程序第一次重启后，从虚拟硬盘继续启动。SATA 磁盘和 e1000e 网卡可供安装程序直接使用。

## 4. 启动、重新连接、关机

在 Ubuntu 上安装共享助手使用的桌面接口：`sudo apt install python3-gi gir1.2-atspi-2.0`。

可以将启动器保存到 `~/.local/bin/win11-personal`，共享助手保存到 `~/.local/libexec/win11-enable-share`。首次配置时，在 Linux 终端执行下面整段命令，即可创建两个脚本并设置执行权限。

```bash
mkdir -p "$HOME/.local/bin" "$HOME/.local/libexec" "$HOME/Data/win11-personal"
cat > "$HOME/.local/libexec/win11-enable-share" <<'PYTHON'
#!/usr/bin/python3
"""Enable the chosen SPICE folder in the specified virt-viewer session."""
import gettext
import json
import os
import subprocess
import sys
import time

import gi
gi.require_version("Atspi", "2.0")
from gi.repository import Atspi

pid = int(sys.argv[1])
translate = gettext.translation("virt-viewer", fallback=True).gettext

def descendants(node, depth=0):
    yield node
    if depth < 10:
        for i in range(node.get_child_count()):
            child = node.get_child_at_index(i)
            if child:
                yield from descendants(child, depth + 1)

opened = False
desktop = Atspi.get_desktop(0)
for attempt in range(90):
    time.sleep(1)
    if not os.path.exists(f"/proc/{pid}"):
        sys.exit(0)
    for i in range(desktop.get_child_count()):
        app = desktop.get_child_at_index(i)
        if not app or app.get_process_id() != pid:
            continue
        controls = list(descendants(app))
        box = next((c for c in controls if c.get_role() == Atspi.Role.CHECK_BOX and c.get_name() in ("Share folder", translate("Share folder")) and c.get_state_set().contains(Atspi.StateType.SHOWING)), None)
        if box and box.get_state_set().contains(Atspi.StateType.SENSITIVE):
            if not box.get_state_set().contains(Atspi.StateType.CHECKED):
                box.do_action(0)
                time.sleep(0.3)
            if not box.get_state_set().contains(Atspi.StateType.CHECKED):
                continue
            if opened and os.getenv("HYPRLAND_INSTANCE_SIGNATURE"):
                dialogs = {c.get_name() for c in controls if c.get_role() == Atspi.Role.DIALOG}
                windows = json.loads(subprocess.check_output(["hyprctl", "clients", "-j"]))
                for w in windows:
                    if w["pid"] == pid and w["title"] in dialogs and w["title"] in ("Preferences", translate("Preferences")):
                        subprocess.run(["hyprctl", "dispatch", "closewindow", "address:" + w["address"]], stdout=subprocess.DEVNULL)
            sys.exit(0)
        if not opened and not box:
            item = next((c for c in controls if c.get_role() == Atspi.Role.MENU_ITEM and c.get_name() in ("Preferences…", translate("Preferences…"))), None)
            if item:
                opened = item.do_action(0)
sys.exit("Could not enable SPICE folder sharing in virt-viewer Preferences")
PYTHON
cat > "$HOME/.local/bin/win11-personal" <<'SH'
#!/bin/sh
set -eu
uri=qemu:///system
vm=win11-personal
if [ "$(LC_ALL=C virsh -c "$uri" domstate "$vm")" = 'shut off' ]; then
    virsh -c "$uri" start "$vm"
fi
"$HOME/.local/libexec/win11-enable-share" "$$" &
exec virt-viewer --connect "$uri" --auto-resize=always --spice-shared-dir="$HOME/Data/win11-personal" "$vm"
SH
chmod +x "$HOME/.local/bin/win11-personal" "$HOME/.local/libexec/win11-enable-share"
```

在 Linux 图形会话中运行 `~/.local/bin/win11-personal`。如果 `~/.local/bin` 已加入 `PATH`，直接输入 `win11-personal` 即可。启动器按需开机并启用分辨率自适应，共享助手自动勾选当前查看器的 **Share folder**。首次使用须完成第 5 节的 WebDAV 配置。

| 操作 | Linux 终端命令 |
|---|---|
| 启动或重新打开窗口 | `~/.local/bin/win11-personal` |
| 查看当前状态 | `virsh -c qemu:///system domstate win11-personal` |
| 正常关机 | `virsh -c qemu:///system shutdown win11-personal` |

在 Windows 内也可以用 **开始 → 电源 → 关机**。关闭查看器窗口后，虚拟机可能仍在后台运行，状态显示 `shut off` 才表示已关机。

## 5. Windows 集成与文件共享

### 安装 Windows 端组件

在 **Windows 虚拟机内**打开 [SPICE 官方下载页](https://www.spice-space.org/download.html)，安装下面两个组件：

| 安装包 | 用途 |
|---|---|
| Windows SPICE Guest Tools（`spice-guest-tools.exe`） | QXL 显示驱动、Windows 桌面代理，支持文本剪贴板和分辨率调整 |
| Spice WebDAV daemon（`spice-webdavd-x64-latest.msi`） | 将宿主机共享目录提供给 Windows 资源管理器 |

安装后重启 Windows。如果另行准备了包含安装包的 ISO，也可以通过虚拟光驱传入。在 Windows 已运行时，从 Linux 切换当前光盘，例如：

```bash
virsh -c qemu:///system change-media win11-personal sdb \
  "$HOME/Downloads/Windows11/SPICE-WebDAV.iso" --update --live
```

### 共享目录：Linux 和 Windows 打开同一份文件

1. 在 Linux 创建 `~/Data/win11-personal`（第 4 节已包含）。本机实际共享路径为 `/home/zxcx/Data/win11-personal`。
2. 首次配置，在关闭虚拟机后运行 `virsh -c qemu:///system edit win11-personal`。在 `<devices>` 下保留已有剪贴板通道 `com.redhat.spice.0`，如果还没有 WebDAV 通道，加入下面的 XML 并保存：

   ```xml
   <channel type='spiceport'>
     <source channel='org.spice-space.webdav.0'/>
     <target type='virtio' name='org.spice-space.webdav.0'/>
   </channel>
   ```

3. 用第 4 节的启动器打开 Windows。在 **Linux 查看器的菜单 → Preferences → Spice** 中，核对目录为 `win11-personal`，确认共享助手已勾选 **Share folder**（需要时可手动勾选）。如需在 Windows 编辑文档，保持 **Read-only 未勾选**。`--spice-shared-dir` 指定的是目录；本机 virt-viewer 11.0 还需要这个共享开关。重新打开查看器后若共享消失，首先检查此项。
4. 在 Windows **此电脑 → 网络位置** 打开已出现的网络驱动器。也可以直接在地址栏输入 `\\localhost@9843\DavWWWRoot`。如果尚无盘符，可在当前桌面用户的**普通 PowerShell** 中运行一次：

   ```powershell
   net use * http://localhost:9843/
   ```

   `*` 会分配一个空闲盘符。本机的 Y: 和 Z: 曾同时映射到同一目录，两者看到同一份文件。需要移除多余映射时用 `net use Y: /delete`（按实际盘符替换）。共享盘里的 `.spice-clipboard` 是 SPICE 提供的虚拟目录；Word、Excel 和 PPT 文件放在共享盘根目录或自己的子目录即可。

### 双向文本剪贴板与分辨率

在查看器 **Preferences → Spice** 中勾选 **Share clipboard**。Windows 登录桌面后，`vdservice` 提供系统服务，`vdagent` 在用户桌面会话中运行。如果 Guest Tools 已安装而代理没有连接，可从 Windows **管理员 PowerShell** 设置并启动服务：

```powershell
Set-Service vdservice -StartupType Automatic
Restart-Service vdservice
Get-Service vdservice
Get-Process vdservice,vdagent
```

本机已确认 **剪贴板和 WebDAV 两个通道都达到 connected**。虚拟机运行且查看器连接时，可在 Linux 查看：

```bash
virsh -c qemu:///system dumpxml win11-personal | grep -E 'com.redhat.spice.0|org.spice-space.webdav.0'
```

看两条 `target` 的 `state='connected'`。端到端文本粘贴可用记事本验证：从 Kitty 选中纯文本按 **Ctrl+Shift+C**，在记事本按 **Ctrl+V**；反向在记事本按 **Ctrl+C**，回 Kitty 按 **Ctrl+Shift+V**。这里记录了通道连接状态，双向文本实测结果尚未记录。

显示方面，启动器使用 `--auto-resize=always`。安装 QXL 驱动和 Guest Tools 后，可把查看器从平铺切到全屏，再在 **Windows 设置 → 系统 → 屏幕** 查看桌面分辨率是否随窗口变化。

## 6. Office 专用虚拟机的精简记录（2026-11-24）

下表列出本机 Windows 卸载日志确认的 **15 个软件包**。前 12 个按当前用户的卸载记录统计，最后 3 个使用所有用户范围卸载。进程名称用于定位功能，复刻时应按软件包名卸载。

| 功能 | 已卸载的软件包 |
|---|---|
| 搜索附加应用、反馈、获取帮助 | `Microsoft.BingSearch`、`Microsoft.WindowsFeedbackHub`、`Microsoft.GetHelp` |
| 桌面自动化、手机连接 | `Microsoft.PowerAutomateDesktop`、`Microsoft.YourPhone` |
| Xbox 游戏栏、语音转文字、身份验证 | `Microsoft.XboxGamingOverlay`、`Microsoft.XboxSpeechToTextOverlay`、`Microsoft.XboxIdentityProvider` |
| 录音、视频编辑、音乐播放 | `Microsoft.WindowsSoundRecorder`、`Clipchamp.Clipchamp`、`Microsoft.ZuneMusic` |
| 小组件面板 | `MicrosoftWindows.Client.WebExperience` |
| 跨设备应用、开始资讯、小组件运行时 | `MicrosoftWindows.CrossDevice`、`Microsoft.StartExperiencesApp`、`Microsoft.WidgetsPlatformRuntime` |

在新虚拟机的管理员 PowerShell 中，将下例的包名替换为表中的准确名称。已安装包和系统为新用户预置的包需要分别处理：

```powershell
$name = 'Microsoft.WidgetsPlatformRuntime'
Get-AppxPackage -AllUsers -Name $name | ForEach-Object {
    Remove-AppxPackage -AllUsers -Package $_.PackageFullName
}
Get-AppxProvisionedPackage -Online | Where-Object DisplayName -eq $name | ForEach-Object {
    Remove-AppxProvisionedPackage -Online -PackageName $_.PackageName
}
```

本机保留 Defender、Edge、WebView2、Office Click-to-Run、MSOfficePLUSService 和 SPICE。Windows 仍包含锁屏系统应用 LockApp，以及共用系统包 MicrosoftWindows.Client.CBS 中的 SearchHost 和 CrossDeviceResume。精简方式是禁用手动锁定、搜索索引和跨设备接续，保留系统文件。禁用索引后，部分文件搜索会变慢。

### 禁用接续、手动锁定、搜索索引和 Windows 自动更新

使用虚拟机日常登录的 Windows 用户打开管理员 PowerShell，确保 HKCU 指向目标账户：

```powershell
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\CrossDeviceResume\Configuration" /v IsResumeAllowed /t REG_DWORD /d 0 /f
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Policies\System" /v DisableLockWorkstation /t REG_DWORD /d 1 /f
Set-Service WSearch -StartupType Disabled
Stop-Service WSearch -Force

reg add "HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU" /v NoAutoUpdate /t REG_DWORD /d 1 /f
Set-Service wuauserv -StartupType Disabled
Stop-Service wuauserv
```

验证更新策略和两个服务的实际状态：

```powershell
reg query "HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU" /v NoAutoUpdate
Get-CimInstance Win32_Service -Filter "Name='WSearch' OR Name='wuauserv'" |
    Select-Object Name, State, StartMode
```

本次最终检查：`NoAutoUpdate=1`，两个服务均为 `Stopped / Disabled`，此前已实测当前用户按 Win+L 后仍停留在桌面。复查时曾发现 Windows Update 服务启动类型回到 Manual，这次已重新设为 Disabled；系统维护后可用上面的命令再确认。禁用期间系统安全补丁不会通过 Windows Update 自动安装。
