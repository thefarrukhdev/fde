#!/usr/bin/env bash
# ~/.config/hypr/scripts/netspeed.sh — live download speed in MB/s for Waybar (custom module).
#   (no args)   one text line per tick:  "󰇚  0.04 MB/s"   (horizontal bar)
#   --vertical  JSON with a stacked 2-line text (value / unit) for the left bar
# Fixed-width output so the bar never shifts while digits change.
set -u
INTERVAL=2
VERTICAL=0
[[ "${1:-}" == "--vertical" ]] && VERTICAL=1

rx_total() {
    awk 'NR > 2 {
        iface = $1; sub(":", "", iface)
        if (iface != "lo" && iface !~ /^(docker|veth|br-|virbr|tun|tap)/) sum += $2
    } END { printf "%d", sum }' /proc/net/dev
}

emit() { # emit <MB/s as float>
    if (( VERTICAL )); then
        awk -v d="$1" 'BEGIN { printf "{\"text\":\"%.2f\\n<span size=\\\"x-small\\\">MB/s</span>\",\"tooltip\":\"Yuklab olish: %.2f MB/s\"}\n", d, d }'
    else
        awk -v d="$1" 'BEGIN { printf "\xf3\xb0\x87\x9a %5.2f MB/s\n", d }'
    fi
}

prev="$(rx_total)"
emit 0
while sleep "$INTERVAL"; do
    cur="$(rx_total)"
    speed="$(awk -v c="$cur" -v p="$prev" -v i="$INTERVAL" 'BEGIN { d = (c - p) / i / 1048576; if (d < 0) d = 0; printf "%.4f", d }')"
    emit "$speed"
    prev="$cur"
done
