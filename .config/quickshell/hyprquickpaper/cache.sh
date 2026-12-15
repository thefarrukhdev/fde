#!/usr/bin/env bash

CONFIG="$1/config.json"

expand_home() {
    local path="$1"

    if [[ "$path" == '$HOME' ]]; then
        printf '%s\n' "$HOME"
    elif [[ "$path" == '$HOME/'* ]]; then
        printf '%s/%s\n' "$HOME" "${path#'$HOME/'}"
    else
        printf '%s\n' "$path"
    fi
}

wallpaper_path=$(expand_home "$(jq -r '.wallpaper_path' "$CONFIG")")
cache_path=$(expand_home "$(jq -r '.cache_path' "$CONFIG")")
cache_batch_size=$(jq -r '.cache_batch_size' "$CONFIG")

mkdir -p "$cache_path"

# Thumbnail backend: ImageMagick when present, otherwise GraphicsMagick / libvips / ffmpeg.
# (Without any backend the picker shows "Caching" forever for every new wallpaper.)
if command -v magick >/dev/null 2>&1; then
    img_resize() { magick "$1" -thumbnail x500 -strip -quality 85 "jpeg:$2.tmp" && mv "$2.tmp" "$2"; }
    gif_thumb() { magick "${1}[0]" -thumbnail x500 -strip "gif:$2.tmp" && mv "$2.tmp" "$2"; }
elif command -v convert >/dev/null 2>&1; then
    img_resize() { convert "$1" -thumbnail x500 -strip -quality 85 "jpeg:$2.tmp" && mv "$2.tmp" "$2"; }
    gif_thumb() { convert "${1}[0]" -thumbnail x500 -strip "gif:$2.tmp" && mv "$2.tmp" "$2"; }
elif command -v gm >/dev/null 2>&1; then
    img_resize() { gm convert "$1" -thumbnail x500 -strip -quality 85 "jpeg:$2.tmp" && mv "$2.tmp" "$2"; }
    gif_thumb() { gm convert "${1}[0]" -thumbnail x500 -strip "gif:$2.tmp" && mv "$2.tmp" "$2"; }
elif command -v vipsthumbnail >/dev/null 2>&1; then
    # vips picks the encoder from the file name, so write to a *.jpg temp name first
    img_resize() { vipsthumbnail "$1" --size x500 -o "$2.tmp.jpg[Q=85,strip]" 2>/dev/null && mv "$2.tmp.jpg" "$2"; }
    gif_thumb() { ffmpeg -nostdin -loglevel error -y -i "$1" -frames:v 1 -vf "scale=-2:500" -f image2 -c:v mjpeg -q:v 4 "$2.tmp" && mv "$2.tmp" "$2"; }
else
    img_resize() { ffmpeg -nostdin -loglevel error -y -i "$1" -frames:v 1 -vf "scale=-2:500" -f image2 -c:v mjpeg -q:v 4 "$2.tmp" && mv "$2.tmp" "$2"; }
    gif_thumb() { ffmpeg -nostdin -loglevel error -y -i "$1" -frames:v 1 -vf "scale=-2:500" -f image2 -c:v mjpeg -q:v 4 "$2.tmp" && mv "$2.tmp" "$2"; }
fi

while read -r img; do

    filename=$(basename "$img")
    out="$cache_path/$filename"

    case "${filename,,}" in
        *.mp4|*.mkv|*.webm|*.mov)
            prev="$out.preview.gif"
            if [[ ! -s "$prev" ]]; then
                ffmpeg -nostdin -loglevel error -y -t 3 -i "$img" \
                    -vf "fps=12,scale=-2:300:flags=lanczos,split[a][b];[a]palettegen=max_colors=128[p];[b][p]paletteuse=dither=bayer:bayer_scale=4" \
                    -loop 0 -f gif "$prev.tmp" && mv "$prev.tmp" "$prev" &
                if (( cache_batch_size > 0 )); then
                    while (( $(jobs -rp | wc -l) >= cache_batch_size )); do
                        wait -n
                    done
                fi
            fi
            ;;
    esac

    if [[ -s "$out" ]]; then
        continue
    fi

    case "${filename,,}" in
        *.gif)
            gif_thumb "$img" "$out" &
            ;;
        *.mp4|*.mkv|*.webm|*.mov)
            ffmpeg -nostdin -loglevel error -y -i "$img" -frames:v 1 \
                -vf "scale=-2:500" -f image2 -c:v mjpeg -q:v 4 "$out.tmp" && mv "$out.tmp" "$out" &
            ;;
        *)
            img_resize "$img" "$out" &
            ;;
    esac

    if (( cache_batch_size > 0 )); then
        while (( $(jobs -rp | wc -l) >= cache_batch_size )); do
            wait -n
        done
    fi
done < <(find "$wallpaper_path" -maxdepth 1 -type f \( \
    -iname "*.jpg" -o \
    -iname "*.jpeg" -o \
    -iname "*.png" -o \
    -iname "*.webp" -o \
    -iname "*.gif" -o \
    -iname "*.mp4" -o \
    -iname "*.mkv" -o \
    -iname "*.webm" -o \
    -iname "*.mov" \
\))

wait
