# XP Luna for XFCE

Make an XFCE desktop look and feel like Windows XP's classic blue **Luna**
theme: the green Start button and XP Start menu, the blue taskbar and
light-blue tray, Luna title bars, XP icons and cursors, and XP-style menus.
Sharp on both normal and HiDPI screens.

![Start menu open over a file manager window, with the XP taskbar](docs/screenshots/start-menu.png)

> Not affiliated with or endorsed by Microsoft. Windows and Windows XP are
> trademarks of Microsoft Corporation.

## Install

You need XFCE 4.18 on X11 (tested on Ubuntu 24.04). Run these inside your
XFCE session.

1. Install the dependencies:

   ```bash
   sudo apt install git curl x11-apps python3-gi python3-gi-cairo python3-pil gir1.2-gtk-3.0 gir1.2-rsvg-2.0 fonts-liberation xfce4-pulseaudio-plugin xfce4-power-manager-plugins xfce4-screensaver python3-xlib
   ```

2. Run the installer:

   ```bash
   curl -fsSL https://raw.githubusercontent.com/alexbennett/xfce-windows-xp/main/install.sh | bash
   ```

3. Log out and back in, so every app picks up the new theme and cursor.

`python3-xlib` lets the Windows key open Start only when it's tapped on its
own, as on XP. Without it, Win+E, Win+L and the other Windows-key shortcuts
also pop the Start menu open.

`xfce4-screensaver` is the screen locker. Ubuntu's login screen (GDM)
doesn't come with one for XFCE, and without it Win+L and closing the lid
can't lock the screen.

Don't install `gtk3-nocsd`; if it's already there, the installer turns it
off for XFCE (from your next login). Ubuntu's version takes the minimize,
maximize and close buttons away from GTK 4 apps such as Text Editor and
Calculator.

The installer saves your current XFCE settings first, so you can undo it. It
picks 2x scaling automatically on screens 2560px wide or more. To choose
yourself, pass options after `bash -s --`:

```bash
curl -fsSL https://raw.githubusercontent.com/alexbennett/xfce-windows-xp/main/install.sh | bash -s -- --scale 2
```

| Option | Effect |
| --- | --- |
| `--scale 1` / `--scale 2` | Normal or 2x HiDPI scaling. |
| `--variant luna` / `--variant royale-noir` | Blue Luna (the default) or black Royale Noir. Remembered for later runs. |
| `--no-apply` | Install the files only; don't change any XFCE settings. |

Running the installer again is safe; it refreshes everything.

### Royale Noir

The black **Royale Noir** look is the same desktop in different colours: a
black taskbar, Start button and tray, dark title bars and a dark Start menu
header. Everything else (layout, icons, cursors, keys) is identical. Switch
with:

```bash
curl -fsSL https://raw.githubusercontent.com/alexbennett/xfce-windows-xp/main/install.sh | bash -s -- --variant royale-noir
```

and back with `--variant luna`. The choice is remembered, so later runs of the
installer keep it.

## Uninstall

```bash
curl -fsSL https://raw.githubusercontent.com/alexbennett/xfce-windows-xp/main/uninstall.sh | bash
```

This puts back the XFCE settings saved before the first install and removes
the files the installer added. Then log out and back in.

## What you get

![An XP-style dropdown menu in a file manager window](docs/screenshots/menus.png)

![Close-up of the taskbar: Start button, window button and tray](docs/screenshots/taskbar.png)

- **Taskbar**, matched against a real XP screenshot: 30px tall with XP's
  gradient, the green Start button, a Quick Launch area (Show Desktop, your
  web browser, the file manager and the terminal), 160px window buttons with
  8pt titles, and a light-blue tray with the volume, battery, network and
  screenshot icons 7px apart, and the clock (`5:24 PM`). App tray icons sit
  behind the arrow, like XP's "Hide inactive icons".
- **Start menu**: your picture and name, pinned browser and file manager,
  most-used apps, an **All Programs** cascade, My Documents / My Pictures /
  My Computer, Control Panel, Search, Run..., and Log Off / Turn Off
  Computer. Opens from the Start button or the Windows key.
- **Windows**: Luna title bars with the app's icon and XP's buttons.
- **Icons and cursors**: the XP icon theme, with XP artwork for built-in XFCE
  and GNOME tools, and XP cursors at every size.
- **Menus**: XP-style menus, drop-down lists and popover menus in GTK 3 apps.
- **Keys**: Windows key for Start (on release, when tapped on its own), Win+E
  for the file manager, Win+L to lock,
  Ctrl+Shift+Esc for the task manager.
- **Laptops**: closing the lid stands by (sleeps) and locks the screen, as XP
  did.
- **Screenshots**: a camera icon in the tray; Print Screen (area),
  Alt+Print (window) and Shift+Print (full screen) use whichever of
  xfce4-screenshooter, ksnip, Flameshot or GNOME Screenshot is installed.
- **Desktop**: green-hills wallpaper with Home and Trash icons.

## What the installer changes

- **Files**, all in your home folder: the theme, icons and cursors in
  `~/.themes` and `~/.icons`, the Start menu and the tray camera in
  `~/.local/bin` (the camera and the Windows-key helper start at login from
  `~/.config/autostart`), a
  stylesheet in `~/.config/gtk-3.0` and one for GTK 4 apps in
  `~/.config/gtk-4.0`, and the wallpaper.
- **Only in XFCE, if you also use GNOME**: GTK reads the same stylesheets in
  every desktop, so `xp-session` turns them on when you log in to XFCE and off
  when you log in to GNOME (a small service, `xp-luna-xfce-gnome`, runs it
  before GNOME starts any app). GNOME's apps keep their own look, and folders
  keep opening in Files there even after Caja makes itself the default.
- **XFCE settings**: appearance, window manager and desktop settings.
  **Your panels are replaced** with the single XP taskbar. The Windows key
  opens the Start menu, Win+E the file manager, Win+L locks, Ctrl+Shift+Esc
  opens the task manager, and Print Screen takes screenshots. Closing the lid
  sleeps (XFCE's default only locks the screen).
- **Session settings**, from the next login, through a marked block in
  `~/.xprofile` (XFCE sessions only): the XP stylesheets on, `gtk3-nocsd`
  off, and on 2x screens Qt apps (VLC, ksnip, ...) scaled to match.
- **Small app tweaks**, only if the app is installed: Tilix uses the XP title
  bar, and ibus doesn't add an "EN" icon to the tray.

## Customizing

**Start menu**: create `~/.config/xp-start-menu/config.json`. Every key is
optional:

```json
{
  "name": "Alex",
  "pinned": [["firefox.desktop", "Internet", "Mozilla Firefox"],
             ["thunar.desktop", "Files", "Thunar"]],
  "frequent": ["xfce4-terminal.desktop", "mousepad.desktop"],
  "places": ["~/Projects", ["~/Downloads/inbox", "Inbox"]]
}
```

| Key | Effect |
| --- | --- |
| `name` | Name in the blue header (default: your account name). |
| `pinned` | Bold apps at the top left: desktop file, title, subtitle (default: your browser and file manager). |
| `frequent` | Apps that fill the most-used list until it learns what you use. |
| `places` | Folders in the right column under My Computer: a path, or `[path, label]`. |

**Tray**: click the arrow to show hidden icons. To keep an app's icon always
visible, remove it from *Panel Preferences > Items > Status Tray > Hidden*.
To drop the screenshot camera, delete
`~/.config/autostart/xp-luna-screenshot.desktop` and log out and back in.

**Quick Launch**: right-click an icon > *Properties* to change what it
opens, then run `~/.local/bin/xp-quick-launch-icons` to update its picture
(the stylesheet draws these icons, so they can sit 7px apart as on XP). Or add
launchers next to it from *Panel Preferences > Items*.

**Taskbar height**: *Panel Preferences > Display > Row size* (30, as on XP).

## Known limitations

- **Apps that draw their own title bars** don't get XFCE's XP title bar.
  GNOME apps (Text Editor, Calculator, Disks, ...) get an XP-style blue bar
  with XP buttons from the theme instead; Chrome and Electron apps (Slack,
  VS Code) keep their own. In Chrome, right-click an empty
  part of the tab strip and tick **Use system title bar and borders**. In VS
  Code, set `"window.titleBarStyle": "native"`.
- **Some tray icons can't be restyled.** App icons that send their own picture
  keep their own look, and older-style icons (Evolution's reminders, the
  printer helper) are cropped on 2x screens. Both kinds sit behind the arrow.
- **The tray arrow** sits to the right of the tray icons, where XFCE puts it,
  rather than at the far left as on XP.
- **Qt and GTK 4 apps** follow the scaling but only partly follow the theme.

## Credits

The artwork is downloaded by the installer, pinned to tested versions, and is
not included in this repo:

- GTK, window and panel theme: [B00merang-Project/Windows-XP](https://github.com/B00merang-Project/Windows-XP) (GPL-3.0);
  its "Windows XP Royale Dark" theme for Royale Noir
- Icon theme: [B00merang-Artwork/Windows-XP](https://github.com/B00merang-Artwork/Windows-XP) (GPL-2.0)
- Cursors: [na0miluv/modernXP-cursor-theme](https://github.com/na0miluv/modernXP-cursor-theme) (GPL-3.0),
  rebuilt here at more sizes with a lighter shadow
- Wallpaper: ["A hill covered with green grass"](https://commons.wikimedia.org/wiki/File:A_hill_covered_with_green_grass.jpg)
  by arifovic Jelic Zora, via Wikimedia Commons ([CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0))

The screenshots show that artwork.

## License

The scripts, Start menu and stylesheets in this repo are licensed under the
[Apache License 2.0](LICENSE). The downloaded artwork keeps its own licenses,
listed above.
