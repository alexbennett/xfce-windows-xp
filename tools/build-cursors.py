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
import struct
import subprocess

import cairo
import gi

gi.require_version('Rsvg', '2.0')
from gi.repository import Rsvg  # noqa: E402

NOMINAL = [24, 32, 36, 48, 64, 72, 96]

# Built cursors replaced by a link to another one (upstream art is wrong)
REPLACE = {'col-resize': 'size_hor', 'row-resize': 'size_ver'}

# Upstream aliases overridden after the fact: name -> better targets, best first
PREFER = {'grabbing': ['openhand'], 'closedhand': ['openhand']}  # no closed hand in this theme

# Standard names apps ask for (CSS, freedesktop, X11) -> existing cursors to
# fall back to, best first. Only used when the theme lacks the name.
FALLBACKS = {
    'ew-resize': ['size_hor'], 'ns-resize': ['size_ver'],
    'nesw-resize': ['size_bdiag'], 'nwse-resize': ['size_fdiag'],
    'e-resize': ['right_side', 'size_hor'], 'w-resize': ['left_side', 'size_hor'],
    'n-resize': ['top_side', 'size_ver'], 's-resize': ['bottom_side', 'size_ver'],
    'ne-resize': ['top_right_corner', 'size_bdiag'], 'sw-resize': ['bottom_left_corner', 'size_bdiag'],
    'nw-resize': ['top_left_corner', 'size_fdiag'], 'se-resize': ['bottom_right_corner', 'size_fdiag'],
    'sb_h_double_arrow': ['size_hor'], 'sb_v_double_arrow': ['size_ver'],
    'h_double_arrow': ['size_hor'], 'v_double_arrow': ['size_ver'],
    'split_h': ['col-resize'], 'split_v': ['row-resize'],
    'left_ptr': ['default'], 'arrow': ['default'], 'top_left_arrow': ['default'],
    'pointer': ['hand2', 'hand1'], 'hand1': ['pointer'], 'hand2': ['pointer'],
    'text': ['xterm'], 'xterm': ['text'], 'ibeam': ['text'],
    'wait': ['watch'], 'watch': ['wait'], 'progress': ['left_ptr_watch', 'wait'],
    'left_ptr_watch': ['progress'], 'help': ['question_arrow'], 'question_arrow': ['help'],
    'move': ['fleur', 'dnd-move'], 'fleur': ['all-scroll', 'move'], 'all-scroll': ['fleur'],
    'grab': ['openhand', 'pointer'], 'openhand': ['grab'],
    'grabbing': ['closedhand', 'grab', 'openhand', 'fleur'], 'closedhand': ['grabbing'],
    'not-allowed': ['crossed_circle', 'no-drop'], 'no-drop': ['not-allowed'],
    'crosshair': ['cross'], 'cross': ['crosshair'], 'cell': ['crosshair'],
    'copy': ['dnd-copy'], 'alias': ['dnd-link'], 'context-menu': ['default'],
    'vertical-text': ['text'], 'zoom-in': ['zoom'], 'zoom-out': ['zoom'],
    'dnd-none': ['default'], 'dnd-move': ['move'], 'dnd-copy': ['copy'], 'dnd-link': ['alias'],
    'center_ptr': ['default'], 'pencil': ['handwriting'], 'X_cursor': ['x-cursor', 'not-allowed'],
}
STANDARD = ['default', 'pointer', 'text', 'wait', 'progress', 'help', 'crosshair', 'move',
            'not-allowed', 'grab', 'grabbing', 'all-scroll', 'col-resize', 'row-resize',
            'ew-resize', 'ns-resize', 'nesw-resize', 'nwse-resize', 'e-resize', 'w-resize',
            'n-resize', 's-resize', 'ne-resize', 'nw-resize', 'se-resize', 'sw-resize',
            'left_ptr', 'xterm', 'watch', 'left_ptr_watch', 'hand2', 'sb_h_double_arrow',
            'sb_v_double_arrow', 'split_h', 'split_v', 'context-menu', 'copy', 'alias', 'cell',
            'no-drop', 'vertical-text', 'zoom-in', 'zoom-out', 'dnd-none', 'dnd-move']
# Cursors whose arrows must run left-right (wide) or up-down (tall)
HORIZONTAL = ['col-resize', 'ew-resize', 'e-resize', 'w-resize', 'sb_h_double_arrow',
              'h_double_arrow', 'split_h', 'size_hor', 'left_side', 'right_side']
VERTICAL = ['row-resize', 'ns-resize', 'n-resize', 's-resize', 'sb_v_double_arrow',
            'v_double_arrow', 'split_v', 'size_ver', 'top_side', 'bottom_side']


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
    shutil.rmtree(cur_dir, ignore_errors=True)   # no stale links from an older build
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

    # Upstream drew col-resize and row-resize swapped (col-resize points up and
    # down); point them at the plain left-right / up-down arrows instead
    for name, target in REPLACE.items():
        p = os.path.join(cur_dir, name)
        if os.path.lexists(os.path.join(cur_dir, target)):
            if os.path.lexists(p):
                os.remove(p)
            os.symlink(target, p)
    # Cursors without artwork fall back to the arrow
    for name in missing:
        if os.path.exists(os.path.join(cur_dir, 'default')) and not os.path.lexists(os.path.join(cur_dir, name)):
            os.symlink('default', os.path.join(cur_dir, name))
    # Aliases: upstream's list, then the standard names apps ask for. Repeat
    # until nothing changes, so aliases of aliases resolve too.
    aliases = []
    with open(os.path.join(src, 'cursorList')) as fh:
        aliases += [tuple(line.split()) for line in fh if len(line.split()) == 2]
    aliases += [(name, t) for name, targets in FALLBACKS.items() for t in targets]
    changed = True
    while changed:
        changed = False
        for alias, target in aliases:
            a = os.path.join(cur_dir, alias)
            if not os.path.lexists(a) and os.path.exists(os.path.join(cur_dir, target)):
                os.symlink(target, a)
                changed = True
    # A few upstream aliases have a better match here
    for name, targets in PREFER.items():
        target = next((t for t in targets if os.path.exists(os.path.join(cur_dir, t))), None)
        p = os.path.join(cur_dir, name)
        if target and os.path.realpath(p) != os.path.realpath(os.path.join(cur_dir, target)):
            if os.path.lexists(p):
                os.remove(p)
            os.symlink(target, p)
    with open(os.path.join(out, 'index.theme'), 'w') as fh:
        fh.write('[Icon Theme]\nName=ModernXP\nComment=Windows XP style cursors\n')
    shutil.rmtree(svg_dir)
    print(f'built {len(os.listdir(cur_dir))} cursors' +
          (f' ({len(missing)} use the arrow: {", ".join(missing)})' if missing else ''))
    problems = check(cur_dir)
    for p in problems:
        print('  warning:', p)


def load_xcursor(path, want=32):
    """First image closest to `want` px from an Xcursor file, as (width, height, alpha bytes)."""
    with open(path, 'rb') as fh:
        data = fh.read()
    count = struct.unpack_from('<I', data, 12)[0]
    best = None
    for i in range(count):
        typ, size, pos = struct.unpack_from('<III', data, 16 + i * 12)
        if typ == 0xfffd0002 and (best is None or abs(size - want) < abs(best[0] - want)):
            best = (size, pos)
    w, h = struct.unpack_from('<II', data, best[1] + 16)
    px = data[best[1] + 36: best[1] + 36 + w * h * 4]
    return w, h, px[3::4]


def check(cur_dir):
    """Every standard name exists, and left-right / up-down cursors point the right way."""
    problems = [f'missing {n}' for n in sorted(STANDARD) if not os.path.exists(os.path.join(cur_dir, n))]
    for names, want in ((HORIZONTAL, 'wide'), (VERTICAL, 'tall')):
        for n in names:
            p = os.path.join(cur_dir, n)
            if not os.path.exists(p):
                continue
            w, h, alpha = load_xcursor(p)
            # artwork extent from solid pixels (shadows are faint)
            pts = [(i % w, i // w) for i, a in enumerate(alpha) if a > 200]
            if not pts:
                continue
            xs, ys = [x for x, _ in pts], [y for _, y in pts]
            got = 'wide' if max(xs) - min(xs) > max(ys) - min(ys) else 'tall'
            if got != want:
                problems.append(f'{n} is drawn {got}, should be {want}')
    return problems


if __name__ == '__main__':
    main()
