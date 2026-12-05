#!/usr/bin/env bash
# Toggle screen recording using wf-recorder on focused monitor
set -euo pipefail

STATE_FILE="${XDG_RUNTIME_DIR:-/tmp}/hypr-wf-recorder.file"
OUT_DIR="$HOME/Videos/recordings"

if [[ "${1:-}" == "--status" ]]; then
    if pgrep -xu "$USER" wf-recorder >/dev/null; then
        echo '{"text": "󰑊 REC", "tooltip": "Ekran yozilmoqda (to'\''xtatish uchun bosing)", "class": "recording"}'
    else
        echo '{"text": "", "class": "idle"}'
    fi
    exit 0
fi

if pgrep -xu "$USER" wf-recorder >/dev/null; then
    pkill -INT -xu "$USER" wf-recorder || true
    for _ in $(seq 1 20); do
        pgrep -xu "$USER" wf-recorder >/dev/null || break
        sleep 0.1
    done
    pkill -RTMIN+8 -xu "$USER" waybar 2>/dev/null || true
    saved=""
    [[ -f "$STATE_FILE" ]] && saved=$(<"$STATE_FILE") && rm -f "$STATE_FILE"
    notify-send "🎬 Yozuv to'xtatildi" "Saqlandi: ${saved:-$OUT_DIR}" -t 4000
    exit 0
fi

mkdir -p "$OUT_DIR"
FILE="$OUT_DIR/recording_$(date +%Y%m%d_%H%M%S).mp4"
MON=$(hyprctl monitors -j | jq -r '.[] | select(.focused) | .name' | head -n1)
printf '%s' "$FILE" > "$STATE_FILE"

if [[ -n "$MON" ]]; then
    nohup wf-recorder -o "$MON" -f "$FILE" >/dev/null 2>&1 &
else
    nohup wf-recorder -f "$FILE" >/dev/null 2>&1 &
fi

sleep 0.2
pkill -RTMIN+8 -xu "$USER" waybar 2>/dev/null || true
notify-send "🔴 Ekran yozish boshlandi" "Monitor: ${MON:-default}\nTo'xtatish: SUPER+SHIFT+R" -t 3000
