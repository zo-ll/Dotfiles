#!/bin/sh
# Send a notification when the battery is discharging and gets to 10 % and 5 %.
# Started from autostart. Each level notifies once per discharge. Charging
# resets the levels.

INTERVAL=${INTERVAL:-30}
sent=100   # lowest level already notified in this discharge

bat=${BATTERY:-$(ls -d /sys/class/power_supply/BAT* 2>/dev/null | head -n 1)}
[ -n "$bat" ] || exit 0

while :; do
  cap=$(cat "$bat/capacity" 2>/dev/null)
  status=$(cat "$bat/status" 2>/dev/null)

  if [ "$status" = Discharging ] && [ -n "$cap" ]; then
    if [ "$cap" -le 5 ] && [ "$sent" -gt 5 ]; then
      notify-send -u critical -a battery -i battery-caution \
        "Battery at ${cap}%" "Connect the charger now."
      sent=5
    elif [ "$cap" -le 10 ] && [ "$sent" -gt 10 ]; then
      notify-send -u critical -a battery -i battery-low \
        "Battery at ${cap}%" "Connect the charger."
      sent=10
    fi
  else
    sent=100
  fi

  sleep "$INTERVAL"
done
