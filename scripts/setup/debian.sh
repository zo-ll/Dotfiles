#!/usr/bin/env bash
# shellcheck shell=bash disable=SC2034
# Sourced by common.sh. Package names are for Debian 13 (trixie) main.

MANAGER=apt-get
PACKAGE_REFRESH=(sudo apt-get update)
PACKAGE_COMMAND=(sudo apt-get install --no-install-recommends)
LOGIN_PACKAGES=(greetd tuigreet)
GREETER_USER=_greetd
GREETER_VT=7
FONT_ARCHIVE=1
NETWORK_UI_PACKAGE=
DEV_PACKAGES=(neovim ripgrep fd-find fzf tmux)
DISTRO_PACKAGES=(
  mako-notifier wlrctl
  libgl1-mesa-dri mesa-vulkan-drivers xwayland qt6-wayland
  pipewire-audio libspa-0.2-bluetooth pulseaudio-utils alsa-ucm-conf rtkit
  dbus-user-session dbus-bin polkitd libnotify-bin libglib2.0-bin
  breeze-cursor-theme power-profiles-daemon
  unzip nnn firefox-esr
)
