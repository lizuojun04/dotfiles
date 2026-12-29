#!/usr/bin/env python3
"""Local clipboard history: text, images and file references, at most 100 entries / 8 MiB each."""
import hashlib
from io import BytesIO
import os
from pathlib import Path
import re
import shlex
import shutil
import sqlite3
import subprocess
import sys
import unicodedata
from urllib.parse import urlsplit, unquote_to_bytes

os.umask(0o077)
root = Path(os.environ.get('XDG_CACHE_HOME', Path.home() / '.cache')) / 'hypr-clipboard'
history = root / 'history.sqlite3'
URI = 'text/uri-list'
LIMIT = 8 * 1024 * 1024


def open_history():
    root.mkdir(parents=True, exist_ok=True, mode=0o700)
    conn = sqlite3.connect(history, timeout=10)
    with conn:
        conn.execute('BEGIN IMMEDIATE')
        conn.execute('CREATE TABLE IF NOT EXISTS clips (id INTEGER PRIMARY KEY AUTOINCREMENT, digest TEXT UNIQUE, mime TEXT, data BLOB, label TEXT, filename TEXT)')
        if not any(row[1] == 'filename' for row in conn.execute('PRAGMA table_info(clips)')):
            conn.execute('ALTER TABLE clips ADD COLUMN filename TEXT')
    return conn


def text_label(data):
    # Nerd Font icons use private-use code points (Co), which isprintable() rejects.
    text = data.decode('utf-8', errors='replace')
    preview = ''.join(c if c.isprintable() or unicodedata.category(c) == 'Co' else ' ' for c in text)
    return ' '.join(preview.split())[:240]


def paste(option):
    try:
        return subprocess.run(['wl-paste', '--no-newline', *option], timeout=1,
                              check=True, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL).stdout
    except (subprocess.SubprocessError, OSError):
        return b''


def paths(data):
    files = []
    for line in data.splitlines():
        if not line or line.startswith(b'#'):
            continue
        if not line.startswith(b'file://'):
            return []
        try:
            uri = urlsplit(line.decode('utf-8'))
        except ValueError:
            return []
        if uri.netloc not in ('', 'localhost') or not uri.path.startswith('/'):
            return []
        path = unquote_to_bytes(uri.path)
        if b'\0' in path:
            return []
        files.append(Path(os.fsdecode(path)))
    return files


def image_format(data):
    for prefix, mime, ext in (
        (b'\x89PNG\r\n\x1a\n', 'image/png', 'png'),
        (b'GIF87a', 'image/gif', 'gif'), (b'GIF89a', 'image/gif', 'gif'),
        (b'\xff\xd8\xff', 'image/jpeg', 'jpg'),
        (b'BM', 'image/bmp', 'bmp'), (b'\0\0\x01\0', 'image/x-icon', 'ico'),
    ):
        if data.startswith(prefix):
            return mime, ext
    if data.startswith(b'RIFF') and data[8:12] == b'WEBP':
        return 'image/webp', 'webp'
    if b'<svg' in data:
        return 'image/svg+xml', 'svg'
    return None


def store(mime):
    if os.environ.get('CLIPBOARD_STATE') in ('nil', 'clear', 'sensitive'):
        return
    data = sys.stdin.buffer.read(LIMIT + 1)
    if not data or len(data) > LIMIT:
        return
    filename = None
    if mime in ('image', 'original'):
        original = mime == 'original'
        fmt = image_format(data)
        if not fmt:
            return
        mime, ext = fmt
        files = paths(paste(['--type', URI])) if original else []
        if len(files) == 1:
            filename = files[0].name.encode('utf-8', 'replace').decode()
        if original:
            filename = filename or 'image.' + ext
        title = text_label(filename.encode()) + ' · ' if filename else ''
        label = f'[{ext.upper()} image] {title}{len(data) // 1024} KiB'
    elif data.startswith(b'file://') and (files := paths(data)):
        types = paste(['--list-types']).splitlines()
        if URI.encode() in types:
            # A dual-format image already goes through the size-limited image watcher.
            if b'application/x-ptv-original' in types or any(t.startswith(b'image/') for t in types):
                return
            mime = URI
            label = '[File] ' + text_label(os.fsencode(files[0]))
            if len(files) > 1:
                label += f' (+{len(files) - 1})'
        else:
            label = text_label(data)
    else:
        label = text_label(data)
    digest = hashlib.sha256(mime.encode() + b'\0' + data).hexdigest()
    with db:
        db.execute('INSERT OR REPLACE INTO clips (digest,mime,data,label,filename) VALUES (?,?,?,?,?)',
                   (digest, mime, data, label, filename))
        db.execute('DELETE FROM clips WHERE id NOT IN (SELECT id FROM clips ORDER BY id DESC LIMIT 100)')


def restore(mime, data, filename):
    if mime == URI:
        for path in paths(data):
            if not path.exists():
                input('File moved or deleted. Press Enter to return...')
                return False
    if filename and mime.startswith('image/') and (ptv := shutil.which('ptv')):
        child = subprocess.Popen(
            [ptv, '--clipboard-original', filename],
            stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL,
            start_new_session=True,
        )
        # The owner must outlive the picker. Wait only for the selection to be ready.
        with child.stdin, child.stdout:
            try:
                child.stdin.write(data)
                child.stdin.close()
                if child.stdout.readline().strip() == b'ready':
                    return True
            except BrokenPipeError:
                pass
    subprocess.run(['wl-copy', '--type', mime], input=data, check=True,
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
    return True


def text_kind(label):
    """A clipboard snippet has no filename for bat to infer its syntax from."""
    if re.match(r'^(?:#!.*?python|from [\w.]+ import |import \w|(?:async )?def \w+\(|class \w+[:(])', label):
        return '󰌠', 'Python', 'py'
    if re.match(r'^(?:#!.*?sh\b|(?:git|sudo|cd|ls|bash|hyprctl|awww|mp|ssh|curl|export) )', label):
        return '', 'Shell', 'sh'
    if re.match(r'^(?:\{\s*"|\[\s*[{"])', label):
        return '󰘦', 'JSON', 'json'
    if label.startswith(('https://', 'http://')):
        return '󰖟', 'URL', 'txt'
    if re.fullmatch(r'#[\da-fA-F]{6}', label):
        return '󰏘', 'Color', 'txt'
    return '󰈙', 'Text', 'txt'


def menu_label(mime, label, filename, size):
    if mime.startswith('image/'):
        name = text_label(filename.encode()) if filename else mime.split('/')[-1].upper()
        return f'󰋩  {name} · {file_size(size)}'
    if mime == URI:
        path = Path(label.removeprefix('[File] '))
        parent = str(path.parent).replace(str(Path.home()), '~', 1)
        icon = '󰌠' if path.suffix == '.py' else '󰈔'
        return f'{icon}  {path.name} · {parent}'
    return f'{text_kind(label)[0]}  {label}'


def file_size(size):
    if size >= 1024 * 1024:
        return f'{size / 1024**2:.1f} MiB'
    return f'{size // 1024} KiB' if size >= 1024 else f'{size} B'


def image_title(data, mime):
    kind = mime.split('/')[-1].split('+')[0].upper()
    try:
        from PIL import Image
    except ImportError:
        return f'{kind} · {file_size(len(data))}'
    try:
        with Image.open(BytesIO(data)) as img:
            return f'{kind} · {img.width} × {img.height}'
    except (OSError, ValueError, Image.DecompressionBombError):
        return f'{kind} · {file_size(len(data))}'


def preview(ident, title):
    # fzf passes only the numeric ID. Never interpolate clipboard text into a shell.
    conn = sqlite3.connect(history.resolve().as_uri() + '?mode=ro', uri=True)
    row = conn.execute('SELECT mime,data,label FROM clips WHERE id=?', (ident,)).fetchone()
    conn.close()
    if not row:
        print('Entry expired')
        return
    mime, data, label = row
    helper = shutil.which('fzf-preview.sh')
    if mime == URI:
        files = paths(data)
        if title:
            print(' File ' if len(files) == 1 else f' {len(files)} files ')
        elif len(files) != 1:
            for file in files:
                print(text_label(os.fsencode(file)))
        elif not files[0].exists():
            print('File moved or deleted.')
        elif helper and files[0].is_file() and files[0].stat().st_size <= LIMIT:
            subprocess.run([helper, files[0]])
        else:
            print(label)
        return
    if mime.startswith('image/'):
        if title or not helper:
            print(f' {image_title(data, mime)} ')
        else:
            # Give fzf-preview.sh a path without leaving images behind on cancellation.
            with os.fdopen(os.memfd_create('clipboard-image'), 'wb') as image:
                image.write(data)
                image.flush()
                subprocess.run([helper, f'/proc/{os.getpid()}/fd/{image.fileno()}'])
        return

    _, kind, language = text_kind(label)
    if title:
        lines = data.count(b'\n') + int(not data.endswith(b'\n'))
        print(f' {kind} · {lines} {"line" if lines == 1 else "lines"} ')
        return
    # Keep line breaks and tabs, but not terminal control sequences.
    text = re.sub(r'[\x00-\x08\x0b-\x1f\x7f-\x9f]', '', data.decode('utf-8', 'replace'))
    bat = shutil.which('batcat') or shutil.which('bat')
    if bat:
        subprocess.run([bat, '--color=always', '--paging=never', '--style=numbers',
                        '--language', language], input=text.encode())
    else:
        print(text)


def ui():
    command = shlex.join([sys.executable, str(Path(__file__).resolve())])
    options = [
        'fzf', '--ansi', '--style=full', '--layout=reverse', '--no-sort', '--no-multi',
        '--delimiter=\t', '--with-nth=2..', '--accept-nth=1', '--expect=ctrl-d,ctrl-x',
        '--prompt=Clipboard> ', '--pointer=▌', '--list-label= History ',
        '--preview-window=right,55%,wrap', '--bind=ctrl-/:toggle-preview',
        '--preview-label= Preview ', '--preview', command + ' preview {1}',
        '--bind', 'focus:bg-cancel+bg-transform-preview-label:' + command + ' title {1}',
        '--footer=Enter copy   ^D delete\nEsc close    ^X clear',
        '--color=input-border:#537585,list-border:#455566,footer-border:#455566,'
        'preview-border:#537585,preview-label:#49dcf2,list-label:#7dcfff,'
        'footer:#3c9892,bg+:#122432,fg+:#d6efff',
    ]
    while True:
        rows = db.execute('SELECT id,mime,label,filename,length(data) FROM clips ORDER BY id DESC').fetchall()
        if not rows:
            print('Clipboard history is empty. Copy text, an image or a file first.')
            input('Press Enter to close...')
            return
        menu = ''.join(f'{ident}\t{menu_label(*fields)}\n' for ident, *fields in rows)
        result = subprocess.run(options, input=menu, text=True, stdout=subprocess.PIPE)
        if result.returncode != 0:
            return
        lines = result.stdout.splitlines()
        if len(lines) < 2:
            continue
        action = lines[0]
        ident = int(lines[1])
        if action == 'ctrl-d':
            with db:
                db.execute('DELETE FROM clips WHERE id=?', (ident,))
        elif action == 'ctrl-x':
            if input('Clear all clipboard history? [y/N] ').strip().lower() == 'y':
                with db:
                    db.execute('DELETE FROM clips')
        else:
            row = db.execute('SELECT mime,data,filename FROM clips WHERE id=?', (ident,)).fetchone()
            if row and restore(*row):
                return

if __name__ == '__main__':
    if sys.argv[1] in ('preview', 'title'):
        preview(int(sys.argv[2]), sys.argv[1] == 'title')
        sys.exit(0)
    db = open_history()
    if sys.argv[1] == 'store':
        store(sys.argv[2])
    elif sys.argv[1] == 'ui':
        ui()
