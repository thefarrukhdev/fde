#!/usr/bin/env bash
# Idle screen handling for hypridle.
#   idle.sh dim <percent> [--battery]   dim, remembering the original brightness once
#   idle.sh off [--battery]             turn the display off
#   idle.sh resume                      display on, original brightness back
# With --battery the action only runs while the charger is unplugged.
set -euo pipefail

DEV=intel_backlight
STATE="${XDG_RUNTIME_DIR:?}/idle-brightness"

usage() {
    echo "usage: idle.sh {dim <percent>|off} [--battery] | resume" >&2
    exit 2
}

on_battery() {
    local supply
    for supply in /sys/class/power_supply/A*/online; do
        [[ -r $supply && $(<"$supply") == 1 ]] && return 1
    done
    return 0
}

dim() {
    local target=$1 current max
    current=$(brightnessctl -d "$DEV" g)
    max=$(brightnessctl -d "$DEV" m)
    (( current * 100 / max > target )) || return 0
    # Several listeners may dim in turn: only the first one saves the original.
    [[ -e $STATE ]] || printf '%s\n' "$current" > "$STATE"
    brightnessctl -q -d "$DEV" set "${target}%"
}

resume() {
    local claimed="$STATE.$$" saved
    hyprctl dispatch 'hl.dsp.dpms({action = "on"})' > /dev/null
    # Every listener calls resume at once; the atomic rename lets one restore.
    mv "$STATE" "$claimed" 2> /dev/null || return 0
    saved=$(<"$claimed")
    rm -f "$claimed"
    brightnessctl -q -d "$DEV" set "$saved"
}

case "${1:-}" in
    dim)
        [[ ${2:-} =~ ^[0-9]+$ ]] || usage
        if [[ ${3:-} == --battery ]] && ! on_battery; then exit 0; fi
        dim "$2"
        ;;
    off)
        if [[ ${2:-} == --battery ]] && ! on_battery; then exit 0; fi
        hyprctl dispatch 'hl.dsp.dpms({action = "off"})' > /dev/null
        ;;
    resume)
        resume
        ;;
    *)
        usage
        ;;
esac
