#!/bin/sh
# Debian 13 does not package labwc-menu-generator. Keep a usable root menu.
if command -v labwc-menu-generator >/dev/null; then
  exec labwc-menu-generator -p -t foot
fi

cat <<'XML'
<openbox_pipe_menu>
  <item label="Terminal"><action name="Execute" command="foot" /></item>
  <item label="Applications"><action name="Execute" command="fuzzel" /></item>
  <item label="Files"><action name="Execute" command="foot nnn" /></item>
</openbox_pipe_menu>
XML
