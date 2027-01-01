#!/bin/bash
# Runs in chroot and reads volume controls by chard_volume 
RED=$'\033[31m'
GREEN=$'\033[32m'
YELLOW=$'\033[33m'
BLUE=$'\033[34m'
MAGENTA=$'\033[35m'
CYAN=$'\033[36m'
BOLD=$'\033[1m'
RESET=$'\033[0m'

VOLUME_FILE="$HOME/.chard_volume"
MUTED_FILE="$HOME/.chard_muted"
HDMI_FILE="$HOME/.chard_hdmi"
BLUETOOTH_FILE="$HOME/.chard_bluetooth"
USB_FILE="$HOME/.chard_usb"
DEVICE_FILE="$HOME/.chard_device"
MIC_GAIN_FILE="$HOME/.chard_mic_gain"
LAST_MIC_GAIN=""
LAST_VOLUME=""
LAST_MUTED=""
LAST_DEVICE=""
INTERVAL=5

sleep 5

get_active_device() {
    local device=""
    local device_type=""
    if [ -f "$DEVICE_FILE" ]; then
        device=$(cat "$DEVICE_FILE" 2>/dev/null | tr -d '\n')
        [ -n "$device" ] && { echo "$device"; return; }
    fi

    if [ -f "$HDMI_FILE" ]; then
        device=$(cat "$HDMI_FILE" 2>/dev/null | tr -d '\n')
        [ -n "$device" ] && device_type="HDMI"
    fi

    if [ -z "$device" ] && [ -f "$BLUETOOTH_FILE" ]; then
        device=$(cat "$BLUETOOTH_FILE" 2>/dev/null | tr -d '\n')
        [ -n "$device" ] && device_type="Bluetooth"
    fi

    if [ -z "$device" ] && [ -f "$USB_FILE" ]; then
        device=$(cat "$USB_FILE" 2>/dev/null | tr -d '\n')
        [ -n "$device" ] && device_type="USB"
    fi

    if [ -z "$device" ]; then
        echo "Internal Speaker"
    else
        echo "${device_type}: ${device}"
    fi
}

apply_mic_gain() {
    if [ -f "$MIC_GAIN_FILE" ]; then
        read -r line < "$MIC_GAIN_FILE"
        gain_raw=$(echo "$line" | awk '{print $NF}')
        mic_name=$(echo "$line" | awk '{$NF=""; print $0}' | sed 's/[[:space:]]*$//')
        [ -z "$mic_name" ] && mic_name="Microphone"
        gain=$(awk '{printf "%.2f", $1}' <<< "$gain_raw" 2>/dev/null)
        if [[ "$gain" =~ ^[0-9]+\.[0-9]+$ ]] && [ "$gain" != "$LAST_MIC_GAIN" ]; then
            LAST_MIC_GAIN="$gain"
            if command -v pactl >/dev/null 2>&1; then
                SOURCE=$(pactl get-default-source 2>/dev/null)
                if [ -z "$SOURCE" ]; then
                    SOURCE=$(pactl list short sources 2>/dev/null | grep -v monitor | awk 'NR==1 {print $1}')
                fi
                if [ -n "$SOURCE" ]; then
                    pactl set-source-volume "$SOURCE" "$gain" 2>/dev/null
                    echo "${CYAN}${BOLD}${mic_name}${RESET} ${GREEN}${gain}${RESET}"
                else
                    echo "${RED}ERROR: No PulseAudio source found.${RESET}"
                fi
            fi
        fi
    fi
}

apply_volume() {
    if [ -f "$VOLUME_FILE" ]; then
        read -r volume < "$VOLUME_FILE"
    else
        volume=""
    fi

    muted=0
    if [ -f "$MUTED_FILE" ]; then
        read -r muted < "$MUTED_FILE"
        [ "$muted" != "1" ] && muted=0
    fi

    current_device=$(get_active_device)
    effective_volume=$([ "$muted" = "1" ] && echo 0 || echo "$volume")

    if [[ "$effective_volume" =~ ^[0-9]+$ ]] && [ "$effective_volume" -ge 0 ] && [ "$effective_volume" -le 100 ] && [ "$effective_volume" != "$LAST_VOLUME" ]; then
        LAST_VOLUME="$effective_volume"
        vol_units=$(awk -v p="$effective_volume" 'BEGIN {
            x = p / 100;
            gamma = 0.737;
            amp = x ^ gamma;
            units = int(amp * 65536 + 0.5);
            if (units > 65536) units = 65536;
            print units;
        }')
        if command -v wpctl >/dev/null 2>&1; then
            vol_decimal=$(awk -v p="$effective_volume" 'BEGIN {
                x = p / 100;
                gamma = 0.737;
                amp = x ^ gamma;
                printf "%.4f", amp;
            }')
            wpctl set-volume @DEFAULT_AUDIO_SINK@ "$vol_decimal" 2>/dev/null
        fi
        if command -v pactl >/dev/null 2>&1; then
            SINK=$(pactl get-default-sink 2>/dev/null)
            [ -z "$SINK" ] && SINK=$(pactl list short sinks 2>/dev/null | awk 'NR==1 {print $1}')
            [ -n "$SINK" ] && pactl set-sink-volume "$SINK" "$vol_units" 2>/dev/null
        fi
        echo "${CYAN}${BOLD}${current_device}${RESET} ${GREEN}${effective_volume}%${RESET}"
    fi

    if [ "$muted" != "$LAST_MUTED" ]; then
        LAST_MUTED="$muted"
        if command -v wpctl >/dev/null 2>&1; then
            wpctl set-mute @DEFAULT_AUDIO_SINK@ "$muted" 2>/dev/null
        fi
        if command -v pactl >/dev/null 2>&1; then
            SINK=$(pactl get-default-sink 2>/dev/null)
            [ -z "$SINK" ] && SINK=$(pactl list short sinks 2>/dev/null | awk 'NR==1 {print $1}')
            [ -n "$SINK" ] && pactl set-sink-mute "$SINK" "$muted" 2>/dev/null
        fi
        echo "${CYAN}${BOLD}${current_device}${RESET} $([ "$muted" = "1" ] && echo "${RED}Muted${RESET}" || echo "${YELLOW}Unmuted${RESET}")"
    fi

    if [ "$current_device" != "$LAST_DEVICE" ]; then
        LAST_DEVICE="$current_device"
        echo "${BLUE}Device switched to: ${CYAN}${BOLD}${current_device}${RESET}"
    fi
}

FILES=(
    "$HOME/.chard_volume"
    "$HOME/.chard_hdmi"
    "$HOME/.chard_bluetooth"
    "$HOME/.chard_usb"
    "$HOME/.chard_muted"
    "$HOME/.chard_mic_gain"
    "$DEVICE_FILE"
)

for f in "${FILES[@]}"; do
    [ ! -f "$f" ] && touch "$f"
done

tail -n0 --follow=name --retry "${FILES[@]}" 2>/dev/null | while read -r _; do
    apply_volume
    apply_mic_gain
    sleep 0.1
done &

while true; do
    if ! pactl info >/dev/null 2>&1; then
        echo "${MAGENTA}$EPOCHSECONDS: PulseAudio killed by ChromeOS -- Chard is restarting Pulseaudio!${RESET}" >&2
        pulseaudio >/dev/null 2>&1 &
    fi
    sleep "$INTERVAL"
done
