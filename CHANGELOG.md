# Changelog

## Unreleased

- The XP look stays in XFCE when the same account also uses GNOME. GTK reads
  `~/.config/gtk-3.0/gtk.css` and `~/.config/gtk-4.0/gtk.css` in every
  desktop, so GNOME's apps got XP menus and blue XP title bars. bin/xp-session
  now turns both on at XFCE login (the `~/.xprofile` block) and off at GNOME
  login (`xp-luna-xfce-gnome.service`, before GNOME starts any app). It also
  hands folders back to Files in GNOME when Caja has made itself the default,
  keeping Caja for XFCE in `~/.config/xfce-mimeapps.list`. Caja's menu entry
  shows in XFCE and MATE only, no longer in GNOME's app grid.
- `install.sh --no-apply` no longer drops the Quick Launch icons from the
  stylesheet.

- Apps that draw their own title bar keep their minimize, maximize and close
  buttons. Ubuntu's `gtk3-nocsd`, which the README used to recommend, took
  them away from every GTK 4 app (Text Editor, Calculator, System Monitor,
  Files, ...), so the installer now keeps it off in XFCE sessions
  (`GTK3_NOCSD_IGNORE=1` in the `~/.xprofile` block, from the next login).
  GTK 3 and GTK 4 apps with a header bar all get the theme's XP-style blue
  bar.
- GTK 4 title bars: white titles, also in apps with their own title labels
  (Text Editor), and no light strip along the top (gtk/xp-luna-gtk4.css,
  loaded after the theme by ~/.config/gtk-4.0/gtk.css).

- Royale Noir: `install.sh --variant royale-noir` switches to the black XP
  look (B00merang's "Windows XP Royale Dark" theme), `--variant luna` back;
  the choice is remembered. Only colours and artwork differ: the taskbar and
  tray colours come from gtk/variants/*.conf (filled in by
  tools/render-css.py), and the Start menu follows the active theme. Both
  themes are installed, and window title bars show the app icon in both
  (tools/xfwm-menu-button.py adds the button Royale Dark lacks).

- Win+L locks the screen and Ctrl+Shift+Esc opens a task manager, as on XP.
- The Windows key opens Start when released, only if tapped on its own
  (bin/xp-super-key, needs python3-xlib). XFCE fired it as the key went down,
  so Win+E, Win+L and every other Windows-key shortcut opened Start as well.
- Closing a laptop's lid stands by and locks, as on XP. XFCE's default only
  locks the screen, which on Ubuntu with GDM (no screen locker for XFCE) did
  nothing; the installer now recommends xfce4-screensaver and, without a
  locker, sleeps without locking instead of stopping at a question.

- Tray: half the space between icons (7px instead of 14px), with volume and
  battery moved to the left of the tray so the gaps stay even, and the arrow
  nudged in between the last icon and the clock.
- Tray: the screenshot camera is a regular tray icon (started at login)
  instead of a panel launcher, so it's spaced like the other icons.
- Quick Launch: hovering an icon changes nothing (no frame, no brightening);
  a sunken frame still shows while it's pressed.
- Quick Launch: icons 7px apart as on XP, half the space XFCE gave them (it
  makes every icon launcher a square as tall as the taskbar). The launchers
  show a hidden label so the stylesheet can set their width, and
  bin/xp-quick-launch-icons draws their icons (run it after changing one).
  Show Desktop is now a launcher too (bin/xp-show-desktop), like XP's.

- Taskbar matched against a real XP screenshot: 30px tall with XP's gradient
  (sampled row by row), Start button sized like XP's, window buttons 24px tall
  with the icon centred (the theme's button images are cropped of their empty
  rows), XP's icon/title spacing and 8pt titles and clock, and evenly spaced
  tray icons.
- Quick Launch: Show Desktop, web browser, file manager and terminal after the
  Start button.
- Start menu: no My Music or Help and Support entries.
- Install and uninstall with one `curl ... | bash` command; README rewritten
  around it, with screenshots.
- Start menu: `name` setting for the header; the Internet entry always picks a
  web browser (some apps register themselves for https links).
- Installer: reloads only the panel and desktop of its own session, no longer
  waits on a desktop it starts itself, and sets the wallpaper on screens that
  report no name (some virtual machines).
- Start menu: pin folders in the right column under My Computer (`places` in
  `~/.config/xp-start-menu/config.json`).
- Taskbar: screenshot button in the tray (XP camera icon, same size as the
  other tray icons); Print / Alt+Print / Shift+Print take region, window and
  full-screen screenshots with the installed screenshot tool.
- Qt apps (ksnip, VLC, ...) are drawn at 2x on HiDPI screens too: a marked
  block in `~/.xprofile` for XFCE sessions, and the screenshot button and keys
  start Qt screenshot tools at 2x right away.
- Cursors: column/row resize pointers (and split_h/split_v) pointed the wrong
  way because upstream swapped their artwork; the build now maps them to the
  left-right / up-down arrows, fills in missing standard names (ew-resize,
  ns-resize, the diagonals, grab/grabbing, ...) and checks every left-right
  and up-down cursor's direction.
- Tray: Evolution's reminders clock and the power manager's own icon join the
  printer and "EN" behind the arrow; these old-style tray icons draw at double
  size on 2x screens and get cropped.
- Tray: the "show hidden icons" arrow points the XP way round: left while
  icons are hidden, right once they're shown.
- Apps whose header bar ends up inside an XP-titled window (Tilix with its own
  title bar off) get a beige XP toolbar with flat buttons instead of a second
  blue title bar.

## v0

First release.

- Installer and uninstaller for XFCE 4.18 (X11), with automatic 1x/2x scaling and
  a backup of the settings it changes.
- XP taskbar: green Start button, rounded window buttons, light-blue tray with
  evenly spaced 16px icons on one row, app icons behind the arrow, time-only clock.
- XP-style Start menu with pinned apps, most-used apps, All Programs cascade and
  the classic right-hand column.
- Luna title bars with the app icon, pixel-doubled for HiDPI.
- XP icons mapped onto XFCE/GNOME tools, same-size tray icons, ModernXP cursors at
  every size with a lighter shadow.
- XP-style menus, drop-down lists and popover menus in GTK 3 apps.
- Green-hills wallpaper and Home/Trash desktop icons.
