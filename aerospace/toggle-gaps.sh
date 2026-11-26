#!/bin/bash
set -euo pipefail

aerospace_bin="${AEROSPACE_BIN:-$HOME/.local/bin/aerospace}"
[[ -x "$aerospace_bin" ]] || { printf 'AeroSpace CLI not found: %s\n' "$aerospace_bin" >&2; exit 1; }
config="$("$aerospace_bin" config --config-path)"
current="$(grep -E '^[[:space:]]*outer\.(left|right)[[:space:]]*=.*monitor\.main[[:space:]]*=[[:space:]]*[0-9]+' "$config" | sed -E 's/.*monitor\.main[[:space:]]*=[[:space:]]*([0-9]+).*/\1/' | head -n 1 || true)"

case "$current" in
  100) next=500; autohide_menu_bar=true ;;
  500) next=100; autohide_menu_bar=false ;;
  *) printf 'Expected outer gaps of 100 or 500, found: %s\n' "$current" >&2; exit 1 ;;
esac

tmp="$(mktemp "${config}.tmp.XXXXXX")"
trap 'rm -f "$tmp"' EXIT
cp -p "$config" "$tmp"
NEXT="$next" perl -0pi -e 's/(outer\.(?:left|right)\s*=\s*\[\{\s*monitor\.main\s*=\s*)[0-9]+/$1$ENV{NEXT}/g' "$tmp"
mv "$tmp" "$config"
trap - EXIT

osascript -e "tell application \"System Events\" to set autohide menu bar of dock preferences to $autohide_menu_bar"
"$aerospace_bin" reload-config --no-gui
