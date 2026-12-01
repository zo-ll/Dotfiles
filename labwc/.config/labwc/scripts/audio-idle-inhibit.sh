#!/bin/sh
# Keep the screen awake while audio plays (for example a YouTube video).
# Started from autostart. When any audio output is RUNNING, it holds a logind
# "idle" inhibitor. swayidle sees the inhibitor and does not lock the screen
# or turn it off. A paused video stops the stream, so the idle timer runs again.
# Brave and Chromium do not send a Wayland idle inhibitor for video, so
# this script is necessary.

pid=

playing() {
  pactl list short sinks 2>/dev/null | awk '$NF == "RUNNING" { f = 1 } END { exit !f }'
}

inhibit_on() {
  [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null && return
  systemd-inhibit --what=idle --who=audio-idle-inhibit --why="Audio is playing" \
    --mode=block sleep infinity &
  pid=$!
}

inhibit_off() {
  [ -n "$pid" ] || return
  pkill -P "$pid" 2>/dev/null
  kill "$pid" 2>/dev/null
  pid=
}

update() {
  if playing; then inhibit_on; else inhibit_off; fi
}

# All state lives in the right side of the pipeline (one subshell).
# pactl subscribe stops if PipeWire restarts. Then wait and start again.
while :; do
  pactl subscribe 2>/dev/null | {
    trap 'inhibit_off; exit 0' INT TERM HUP
    update
    while read -r line; do
      case $line in
        *" on sink "*|*" on sink-input "*) update ;;
      esac
    done
    inhibit_off
  }
  sleep 2
done
