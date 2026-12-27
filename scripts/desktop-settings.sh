#!/usr/bin/env bash
# GTK and libadwaita applications on Wayland read these from dconf, not from the
# files in .config, so linking the configs is not enough.
#
#   scripts/desktop-settings.sh            show what would change
#   scripts/desktop-settings.sh --apply    set them
set -euo pipefail

apply=0
case "$#:${1:-}" in
    0:) ;;
    1:--apply) apply=1 ;;
    *)
        echo "usage: desktop-settings.sh [--apply]" >&2
        exit 2
        ;;
esac

schema=org.gnome.desktop.interface
# key|value, written the way `gsettings get` prints it
settings=(
    "gtk-theme|'adw-gtk3-dark'"
    "icon-theme|'Papirus-Dark'"
    "cursor-theme|'Bibata-Modern-Ice'"
    "cursor-size|24"
    "font-name|'Noto Sans 10'"
    "document-font-name|'Adwaita Sans 11'"
    "monospace-font-name|'JetBrainsMono Nerd Font 11'"
    "color-scheme|'prefer-dark'"
)

changes=0
for entry in "${settings[@]}"; do
    key=${entry%%|*}
    want=${entry#*|}
    have=$(gsettings get "$schema" "$key")
    if [[ $have == "$want" ]]; then
        echo "ok    $key = $want"
        continue
    fi
    echo "set   $key: $have -> $want"
    changes=$((changes + 1))
    if (( apply )); then gsettings set "$schema" "$key" "$want"; fi
done

if (( changes && !apply )); then echo "Dry run: $changes change(s) pending. Re-run with --apply."; fi
