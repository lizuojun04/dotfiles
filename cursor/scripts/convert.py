#!/usr/bin/env python3
"""Rebuild Xcursor themes from Windows CUR/ANI. Requires Pillow and xcursorgen."""
import argparse, io, re, struct, subprocess, tempfile, zipfile
from pathlib import Path
from PIL import Image

ROLES = {'pointer': ['left_ptr', 'default', 'arrow', 'top_left_arrow'], 'help': ['question_arrow', 'help', 'left_ptr_help'], 'work': ['left_ptr_watch', 'progress', 'half-busy', '08e8e1c95fe2fc01f976f1e063a24ccd'], 'busy': ['watch', 'wait'], 'cross': ['crosshair', 'cross', 'tcross', 'cell'], 'text': ['xterm', 'text', 'vertical-text'], 'unavailiable': ['crossed_circle', 'not-allowed', 'forbidden', 'no-drop', '03b6e0fcb3499374a867c041f52298f0'], 'vert': ['sb_v_double_arrow', 'ns-resize', 'n-resize', 's-resize', 'top_side', 'bottom_side', 'v_double_arrow', '00008160000006810000408080010102'], 'horz': ['sb_h_double_arrow', 'ew-resize', 'e-resize', 'w-resize', 'left_side', 'right_side', 'h_double_arrow', '028006030e0e7ebffc7f7070c0600140'], 'dgn1': ['bd_double_arrow', 'nwse-resize', 'nw-resize', 'se-resize', 'top_left_corner', 'bottom_right_corner', 'c7088f0f3e6c8088236ef8e1e3e70000'], 'dgn2': ['fd_double_arrow', 'nesw-resize', 'ne-resize', 'sw-resize', 'top_right_corner', 'bottom_left_corner', 'fcf1c3c7cd4491d801f1e1c78f100000'], 'move': ['fleur', 'move', 'all-scroll', 'size_all', '4498f0e0c1937ffe01fd06f973665830'], 'alternate': ['up_arrow', 'center_ptr'], 'link': ['hand2', 'pointer', 'hand1', 'pointing_hand', 'grab', 'grabbing', 'openhand', 'closedhand', '9d800788f1b08800ae810202380a0822', 'e29285e634086352946a0e7090d73106'], 'hand': ['pencil']}

def chunks(data, offset=0):
    while offset + 8 <= len(data):
        tag, length = struct.unpack_from('<4sI', data, offset)
        assert offset + 8 + length <= len(data)
        yield tag, data[offset+8:offset+8+length]
        offset += 8 + length + length % 2

def frames(data):
    if data[:4] != b'RIFF':
        return [(data, 0)]
    assert data[8:12] == b'ACON'
    parts = dict(chunks(data, 12))
    header = struct.unpack('<9I', parts[b'anih'])
    icons = [blob for tag, blob in chunks(parts[b'LIST'], 4) if tag == b'icon']
    steps = header[2]
    sequence = struct.unpack('<'+'I'*steps, parts[b'seq ']) if b'seq ' in parts else list(range(steps))
    rates = struct.unpack('<'+'I'*steps, parts[b'rate']) if b'rate' in parts else [header[7]]*steps
    assert len(icons) == header[1]
    return [(icons[index], max(1, round(rate*1000/60))) for index, rate in zip(sequence, rates)]

def convert(folder, output, name, assets):
    config = (folder/'AutoSetup.inf').read_bytes().decode('gbk')
    mapping = {k.lower():v for k,v in re.findall(r'^\s*(\w+)\s*=\s*"([^"]+)"', config, re.M)}
    theme=output/name; cursors=theme/'cursors'; cursors.mkdir(parents=True,exist_ok=True)
    for role, aliases in ROLES.items():
        data=(folder/mapping[role]).read_bytes()
        animation=frames(data); lines=[]
        for size in [24,32,48,64,96]:
            for index,(blob,delay) in enumerate(animation):
                _,kind,count=struct.unpack_from('<HHH',blob)
                assert kind==2 and count==1, 'Expected one CUR image per frame'
                _,_,_,_,hx,hy,_,_=struct.unpack_from('<BBBBHHII',blob,6)
                im=Image.open(io.BytesIO(blob)).convert('RGBA'); w,h=im.size
                png=assets/f'{name}-{role}-{size}-{index}.png'
                im.resize((size,size),Image.Resampling.LANCZOS).save(png)
                lines.append(f'{size} {min(size-1,round(hx*size/w))} {min(size-1,round(hy*size/h))} {png} {delay}\n')
        cfg=assets/f'{name}-{role}.conf';cfg.write_text(''.join(lines))
        subprocess.run(['xcursorgen',str(cfg),str(cursors/aliases[0])],check=True)
        for alias in aliases[1:]:
            p=cursors/alias
            if p.is_symlink():p.unlink()
            p.symlink_to(aliases[0])
        if len(animation)>1:print(name,role,len(animation),'frames',animation[0][1],'ms/frame')
    (theme/'index.theme').write_text(f'[Icon Theme]\nName={name}\nComment=Converted from user-provided Windows cursor artwork\nInherits=Adwaita\n')

if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--theme', choices=['LittleKnight', 'LittleKnight-Bordered', 'LittleKnight-pro-A', 'LittleKnight-pro-B', 'SongOfSilk', 'SongOfSilk-origin'], help='Only rebuild this theme')
    selected_theme = parser.parse_args().theme
    root=Path(__file__).resolve().parents[1]
    with tempfile.TemporaryDirectory(prefix='cursor-convert-') as tmp:
        work=Path(tmp)
        for archive in ['hollow_knight-cursor.zip','song_of_silk-cursor.zip','song_of_silk_origin-cursor.zip','hollow_knight_pro-cursor.zip']:
            if selected_theme in ('LittleKnight-pro-A', 'LittleKnight-pro-B') and archive != 'hollow_knight_pro-cursor.zip':
                continue
            if selected_theme == 'SongOfSilk' and archive != 'song_of_silk-cursor.zip':
                continue
            if selected_theme == 'SongOfSilk-origin' and archive != 'song_of_silk_origin-cursor.zip':
                continue
            if selected_theme in ('LittleKnight', 'LittleKnight-Bordered') and archive != 'hollow_knight-cursor.zip':
                continue
            extracted=work/archive;extracted.mkdir()
            with zipfile.ZipFile(root/'source'/archive) as z:
                for info in z.infolist():
                    name=info.filename
                    try:name=name.encode('cp437').decode('gbk')
                    except UnicodeError:pass
                    p=extracted/name
                    assert p.resolve().is_relative_to(extracted)
                    if info.is_dir():p.mkdir(parents=True,exist_ok=True)
                    else:p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(z.read(info))
            for inf in extracted.rglob('AutoSetup.inf'):
                if archive == 'hollow_knight_pro-cursor.zip':
                    variant = 'A' if 'A版' in inf.parent.name else 'B' if 'B版' in inf.parent.name else None
                    if variant is None:
                        continue
                    name = f'LittleKnight-pro-{variant}'
                else:
                    name=('SongOfSilk-origin' if archive == 'song_of_silk_origin-cursor.zip' else 'SongOfSilk') if archive.startswith('song') else ('LittleKnight-Bordered' if '有边框' in inf.parent.name else 'LittleKnight')
                if selected_theme and name != selected_theme:
                    continue
                convert(inf.parent,root/'themes',name,work)
                print(name,'complete')
