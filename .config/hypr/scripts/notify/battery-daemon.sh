#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────────────────────
# notify/battery-daemon.sh — Battery Level Monitor
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
source "$(dirname "$0")/lib.sh"

# ── Configuration ─────────────────────────────────────────────────────────────
detect_battery_device() {
    local preferred="/org/freedesktop/UPower/devices/battery_BAT1"
    if upower -i "$preferred" >/dev/null 2>&1; then
        echo "$preferred"
        return
    fi
    upower -e 2>/dev/null | grep -m1 '/devices/battery_' || echo "$preferred"
}

readonly BATTERY_DEVICE="$(detect_battery_device)"
readonly POLL_INTERVAL_SEC=60

# Alert thresholds (in %). Sorted ascending so lowest threshold wins on startup/resume.
declare -ra THRESHOLDS=(5 10 20)

# ── State ─────────────────────────────────────────────────────────────────────
last_notified_threshold=100

# ── Helpers ───────────────────────────────────────────────────────────────────
get_battery_percent() {
    upower -i "$BATTERY_DEVICE" 2>/dev/null \
        | awk '/percentage/ { gsub(/%/, "", $2); print int($2) }'
}

get_battery_state() {
    upower -i "$BATTERY_DEVICE" 2>/dev/null \
        | awk '/state/ { print $2 }'
}

fire_alert() {
    local pct="$1"
    if   (( pct <= 5  )); then
        notify_alert "battery-caution" \
            "🔴  Batareya KRITIK: ${pct}%" \
            "Darhol zaryadga ulang! Kompyuter o'chib ketishi mumkin." \
            "critical" 0 "$NOTIFY_TAG_BATTERY"
    elif (( pct <= 10 )); then
        notify_alert "battery-low" \
            "🟠  Batareya kam: ${pct}%" \
            "Tez orada zaryadga ulang!" \
            "critical" 8000 "$NOTIFY_TAG_BATTERY"
    else
        notify_alert "battery-caution" \
            "🟡  Batareya: ${pct}%" \
            "Zaryadga ulashni o'ylang." \
            "normal" 5000 "$NOTIFY_TAG_BATTERY"
    fi
}

# ── Main Loop ─────────────────────────────────────────────────────────────────
while true; do
    pct=$(get_battery_percent)
    state=$(get_battery_state)

    if [[ -z "$pct" || -z "$state" ]]; then
        sleep "$POLL_INTERVAL_SEC"
        continue
    fi

    # Reset state when charger is connected (including ASUS charge-limit pending-charge)
    if [[ "$state" == "charging" || "$state" == "fully-charged" || "$state" == "pending-charge" ]]; then
        last_notified_threshold=100
        sleep "$POLL_INTERVAL_SEC"
        continue
    fi

    if [[ "$state" == "discharging" ]]; then
        for threshold in "${THRESHOLDS[@]}"; do
            if (( pct <= threshold && last_notified_threshold > threshold )); then
                fire_alert "$pct"
                last_notified_threshold="$threshold"
                break
            fi
        done
    fi

    sleep "$POLL_INTERVAL_SEC"
done
