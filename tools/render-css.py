#!/usr/bin/env python3
"""Fill in the stylesheet template for one colour variant (Luna, Royale Noir).

usage: render-css.py TEMPLATE VARIANT.conf HOME          (writes to stdout)
       render-css.py --get KEY VARIANT.conf              (prints one value)

Placeholders in the template:
  @HOME@             the home folder
  @THEME_DIR@        the variant's GTK theme folder (~/.themes/<theme>)
  @TASKBAR_GRADIENT@ / @TRAY_GRADIENT@
                     a top-to-bottom gradient with one flat band per row
  @TASKBAR_COLOR@ / @TRAY_COLOR@ / @TRAY_EDGE_DARK@ / @TRAY_EDGE_LIGHT@
                     single colours from the variant file
"""
import sys


def read_variant(path):
    """'key: value' lines; a key with no value continues on indented lines.
    Comments start with # at the start of a line (indented #... are colours)."""
    values, key = {}, None
    for line in open(path, encoding='utf-8'):
        if not line.strip() or line.startswith('#'):
            continue
        if line[0].isspace() and key:
            values[key] = (values[key] + ' ' + line.strip()).strip()
            continue
        key, _, value = line.partition(':')
        key = key.strip()
        values[key] = value.strip()
    return values


def gradient(rows):
    """One flat band per row: XP's taskbar is a stack of 1px lines."""
    n = len(rows)
    stops = []
    for i, colour in enumerate(rows):
        stops.append(f'{colour} {100 * i / n:.2f}%, {colour} {100 * (i + 1) / n:.2f}%')
    lines = [', '.join(stops[k:k + 3]) for k in range(0, n, 3)]
    return 'linear-gradient(to bottom,\n      ' + ',\n      '.join(lines) + ')'


def main():
    if sys.argv[1] == '--get':
        print(read_variant(sys.argv[3])[sys.argv[2]])
        return
    template, variant_file, home = sys.argv[1:4]
    v = read_variant(variant_file)
    css = open(template, encoding='utf-8').read()
    for placeholder, value in [
        ('@THEME_DIR@', f'{home}/.themes/{v["theme"]}'),
        ('@HOME@', home),
        ('@TASKBAR_GRADIENT@', gradient(v['taskbar-rows'].split())),
        ('@TRAY_GRADIENT@', gradient(v['tray-rows'].split())),
        ('@TASKBAR_COLOR@', v['taskbar-color']),
        ('@TRAY_COLOR@', v['tray-color']),
        ('@TRAY_EDGE_DARK@', v['tray-edge-dark']),
        ('@TRAY_EDGE_LIGHT@', v['tray-edge-light']),
    ]:
        css = css.replace(placeholder, value)
    sys.stdout.write(css)


if __name__ == '__main__':
    main()
