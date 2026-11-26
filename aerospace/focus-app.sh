#!/bin/sh

app=$1
window_id=$(aerospace list-windows --monitor all --format '%{window-id}|%{app-name}' |
  awk -F '|' -v app="$app" '$2 == app { print $1; exit }')

if [ -n "$window_id" ]; then
  exec aerospace focus --window-id "$window_id"
fi

# Launch Services does not resolve the short name "Brain.fm" on this host.
if [ "$app" = "Brain.fm" ]; then
  exec open -a "/Applications/Brain.fm.app"
fi

exec open -a "$app"
