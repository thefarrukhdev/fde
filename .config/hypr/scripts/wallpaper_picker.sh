#!/usr/bin/env bash
set -u

pidfile="${XDG_RUNTIME_DIR:-/tmp}/hyprquickpaper.pid"
if [[ -s "$pidfile" ]]; then
    pid=$(<"$pidfile")
    if [[ "$pid" =~ ^[0-9]+$ ]] && kill -0 "$pid" 2>/dev/null && grep -qa 'hyprquickpaper' "/proc/$pid/cmdline" 2>/dev/null; then
        kill "$pid"
        rm -f "$pidfile"
        exit 0
    fi
fi

qs -n -p "$HOME/.config/quickshell/hyprquickpaper" >/dev/null 2>&1 &
echo $! > "$pidfile"
