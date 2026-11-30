#!/usr/bin/env bash
# hdmi-watch.sh — in hybrid MUX mode, notify when a cable is connected to a
# port that is wired to the NVIDIA GPU (HDMI-A-1, DP-9). labwc does not use
# that GPU in hybrid mode, so these ports show nothing.
# Started from ~/.config/labwc/autostart. Does nothing in dGPU mode.
set -u

MUX=/sys/class/firmware-attributes/asus-armoury/attributes/gpu_mux_mode/current_value
NV_PCI=0000:01:00.0

[[ "$(cat "$MUX" 2>/dev/null)" == 1 ]] || exit 0

declare -A seen=()

check() {
  local s c port
  for s in /sys/bus/pci/devices/$NV_PCI/drm/card*/card*-*/status; do
    [[ -e $s ]] || continue
    c="$(basename "$(dirname "$s")")"
    port="${c#card*-}"
    [[ $port == Writeback* || $port == eDP* ]] && continue
    if [[ "$(cat "$s" 2>/dev/null)" == connected ]]; then
      if [[ -z ${seen[$port]:-} ]]; then
        seen[$port]=1
        notify-send -u critical -a "GPU mode" "$port does not work in hybrid mode" \
          "This port is wired to the NVIDIA GPU. Run 'gpu-mode dgpu' and reboot to use it. USB-C display ports work in hybrid mode."
      fi
    else
      unset "seen[$port]"
    fi
  done
}

check
udevadm monitor --udev --subsystem-match=drm 2>/dev/null | while read -r line; do
  [[ $line == *"/$NV_PCI/"* ]] && check
done
