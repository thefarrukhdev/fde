#!/usr/bin/env bash
# Link this repository's configuration into $HOME.
#
#   scripts/install.sh            show what would change, touch nothing
#   scripts/install.sh --apply    do it
#
# Whatever is already in the way is moved to ~/.local/state/fde/backup-<time>/,
# nothing is deleted. Packages and services are not handled: see AI_INSTRUCTIONS.md.
set -euo pipefail

usage() { sed -n '2,8p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; }

apply=0
if (( $# > 1 )); then
    usage >&2
    exit 2
fi
case "${1:-}" in
    "") ;;
    --apply) apply=1 ;;
    -h | --help)
        usage
        exit 0
        ;;
    *)
        usage >&2
        exit 2
        ;;
esac

repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
: "${HOME:?HOME is not set}"
backup="${XDG_STATE_HOME:-$HOME/.local/state}/fde/backup-$(date +%Y%m%d-%H%M%S)-$$"
changes=0
moved=0

home_files=(.zshrc .zshrc_custom .bashrc .gtkrc-2.0 .Xresources)
config_entries=(
    btop cava chrome-flags.conf code-flags.conf electron-flags.conf environment.d fastfetch fde-presets
    gtk-3.0 gtk-4.0 hypr kitty Kvantum matugen mpv networkmanager-dmenu nvim qt5ct
    qt6ct quickshell rofi starship.toml swaync waybar waypaper wlogout wofi
    xdg-desktop-portal
)
# Linked one by one: their folders also hold files that are not ours.
single_files=(
    .config/Code/User/settings.json
    .config/fontconfig/fonts.conf
    .local/bin/rgb-panel
    .local/bin/fde-set-wallpaper
    .local/share/kio/servicemenus/fde-wallpaper.desktop
    .local/share/applications/kitty.desktop
    .local/share/konsole/FDE.profile
    .local/share/applications/org.kde.dolphin.desktop
    .local/share/icons/hicolor/scalable/apps/fde-terminal.svg
)
# Applications rewrite these, so they are copied once and then left alone.
seed_files=(
    .config/kdeglobals
    .config/dolphinrc
    .config/mimeapps.list
    .local/share/color-schemes/MidnightSlate.colors
    .config/konsolerc
    .local/share/konsole/FDE.colorscheme
)

# $1 = path relative to both the repository and $HOME
link() {
    local src="$repo/$1" dst="$HOME/$1" parent
    if [[ ! -e $src ]]; then
        echo "install.sh: $1 is missing from the repository" >&2
        exit 1
    fi
    if [[ $(readlink -f -- "$dst" 2>/dev/null || true) == "$(readlink -f -- "$src")" ]]; then
        echo "ok      ~/$1"
        return
    fi
    # Never move a repository file away through a folder that links back here.
    parent=$(readlink -f -- "$(dirname -- "$dst")" 2>/dev/null || true)
    if [[ $parent == "$repo" || $parent == "$repo"/* ]]; then
        echo "skip    ~/$1 (its folder already points into the repository)"
        return
    fi
    changes=$((changes + 1))
    if [[ -e $dst || -L $dst ]]; then
        echo "backup  ~/$1"
        moved=1
        if (( apply )); then
            mkdir -p -- "$backup/$(dirname -- "$1")"
            mv -- "$dst" "$backup/$1"
        fi
    fi
    echo "link    ~/$1"
    if (( apply )); then
        mkdir -p -- "$(dirname -- "$dst")"
        ln -s -- "$src" "$dst"
    fi
}

seed() {
    local src="$repo/$1" dst="$HOME/$1"
    if [[ -e $dst || -L $dst ]]; then
        echo "keep    ~/$1 (yours stays)"
        return
    fi
    changes=$((changes + 1))
    echo "copy    ~/$1"
    if (( apply )); then
        mkdir -p -- "$(dirname -- "$dst")"
        cp -- "$src" "$dst"
    fi
}

for file in "${home_files[@]}"; do link "$file"; done
for entry in "${config_entries[@]}"; do link ".config/$entry"; done
for file in "${single_files[@]}"; do link "$file"; done
while IFS= read -r -d '' unit; do
    link "${unit#"$repo"/}"
done < <(find "$repo/.config/systemd/user" -type f -print0 | sort -z)
for file in "${seed_files[@]}"; do seed "$file"; done

echo
if (( changes == 0 )); then
    echo "Everything is already in place."
elif (( apply )); then
    echo "Done: $changes change(s)."
    if (( moved )); then echo "Previous files are in $backup"; fi
    echo "Next: packages and services, see AI_INSTRUCTIONS.md."
else
    echo "Dry run: $changes change(s) pending, nothing was touched. Re-run with --apply."
fi
