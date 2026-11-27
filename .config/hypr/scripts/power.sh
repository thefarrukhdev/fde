#!/usr/bin/env bash
set -euo pipefail

LOCK_SCRIPT="$HOME/.config/hypr/scripts/lock.sh"

case "${1:-}" in
    lock)
        "$LOCK_SCRIPT"
        ;;
    exit)
        hyprctl dispatch 'hl.dsp.exit()'
        ;;
    suspend)
        "$LOCK_SCRIPT" --wait
        systemctl suspend
        ;;
    hibernate)
        "$LOCK_SCRIPT" --wait
        systemctl hibernate
        ;;
    reboot)
        systemctl reboot
        ;;
    shutdown)
        systemctl poweroff
        ;;
    *)
        echo "Usage: $0 {lock|exit|suspend|hibernate|reboot|shutdown}"
        exit 1
        ;;
esac
