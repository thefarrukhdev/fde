#!/usr/bin/env bash
# Secure lock: wipe clipboard history + active Wayland selections before locking
set -uo pipefail

cliphist wipe 2>/dev/null || true
wl-copy --clear 2>/dev/null || true
wl-copy --primary --clear 2>/dev/null || true

if systemctl --user is-active --quiet hypridle.service || pgrep -xu "$USER" hypridle >/dev/null; then
    loginctl lock-session
elif ! pgrep -xu "$USER" hyprlock >/dev/null; then
    nohup hyprlock >/dev/null 2>&1 &
fi

if [[ "${1:-}" == "--wait" ]]; then
    for _ in $(seq 1 20); do
        if pgrep -xu "$USER" hyprlock >/dev/null; then
            sleep 0.2
            break
        fi
        sleep 0.1
    done
fi
