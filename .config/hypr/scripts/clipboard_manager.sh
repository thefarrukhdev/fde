#!/usr/bin/env bash
set -uo pipefail

# Toggle Rofi: agar ochiq bo'lsa, yopamiz.
if pgrep -xu "$USER" rofi >/dev/null; then
    pkill -xu "$USER" rofi
    exit 0
fi

while true; do
    set +e
    CHOICE=$(cliphist list | rofi -config ~/.config/rofi/config-cliphist.rasi -dmenu -p "📋 Clipboard" -kb-custom-1 "Alt+Delete" -mesg "Enter: nusxalash  ·  Alt+Del: o'chirish")
    RC=$?
    set -e

    if [[ $RC -eq 10 && -n "$CHOICE" ]]; then
        printf '%s\n' "$CHOICE" | cliphist delete
        continue
    elif [[ $RC -eq 0 && -n "$CHOICE" ]]; then
        printf '%s\n' "$CHOICE" | cliphist decode | wl-copy
    fi
    break
done
