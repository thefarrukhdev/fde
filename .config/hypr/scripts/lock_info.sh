#!/usr/bin/env bash
# Small text providers for hyprlock labels (cmd[update:N] lines in hyprlock.conf).
# Usage: lock_info.sh {eyebrow|date|greeting|battery|wifi|media|caps}
# Prints nothing when there is nothing to show, so the label disappears.
set -uo pipefail

esc() { local s="$1"; s="${s//&/&amp;}"; s="${s//</&lt;}"; s="${s//>/&gt;}"; printf '%s' "$s"; }

case "${1:-}" in
    date)
        days=(YAKSHANBA DUSHANBA SESHANBA CHORSHANBA PAYSHANBA JUMA SHANBA)
        months=(YANVAR FEVRAL MART APREL MAY IYUN IYUL AVGUST SENTABR OKTABR NOYABR DEKABR)
        printf '%s · %d %s' "${days[$(date +%w)]}" "$((10#$(date +%d)))" "${months[$((10#$(date +%m) - 1))]}"
        ;;
    eyebrow)
        printf '<span letter_spacing="3200">󰌾   %s</span>' "$("$0" date)"
        ;;
    greeting)
        h=$((10#$(date +%H)))
        if   (( h >= 5  && h < 11 )); then g="Xayrli tong"
        elif (( h >= 11 && h < 17 )); then g="Xayrli kun"
        elif (( h >= 17 && h < 23 )); then g="Xayrli kech"
        else g="Xayrli tun"; fi
        printf '%s, %s' "$g" "${USER^}"
        ;;
    battery)
        p=$(compgen -G '/sys/class/power_supply/BAT*' | head -n1) || exit 0
        [[ -n "$p" && -r "$p/capacity" ]] || exit 0
        cap=$(<"$p/capacity"); st=$(<"$p/status" 2>/dev/null || true)
        case "$st" in
            Charging) ico="󰂄" ;;
            Full|"Not charging") ico="󰚥" ;;
            *) if   (( cap <= 15 )); then ico="󰂎"; elif (( cap <= 30 )); then ico="󰁺"
               elif (( cap <= 50 )); then ico="󰁼"; elif (( cap <= 75 )); then ico="󰁾"
               elif (( cap <= 90 )); then ico="󰂀"; else ico="󰁹"; fi ;;
        esac
        printf '%s  %s%%' "$ico" "$cap"
        ;;
    wifi)
        command -v nmcli >/dev/null 2>&1 || exit 0
        out=$(nmcli -t -f TYPE,STATE dev 2>/dev/null || true)
        if   grep -q '^wifi:connected' <<<"$out";     then printf '󰖩  Wi‑Fi'
        elif grep -q '^ethernet:connected' <<<"$out"; then printf '󰈀  Ethernet'
        else printf '󰖪  Oflayn'; fi
        ;;
    media)
        command -v playerctl >/dev/null 2>&1 || exit 0
        st=$(playerctl status 2>/dev/null || true)
        [[ "$st" == "Playing" || "$st" == "Paused" ]] || exit 0
        ti=$(playerctl metadata xesam:title 2>/dev/null | tr '\n' ' ' | sed 's/[[:space:]]*$//')
        [[ -n "$ti" ]] || exit 0
        ar=$(playerctl metadata xesam:artist 2>/dev/null | tr '\n' ' ' | sed 's/[[:space:]]*$//')
        txt="$ti"; [[ -n "$ar" ]] && txt="$ar — $ti"
        (( ${#txt} > 48 )) && txt="${txt:0:47}…"
        if [[ "$st" == "Paused" ]]; then printf '󰏤  %s' "$(esc "$txt")"; else printf '󰐊  %s' "$(esc "$txt")"; fi
        ;;
    caps)
        if grep -q '^1$' /sys/class/leds/*capslock*/brightness 2>/dev/null; then
            printf '<span weight="600" letter_spacing="1800">CAPS LOCK YOQILGAN</span>'
        fi
        ;;
    *) echo "usage: lock_info.sh {eyebrow|date|greeting|battery|wifi|media|caps}" >&2; exit 2 ;;
esac
