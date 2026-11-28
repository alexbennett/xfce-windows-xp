#!/usr/bin/env python3
"""Give an xfwm4 theme the window-menu button it lacks, so the app's icon shows.

xfwm4 draws the window's own icon (show_app_icon) on the window-menu button,
and a theme without menu-*.xpm images (Royale Dark) gets no icon at all. This
makes plain buttons from the title bar's own background (title-3), cut at the
height where xfwm4 places the buttons, so the icon sits on the title bar.
Themes that have the images are left alone.

usage: xfwm-menu-button.py XFWM4_DIR
"""
import os
import sys

import gi

gi.require_version('GdkPixbuf', '2.0')
from gi.repository import GdkPixbuf  # noqa: E402

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
write_xpm = __import__('xfwm-hidpi').write_xpm


def main():
    d = sys.argv[1]
    if os.path.exists(os.path.join(d, 'menu-active.xpm')):
        return
    button = GdkPixbuf.Pixbuf.new_from_file(os.path.join(d, 'hide-active.xpm'))
    bw, bh = button.get_width(), button.get_height()
    for state, title in (('active', 'active'), ('prelight', 'active'), ('pressed', 'active'),
                         ('inactive', 'inactive')):
        tile = GdkPixbuf.Pixbuf.new_from_file(os.path.join(d, f'title-3-{title}.xpm'))
        top = max(0, (tile.get_height() - bh + 1) // 2)   # xfwm4 centres buttons this way
        out = GdkPixbuf.Pixbuf.new(GdkPixbuf.Colorspace.RGB, True, 8, bw, bh)
        for x in range(0, bw, tile.get_width()):            # tile the title background across
            w = min(tile.get_width(), bw - x)
            tile.copy_area(0, top, w, bh, out, x, 0)
        write_xpm(out, os.path.join(d, f'menu-{state}.xpm'))


if __name__ == '__main__':
    main()
