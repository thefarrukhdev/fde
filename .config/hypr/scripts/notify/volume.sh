#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────────────────────
# notify/volume.sh — Volume & Mic Mute OSD Notification
# ─────────────────────────────────────────────────────────────────────────────
# Usage : volume.sh <up|down|mute|mic-mute>
set -euo pipefail
source "$(dirname "$0")/lib.sh"

ACTION="${1:-}"
if [[ ! "$ACTION" =~ ^(up|down|mute|mic-mute)$ ]]; then
    echo "Usage: $(basename "$0") <up|down|mute|mic-mute>" >&2
    exit 1
fi

if [[ "$ACTION" == "mic-mute" ]]; then
    wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle
    mic_state=$(wpctl get-volume @DEFAULT_AUDIO_SOURCE@)
    if grep -q "MUTED" <<<"$mic_state"; then
        notify_alert "microphone-sensitivity-muted" "🎙️  Mikrofon o'chirildi" "Audio kirish (Mic) mute holatda" "low" "2000" "hypr-osd"
    else
        notify_alert "microphone-sensitivity-high" "🎙️  Mikrofon yoqildi" "Audio kirish (Mic) faol" "low" "2000" "hypr-osd"
    fi
    exit 0
fi

case "$ACTION" in
    up)   wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+ ;;
    down) wpctl set-volume       @DEFAULT_AUDIO_SINK@ 5%-  ;;
    mute) wpctl set-mute         @DEFAULT_AUDIO_SINK@ toggle ;;
esac

quickshell_osd_active() {
    systemctl --user is-active --quiet quickshell.service \
        || pgrep -fxu "$USER" '(/usr/bin/)?(qs|quickshell)(\s+(-c\s+default|-p\s+.*/\.config/quickshell/shell\.qml))?' >/dev/null 2>&1
}

raw_output=$(wpctl get-volume @DEFAULT_AUDIO_SINK@)
is_muted=$(grep -c "MUTED" <<<"$raw_output" || true)
vol=$(awk '{printf "%.0f", $2 * 100}' <<<"$raw_output")

if ! quickshell_osd_active; then
    if (( is_muted )); then
        notify_osd "audio-volume-muted" "🔇  Mute" 0
    else
        if   (( vol <= 30 )); then icon="audio-volume-low"
        elif (( vol <= 70 )); then icon="audio-volume-medium"
        else                       icon="audio-volume-high"
        fi
        notify_osd "$icon" "🔊  Ovoz" "$vol"
    fi
fi
