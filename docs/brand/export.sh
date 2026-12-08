#!/usr/bin/env bash
# Export the editable SVG artwork using an already installed Chromium browser.
set -euo pipefail
ART_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
if [ -z "${CHROME:-}" ] && [ -x '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome' ]; then
  CHROME='/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'
fi
if [ -z "${CHROME:-}" ]; then
  for candidate in google-chrome chromium chromium-browser; do
    if command -v "$candidate" >/dev/null 2>&1; then
      CHROME="$(command -v "$candidate")"
      break
    fi
  done
fi
if [ -z "${CHROME:-}" ] || [ ! -x "$CHROME" ]; then
  printf '%s\n' 'Set CHROME to an installed Chrome or Chromium executable.' >&2
  exit 1
fi
PROFILE="$(mktemp -d "${TMPDIR:-/tmp}/teleos-art.XXXXXX")"
trap 'rm -rf "$PROFILE"' EXIT
render() {
  local name="$1" size="$2" background="$3"
  "$CHROME" --headless --disable-gpu --hide-scrollbars --no-first-run \
    --no-default-browser-check --disable-background-networking --disable-sync \
    --disable-extensions --disable-component-update --force-device-scale-factor=1 \
    --user-data-dir="$PROFILE/profile" --window-size="$size" \
    --default-background-color="$background" \
    --screenshot="$ART_DIR/$name.png" "file://$ART_DIR/$name.svg" \
    >"$PROFILE/browser.log" 2>&1 || { cat "$PROFILE/browser.log" >&2; return 1; }
  printf 'Exported %s.png\n' "$name"
}
render logo 256,256 00000000
render social-preview 1280,640 f4f1e9ff
