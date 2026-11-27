#!/usr/bin/env python3
"""Crop the empty rows off the theme's taskbar button images.

The Luna window-button images (normal, hover, active, active-hover) have 3
transparent rows at the top and 2 at the bottom. Stretched over a button,
that pushes the visible frame down, so an icon centred in the button sits
high in the frame. The cropped copies (xp-task-*.png) fill the button exactly.

usage: crop-task-buttons.py THEME_CINNAMON_DIR
"""
import os
import sys

from PIL import Image

NAMES = ('normal', 'hover', 'active', 'active-hover')


def main():
    d = sys.argv[1]
    for name in NAMES:
        src = os.path.join(d, name + '.png')
        if not os.path.exists(src):
            print('  missing', src)
            continue
        im = Image.open(src).convert('RGBA')
        box = im.split()[3].getbbox()   # opaque area
        if box:
            im = im.crop((0, box[1], im.width, box[3]))   # rows only; keep full width
        im.save(os.path.join(d, 'xp-task-%s.png' % name))


if __name__ == '__main__':
    main()
