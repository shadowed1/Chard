#!/bin/bash
# shadowed1
# chard_bridge_daemon - runs inside Crostini (the Termina/penguin VM).

#   chard_bridge_daemon              watch forever (systemd runs this)
#   chard_bridge_daemon sync         one sync pass, then exit
#   chard_bridge_daemon startup      ask about auto-start and install the service
#   chard_bridge_daemon stop         stop and remove the service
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

if ! SHARED="$(detect_shared)"; then
    echo "${YELLOW}[chard_bridge_daemon] Downloads folder not yet available, waiting up to 60s...${RESET}"
    if wait_for_shared; then
        SHARED="$(detect_shared)"
    else
        echo "${RED}${BOLD}[chard_bridge_daemon] ERROR:${RESET} Downloads folder is not shared with Linux."
        echo "${YELLOW}Please enable sharing for Downloads in ChromeOS settings and retry.${RESET}"
        exit 1
    fi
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

CHARD_ICONS="$(resolve_icons_dir)"
DESKTOPS_SRC="$CHARD_ICONS/desktops"
ICONS_SRC="$CHARD_ICONS/icons"
STAGE_SRC="$CHARD_ICONS/icons_src"
DESKTOPS_DST="/usr/share/applications"
PIXMAPS_DST="/usr/share/pixmaps"
SYNC_TRIGGER="$CHARD_ICONS/.sync_now"
HEARTBEAT="$CHARD_ICONS/.bridge_heartbeat"
MANIFEST="$CHARD_ICONS/.installed_stubs"
LAUNCH_LOG="$CHARD_ICONS/.launch_log"
LOCK="$CHARD_ICONS/.bridge_daemon.lock"

mkdir -p "$CHARD_ICONS" "$CHARD_ICONS/launch" "$CHARD_ICONS/desktops" 2>/dev/null

echo "${CYAN}${BOLD}[chard_bridge_daemon] shared path: ${SHARED}${RESET}"
echo "${CYAN}[chard_bridge_daemon] icon folder:   ${CHARD_ICONS}${RESET}"

heartbeat() {
    echo "$(date '+%Y-%m-%d %H:%M:%S')" > "$HEARTBEAT" 2>/dev/null
}

BRIDGE_TEMPLATE=$(cat <<'BRIDGE_EOF'
#!/bin/bash
# CHARD_BRIDGE_V2 - one shelf click in, one trigger file out.
# Ash splits an unquoted Exec on spaces, so a two-word shortcut name can arrive as
# several argv words. Re-join them: the desktop file id is everything we were given.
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
    printf '%s\n' "$BRIDGE_TEMPLATE" | sudo tee /bin/chard_bridge > /dev/null
    sudo chmod +x /bin/chard_bridge
}

# opaque art reads better in VM menus than a transparent-corner disc
pick_icon() {
    local dir="$1" size="$2"
    if [ -f "$dir/${size}-square.png" ]; then
        echo "$dir/${size}-square.png"
    else
        echo "$dir/${size}.png"
    fi
}

sync_desktops() {
    local changed=0
    for df in "$DESKTOPS_SRC"/*.desktop; do
        [ -f "$df" ] || continue
        grep -q 'CHARD-STUB' "$df" 2>/dev/null || continue

        local name=$(basename "$df")
        echo "$name" >> "$MANIFEST" 2>/dev/null

        if ! diff -q "$df" "$DESKTOPS_DST/$name" > /dev/null 2>&1; then
            sudo cp "$df" "$DESKTOPS_DST/$name"
            sudo chmod 644 "$DESKTOPS_DST/$name"
            changed=$((changed+1))
        fi
    done

    for installed in "$DESKTOPS_DST"/chard-*.desktop; do
        [ -f "$installed" ] || continue
        grep -q 'CHARD-STUB' "$installed" 2>/dev/null || continue
        local name=$(basename "$installed")
        if [ ! -f "$DESKTOPS_SRC/$name" ]; then
            sudo rm -f "$installed"
            changed=$((changed+1))
            echo "${YELLOW}[chard_bridge_daemon] removed stale stub: ${BOLD}$name ${RESET}"
        fi
    done

    if [ $changed -gt 0 ]; then
        sudo update-desktop-database "$DESKTOPS_DST" 2>/dev/null
        echo "${GREEN}[chard_bridge_daemon] synced ${BOLD}$changed${RESET}${GREEN} desktop changes${RESET}"
    fi
}

sync_icons() {
    local count=0
    for app_icon_dir in "$ICONS_SRC"/*/; do
        [ -d "$app_icon_dir" ] || continue

        local icon_name_file="$app_icon_dir/.icon_name"
        [ -f "$icon_name_file" ] || continue
        local icon_name=$(cat "$icon_name_file")

        for size in $ICON_SIZES; do
            local src=$(pick_icon "$app_icon_dir" "$size")
            [ -f "$src" ] || continue

            local dst_dir="/usr/share/icons/hicolor/${size}x${size}/apps"
            sudo mkdir -p "$dst_dir"
            local dst="$dst_dir/${icon_name}.png"

            if [ ! -f "$dst" ] || ! diff -q "$src" "$dst" > /dev/null 2>&1; then
                sudo cp "$src" "$dst"
                count=$((count+1))
            fi

            local px="$PIXMAPS_DST/${icon_name}.png"
            if [ ! -f "$px" ] || ! diff -q "$src" "$px" > /dev/null 2>&1; then
                sudo mkdir -p "$PIXMAPS_DST"
                sudo cp "$src" "$px"
            fi
        done
    done

    for icon_dir in "$STAGE_SRC"/*/; do
        [ -d "$icon_dir" ] || continue
        local icon_name=$(basename "$icon_dir")
        for size in $ICON_SIZES; do
            local src=$(pick_icon "$icon_dir" "$size")
            [ -f "$src" ] || continue
            local dst="/usr/share/icons/hicolor/${size}x${size}/apps/${icon_name}.png"
            sudo mkdir -p "$(dirname "$dst")"
            if [ ! -f "$dst" ] || ! diff -q "$src" "$dst" > /dev/null 2>&1; then
                sudo cp "$src" "$dst"
                count=$((count+1))
            fi
        done
    done

    if [ $count -gt 0 ]; then
        sudo gtk-update-icon-cache /usr/share/icons/hicolor 2>/dev/null || true
        echo "${BLUE}[chard_bridge_daemon] mirrored ${BOLD}$count${RESET} ${BLUE}icons${RESET}"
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
    ensure_bridge
    sync_desktops
    sync_icons
    heartbeat

    echo
    echo "${GREEN}[chard_bridge_daemon] monitoring shortcut folder...${RESET}"

    while true; do
        if [ -f "$SYNC_TRIGGER" ]; then
            rm -f "$SYNC_TRIGGER"
            sync_desktops
            sync_icons
        fi
        sleep 30
        sync_desktops
        sync_icons
        heartbeat
    done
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
    sudo pkill -x chard_bridge_daemon 2>/dev/null || true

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
    echo "${GREEN}${BOLD}Startup enabled.${RESET} one service, one instance."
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
    echo "shared path:   $SHARED"
    echo "icon folder:   $CHARD_ICONS"
    echo "desktops here: $(ls "$DESKTOPS_SRC" 2>/dev/null | wc -l)"
    echo "installed in VM: $(grep -l CHARD-STUB /usr/share/applications/*.desktop 2>/dev/null | wc -l)"
    sudo systemctl --no-pager status "$SERVICE_NAME" 2>/dev/null || echo "service $SERVICE_NAME not installed"
    echo "running instances: $(pgrep -cx chard_bridge_da 2>/dev/null || echo 0)"
    [ -f "$HEARTBEAT" ] && echo "last heartbeat: $(cat "$HEARTBEAT")"
    [ -f "$LOCK" ] && echo "lock holder pid: $(cat "$LOCK" 2>/dev/null)"
}

case "${1:-run}" in
    startup) cmd_startup ;;
    stop)    _startup_disable ;;
    status)  _cmd_status ;;
    sync)    ensure_bridge; sync_desktops; sync_icons; heartbeat ;;
    bridge)  ensure_bridge; echo "${GREEN}[chard_bridge_daemon] /bin/chard_bridge installed${RESET}" ;;
    run|"")  run_daemon ;;
    *)       echo "Usage: $0 {startup|stop|status|sync|bridge}" ;;
esac
