#!/usr/bin/env bash
# No package installs or service changes. All writes go into a temporary directory.
set -euo pipefail

SETUP_REPO="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
# shellcheck source=scripts/setup/common.sh
source "$SETUP_REPO/scripts/setup/common.sh"

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
export HOME=$tmp/home
unset XDG_CONFIG_HOME
mkdir "$HOME"

# Mock read-only systemctl calls. The tests do not invoke sudo.
# shellcheck disable=SC2032
systemctl() {
  case "$1" in
    show) printf '%s\n' "${display_load_state:-not-found}" ;;
    is-active) [[ ${network_active:-0} == 1 ]] ;;
    *) printf 'Unexpected systemctl command: %s\n' "$*" >&2; return 99 ;;
  esac
}

NO_LOGIN=0
WITH_DEV=0
config=$tmp/greetd.toml
alias=$tmp/display-manager.service

assert_in() {
  [[ $1 == *"$2"* ]] || die "Expected '$2' in '$1'."
}

assert_not_in() {
  [[ $1 != *"$2"* ]] || die "Unexpected '$2' in '$1'."
}

check_plan() {
  local id=$1 version=$2 cmd=$3 login_pkg=$4 greeter_user=$5
  printf 'ID=%s\nVERSION_ID="%s"\n' "$id" "$version" >"$tmp/os-release"
  load_distro "$tmp/os-release" x86_64
  choose_login "$config" "$alias"
  [[ $LOGIN_ACTION == configure ]]
  select_packages
  local output
  output=$(show_plan)
  assert_in "$output" "$cmd"
  assert_in " ${PACKAGES[*]} " " $login_pkg "
  assert_in " ${PACKAGES[*]} " ' labwc '
  assert_in " ${PACKAGES[*]} " ' wireplumber '
  assert_not_in " ${PACKAGES[*]} " ' neovim '
  assert_in "$(render_greeter)" "user = \"$greeter_user\""
  assert_in "$output" 'set graphical.target'
}

check_plan fedora 44 'sudo dnf install' tuigreet greetd
assert_in " ${PACKAGES[*]} " ' alsa-ucm '
assert_not_in " ${PACKAGES[*]} " ' NetworkManager-tui '
network_active=1
select_packages
assert_in " ${PACKAGES[*]} " ' NetworkManager-tui '
network_active=0
check_plan arch '' 'sudo pacman -Syu --needed' greetd-tuigreet greeter
check_plan debian 13 'sudo apt-get install --no-install-recommends' tuigreet _greetd
assert_in "$(show_plan)" 'sudo apt-get update'
assert_in "$(render_greeter)" 'vt = 7'

WITH_DEV=1
select_packages
assert_in " ${PACKAGES[*]} " ' neovim '

NO_LOGIN=1
choose_login "$config" "$alias"
[[ $LOGIN_ACTION == skip ]]
select_packages
assert_not_in " ${PACKAGES[*]} " ' greetd '
NO_LOGIN=0
touch "$config"
choose_login "$config" "$alias"
[[ $LOGIN_ACTION == keep ]]
rm "$config"

display_load_state=loaded
choose_login "$config" "$alias"
[[ $LOGIN_ACTION == keep ]]
display_load_state=not-found
ln -s missing "$alias"
choose_login "$config" "$alias"
[[ $LOGIN_ACTION == keep ]]
[[ -z $(find "$HOME" -mindepth 1 -print -quit) ]]

printf 'ID=ubuntu\nID_LIKE=debian\n' >"$tmp/os-release"
if error=$(load_distro "$tmp/os-release" x86_64 2>&1); then die 'Unexpected support for Ubuntu.'; fi
assert_in "$error" 'Unsupported distro: ubuntu'
if error=$(load_distro "$tmp/os-release" aarch64 2>&1); then die 'Unexpected support for aarch64.'; fi
assert_in "$error" 'Unsupported architecture: aarch64'

output=$("$SETUP_REPO/setup" --config-only --plan)
assert_in "$output" 'User config:'
assert_not_in "$output" 'Package commands:'
assert_not_in "$output" 'Login:'
[[ -z $(find "$HOME" -mindepth 1 -print -quit) ]]

mkdir -p "$HOME/.config/waybar" "$HOME/.config/foot" "$HOME/.local/bin"
printf 'my waybar\n' >"$HOME/.config/waybar/config.jsonc"
printf 'my theme\n' >"$HOME/.config/foot/theme.ini"
printf 'my command\n' >"$HOME/.local/bin/svc"
if (( EUID != 0 )); then
  "$SETUP_REPO/setup" --config-only >/dev/null
else
  setup_user_config >/dev/null
fi
[[ -L $HOME/.config/labwc/rc.xml ]]
[[ -L $HOME/.config/labwc/scripts/menu.sh ]]
[[ -f $HOME/.config/waybar/colors.css ]]
[[ -x $HOME/.local/bin/theme ]]
[[ ! -e $HOME/.local/share/applications ]]
[[ $(<"$HOME/.config/waybar/config.jsonc") == 'my waybar' ]]
[[ $(<"$HOME/.config/foot/theme.ini") == 'my theme' ]]
[[ $(<"$HOME/.local/bin/svc") == 'my command' ]]

snapshot() { find "$HOME" -printf '%p %l %T@\n' | sort; }
before=$(snapshot)
setup_user_config >/dev/null
[[ $(snapshot) == "$before" ]]

REPO="$SETUP_REPO" TARGET="$HOME" bash "$SETUP_REPO/scripts/dotlink" tmux >/dev/null
[[ -x $HOME/.config/tmux/scripts/tmux-switch-session-picker ]]
[[ ! -e $HOME/scripts && ! -e $HOME/tmux-switch-session-picker ]]

REPO="$SETUP_REPO" TARGET="$HOME" bash "$SETUP_REPO/scripts/dotlink" rex >/dev/null
[[ -L $HOME/.config/rex/init.lua ]]

printf 'Setup tests passed.\n'
