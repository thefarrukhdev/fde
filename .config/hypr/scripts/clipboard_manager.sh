#!/usr/bin/env bash
# Super+V: toggle the clipboard panel (quickshell/ClipboardPanel.qml).
set -uo pipefail

qs ipc call clipboard toggle >/dev/null 2>&1 ||
    notify-send -u critical "📋 Clipboard" "Panel ishlamayapti: systemctl --user restart quickshell"
