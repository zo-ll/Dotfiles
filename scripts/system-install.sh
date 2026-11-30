#!/usr/bin/env bash
# system-install.sh — copy the system files in system/etc/ into /etc.
#
#   greetd/config.toml                          tuigreet login screen (layout + colour names)
#   vtrgb-<theme>                               console palettes (lines: R, G, B). The active
#                                               one is the link /etc/vtrgb-active, switched by
#                                               `theme <name> --system`
#   systemd/system/greetd.service.d/palette.conf loads /etc/vtrgb-active before tuigreet starts
#   vconsole.conf                               keymap and console font (Terminus ter-v20b)
#   udev/rules.d/61-amd-igpu.rules              /dev/dri/amd-igpu link (labwc in hybrid MUX mode)
#
# These are root-owned files, so they are copied (not linked). Existing files
# that differ are saved as <file>.bak-<timestamp> first.
# Needs: greetd tuigreet terminus-fonts-console (dnf).

set -euo pipefail
[[ $EUID -eq 0 ]] || exec sudo bash "$0" "$@"

SRC="$(cd "$(dirname "$0")/.." && pwd)/system/etc"
STAMP="$(date +%Y%m%d-%H%M%S)"

cd "$SRC"
find . -type f | sort | while read -r rel; do
  dst="/etc/${rel#./}"
  if [[ -f "$dst" ]] && cmp -s "$rel" "$dst"; then
    echo "same     $dst"
    continue
  fi
  [[ -f "$dst" ]] && cp -p "$dst" "$dst.bak-$STAMP"
  install -D -m 0644 "$rel" "$dst"
  echo "updated  $dst"
done

# First install: point the active palette at Catppuccin Mocha.
[[ -e /etc/vtrgb-active ]] || ln -sfn vtrgb-catppuccin-mocha /etc/vtrgb-active

systemctl daemon-reload
udevadm control --reload
udevadm trigger --subsystem-match=drm
setvtrgb /etc/vtrgb-active || true
echo "Done. The login screen uses the new files at its next start (log out or reboot)."
