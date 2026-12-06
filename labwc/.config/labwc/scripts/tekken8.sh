#!/usr/bin/env bash
# tekken8.sh — start Tekken 8 (Steam app 1778820) on the NVIDIA GPU.
#
# The labwc session draws on the AMD iGPU. The NVIDIA GPU has no outputs.
# A game on the NVIDIA GPU renders there and copies frames to the iGPU
# (PRIME offload). DRI_PRIME=1 does not select the NVIDIA GPU for Vulkan;
# the __NV and __VK variables below do.
#
# Do not set __GLX_VENDOR_LIBRARY_NAME=nvidia. In hybrid mode XWayland runs on
# the AMD iGPU, so that value makes every GLX context request fail:
#   X Error ... BadValue (integer parameter out of range for operation),
#   GLX X_GLXCreateNewContext
# Steam then fails in its update window and does not start.
#
# The variables must be in the environment of the running Steam client.
# Steam starts the game as its child, so the game inherits them from Steam.
set -euo pipefail

APPID=1778820

steam_pid() { pgrep -x steam 2>/dev/null | head -1 || true; }

tell() { notify-send -a Tekken8 "$@" 2>/dev/null || printf '%s\n' "$@"; }

# Test that nvidia-smi works, not that it exists: it is a symlink and stays one.
# After a driver update the running kernel keeps the old module, so nvidia-smi
# fails with "Driver/library version mismatch" until a reboot, and Vulkan
# lists no NVIDIA device. Offload is impossible in that state.
if nvidia-smi -L >/dev/null 2>&1; then
  export __NV_PRIME_RENDER_OFFLOAD=1
  export __VK_LAYER_NV_optimus=NVIDIA_only
  unset __EGL_VENDOR_LIBRARY_FILENAMES
else
  tell "The NVIDIA driver is not ready; Tekken 8 will use the AMD iGPU and run slowly" \
    "$(nvidia-smi 2>&1 | tail -1)" \
    "A reboot after a driver update usually fixes this."
fi

pid="$(steam_pid)"
if [[ -z "$pid" ]]; then
  # Start Steam here, so that Steam has the offload variables.
  tell "Starting Steam"
  setsid steam >/dev/null 2>&1 &
  for _ in $(seq 1 60); do
    sleep 1
    pid="$(steam_pid)"
    [[ -n "$pid" ]] && break
  done
  [[ -n "$pid" ]] || { tell "Steam did not start"; exit 1; }
  sleep 6
else
  # Steam is already up. Check the environment it will pass to the game.
  if ! tr '\0' '\n' <"/proc/$pid/environ" 2>/dev/null | grep -qx '__NV_PRIME_RENDER_OFFLOAD=1'; then
    tell "Steam is already running without the NVIDIA offload" \
      "The game will use the AMD iGPU and run slowly." \
      "Restart Steam, or set this Steam launch option for TEKKEN 8:" \
      "__NV_PRIME_RENDER_OFFLOAD=1 __VK_LAYER_NV_optimus=NVIDIA_only %command%"
  fi
fi

exec steam -applaunch "$APPID"
