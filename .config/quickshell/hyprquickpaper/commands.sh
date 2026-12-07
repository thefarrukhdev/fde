#!/usr/bin/env bash
# Usage: commands.sh <wallpaper-file> [transition] [duration-seconds] [notheme] [resize]

img="$1"
transition="${2:-outer}"
duration="${3:-1}"
notheme="${4:-}"
resize="${5:-fill}"

case "$transition" in
    none|simple|fade|left|right|top|bottom|wipe|wave|grow|center|any|outer|random) ;;
    *) transition=outer ;;
esac
[[ "$duration" =~ ^[0-9]+([.][0-9]+)?$ ]] || duration=1

case "$resize" in
    fit)     awww_resize=fit;     mpv_scale="--panscan=0.0" ;;
    stretch) awww_resize=stretch; mpv_scale="--keepaspect=no" ;;
    center)  awww_resize=no;      mpv_scale="--video-unscaled=yes" ;;
    *)       awww_resize=crop;    mpv_scale="--panscan=1.0" ;;
esac

[[ -f "$img" ]] || { echo "commands.sh: not a file: $img" >&2; exit 1; }
cache_dir="$HOME/.cache/hyprquickpaper"
mkdir -p "$cache_dir"
printf '%s\n' "$img" > "$cache_dir/last-wallpaper"

# Ensure awww-daemon is up if started in a fresh session
awww query >/dev/null 2>&1 || systemctl --user start awww.service >/dev/null 2>&1 || true

case "${img,,}" in
    *.mp4|*.mkv|*.webm|*.mov)
        if ! command -v mpvpaper >/dev/null 2>&1; then
            notify-send -u low "Wallpaper Picker" "Video wallpaper uchun 'mpvpaper' paketi o'rnatilmagan" || true
            exit 1
        fi
        frames="$cache_dir/gif-frames"
        mkdir -p "$frames"
        theme_img="$frames/$(basename "${img%.*}").png"
        if [[ ! -f "$theme_img" ]]; then
            ffmpeg -nostdin -loglevel error -y -i "$img" -frames:v 1 "$theme_img" 2>/dev/null || theme_img=""
        fi
        pkill -CONT -x mpvpaper 2>/dev/null || true
        pkill -x mpvpaper 2>/dev/null || true
        if [[ -n "$theme_img" && -f "$theme_img" ]]; then
            awww img "$theme_img" --resize "$awww_resize" -t "$transition" --transition-duration "$duration" --transition-fps 144
            sleep "$duration"
        fi
        setsid -f mpvpaper -o "no-audio loop hwdec=auto $mpv_scale" '*' "$img" >>"$cache_dir/mpvpaper.log" 2>&1
        theme_target="${theme_img:-$img}"
        ;;
    *)
        pkill -CONT -x mpvpaper 2>/dev/null || true
        pkill -x mpvpaper 2>/dev/null || true
        awww img "$img" --resize "$awww_resize" -t "$transition" --transition-duration "$duration" --transition-fps 144
        theme_target="$img"
        ;;
esac

if [[ "$notheme" != "notheme" && -x "$HOME/.config/hypr/scripts/theme.sh" ]]; then
    "$HOME/.config/hypr/scripts/theme.sh" apply-on-wallpaper "${theme_target:-$img}" >/dev/null 2>&1 &
fi

# Sync latest wallpaper into Waypaper config cleanly so `Super+Shift+W` / Waypaper stays in sync
wp_ini="$HOME/.config/waypaper/config.ini"
if [[ -f "$wp_ini" ]]; then
    python3 - "$wp_ini" "$img" "$HOME" <<'PYEOF'
import sys
ini_path, img_path, home_dir = sys.argv[1], sys.argv[2], sys.argv[3]
disp = "~" + img_path[len(home_dir):] if img_path.startswith(home_dir + "/") else img_path
with open(ini_path, "r", encoding="utf-8") as f:
    lines = f.readlines()
out = []
replaced = False
for line in lines:
    if line.startswith("wallpaper ="):
        out.append(f"wallpaper = {disp}\n")
        replaced = True
    else:
        out.append(line)
if replaced:
    with open(ini_path, "w", encoding="utf-8") as f:
        f.writelines(out)
PYEOF
fi
