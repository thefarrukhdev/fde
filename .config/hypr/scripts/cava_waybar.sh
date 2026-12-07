#!/usr/bin/env bash
# Lightweight PipeWire Cava visualizer outputting single-line JSON for Waybar
set -u

CONFIG="$HOME/.config/cava/config_waybar"
cava_pid=""
cava_fd=""

cleanup() {
    if [[ -n "$cava_fd" ]]; then
        exec {cava_fd}<&- 2>/dev/null || true
        cava_fd=""
    fi
    if [[ -n "$cava_pid" ]]; then
        kill "$cava_pid" 2>/dev/null || true
        wait "$cava_pid" 2>/dev/null || true
        cava_pid=""
    fi
}
trap cleanup EXIT
trap 'cleanup; exit 0' INT TERM HUP

emit_idle() {
    printf '{"text": "", "class": "idle"}\n'
}

emit_idle
state="idle"

while true; do
    if [[ ! -r "$CONFIG" ]] || ! command -v cava >/dev/null 2>&1; then
        if [[ "$state" != "idle" ]]; then
            emit_idle
            state="idle"
        fi
        sleep 5
        continue
    fi

    exec {cava_fd}< <(exec stdbuf -oL cava -p "$CONFIG" 2>/dev/null)
    cava_pid=$!
    zero_streak=0

    while true; do
        if [[ "$state" == "playing" ]]; then
            if IFS= read -r -t 1.2 -u "$cava_fd" line; then
                :
            else
                rc=$?
                if (( rc > 128 )); then
                    emit_idle
                    state="idle"
                    zero_streak=0
                    continue
                else
                    break
                fi
            fi
        else
            if ! IFS= read -r -u "$cava_fd" line; then
                break
            fi
        fi

        digits="${line//[^0-7]/}"
        [[ -z "$digits" ]] && continue

        if [[ -z "${digits//0/}" ]]; then
            ((zero_streak++))
            if [[ "$state" != "idle" ]] && (( zero_streak >= 3 )); then
                emit_idle
                state="idle"
            fi
            continue
        fi

        zero_streak=0
        out="${digits//0/▁}"
        out="${out//1/▂}"
        out="${out//2/▃}"
        out="${out//3/▄}"
        out="${out//4/▅}"
        out="${out//5/▆}"
        out="${out//6/▇}"
        out="${out//7/█}"
        printf '{"text": "%s", "class": "playing"}\n' "$out"
        state="playing"
    done

    cleanup
    if [[ "$state" != "idle" ]]; then
        emit_idle
        state="idle"
    fi
    sleep 2
done
