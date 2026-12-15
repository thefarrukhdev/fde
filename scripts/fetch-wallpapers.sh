#!/usr/bin/env bash
# Re-download the Wallhaven wallpapers used by this setup into ~/Pictures/Wallpapers.
# Full-size originals are ~170 MB, so they are not stored in git.
# Skips files that already exist. Usage: scripts/fetch-wallpapers.sh [target-dir]
set -euo pipefail

DEST="${1:-$HOME/Pictures/Wallpapers}"
mkdir -p "${DEST:?}"

# local-name | wallhaven id | extension
LIST=(
  "wh-2166p6-cyber-city.png|2166p6|png"
  "wh-3q3j6y-fantasy.jpg|3q3j6y|jpg"
  "wh-3q5mx9-forest.jpg|3q5mx9|jpg"
  "wh-5ymyz7-mountains.jpg|5ymyz7|jpg"
  "wh-9ogmjw-japan.jpg|9ogmjw|jpg"
  "wh-gwdyl7-fantasy.jpg|gwdyl7|jpg"
  "wh-gwmo13-lake-sunset.jpg|gwmo13|jpg"
  "wh-k81776-fantasy.jpg|k81776|jpg"
  "wh-lyz3d2-mountains.png|lyz3d2|png"
  "wh-mlz28k-lake-sunset.jpg|mlz28k|jpg"
  "wh-polllj-minimal-dark.jpg|polllj|jpg"
  "wh-rqwpmj-synthwave.png|rqwpmj|png"
  "wh-vpeek5-japan.png|vpeek5|png"
  "wh-vpz5w5-japan.jpg|vpz5w5|jpg"
  "wh-w5w7dr-space.jpg|w5w7dr|jpg"
  "wh-xew21l-forest.jpg|xew21l|jpg"
  "wh-yq56d7-forest.jpg|yq56d7|jpg"
  "wh-yq591g-mountains.jpg|yq591g|jpg"
)

for entry in "${LIST[@]}"; do
  IFS="|" read -r name id ext <<<"$entry"
  out="${DEST:?}/${name:?}"
  if [[ -s "$out" ]]; then echo "skip  $name"; continue; fi
  url="https://w.wallhaven.cc/full/${id:0:2}/wallhaven-$id.$ext"
  if curl -fsSL -A "wallpaper-fetch/1.0" -o "$out.part" "$url"; then
    mv "$out.part" "$out"; echo "ok    $name"
  else
    echo "FAIL  $name ($url)" >&2
  fi
done
