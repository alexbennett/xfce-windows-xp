#!/usr/bin/env python3
"""Give built-in system tools and tray status icons XP artwork.

Adds symlinks to the Windows-XP icon theme so names that would otherwise
fall back to GNOME/Ubuntu/XFCE artwork use the matching XP icon instead, plus
pixel-doubled 32px copies of 16px-only status icons so every tray icon draws
at the same size on HiDPI screens (the tray shrinks big icons but never
enlarges small ones). Third-party apps keep their own icons, as on XP.

usage: icon-overrides.py [THEME_DIR] [--remove]   (default: ~/.icons/Windows-XP)
Safe to re-run; --remove takes out everything it added.
"""
import os
import sys

_args = [a for a in sys.argv[1:] if not a.startswith('--')]
THEME = os.path.abspath(_args[0]) if _args else os.path.expanduser('~/.icons/Windows-XP')
MARK = '.xp-overrides'  # list of files this script created

# icon name the system asks for  ->  XP icon already in the theme
APPS = {
    # XFCE settings and tools
    'org.xfce.settings.manager': 'gnome-control-center',
    'xfce4-settings-manager': 'gnome-control-center',
    'org.xfce.panel': 'gnome-panel',
    'org.xfce.panel.showdesktop': 'user-desktop',   # Quick Launch "Show Desktop"
    'org.xfce.xfdesktop': 'gnome-settings-background',
    'org.xfce.settings.display': 'preferences-desktop-display',
    'org.xfce.settings.keyboard': 'preferences-desktop-keyboard',
    'org.xfce.settings.mouse': 'preferences-desktop-mouse',
    'org.xfce.session': 'session-properties',
    'org.xfce.settings.appearance': 'preferences-desktop-theme',
    'org.xfce.xfwm4': 'preferences-system-windows',
    'org.xfce.xfwm4-tweaks': 'preferences-system-windows',
    'org.xfce.workspaces': 'cs-workspaces',
    'org.xfce.settings.accessibility': 'preferences-desktop-accessibility',
    'org.xfce.appfinder': 'system-search',
    'org.xfce.settings.color': 'cs-color',
    'org.xfce.filemanager': 'system-file-manager',
    'org.xfce.thunar': 'system-file-manager',
    'caja': 'system-file-manager',
    'org.xfce.mailreader': 'internet-mail',
    'org.xfce.settings.default-applications': 'gnome-settings-default-applications',
    'org.xfce.notification': 'indicator-messages',
    'org.xfce.powermanager': 'gnome-power-manager',
    'xfsm-logout': 'system-log-out',
    'org.xfce.settings.editor': 'gconf-editor',
    'org.xfce.terminalemulator': 'utilities-terminal',
    'org.xfce.webbrowser': 'web-browser',
    'org.xfce.volman': 'drive-removable-media',
    # GNOME / Ubuntu utilities
    'org.gnome.Calculator': 'accessories-calculator',
    'org.gnome.Calendar': 'date',
    'org.gnome.Characters': 'accessories-character-map',
    'org.gnome.DejaDup': 'deja-dup',
    'org.gnome.DiskUtility': 'palimpsest',
    'org.gnome.Evince': 'evince',
    'atril': 'evince',
    'org.gnome.FileRoller': 'file-roller',
    'engrampa': 'file-roller',
    'org.gnome.Logs': 'logviewer',
    'org.gnome.Rhythmbox3': 'rhythmbox',
    'org.gnome.Shotwell': 'f-spot',
    'org.gnome.Snapshot': 'camera-web',
    'org.gnome.Software': 'system-software-install',
    'org.gnome.SystemMonitor': 'utilities-system-monitor',
    'htop': 'utilities-system-monitor',
    'nvtop': 'utilities-system-monitor',
    'org.gnome.TextEditor': 'accessories-text-editor',
    'org.gnome.Totem': 'totem',
    'org.gnome.baobab': 'baobab',
    'org.gnome.clocks': 'clock',
    'org.gnome.eog': 'eog',
    'org.gnome.seahorse.Application': 'seahorse',
    'org.gnome.SimpleScan': 'scanner',
    'mini.xterm': 'utilities-terminal',
    'ibus-setup': 'preferences-desktop-keyboard',
    'display': 'preferences-desktop-display',
    'preferences-desktop-locale': 'config-language',
    # tray: update notifier / livepatch -> XP Windows Update globe
    'software-update-available': 'update-manager',
    'software-update-urgent': 'update-manager',
    'update-notifier': 'update-manager',
    'livepatch': 'update-manager',
}

# Battery: xfce4-power-manager asks for battery-level-NN[-charging]-symbolic.
# Point every level at XP's own 16px battery (grey cell, blue charge).
def xp_battery(level):
    return 'gpm-battery-%03d' % min(100, (level // 20) * 20)

BATTERY = {}
for lvl in range(0, 101, 10):
    for suffix in ('', '-charging'):
        for sym in ('', '-symbolic'):
            BATTERY['battery-level-%d%s%s' % (lvl, suffix, sym)] = xp_battery(lvl)
for sym in ('', '-symbolic'):
    BATTERY['battery-level-100-charged' + sym] = 'gpm-battery-100'
    BATTERY['battery-full-charged' + sym] = 'gpm-battery-100'
    BATTERY['battery-full-charging' + sym] = 'gpm-battery-100'
    BATTERY['battery-good-charging' + sym] = 'gpm-battery-080'
    BATTERY['battery-low-charging' + sym] = 'gpm-battery-020'
    BATTERY['battery-caution-charging' + sym] = 'gpm-battery-000'
    BATTERY['battery-empty-charging' + sym] = 'gpm-battery-000'
    BATTERY['battery-missing' + sym] = 'gpm-battery-000'


# Tray buttons the taskbar adds itself: icon name -> XP artwork to crop
TRAY_CROPS = {
    'xp-luna-screenshot': '128x128/apps/applets-screenshooter.png',
}


def theme_dirs():
    for size in sorted(os.listdir(THEME)):
        sdir = os.path.join(THEME, size)
        if not os.path.isdir(sdir) or 'x' not in size:
            continue
        for ctx in sorted(os.listdir(sdir)):
            d = os.path.join(sdir, ctx)
            if os.path.isdir(d):
                yield size, ctx, d


def created_list():
    p = os.path.join(THEME, MARK)
    return [l.strip() for l in open(p)] if os.path.exists(p) else []


def remove():
    for rel in created_list():
        p = os.path.join(THEME, rel)
        if os.path.lexists(p):
            os.remove(p)
    if os.path.exists(os.path.join(THEME, MARK)):
        os.remove(os.path.join(THEME, MARK))


def add_index_dir(rel, size):
    """Make sure index.theme lists a directory we write into."""
    idx = os.path.join(THEME, 'index.theme')
    s = open(idx).read()
    if '[%s]' % rel in s:
        return
    lines = s.splitlines()
    for i, l in enumerate(lines):
        if l.startswith('Directories='):
            lines[i] = l.rstrip(',') + ',' + rel
    lines += ['', '[%s]' % rel, 'Size=%d' % size, 'Context=Status', 'Type=Fixed']
    open(idx, 'w').write('\n'.join(lines) + '\n')


def main():
    if '--remove' in sys.argv:
        remove()
        print('XP icon overrides removed')
        return
    remove()
    made = []
    # 1. App/tool icons: link every size the XP source exists in.
    for name, src in APPS.items():
        hit = False
        for size, ctx, d in theme_dirs():
            s = os.path.join(d, src + '.png')
            dst = os.path.join(d, name + '.png')
            if os.path.exists(s) and not os.path.lexists(dst):
                os.symlink(src + '.png', dst)
                made.append(os.path.relpath(dst, THEME))
                hit = True
        if not hit and not any(os.path.exists(os.path.join(d, name + '.png')) for _, _, d in theme_dirs()):
            print('  no XP source for', name, '->', src)
    # 2. Battery: 16px links plus pixel-doubled 32px copies, so the HiDPI
    #    tray shows sharp XP pixel art instead of a blurry upscale.
    from PIL import Image
    d16 = os.path.join(THEME, '16x16', 'status')
    d32 = os.path.join(THEME, '32x32', 'status')
    os.makedirs(d32, exist_ok=True)
    add_index_dir('32x32/status', 32)
    for name, src in BATTERY.items():
        s = os.path.join(d16, src + '.png')
        if not os.path.exists(s):
            print('  missing', s)
            continue
        dst = os.path.join(d16, name + '.png')
        if not os.path.lexists(dst):
            os.symlink(src + '.png', dst)
            made.append(os.path.relpath(dst, THEME))
        big = os.path.join(d32, src + '.png')
        if not os.path.exists(big):
            Image.open(s).convert('RGBA').resize((32, 32), Image.NEAREST).save(big)
            made.append(os.path.relpath(big, THEME))
        dst = os.path.join(d32, name + '.png')
        if not os.path.lexists(dst):
            os.symlink(src + '.png', dst)
            made.append(os.path.relpath(dst, THEME))
    # 3. Every other 16px-only status icon (network, volume, printer status...):
    #    a pixel-doubled 32px copy. The tray shrinks big icons to fit but never
    #    enlarges small ones, so a 16px-only icon drew at half the size of the rest.
    for f in sorted(os.listdir(d16)):
        if not f.endswith('.png'):
            continue
        dst = os.path.join(d32, f)
        if os.path.lexists(dst):
            continue
        src = os.path.join(d16, f)
        if os.path.islink(src):
            continue  # links are handled below, once their targets exist
        try:
            Image.open(src).convert('RGBA').resize((32, 32), Image.NEAREST).save(dst)
        except Exception as e:
            print('  skipped', f, e)
            continue
        made.append(os.path.relpath(dst, THEME))
    for f in sorted(os.listdir(d16)):
        src = os.path.join(d16, f)
        dst = os.path.join(d32, f)
        if os.path.islink(src) and not os.path.lexists(dst):
            target = os.readlink(src)
            if os.path.exists(os.path.join(d32, target)):
                os.symlink(target, dst)
                made.append(os.path.relpath(dst, THEME))
    # 4. Tray-sized icons cropped to the artwork, so a 128px XP icon with a wide
    #    transparent border (like the camera) fills its slot like the others.
    for name, src_rel in TRAY_CROPS.items():
        src = os.path.join(THEME, src_rel)
        if not os.path.exists(src):
            print('  missing', src)
            continue
        im = Image.open(src).convert('RGBA')
        im = im.crop(im.getbbox())
        side = max(im.size)
        square = Image.new('RGBA', (side, side), (0, 0, 0, 0))
        square.paste(im, ((side - im.width) // 2, (side - im.height) // 2))
        for size in (16, 32):
            d = os.path.join(THEME, '%dx%d' % (size, size), 'apps')
            os.makedirs(d, exist_ok=True)
            dst = os.path.join(d, name + '.png')
            if not os.path.lexists(dst):
                square.resize((size, size), Image.LANCZOS).save(dst)
                made.append(os.path.relpath(dst, THEME))
    open(os.path.join(THEME, MARK), 'w').write('\n'.join(made) + '\n')
    # Theme has no icon cache, so GTK picks the new files up from mtimes;
    # touch the theme dir to be sure running apps rescan it.
    os.utime(THEME)
    print('XP icon overrides added:', len(made), 'files')


main()
