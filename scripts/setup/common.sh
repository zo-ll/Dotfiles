#!/usr/bin/env bash
# Shared installer. Each distro layer supplies package names and greeter defaults.

usage() {
  printf '%s\n' \
    'Usage: ./setup [--plan] [--no-login] [--with-dev]' \
    '       ./setup --config-only [--plan]' \
    'Provision a minimal, bootable Fedora 44, Arch, or Debian 13 system.' \
    '  --plan        Show changes without applying them.' \
    '  --no-login    Leave graphical login and the default boot target alone.' \
    '  --with-dev    Add Neovim, ripgrep, fd, fzf, and tmux.' \
    '  --config-only Link missing desktop configs and commands. Do not use sudo.'
}

die() { printf 'setup: %s\n' "$*" >&2; exit 1; }
step() { printf '\n==> %s\n' "$*"; }

load_distro() {
  local release=$1 arch=$2 ID='' VERSION_ID=''
  [[ $arch == x86_64 ]] || die "Unsupported architecture: $arch (expected x86_64)."
  [[ -r $release ]] || die "Cannot read $release."
  # shellcheck disable=SC1090
  source "$release"
  PLATFORM=${ID:-unknown}${VERSION_ID:+ $VERSION_ID}
  PACKAGE_REFRESH=()
  case "$ID:$VERSION_ID" in
    fedora:44)
      # shellcheck source=scripts/setup/fedora.sh
      source "$SETUP_REPO/scripts/setup/fedora.sh" ;;
    arch:*)
      # shellcheck source=scripts/setup/arch.sh
      source "$SETUP_REPO/scripts/setup/arch.sh" ;;
    debian:13)
      # shellcheck source=scripts/setup/debian.sh
      source "$SETUP_REPO/scripts/setup/debian.sh" ;;
    *) die "Unsupported distro: $PLATFORM. See README.md for supported releases." ;;
  esac
}

choose_login() {
  local config=$1 alias=$2 state
  LOGIN_ACTION=configure
  if (( NO_LOGIN )); then
    LOGIN_ACTION=skip
    return
  fi
  state=$(systemctl show display-manager.service -p LoadState --value 2>/dev/null) || state=
  if [[ -e $config || -L $config || -e $alias || -L $alias ||
    ( -n $state && $state != not-found ) ]]; then
    LOGIN_ACTION=keep
  fi
}

select_packages() {
  PACKAGES=(
    ca-certificates git curl
    labwc waybar foot fuzzel swaybg swayidle swaylock wlopm wlr-randr kanshi
    wl-clipboard cliphist grim slurp wtype xdg-utils xdg-user-dirs
    pipewire wireplumber alsa-utils pavucontrol playerctl
    bluez blueman brightnessctl udisks2
    xdg-desktop-portal xdg-desktop-portal-wlr xdg-desktop-portal-gtk lxqt-policykit
    fontconfig papirus-icon-theme qt6ct
    "${DISTRO_PACKAGES[@]}"
  )
  if [[ $LOGIN_ACTION == configure ]]; then PACKAGES+=("${LOGIN_PACKAGES[@]}"); fi
  if (( WITH_DEV )); then PACKAGES+=("${DEV_PACKAGES[@]}"); fi
  if [[ -n $NETWORK_UI_PACKAGE ]] && systemctl is-active --quiet NetworkManager.service; then
    PACKAGES+=("$NETWORK_UI_PACKAGE")
  fi
}

show_command() { printf '  '; printf '%q ' "$@"; printf '\n'; }

show_config_plan() {
  printf '%s\n' 'User config: link desktop dotfiles and commands; initialize missing theme links.'
}

show_plan() {
  printf 'Platform: %s (x86_64)\nPackage commands:\n' "$PLATFORM"
  if (( ${#PACKAGE_REFRESH[@]} )); then show_command "${PACKAGE_REFRESH[@]}"; fi
  show_command "${PACKAGE_COMMAND[@]}" "${PACKAGES[@]}"
  show_config_plan
  printf '%s\n' \
    'Audio: enable PipeWire and WirePlumber for the next user session.' \
    'Bluetooth: enable bluetooth.service at boot.' \
    'Network: keep the current network configuration and services.'
  if (( FONT_ARCHIVE )); then
    printf '%s\n' 'Font: install pinned JetBrainsMono Nerd Font in your home directory if missing.'
  fi
  case $LOGIN_ACTION in
    configure) printf '%s\n' 'Login: configure greetd with tuigreet, enable it, and set graphical.target.' ;;
    keep) printf '%s\n' 'Login: keep the existing greeter and boot target.' ;;
    skip) printf '%s\n' 'Login: skip changes (--no-login).' ;;
  esac
}

install_font() (
  (( FONT_ARCHIVE )) || return 0
  local dest tmp archive checksum
  dest=${XDG_DATA_HOME:-$HOME/.local/share}/fonts/dotfiles-jetbrains-mono
  if fc-list : family | grep -Fx 'JetBrainsMono Nerd Font' >/dev/null; then return; fi
  step 'JetBrainsMono Nerd Font'
  tmp=$(mktemp -d)
  trap 'rm -rf -- "$tmp"' EXIT
  archive=$tmp/font.zip
  checksum=76f05ff3ace48a464a6ca57977998784ff7bdbb65a6d915d7e401cd3927c493c
  curl -fL --retry 2 -o "$archive" \
    https://github.com/ryanoasis/nerd-fonts/releases/download/v3.4.0/JetBrainsMono.zip
  printf '%s  %s\n' "$checksum" "$archive" | sha256sum --check --status || die 'Font archive checksum failed.'
  unzip -q "$archive" JetBrainsMonoNerdFont-Regular.ttf JetBrainsMonoNerdFont-Bold.ttf OFL.txt -d "$tmp"
  mkdir -p -- "$dest"
  cp --update=none -- "$tmp"/*.ttf "$tmp/OFL.txt" "$dest/"
  fc-cache -f "$dest"
)

link_user_command() {
  local name=$1 dest=$HOME/.local/bin/$1
  if [[ -e $dest || -L $dest ]]; then return; fi
  mkdir -p -- "$HOME/.local/bin"
  ln -s -- "$SETUP_REPO/scripts/$name" "$dest"
}

setup_user_config() {
  REPO="$SETUP_REPO" TARGET="$HOME" bash "$SETUP_REPO/scripts/dotlink" --config-only \
    labwc waybar foot fuzzel mako swaylock gtk qt6ct yazi
  link_user_command theme
  link_user_command svc
  bash "$SETUP_REPO/scripts/theme" --init
}

render_greeter() {
  printf '%s\n' '# Installed by Dotfiles/setup.' '[terminal]' "vt = $GREETER_VT" '' \
    '[default_session]' 'command = "tuigreet --time --cmd labwc"' "user = \"$GREETER_USER\""
}

configure_login() (
  local config=/etc/greetd/config.toml tmp
  getent passwd "$GREETER_USER" >/dev/null || die "Missing package-provided greeter user: $GREETER_USER."
  [[ ! -L $config ]] || die "Refusing to replace a symlink: $config."
  tmp=$(mktemp)
  trap 'rm -f -- "$tmp"' EXIT
  render_greeter >"$tmp"
  if [[ -f $config ]]; then
    sudo cp --update=none -- "$config" "$config.before-dotfiles"
  fi
  sudo install -m 0644 -- "$tmp" "$config"
  sudo systemctl enable greetd.service
  sudo systemctl set-default graphical.target
)

require_user_config() {
  (( EUID != 0 )) || die 'Run as the user who will use the desktop, not root.'
  [[ ${XDG_CONFIG_HOME:-$HOME/.config} == "$HOME/.config" ]] || die "Unset XDG_CONFIG_HOME or set it to $HOME/.config."
}

setup_main() {
  local arg plan=0 config_only=0
  NO_LOGIN=0 WITH_DEV=0
  for arg in "$@"; do
    case $arg in
      --plan) plan=1 ;;
      --config-only) config_only=1 ;;
      --no-login) NO_LOGIN=1 ;;
      --with-dev) WITH_DEV=1 ;;
      -h|--help) usage; return ;;
      *) usage >&2; die "Unknown option: $arg." ;;
    esac
  done

  if (( config_only )); then
    (( NO_LOGIN == 0 && WITH_DEV == 0 )) || die '--config-only cannot be combined with --no-login or --with-dev.'
    show_config_plan
    if (( plan )); then return; fi
    require_user_config
    setup_user_config
    return
  fi

  load_distro /etc/os-release "$(uname -m)"
  choose_login /etc/greetd/config.toml /etc/systemd/system/display-manager.service
  select_packages
  show_plan
  if (( plan )); then return; fi

  require_user_config
  [[ -d /run/systemd/system ]] || die 'Run on a booted systemd host, not in a chroot or container.'
  command -v "$MANAGER" >/dev/null || die "Missing package manager: $MANAGER."
  command -v sudo >/dev/null || die 'Install sudo and give this account sudo access, then run setup again.'
  sudo -v

  step 'Packages'
  if (( ${#PACKAGE_REFRESH[@]} )); then "${PACKAGE_REFRESH[@]}"; fi
  "${PACKAGE_COMMAND[@]}" "${PACKAGES[@]}"
  install_font

  step 'Desktop configuration'
  setup_user_config
  step 'Services for the next boot or login'
  systemctl --user --no-reload enable pipewire.socket pipewire-pulse.socket wireplumber.service
  sudo systemctl enable bluetooth.service
  if [[ $LOGIN_ACTION == configure ]]; then configure_login; fi
  printf '\nSetup complete. Reboot or start a new login session to use the changes.\n'
  if [[ $LOGIN_ACTION != configure ]]; then
    printf '%s\n' 'Select labwc in your existing greeter, or run labwc from a local TTY.'
  fi
}
