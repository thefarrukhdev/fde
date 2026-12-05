#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────────────────────
# notify/media-daemon.sh — Now Playing Track-Change Notification
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
source "$(dirname "$0")/lib.sh"

# Safe percent-decoding without printf '%b' interpreting backslashes (\n, \t, etc.)
urldecode() {
    local s="${1//+/ }" out="" hex
    while [[ "$s" =~ ^([^%]*)%([0-9a-fA-F]{2})(.*)$ ]]; do
        out+="${BASH_REMATCH[1]}"
        hex="${BASH_REMATCH[2]}"
        printf -v hex '\x'"$hex"
        out+="$hex"
        s="${BASH_REMATCH[3]}"
    done
    printf '%s%s' "$out" "$s"
}

escape_pango() {
    local s="$1"
    s="${s//&/&amp;}"
    s="${s//</&lt;}"
    s="${s//>/&gt;}"
    printf '%s' "$s"
}

resolve_art_path() {
    local raw="$1" path
    if [[ "$raw" == file://* ]]; then
        path=$(urldecode "${raw#file://}")
        [[ -f "$path" ]] && printf '%s' "$path"
    fi
}

fire_track_notification() {
    local title="$1" artist="$2" player="$3" art_url="$4"
    local art_path icon body safe_title

    art_path=$(resolve_art_path "$art_url")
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

# Track last notified track + art per player to handle late-arriving mpris:artUrl cleanly
declare -A last_track_by_player=()
declare -A last_art_by_player=()

playerctl --follow --format $'{{status}}\x1f{{title}}\x1f{{artist}}\x1f{{playerName}}\x1f{{mpris:artUrl}}' metadata 2>/dev/null \
    | while IFS=$'\x1f' read -r status title artist player art_url; do
        [[ "$status" == "Playing" && -n "$title" && -n "$player" ]] || continue
        pgrep -xu "$USER" hyprlock >/dev/null && continue

        prev_track="${last_track_by_player[$player]:-}"
        prev_art="${last_art_by_player[$player]:-}"

        if [[ "$title" != "$prev_track" ]]; then
            fire_track_notification "$title" "$artist" "$player" "$art_url"
            last_track_by_player["$player"]="$title"
            last_art_by_player["$player"]="$art_url"
        elif [[ -n "$art_url" && -z "$prev_art" ]]; then
            # Update the in-place notification if artwork arrived slightly after title
            fire_track_notification "$title" "$artist" "$player" "$art_url"
            last_art_by_player["$player"]="$art_url"
        fi
    done
