#!/usr/bin/env bash
# ~/.config/hypr/scripts/bar_mode.sh — switch Waybar between layouts.
#   bar_mode.sh toggle | top | left | status
# Layouts live in ~/.config/waybar/modes/<mode>/{config,style.css}; the chosen one is
# copied to ~/.config/waybar/ and Waybar is restarted (position can't change at runtime).
set -euo pipefail

DIR="${XDG_CONFIG_HOME:-$HOME/.config}/waybar"
STATE="${XDG_CACHE_HOME:-$HOME/.cache}/fde/bar-mode"
mkdir -p "$(dirname "$STATE")"

current() {
    if [[ -f "$STATE" ]]; then
        local m; m="$(<"$STATE")"; m="${m%%[[:space:]]*}"
        [[ "$m" == top || "$m" == left ]] && { printf '%s\n' "$m"; return; }
    fi
    grep -q '"position": *"left"' "$DIR/config" 2>/dev/null && echo left || echo top
}

apply() {
    local mode="$1"
    [[ -f "$DIR/modes/$mode/config" && -f "$DIR/modes/$mode/style.css" ]] || {
        echo "bar_mode.sh: modes/$mode is incomplete" >&2; exit 1; }
    install -m 644 "$DIR/modes/$mode/config"    "$DIR/config"
    install -m 644 "$DIR/modes/$mode/style.css" "$DIR/style.css"
    printf '%s\n' "$mode" > "$STATE"
    systemctl --user restart waybar
    command -v notify-send >/dev/null && notify-send -a bar -u low -t 2000 \
        "Panel: $([[ $mode == left ]] && echo 'chap' || echo 'tepa')" "Rejim almashtirildi" || true
}

case "${1:-toggle}" in
    toggle) [[ "$(current)" == left ]] && apply top || apply left ;;
    top|left) apply "$1" ;;
    status) current ;;
    *) echo "Usage: bar_mode.sh {toggle|top|left|status}" >&2; exit 2 ;;
esac
