#!/usr/bin/env bash
# ~/.config/hypr/scripts/rofi_dropdown.sh — rofi wrapper that places the dropdown menus
# (Wi-Fi, Bluetooth) next to the bar, depending on the bar mode. All args go to rofi.
set -u
mode="$(cat "${XDG_CACHE_HOME:-$HOME/.cache}/fde/bar-mode" 2>/dev/null || echo top)"
extra=()
if [[ "$mode" == "left" ]]; then
    extra=(-theme-str 'window { location: southwest; anchor: southwest; x-offset: 66px; y-offset: -12px; }')
fi
exec rofi "${extra[@]}" "$@"
