#!/bin/sh
# Run by swayidle before suspend. Lock, then turn the screen off so labwc
# stops drawing on the NVIDIA GPU (it drives the panel in dGPU MUX mode).
# Without this, the NVIDIA driver's suspend step hangs and the laptop
# never wakes up. after-resume turns the screen back on.
"$HOME/.config/labwc/scripts/lock.sh"
sleep 0.5
wlopm --off '*'
