#!/usr/bin/env bash
# screenshot.sh region|full — save to ~/Pictures/Screenshots and copy to clipboard.
set -euo pipefail
dir="$(xdg-user-dir PICTURES 2>/dev/null || echo "$HOME/Pictures")/Screenshots"
mkdir -p "$dir"
file="$dir/$(date +%Y-%m-%d_%H-%M-%S).png"
if [[ "${1:-region}" == full ]]; then
  grim "$file"
else
  geom="$(slurp)" || exit 0
  grim -g "$geom" "$file"
fi
wl-copy <"$file"
notify-send -i "$file" "Screenshot saved" "$file" 2>/dev/null || true
