#!/usr/bin/env bash
choice="$(printf '%s\n' Lock Logout Suspend Reboot Shutdown | fuzzel --dmenu --prompt 'Power: ' --lines 5)"
case "$choice" in
  Lock)     ~/.config/labwc/scripts/lock.sh ;;
  Logout)   labwc --exit ;;
  Suspend)  systemctl suspend ;;
  Reboot)   systemctl reboot ;;
  Shutdown) systemctl poweroff ;;
esac
