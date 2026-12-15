#!/usr/bin/env bash
# Build the lock-screen background from a wallpaper: 1920x1080-class JPEG in ~/.cache/fde/lock-bg.jpg
# (a 5K original would make hyprlock slow to start). Usage:
#   lock_bg.sh <image>     always (re)generate from <image>
#   lock_bg.sh --ensure    generate only if missing, using the current wallpaper
set -euo pipefail

OUT="$HOME/.cache/fde/lock-bg.jpg"
mkdir -p "$(dirname "$OUT")"

current_wallpaper() {
    local c=""
    [[ -f "$HOME/.cache/hyprquickpaper/last-wallpaper" ]] && c=$(<"$HOME/.cache/hyprquickpaper/last-wallpaper")
    if [[ -z "$c" || ! -f "$c" ]] && [[ -f "$HOME/.config/waypaper/config.ini" ]]; then
        c=$(awk -F' = ' '/^wallpaper = /{print $2; exit}' "$HOME/.config/waypaper/config.ini")
        c="${c/#\~/$HOME}"
    fi
    if [[ -z "$c" || ! -f "$c" ]]; then
        c=$(find "$HOME/Pictures/Wallpapers" -maxdepth 1 -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) 2>/dev/null | sort | head -n 1 || true)
    fi
    printf '%s\n' "$c"
}

case "${1:-}" in
    --ensure) [[ -s "$OUT" ]] && exit 0; src=$(current_wallpaper) ;;
    "")       src=$(current_wallpaper) ;;
    *)        src="$1" ;;
esac

[[ -n "$src" && -f "$src" ]] || { echo "lock_bg: no source image" >&2; exit 1; }
case "${src,,}" in *.mp4|*.mkv|*.webm|*.mov|*.gif) echo "lock_bg: unsupported source $src" >&2; exit 0 ;; esac

tmp="$OUT.tmp.jpg"
if command -v vipsthumbnail >/dev/null 2>&1; then
    vipsthumbnail "$src" --size 1920x1080 --smartcrop attention -o "$tmp[Q=88,strip]" 2>/dev/null
elif command -v magick >/dev/null 2>&1; then
    magick "$src" -resize 1920x1080^ -gravity center -extent 1920x1080 -strip -quality 88 "$tmp"
elif command -v gm >/dev/null 2>&1; then
    gm convert "$src" -resize 1920x1080^ -gravity center -extent 1920x1080 -strip -quality 88 "$tmp"
else
    ffmpeg -nostdin -loglevel error -y -i "$src" -vf "scale=1920:1080:force_original_aspect_ratio=increase,crop=1920:1080" -q:v 3 "$tmp"
fi
mv -f "$tmp" "$OUT"
