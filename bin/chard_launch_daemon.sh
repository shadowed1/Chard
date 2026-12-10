#!/bin/bash
# chard_launch_daemon

RED=$'\033[31m'
GREEN=$'\033[32m'
YELLOW=$'\033[33m'
BLUE=$'\033[34m'
MAGENTA=$'\033[35m'
CYAN=$'\033[36m'
BOLD=$'\033[1m'
RESET=$'\033[0m'

CHARD_HOME=$(cat /.chard_home 2>/dev/null | tr -d '[:space:]')
[ -z "$CHARD_HOME" ] && CHARD_HOME="home/chronos"

SHARED="/$CHARD_HOME/user/MyFiles/Downloads/.chard_icons"
[ -d "$SHARED" ] || SHARED="/mnt/chromeos/MyFiles/Downloads/.chard_icons"

WATCH_DIR="$SHARED/launch"
REGISTRY="$SHARED/.chard_registry"
ALIASES_FILE="$SHARED/.chard_aliases"
DAEMON_LOG="$SHARED/.launch_daemon_log"

DRY_RUN=0
ONCE=0
for a in "$@"; do
    case "$a" in
        --dry-run) DRY_RUN=1 ;;
        --once)    ONCE=1 ;;
        --help|-h) echo "Usage: $0 [--dry-run] [--once]"; exit 0 ;;
    esac
done

mkdir -p "$WATCH_DIR"
rm -f "$WATCH_DIR"/* 2>/dev/null
sleep 5

echo
echo "${YELLOW}Press [ENTER] to continue. ${RESET}"
echo

if [ -S /tmp/.X11-unix/X0 ]; then
    export DISPLAY=:0
else
    DISPLAY=$(ls /tmp/.X11-unix/ 2>/dev/null | sed 's/^X/:/' | head -1)
    export DISPLAY="${DISPLAY:-:0}"
fi

echo "${CYAN}[chard_launch_daemon] DISPLAY=$DISPLAY watching $WATCH_DIR ${RESET}"
if [ -f "$REGISTRY" ]; then
    echo "${GREEN}[chard_launch_daemon] registry loaded: $(wc -l < "$REGISTRY") shortcuts ${RESET}"
else
    echo "${YELLOW}[chard_launch_daemon] no .chard_registry yet - run chard_shortcut in the ChromeOS shell ${RESET}"
fi

declare -A ALIASES
if [ -f "$ALIASES_FILE" ]; then
    while IFS='=' read -r key val; do
        [ -n "$key" ] && ALIASES["$key"]="$val"
    done < "$ALIASES_FILE"
    echo "${GREEN}[chard_launch_daemon] loaded ${#ALIASES[@]} aliases ${RESET}"
fi

note() {
    echo "$*"
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*" >> "$DAEMON_LOG" 2>/dev/null
}

resolve_exec() {
    local exec_cmd="$1"
    local bin=$(echo "$exec_cmd" | awk '{print $1}')
    local args=$(echo "$exec_cmd" | cut -s -d' ' -f2-)
    local base=$(basename "$bin")

    if [ -n "${ALIASES[$base]}" ]; then
        echo "${ALIASES[$base]}${args:+ $args}"
        return
    fi

    if [ "$base" = "steam" ] && [ -x /bin/chard_steam ]; then
        echo "/bin/chard_steam${args:+ $args}"
        return
    fi

    echo "$exec_cmd"
}

registry_entry() {
    local id="$1"
    awk -F'\t' -v id="$id" '$1 == id { print $3 "\t" $5 "\t" $2; exit }' "$REGISTRY" 2>/dev/null
}

find_desktop() {
    local id="$1" dir df
    SEARCH_DIRS=(
        "/usr/share/applications"
        "$HOME/.local/share/applications"
        "$HOME/.local/share/flatpak/exports/share/applications"
        "/var/lib/flatpak/exports/share/applications"
    )
    for dir in "${SEARCH_DIRS[@]}"; do
        [ -d "$dir" ] || continue
        if [ -f "$dir/$id.desktop" ]; then
            echo "$dir/$id.desktop"
            return 0
        fi
        df=$(find "$dir" -maxdepth 1 -iname "*${id}*.desktop" 2>/dev/null | head -1)
        [ -n "$df" ] && { echo "$df"; return 0; }
    done
    return 1
}

launch_app() {
    local desktop_file_id="$1"
    local entry exec_raw terminal name

    entry=$(registry_entry "$desktop_file_id")
    if [ -n "$entry" ]; then
        exec_raw=$(echo "$entry" | cut -f1)
        terminal=$(echo "$entry" | cut -f2)
        name=$(echo "$entry" | cut -f3)
    else
        df=$(find_desktop "$desktop_file_id")
        if [ -z "$df" ]; then
            note "${RED}[chard_launch_daemon] no shortcut found for: $desktop_file_id${RESET}"
            return 1
        fi
        exec_raw=$(grep -m1 '^Exec=' "$df" | cut -d= -f2- | sed -E 's/%[a-zA-Z]//g')
        terminal=$(grep -m1 '^Terminal=' "$df" | cut -d= -f2 | tr -d '[:space:]')
        name=$(grep -m1 '^Name=' "$df" | cut -d= -f2-)
        [ -z "$name" ] && name="$desktop_file_id"
    fi

    [ -z "$exec_raw" ] && { note "${RED}[chard_launch_daemon] empty Exec for: $desktop_file_id${RESET}"; return 1; }

    local exec_cmd=$(resolve_exec "$exec_raw")
    note "${BLUE}[chard_launch_daemon] launching: ${BOLD}${name}${RESET} -> $exec_cmd"

    if [ "$DRY_RUN" = "1" ]; then
        return 0
    fi

    [ -f ~/.bashrc ] && source ~/.bashrc 2>/dev/null

    if [ "$terminal" = "true" ]; then
        DISPLAY=$DISPLAY xfce4-terminal -e "$exec_cmd" &
    else
        DISPLAY=$DISPLAY eval "$exec_cmd" &
    fi
    return 0
}

while true; do
    for trigger in "$WATCH_DIR"/*; do
        [ -f "$trigger" ] || continue
        filename=$(basename "$trigger")
        rm -f "$trigger"
        note "${CYAN}[chard_launch_daemon] trigger: $filename ${RESET}"
        launch_app "$filename"
    done
    [ "$ONCE" = "1" ] && break
    sleep 1
done
