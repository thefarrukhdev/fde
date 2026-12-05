#!/usr/bin/env bash
# ~/.config/hypr/scripts/nightlight.sh — Toggle or query hyprsunset Night Light via live IPC
set -uo pipefail

readonly NIGHT_TEMP=4500
readonly DAY_TEMP=6500
readonly WARM_THRESHOLD=6000

current_temp() {
    local t
    t=$(hyprctl hyprsunset temperature 2>/dev/null | tr -dc '0-9')
    if [[ "$t" =~ ^[0-9]+$ ]]; then
        echo "$t"
    else
        echo "$DAY_TEMP"
    fi
}

is_warm() {
    pgrep -xu "$USER" hyprsunset >/dev/null && (( $(current_temp) < WARM_THRESHOLD ))
}

if [[ "${1:-}" == "--status" ]]; then
    is_warm && echo "true" || echo "false"
    exit 0
fi

if ! pgrep -xu "$USER" hyprsunset >/dev/null; then
    nohup hyprsunset >/dev/null 2>&1 &
    # Wait up to 2s for hyprsunset IPC socket instead of fixed sleep
    for _ in $(seq 1 20); do
        hyprctl hyprsunset temperature >/dev/null 2>&1 && break
        sleep 0.1
    done
fi

if is_warm; then
    hyprctl hyprsunset temperature "$DAY_TEMP" >/dev/null
    hyprctl hyprsunset identity >/dev/null
    notify-send "☀️ Kunduzgi rejim" "Ko'zni himoyalash (Night Light) o'chirildi" \
        --icon="weather-clear-symbolic" \
        --urgency=low \
        --expire-time=2000 \
        --hint="string:x-canonical-private-synchronous:hypr-nightlight"
else
    hyprctl hyprsunset temperature "$NIGHT_TEMP" >/dev/null
    notify-send "🌙 Tungi rejim" "Ko'zni himoyalash (Night Light) yoqildi (${NIGHT_TEMP}K)" \
        --icon="weather-clear-night-symbolic" \
        --urgency=low \
        --expire-time=2000 \
        --hint="string:x-canonical-private-synchronous:hypr-nightlight"
fi
