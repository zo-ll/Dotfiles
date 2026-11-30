#!/usr/bin/env bash
# labwc-setup.sh — install the labwc desktop on Fedora and link its configs.
#
# The configs are stow packages in this repo, one per app. In each package
# the look is a separate file from the behaviour:
#
#   labwc     rc.xml, autostart, environment, scripts/  |  themerc-override, autostart-theme
#   waybar    config.jsonc                              |  style.css
#   foot      foot.ini                                  |  theme.ini
#   fuzzel    fuzzel.ini                                |  theme.ini
#   mako      config                                    |  theme
#   swaylock  (flags in labwc/scripts/lock.sh)          |  config
#   gtk       settings.ini                              |  gtk.css
#   qt6ct     qt6ct.conf                                |  colors/Catppuccin-Mocha.conf
#   yazi      package.toml, shell.sh (loaded by ~/.bashrc) |  theme.toml
#
# Usage:
#   ./labwc-setup.sh              install packages, then link the configs
#   ./labwc-setup.sh --no-install link the configs only (skip dnf)

set -euo pipefail

INSTALL=1
for arg in "$@"; do
  case "$arg" in
    --no-install) INSTALL=0 ;;
    -h|--help) sed -n '2,20p' "$0"; exit 0 ;;
    *) echo "Unknown option: $arg" >&2; exit 1 ;;
  esac
done

if [[ $EUID -eq 0 ]]; then
  echo "Run this script as your normal user, not root. It uses sudo for dnf." >&2
  exit 1
fi

REPO="$(cd "$(dirname "$0")/.." && pwd)"
say() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }

# ---------------------------------------------------------------------------
# 1. Packages
# ---------------------------------------------------------------------------
PACKAGES=(
  # compositor and helpers (labwc-session adds the login-screen entry)
  labwc labwc-session labwc-menu-generator
  # login screen
  greetd tuigreet
  # terminal, panel, launcher, notifications, wallpaper
  foot waybar fuzzel mako swaybg
  # window control from waybar (minimize/close, and Super+M for maximize)
  wlrctl wtype
  # idle, lock, screen power, displays
  swayidle swaylock wlopm wlr-randr kanshi
  # screenshots and clipboard
  grim slurp wl-clipboard cliphist
  # tray applets and hardware keys
  blueman pavucontrol brightnessctl playerctl
  # portals (screen sharing, file pickers) and polkit agent
  xdg-desktop-portal-wlr xdg-desktop-portal-gtk lxqt-policykit
  # theme dependencies: GTK theme, icons, Qt palette tool
  adw-gtk3-theme papirus-icon-theme qt6ct
)

if [[ $INSTALL -eq 1 ]]; then
  say "Installing packages with dnf"
  sudo dnf install -y "${PACKAGES[@]}"
fi

if [[ ! -f /usr/share/wayland-sessions/labwc.desktop ]]; then
  say "WARNING: no labwc session file. Run: sudo dnf install labwc-session"
fi

# yazi is not in Fedora's repos: install the release binary into ~/.local/bin
# (https://github.com/sxyazi/yazi/releases), then run `ya pkg install` to fetch
# the flavor listed in yazi/.config/yazi/package.toml.
command -v yazi >/dev/null || say "NOTE: yazi is not installed (see comment above)"

# ---------------------------------------------------------------------------
# 2. Link the configs
# ---------------------------------------------------------------------------
# dotlink skips files that already exist and are not links into this repo.
# Move such files away first if you want the repo version.
say "Linking config packages"
bash "$REPO/scripts/dotlink" labwc waybar foot fuzzel mako swaylock gtk qt6ct yazi

GSET=org.gnome.desktop.interface
gsettings set $GSET gtk-theme 'adw-gtk3-dark'
gsettings set $GSET icon-theme 'Papirus-Dark'
gsettings set $GSET color-scheme 'prefer-dark'
gsettings set $GSET cursor-theme 'breeze_cursors'

cat <<'EOF'

Done. Log out, choose "labwc" on the login screen, and log in.

Main keys (Super = Windows key):
  Super+Return terminal          Super+D / Super+Space launcher
  Super+E      yazi              Super+V clipboard history
  Super+Q      close             Super+F fullscreen    Super+M maximize
  Super+Shift+M window with a 40px gap
  Super+H/K/J  master / stack top / stack bottom    Super+U unsnap
  Super+1..4   workspace         Super+Shift+1..4 move window there
  Super+L      lock              Super+Shift+E power menu
  Super+Shift+R reload config    Print / Shift+Print screenshot
  Super+G      Tekken 8 on the NVIDIA GPU

Window move/resize without a titlebar: Super+left drag / Super+right drag.
EOF
