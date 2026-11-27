#!/usr/bin/env bash
set -euo pipefail

# Toggle Rofi: agar ochiq bo'lsa, yopamiz.
if pgrep -xu "$USER" rofi >/dev/null; then
    pkill -xu "$USER" rofi
    exit 0
fi

CHOICE=$(cliphist list | rofi -config ~/.config/rofi/config-cliphist.rasi -dmenu -p "📋 Clipboard" || true)

if [[ -n "$CHOICE" ]]; then
    printf '%s\n' "$CHOICE" | cliphist decode | wl-copy
fi
