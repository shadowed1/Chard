#!/bin/bash
# Runs on ChromeOS and writes volumes to files for chardwire to read in chroot

if ls /.chardrc > /dev/null 2>&1; then
    echo "${RED}chard_volume must be run from the host shell, not inside Chard.${RESET}"
    sleep 3
    exit 1
fi

for file in .chard_volume .chard_hdmi .chard_bluetooth .chard_usb .chard_muted .chard_mic_gain .chard_device; do
    if [ ! -f "$CHARD_ROOT/$CHARD_HOME/$file" ]; then
        sudo touch "$CHARD_ROOT/$CHARD_HOME/$file"
        sudo chown 1000:1000 "$CHARD_ROOT/$CHARD_HOME/$file"
    fi
done
update_volume() {
    local output
    output=$(cras_test_client 2>/dev/null)
    active_out=$(echo "$output" | sed -n '/^Output Nodes:/,/Input Devices:/p' | awk '$5 == "yes" && $8 ~ /^(INTERNAL_SPEAKER|HEADPHONE|HDMI|BLUETOOTH|USB)/ {name=$9; gsub(/^[0-9*]*/, "", name); if (name == "") name=$10; print $7 "\t" $8 "\t" $3 "\t" name}' | sort -t$'\t' -k1,1rn | head -n 1)
    volume=$(cut -f3 <<< "$active_out")
    case "$(cut -f2 <<< "$active_out")" in
        INTERNAL_SPEAKER|HEADPHONE) echo "$(cut -f4 <<< "$active_out")" > "$CHARD_ROOT/$CHARD_HOME/.chard_device" ;;
        *) echo "" > "$CHARD_ROOT/$CHARD_HOME/.chard_device" ;;
    esac
    hdmi=$(echo "$output" | grep "Output Nodes:" -A 20 | grep "HDMI" | grep "yes" | head -n 1 | sed -n 's/.*HDMI[[:space:]]*[0-9]*\*\?//p')
    bluetooth=$(echo "$output" | grep "Output Nodes:" -A 20 | grep "BLUETOOTH" | grep "yes" | head -n 1 | sed -n 's/.*BLUETOOTH[[:space:]]*[0-9]*\*\?//p')
    usb_node=$(echo "$output" | grep "Output Nodes:" -A 20 | grep "USB" | grep "yes" | head -n 1)
    active_mic=$(echo "$output" | sed -n '/^Input Nodes:/,/Attached clients:/p' | awk '$5 == "yes" && $8 ~ /^(INTERNAL_MIC|MIC|FRONT_MIC|REAR_MIC|BLUETOOTH)/ {print $7 "\t" ($8 == "MIC" ? 0 : 1) "\t" $0}' | sort -t$'\t' -k1,1rn -k2,2n | head -n 1 | cut -f3-)
    gain=$(awk '{print $4}' <<< "$active_mic")
    mic_name=$(sed 's/.*X\*//' <<< "$active_mic" | sed 's/^[[:space:]]*//')
    [ -z "$mic_name" ] && mic_name="Microphone"
    [ -n "$gain" ] && echo "$mic_name $gain" > "$CHARD_ROOT/$CHARD_HOME/.chard_mic_gain"
    if echo "$output" | grep -q "User muted: Muted"; then
        muted="1"
    else
        muted="0"
    fi
    usb=""
    if [ -n "$usb_node" ]; then
        device_id=$(echo "$usb_node" | awk '{print $2}' | cut -d':' -f1)
        usb=$(echo "$output" | grep "Output Devices:" -A 50 | grep "^[[:space:]]*${device_id}[[:space:]]" | awk '{$1=$2=$3=""; print $0}' | sed 's/^[[:space:]]*//')
    fi
    [ -n "$volume" ] && echo "$volume" > "$CHARD_ROOT/$CHARD_HOME/.chard_volume"
    echo "$muted" > "$CHARD_ROOT/$CHARD_HOME/.chard_muted"
    echo "" > "$CHARD_ROOT/$CHARD_HOME/.chard_hdmi"
    echo "" > "$CHARD_ROOT/$CHARD_HOME/.chard_bluetooth"
    echo "" > "$CHARD_ROOT/$CHARD_HOME/.chard_usb"
    if [ -n "$hdmi" ]; then
        echo "$hdmi" > "$CHARD_ROOT/$CHARD_HOME/.chard_hdmi"
    elif [ -n "$bluetooth" ]; then
        echo "$bluetooth" > "$CHARD_ROOT/$CHARD_HOME/.chard_bluetooth"
    elif [ -n "$usb" ]; then
        echo "$usb" > "$CHARD_ROOT/$CHARD_HOME/.chard_usb"
    fi
}
update_volume
dbus-monitor --system "type='signal',interface='org.chromium.cras.Control'" 2>/dev/null | \
while read -r line; do
    if echo "$line" | grep -q "signal"; then
        update_volume
    fi
done
