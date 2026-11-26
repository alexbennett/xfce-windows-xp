# XP Luna for XFCE

Make an XFCE desktop look and feel like Windows XP's classic blue **Luna**
theme: the green Start button and an XP-style Start menu, blue taskbar with
rounded window buttons, the light-blue notification area, Luna title bars,
XP icons and cursors, and XP-style menus and dropdowns, all crisp on HiDPI
screens.

This repo holds only the glue: an installer, a Start menu, stylesheets and a
few build tools. The XP artwork comes from existing open-source projects and is
downloaded at install time, pinned to the versions this release was tested
with (see [Credits](#credits)).

> Not affiliated with or endorsed by Microsoft. Windows and Windows XP are
> trademarks of Microsoft Corporation.

## What you get

- **Taskbar**: green `start` button with the XP flag; one rounded blue button
  per window (minimized windows aren't dimmed, as on XP); a light-blue tray with
  XP's dark-and-light left edge, the volume, battery and clock (`5:24 PM`).
  App tray icons sit behind the arrow, like XP's "Hide inactive icons". A
  camera button in the tray takes a screenshot, and Print Screen (region),
  Alt+Print (window) and Shift+Print (full screen) work with whichever of
  xfce4-screenshooter, ksnip, Flameshot or GNOME Screenshot is installed.
- **Start menu** (`xp-start-menu`): blue header with your picture and name,
  pinned browser and file manager, your most-used apps, an **All Programs**
  cascade, My Documents / My Pictures / My Music / My Computer, Control Panel,
  Printers and Faxes, Help and Support, Search, Run..., and Log Off / Turn Off
  Computer. Opens from the Start button or the Windows key.
- **Windows**: Luna title bars with the app's icon at the left and XP's
  minimize / maximize / close buttons. On 2x screens the borders are
  pixel-doubled so they stay sharp.
- **Icons and cursors**: XP icon theme with XP artwork mapped onto XFCE and
  GNOME tools; every tray icon the same size; ModernXP cursors at every size
  (big enough on HiDPI) with a lighter drop shadow.
- **Menus and dropdowns** in GTK 3 apps: white menus with a grey border, drop-down
  lists that open straight down with a black outline, XP-style popover menus.
- **Desktop**: green-hills wallpaper, Home and Trash icons.

## Requirements

- XFCE 4.18 on X11 (tested on Ubuntu 24.04 with a 2x HiDPI laptop screen;
  1x screens should work but are less tested).
- Packages (Ubuntu/Debian):

  ```bash
  sudo apt install git curl x11-apps python3-gi python3-gi-cairo python3-pil gir1.2-gtk-3.0 gir1.2-rsvg-2.0 fonts-liberation xfce4-pulseaudio-plugin xfce4-power-manager-plugins
  ```

  The volume and battery plugins are optional; the taskbar leaves them out if
  they aren't installed.

## Install

Run it from inside your XFCE session:

```bash
git clone https://github.com/alexbennett/xfce-windows-xp.git
cd xfce-windows-xp
./install.sh
```

Then log out and back in once, so every app picks up the new cursor and theme.

Options:

| Option | Effect |
| --- | --- |
| `--scale 1` / `--scale 2` | Force normal or 2x HiDPI scaling. By default it's 2x when the main screen is 2560px wide or more. |
| `--no-apply` | Only install the files; don't change any XFCE settings. |

Re-running `./install.sh` is safe; it refreshes everything.

## Uninstall

```bash
./uninstall.sh
```

Before its first run, the installer saves the XFCE settings it's about to
change (and your `gtk.css` / GTK 4 theme files) to
`~/.local/share/xp-luna-xfce/backup`. The uninstaller puts those back and
removes only the files the installer created.

## What the installer changes

- **Files** (all in your home folder): `~/.themes/Windows XP Luna` (+ `-xhdpi`),
  `~/.icons/Windows-XP`, `~/.icons/ModernXP`, `~/.local/bin/xp-start-menu`,
  `~/.config/gtk-3.0/xp-luna.css` (loaded by one `@import` line added to
  `gtk.css`), links in `~/.config/gtk-4.0`, and the wallpaper in
  `~/.local/share/backgrounds/xp-luna-xfce`.
- **XFCE settings**: appearance (theme, icons, cursor, font, scaling), window
  manager (theme, title font, button layout, one workspace), desktop (wallpaper,
  icons), **the panel layout is replaced** with the single XP taskbar, the
  Windows key opens the Start menu, Win+E the file manager and Print Screen the
  screenshot tool, and the battery shows an icon without a percentage.
- **Qt apps** (ksnip, VLC, ...) on 2x screens: a marked block in `~/.xprofile`
  sets `QT_SCALE_FACTOR=2` in XFCE sessions from the next login, because XFCE's
  scaling only reaches GTK apps. Other lines in that file are left alone.
- **Optional app tweaks**, only if installed: Tilix uses the XP title bar
  instead of its own header bar; ibus doesn't put an "EN" icon in the tray.

## Customizing

- **Start menu**: create `~/.config/xp-start-menu/config.json`:

  ```json
  {
    "pinned": [["firefox.desktop", "Internet", "Mozilla Firefox"],
               ["thunar.desktop", "Files", "Thunar"]],
    "frequent": ["xfce4-terminal.desktop", "mousepad.desktop"],
    "max_frequent": 6,
    "places": ["~/Projects", ["~/Downloads/inbox", "Inbox"]]
  }
  ```

  - `pinned`: bold apps at the top left (desktop file, title, subtitle).
    Without it: your default browser and file manager.
  - `frequent`: apps that top up the most-used list, which otherwise learns
    from what you open.
  - `places`: folders pinned in the right column under My Computer, as a path
    or `[path, label]`.
- **Tray**: click the arrow to show hidden icons. To keep an app's icon visible,
  remove it from *Panel Preferences > Items > Status Tray Plugin > Hidden*.
- **Taskbar height**: *Panel Preferences > Display > Row size* (34 by default).

## Known limitations

- **Apps that draw their own title bars** (Chrome, Electron apps such as
  Slack, VS Code or Claude) don't get XP title bars. In Chrome, right-click an
  empty part of the tab strip and tick **Use system title bar and borders**. In
  VS Code, set `"window.titleBarStyle": "native"`.
- **App tray icons** that send their own picture (Slack, Synergy, ...) can't be
  restyled or resized by the theme; that's why app icons go behind the arrow.
- **The printer tray icon** draws itself at a fixed 22px and doesn't fit, so
  it's hidden behind the arrow too.
- **Old-style tray icons** (Evolution's reminders clock, the printer helper)
  are cropped on 2x screens by GTK; they're kept behind the arrow. The tray's
  arrow also stays to the right of the tray icons, where XFCE places it, rather
  than at the far left as on XP.
- **The network menu** may open with scroll arrows the first time after login;
  the network applet adds its entries after the menu is measured. It opens
  normally after that.
- **GTK 4 / libadwaita apps** only partly follow the theme.
- **Qt apps** are scaled but keep their own (non-XP) look.

## Credits

Downloaded by the installer, not included in this repo:

- GTK, window and panel theme: [B00merang-Project/Windows-XP](https://github.com/B00merang-Project/Windows-XP) (GPL-3.0)
- Icon theme: [B00merang-Artwork/Windows-XP](https://github.com/B00merang-Artwork/Windows-XP) (GPL-2.0)
- Cursors: [na0miluv/modernXP-cursor-theme](https://github.com/na0miluv/modernXP-cursor-theme) (GPL-3.0),
  rebuilt here at more sizes with a lighter shadow
- Wallpaper: ["A hill covered with green grass"](https://commons.wikimedia.org/wiki/File:A_hill_covered_with_green_grass.jpg)
  by arifovic Jelic Zora, via Wikimedia Commons ([CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0))

## License

The scripts, Start menu and stylesheets in this repo are under the Apache
License 2.0 (see [LICENSE](LICENSE)). The downloaded artwork keeps its own licenses above.
