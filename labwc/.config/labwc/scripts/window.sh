#!/bin/sh
# Control the focused window from waybar.
# minimize/close: wlrctl (foreign-toplevel). maximize: labwc ignores external
# maximize requests, so send labwc's own Super+M (ToggleMaximize) with wtype.
case "$1" in
  minimize) wlrctl toplevel minimize state:active ;;
  close)    wlrctl toplevel close state:active ;;
  maximize) wtype -M logo -k m -m logo ;;
esac
