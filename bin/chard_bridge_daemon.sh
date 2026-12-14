#!/bin/bash
# shadowed1
#   chard_bridge_daemon              runs inside Crostini (the Termina/penguin VM).
#   chard_bridge_daemon              watch forever (systemd runs this)
#   chard_bridge_daemon sync         one sync pass, then exit
#   chard_bridge_daemon startup      ask about auto-start and install the service
#   chard_bridge_daemon stop         stop the service, kill the daemon, clear the lock
#   chard_bridge_daemon status       show the service and the running instance

RED=$'\033[31m'
GREEN=$'\033[32m'
YELLOW=$'\033[33m'
BLUE=$'\033[34m'
MAGENTA=$'\033[35m'
CYAN=$'\033[36m'
BOLD=$'\033[1m'
RESET=$'\033[0m'

ICON_SIZES="16 24 32 48 64 96 128 256"
SERVICE_NAME="chard-bridge-daemon"
HICOLOR="/usr/share/icons/hicolor"
POLL_INTERVAL="${CHARD_BRIDGE_POLL:-5}"
DEEP_INTERVAL="${CHARD_BRIDGE_DEEP:-60}"
SERVICE_FILE="/etc/systemd/system/${SERVICE_NAME}.service"
LEGACY_UNITS="chard_bridge_daemon chard-bridge chard_bridge_daemon.service chard-bridge.service"

detect_shared() {
    local c
    for c in "/mnt/chromeos/MyFiles/Downloads" \
             "/mnt/shared/MyFiles/Downloads" \
             "/mnt/chromeos/shared/MyFiles/Downloads"; do
        if [ -d "$c" ]; then
            echo "$c"
            return 0
        fi
    done
    c=$(find /mnt -maxdepth 5 -type d -path '*/MyFiles/Downloads' 2>/dev/null | sort -u)
    for d in $c; do
        if [ -w "$d" ]; then
            echo "$d"
            return 0
        fi
    done
    for d in $c; do
        echo "$d"
        return 0
    done
    return 1
}

wait_for_shared() {
    local elapsed=0
    local interval=5
    local timeout=60

    while [ $elapsed -lt $timeout ]; do
        if detect_shared > /dev/null 2>&1; then
            return 0
        fi
        echo "${YELLOW}[chard_bridge_daemon] waiting for Downloads folder to be shared... (${elapsed}s/${timeout}s)${RESET}"
        sleep $interval
        elapsed=$((elapsed + interval))
    done
    return 1
}

CMD="${1:-run}"

if ! SHARED="$(detect_shared)"; then
    echo "${YELLOW}[chard_bridge_daemon] Downloads folder not yet available, waiting up to 60s...${RESET}"
    if wait_for_shared; then
        SHARED="$(detect_shared)"
    else
        SHARED=""
    fi
fi

if [ -z "$SHARED" ]; then
    echo "${RED}${BOLD}[chard_bridge_daemon] ERROR:${RESET} Downloads folder is not shared with Linux."
    echo "${YELLOW}Please enable sharing for Downloads in ChromeOS settings and retry.${RESET}"
    if [ "$CMD" != "stop" ] && [ "$CMD" != "status" ]; then
        exit 1
    fi
    echo "${YELLOW}[chard_bridge_daemon] ${CMD} still runs without the shared folder.${RESET}"
fi

resolve_icons_dir() {
    local d
    for d in "$SHARED/.chard_icons" "$SHARED/chard_icons"; do
        if [ -d "$d/icons_src" ] || [ -d "$d/desktops" ]; then
            echo "$d"
            return 0
        fi
    done
    for d in "$SHARED/.chard_icons" "$SHARED/chard_icons"; do
        if [ -d "$d" ]; then
            echo "$d"
            return 0
        fi
    done
    echo "$SHARED/.chard_icons"
}

DESKTOPS_DST="/usr/share/applications"
PIXMAPS_DST="/usr/share/pixmaps"
CHARD_ICONS=""
DESKTOPS_SRC=""
ICONS_SRC=""
STAGE_SRC=""
SYNC_TRIGGER=""
HEARTBEAT=""
MANIFEST=""
LAUNCH_LOG=""
LOCK=""
SYNC_STAMP=""

if [ "$(id -u)" -eq 0 ]; then
    PRIV=""
elif command -v sudo > /dev/null 2>&1 && sudo -n true 2> /dev/null; then
    PRIV="sudo"
else
    PRIV=""
fi

as_root() {
    if [ -n "$PRIV" ]; then $PRIV "$@"; else "$@"; fi
}

if [ -n "$SHARED" ]; then
    CHARD_ICONS="$(resolve_icons_dir)"
    DESKTOPS_SRC="$CHARD_ICONS/desktops"
    ICONS_SRC="$CHARD_ICONS/icons"
    STAGE_SRC="$CHARD_ICONS/icons_src"
    SYNC_TRIGGER="$CHARD_ICONS/.sync_now"
    HEARTBEAT="$CHARD_ICONS/.bridge_heartbeat"
    MANIFEST="$CHARD_ICONS/.installed_stubs"
    LAUNCH_LOG="$CHARD_ICONS/.launch_log"
    LOCK="$CHARD_ICONS/.bridge_daemon.lock"
    SYNC_STAMP="$CHARD_ICONS/.sync_stamp"
    mkdir -p "$CHARD_ICONS" "$CHARD_ICONS/launch" "$CHARD_ICONS/desktops" 2>/dev/null
    echo "${CYAN}${BOLD}[chard_bridge_daemon] shared path: ${SHARED}${RESET}"
    echo "${CYAN}[chard_bridge_daemon] icon folder:   ${CHARD_ICONS}${RESET}"
fi

heartbeat() {
    printf '%(%Y-%m-%d %H:%M:%S)T\n' -1 > "$HEARTBEAT" 2>/dev/null
}

stamp() {
    printf '%(%Y-%m-%d %H:%M:%S)T\n' -1 > "$SYNC_STAMP" 2>/dev/null
}

tree_changed() {
    [ -f "$SYNC_STAMP" ] || return 0
    [[ "$DESKTOPS_SRC" -nt "$SYNC_STAMP" ]] && return 0
    [[ "$ICONS_SRC" -nt "$SYNC_STAMP" ]] && return 0
    [[ "$STAGE_SRC" -nt "$SYNC_STAMP" ]] && return 0
    return 1
}

BRIDGE_TEMPLATE=$(cat <<'BRIDGE_EOF'
#!/bin/bash
DESKTOP_FILE_ID="$*"
[ -z "$DESKTOP_FILE_ID" ] && exit 1

found=""
for base in /mnt/chromeos/MyFiles/Downloads /mnt/shared/MyFiles/Downloads /mnt/chromeos/shared/MyFiles/Downloads; do
    for name in .chard_icons chard_icons; do
        if [ -d "$base/$name/desktops" ] || [ -d "$base/$name" ]; then
            found="$base/$name"
            break 2
        fi
    done
done
if [ -z "$found" ]; then
    found=$(find /mnt -maxdepth 5 -type d -name ".chard_icons" 2>/dev/null | head -1)
fi
[ -z "$found" ] && exit 1

mkdir -p "$found/launch" 2>/dev/null
touch "$found/launch/$DESKTOP_FILE_ID" 2>/dev/null
printf '%s  launch requested: %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$DESKTOP_FILE_ID" >> "$found/.launch_log" 2>/dev/null
exit 0
BRIDGE_EOF
)

ensure_bridge() {
    local force
    for force in "$CHARD_ICONS/.force_bridge" "$SHARED/chard_icons/.force_bridge"; do
        [ -f "$force" ] && rm -f "$force"
    done

    if [ -f "/bin/chard_bridge" ] && grep -q 'CHARD_BRIDGE_V2' /bin/chard_bridge 2>/dev/null; then
        return 0
    fi

    echo "${BLUE}[chard_bridge_daemon] installing /bin/chard_bridge...${RESET}"
    printf '%s\n' "$BRIDGE_TEMPLATE" | as_root tee /bin/chard_bridge > /dev/null
    as_root chmod +x /bin/chard_bridge
}

needs_copy() {
    [ -f "$2" ] || return 0
    [[ "$1" -nt "$2" ]]
}

sync_desktops() {
    local changed=0 df name dst content installed
    local -a stubs=()

    for df in "$DESKTOPS_SRC"/*.desktop; do
        [ -f "$df" ] || continue
        name=${df##*/}
        stubs+=("$name")
        dst="$DESKTOPS_DST/$name"
        if needs_copy "$df" "$dst"; then
            content=$(<"$df")
            [[ "$content" != *CHARD-STUB* ]] && continue
            as_root cp "$df" "$dst" 2>/dev/null || continue
            as_root chmod 644 "$dst" 2>/dev/null
            changed=$((changed+1))
        fi
    done

    if [ ${#stubs[@]} -gt 0 ]; then
        printf '%s\n' "${stubs[@]}" > "$MANIFEST" 2>/dev/null
    fi

    for installed in "$DESKTOPS_DST"/chard-*.desktop; do
        [ -f "$installed" ] || continue
        name=${installed##*/}
        [ -f "$DESKTOPS_SRC/$name" ] && continue
        content=$(<"$installed")
        [[ "$content" != *CHARD-STUB* ]] && continue
        as_root rm -f "$installed" 2>/dev/null
        changed=$((changed+1))
        echo "${YELLOW}[chard_bridge_daemon] removed stale stub: ${BOLD}$name ${RESET}"
    done

    if [ $changed -gt 0 ]; then
        as_root update-desktop-database "$DESKTOPS_DST" 2>/dev/null
        echo "${GREEN}[chard_bridge_daemon] synced ${BOLD}$changed${RESET}${GREEN} desktop changes${RESET}"
    fi
}

ICON_COPIED=0
mirror_icon_dir() {
    local dir="$1" icon_name="$2" want_px="$3"
    local size src dst px stem files f big=0
    local -A square=() plain=()

    files=( "$dir"/*.png )
    for f in "${files[@]}"; do
        stem=${f##*/}
        stem=${stem%.png}
        [[ "$stem" =~ ^([0-9]+)(-square)?$ ]] || continue
        size=${BASH_REMATCH[1]}
        if [ -n "${BASH_REMATCH[2]}" ]; then square[$size]="$f"; else plain[$size]="$f"; fi
        (( size > big )) && big=$size
    done
    (( big == 0 )) && return 0

    for size in $ICON_SIZES; do
        src="${square[$size]:-${plain[$size]:-}}"
        [ -n "$src" ] || continue
        dst="$HICOLOR/${size}x${size}/apps/$icon_name.png"
        if needs_copy "$src" "$dst"; then
            as_root cp "$src" "$dst" 2>/dev/null || continue
            ICON_COPIED=$((ICON_COPIED+1))
        fi
    done

    if [ "$want_px" = 1 ]; then
        src="${square[$big]:-${plain[$big]:-}}"
        px="$PIXMAPS_DST/$icon_name.png"
        needs_copy "$src" "$px" && as_root cp "$src" "$px" 2>/dev/null
    fi
    return 0
}

sync_icons() {
    local dir name icon_name size px

    [ -d "$PIXMAPS_DST" ] || as_root mkdir -p "$PIXMAPS_DST" 2>/dev/null
    for size in $ICON_SIZES; do
        px="$HICOLOR/${size}x${size}/apps"
        [ -d "$px" ] || as_root mkdir -p "$px" 2>/dev/null
    done

    ICON_COPIED=0

    for dir in "$ICONS_SRC"/*; do
        [ -d "$dir" ] || continue
        [ -f "$dir/.icon_name" ] || continue
        icon_name=$(<"$dir/.icon_name")
        [ -n "$icon_name" ] || continue
        mirror_icon_dir "$dir" "$icon_name" 1
    done

    for dir in "$STAGE_SRC"/*; do
        [ -d "$dir" ] || continue
        name=${dir##*/}
        mirror_icon_dir "$dir" "$name" 0
    done

    if [ $ICON_COPIED -gt 0 ]; then
        as_root gtk-update-icon-cache "$HICOLOR" 2>/dev/null || true
        echo "${BLUE}[chard_bridge_daemon] mirrored ${BOLD}$ICON_COPIED${RESET} ${BLUE}icons${RESET}"
    fi
}

clean_legacy_units() {
    local u
    for u in $LEGACY_UNITS; do
        sudo systemctl stop "$u" 2>/dev/null || true
        sudo systemctl disable "$u" 2>/dev/null || true
        sudo rm -f "/etc/systemd/system/${u}.service" 2>/dev/null
        sudo rm -f "/etc/systemd/system/multi-user.target.wants/${u}.service" 2>/dev/null
    done
    sudo systemctl daemon-reload 2>/dev/null
}

cmdline_is_daemon() {
    local toks i j
    IFS=$' \t\n' read -r -a toks <<< "$1"
    [ ${#toks[@]} -gt 0 ] || return 1
    i=-1
    for ((j=0; j<${#toks[@]}; j++)); do
        case "${toks[j]}" in
            *chard_bridge_daemon|*chard_bridge_daemon.sh) i=$j; break ;;
        esac
    done
    ((i >= 0)) || return 1
    ((i <= 1)) || return 1
    for ((j=i+1; j<${#toks[@]}; j++)); do
        case "${toks[j]}" in
            run) continue ;;
            *) return 1 ;;
        esac
    done
    return 0
}

is_daemon_pid() {
    local pid="$1"
    [ -e "/proc/$pid/cmdline" ] || return 1
    cmdline_is_daemon "$(tr '\0' ' ' < "/proc/$pid/cmdline" 2>/dev/null)"
}

daemon_pids() {
    local pid out=""
    if command -v pgrep >/dev/null 2>&1; then
        for pid in $(pgrep -f 'chard_bridge_daemon' 2>/dev/null); do
            is_daemon_pid "$pid" && out="$out $pid"
        done
    elif command -v ps >/dev/null 2>&1; then
        for pid in $(ps -eo pid,args 2>/dev/null | awk '/chard_bridge_daemon/ {print $1}'); do
            is_daemon_pid "$pid" && out="$out $pid"
        done
    else
        for pid in $(ls /proc 2>/dev/null); do
            case "$pid" in ''|*[!0-9]) continue ;; esac
            is_daemon_pid "$pid" && out="$out $pid"
        done
    fi
    echo ${out# }
}

stop_daemon_processes() {
    local pids pid remaining waited
    pids=$(daemon_pids)
    if [ -z "$pids" ]; then
        echo "${GREEN}[chard_bridge_daemon] no daemon process running${RESET}"
        return 0
    fi
    echo "${BLUE}[chard_bridge_daemon] terminating instance(s): ${BOLD}${pids}${RESET}"
    for pid in $pids; do
        kill -TERM "$pid" 2>/dev/null || sudo kill -TERM "$pid" 2>/dev/null
    done
    waited=0
    remaining=""
    while [ $waited -lt 10 ]; do
        remaining=""
        for pid in $pids; do
            is_daemon_pid "$pid" && remaining="$remaining $pid"
        done
        [ -z "$remaining" ] && break
        sleep 1
        waited=$((waited + 1))
    done
    for pid in $remaining; do
        echo "${YELLOW}[chard_bridge_daemon] SIGKILL ${BOLD}${pid}${RESET}"
        kill -KILL "$pid" 2>/dev/null || sudo kill -KILL "$pid" 2>/dev/null
    done
    echo "${GREEN}[chard_bridge_daemon] daemon process(es) ended${RESET}"
}

lock_candidates() {
    local base name
    [ -n "$LOCK" ] && echo "$LOCK"
    for base in "/mnt/chromeos/MyFiles/Downloads" "/mnt/shared/MyFiles/Downloads" "/mnt/chromeos/shared/MyFiles/Downloads"; do
        for name in ".chard_icons" "chard_icons"; do
            echo "$base/$name/.bridge_daemon.lock"
        done
    done
}

release_lock() {
    local p removed=0
    for p in $(lock_candidates); do
        [ -f "$p" ] || continue
        rm -f "$p" 2>/dev/null || sudo rm -f "$p" 2>/dev/null
        if [ -f "$p" ]; then
            echo "${RED}[chard_bridge_daemon] could not remove lock: ${BOLD}${p}${RESET}"
        else
            removed=$((removed + 1))
            echo "${YELLOW}[chard_bridge_daemon] lock removed: ${BOLD}${p}${RESET}"
        fi
    done
    [ $removed -eq 0 ] && echo "${CYAN}[chard_bridge_daemon] no lock file present${RESET}"
}

acquire_lock() {
    command -v flock >/dev/null 2>&1 || return 0
    exec 8>"$LOCK" 2>/dev/null || return 0
    if ! flock -n 8 2>/dev/null; then
        return 1
    fi
    printf '%s\n' "$$" >&8 2>/dev/null
    return 0
}

run_daemon() {
    if ! acquire_lock; then
        echo "${YELLOW}[chard_bridge_daemon] another instance holds the lock - this copy exits${RESET}"
        return 0
    fi
    trap 'rm -f "$LOCK" 2>/dev/null' EXIT
    ensure_bridge
    sync_desktops
    sync_icons
    heartbeat
    stamp

    echo
    echo "${GREEN}[chard_bridge_daemon] monitoring shortcut folder...${RESET}"
    echo "${CYAN}[chard_bridge_daemon] poll ${POLL_INTERVAL}s, deep pass every ${DEEP_INTERVAL}s${RESET}"

    local waited=0 dirty beat=0
    while true; do
        dirty=0
        if [ -f "$SYNC_TRIGGER" ]; then
            rm -f "$SYNC_TRIGGER" 2>/dev/null
            dirty=1
        elif tree_changed; then
            dirty=1
        elif [ $waited -ge $DEEP_INTERVAL ]; then
            dirty=1
        fi

        if [ $dirty -gt 0 ]; then
            sync_desktops
            sync_icons
            heartbeat
            stamp
            waited=0
        fi

        if [ $beat -ge 30 ]; then
            heartbeat
            beat=0
        fi

        sleep $POLL_INTERVAL
        waited=$((waited + POLL_INTERVAL))
        beat=$((beat + POLL_INTERVAL))
    done
}

cmd_stop() {
    echo "${CYAN}${BOLD}[chard_bridge_daemon] stopping${RESET}"

    if command -v systemctl >/dev/null 2>&1; then
        sudo systemctl stop "$SERVICE_NAME" 2>/dev/null || true
        sudo systemctl disable "$SERVICE_NAME" 2>/dev/null || true
        sudo rm -f "$SERVICE_FILE" 2>/dev/null
        clean_legacy_units
    fi

    stop_daemon_processes
    release_lock

    echo
    echo "${GREEN}${BOLD}Stopped.${RESET} service removed, daemon killed, lock cleared."
    echo "${YELLOW}To start again: ${BOLD}chard_bridge_daemon startup${RESET}"
    echo
}

cmd_startup() {
    printf "${CYAN}${BOLD}Enable auto-start with Crostini? [Y/n]: ${RESET}"
    read -r answer

    case "${answer,,}" in
        ""|y|yes) _startup_enable ;;
        n|no)     _startup_disable ;;
        *) echo "${RED}No changes made.${RESET}"; exit 1 ;;
    esac
}

_startup_enable() {
    if ! detect_shared > /dev/null 2>&1; then
        echo
        echo "${RED}${BOLD}Cannot enable startup.${RESET}"
        echo "${YELLOW}Please share your Downloads folder with Linux first.${RESET}"
        exit 1
    fi

    echo
    echo "${CYAN}Installing systemd service (${BOLD}$SERVICE_NAME${RESET}${CYAN})...${RESET}"
    echo

    clean_legacy_units
    stop_daemon_processes

    sudo tee "$SERVICE_FILE" > /dev/null << SERVICE_EOF
[Unit]
Description=Chard Bridge Daemon
After=systemd-sysusers.service
After=cros-sftp.service

[Service]
Type=simple
ExecStart=/bin/chard_bridge_daemon
Restart=on-failure
RestartSec=10
TimeoutStartSec=90

[Install]
WantedBy=multi-user.target
SERVICE_EOF

    sudo chmod 644 "$SERVICE_FILE"
    sudo systemctl daemon-reload
    sudo systemctl enable --now "$SERVICE_NAME"
    sudo systemctl --no-pager status "$SERVICE_NAME" 2>/dev/null | head -8
    echo
    echo "${GREEN}${BOLD}Startup enabled.${RESET}"
    echo
}

_startup_disable() {
    sudo systemctl stop "$SERVICE_NAME" 2>/dev/null || true
    sudo systemctl disable "$SERVICE_NAME" 2>/dev/null || true
    sudo rm -f "$SERVICE_FILE" 2>/dev/null
    clean_legacy_units
    echo "${YELLOW}Startup disabled.${RESET}"
}

_cmd_status() {
    local p holder
    if [ -n "$SHARED" ]; then
        echo "shared path:   $SHARED"
        echo "icon folder:   $CHARD_ICONS"
        echo "desktops here: $(ls "$DESKTOPS_SRC" 2>/dev/null | wc -l)"
    fi
    echo "installed in VM: $(grep -l CHARD-STUB /usr/share/applications/*.desktop 2>/dev/null | wc -l)"
    sudo systemctl --no-pager status "$SERVICE_NAME" 2>/dev/null || echo "service $SERVICE_NAME not installed"
    echo "daemon pids: $(daemon_pids)"
    [ -n "$HEARTBEAT" ] && [ -f "$HEARTBEAT" ] && echo "last heartbeat: $(cat "$HEARTBEAT")"
    for p in $(lock_candidates); do
        [ -f "$p" ] || continue
        holder=$(cat "$p" 2>/dev/null)
        if [ -n "$holder" ] && kill -0 "$holder" 2>/dev/null; then
            echo "lock holder:   $holder  ($p)"
        else
            echo "stale lock:    $p (holder ${holder:-none} is not running)"
        fi
    done
}

case "${1:-run}" in
    startup) cmd_startup ;;
    stop)    cmd_stop ;;
    status)  _cmd_status ;;
    sync)    ensure_bridge; sync_desktops; sync_icons; heartbeat; stamp ;;
    bridge)  ensure_bridge; echo "${GREEN}[chard_bridge_daemon] /bin/chard_bridge installed${RESET}" ;;
    run|"")  run_daemon ;;
    *)       echo "Usage: $0 {startup|stop|status|sync|bridge}" ;;
esac
