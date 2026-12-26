#!/usr/bin/env bash
# Build the lock-screen background from a wallpaper: 1920x1080-class JPEG in ~/.cache/fde/lock-bg.jpg
# (a 5K original would make hyprlock slow to start). Usage:
#   lock_bg.sh <image>     always (re)generate from <image>
#   lock_bg.sh --ensure    generate only if missing (or the custom image is newer)
#   lock_bg.sh --set <img> use <img> as the lock image from now on (Dolphin menu does this)
#   lock_bg.sh --follow    forget the custom image, follow the wallpaper again
#
# Custom lock image = the newest of: the image chosen with --set, or any jpg/png/webp dropped into
# ~/Pictures/LockScreen/. It overrides the wallpaper until --follow (and the folder) is emptied.
set -euo pipefail

OUT="$HOME/.cache/fde/lock-bg.jpg"
LOCK_DIR="${FDE_LOCK_DIR:-$HOME/Pictures/LockScreen}"
STATE_DIR="${FDE_STATE_DIR:-$HOME/.local/state/fde}"
POINTER="$STATE_DIR/lock-image"
mkdir -p "$(dirname "$OUT")" "$STATE_DIR"

# custom image: newest of the --set pointer and the folder; prints nothing when there is none
custom_image() {
    {
        if [[ -s "$POINTER" ]]; then
            local p; p=$(<"$POINTER")
            [[ -f "$p" ]] && printf '%s %s\n' "$(stat -c %Y.0 "$POINTER")" "$p"
        fi
        if [[ -d "$LOCK_DIR" ]]; then
            find "$LOCK_DIR" -maxdepth 1 -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) \
                -printf '%T@ %p\n' 2>/dev/null
        fi
    } | sort -rn | head -n 1 | cut -d' ' -f2- || true
}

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
    --set)
        [[ -f "${2:-}" ]] || { echo "lock_bg: --set needs an image file" >&2; exit 1; }
        printf '%s\n' "$(realpath "$2")" > "$POINTER"
        shift; set -- "" ;;
    --follow)
        : > "$POINTER"
        shift; set -- "" ;;
esac
custom=$(custom_image)
case "${1:-}" in
    --ensure)
        if [[ -s "$OUT" && ( -z "$custom" || "$OUT" -nt "$custom" ) ]]; then exit 0; fi
        src=$(current_wallpaper) ;;
    "")       src=$(current_wallpaper) ;;
    *)        src="$1" ;;
esac
# the custom image always wins over the wallpaper
[[ -n "$custom" ]] && src="$custom"

[[ -n "$src" && -f "$src" ]] || { echo "lock_bg: no source image" >&2; exit 1; }
case "${src,,}" in *.mp4|*.mkv|*.webm|*.mov|*.gif) echo "lock_bg: unsupported source $src" >&2; exit 0 ;; esac

tmp="$OUT.tmp.jpg"
if command -v vipsthumbnail >/dev/null 2>&1; then
    vipsthumbnail "$src" --size 1920x1080 --smartcrop attention -o "${tmp}[Q=88,strip]" 2>/dev/null
elif command -v magick >/dev/null 2>&1; then
    magick "$src" -resize 1920x1080^ -gravity center -extent 1920x1080 -strip -quality 88 "$tmp"
elif command -v gm >/dev/null 2>&1; then
    gm convert "$src" -resize 1920x1080^ -gravity center -extent 1920x1080 -strip -quality 88 "$tmp"
else
    ffmpeg -nostdin -loglevel error -y -i "$src" -vf "scale=1920:1080:force_original_aspect_ratio=increase,crop=1920:1080" -q:v 3 "$tmp"
fi

# Darken only where text sits: left side (clock, greeting, password) and the bottom status row.
# The rest of the photo stays sharp. Pure Pillow; without it the plain resized image is used.
if ! python3 -I - "$tmp" "$OUT" <<'PY'
import os, sys
try:
    from PIL import Image, ImageChops
except ImportError:
    sys.exit(1)

src, dst = sys.argv[1], sys.argv[2]
img = Image.open(src).convert("RGB")
W, H = img.size

def ramp(stops, n):
    """piecewise-linear alpha (0..255) over n samples; stops = [(pos 0..1, alpha 0..1)]"""
    out = []
    for i in range(n):
        t = i / max(n - 1, 1)
        a = stops[-1][1]
        for (p0, a0), (p1, a1) in zip(stops, stops[1:]):
            if t <= p1:
                a = a0 + (a1 - a0) * ((t - p0) / (p1 - p0) if p1 > p0 else 0)
                break
        out.append(round(255 * a))
    return out

row = Image.new("L", (W, 1)); row.putdata(ramp([(0, .58), (.32, .40), (.62, .10), (.80, 0), (1, 0)], W))
col = Image.new("L", (1, H)); col.putdata(ramp([(0, 0), (.78, 0), (1, .50)], H))
mask = ImageChops.screen(row.resize((W, H)), col.resize((W, H)))   # 1-(1-a)(1-b)
out = dst + ".new.jpg"
Image.composite(Image.new("RGB", (W, H), (0, 0, 0)), img, mask).save(out, "JPEG", quality=90)
os.replace(out, dst)
os.remove(src)
PY
then
    mv -f "$tmp" "$OUT"
fi
