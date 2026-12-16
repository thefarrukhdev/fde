#!/usr/bin/env bash
# os_glint.sh — drives the Arch logo "glint" in Waybar (custom/os, return-type json).
#
# Mirrors the Plymouth boot animation: the logo rests in its normal colour, then every
# INTERVAL seconds it brightens for HOLD seconds (CSS .glint: near-white + soft bloom) and
# eases back. Colour changes are CSS transitions, so nothing redraws while idle.
#
# Usage: os_glint.sh            run (what Waybar calls)
# Env:   FDE_GLINT_INTERVAL (default 20)  seconds between glints
#        FDE_GLINT_HOLD     (default 1.6) seconds the glint lasts
#        FDE_GLINT_FIRST    (default 4)   seconds before the first one
#        FDE_GLINT_OFF=1    never glint (static logo)
set -u

GLYPH=$''   # nf-linux-archlinux
INTERVAL="${FDE_GLINT_INTERVAL:-20}"
HOLD="${FDE_GLINT_HOLD:-1.6}"
FIRST="${FDE_GLINT_FIRST:-4}"

emit() { printf '{"text":"%s","class":"%s","tooltip":false}\n' "$GLYPH" "$1"; }

# Waybar is our parent; stop if it goes away (reloads spawn a fresh copy).
alive() { kill -0 "$PPID" 2>/dev/null; }

emit idle
if [[ "${FDE_GLINT_OFF:-0}" == 1 ]]; then
    while alive; do sleep 3600; done
    exit 0
fi

sleep "$FIRST"
while alive; do
    emit glint
    sleep "$HOLD"
    emit idle
    sleep "$INTERVAL"
done
