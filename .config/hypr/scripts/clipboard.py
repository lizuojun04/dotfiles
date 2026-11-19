#!/usr/bin/env python3
"""Local clipboard history: text and PNG, at most 100 entries / 8 MiB each."""
import hashlib
import os
from pathlib import Path
import sqlite3
import subprocess
import sys

os.umask(0o077)
root = Path(os.environ.get('XDG_CACHE_HOME', Path.home() / '.cache')) / 'hypr-clipboard'
root.mkdir(parents=True, exist_ok=True, mode=0o700)
db = sqlite3.connect(root / 'history.sqlite3', timeout=10)
db.execute('CREATE TABLE IF NOT EXISTS clips (id INTEGER PRIMARY KEY AUTOINCREMENT, digest TEXT UNIQUE, mime TEXT, data BLOB, label TEXT)')

def store(mime):
    if os.environ.get('CLIPBOARD_STATE') in ('nil', 'clear', 'sensitive'):
        return
    data = sys.stdin.buffer.read(8 * 1024 * 1024 + 1)
    if not data or len(data) > 8 * 1024 * 1024:
        return
    if mime == 'image/png':
        if not data.startswith(b'\x89PNG\r\n\x1a\n'):
            return
        label = f'[PNG image] {len(data) // 1024} KiB'
    else:
        label = ' '.join(''.join(c if c.isprintable() else ' ' for c in data.decode('utf-8', errors='replace')).split())[:240]
    digest = hashlib.sha256(mime.encode() + b'\0' + data).hexdigest()
    with db:
        db.execute('INSERT OR REPLACE INTO clips (digest,mime,data,label) VALUES (?,?,?,?)', (digest,mime,data,label))
        db.execute('DELETE FROM clips WHERE id NOT IN (SELECT id FROM clips ORDER BY id DESC LIMIT 100)')

def ui():
    while True:
        rows = db.execute('SELECT id,label FROM clips ORDER BY id DESC').fetchall()
        if not rows:
            print('Clipboard history is empty. Copy some text or a PNG image first.')
            input('Press Enter to close...')
            return
        menu = ''.join(f'{ident}\t{label}\n' for ident, label in rows)
        result = subprocess.run(['fzf', '--delimiter=\t', '--with-nth=2..', '--layout=reverse', '--border', '--no-sort', '--prompt=Clipboard> ', '--header=Enter: copy | Ctrl-D: delete | Ctrl-X: clear all | Esc: close', '--expect=ctrl-d,ctrl-x'], input=menu, text=True, stdout=subprocess.PIPE)
        if result.returncode != 0:
            return
        lines = result.stdout.splitlines()
        if len(lines) < 2:
            continue
        action = lines[0]
        ident = int(lines[1].split('\t', 1)[0])
        if action == 'ctrl-d':
            with db:
                db.execute('DELETE FROM clips WHERE id=?', (ident,))
        elif action == 'ctrl-x':
            if input('Clear all clipboard history? [y/N] ').strip().lower() == 'y':
                with db:
                    db.execute('DELETE FROM clips')
        else:
            row = db.execute('SELECT mime,data FROM clips WHERE id=?', (ident,)).fetchone()
            if row:
                # wl-copy forks a clipboard-serving process. It must not retain
                # Kitty's terminal descriptors after this picker exits.
                subprocess.run(
                    ['wl-copy', '--type', row[0]], input=row[1], check=True,
                    stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
                    start_new_session=True,
                )
            return

if __name__ == '__main__':
    if sys.argv[1] == 'store':
        store(sys.argv[2])
    elif sys.argv[1] == 'ui':
        ui()
