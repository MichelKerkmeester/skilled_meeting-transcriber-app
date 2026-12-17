#!/bin/bash
# Renders every round-three frame to PNG with headless Chrome and a throwaway profile,
# so no window appears and the operator's own Chrome profile is never touched.
# Each page is shot tall, then trimmed to its last non-background row.
set -euo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
chrome="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
profile="$(mktemp -d)"
trap 'rm -rf "$profile"' EXIT
for html in "$here"/0*.html "$here"/index.html; do
  name="$(basename "$html" .html)"
  height=2400
  [ "$name" = index ] && height=9000
  "$chrome" --headless=new --disable-gpu --hide-scrollbars --no-first-run --no-default-browser-check \
    --user-data-dir="$profile" --allow-file-access-from-files --force-device-scale-factor=1 \
    --window-size=1336,"$height" --screenshot="$here/$name.png" "file://$html" >/dev/null 2>&1
  python3 "$here/build/trim.py" "$here/$name.png"
done
