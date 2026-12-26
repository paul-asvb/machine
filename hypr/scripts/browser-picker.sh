#!/usr/bin/env bash
# Browser picker: registered as the default web browser (see
# applications/browser-picker.desktop), so every link opened from another app
# lands here and you pick which browser handles it via rofi.
#
# Browsers are auto-detected: any installed .desktop file that handles
# x-scheme-handler/https is offered.

url="${1:-}"
self="browser-picker.desktop"

declare -A ids=()
names=()

# User entries first so they override system ones with the same id.
for dir in "${XDG_DATA_HOME:-$HOME/.local/share}/applications" /usr/local/share/applications /usr/share/applications; do
  [ -d "$dir" ] || continue
  for f in "$dir"/*.desktop; do
    [ -f "$f" ] || continue
    id="$(basename "$f")"
    [ "$id" = "$self" ] && continue
    # Skip ids already seen in a higher-priority dir.
    for seen in "${ids[@]}"; do [ "$seen" = "$id" ] && continue 2; done
    # Only look at the main [Desktop Entry] section, not actions.
    entry="$(awk '/^\[/{main=($0=="[Desktop Entry]")} main' "$f")"
    grep -q '^MimeType=.*x-scheme-handler/https' <<<"$entry" || continue
    grep -qi '^NoDisplay=true' <<<"$entry" && continue
    name="$(grep -m1 '^Name=' <<<"$entry" | cut -d= -f2-)"
    [ -n "$name" ] || name="$id"
    ids["$name"]="$id"
    names+=("$name")
  done
done

if [ "${#names[@]}" -eq 0 ]; then
  notify-send "Browser picker" "No browsers found" 2>/dev/null
  exit 1
fi

prompt="Open with"
[ -n "$url" ] && prompt="Open $(cut -c1-60 <<<"$url")"

chosen=$(printf '%s\n' "${names[@]}" | rofi -dmenu -i -p "$prompt" -theme-str 'window {width: 500px;}')
[ -n "$chosen" ] || exit 0

id="${ids[$chosen]}"
if [ -n "$url" ]; then
  exec gtk-launch "${id%.desktop}" "$url"
else
  exec gtk-launch "${id%.desktop}"
fi
