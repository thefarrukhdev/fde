#!/usr/bin/env bash
# Cycle or query ASUS power profile (Quiet / Balanced / Performance) via asusctl
set -euo pipefail
source "$(dirname "$0")/notify/lib.sh"

get_profile() {
    asusctl profile get 2>/dev/null | awk -F': ' '/Active profile:/ { print $2; exit }'
}

if [[ "${1:-}" == "--status" ]]; then
    prof=$(get_profile || true)
    case "$prof" in
        Quiet)       echo '{"text": "󰌪", "tooltip": "Quvvat rejimi: Quiet (Tejamkor)", "class": "quiet"}' ;;
        Balanced)    echo '{"text": "󰾅", "tooltip": "Quvvat rejimi: Balanced (Muvozanatli)", "class": "balanced"}' ;;
        Performance) echo '{"text": "󰓅", "tooltip": "Quvvat rejimi: Performance (Yuqori unumdorlik)", "class": "performance"}' ;;
        *)           echo '{"text": "", "class": "unknown"}' ;;
    esac
    exit 0
fi

if [[ "${1:-}" == "next" ]]; then
    asusctl profile next >/dev/null 2>&1 || true
    prof=$(get_profile || echo "Unknown")
    case "$prof" in
        Quiet)       icon="power-profile-power-saver-symbolic"; desc="Batareya tejash va sokin sovutish" ;;
        Balanced)    icon="power-profile-balanced-symbolic"; desc="Kundalik ish uchun muvozanatli rejim" ;;
        Performance) icon="power-profile-performance-symbolic"; desc="Maksimal unumdorlik va ventilyator" ;;
        *)           icon="preferences-system-power-symbolic"; desc="Rejim o'zgartirildi" ;;
    esac
    notify_alert "$icon" "⚡  Quvvat rejimi: $prof" "$desc" "low" "2200" "hypr-power-profile"
    pkill -RTMIN+9 -xu "$USER" waybar 2>/dev/null || true
fi
