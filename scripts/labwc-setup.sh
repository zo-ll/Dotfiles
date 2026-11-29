#!/usr/bin/env bash
# labwc-setup.sh — install labwc next to KDE Plasma on Fedora and write a
# starter configuration. It removes nothing. KDE keeps working.
#
# Usage:
#   ./labwc-setup.sh              install packages and write configs
#   ./labwc-setup.sh --no-install write configs only (skip dnf)
#   ./labwc-setup.sh --force      also replace an existing labwc portal config
#
# No theming: labwc, Waybar, fuzzel, mako and swaylock use their defaults.
#
# After it finishes: log out, pick "labwc" in the session menu of the
# login screen, and log in.

set -euo pipefail

INSTALL=1
FORCE=0
for arg in "$@"; do
  case "$arg" in
    --no-install) INSTALL=0 ;;
    --force) FORCE=1 ;;
    -h|--help) sed -n '2,12p' "$0"; exit 0 ;;
    *) echo "Unknown option: $arg" >&2; exit 1 ;;
  esac
done

if [[ $EUID -eq 0 ]]; then
  echo "Run this script as your normal user, not root. It uses sudo for dnf." >&2
  exit 1
fi

CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
LABWC="$CFG/labwc"
STAMP="$(date +%Y%m%d-%H%M%S)"

say() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }

# ---------------------------------------------------------------------------
# 1. Packages
# ---------------------------------------------------------------------------
PACKAGES=(
  # compositor and helpers
  # labwc-session is a separate package on Fedora. It writes
  # /usr/share/wayland-sessions/labwc.desktop. Without that file, the login
  # manager shows no labwc entry in the session menu.
  labwc labwc-session labwc-menu-generator labwc-tweaks
  # panel, launcher, notifications (Font Awesome gives the panel icons)
  waybar fuzzel mako fontawesome-fonts-all
  # idle, lock, screen power, displays
  swayidle swaylock wlopm wlr-randr kanshi
  # screenshots and clipboard
  grim slurp wl-clipboard cliphist
  # tray applets and hardware keys
  network-manager-applet blueman pavucontrol brightnessctl playerctl
  # portals (screen sharing, file pickers) and polkit agent
  xdg-desktop-portal-wlr xdg-desktop-portal-gtk lxqt-policykit
)

if [[ $INSTALL -eq 1 ]]; then
  say "Installing packages with dnf"
  sudo dnf install -y "${PACKAGES[@]}"
fi

# The login manager lists a session only when its .desktop file exists.
if [[ ! -f /usr/share/wayland-sessions/labwc.desktop && \
      ! -f /usr/local/share/wayland-sessions/labwc.desktop ]]; then
  say "WARNING: no labwc session file in /usr/share/wayland-sessions."
  say "The login screen will not list labwc. Run: sudo dnf install labwc-session"
fi

# ---------------------------------------------------------------------------
# 2. Detect local settings
# ---------------------------------------------------------------------------
KB_LAYOUT="$(localectl status 2>/dev/null | awk -F': ' '/X11 Layout/ {print $2}')"
KB_MODEL="$(localectl status 2>/dev/null | awk -F': ' '/X11 Model/ {print $2}')"
KB_OPTIONS="$(awk -F= '/^Options=/ {print $2}' "$CFG/kxkbrc" 2>/dev/null || true)"
KB_LAYOUT="${KB_LAYOUT:-us}"
KB_MODEL="${KB_MODEL:-pc105}"

TERMINAL=kitty; command -v kitty >/dev/null || TERMINAL=konsole
FILEMANAGER=dolphin
BROWSER=xdg-open

# ---------------------------------------------------------------------------
# 3. Back up an old labwc config
# ---------------------------------------------------------------------------
if [[ -d "$LABWC" ]]; then
  say "Backing up existing $LABWC to $LABWC.bak-$STAMP"
  mv "$LABWC" "$LABWC.bak-$STAMP"
fi
mkdir -p "$LABWC/scripts" "$LABWC/waybar"

# Write a file only if it is absent (or --force is set). Backs up on replace.
write_if_absent() {
  local path="$1"
  if [[ -e "$path" && $FORCE -eq 0 ]]; then
    say "Keeping existing $path"
    cat >/dev/null
    return
  fi
  [[ -e "$path" ]] && mv "$path" "$path.bak-$STAMP"
  mkdir -p "$(dirname "$path")"
  cat >"$path"
  say "Wrote $path"
}

# ---------------------------------------------------------------------------
# 4. labwc config
# ---------------------------------------------------------------------------
say "Writing labwc config to $LABWC"

cat >"$LABWC/environment" <<EOF
# Read by labwc at startup. Plain KEY=VALUE lines, no shell expansion.
XKB_DEFAULT_LAYOUT=$KB_LAYOUT
XKB_DEFAULT_MODEL=$KB_MODEL
XKB_DEFAULT_OPTIONS=$KB_OPTIONS

# Terminal used by fuzzel for terminal apps
TERMINAL=$TERMINAL

# Wayland for toolkits
MOZ_ENABLE_WAYLAND=1
QT_QPA_PLATFORM=wayland;xcb
ELECTRON_OZONE_PLATFORM_HINT=auto

# Hybrid GPU: wlroots normally drives the session on the AMD iGPU.
# The NVIDIA GPU has no outputs, so a game must render there and the frames
# are copied back (PRIME offload). DRI_PRIME=1 does not select the NVIDIA GPU
# for Vulkan. Uncomment the three lines below only if you want every app
# that honours them to render on the NVIDIA GPU. Super+G picks the NVIDIA
# GPU for Tekken 8 alone.
#__NV_PRIME_RENDER_OFFLOAD=1
#__VK_LAYER_NV_optimus=NVIDIA_only
#__GLX_VENDOR_LIBRARY_NAME=nvidia
EOF

cat >"$LABWC/autostart" <<EOF
# Sourced by labwc with sh at startup.

waybar -c "$LABWC/waybar/config.json" >/dev/null 2>&1 &
mako >/dev/null 2>&1 &
lxqt-policykit-agent >/dev/null 2>&1 &
nm-applet --indicator >/dev/null 2>&1 &
blueman-applet >/dev/null 2>&1 &
wl-paste --watch cliphist store >/dev/null 2>&1 &

swayidle -w \\
  timeout 300 'swaylock -f' \\
  timeout 600 'wlopm --off \\*' resume 'wlopm --on \\*' \\
  before-sleep 'swaylock -f' >/dev/null 2>&1 &

# Start kanshi only after you create ~/.config/kanshi/config (monitor profiles).
[ -f "$CFG/kanshi/config" ] && kanshi >/dev/null 2>&1 &
EOF

cat >"$LABWC/rc.xml" <<EOF
<?xml version="1.0"?>
<labwc_config>

  <core>
    <!-- Enable VRR while a window is in fullscreen mode. -->
    <adaptiveSync>fullscreen</adaptiveSync>
    <!-- Allow tearing in fullscreen when the game asks for it.
         'fullscreenForced' tears every fullscreen window: lower latency,
         no adaptive sync. Experimental with atomic mode setting. If you
         see artefacts, start labwc with WLR_DRM_NO_ATOMIC=1. -->
    <allowTearing>fullscreen</allowTearing>
  </core>

  <desktops number="4">
    <popupTime>500</popupTime>
  </desktops>

  <keyboard>
    <numlock>on</numlock>
    <repeatRate>25</repeatRate>
    <repeatDelay>600</repeatDelay>

    <!-- Keep the labwc defaults (Alt-Tab, Super-arrows snapping, Alt-F4 ...).
         The bindings below add to them or replace them. -->
    <default />

    <!-- Apps -->
    <keybind key="W-Return"><action name="Execute" command="$TERMINAL" /></keybind>
    <keybind key="W-d"><action name="Execute" command="fuzzel" /></keybind>
    <keybind key="W-space"><action name="Execute" command="fuzzel" /></keybind>
    <keybind key="W-e"><action name="Execute" command="$FILEMANAGER" /></keybind>
    <keybind key="W-b"><action name="Execute" command="$BROWSER https://" /></keybind>
    <keybind key="W-v"><action name="Execute" command="$LABWC/scripts/clipboard.sh" /></keybind>
    <keybind key="W-g"><action name="Execute" command="$LABWC/scripts/tekken8.sh" /></keybind>

    <!-- Session -->
    <keybind key="W-l"><action name="Execute" command="swaylock -f" /></keybind>
    <keybind key="W-S-e"><action name="Execute" command="$LABWC/scripts/power-menu.sh" /></keybind>
    <keybind key="W-S-r"><action name="Reconfigure" /></keybind>

    <!-- Windows -->
    <keybind key="W-q"><action name="Close" /></keybind>
    <keybind key="W-f"><action name="ToggleFullscreen" /></keybind>
    <keybind key="W-m"><action name="ToggleMaximize" /></keybind>
    <keybind key="W-n"><action name="Iconify" /></keybind>

    <!-- Workspaces -->
    <keybind key="W-1"><action name="GoToDesktop" to="1" /></keybind>
    <keybind key="W-2"><action name="GoToDesktop" to="2" /></keybind>
    <keybind key="W-3"><action name="GoToDesktop" to="3" /></keybind>
    <keybind key="W-4"><action name="GoToDesktop" to="4" /></keybind>
    <keybind key="W-S-1"><action name="SendToDesktop" to="1" follow="no" /></keybind>
    <keybind key="W-S-2"><action name="SendToDesktop" to="2" follow="no" /></keybind>
    <keybind key="W-S-3"><action name="SendToDesktop" to="3" follow="no" /></keybind>
    <keybind key="W-S-4"><action name="SendToDesktop" to="4" follow="no" /></keybind>
    <keybind key="C-W-Left"><action name="GoToDesktop" to="left" wrap="yes" /></keybind>
    <keybind key="C-W-Right"><action name="GoToDesktop" to="right" wrap="yes" /></keybind>

    <!-- Screenshots -->
    <keybind key="Print"><action name="Execute" command="$LABWC/scripts/screenshot.sh region" /></keybind>
    <keybind key="S-Print"><action name="Execute" command="$LABWC/scripts/screenshot.sh full" /></keybind>

    <!-- Hardware keys -->
    <keybind key="XF86AudioRaiseVolume"><action name="Execute" command="wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+" /></keybind>
    <keybind key="XF86AudioLowerVolume"><action name="Execute" command="wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-" /></keybind>
    <keybind key="XF86AudioMute"><action name="Execute" command="wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle" /></keybind>
    <keybind key="XF86AudioMicMute"><action name="Execute" command="wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle" /></keybind>
    <keybind key="XF86AudioPlay"><action name="Execute" command="playerctl play-pause" /></keybind>
    <keybind key="XF86AudioNext"><action name="Execute" command="playerctl next" /></keybind>
    <keybind key="XF86AudioPrev"><action name="Execute" command="playerctl previous" /></keybind>
    <keybind key="XF86MonBrightnessUp"><action name="Execute" command="brightnessctl set 5%+" /></keybind>
    <keybind key="XF86MonBrightnessDown"><action name="Execute" command="brightnessctl set 5%-" /></keybind>
  </keyboard>

  <libinput>
    <device category="touchpad">
      <naturalScroll>yes</naturalScroll>
      <tap>yes</tap>
      <disableWhileTyping>yes</disableWhileTyping>
    </device>
  </libinput>

</labwc_config>
EOF

cat >"$LABWC/menu.xml" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<openbox_menu>
  <!-- Right-click on the desktop. Lists installed apps dynamically. -->
  <menu id="root-menu" label="" execute="labwc-menu-generator -p -t $TERMINAL" />
</openbox_menu>
EOF

# ---------------------------------------------------------------------------
# 5. Helper scripts
# ---------------------------------------------------------------------------
cat >"$LABWC/scripts/power-menu.sh" <<'EOF'
#!/usr/bin/env bash
choice="$(printf '%s\n' Lock Logout Suspend Reboot Shutdown | fuzzel --dmenu --prompt 'Power: ' --lines 5)"
case "$choice" in
  Lock)     swaylock -f ;;
  Logout)   labwc --exit ;;
  Suspend)  systemctl suspend ;;
  Reboot)   systemctl reboot ;;
  Shutdown) systemctl poweroff ;;
esac
EOF

cat >"$LABWC/scripts/screenshot.sh" <<'EOF'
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
EOF

cat >"$LABWC/scripts/clipboard.sh" <<'EOF'
#!/usr/bin/env bash
cliphist list | fuzzel --dmenu --prompt 'Clipboard: ' | cliphist decode | wl-copy
EOF

cat >"$LABWC/scripts/tekken8.sh" <<'EOF'
#!/usr/bin/env bash
# tekken8.sh — start Tekken 8 (Steam app 1778820) on the NVIDIA GPU.
#
# The labwc session draws on the AMD iGPU. The NVIDIA GPU has no outputs.
# A game on the NVIDIA GPU renders there and copies frames to the iGPU
# (PRIME offload). DRI_PRIME=1 does not select the NVIDIA GPU for Vulkan;
# the three __NV/__GLX/__VK variables below do.
#
# The variables must be in the environment of the running Steam client.
# Steam starts the game as its child, so the game inherits them from Steam.
set -euo pipefail

APPID=1778820

if command -v nvidia-smi >/dev/null 2>&1; then
  export __NV_PRIME_RENDER_OFFLOAD=1
  export __VK_LAYER_NV_optimus=NVIDIA_only
  export __GLX_VENDOR_LIBRARY_NAME=nvidia
fi

steam_pid() { pgrep -x steam 2>/dev/null | head -1 || true; }

tell() { notify-send -a Tekken8 "$@" 2>/dev/null || printf '%s\n' "$@"; }

pid="$(steam_pid)"
if [[ -z "$pid" ]]; then
  # Start Steam here, so that Steam has the offload variables.
  tell "Starting Steam on the NVIDIA GPU"
  setsid steam >/dev/null 2>&1 &
  for _ in $(seq 1 60); do
    sleep 1
    pid="$(steam_pid)"
    [[ -n "$pid" ]] && break
  done
  [[ -n "$pid" ]] || { tell "Steam did not start"; exit 1; }
  sleep 6
else
  # Steam is already up. Check the environment it will pass to the game.
  if ! tr '\0' '\n' <"/proc/$pid/environ" 2>/dev/null | grep -qx '__NV_PRIME_RENDER_OFFLOAD=1'; then
    tell "Steam is already running without the NVIDIA offload" \
      "The game will use the AMD iGPU and run slowly." \
      "Restart Steam, or set this Steam launch option for TEKKEN 8:" \
      "__NV_PRIME_RENDER_OFFLOAD=1 __VK_LAYER_NV_optimus=NVIDIA_only __GLX_VENDOR_LIBRARY_NAME=nvidia %command%"
  fi
fi

exec steam -applaunch "$APPID"
EOF

chmod +x "$LABWC/scripts/"*.sh

# ---------------------------------------------------------------------------
# 6. Waybar (separate from ~/.config/waybar, which stays untouched)
# ---------------------------------------------------------------------------
cat >"$LABWC/waybar/config.json" <<EOF
{
  "layer": "top",
  "position": "top",
  "height": 30,
  "spacing": 4,
  "modules-left": ["custom/apps", "ext/workspaces", "wlr/taskbar"],
  "modules-center": ["clock"],
  "modules-right": ["power-profiles-daemon", "network", "pulseaudio", "backlight", "battery", "tray", "custom/power"],

  "custom/apps": {
    "format": "",
    "tooltip": false,
    "on-click": "fuzzel"
  },
  "ext/workspaces": {
    "format": "{name}",
    "on-click": "activate"
  },
  "wlr/taskbar": {
    "format": "{icon}",
    "icon-size": 18,
    "tooltip-format": "{title}",
    "on-click": "activate",
    "on-click-middle": "close",
    "on-click-right": "minimize-raise"
  },
  "clock": {
    "format": "{:%a %d %b  %H:%M}",
    "tooltip-format": "<tt>{calendar}</tt>"
  },
  "power-profiles-daemon": {
    "format": "{icon}",
    "format-icons": { "default": "", "performance": "", "balanced": "", "power-saver": "" }
  },
  "network": {
    "format-wifi": " {essid}",
    "format-ethernet": " wired",
    "format-disconnected": " off",
    "tooltip-format": "{ifname} {ipaddr}",
    "on-click": "$TERMINAL -e nmtui"
  },
  "pulseaudio": {
    "format": "{icon} {volume}%",
    "format-muted": " muted",
    "format-icons": { "default": ["", "", ""] },
    "on-click": "pavucontrol",
    "on-click-right": "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"
  },
  "backlight": {
    "format": " {percent}%",
    "on-scroll-up": "brightnessctl set 5%+",
    "on-scroll-down": "brightnessctl set 5%-"
  },
  "battery": {
    "states": { "warning": 25, "critical": 10 },
    "format": "{icon} {capacity}%",
    "format-charging": " {capacity}%",
    "format-icons": ["", "", "", "", ""]
  },
  "tray": { "spacing": 8 },
  "custom/power": {
    "format": "",
    "tooltip": false,
    "on-click": "$LABWC/scripts/power-menu.sh"
  }
}
EOF

# Waybar uses its default style (/etc/xdg/waybar/style.css).

# ---------------------------------------------------------------------------
# 7. Portals (written only if absent, unless --force)
# ---------------------------------------------------------------------------
# Portals: use the wlr backend for screenshots and screen sharing in labwc,
# and the GTK backend for everything else. KDE sessions are not affected.
#
# Do not set Inhibit=none here. Games ask the Inhibit portal to stop the idle
# timer. xdg-desktop-portal-gtk provides Inhibit; xdg-desktop-portal-wlr does
# not. With no backend, swayidle locks the screen 300 s into a match.
write_if_absent "$CFG/xdg-desktop-portal/labwc-portals.conf" <<'EOF'
[preferred]
default=gtk
org.freedesktop.impl.portal.ScreenCast=wlr
org.freedesktop.impl.portal.Screenshot=wlr
org.freedesktop.impl.portal.Inhibit=gtk
EOF

# ---------------------------------------------------------------------------
# Done
# ---------------------------------------------------------------------------
cat <<EOF

Done. Next steps:
  1. Log out of KDE.
  2. On the login screen, open the session menu and select "labwc".
  3. Log in.

Main keys (Super = Windows key):
  Super+Return terminal     Super+D / Super+Space launcher
  Super+E      files        Super+V clipboard history
  Super+G      Tekken 8 on the NVIDIA GPU (Steam app 1778820)
  Super+Q      close        Super+F fullscreen   Super+M maximize
  Super+1..4   workspace    Super+Shift+1..4 move window to workspace
  Super+L      lock         Super+Shift+E power menu
  Super+Shift+R reload config   Print / Shift+Print screenshot
  Alt+Tab      switch windows  Super+arrows snap window

Config: $LABWC
To undo: delete $LABWC and run: sudo dnf remove ${PACKAGES[0]}

Games:
  The session draws on the AMD iGPU. The NVIDIA GPU has no outputs.
  Super+G starts Tekken 8 on the NVIDIA GPU. It starts Steam too, when
  Steam is not running.
  Optional frame limit, as a Steam launch option for one game:
    __NV_PRIME_RENDER_OFFLOAD=1 __VK_LAYER_NV_optimus=NVIDIA_only \\
      gamescope -f -W 1920 -H 1080 -r 60 -- %command%
  (install gamescope: sudo dnf install gamescope)
  No HDR in labwc. Use the KDE session for HDR.
  Set <core><adaptiveSync> to no if VRR flickers.
EOF
