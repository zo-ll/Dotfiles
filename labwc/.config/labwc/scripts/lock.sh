#!/bin/sh
# Lock the screen. Behaviour flags live here; the look is in ~/.config/swaylock/config.
exec swaylock -f --show-failed-attempts --ignore-empty-password "$@"
