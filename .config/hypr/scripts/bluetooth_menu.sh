#!/usr/bin/env bash
# ~/.config/hypr/scripts/bluetooth_menu.sh
# Rofi dropdown for Bluetooth (same look as the Wi-Fi menu).
#   (no args)  open the menu; running it again closes it (Waybar toggle)
#   --list     print the device rows and exit (debug, no UI, no changes)
set -uo pipefail

THEME="${HOME}/.config/rofi/config-nmdmenu.rasi"
NAME_WIDTH=26

notify() { notify-send -a bluetooth -u low -t 3000 "$1" "${2:-}" >/dev/null 2>&1 || true; }

is_powered() { [[ "$(bluetoothctl show 2>/dev/null | awk '/Powered:/{print $2}')" == "yes" ]]; }

device_icon() {
    case "$1" in
        audio-headset|audio-headphones) printf '󰋋' ;;
        audio-card|audio-speakers)      printf '󰓃' ;;
        input-keyboard)                 printf '󰌌' ;;
        input-mouse)                    printf '󰍽' ;;
        input-gaming)                   printf '󰊖' ;;
        phone)                          printf '󰏲' ;;
        computer)                       printf '󰌢' ;;
        *)                              printf '󰂯' ;;
    esac
}

# Arrays filled by build_rows: parallel lists of row text, kind and MAC.
ROWS=() KINDS=() MACS=()

add_row() { ROWS+=("$1"); KINDS+=("$2"); MACS+=("${3:-}"); }

build_rows() {
    ROWS=() KINDS=() MACS=()
    if ! is_powered; then
        add_row "󰂯  Bluetooth'ni yoqish" power-on
        return
    fi

    local -A names=() connected=()
    local mac name line
    while IFS= read -r line; do
        [[ "$line" == Device\ * ]] || continue
        mac="${line#Device }"; mac="${mac%% *}"
        name="${line#Device "$mac" }"
        names["$mac"]="$name"
    done < <(bluetoothctl devices Paired 2>/dev/null)
    while IFS= read -r line; do
        [[ "$line" == Device\ * ]] || continue
        mac="${line#Device }"; mac="${mac%% *}"
        connected["$mac"]=1
    done < <(bluetoothctl devices Connected 2>/dev/null)

    local order=() m
    for m in "${!names[@]}"; do [[ -n "${connected[$m]:-}" ]] && order+=("$m"); done
    for m in "${!names[@]}"; do [[ -z "${connected[$m]:-}" ]] && order+=("$m"); done

    local mark icon battery label shown info
    for m in "${order[@]}"; do
        info="$(bluetoothctl info "$m" 2>/dev/null)"
        icon="$(device_icon "$(awk '/Icon:/{print $2}' <<<"$info")")"
        battery=""
        if [[ -n "${connected[$m]:-}" ]]; then
            local pct
            pct="$(sed -n 's/.*Battery Percentage: .*(\([0-9]*\)).*/\1/p' <<<"$info")"
            [[ -n "$pct" ]] && battery="󰁹 ${pct}%"
        fi
        shown="${names[$m]}"
        (( ${#shown} > NAME_WIDTH )) && shown="${shown:0:NAME_WIDTH-1}…"
        mark=" "; [[ -n "${connected[$m]:-}" ]] && mark="󰄬"
        printf -v label '%s %s  %-*s  %s' "$mark" "$icon" "$NAME_WIDTH" "$shown" "$battery"
        add_row "$label" "$([[ -n "${connected[$m]:-}" ]] && echo connected || echo paired)" "$m"
    done

    add_row "󰍉  Yangi qurilma qidirish" scan
    add_row "󰂲  Bluetooth'ni o'chirish" power-off
    add_row "󰒓  Qo'shimcha sozlamalar" manager
}

pick() { # pick <placeholder> ; rows on stdin ; prints chosen index
    "${HOME}/.config/hypr/scripts/rofi_dropdown.sh" -dmenu -i -no-config -format i -p "" -theme "$THEME" \
        -theme-str 'textbox-wifi { str: "󰂯"; }' \
        -theme-str "entry { placeholder: \"$1\"; }"
}

toggle_device() {
    local kind="$1" mac="$2" out
    if [[ "$kind" == connected ]]; then
        bluetoothctl disconnect "$mac" >/dev/null 2>&1 && notify "Bluetooth" "Uzildi" \
            || notify "Bluetooth" "Uzib bo'lmadi"
    else
        notify "Bluetooth" "Ulanmoqda..."
        out="$(timeout 20 bluetoothctl connect "$mac" 2>&1)"
        if grep -q "Connection successful" <<<"$out"; then
            notify "Bluetooth" "Ulandi"
        else
            notify "Bluetooth" "Ulanmadi (qurilma yoqilganmi?)"
        fi
    fi
}

scan_and_pair() {
    notify "Bluetooth" "Qidirilmoqda (8 soniya)..."
    timeout 12 bluetoothctl --timeout 8 scan on >/dev/null 2>&1

    local -A paired=()
    local line mac name
    while IFS= read -r line; do
        [[ "$line" == Device\ * ]] || continue
        mac="${line#Device }"; paired["${mac%% *}"]=1
    done < <(bluetoothctl devices Paired 2>/dev/null)

    local rows=() macs=()
    while IFS= read -r line; do
        [[ "$line" == Device\ * ]] || continue
        mac="${line#Device }"; mac="${mac%% *}"
        name="${line#Device "$mac" }"
        [[ -n "${paired[$mac]:-}" ]] && continue
        [[ "$name" =~ ^([0-9A-Fa-f]{2}-){5}[0-9A-Fa-f]{2}$ ]] && continue  # unnamed
        rows+=("󰂯  ${name:0:NAME_WIDTH}"); macs+=("$mac")
    done < <(bluetoothctl devices 2>/dev/null)

    if (( ${#rows[@]} == 0 )); then notify "Bluetooth" "Yangi qurilma topilmadi"; return; fi
    local idx
    idx="$(printf '%s\n' "${rows[@]}" | pick "Ulash uchun tanlang")" || return
    [[ -n "$idx" ]] || return
    mac="${macs[$idx]}"
    notify "Bluetooth" "Juftlanmoqda..."
    if timeout 40 bluetoothctl pair "$mac" 2>&1 | grep -q "Pairing successful"; then
        bluetoothctl trust "$mac" >/dev/null 2>&1
        toggle_device paired "$mac"
    else
        notify "Bluetooth" "Juftlab bo'lmadi"
    fi
}

main() {
    if [[ "${1:-}" == "--list" ]]; then
        build_rows; printf '%s\n' "${ROWS[@]}"; return 0
    fi
    pkill -x rofi && return 0  # second click closes the menu

    build_rows
    local idx
    idx="$(printf '%s\n' "${ROWS[@]}" | pick "Qurilma qidirish")" || return 0
    [[ -n "$idx" ]] || return 0

    case "${KINDS[$idx]}" in
        connected|paired) toggle_device "${KINDS[$idx]}" "${MACS[$idx]}" ;;
        scan)      scan_and_pair ;;
        power-on)  rfkill unblock bluetooth 2>/dev/null; bluetoothctl power on >/dev/null 2>&1 \
                       && notify "Bluetooth" "Yoqildi" ;;
        power-off) bluetoothctl power off >/dev/null 2>&1 && notify "Bluetooth" "O'chirildi" ;;
        manager)   exec blueman-manager ;;
    esac
}

main "$@"
