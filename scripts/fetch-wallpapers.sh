#!/usr/bin/env bash
# Re-download the Wallhaven wallpapers used by this setup into ~/Pictures/Wallpapers.
# Full-size originals are ~170 MB, so they are not stored in git.
# Skips files that already exist. Usage: scripts/fetch-wallpapers.sh [target-dir]
set -euo pipefail

DEST="${1:-$HOME/Pictures/Wallpapers}"
mkdir -p "${DEST:?}"

# local-name | wallhaven id | extension (names describe the picture)
LIST=(
  "cyberpunk-alley-night.png|2166p6|png"
  "wanderer-cumulus-meadow.jpg|3q3j6y|jpg"
  "autumn-forest-path.jpg|3q5mx9|jpg"
  "fuji-sakura-sunrise.jpg|5ymyz7|jpg"
  "matterhorn-triangle-mono-lake.jpg|42pzk6|jpg"
  "matterhorn-triangle-blue-valley.png|0je7o5|png"
  "fuji-city-lights-night.jpg|9ogmjw|jpg"
  "anime-clouds-white-building.jpg|gwdyl7|jpg"
  "snowy-lake-cabin.jpg|gwmo13|jpg"
  "neon-sun-rock-arch.jpg|k81776|jpg"
  "flat-blue-ridges-red-sun.png|lyz3d2|png"
  "alpine-lake-town-sunset.jpg|mlz28k|jpg"
  "dark-planet-horizon.jpg|polllj|jpg"
  "pink-moon-geometric.png|rqwpmj|png"
  "torii-gate-misty-lake.png|vpeek5|png"
  "tokyo-tower-night-fog.jpg|vpz5w5|jpg"
  "nebula-colorful.jpg|w5w7dr|jpg"
  "misty-green-hills.jpg|xew21l|jpg"
  "neuschwanstein-winter.jpg|yq56d7|jpg"
  "medieval-village-alps.jpg|yq591g|jpg"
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
