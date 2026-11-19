#!/usr/bin/env bash
set -euo pipefail
export PATH="$HOME/.local/bin:$PATH"
unset LD_LIBRARY_PATH
config="$HOME/.config/hypr/cursor.conf"
theme=$(sed -n 's/^env = XCURSOR_THEME,//p' "$config" | tail -1)
size=$(sed -n 's/^env = XCURSOR_SIZE,//p' "$config" | tail -1)
[[ -n "$theme" && "$size" =~ ^[0-9]+$ ]]
hyprctl setcursor "$theme" "$size"
gsettings set org.gnome.desktop.interface cursor-theme "$theme"
gsettings set org.gnome.desktop.interface cursor-size "$size"
printf 'Xcursor.theme: %s\nXcursor.size: %s\n' "$theme" "$size" | xrdb -merge
python3 - "$theme" "$size" <<'PY'
from pathlib import Path
import re,sys
for version in ['gtk-3.0','gtk-4.0']:
 p=Path.home()/'.config'/version/'settings.ini'
 s=p.read_text() if p.exists() else '[Settings]\n'
 for key,value in [('gtk-cursor-theme-name',sys.argv[1]),('gtk-cursor-theme-size',sys.argv[2])]:
  if re.search(r'^'+key+r'=',s,re.M):s=re.sub(r'^'+key+r'=.*$',key+'='+value,s,flags=re.M)
  else:s=s.replace('[Settings]','[Settings]\n'+key+'='+value,1)
 p.parent.mkdir(parents=True,exist_ok=True);p.write_text(s)
PY
