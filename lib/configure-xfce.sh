# shellcheck shell=bash
# Applies the XP look to the running XFCE session through xfconf.
# Sourced by install.sh (without errexit), which sets SCALE (1 or 2) and the
# names in common.sh.

q() { xfconf-query "$@"; }
set_s() { q -c "$1" -p "$2" -n -t string -s "$3" 2>/dev/null || q -c "$1" -p "$2" -s "$3"; }
set_i() { q -c "$1" -p "$2" -n -t int    -s "$3" 2>/dev/null || q -c "$1" -p "$2" -s "$3"; }
set_u() { q -c "$1" -p "$2" -n -t uint   -s "$3" 2>/dev/null || q -c "$1" -p "$2" -s "$3"; }
set_b() { q -c "$1" -p "$2" -n -t bool   -s "$3" 2>/dev/null || q -c "$1" -p "$2" -s "$3"; }
set_d() { q -c "$1" -p "$2" -n -t double -s "$3" 2>/dev/null || q -c "$1" -p "$2" -s "$3"; }
# set_strings CHANNEL PROPERTY VALUE... : replace a string array
set_strings() {
  local ch=$1 prop=$2 args=() v
  shift 2
  for v in "$@"; do args+=(-t string -s "$v"); done
  q -c "$ch" -p "$prop" -r 2>/dev/null
  q -c "$ch" -p "$prop" -n -a "${args[@]}"
}
have_plugin() { [ -f "/usr/share/xfce4/panel/plugins/$1.desktop" ]; }
have_schema() { gsettings list-keys "$1" >/dev/null 2>&1; }

if [ "$SCALE" = 2 ]; then
  XFWM_THEME="$THEME_NAME-xhdpi"; CURSOR_SIZE=48
else
  XFWM_THEME="$THEME_NAME"; CURSOR_SIZE=24
fi

# --- Look: GTK theme, icons, cursor, fonts, scaling ---------------------------
set_s xsettings /Net/ThemeName "$THEME_NAME"
set_s xsettings /Net/IconThemeName "$ICON_NAME"
set_s xsettings /Gtk/CursorThemeName "$CURSOR_NAME"
set_i xsettings /Gtk/CursorThemeSize "$CURSOR_SIZE"
set_i xsettings /Gdk/WindowScalingFactor "$SCALE"
# XP used Tahoma 8pt; Liberation Sans is the closest widely available free font
set_s xsettings /Gtk/FontName "Liberation Sans 9"
set_b xsettings /Xft/Antialias true
set_s xsettings /Xft/HintStyle "hintslight"

# --- Window borders: XP title bars, app icon at the left, XP button order -----
set_s xfwm4 /general/theme "$XFWM_THEME"
set_s xfwm4 /general/title_font "Liberation Sans Bold 9"
set_s xfwm4 /general/title_alignment "left"
set_s xfwm4 /general/button_layout "O|HMC"
set_i xfwm4 /general/workspace_count 1
set_b xfwm4 /general/use_compositing true

# --- Desktop: wallpaper on every monitor, Home and Trash icons ----------------
# (connector names like eDP-1, plus monitor0, monitor1, ... which xfdesktop
# uses when a screen reports no name, as in some virtual machines)
monitors=$( {
  xrandr --query 2>/dev/null | awk '/ connected/ {print $1; print n++}'
  q -c xfce4-desktop -l 2>/dev/null | sed -n 's|^/backdrop/screen0/monitor\([^/]*\)/.*|\1|p'
} | sort -u)
for mon in $monitors; do
  base="/backdrop/screen0/monitor$mon/workspace0"
  set_s xfce4-desktop "$base/last-image" "$WALLPAPER"
  set_i xfce4-desktop "$base/image-style" 5   # zoomed
done
set_i xfce4-desktop /desktop-icons/style 2
set_b xfce4-desktop /desktop-icons/file-icons/show-home true
set_b xfce4-desktop /desktop-icons/file-icons/show-trash true
set_b xfce4-desktop /desktop-icons/file-icons/show-filesystem false
set_b xfce4-desktop /desktop-icons/file-icons/show-removable false
set_u xfce4-desktop /desktop-icons/icon-size 32
set_b xfce4-desktop /desktop-icons/use-custom-font-size true
set_d xfce4-desktop /desktop-icons/font-size 9

# --- Taskbar: start | quick launch | window buttons | ... | volume, battery, tray, clock
# Plugin ids are fixed: xp-luna.css styles them as #launcher-1,
# #launcher-10..13 (quick launch), #pulseaudio-5, #power-manager-plugin-6,
# #systray-4 and #clock-8.
q -c xfce4-panel -p /panels -r -R 2>/dev/null
q -c xfce4-panel -p /plugins -r -R 2>/dev/null
set_i xfce4-panel /configver 2
q -c xfce4-panel -p /panels -n -a -t int -s 1
P=/panels/panel-1
set_s xfce4-panel $P/position "p=10;x=0;y=0"   # bottom edge
set_u xfce4-panel $P/length 100
set_u xfce4-panel $P/size 30          # XP's taskbar height
set_u xfce4-panel $P/icon-size 16
set_b xfce4-panel $P/position-locked true
set_u xfce4-panel $P/mode 0
set_u xfce4-panel $P/autohide-behavior 0

# Screenshot tool for the tray camera and the Print Screen keys
# (print_cmds: Print, Alt+Print, Shift+Print = region, window, full screen)
shot_cmd=""
# Qt tools (ksnip, Flameshot) also get the Qt scale directly, so they're the
# right size before the next login picks up ~/.xprofile
qt_env=""
[ "$SCALE" = 2 ] && qt_env="env QT_SCALE_FACTOR=2 "
if command -v xfce4-screenshooter >/dev/null; then
  shot_cmd="xfce4-screenshooter"; print_cmds=("xfce4-screenshooter -r" "xfce4-screenshooter -w" "xfce4-screenshooter -f")
elif command -v ksnip >/dev/null; then
  # plain "ksnip" may start hidden in its own tray icon, so the camera goes
  # straight to a region capture (the editor opens afterwards)
  shot_cmd="${qt_env}ksnip -r"; print_cmds=("${qt_env}ksnip -r" "${qt_env}ksnip -a" "${qt_env}ksnip -f")
elif command -v flameshot >/dev/null; then
  shot_cmd="${qt_env}flameshot gui"; print_cmds=("${qt_env}flameshot gui" "${qt_env}flameshot screen" "${qt_env}flameshot full")
elif command -v gnome-screenshot >/dev/null; then
  shot_cmd="gnome-screenshot -i"; print_cmds=("gnome-screenshot -a" "gnome-screenshot -w" "gnome-screenshot")
fi

# Volume and battery go before the notification area: they're fixed 30px
# squares, and only there can the tray keep 7px between all its icons
# (see xp-luna.css)
ids=(1 10 11 12 13 14 2 3)
have_plugin pulseaudio && ids+=(5)
have_plugin power-manager-plugin && ids+=(6)
ids+=(4 8)
id_args=()
for i in "${ids[@]}"; do id_args+=(-t int -s "$i"); done
q -c xfce4-panel -p $P/plugin-ids -n -a "${id_args[@]}"

# 1: the green Start button, a launcher labelled "start" that opens the Start menu
mkdir -p "$XP_CONFIG/xfce4/panel/launcher-1"
cat > "$XP_CONFIG/xfce4/panel/launcher-1/xp-start.desktop" <<LAUNCHER
[Desktop Entry]
Type=Application
Name=start
Comment=Open the Start menu
Exec=$BIN_DIR/xp-start-menu
Icon=start-here
Terminal=false
StartupNotify=false
LAUNCHER
set_s xfce4-panel /plugins/plugin-1 launcher
set_strings xfce4-panel /plugins/plugin-1/items xp-start.desktop
set_b xfce4-panel /plugins/plugin-1/show-label true
set_b xfce4-panel /plugins/plugin-1/disable-tooltips true

# 10-14: Quick Launch: show desktop, web browser, file manager, terminal, gap.
# All launchers, set to show a label: that lets xp-luna.css space them as on XP
# (an icon launcher is a square as tall as the taskbar), and
# bin/xp-quick-launch-icons draws their icons.
ql_item() {   # ql_item ID FILE.desktop : one launcher plugin with a copied/created entry
  set_s xfce4-panel "/plugins/plugin-$1" launcher
  set_strings xfce4-panel "/plugins/plugin-$1/items" "$2"
  set_b xfce4-panel "/plugins/plugin-$1/show-label" true
}
for n in 10 11 12 13; do rm -rf "$XP_CONFIG/xfce4/panel/launcher-$n"; mkdir -p "$XP_CONFIG/xfce4/panel/launcher-$n"; done
cat > "$XP_CONFIG/xfce4/panel/launcher-10/show-desktop.desktop" <<LAUNCHER
[Desktop Entry]
Type=Application
Name=Show Desktop
Comment=Minimize all windows, or bring them back
Exec=$BIN_DIR/xp-show-desktop
Icon=org.xfce.panel.showdesktop
Terminal=false
StartupNotify=false
LAUNCHER
ql_item 10 show-desktop.desktop
# web browser: the default browser's own entry (skipping non-browsers that
# register for https links), else a generic one
browser_entry=$(python3 - <<'PY' 2>/dev/null
import gi
gi.require_version('Gio', '2.0')
from gi.repository import Gio
ok = lambda i: i is not None and i.get_id() and 'WebBrowser' in (i.get_categories() or '')
d = Gio.AppInfo.get_default_for_uri_scheme('https')
if not ok(d):
    d = next((i for i in Gio.AppInfo.get_recommended_for_type('x-scheme-handler/https') + Gio.AppInfo.get_all()
              if ok(i) and i.should_show()), None)
print(d.get_filename() if d else '')
PY
)
if [ -n "$browser_entry" ] && [ -f "$browser_entry" ]; then
  cp "$browser_entry" "$XP_CONFIG/xfce4/panel/launcher-11/"; ql_item 11 "$(basename "$browser_entry")"
else
  printf '[Desktop Entry]\nType=Application\nName=Web Browser\nExec=exo-open --launch WebBrowser\nIcon=web-browser\n' \
    > "$XP_CONFIG/xfce4/panel/launcher-11/web-browser.desktop"; ql_item 11 web-browser.desktop
fi
# file manager
fm_entry=""
for f in "$APPS_DIR/caja-browser.desktop" /usr/share/applications/caja-browser.desktop \
         /usr/share/applications/thunar.desktop /usr/share/applications/org.gnome.Nautilus.desktop \
         /usr/share/applications/nemo.desktop /usr/share/applications/pcmanfm.desktop; do
  [ -f "$f" ] && { fm_entry="$f"; break; }
done
if [ -n "$fm_entry" ]; then
  cp "$fm_entry" "$XP_CONFIG/xfce4/panel/launcher-12/"; ql_item 12 "$(basename "$fm_entry")"
else
  printf '[Desktop Entry]\nType=Application\nName=Files\nExec=exo-open --launch FileManager\nIcon=system-file-manager\n' \
    > "$XP_CONFIG/xfce4/panel/launcher-12/file-manager.desktop"; ql_item 12 file-manager.desktop
fi
# terminal: whichever terminal XFCE is set to use
term_cmd="exo-open --launch TerminalEmulator"
command -v exo-open >/dev/null || term_cmd="x-terminal-emulator"
printf '[Desktop Entry]\nType=Application\nName=Terminal\nExec=%s\nIcon=utilities-terminal\n' "$term_cmd" \
  > "$XP_CONFIG/xfce4/panel/launcher-13/terminal.desktop"; ql_item 13 terminal.desktop
python3 "$BIN_DIR/xp-quick-launch-icons" --no-restart
# a little space before the window buttons, as on XP
set_s xfce4-panel /plugins/plugin-14 separator
set_b xfce4-panel /plugins/plugin-14/expand false
set_u xfce4-panel /plugins/plugin-14/style 0

# 2: window buttons, one per window with its title, never grouped
set_s xfce4-panel /plugins/plugin-2 tasklist
set_b xfce4-panel /plugins/plugin-2/show-labels true
set_u xfce4-panel /plugins/plugin-2/grouping 0
set_b xfce4-panel /plugins/plugin-2/flat-buttons false
set_b xfce4-panel /plugins/plugin-2/show-handle false
set_b xfce4-panel /plugins/plugin-2/include-all-workspaces true

# 3: empty space pushing the tray to the right
set_s xfce4-panel /plugins/plugin-3 separator
set_b xfce4-panel /plugins/plugin-3/expand true
set_u xfce4-panel /plugins/plugin-3/style 0

# 4: notification area, one row of 16px icons. App icons go behind the arrow
# (like XP's "Hide inactive icons"); the system icons listed here stay visible.
set_s xfce4-panel /plugins/plugin-4 systray
set_i xfce4-panel /plugins/plugin-4/icon-size 16
set_b xfce4-panel /plugins/plugin-4/square-icons false
set_b xfce4-panel /plugins/plugin-4/single-row true
set_b xfce4-panel /plugins/plugin-4/hide-new-items true
set_strings xfce4-panel /plugins/plugin-4/known-items \
  xp-luna-screenshot nm-applet blueman livepatch software-update-available
# Old-style (XEmbed) tray icons from GTK's StatusIcon draw at double size on
# 2x screens and get cropped, so these go behind the arrow too: the printer
# helper, Evolution's reminders clock, ibus's "EN", and the power manager's own
# icon (the battery plugin already shows it).
legacy_hidden=("ibus panel" "system-config-printer" "reminders" "evolution-alarm-notify" "xfce4-power-manager")
set_strings xfce4-panel /plugins/plugin-4/known-legacy-items "nm-applet" "network" "${legacy_hidden[@]}"
set_strings xfce4-panel /plugins/plugin-4/hidden-legacy-items "${legacy_hidden[@]}"

# Screenshot camera: a regular tray icon (bin/xp-tray-screenshot), started now
# and at every login. (Older versions used a panel launcher, plugin 9.)
rm -f "$XP_CONFIG/xfce4/panel/launcher-9/xp-screenshot.desktop"
rmdir "$XP_CONFIG/xfce4/panel/launcher-9" 2>/dev/null
CAMERA_AUTOSTART="$XP_CONFIG/autostart/xp-luna-screenshot.desktop"
if [ -n "$shot_cmd" ]; then
  mkdir -p "$XP_CONFIG/autostart"
  track "$CAMERA_AUTOSTART"
  cat > "$CAMERA_AUTOSTART" <<AUTOSTART
[Desktop Entry]
Type=Application
Name=Screenshot tray icon
Comment=A camera in the notification area that takes a screenshot
Exec=$BIN_DIR/xp-tray-screenshot $shot_cmd
OnlyShowIn=XFCE;
NoDisplay=true
AUTOSTART
  # (replaces a running copy; word splitting of $shot_cmd is intended)
  # shellcheck disable=SC2086
  if on_bus org.xfce.Panel; then setsid -f "$BIN_DIR/xp-tray-screenshot" $shot_cmd >/dev/null 2>&1; fi
else
  rm -f "$CAMERA_AUTOSTART"
fi

# 5, 6: volume and battery
have_plugin pulseaudio && set_s xfce4-panel /plugins/plugin-5 pulseaudio
if have_plugin power-manager-plugin; then
  set_s xfce4-panel /plugins/plugin-6 power-manager-plugin
  set_i xfce4-power-manager /xfce4-power-manager/show-panel-label 0   # icon only
fi
# xp-luna.css spaces the tray for both volume and battery; without one of them,
# move the tray's left edge and the spacing onto what's there
vconf="$REPO/gtk/variants/${VARIANT:-luna}.conf"
EDGE="box-shadow: inset 2px 0 $(python3 "$REPO/tools/render-css.py" --get tray-edge-light "$vconf"), inset 1px 0 $(python3 "$REPO/tools/render-css.py" --get tray-edge-dark "$vconf");"
tray_css=""
if have_plugin pulseaudio && ! have_plugin power-manager-plugin; then
  tray_css="#pulseaudio-5 button { border-left-width: 0; padding-left: 0; }"
elif have_plugin power-manager-plugin && ! have_plugin pulseaudio; then
  tray_css="#power-manager-plugin-6 button { $EDGE }"
elif ! have_plugin pulseaudio; then
  tray_css="#systray-4 > *:first-child { padding-left: 7px; $EDGE }"
fi
if [ -n "$tray_css" ] && [ -f "$XP_CONFIG/gtk-3.0/xp-luna.css" ]; then
  printf '\n/* Tray without volume or battery (lib/configure-xfce.sh) */\n.xfce4-panel.panel %s\n' \
    "$tray_css" >> "$XP_CONFIG/gtk-3.0/xp-luna.css"
fi

# 8: clock, time only ("5:24 PM")
set_s xfce4-panel /plugins/plugin-8 clock
set_u xfce4-panel /plugins/plugin-8/mode 2
set_u xfce4-panel /plugins/plugin-8/digital-layout 3
# ("%-I", not "%l": no space before one-digit hours, which would widen the gap
# after the last tray icon)
set_s xfce4-panel /plugins/plugin-8/digital-time-format "%-I:%M %p"
set_s xfce4-panel /plugins/plugin-8/digital-format "%-I:%M %p"
set_s xfce4-panel /plugins/plugin-8/tooltip-format "%A, %B %d, %Y"

# --- Keys: Windows key opens Start, Win+E the file manager, Win+L locks, ---------
# Ctrl+Shift+Esc opens a task manager, Print takes screenshots
if command -v caja >/dev/null; then fm_cmd="caja --browser"
elif command -v thunar >/dev/null; then fm_cmd="thunar"
else fm_cmd="exo-open --launch FileManager"; fi
# The Windows key alone opens Start when released, like XP: bin/xp-super-key,
# started now and at login. (An XFCE shortcut on Super_L would fire as the key
# goes down, popping Start open on every Win+<key> shortcut too; that's only the
# fallback without python3-xlib.)
SUPER_AUTOSTART="$XP_CONFIG/autostart/xp-luna-super-key.desktop"
if python3 -c 'import Xlib.ext.record' 2>/dev/null; then
  q -c xfce4-keyboard-shortcuts -p "/commands/custom/Super_L" -r 2>/dev/null
  mkdir -p "$XP_CONFIG/autostart"
  track "$SUPER_AUTOSTART"
  cat > "$SUPER_AUTOSTART" <<AUTOSTART
[Desktop Entry]
Type=Application
Name=Windows key opens Start
Comment=Opens the Start menu when the Windows key is tapped on its own
Exec=$BIN_DIR/xp-super-key $BIN_DIR/xp-start-menu
OnlyShowIn=XFCE;
NoDisplay=true
AUTOSTART
  if on_bus org.xfce.Panel; then setsid -f "$BIN_DIR/xp-super-key" "$BIN_DIR/xp-start-menu" >/dev/null 2>&1; fi
else
  rm -f "$SUPER_AUTOSTART"
  set_s xfce4-keyboard-shortcuts "/commands/custom/Super_L" "$BIN_DIR/xp-start-menu"
fi
set_s xfce4-keyboard-shortcuts "/commands/custom/<Super>e" "$fm_cmd"
set_s xfce4-keyboard-shortcuts "/commands/custom/<Super>l" "xflock4"
for tm in xfce4-taskmanager gnome-system-monitor mate-system-monitor; do
  if command -v "$tm" >/dev/null; then
    set_s xfce4-keyboard-shortcuts "/commands/custom/<Primary><Shift>Escape" "$tm"; break
  fi
done
if [ -n "$shot_cmd" ]; then
  set_s xfce4-keyboard-shortcuts "/commands/custom/Print" "${print_cmds[0]}"
  set_s xfce4-keyboard-shortcuts "/commands/custom/<Alt>Print" "${print_cmds[1]}"
  set_s xfce4-keyboard-shortcuts "/commands/custom/<Shift>Print" "${print_cmds[2]}"
fi

# --- Closing the lid: stand by, as on XP laptops ----------------------------------
# XFCE's default is to only lock the screen, which with no screen locker
# installed (Ubuntu with GDM has none) does nothing at all. Lock before sleeping
# when a locker is there; without one, XFCE would stop at a "continue without
# locking?" question with the lid already shut, and never sleep.
set_u xfce4-power-manager /xfce4-power-manager/lid-action-on-ac 1
set_u xfce4-power-manager /xfce4-power-manager/lid-action-on-battery 1
if have_locker; then
  set_b xfce4-power-manager /xfce4-power-manager/lock-screen-suspend-hibernate true
else
  set_b xfce4-power-manager /xfce4-power-manager/lock-screen-suspend-hibernate false
fi

# --- Optional app tweaks -------------------------------------------------------
# Tilix: use the XP title bar instead of its own header bar (next Tilix start)
have_schema com.gexperts.Tilix.Settings &&
  gsettings set com.gexperts.Tilix.Settings window-style 'disable-csd'
# ibus: no "EN" tray icon (XP showed no language bar with a single layout)
have_schema org.freedesktop.ibus.panel &&
  gsettings set org.freedesktop.ibus.panel show-icon-on-systray false
true
