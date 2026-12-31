#!/usr/bin/env bash
set -euo pipefail

PRESETS_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/fde-presets"
CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/fde"
MODE_FILE="$CACHE_DIR/theme-mode"
LOCK_FILE="${XDG_RUNTIME_DIR:-/tmp}/fde-theme.lock"

mkdir -p "$CACHE_DIR"

exec 9>"$LOCK_FILE"
flock 9

notify_theme() {
    local title="$1"
    local body="$2"
    if command -v notify-send >/dev/null 2>&1; then
        notify-send -u low -t 2500 -a "fde-theme" "$title" "$body" >/dev/null 2>&1 || true
    fi
}

current_mode() {
    if [[ -f "$MODE_FILE" ]]; then
        local m
        m=$(<"$MODE_FILE")
        m="${m%%[[:space:]]*}"
        case "$m" in
            matugen|midnight-slate) printf '%s\n' "$m"; return 0 ;;
        esac
    fi
    printf 'midnight-slate\n'
}

resolve_wallpaper() {
    local candidate="${1:-}"
    if [[ -z "$candidate" && -f "$HOME/.cache/hyprquickpaper/last-wallpaper" ]]; then
        candidate=$(<"$HOME/.cache/hyprquickpaper/last-wallpaper")
    fi
    if [[ -z "$candidate" && -f "$HOME/.config/waypaper/config.ini" ]]; then
        candidate=$(awk -F' = ' '/^wallpaper = /{print $2; exit}' "$HOME/.config/waypaper/config.ini")
        candidate="${candidate/#\~/$HOME}"
    fi
    if [[ -z "$candidate" || ! -f "$candidate" ]]; then
        candidate=$(find "$HOME/Pictures/Wallpapers" -maxdepth 2 -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) 2>/dev/null | sort | head -n 1 || true)
    fi

    if [[ -n "$candidate" && "${candidate,,}" =~ \.(mp4|mkv|webm|mov)$ ]]; then
        local frame="$HOME/.cache/hyprquickpaper/gif-frames/$(basename "${candidate%.*}").png"
        if [[ ! -f "$frame" ]] && command -v ffmpeg >/dev/null 2>&1; then
            mkdir -p "$(dirname "$frame")"
            ffmpeg -nostdin -loglevel error -y -i "$candidate" -frames:v 1 "$frame" 2>/dev/null || true
        fi
        [[ -f "$frame" ]] && candidate="$frame"
    fi

    printf '%s\n' "$candidate"
}

sync_kvantum() {
    # Kvantum (Dolphin and every other Qt app) is static SVG: recolour it from the active palette.
    local sync="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/kvantum_sync.py"
    [[ -x "$sync" ]] && "$sync" >/dev/null 2>&1 || true
}

sync_keyboard() {
    # Keyboard backlight follows the palette (see kbd_sync.py; opt out: touch ~/.config/fde-presets/kbd-sync.off).
    # Runs in the background and without our flock fd, so a theme switch never waits for OpenRGB.
    local sync="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/kbd_sync.py"
    [[ -x "$sync" ]] && { "$sync" 9>&- >>"$CACHE_DIR/kbd-sync.log" 2>&1 & } || true
}

reload_apps() {
    sync_kvantum
    sync_keyboard
    command -v hyprctl >/dev/null 2>&1 && hyprctl reload >/dev/null 2>&1 || true
    pkill -SIGUSR1 -x kitty >/dev/null 2>&1 || true
    pkill -SIGUSR2 -x waybar >/dev/null 2>&1 || true
    command -v swaync-client >/dev/null 2>&1 && swaync-client -rs >/dev/null 2>&1 || true
    pkill -USR2 -x btop >/dev/null 2>&1 || true
}

apply_preset() {
    local preset="${1:-midnight-slate}"
    local src="$PRESETS_DIR/$preset"
    local cfg="${XDG_CONFIG_HOME:-$HOME/.config}"

    if [[ ! -d "$src" ]]; then
        echo "theme.sh: unknown preset '$preset' ($src missing)" >&2
        exit 1
    fi

    install -m 644 "$src/hypr-colors.lua"        "$cfg/hypr/colors.lua"
    install -m 644 "$src/hypr-colors.conf"       "$cfg/hypr/colors.conf"
    install -m 644 "$src/waybar-colors.css"      "$cfg/waybar/colors.css"
    install -m 644 "$src/swaync-colors.css"      "$cfg/swaync/colors.css"
    install -m 644 "$src/waybar-colors.css"      "$cfg/wlogout/colors.css"
    install -m 644 "$src/gtk3-colors.css"        "$cfg/gtk-3.0/colors.css"
    install -m 644 "$src/gtk-colors.css"         "$cfg/gtk-4.0/colors.css"
    install -m 644 "$src/rofi-colors.rasi"       "$cfg/rofi/colors.rasi"
    install -m 644 "$src/kitty-colors.conf"      "$cfg/kitty/colors-matugen.conf"
    install -Dm644 "$src/konsole.colorscheme"    "${XDG_DATA_HOME:-$HOME/.local/share}/konsole/FDE.colorscheme"
    install -m 644 "$src/qt-colors.conf"         "$cfg/qt5ct/colors/MidnightSlate.conf"
    install -m 644 "$src/qt-colors.conf"         "$cfg/qt6ct/colors/MidnightSlate.conf"
    install -m 644 "$src/btop.theme"             "$cfg/btop/themes/matugen.theme"
    install -m 644 "$src/quickshell-theme.json"  "$cfg/quickshell/hyprquickpaper/theme.json"

    printf 'midnight-slate\n' > "$MODE_FILE"
    unset FDE_THEME_IMAGE
    reload_apps
    if [[ "${2:-}" != "--quiet" ]]; then
        notify_theme "Theme: Midnight Slate" "Doimiy yuqori-kontrastli qorong'u mavzu yoqildi"
    fi
}

apply_matugen() {
    local silent="${2:-}"
    local img
    img=$(resolve_wallpaper "${1:-}")
    if [[ -z "$img" || ! -f "$img" ]]; then
        notify_theme "Theme: Matugen" "Mos wallpaper rasmi topilmadi"
        exit 1
    fi

    if ! matugen image --source-color-index 0 --fallback-color "#adc6ff" --mode dark -q -c "${XDG_CONFIG_HOME:-$HOME/.config}/matugen/config.toml" "$img"; then
        notify_theme "Theme: Matugen xatosi" "Rang ajratib bo'lmadi: $(basename "$img")"
        exit 1
    fi

    printf 'matugen\n' > "$MODE_FILE"
    export FDE_THEME_IMAGE="$img"   # kbd_sync.py takes the keyboard colour from the picture itself
    reload_apps
    if [[ "$silent" != "--quiet" ]]; then
        notify_theme "Theme: Matugen (Dynamic)" "Ranglar moslashtirildi: $(basename "$img")"
    fi
}

cmd="${1:-status}"
case "$cmd" in
    preset)
        apply_preset "${2:-midnight-slate}" "${3:-}"
        ;;
    matugen)
        apply_matugen "${2:-}" "${3:-}"
        ;;
    apply-on-wallpaper)
        # lock-screen background follows the wallpaper in every mode
        "$HOME/.config/hypr/scripts/lock_bg.sh" "$(resolve_wallpaper "${2:-}")" >/dev/null 2>&1 9>&- &
        if [[ "$(current_mode)" == "matugen" ]]; then
            apply_matugen "${2:-}" "--quiet"
        fi
        ;;
    toggle)
        if [[ "$(current_mode)" == "matugen" ]]; then
            apply_preset "midnight-slate"
        else
            apply_matugen "${2:-}"
        fi
        ;;
    status)
        mode=$(current_mode)
        if [[ "$mode" == "matugen" ]]; then
            printf 'Matugen (Dynamic)\n'
        else
            printf 'Midnight Slate\n'
        fi
        ;;
    *)
        echo "Usage: theme.sh {preset midnight-slate|matugen [img]|apply-on-wallpaper [img]|toggle|status}" >&2
        exit 2
        ;;
esac
