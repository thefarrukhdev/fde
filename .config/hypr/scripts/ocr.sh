#!/usr/bin/env bash
# Select screen region -> extract text via tesseract -> copy to clipboard
set -euo pipefail

GEOM=$(slurp) || exit 0
[[ -n "$GEOM" ]] || exit 0

TEXT=$(grim -g "$GEOM" - | tesseract stdin stdout -l eng --psm 6 2>/dev/null | sed -e :a -e '/^\n*$/{$d;N;ba' -e '}' || true)

if [[ -n "${TEXT//[[:space:]]/}" ]]; then
    printf '%s' "$TEXT" | wl-copy
    notify-send "🔍 OCR Matn nusxalandi" "$TEXT" --urgency=low --expire-time=4000
else
    notify-send "🔍 OCR" "Tanlangan joydan matn topilmadi." --urgency=low --expire-time=2500
fi
