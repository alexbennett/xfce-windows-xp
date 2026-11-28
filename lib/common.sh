# shellcheck shell=bash disable=SC2034
# Shared settings and helpers for install.sh and uninstall.sh
# (the variables are used by the scripts that source this file).

XP_NAME="xp-luna-xfce"
XP_VERSION="0"

XP_CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}"
XP_DATA="${XDG_DATA_HOME:-$HOME/.local/share}/$XP_NAME"
XP_CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/$XP_NAME"
XP_BACKUP="$XP_DATA/backup"           # state from before the first install
XP_MANIFEST="$XP_DATA/installed-paths" # files/folders the installer created

THEME_NAME="Windows XP Luna"         # install.sh sets it from the variant
# Colour variants (install.sh --variant): name -> GTK/window theme. Each has its
# taskbar colours in gtk/variants/<name>.conf. The last one used is remembered.
XP_VARIANTS="luna royale-noir"
XP_VARIANT_FILE="$XP_DATA/variant"
variant_theme() {
  case "$1" in
    luna) echo "Windows XP Luna" ;;
    royale-noir) echo "Windows XP Royale Dark" ;;
    *) return 1 ;;
  esac
}
ICON_NAME="Windows-XP"
CURSOR_NAME="ModernXP"

THEMES_DIR="$HOME/.themes"
ICONS_DIR="$HOME/.icons"
BIN_DIR="$HOME/.local/bin"
APPS_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
WALLPAPER_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/backgrounds/$XP_NAME"
WALLPAPER="$WALLPAPER_DIR/hills.jpg"

# Upstream artwork, pinned to the commits this release was tested with.
UPSTREAM_THEME_URL="https://github.com/B00merang-Project/Windows-XP.git"
UPSTREAM_THEME_REV="7637830906823af40a3cd7e7079be753d8b7d679"
UPSTREAM_ICONS_URL="https://github.com/B00merang-Artwork/Windows-XP.git"
UPSTREAM_ICONS_REV="24e95ad2b12c55dd11883ee7066525527d944039"
UPSTREAM_CURSOR_URL="https://github.com/na0miluv/modernXP-cursor-theme.git"
UPSTREAM_CURSOR_REV="daaff8f5b0095900b45baf88d230dfc4430bf342"
WALLPAPER_URL="https://upload.wikimedia.org/wikipedia/commons/2/25/A_hill_covered_with_green_grass.jpg"
WALLPAPER_PAGE="https://commons.wikimedia.org/wiki/File:A_hill_covered_with_green_grass.jpg"

# Login script for X sessions (GDM, LightDM and SDDM read it); the installer
# keeps one marked block in it for Qt scaling
XPROFILE="$HOME/.xprofile"
XPROFILE_BEGIN="# >>> $XP_NAME >>>"
XPROFILE_END="# <<< $XP_NAME <<<"

# xfconf channels the installer changes (backed up before the first install)
XP_CHANNELS="xsettings xfwm4 xfce4-panel xfce4-desktop xfce4-keyboard-shortcuts xfce4-power-manager"
XFCONF_XML_DIR="$XP_CONFIG/xfce4/xfconf/xfce-perchannel-xml"

# on_bus NAME: is NAME (e.g. org.xfce.Panel) running in this session?
# a screen locker xflock4 can use (XFCE's Lock Screen, Win+L, locking before sleep)
have_locker() {
  command -v xfce4-screensaver >/dev/null || command -v xscreensaver-command >/dev/null ||
    command -v light-locker-command >/dev/null ||
    [ -n "$(xfconf-query -c xfce4-session -p /general/LockCommand 2>/dev/null)" ]
}

on_bus() {
  gdbus call --session --dest org.freedesktop.DBus --object-path /org/freedesktop/DBus \
    --method org.freedesktop.DBus.NameHasOwner "$1" 2>/dev/null | grep -q true
}

say()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33mwarning:\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31merror:\033[0m %s\n' "$*" >&2; exit 1; }
