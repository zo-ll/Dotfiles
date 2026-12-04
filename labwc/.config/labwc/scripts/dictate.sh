#!/usr/bin/env bash
# Push-to-talk dictation for Wayland (labwc).
# Records the microphone while a fuzzel bar is open.
#   Enter: stop, transcribe with whisper.cpp, type the text into the focused window.
#   Esc:   cancel.
# Needs: pw-record, fuzzel, wtype, and whisper-cli on PATH (build whisper.cpp from
# source: Fedora's whisper-cpp rpm ships no CLI). Model: ggml-small.en.bin from
# https://huggingface.co/ggerganov/whisper.cpp in ~/.local/share/whisper/.
set -uo pipefail
export PATH="$HOME/.local/bin:$PATH"

MODEL="${DICTATE_MODEL:-$HOME/.local/share/whisper/ggml-small.en.bin}"
LANG_CODE="${DICTATE_LANG:-en}"
THREADS="${DICTATE_THREADS:-8}"
RUN_DIR="${XDG_RUNTIME_DIR:-/tmp}/dictate"
WAV="$RUN_DIR/rec.wav"
LOCK="$RUN_DIR/lock"

notify() { notify-send -a dictate -t 2000 "Dictate" "$1" 2>/dev/null || true; }

mkdir -p "$RUN_DIR"
exec 9>"$LOCK"
flock -n 9 || exit 0   # already running: ignore a second key press

[ -f "$MODEL" ] || { notify "Model not found: $MODEL"; exit 1; }
command -v whisper-cli >/dev/null || { notify "whisper-cli not found in ~/.local/bin or PATH"; exit 1; }

rm -f "$WAV"
pw-record --rate 16000 --channels 1 --format s16 "$WAV" &
REC_PID=$!
trap 'kill "$REC_PID" 2>/dev/null; rm -f "$WAV"' EXIT

printf 'Stop and type\n' | fuzzel --dmenu --lines 1 --width 30 --prompt '🎙 Recording… ' >/dev/null
CHOICE=$?

kill -INT "$REC_PID" 2>/dev/null
wait "$REC_PID" 2>/dev/null

[ "$CHOICE" -eq 0 ] || exit 0   # Esc: cancel

TEXT=$(whisper-cli -m "$MODEL" -f "$WAV" -l "$LANG_CODE" -t "$THREADS" -nt -np 2>/dev/null \
  | tr '\n' ' ' | sed -E 's/\[[A-Z_ ]+\]//g; s/\([^)]*\)//g; s/[[:space:]]+/ /g; s/^ //; s/ $//')

[ -n "$TEXT" ] || { notify "No speech detected"; exit 0; }

sleep 0.15   # let focus return to the previous window
wtype -- "$TEXT"
