#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────────────────────
# notify/brightness.sh — Brightness OSD Notification
# ─────────────────────────────────────────────────────────────────────────────
set -euo pipefail
source "$(dirname "$0")/lib.sh"

ACTION="${1:-}"
if [[ ! "$ACTION" =~ ^(up|down)$ ]]; then
    echo "Usage: $(basename "$0") <up|down>" >&2
    exit 1
fi

DEV_ARGS=()
if [[ -d /sys/class/backlight/intel_backlight ]]; then
    DEV_ARGS=(-d intel_backlight)
fi

case "$ACTION" in
    up)   brightnessctl "${DEV_ARGS[@]}" -e4 -n2 set 5%+ ;;
    down) brightnessctl "${DEV_ARGS[@]}" -e4 -n2 set 5%- ;;
esac

quickshell_osd_active() {
    systemctl --user is-active --quiet quickshell.service \
        || pgrep -fxu "$USER" '(/usr/bin/)?(qs|quickshell)(\s+(-c\s+default|-p\s+.*/\.config/quickshell/shell\.qml))?' >/dev/null 2>&1
}

if ! quickshell_osd_active; then
    current=$(brightnessctl "${DEV_ARGS[@]}" get)
    maximum=$(brightnessctl "${DEV_ARGS[@]}" max)
    pct=$(( current * 100 / maximum ))
    if (( current > 0 && pct == 0 )); then
        pct=1
    fi

    if   (( pct <= 20 )); then icon="display-brightness-low-symbolic"
    elif (( pct <= 70 )); then icon="display-brightness-medium-symbolic"
    else                       icon="display-brightness-high-symbolic"
    fi

    notify_osd "$icon" "🔆  Yorqinlik" "$pct"
fi
