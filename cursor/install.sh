#!/usr/bin/env bash
# Install prebuilt cursor themes for the current user. No sudo required.
set -euo pipefail
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
firefox=false
feishu=false
selected_theme=""
selected_size=""
while (($#)); do
    case "$1" in
        --firefox) firefox=true; shift ;;
        --feishu) feishu=true; shift ;;
        --theme) selected_theme="${2:?Missing theme}"; shift 2 ;;
        --size) selected_size="${2:?Missing size}"; shift 2 ;;
        -h|--help) echo 'Usage: bash install.sh [--theme LittleKnight|LittleKnight-Bordered|LittleKnight-pro-A|LittleKnight-pro-B|SongOfSilk|SongOfSilk-origin] [--size 24|32|48|64|96] [--firefox] [--feishu]'; exit 0 ;;
        *) echo "Unknown option: $1" >&2; exit 1 ;;
    esac
done
case "$selected_theme" in ''|LittleKnight|LittleKnight-Bordered|LittleKnight-pro-A|LittleKnight-pro-B|SongOfSilk|SongOfSilk-origin) ;; *) echo 'Unknown theme' >&2; exit 1 ;; esac
case "$selected_size" in ''|24|32|48|64|96) ;; *) echo 'Unsupported size' >&2; exit 1 ;; esac
backup_dir="$HOME/.local/state/cursor/backups/$(date +%Y%m%d-%H%M%S)-$$"
backup() {
    if [[ -e "$1" || -L "$1" ]]; then
        mkdir -p "$backup_dir/$(dirname -- "${1#"$HOME/"}")"
        cp -a -- "$1" "$backup_dir/${1#"$HOME/"}"
    fi
}
mkdir -p "$HOME/.local/share/icons" "$HOME/.icons" "$HOME/.config/hypr/scripts" "$HOME/.local/bin"
for theme in LittleKnight LittleKnight-Bordered LittleKnight-pro-A LittleKnight-pro-B SongOfSilk SongOfSilk-origin; do
    target="$HOME/.local/share/icons/$theme"
    backup "$target"
    if [[ -L "$target" ]]; then echo "Refusing to overwrite symlink: $target" >&2; exit 1; fi
    mkdir -p "$target"
    cp -a "$root/themes/$theme/." "$target/"
    link="$HOME/.icons/$theme"
    if [[ -e "$link" || -L "$link" ]]; then
        if [[ "$(readlink -f "$link")" != "$target" ]]; then
            echo "Existing $link retained; set XCURSOR_PATH to $HOME/.local/share/icons if needed." >&2
        fi
    else
        ln -s "$target" "$link"
    fi
done
target="$HOME/.config/hypr/cursor.conf"
backup "$target"
if [[ ! -f "$target" ]]; then install -m 644 "$root/cursor.conf" "$target"; fi
python3 - "$target" "$selected_theme" "$selected_size" <<'PYCONF'
from pathlib import Path
import re,sys
p=Path(sys.argv[1]);s=p.read_text()
for key,value in [('XCURSOR_THEME',sys.argv[2]),('XCURSOR_SIZE',sys.argv[3]),('HYPRCURSOR_SIZE',sys.argv[3])]:
 if not value:continue
 pattern=r'^env\s*=\s*'+key+r',.*$'
 line='env = '+key+','+value
 s=re.sub(pattern,line,s,flags=re.M) if re.search(pattern,s,re.M) else s+'\n'+line+'\n'
p.write_text(s)
PYCONF
backup "$HOME/.config/hypr/scripts/ApplyCursor.sh"
install -m 755 "$root/scripts/ApplyCursor.sh" "$HOME/.config/hypr/scripts/ApplyCursor.sh"
install_app() {
    local name="$1" source_desktop="$2" original_exec="$3" desktop_name="$4"
    backup "$HOME/.local/bin/$name"
    install -m 755 "$root/scripts/$name" "$HOME/.local/bin/$name"
    if [[ -f "$source_desktop" ]]; then
        mkdir -p "$HOME/.local/share/applications"
        backup "$HOME/.local/share/applications/$desktop_name"
        python3 - "$source_desktop" "$HOME/.local/share/applications/$desktop_name" "$original_exec" "$HOME/.local/bin/$name" <<'PY'
from pathlib import Path
import re,sys
src,dst,old,new=sys.argv[1:]
escaped=new.replace('\\','\\\\').replace('"','\\"').replace('`','\\`').replace('$','\\$')
# Older xdg-open versions do not unquote the executable before looking it up.
# HOME is expanded by the installer, not by the desktop-entry launcher.
command=new if re.fullmatch(r'[/A-Za-z0-9_.-]+',new) else '"'+escaped+'"'
Path(dst).write_text(Path(src).read_text().replace('Exec='+old,'Exec='+command))
PY
    fi
}
if "$firefox"; then
    mkdir -p "$HOME/snap/firefox/common/.icons"
    for theme in LittleKnight LittleKnight-Bordered LittleKnight-pro-A LittleKnight-pro-B SongOfSilk SongOfSilk-origin; do
        backup "$HOME/snap/firefox/common/.icons/$theme"
        cp -a "$root/themes/$theme" "$HOME/snap/firefox/common/.icons/"
    done
    install_app firefox-startup /var/lib/snapd/desktop/applications/firefox_firefox.desktop /snap/bin/firefox firefox_firefox.desktop
fi
if "$feishu"; then
    install_app feishu-startup /usr/share/applications/bytedance-feishu.desktop /usr/bin/bytedance-feishu-stable bytedance-feishu.desktop
fi
if command -v update-desktop-database >/dev/null; then
    mkdir -p "$HOME/.local/share/applications"
    update-desktop-database "$HOME/.local/share/applications"
fi
printf 'Installed. Follow README.md to add the Hyprland source and startup lines.\nExisting files, if any, were backed up under: %s\n' "$backup_dir"
