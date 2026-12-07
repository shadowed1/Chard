#!/bin/bash
# chard_shortcut_daemon
# chard_shortcut_daemon start - start daemon
# chard_shortcut_daemon stop - stop daemon
# chard_shortcut_daemon status - check if daemon is running
# chard_shortcut_daemon sync - one-shot sync then exit
# chard_shortcut_daemon check - diagnostics (bridge daemon + missing icons)
RED=$'\033[31m'
GREEN=$'\033[32m'
YELLOW=$'\033[33m'
BLUE=$'\033[34m'
MAGENTA=$'\033[35m'
CYAN=$'\033[36m'
BOLD=$'\033[1m'
RESET=$'\033[0m'
DEFAULT_CHARD_ROOT="/usr/local/chard"
LOG_FILE="$CHARD_ROOT/tmp/chard_shortcut_daemon.log"
PID_FILE="$CHARD_ROOT/tmp/chard_shortcut_daemon.pid"
STATE_FILE="$CHARD_ROOT/tmp/chard_shortcut_daemon.state"
POLL_INTERVAL=20

log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*" >> "$LOG_FILE"
}

die() {
    log "FATAL: $*"
    exit 1
}

resolve_paths() {
    if [ -n "$CHARD_ROOT" ] && [ -f "$CHARD_ROOT/.install_path" ]; then
        CHARD_ROOT=$(sudo cat "$CHARD_ROOT/.install_path")
    elif [ -f "$DEFAULT_CHARD_ROOT/.install_path" ]; then
        CHARD_ROOT="$DEFAULT_CHARD_ROOT"
    else
        CHARD_ROOT="$DEFAULT_CHARD_ROOT"
    fi
    U_HASH=$(sudo ls /home/.shadow/ 2>/dev/null | grep -v 'salt\|root' | head -1)
    [ -z "$U_HASH" ] && die "Could not resolve user hash from /home/.shadow/"
    CHARD_HOME=$(cat "$CHARD_ROOT/.chard_home" 2>/dev/null || echo "/home/chronos")
    CHARD_APPS="$CHARD_ROOT/usr/share/applications"
    CHARD_APPS_USER="$CHARD_ROOT/$CHARD_HOME/.local/share/applications"
    CHARD_APPS_FLATPAK="$CHARD_ROOT/$CHARD_HOME/.local/share/flatpak/exports/share/applications"
    ICONS_HICOLOR_FLATPAK="$CHARD_ROOT/$CHARD_HOME/.local/share/flatpak/exports/share/icons/hicolor"
    ICONS_HICOLOR="$CHARD_ROOT/usr/share/icons/hicolor"
    ICONS_PIXMAPS="$CHARD_ROOT/usr/share/pixmaps"
    SHARED="/home/chronos/user/MyFiles/Downloads/chard_icons"
    STEAM_DIR="$CHARD_ROOT/$CHARD_HOME/.local/share/Steam"
    mkdir -p "$SHARED/desktops" "$SHARED/launch" "$SHARED/icons" "$SHARED/icons_src"
}

watch_sum() {
    {
        for dir in "$CHARD_APPS" "$CHARD_APPS_USER" "$CHARD_APPS_FLATPAK"; do
            [ -d "$dir" ] || continue
            find "$dir" -maxdepth 1 -name '*.desktop' -printf '%f %T@\n' 2>/dev/null
        done
        find "$STEAM_DIR/steamapps" -maxdepth 1 -name 'appmanifest_*.acf' \
            -printf '%f %T@\n' 2>/dev/null
        find "$SHARED/icons_src" -maxdepth 2 -name '*.png' -printf '%p %T@\n' 2>/dev/null
    } | sort | sha256sum | cut -d' ' -f1
}

run_svg_in_chard() {
    [ "${CHARD_AUTO_SVG:-1}" = "1" ] || return 0
    [ -f "$CHARD_ROOT/bin/chard_svg" ] || return 0

    staged=$(ls "$SHARED/icons_src" 2>/dev/null | wc -l)
    if [ "$staged" = "0" ]; then
        log "No staged icons - running chard_svg inside Chard"
        timeout 300 sudo chroot "$CHARD_ROOT" /bin/bash -c \
            "HOME=/home/chronos PATH=/bin:/usr/bin /bin/chard_svg" >> "$LOG_FILE" 2>&1
    fi
}

do_sync() {
    run_svg_in_chard
    sudo "$CHARD_ROOT/bin/chard_shortcut" sync
}

pid_write() { echo $$ > "$PID_FILE"; }
pid_read() { cat "$PID_FILE" 2>/dev/null; }
pid_running() {
    local pid
    pid=$(pid_read)
    [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null
}
pid_clear() { rm -f "$PID_FILE"; }

on_exit() {
    log "Daemon stopping (PID $$)"
    pid_clear
}

on_term() {
    log "Received SIGTERM - shutting down"
    exit 0
}

run_daemon() {
    resolve_paths
    trap on_exit EXIT
    trap on_term TERM INT
    pid_write
    log "chard_shortcut_daemon started (PID $$, $CHARD_ROOT, poll=${POLL_INTERVAL}s)"
    do_sync >> "$LOG_FILE" 2>&1
    local last_checksum=""
    while true; do
        sleep "$POLL_INTERVAL"
        local current_checksum
        current_checksum=$(watch_sum)
        if [ "$current_checksum" != "$last_checksum" ]; then
            last_checksum="$current_checksum"
            do_sync >> "$LOG_FILE" 2>&1
            log "Sync complete"
        fi
    done
}

sync_aliases() {
    local bashrc="$CHARD_ROOT/$CHARD_HOME/.bashrc"
    local aliases_file="$SHARED/.chard_aliases"
    > "$aliases_file"
    if [ -f "$bashrc" ]; then
        grep -E "^alias " "$bashrc" | while read -r line; do
            local aname aval
            aname=$(echo "$line" | sed "s/alias \([^=]*\)=.*/\1/")
            aval=$(echo "$line" | sed "s/alias [^=]*=['\"]//;s/['\"]$//")
            echo "$aname=$aval" >> "$aliases_file"
        done
        log "Aliases synced ($(wc -l < "$aliases_file") entries)"
    fi
}

CMD="${1:-start}"
case "$CMD" in
    start)
        if pid_running; then
            echo "${GREEN}chard_shortcut_daemon already running (PID $(pid_read)) ${RESET}" >&2
            exit 0
        fi
        resolve_paths
        nohup "$0" _run >> "$LOG_FILE" 2>&1 &
        echo
        echo "${CYAN}[Chard Shortcut daemon] started (PID $!) ${RESET}"
        echo "${CYAN}${DIM}log: $LOG_FILE${RESET}"
        ;;

    stop)
        if pid_running; then
            local pid
            pid=$(pid_read)
            kill "$pid" 2>/dev/null
            local i=0
            while pid_running && [ $i -lt 10 ]; do
                sleep 0.5
                i=$((i + 1))
            done
            pid_running && kill -9 "$pid" 2>/dev/null
            pid_clear
            echo
            echo "${RED}chard_shortcut_daemon stopped ${RESET}"
        else
            echo "${RED}chard_shortcut_daemon not running ${RESET}"
        fi
        ;;

    status)
        if pid_running; then
            echo "${CYAN}chard_shortcut_daemon running (PID $(pid_read)) ${RESET}"
            echo "${YELLOW}last log lines:${RESET}"
            tail -6 "$LOG_FILE" 2>/dev/null
        else
            echo "${RED}chard_shortcut_daemon not running ${RESET}"
        fi
        ;;

    sync)
        resolve_paths
        sync_aliases
        do_sync
        echo "${GREEN}One-shot sync complete. See $LOG_FILE for details. ${RESET}"
        ;;

    check)
        resolve_paths
        sudo "$CHARD_ROOT/bin/chard_shortcut" check
        ;;

    _run)
        resolve_paths
        sync_aliases
        run_daemon
        ;;

    *)
        echo "Usage: $0 {start|stop|status|sync|check}" >&2
        ;;
esac
