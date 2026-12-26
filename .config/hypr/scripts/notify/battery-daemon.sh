#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────────────────────
# notify/battery-daemon.sh — Battery Level Monitor (single upower call per tick)
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
source "$(dirname "$0")/lib.sh"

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
readonly ALERT_SOUND="/usr/share/sounds/freedesktop/stereo/dialog-warning.oga"

# Alert thresholds (in %). Sorted ascending so lowest threshold wins on startup/resume.
declare -ra THRESHOLDS=(5 10 20 30)
last_notified_threshold=100

fire_alert() {
    local pct="$1"
    if (( pct <= 5 )); then
        notify_alert "battery-caution" \
            "🔴  Batareya KRITIK: ${pct}%" \
            "Darhol zaryadga ulang! Kompyuter o'chib ketishi mumkin." \
            "critical" 0 "$NOTIFY_TAG_BATTERY"
    elif (( pct <= 10 )); then
        notify_alert "battery-low" \
            "🟠  Batareya kam: ${pct}%" \
            "Tez orada zaryadga ulang!" \
            "critical" 8000 "$NOTIFY_TAG_BATTERY"
    elif (( pct <= 20 )); then
        notify_alert "battery-caution" \
            "🟡  Batareya: ${pct}%" \
            "Zaryadga ulashni o'ylang." \
            "normal" 5000 "$NOTIFY_TAG_BATTERY"
    else
        # 30%: plug-in reminder. Stays on screen and chimes so it is not missed.
        notify_alert "battery-caution" \
            "🔌  Batareya: ${pct}%" \
            "Zaryadkani ulang." \
            "critical" 0 "$NOTIFY_TAG_BATTERY"
        # Yellow wave over Waybar (quickshell/WaybarWeather.qml), if the shell runs.
        timeout 3 qs ipc call weather pulse low >/dev/null 2>&1 || true
        timeout 5 paplay "$ALERT_SOUND" >/dev/null 2>&1 || true
    fi
}

while true; do
    info=$(upower -i "$BATTERY_DEVICE" 2>/dev/null || true)
    pct=$(awk '/percentage:/ { gsub(/%/, "", $2); print int($2); exit }' <<<"$info")
    state=$(awk '/state:/ { print $2; exit }' <<<"$info")

    if [[ -z "$pct" || -z "$state" ]]; then
        sleep "$POLL_INTERVAL_SEC"
        continue
    fi

    # Reset state when charging or charged above threshold hysteresis (+2%)
    if [[ "$state" == "charging" || "$state" == "fully-charged" ]]; then
        # Replace a still-visible low-battery alert (same tag) once the charger is in.
        if (( last_notified_threshold < 100 )); then
            notify_alert "battery-good-charging" \
                "⚡  Zaryadlanmoqda: ${pct}%" "" \
                "low" 3000 "$NOTIFY_TAG_BATTERY"
        fi
        last_notified_threshold=100
        sleep "$POLL_INTERVAL_SEC"
        continue
    elif [[ "$state" == "pending-charge" && "$pct" -gt $(( last_notified_threshold + 2 )) ]]; then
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
