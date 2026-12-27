#!/bin/bash
# nosleep.sh
if ! ( grep -q '^CHROMEOS_RELEASE_BOARD=' /etc/lsb-release 2>/dev/null && [ -f /home/chronos/user/.bashrc ] ); then
    exit 0
fi

LOCK_FILE="/tmp/.nosleep.lock"
PID_FILE="/tmp/nosleep.pid"
INTERVAL="${NOSLEEP_INTERVAL:-180}"

send_activity() {
    dbus-send --system --type=method_call \
        --dest=org.chromium.PowerManager \
        /org/chromium/PowerManager \
        org.chromium.PowerManager.HandleUserActivity int32:0 int32:0
}

is_running() {
    local pid
    pid=$(cat "$PID_FILE" 2>/dev/null)
    [[ -n "$pid" ]] && kill -0 "$pid" 2>/dev/null
}

start() {
    if is_running; then
        return 0
    fi

    (
        exec 200>"$LOCK_FILE"
        if ! flock -n 200; then
            exit 0
        fi
        echo "$BASHPID" > "$PID_FILE"
        while :; do
            send_activity
            sleep "$INTERVAL"
        done
    ) &
    disown
}

stop() {
    if is_running; then
        pid=$(cat "$PID_FILE")
        kill "$pid" 2>/dev/null
    fi
    rm -f "$PID_FILE" "$LOCK_FILE"
}

if ! command -v dbus-send >/dev/null 2>&1; then
    exit 1
fi

case "${1:-start}" in
    start)  start ;;
    stop)   stop ;;
    *)      echo "usage: sudo $0 [start|stop]"; exit 1 ;;
esac
