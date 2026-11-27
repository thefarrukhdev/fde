#!/usr/bin/env bash
set -euo pipefail

active_workspace=$(hyprctl activeworkspace -j)
workspace_id=$(jq -r '.id' <<<"$active_workspace")
monitor_name=$(jq -r '.monitor // "default"' <<<"$active_workspace" | tr -c 'A-Za-z0-9._-' '_')
state_file="${XDG_RUNTIME_DIR:-/tmp}/hypr-last-workspace-${monitor_name}"

# If inside a special workspace (negative ID), toggle it off cleanly
if [[ "$workspace_id" =~ ^-[0-9]+$ ]]; then
    special_name=$(jq -r '.name // ""' <<<"$active_workspace")
    special_name="${special_name#special:}"
    special_name="${special_name//[^A-Za-z0-9._-]/}"
    hyprctl dispatch "hl.dsp.workspace.toggle_special('$special_name')" >/dev/null
    exit 0
fi

# Count only non-pinned windows so pinned PiP windows don't trap empty workspaces
non_pinned_windows=$(hyprctl clients -j | jq --argjson ws "$workspace_id" '[.[] | select(.workspace.id == $ws and .pinned == false)] | length')

if [[ "$non_pinned_windows" -gt 0 ]]; then
    if [[ "$workspace_id" =~ ^[0-9]+$ ]]; then
        printf '%s\n' "$workspace_id" > "$state_file"
    fi
    hyprctl dispatch 'hl.dsp.focus({ workspace = "empty" })' >/dev/null
else
    if [[ -f "$state_file" ]]; then
        last_ws=$(tr -d '[:space:]' < "$state_file")
        if [[ "$last_ws" =~ ^[0-9]+$ ]] && hyprctl dispatch "hl.dsp.focus({ workspace = $last_ws })" >/dev/null; then
            rm -f "$state_file"
            exit 0
        fi
        rm -f "$state_file"
    fi
    hyprctl dispatch 'hl.dsp.focus({ workspace = "previous" })' >/dev/null
fi
