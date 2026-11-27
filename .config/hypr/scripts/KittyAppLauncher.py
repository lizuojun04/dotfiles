#!/usr/bin/python3
"""Kitty application launcher with an application icon in each visible row."""
import base64
import curses
from functools import lru_cache
import os
from pathlib import Path
import shutil
import sys
import subprocess
import tempfile
import unicodedata
import gi

gi.require_version("Gtk", "4.0")
gi.require_version("Gdk", "4.0")
gi.require_version("GdkPixbuf", "2.0")
from gi.repository import Gdk, GdkPixbuf, Gio, GLib, Gtk

def open_window(script):
    kitty = shutil.which("kitty") or str(Path.home() / ".local/bin/kitty")
    os.execlp(kitty, kitty, "--class", "kitty-applist", "--title", "Applications",
              "-o", "remember_window_size=no", "-o", "initial_window_width=900",
              "-o", "initial_window_height=650", "/usr/bin/python3", "-B", script, "--ui")

def clean(text):
    return " ".join("".join(c if c.isprintable() else " " for c in (text or "")).split())

class App:
    def __init__(self, info):
        self.info = info
        self.name = clean(info.get_display_name())
        self.description = clean(info.get_description())
        self.search = (self.name + " " + self.description).casefold()

    @lru_cache(maxsize=512)
    def png(self, size):
        theme = Gtk.IconTheme.get_for_display(Gdk.Display.get_default())
        for icon in (self.info.get_icon(), Gio.ThemedIcon.new("application-x-executable")):
            if icon is None:
                continue
            image = theme.lookup_by_gicon(icon, size, 1, Gtk.TextDirection.NONE, 0)
            file = image.get_file()
            if file:
                try:
                    stream = file.read()
                    try:
                        pixbuf = GdkPixbuf.Pixbuf.new_from_stream_at_scale(stream, size, size, True)
                        return bytes(pixbuf.save_to_bufferv("png", [], [])[1])
                    finally:
                        stream.close()
                except GLib.Error:
                    continue
        return b""

def apps():
    return sorted((App(info) for info in Gio.AppInfo.get_all() if info.should_show()),
                  key=lambda app: app.name.casefold())

def launch(app):
    # Keep the launched application outside the lifetime of this Kitty window.
    with tempfile.TemporaryFile(mode="w+") as errors:
        result = subprocess.run(
            ["systemd-run", "--user", "--scope", "--quiet", "--", "gio", "launch",
             app.info.get_filename()],
            stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=errors,
            start_new_session=True,
        )
        if result.returncode:
            errors.seek(0)
            raise RuntimeError(errors.read().strip() or "Application launch failed.")

ESC = "\033"
def draw_icon(row, data):
    if not data:
        return
    encoded = base64.b64encode(data).decode("ascii")
    sys.stdout.write(f"{ESC}[{row + 1};2H")
    for pos in range(0, len(encoded), 4096):
        settings = "a=T,f=100,c=3,C=1,q=2," if pos == 0 else "q=2,"
        more = int(pos + 4096 < len(encoded))
        sys.stdout.write(f"{ESC}_G{settings}m={more};{encoded[pos:pos+4096]}{ESC}\\")

def text_line(screen, row, col, value, attr=0):
    height, width = screen.getmaxyx()
    if row >= height or col >= width - 1:
        return
    room = width - col - 1
    visible = []
    for char in value:
        cells = 0 if unicodedata.combining(char) else 1 + (unicodedata.east_asian_width(char) in ("W", "F"))
        if cells > room:
            break
        visible.append(char)
        room -= cells
    screen.addstr(row, col, "".join(visible), attr)

def selection_colors():
    if not curses.has_colors() or curses.COLORS < 256:
        return curses.A_BOLD, curses.A_REVERSE
    curses.use_default_colors()
    if curses.can_change_color():
        for slot, color in ((81, "#49dcf2"), (234, "#002025")):
            rgb = bytes.fromhex(color[1:])
            curses.init_color(slot, *((channel * 1000 + 254) // 255 for channel in rgb))
    curses.init_pair(1, 81, 234)
    curses.init_pair(2, -1, 234)
    return curses.color_pair(1), curses.color_pair(2)

def pick(screen, items):
    pointer_color, selected_color = selection_colors()
    curses.curs_set(0)
    curses.set_escdelay(30)
    query = ""
    searching = False
    error = ""
    selected = start = 0
    while True:
        matches = [a for a in items if query.casefold() in a.search]
        height, _ = screen.getmaxyx()
        page = max(0, (height - 3) // 2)
        selected = max(0, min(selected, len(matches) - 1))
        start = min(selected, max(start, selected - page + 1))
        visible = matches[start:start + page]
        sys.stdout.write(ESC + "_Ga=d,d=A,q=2" + ESC + "\\")
        sys.stdout.flush()
        screen.erase()
        text_line(screen, 0, 1, ("Search > " if searching else "Apps > ") + query, curses.A_BOLD)
        keys = ("Enter/Tab/Esc: results   ↑/↓: select" if searching
                else "j/k: select   /: search   Enter: launch   Esc: close")
        text_line(screen, 1, 1, error or f"{len(matches)} apps   {keys}", curses.A_DIM)
        for i, app in enumerate(visible):
            y = 3 + 2*i
            active = i + start == selected
            if active:
                text_line(screen, y, 5, "▌ ", pointer_color)
            text_line(screen, y, 7, app.name, selected_color if active else curses.A_BOLD)
            text_line(screen, y+1, 7, app.description, curses.A_DIM)
        screen.refresh()
        sys.stdout.write(ESC + "7")
        for i, app in enumerate(visible):
            draw_icon(3 + 2*i, app.png(64))
        sys.stdout.write(ESC + "8")
        sys.stdout.flush()
        key = screen.get_wch()
        error = ""
        if searching and key in ("\n", "\r", curses.KEY_ENTER, "\t", "\x1b"):
            searching = False
            continue
        if key in ("\x1b", "\x03"):
            return None
        if key in ("\n", "\r", curses.KEY_ENTER) and matches:
            try:
                launch(matches[selected])
                return
            except (RuntimeError, OSError) as exc:
                error = clean(str(exc))
                continue
        if not searching and key in ("j", "k"):
            key = curses.KEY_DOWN if key == "j" else curses.KEY_UP
        if not searching and key == "/":
            searching = True
            continue
        if key in (curses.KEY_UP, curses.KEY_DOWN, curses.KEY_NPAGE, curses.KEY_PPAGE):
            searching = False
            selected += {curses.KEY_UP:-1, curses.KEY_DOWN:1, curses.KEY_NPAGE:page, curses.KEY_PPAGE:-page}[key]
        elif key in (curses.KEY_BACKSPACE, "\x7f", "\b"):
            query = query[:-1]
            selected = start = 0
        elif isinstance(key, str) and key.isprintable():
            searching = True
            query += key
            selected = start = 0

if __name__ == "__main__":
    if "--ui" not in sys.argv:
        open_window(os.path.abspath(__file__))
    curses.wrapper(pick, apps())
