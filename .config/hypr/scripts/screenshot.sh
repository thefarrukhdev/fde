#!/usr/bin/env bash
set -euo pipefail

DIR="$HOME/Pictures/Screenshots"
mkdir -p "$DIR"
FILE="$DIR/screenshot_$(date +%Y%m%d_%H%M%S).png"

GEOM=$(slurp) || exit 0
[[ -n "$GEOM" ]] || exit 0

if grim -g "$GEOM" "$FILE"; then
    wl-copy -t image/png < "$FILE"
    notify-send "📸 Screenshot" "Rasm saqlandi va nusxalandi!" -i "$FILE" -t 3000
else
    rm -f "$FILE"
    notify-send "❌ Xatolik" "Rasmga olishda xatolik yuz berdi." -t 3000
    exit 1
fi
