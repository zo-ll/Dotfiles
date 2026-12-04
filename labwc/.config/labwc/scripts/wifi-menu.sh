#!/usr/bin/env bash

notify() { notify-send 'Wi-Fi' "$1"; }
nm() { LC_ALL=C nmcli "$@"; }
popup=(fuzzel --dmenu --anchor=bottom-right --x-margin=8 --y-margin=8 --width=32)

# Keep repeated clicks from opening another picker or starting another connection.
exec 9>"${XDG_RUNTIME_DIR:?}/waybar-wifi.lock"
flock -n 9 || exit 0

if [[ $(nm radio wifi) == disabled ]]; then
  notify 'Wi-Fi is off.'
  exit 0
fi
if ! scan=$(nm --wait 10 -t -f IN-USE,SIGNAL,SECURITY,BSSID,SSID device wifi list); then
  notify 'NetworkManager could not list Wi-Fi networks.'
  exit 1
fi

rows=() bssids=() names=() securities=() active=()
declare -A seen=()
# Put the active network first. For duplicate names with the same security,
# show the active access point or the one with the strongest signal.
while IFS=: read -r line; do
  # Let read interpret nmcli's backslash escapes for colons and backslashes.
  IFS=: read -a fields <<< "$line"
  in_use=${fields[0]} signal=${fields[1]} security=${fields[2]}
  bssid=${fields[3]} ssid=${fields[4]}
  [[ -n $ssid && $bssid =~ ^([[:xdigit:]]{2}:){5}[[:xdigit:]]{2}$ ]] || continue
  key="$security:$ssid"
  [[ ${seen[$key]} ]] && continue
  seen[$key]=1

  display=${ssid//[[:cntrl:]]/?}
  if [[ $in_use == '*' ]]; then
    rows+=("$display  ·  Connected")
  else
    [[ -z $security || $security == '--' ]] && security=Open
    rows+=("$display  ·  $signal%  ·  $security")
  fi
  bssids+=("$bssid") names+=("$ssid") securities+=("$security") active+=("$in_use")
done < <(LC_ALL=C sort -t: -k1,1r -k2,2nr <<< "$scan")

if ((${#rows[@]} == 0)); then
  notify 'No Wi-Fi networks found.'
  exit 0
fi
pick=$(printf '%s\n' "${rows[@]}" | "${popup[@]}" --index --only-match --no-sort --lines=5 --minimal-lines --prompt 'Wi-Fi: ')
[[ $pick =~ ^[0-9]+$ ]] && ((pick < ${#rows[@]})) || exit 0
[[ ${active[pick]} == '*' ]] && exit 0

join=(--wait 30 device wifi connect "${bssids[pick]}")
security=${securities[pick]}
if [[ $security == Open || $security == OWE* ]]; then
  nm "${join[@]}" >/dev/null 2>&1 || notify 'Could not connect to the selected network.'
  exit 0
fi

# Try a saved profile first. Do not start a new secured connection until
# the user has entered a password.
while IFS=: read -r uuid type; do
  [[ $type == 802-11-wireless ]] || continue
  if [[ $(nm --escape no -g 802-11-wireless.ssid connection show uuid "$uuid") == "${names[pick]}" ]]; then
    nm "${join[@]}" >/dev/null 2>&1 && exit 0
    break
  fi
done < <(nm -t -f UUID,TYPE connection show)

if [[ $security == *802.1X* ]]; then
  notify 'Set up this enterprise network in Network Connections first.'
  exit 0
fi
password=$("${popup[@]}" --password --prompt-only='Wi-Fi password: ') || exit 0
[[ -n $password ]] || exit 0
# Supply the password on standard input, not as a command-line argument.
if ! printf '%s\n' "$password" | nm --ask "${join[@]}" >/dev/null 2>&1; then
  notify 'Could not connect. Check the Wi-Fi password and try again.'
fi
