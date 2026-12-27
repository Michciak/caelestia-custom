#!/usr/bin/env bash
# Takes the screenshots and starts the recordings asked for by services/Capture.qml, set by the environment:
#   MODE     photo | video
#   TARGET   screen | window | region
#   GEOMETRY "X,Y WxH" of an already chosen window, otherwise it is picked with slurp
#   POINTER SOUND MIC EDIT  1 or empty
#   DELAY    seconds to wait before a screenshot
#   SHOTS    where screenshots are saved
# Recordings are written to the state file of `caelestia record`, so that stops, pauses and saves them as usual.
# It can't start them itself, as it has no options for the pointer and microphone.
set -u

notify() { notify-send -a caelestia-cli "$@"; }

pick() {
    local colours=(-b 00000066 -c "${ACCENT:-ffffff}ff" -w 2)
    if [ "$TARGET" = window ]; then
        # The windows on show, for slurp to snap to
        local shown
        shown=$(hyprctl monitors -j | jq -c '[.[] | (if (.specialWorkspace.name // "") != "" then .specialWorkspace.name else .activeWorkspace.name end)]')
        hyprctl clients -j | jq -r --argjson shown "$shown" \
            '.[] | select(.mapped and (.hidden | not) and (.workspace.name as $w | $shown | index($w) != null)) | "\(.at[0]),\(.at[1]) \(.size[0])x\(.size[1])"' |
            slurp -r "${colours[@]}" -f '%x,%y %wx%h'
    else
        slurp "${colours[@]}" -f '%x,%y %wx%h' </dev/null
    fi
}

# Let the sidebar slide away
sleep 0.45

geometry=${GEOMETRY:-}
if [ "$TARGET" != screen ] && [ -z "$geometry" ]; then
    geometry=$(pick) || exit 0 # Cancelled
    [ -n "$geometry" ] || exit 0
fi
output=$(hyprctl monitors -j | jq -r '.[] | select(.focused) | .name')

if [ "$MODE" = photo ]; then
    [ "${DELAY:-0}" -gt 0 ] && sleep "$DELAY"
    mkdir -p "$SHOTS"
    file="$SHOTS/screenshot_$(date +%Y%m%d_%H-%M-%S).png"
    args=()
    [ -n "${POINTER:-}" ] && args+=(-c)
    if [ "$TARGET" = screen ]; then args+=(-o "$output"); else args+=(-g "$geometry"); fi
    if ! grim -l 1 "${args[@]}" "$file"; then
        notify "Screenshot failed" "Could not capture the screen"
        exit 1
    fi
    wl-copy --type image/png <"$file"
    if [ -n "${EDIT:-}" ]; then
        exec swappy -f "$file" -o "$file"
    fi
    notify -i "$file" "Screenshot taken" "Saved to $file and copied to clipboard"
    exit 0
fi

pidof gpu-screen-recorder >/dev/null && exit 0

state="${XDG_STATE_HOME:-$HOME/.local/state}/caelestia/record"
mkdir -p "$state"

rate=$(hyprctl monitors -j | jq -r --arg o "$output" '.[] | select(.name == $o) | .refreshRate | round')
if [ "$TARGET" = screen ]; then
    args=(-w "$output" -f "$rate")
else
    # "X,Y WxH" to "WxH+X+Y"
    pos=${geometry% *}
    args=(-w region -region "${geometry#* }+${pos%,*}+${pos#*,}" -f "$rate")
fi
if [ -n "${POINTER:-}" ]; then args+=(-cursor yes); else args+=(-cursor no); fi
# Both in one track, players only play the first
audio=()
[ -n "${SOUND:-}" ] && audio+=(default_output)
[ -n "${MIC:-}" ] && audio+=(default_input)
[ ${#audio[@]} -gt 0 ] && args+=(-a "$(IFS='|'; echo "${audio[*]}")")
while IFS= read -r arg; do args+=("$arg"); done < <(jq -r '.record.extraArgs[]?' "${XDG_CONFIG_HOME:-$HOME/.config}/caelestia/cli.json" 2>/dev/null)

setsid gpu-screen-recorder "${args[@]}" -o "$state/recording.mp4" </dev/null >"$state/log.txt" 2>&1 &
pid=$!
runtime="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/caelestia"
mkdir -p "$runtime"
# Everything up to the ")" of the name is cut, which leaves the start time 20th
ticks=$(sed 's/.*) //' "/proc/$pid/stat" 2>/dev/null | cut -d' ' -f20)
jq -nc --argjson pid "$pid" --argjson ticks "${ticks:-0}" --arg out "$state/recording.mp4" --argjson now "$(date +%s%3N)" \
    '{pid: $pid, startTicks: $ticks, outputPath: $out, region: "", startedAt: $now, pausedSince: 0, pausedTotal: 0}' \
    >"$runtime/record.json.tmp" && mv "$runtime/record.json.tmp" "$runtime/record.json"
id=$(notify -p "Recording started" "Stop it from the sidebar")
jq -nc --argjson id "${id:-0}" '{notificationId: $id, clipboard: false, quiet: false}' >"$runtime/record-session.json"
sleep 1
if ! kill -0 "$pid" 2>/dev/null; then
    notify "Recording failed" "$(tail -n 2 "$state/log.txt")"
    exit 1
fi
