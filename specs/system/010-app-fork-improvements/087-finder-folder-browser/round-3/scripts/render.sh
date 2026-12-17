#!/usr/bin/env bash
# Renders every round-three mockup screen to PNG with headless Chrome.
# Headless mode opens no window, so nothing on the visible screen changes.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
OUT="$(cd "$HERE/../mockups" && pwd)"
CHROME="${CHROME:-/Applications/Google Chrome.app/Contents/MacOS/Google Chrome}"
PROFILE="$(mktemp -d "${TMPDIR:-/tmp}/r3-chrome.XXXXXX")"
trap 'rm -rf "$PROFILE"' EXIT

shoot() { # html png width height
  "$CHROME" --headless=new --disable-gpu --hide-scrollbars --no-first-run --no-default-browser-check \
    --user-data-dir="$PROFILE" --force-device-scale-factor=1 --window-size="$3,$4" \
    --virtual-time-budget=1500 --screenshot="$2" "file://$1" >/dev/null 2>&1
}

for dir in "$OUT"/*/; do
  [ -f "$dir/screens.txt" ] || continue
  while read -r key width height; do
    [ -n "$key" ] || continue
    h="${height:-800}"
    shoot "${dir}${key}.html" "${dir}${key}.png" "$width" "$h"
    echo "rendered ${dir##*/mockups/}${key}.png"
  done < "$dir/screens.txt"
done
