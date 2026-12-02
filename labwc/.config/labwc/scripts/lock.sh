#!/bin/sh
# Lock the screen. Behaviour flags live here; the look is in ~/.config/swaylock/config.
on_battery() {
  power_state=$(busctl --system --timeout=2s get-property org.freedesktop.UPower \
    /org/freedesktop/UPower org.freedesktop.UPower OnBattery 2>/dev/null)
  case $power_state in
    'b true') return 0 ;;
    'b false') return 1 ;;
  esac

  # On systems without UPower, check the laptop battery directly.
  for battery in /sys/class/power_supply/BAT*/status; do
    [ -r "$battery" ] || continue
    if read -r status <"$battery" && [ "$status" = Discharging ]; then
      return 0
    fi
  done
  return 1
}

if [ "${1:-}" = --if-on-battery ]; then
  shift
  on_battery || exit 0
fi

exec swaylock -f --show-failed-attempts --ignore-empty-password "$@"
