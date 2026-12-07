#!/usr/bin/env bash
# ~/.config/hypr/scripts/wifi_toggle.sh — Toggle or query Wi-Fi radio via NetworkManager
set -euo pipefail
source "$(dirname "$0")/notify/lib.sh"

is_enabled() {
    [[ "$(nmcli -t -f WIFI radio 2>/dev/null || true)" == "enabled" ]]
}

if [[ "${1:-}" == "--status" ]]; then
    is_enabled && echo "true" || echo "false"
    exit 0
fi

if is_enabled; then
    nmcli radio wifi off
    notify_alert "network-wireless-offline-symbolic" "󰤭  Wi-Fi o'chirildi" "Simsiz tarmoq (Wi-Fi) o'chirildi" "low" "2000" "hypr-wifi"
else
    rfkill unblock wifi 2>/dev/null || true
    nmcli radio wifi on
    notify_alert "network-wireless-signal-excellent-symbolic" "󰤨  Wi-Fi yoqildi" "Simsiz tarmoq (Wi-Fi) yoqildi" "low" "2000" "hypr-wifi"
fi
