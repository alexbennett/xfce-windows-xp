#!/usr/bin/env bash
# Install the XP Luna look for XFCE. Safe to re-run.
#
#   curl -fsSL https://raw.githubusercontent.com/alexbennett/xfce-windows-xp/main/install.sh | bash
#   ./install.sh               (from a checkout) install and apply to this XFCE session
#   ./install.sh --scale 2     force 2x HiDPI scaling (default: auto)
#   ./install.sh --no-apply    install files only; don't change XFCE settings
#   ./install.sh --variant royale-noir    the black Royale Noir look
#   ./install.sh --variant luna           back to blue Luna (the default)
#   (options with curl: ... | bash -s -- --scale 2)
# The variant is remembered: later runs keep it until you pass another.
#
# Before the first install, the settings it changes are saved and can be put
# back with ./uninstall.sh.
set -euo pipefail

# Run as `curl ... | bash` there's no checkout next to this script, so fetch
# the repo (XP_REF: branch or tag, default main) and run install.sh from there.
XP_REPO_URL="${XP_REPO_URL:-https://github.com/alexbennett/xfce-windows-xp.git}"
XP_REF="${XP_REF:-main}"
SELF_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" 2>/dev/null && pwd)" || SELF_DIR="$PWD"
if [ ! -f "$SELF_DIR/lib/common.sh" ]; then
  command -v git >/dev/null || { echo "error: git is needed: sudo apt install git" >&2; exit 1; }
  src="${XDG_CACHE_HOME:-$HOME/.cache}/xp-luna-xfce/repo"
  echo "==> Downloading xfce-windows-xp ($XP_REF)"
  rm -rf "$src"
  mkdir -p "$(dirname "$src")"
  git clone -q --depth 1 --branch "$XP_REF" "$XP_REPO_URL" "$src"
  exec bash "$src/install.sh" "$@"
fi
REPO="$SELF_DIR"
# shellcheck source=lib/common.sh
. "$REPO/lib/common.sh"

SCALE=auto
APPLY=1
VARIANT=""
while [ $# -gt 0 ]; do
  case "$1" in
    --variant) VARIANT="${2:-}"; shift 2 ;;
    --variant=*) VARIANT="${1#*=}"; shift ;;
    --scale) SCALE="${2:-}"; shift 2 ;;
    --scale=*) SCALE="${1#*=}"; shift ;;
    --no-apply) APPLY=0; shift ;;
    -h|--help) sed -n '2,15p' "$REPO/install.sh" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) die "unknown option: $1 (try --help)" ;;
  esac
done

# --- Requirements ----------------------------------------------------------------
missing=()
for cmd in git curl python3 xcursorgen xfconf-query gsettings; do
  command -v "$cmd" >/dev/null || missing+=("$cmd")
done
python3 - <<'PY' 2>/dev/null || missing+=("python3 GTK/Rsvg/cairo/Pillow modules")
import gi, cairo, PIL
gi.require_version('Gtk', '3.0'); gi.require_version('Rsvg', '2.0'); gi.require_version('GdkPixbuf', '2.0')
from gi.repository import Gtk, Rsvg, GdkPixbuf
PY
if [ ${#missing[@]} -gt 0 ]; then
  warn "missing: ${missing[*]}"
  echo "On Ubuntu/Debian:  sudo apt install git curl x11-apps python3-gi python3-gi-cairo \\"
  echo "                   python3-pil gir1.2-gtk-3.0 gir1.2-rsvg-2.0 fonts-liberation"
  exit 1
fi
if ! fc-list 2>/dev/null | grep -i "Liberation Sans" >/dev/null; then
  warn "fonts-liberation not installed; titles will use a fallback font"
fi
if ! python3 -c 'import Xlib.ext.record' 2>/dev/null; then
  warn "recommended: sudo apt install python3-xlib, so the Windows key opens Start only when"
  warn "  tapped on its own (without it, Win+E, Win+L, ... also open the Start menu)"
fi
if ! have_locker; then
  warn "recommended: sudo apt install xfce4-screensaver (then run this again), so Win+L and"
  warn "  closing the lid lock the screen; without a screen locker they can't"
fi
if [ "$APPLY" = 1 ] && [ "${XDG_CURRENT_DESKTOP:-}" != "XFCE" ]; then
  warn "this isn't an XFCE session; files will be installed but settings only apply inside XFCE"
fi

if [ "$SCALE" = auto ]; then
  SCALE=1
  width=$(xrandr --query 2>/dev/null | awk '/ connected primary/ {split($4,a,"x"); print a[1]; exit}' || true)
  [ -z "$width" ] && width=$(xrandr --query 2>/dev/null | awk '/ connected/ {split($3,a,"x"); print a[1]; exit}' || true)
  [ "${width:-0}" -ge 2560 ] 2>/dev/null && SCALE=2
fi
case "$SCALE" in 1|2) ;; *) die "--scale must be 1 or 2" ;; esac
# colour variant: the one asked for, else the one used last time, else Luna
[ -n "$VARIANT" ] || VARIANT="$(cat "$XP_VARIANT_FILE" 2>/dev/null || true)"
[ -n "$VARIANT" ] || VARIANT=luna
THEME_NAME="$(variant_theme "$VARIANT")" || die "--variant must be one of: $XP_VARIANTS"
say "XP Luna for XFCE v$XP_VERSION (scale ${SCALE}x)"

mkdir -p "$XP_DATA" "$XP_CACHE"
touch "$XP_MANIFEST"
# track PATH: remember PATH for uninstall if it didn't exist before the first install
track() {
  if [ ! -e "$1" ] && [ ! -L "$1" ] && ! grep -qxF "$1" "$XP_MANIFEST"; then
    echo "$1" >> "$XP_MANIFEST"
  fi
}

# --- Back up current settings (first install only) ---------------------------------
if [ ! -d "$XP_BACKUP" ]; then
  say "Saving current settings to $XP_BACKUP"
  mkdir -p "$XP_BACKUP/xfconf"
  for ch in $XP_CHANNELS; do
    if [ -f "$XFCONF_XML_DIR/$ch.xml" ]; then cp "$XFCONF_XML_DIR/$ch.xml" "$XP_BACKUP/xfconf/"
    else touch "$XP_BACKUP/xfconf/$ch.absent"; fi
  done
  for f in gtk-3.0/gtk.css gtk-4.0/gtk.css gtk-4.0/assets xfce4/panel/launcher-1 xfce4/panel/launcher-9 xfce4/panel/launcher-10 xfce4/panel/launcher-11 xfce4/panel/launcher-12 xfce4/panel/launcher-13; do
    if [ -e "$XP_CONFIG/$f" ] || [ -L "$XP_CONFIG/$f" ]; then
      mkdir -p "$XP_BACKUP/config/$(dirname "$f")"
      cp -a "$XP_CONFIG/$f" "$XP_BACKUP/config/$f"
    fi
  done
  : > "$XP_BACKUP/gsettings"
  for key in "com.gexperts.Tilix.Settings window-style" "org.freedesktop.ibus.panel show-icon-on-systray"; do
    # shellcheck disable=SC2086
    if val=$(gsettings get $key 2>/dev/null); then echo "$key $val" >> "$XP_BACKUP/gsettings"; fi
  done
fi

# --- Upstream artwork, pinned ------------------------------------------------------
fetch() { # fetch NAME URL REV
  local dir="$XP_CACHE/$1"
  if [ "$(git -C "$dir" rev-parse HEAD 2>/dev/null)" != "$3" ]; then
    say "Downloading $1 artwork ($2)"
    rm -rf "$dir"
    git init -q "$dir"
    git -C "$dir" remote add origin "$2"
    git -C "$dir" fetch -q --depth 1 origin "$3"
    git -C "$dir" checkout -q FETCH_HEAD
  fi
}
fetch theme  "$UPSTREAM_THEME_URL"  "$UPSTREAM_THEME_REV"
fetch icons  "$UPSTREAM_ICONS_URL"  "$UPSTREAM_ICONS_REV"
fetch cursor "$UPSTREAM_CURSOR_URL" "$UPSTREAM_CURSOR_REV"

# --- GTK + window themes --------------------------------------------------------------
# Both variants' themes, so switching is only a re-run with --variant
say "Installing the Windows XP Luna and Royale Noir themes (using: $VARIANT)"
mkdir -p "$THEMES_DIR"
for v in $XP_VARIANTS; do
  t="$(variant_theme "$v")"
  track "$THEMES_DIR/$t"
  rm -rf "${THEMES_DIR:?}/$t"
  cp -a "$XP_CACHE/theme/$t" "$THEMES_DIR/"
  # Taskbar button images without their empty top/bottom rows (see xp-luna.css)
  python3 "$REPO/tools/crop-task-buttons.py" "$THEMES_DIR/$t/cinnamon"
  # XP shows the window's own icon at the left of the title bar
  echo 'show_app_icon=true' >> "$THEMES_DIR/$t/xfwm4/themerc"
  # 2x copy of the window borders for HiDPI screens (pixel-doubled, crisp)
  track "$THEMES_DIR/$t-xhdpi"
  rm -rf "${THEMES_DIR:?}/$t-xhdpi"
  python3 "$REPO/tools/xfwm-hidpi.py" "$THEMES_DIR/$t/xfwm4" "$THEMES_DIR/$t-xhdpi/xfwm4"
  # the window-menu button that carries the app icon, where a theme has none
  # (Royale Dark); made per size, as xfwm4 centres buttons per size
  python3 "$REPO/tools/xfwm-menu-button.py" "$THEMES_DIR/$t/xfwm4"
  python3 "$REPO/tools/xfwm-menu-button.py" "$THEMES_DIR/$t-xhdpi/xfwm4"
done

# --- Icons -----------------------------------------------------------------------------
say "Installing the $ICON_NAME icons"
mkdir -p "$ICONS_DIR"
track "$ICONS_DIR/$ICON_NAME"
rm -rf "${ICONS_DIR:?}/$ICON_NAME"
mkdir -p "$ICONS_DIR/$ICON_NAME"
(cd "$XP_CACHE/icons" && tar --exclude=.git -cf - .) | (cd "$ICONS_DIR/$ICON_NAME" && tar -xf -)
rm -f "$ICONS_DIR/$ICON_NAME/icon-theme.cache"   # upstream cache is stale
python3 "$REPO/tools/icon-overrides.py" "$ICONS_DIR/$ICON_NAME"

# --- Cursors ---------------------------------------------------------------------------
say "Building the $CURSOR_NAME cursors (every size, lighter shadow)"
rm -rf "$XP_CACHE/cursor-build"
python3 "$REPO/tools/build-cursors.py" "$XP_CACHE/cursor/src" "$XP_CACHE/cursor-build" --shadow-scale 0.5
track "$ICONS_DIR/$CURSOR_NAME"
rm -rf "${ICONS_DIR:?}/$CURSOR_NAME"
mkdir -p "$ICONS_DIR/$CURSOR_NAME"
cp -a "$XP_CACHE/cursor-build/cursors" "$XP_CACHE/cursor-build/index.theme" "$ICONS_DIR/$CURSOR_NAME/"

# --- Wallpaper ---------------------------------------------------------------------------
if [ ! -s "$WALLPAPER" ]; then
  say "Downloading the wallpaper (Wikimedia Commons, CC BY-SA 3.0)"
  track "$WALLPAPER_DIR"
  mkdir -p "$WALLPAPER_DIR"
  if curl -fsSL -A "$XP_NAME-installer/$XP_VERSION" -o "$WALLPAPER.part" "$WALLPAPER_URL"; then
    mv "$WALLPAPER.part" "$WALLPAPER"
  else
    rm -f "$WALLPAPER.part"; warn "wallpaper download failed; skipping"
  fi
  printf 'Wallpaper: "A hill covered with green grass", Wikimedia Commons, CC BY-SA 3.0\n%s\n' \
    "$WALLPAPER_PAGE" > "$WALLPAPER_DIR/CREDIT.txt"
fi

# --- Start menu ------------------------------------------------------------------------
say "Installing the Start menu"
mkdir -p "$BIN_DIR"
track "$BIN_DIR/xp-start-menu"
install -m 755 "$REPO/bin/xp-start-menu" "$BIN_DIR/xp-start-menu"
track "$BIN_DIR/xp-tray-screenshot"
install -m 755 "$REPO/bin/xp-tray-screenshot" "$BIN_DIR/xp-tray-screenshot"
track "$BIN_DIR/xp-super-key"
install -m 755 "$REPO/bin/xp-super-key" "$BIN_DIR/xp-super-key"
track "$BIN_DIR/xp-show-desktop"
install -m 755 "$REPO/bin/xp-show-desktop" "$BIN_DIR/xp-show-desktop"
track "$BIN_DIR/xp-quick-launch-icons"
install -m 755 "$REPO/bin/xp-quick-launch-icons" "$BIN_DIR/xp-quick-launch-icons"
track "$BIN_DIR/xp-session"
install -m 755 "$REPO/bin/xp-session" "$BIN_DIR/xp-session"
# Caja's "browser" entry is MATE-only; show it in XFCE menus too (not GNOME's)
if [ -f /usr/share/applications/caja-browser.desktop ]; then
  mkdir -p "$APPS_DIR"
  track "$APPS_DIR/caja-browser.desktop"
  sed 's/^OnlyShowIn=.*/OnlyShowIn=MATE;XFCE;/' /usr/share/applications/caja-browser.desktop \
    > "$APPS_DIR/caja-browser.desktop"
fi

# --- Taskbar styling and XP dropdowns (GTK 3), GTK 4 theme --------------------------------
say "Installing taskbar and dropdown styles"
mkdir -p "$XP_CONFIG/gtk-3.0"
track "$XP_CONFIG/gtk-3.0/xp-luna.css"
python3 "$REPO/tools/render-css.py" "$REPO/gtk/xp-luna.css.in" "$REPO/gtk/variants/$VARIANT.conf" "$HOME" \
  > "$XP_CONFIG/gtk-3.0/xp-luna.css"
# the Quick Launch icons live in the stylesheet too (also when only installing files)
python3 "$BIN_DIR/xp-quick-launch-icons" --no-restart || true
echo "$VARIANT" > "$XP_VARIANT_FILE"
# GTK 4 / libadwaita apps read ~/.config/gtk-4.0 instead of the theme setting:
# the theme's GTK 4 stylesheet, then fixes for the title bars these apps draw
mkdir -p "$XP_CONFIG/gtk-4.0"
track "$XP_CONFIG/gtk-4.0/xp-luna-gtk4.css"
install -m 644 "$REPO/gtk/xp-luna-gtk4.css" "$XP_CONFIG/gtk-4.0/xp-luna-gtk4.css"
{
  echo "/* Written by $XP_NAME's install.sh: the XP theme for GTK 4 apps, then xp-luna-gtk4.css */"
  if [ -e "$THEMES_DIR/$THEME_NAME/gtk-4.0/gtk.css" ]; then
    echo "@import url(\"$THEMES_DIR/$THEME_NAME/gtk-4.0/gtk.css\");"
  fi
  echo '@import url("xp-luna-gtk4.css");'
} > "$XP_DATA/gtk-4.0.css"
# the links earlier versions put there
for f in gtk.css assets; do
  case "$(readlink "$XP_CONFIG/gtk-4.0/$f" 2>/dev/null)" in "$THEMES_DIR"/*) rm -f "$XP_CONFIG/gtk-4.0/$f" ;; esac
done
# Both files are read in every desktop, so bin/xp-session turns them on at XFCE
# login (gtk-3.0/gtk.css loads xp-luna.css; gtk-4.0/gtk.css is the file above)
# and off at GNOME login (see below); here, for the desktop this runs in
case "${XDG_CURRENT_DESKTOP:-}" in
  *XFCE*) python3 "$BIN_DIR/xp-session" xfce ;;
  *) python3 "$BIN_DIR/xp-session" other ;;
esac
# GNOME on the same account: the XP styles off before GNOME starts any app
GNOME_UNIT="$XP_NAME-gnome.service"
if [ -e /usr/lib/systemd/user/gnome-session-pre.target ] && command -v systemctl >/dev/null; then
  mkdir -p "$XP_CONFIG/systemd/user"
  track "$XP_CONFIG/systemd/user/$GNOME_UNIT"
  cat > "$XP_CONFIG/systemd/user/$GNOME_UNIT" <<UNIT
[Unit]
Description=Keep the XP theme's styles to XFCE ($XP_NAME)
Before=gnome-session-pre.target

[Service]
Type=oneshot
ExecStart=/usr/bin/python3 %h/.local/bin/xp-session other

[Install]
WantedBy=gnome-session-pre.target
UNIT
  systemctl --user daemon-reload >/dev/null 2>&1
  systemctl --user enable "$GNOME_UNIT" >/dev/null 2>&1 ||
    warn "couldn't enable $GNOME_UNIT: the XP styles may show in GNOME apps too"
fi

# --- XFCE session settings (from the next login) ---------------------------------------------
# A marked block in ~/.xprofile, for XFCE sessions only:
# - The XP styles on for GTK apps (bin/xp-session; GNOME turns them off).
# - Ubuntu's gtk3-nocsd, if installed, strips the minimize/maximize/close buttons
#   from GTK 4 apps (Text Editor, Calculator, ...), which still draw their own
#   title bar, so it's kept off (it skips itself with GTK3_NOCSD_IGNORE=1).
# - XFCE's scaling only reaches GTK apps; Qt apps (ksnip, VLC, ...) need their own.
remove_xprofile_block() {
  [ -f "$XPROFILE" ] || return 0
  sed -i "/^$XPROFILE_BEGIN\$/,/^$XPROFILE_END\$/d" "$XPROFILE"
}
remove_xprofile_block
say "Session settings for XFCE (from the next login)"
{
  echo "$XPROFILE_BEGIN"
  echo '# XFCE sessions: the XP styles for GTK apps, no gtk3-nocsd (it hides GTK 4 apps'"'"' window buttons)'
  [ "$SCALE" = 2 ] && echo "# and Qt apps drawn at ${SCALE}x, as they don't follow XFCE's window scaling"
  echo 'case "${XDG_CURRENT_DESKTOP:-}${DESKTOP_SESSION:-}" in'
  echo '  *XFCE*|*xfce*)'
  echo '    export GTK3_NOCSD_IGNORE=1'
  echo "    python3 \"$BIN_DIR/xp-session\" xfce   # the XP styles on (GNOME turns them off)"
  [ "$SCALE" = 2 ] && echo "    export QT_SCALE_FACTOR=$SCALE"
  echo '    ;;'
  echo 'esac'
  echo "$XPROFILE_END"
} >> "$XPROFILE"

# --- Apply to XFCE ---------------------------------------------------------------------------
if [ "$APPLY" = 1 ]; then
  say "Applying settings to XFCE"
  # xfconf-query fails harmlessly on properties that don't exist yet, so the
  # settings step runs without errexit
  set +e
  # shellcheck source=lib/configure-xfce.sh
  . "$REPO/lib/configure-xfce.sh"
  set -e
  # reload the panel and desktop of this session (if they're running in it)
  if on_bus org.xfce.Panel; then xfce4-panel -r >/dev/null 2>&1 & fi
  if on_bus org.xfce.xfdesktop; then xfdesktop --reload >/dev/null 2>&1 & fi
fi

say "Done. Log out and back in once so every app picks up the new cursor and theme."
