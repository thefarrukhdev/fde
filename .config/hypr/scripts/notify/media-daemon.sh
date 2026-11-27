#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────────────────────
# notify/media-daemon.sh — Now Playing Track-Change Notification
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
source "$(dirname "$0")/lib.sh"

# ── Helpers ───────────────────────────────────────────────────────────────────
urldecode() {
    local encoded="$1"
    printf '%b' "${encoded//%/\\x}"
}

escape_pango() {
    local s="$1"
    s="${s//&/&amp;}"
    s="${s//</&lt;}"
    s="${s//>/&gt;}"
    printf '%s' "$s"
}

get_art_path() {
    local player="$1"
    local raw path
    raw=$(playerctl --player="$player" metadata mpris:artUrl 2>/dev/null || true)
    if [[ "$raw" == file://* ]]; then
        path=$(urldecode "${raw#file://}")
        [[ -f "$path" ]] && printf '%s' "$path"
    fi
}

fire_track_notification() {
    local title="$1"
    local artist="$2"
    local player="$3"
    local art_path icon body safe_title

    art_path=$(get_art_path "$player")
    icon="audio-x-generic"
    [[ -n "$art_path" ]] && icon="$art_path"

    if [[ -n "$artist" && -n "$player" ]]; then
        body="$(escape_pango "$artist")  ·  $(escape_pango "$player")"
    elif [[ -n "$artist" ]]; then
        body="$(escape_pango "$artist")"
    else
        body="$(escape_pango "$player")"
    fi

    safe_title=$(escape_pango "$title")
    notify_alert "$icon" "🎵  $safe_title" "$body" "low" "3000" "$NOTIFY_TAG_MEDIA"
}

# ── Main: Event Loop ──────────────────────────────────────────────────────────
last_title=""

playerctl --follow --format $'{{status}}\x1f{{title}}\x1f{{artist}}\x1f{{playerName}}' metadata 2>/dev/null \
    | while IFS=$'\x1f' read -r status title artist player; do
        [[ "$status" == "Playing" ]] || continue
        if [[ -n "$title" && "$title" != "$last_title" ]]; then
            fire_track_notification "$title" "$artist" "$player"
            last_title="$title"
        fi
    done
