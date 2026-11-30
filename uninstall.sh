#!/usr/bin/env bash
# Undo install.sh: put back the settings saved before the first install and
# remove the files the installer added (files that already existed are kept).
#
#   curl -fsSL https://raw.githubusercontent.com/alexbennett/xfce-windows-xp/main/uninstall.sh | bash
set -euo pipefail

# Run as `curl ... | bash` there's no checkout next to this script, so fetch
# the repo (XP_REF: branch or tag, default main) and run uninstall.sh from there.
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
  exec bash "$src/uninstall.sh" "$@"
fi
REPO="$SELF_DIR"
# shellcheck source=lib/common.sh
. "$REPO/lib/common.sh"

[ -d "$XP_BACKUP" ] || die "no backup found at $XP_BACKUP; nothing to undo"

say "Restoring XFCE settings"
set +e   # xfconf-query fails harmlessly on properties that don't exist
for ch in $XP_CHANNELS; do
  if [ -f "$XP_BACKUP/xfconf/$ch.xml" ]; then
    python3 "$REPO/tools/xfconf-restore.py" "$ch" "$XP_BACKUP/xfconf/$ch.xml"
  elif [ -f "$XP_BACKUP/xfconf/$ch.absent" ]; then
    xfconf-query -c "$ch" -p / -r -R 2>/dev/null
  fi
done
set -e

say "Restoring app settings"
while read -r schema key val; do
  if [ -n "$schema" ]; then gsettings set "$schema" "$key" "$val" 2>/dev/null || true; fi
done < "$XP_BACKUP/gsettings"

say "Removing installed files"
# the screenshot camera in the tray (its autostart entry goes with the files)
pkill -f "^[^ ]*python3 $BIN_DIR/xp-tray-screenshot( |\$)" 2>/dev/null || true
pkill -f "^[^ ]*python3 $BIN_DIR/xp-super-key( |\$)" 2>/dev/null || true
# the service that keeps the XP styles out of GNOME (its file goes with the files)
systemctl --user disable "$XP_NAME-gnome.service" >/dev/null 2>&1 || true
if [ -f "$XP_MANIFEST" ]; then
  while IFS= read -r path; do
    case "$path" in "$HOME"/*) rm -rf "$path" ;; esac   # only ever inside $HOME
  done < "$XP_MANIFEST"
fi
# GTK 3: drop our import line; GTK 4 / launcher: put back what was there
if [ -f "$XP_CONFIG/gtk-3.0/gtk.css" ]; then
  grep -vxF '@import url("xp-luna.css");' "$XP_CONFIG/gtk-3.0/gtk.css" > "$XP_CONFIG/gtk-3.0/gtk.css.tmp" || true
  mv "$XP_CONFIG/gtk-3.0/gtk.css.tmp" "$XP_CONFIG/gtk-3.0/gtk.css"
  [ -s "$XP_CONFIG/gtk-3.0/gtk.css" ] || [ -e "$XP_BACKUP/config/gtk-3.0/gtk.css" ] || rm -f "$XP_CONFIG/gtk-3.0/gtk.css"
fi
for f in gtk-4.0/gtk.css gtk-4.0/assets xfce4/panel/launcher-1 xfce4/panel/launcher-9 xfce4/panel/launcher-10 xfce4/panel/launcher-11 xfce4/panel/launcher-12 xfce4/panel/launcher-13; do
  rm -rf "${XP_CONFIG:?}/$f"
  if [ -e "$XP_BACKUP/config/$f" ] || [ -L "$XP_BACKUP/config/$f" ]; then
    mkdir -p "$XP_CONFIG/$(dirname "$f")"
    cp -a "$XP_BACKUP/config/$f" "$XP_CONFIG/$f"
  fi
done

# Session block in ~/.xprofile (delete the file if nothing else is in it)
if [ -f "$XPROFILE" ]; then
  sed -i "/^$XPROFILE_BEGIN\$/,/^$XPROFILE_END\$/d" "$XPROFILE"
  [ -s "$XPROFILE" ] || rm -f "$XPROFILE"
fi

if on_bus org.xfce.Panel; then xfce4-panel -r >/dev/null 2>&1 & fi
rm -rf "$XP_DATA"
say "Done. Log out and back in to finish restoring the previous look."
# downloaded artwork and the repo copy (this script may be running from it)
rm -rf "$XP_CACHE"
