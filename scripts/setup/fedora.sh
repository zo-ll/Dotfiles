#!/usr/bin/env bash
# shellcheck shell=bash disable=SC2034
# Sourced by common.sh. Package names are for stock Fedora repositories.

MANAGER=dnf
PACKAGE_COMMAND=(sudo dnf install)
LOGIN_PACKAGES=(greetd tuigreet)
GREETER_USER=greetd
GREETER_VT=1
FONT_ARCHIVE=1
NETWORK_UI_PACKAGE=NetworkManager-tui
DEV_PACKAGES=(neovim ripgrep fd-find fzf tmux)
DISTRO_PACKAGES=(
  labwc-session labwc-menu-generator mako wlrctl
  mesa-dri-drivers mesa-vulkan-drivers xorg-x11-server-Xwayland qt6-qtwayland
  pipewire-alsa pipewire-pulseaudio pulseaudio-utils alsa-ucm rtkit
  dbus-tools polkit libnotify glib2
  adw-gtk3-theme breeze-cursor-theme tuned-ppd
  unzip nnn firefox
)
