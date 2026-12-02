#!/usr/bin/env bash
# shellcheck shell=bash disable=SC2034
# Sourced by common.sh. No AUR or multilib packages.

MANAGER=pacman
# Install and update in one transaction. Arch does not support partial upgrades.
PACKAGE_COMMAND=(sudo pacman -Syu --needed)
LOGIN_PACKAGES=(greetd greetd-tuigreet)
GREETER_USER=greeter
GREETER_VT=1
FONT_ARCHIVE=0
NETWORK_UI_PACKAGE=
DEV_PACKAGES=(neovim ripgrep fd fzf tmux)
DISTRO_PACKAGES=(
  labwc-menu-generator mako
  mesa vulkan-radeon vulkan-intel xorg-xwayland qt6-wayland
  pipewire-audio pipewire-alsa pipewire-pulse libpulse alsa-ucm-conf rtkit
  dbus polkit libnotify glib2
  adw-gtk-theme breeze-cursors power-profiles-daemon
  ttf-jetbrains-mono-nerd yazi firefox
)
