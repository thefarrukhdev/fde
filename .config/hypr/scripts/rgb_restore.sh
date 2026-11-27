#!/usr/bin/env bash
set -euo pipefail

if [[ -x "$HOME/.local/bin/rgb-panel" ]]; then
    "$HOME/.local/bin/rgb-panel" --restore
fi
