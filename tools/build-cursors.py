#!/usr/bin/env python3
"""Build the ModernXP cursor theme from its SVG sources.

Renders every nominal size a desktop may ask for (24-96, so the cursor is
never tiny on HiDPI screens) and optionally lightens the drop shadow.
Nominal size N gets an N*4/3 px canvas, keeping XP's arrow proportions.

usage: build-cursors.py SRC OUT [--shadow-scale 0.5]
  SRC  the upstream theme's src/ folder (config/, svg/, cursorList)
  OUT  build folder; the theme ends up in OUT/cursors and OUT/index.theme
"""
import argparse
import os
import re
import shutil
import subprocess

import cairo
import gi

gi.require_version('Rsvg', '2.0')
from gi.repository import Rsvg  # noqa: E402

NOMINAL = [24, 32, 36, 48, 64, 72, 96]


def lighten_shadows(svg_text, factor):
    """Scale the opacity of every blurred (filtered) element: the drop shadows."""
    def fix_style(m):
        style = re.sub(r'(^|;)opacity:([0-9.]+)',
                       lambda o: '%sopacity:%g' % (o.group(1), round(float(o.group(2)) * factor, 3)),
                       m.group(1))
        return 'style="%s"' % style

    def fix_tag(m):
        return re.sub(r'style="([^"]*)"', fix_style, m.group(0), count=1)

    return re.sub(r'<\w+\b[^>]*?filter:url\(#[^)]*\)[^>]*>', fix_tag, svg_text, flags=re.S)


def render(svg_path, px, dest):
    handle = Rsvg.Handle.new_from_file(svg_path)
    surface = cairo.ImageSurface(cairo.FORMAT_ARGB32, px, px)
    rect = Rsvg.Rectangle()
    rect.x = rect.y = 0
    rect.width = rect.height = px
    handle.render_document(cairo.Context(surface), rect)
    surface.write_to_png(dest)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('src')
    ap.add_argument('out')
    ap.add_argument('--shadow-scale', type=float, default=1.0)
    args = ap.parse_args()
    src, out = os.path.abspath(args.src), os.path.abspath(args.out)

    svg_dir = os.path.join(out, 'svg')
    png_dir = os.path.join(out, 'png')
    cur_dir = os.path.join(out, 'cursors')
    for d in (svg_dir, png_dir, cur_dir):
        os.makedirs(d, exist_ok=True)
    for f in os.listdir(os.path.join(src, 'svg')):
        if f.endswith('.svg'):
            with open(os.path.join(src, 'svg', f)) as fh:
                text = fh.read()
            if args.shadow_scale != 1.0:
                text = lighten_shadows(text, args.shadow_scale)
            with open(os.path.join(svg_dir, f), 'w') as fh:
                fh.write(text)

    missing = []
    for cfg in sorted(os.listdir(os.path.join(src, 'config'))):
        if not cfg.endswith('.cursor'):
            continue
        name = cfg[:-len('.cursor')]
        with open(os.path.join(src, 'config', cfg)) as fh:
            lines = [line.split() for line in fh if line.strip()]
        ref = [line for line in lines if line[0] == '32'] or \
              [line for line in lines if line[0] == min(x[0] for x in lines)]
        out_lines = []
        try:
            for n in NOMINAL:
                px = round(n * 4 / 3)
                for line in ref:
                    base, hx, hy = int(line[0]), int(line[1]), int(line[2])
                    stem = os.path.splitext(os.path.basename(line[3]))[0]
                    svg = os.path.join(svg_dir, stem + '.svg')
                    if not os.path.exists(svg):
                        raise FileNotFoundError(svg)
                    dest = os.path.join(png_dir, f'{stem}-{px}.png')
                    if not os.path.exists(dest):
                        render(svg, px, dest)
                    k = px / base
                    entry = f'{n} {round(hx * k)} {round(hy * k)} {dest}'
                    if len(line) > 4:
                        entry += ' ' + line[4]   # animation frame delay
                    out_lines.append(entry)
        except FileNotFoundError:
            missing.append(name)
            continue
        cfg_out = os.path.join(out, name + '.cfg')
        with open(cfg_out, 'w') as fh:
            fh.write('\n'.join(out_lines) + '\n')
        subprocess.run(['xcursorgen', cfg_out, os.path.join(cur_dir, name)], check=True)

    # Cursors without artwork fall back to the arrow
    for name in missing:
        if os.path.exists(os.path.join(cur_dir, 'default')):
            os.symlink('default', os.path.join(cur_dir, name))
    # Aliases (other names apps ask for)
    with open(os.path.join(src, 'cursorList')) as fh:
        for line in fh:
            parts = line.split()
            if len(parts) != 2:
                continue
            alias, target = parts
            a = os.path.join(cur_dir, alias)
            if not os.path.lexists(a) and os.path.lexists(os.path.join(cur_dir, target)):
                os.symlink(target, a)
    with open(os.path.join(out, 'index.theme'), 'w') as fh:
        fh.write('[Icon Theme]\nName=ModernXP\nComment=Windows XP style cursors\n')
    shutil.rmtree(svg_dir)
    print(f'built {len(os.listdir(cur_dir))} cursors' +
          (f' ({len(missing)} use the arrow: {", ".join(missing)})' if missing else ''))


if __name__ == '__main__':
    main()
