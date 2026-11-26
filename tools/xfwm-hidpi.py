#!/usr/bin/env python3
"""Make a 2x (HiDPI) copy of an xfwm4 theme.

Every PNG/XPM asset is pixel-doubled (so XP's pixel art stays crisp instead of
blurry) and the pixel offsets in themerc are doubled to match.

usage: xfwm-hidpi.py SRC_XFWM4_DIR DST_XFWM4_DIR
"""
import os
import re
import sys

import gi

gi.require_version('GdkPixbuf', '2.0')
from gi.repository import GdkPixbuf  # noqa: E402

CHARS = [chr(c) for c in range(35, 127) if chr(c) not in '"\\']
DOUBLED = ('button_offset', 'button_spacing', 'maximized_offset', 'title_horizontal_offset',
           'title_vertical_offset_active', 'title_vertical_offset_inactive',
           'shadow_delta_height', 'shadow_delta_width', 'shadow_delta_x', 'shadow_delta_y')


def write_xpm(pb, path):
    """xfwm4 prefers XPM for some parts; write one from a pixbuf (1-bit alpha)."""
    w, h, n, rs = pb.get_width(), pb.get_height(), pb.get_n_channels(), pb.get_rowstride()
    px = pb.get_pixels()
    colors, rows = {}, []
    for y in range(h):
        row = []
        for x in range(w):
            o = y * rs + x * n
            a = px[o + 3] if n == 4 else 255
            key = None if a < 128 else '#%02X%02X%02X' % (px[o], px[o + 1], px[o + 2])
            colors.setdefault(key, None)
            row.append(key)
        rows.append(row)
    keys = list(colors)
    cpp = 1 if len(keys) <= len(CHARS) else 2

    def code(i):
        return CHARS[i] if cpp == 1 else CHARS[i // len(CHARS)] + CHARS[i % len(CHARS)]

    cmap = {k: code(i) for i, k in enumerate(keys)}
    name = re.sub(r'\W', '_', os.path.basename(path)[:-4])
    lines = [f'"{w} {h} {len(keys)} {cpp}",'] + [f'"{cmap[k]}\tc {k or "None"}",' for k in keys]
    lines += ['"' + ''.join(cmap[k] for k in r) + '",' for r in rows]
    lines[-1] = lines[-1][:-1]
    with open(path, 'w') as f:
        f.write(f'/* XPM */\nstatic char * {name}_xpm[] = {{\n' + '\n'.join(lines) + '};\n')


def main():
    src, dst = sys.argv[1], sys.argv[2]
    os.makedirs(dst, exist_ok=True)
    for f in sorted(os.listdir(src)):
        if not f.endswith(('.xpm', '.png')):
            continue
        pb = GdkPixbuf.Pixbuf.new_from_file(os.path.join(src, f))
        if not pb.get_has_alpha():
            pb = pb.add_alpha(False, 0, 0, 0)
        big = pb.scale_simple(pb.get_width() * 2, pb.get_height() * 2, GdkPixbuf.InterpType.NEAREST)
        stem = f[:-4]
        big.savev(os.path.join(dst, stem + '.png'), 'png', [], [])
        if f.endswith('.xpm'):
            write_xpm(big, os.path.join(dst, stem + '.xpm'))
    with open(os.path.join(src, 'themerc')) as f:
        rc = f.read()
    pattern = r'^(%s)=(-?\d+)' % '|'.join(DOUBLED)
    rc = re.sub(pattern, lambda m: f'{m.group(1)}={int(m.group(2)) * 2}', rc, flags=re.M)
    with open(os.path.join(dst, 'themerc'), 'w') as f:
        f.write(rc)


if __name__ == '__main__':
    main()
