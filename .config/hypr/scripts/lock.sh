#!/usr/bin/env bash
# Lock session cleanly; pass --wipe to clear cliphist + Wayland selections, --wait before sleep
set -uo pipefail

wipe=false
wait_lock=false
for arg in "$@"; do
    case "$arg" in
        --wipe) wipe=true ;;
        --wait) wait_lock=true ;;
    esac
done

if $wipe; then
    "$HOME/.config/hypr/scripts/clipboard.py" wipe 2>/dev/null || cliphist wipe 2>/dev/null || true
    wl-copy --clear 2>/dev/null || true
    wl-copy --primary --clear 2>/dev/null || true
fi

# Make sure a wallpaper-based lock background exists (cheap no-op when it does)
"$HOME/.config/hypr/scripts/lock_bg.sh" --ensure >/dev/null 2>&1 || true

# Reset keyboard layout to English (index 0) so pam_faillock isn't triggered by RU/UZ layout
hyprctl switchxkblayout all 0 >/dev/null 2>&1 || true

if systemctl --user is-active --quiet hypridle.service || pgrep -xu "$USER" hypridle >/dev/null; then
    loginctl lock-session
elif ! pgrep -xu "$USER" hyprlock >/dev/null; then
    nohup hyprlock >/dev/null 2>&1 &
fi

if $wait_lock; then
    for _ in $(seq 1 25); do
        if pgrep -xu "$USER" hyprlock >/dev/null; then
            sleep 0.2
            break
        fi
        sleep 0.1
    done
fi
