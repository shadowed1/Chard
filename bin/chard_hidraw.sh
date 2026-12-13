#!/bin/bash
# chard_hidraw - enable hotswapping PS5 controllers hopefully

CHROMEOS_DIR="/home/chronos/user/MyFiles/Downloads"
LOG_FILE="/tmp/chard_hidraw.log"

log() {
    printf '%(%Y-%m-%d %H:%M:%S)T %s\n' -1 "$*" >> "$LOG_FILE"
}

if ! command -v inotifywait >/dev/null 2>&1; then
    echo "inotifywait not found (install inotify-tools). Exiting." >&2
    exit 1
fi

if [[ ! -d "$CHROMEOS_DIR" ]]; then
    echo "Guard directory $CHROMEOS_DIR not found. Exiting."
    exit 1
fi

grant_perms() {
    for dev in /dev/hidraw*; do
        if [[ -e "$dev" ]]; then
            sudo chmod 666 "$dev" 2>/dev/null && log "chmod 666 $dev" || log "FAILED chmod $dev"
        fi
    done
}

log "=== chard_hidraw starting (PID $$) ==="
grant_perms

while true; do
    event=$(inotifywait \
        -q \
        --format '%e %f' \
        -e create -e delete \
        /dev 2>/dev/null) || true

    if [[ "$event" != *hidraw* ]]; then
        sleep 1
        continue
    fi

    log "Event: $event"
    sleep 0.2
    grant_perms
done
