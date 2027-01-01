#!/bin/bash
# shadowed1
#   chard_launch_daemon              runs inside Chard
#   chard_launch_daemon --once       process the queue once and exit
#   chard_launch_daemon --dry-run    resolve and print, do not launch
#   chard_launch_daemon --list       print the registry the resolver sees
#   chard_launch_daemon --stop       kill the running daemon and remove its lock
#   chard_launch_daemon --status     report whether the daemon is running
#   chard_launch_daemon --restart    stop the daemon then start it again

RED=$'\033[31m'
GREEN=$'\033[32m'
YELLOW=$'\033[33m'
BLUE=$'\033[34m'
MAGENTA=$'\033[35m'
CYAN=$'\033[36m'
BOLD=$'\033[1m'
DIM=$'\033[2m'
RESET=$'\033[0m'

CHARD_HOME=$(cat /.chard_home 2>/dev/null | tr -d '[:space:]')
[ -z "$CHARD_HOME" ] && CHARD_HOME="home/chronos"
SHARED="/$CHARD_HOME/user/MyFiles/Downloads/.chard_icons"
WATCH_DIR="$SHARED/launch"
REGISTRY="$SHARED/.chard_registry"
ALIASES_FILE="$SHARED/.chard_aliases"
DAEMON_LOG="$SHARED/.launch_daemon_log"
LOCK="$SHARED/.launch_daemon.lock"
DRY_RUN=0
ONCE=0
MODE="watch"
for a in "$@"; do
    case "$a" in
        --dry-run) DRY_RUN=1 ;;
        --once)    ONCE=1 ;;
        --list)    MODE="list" ;;
        stop|--stop)     MODE="stop" ;;
        status|--status) MODE="status" ;;
        restart|--restart) MODE="restart" ;;
        --help|-h) echo "Usage: $0 [--dry-run] [--once] [--list] [--stop] [--status] [--restart]"; exit 0 ;;
    esac
done

mkdir -p "$SHARED" "$WATCH_DIR" 2>/dev/null

note() {
    local line="$*"
    echo "$line"
    printf '%s\n' "[$(date '+%Y-%m-%d %H:%M:%S')] $(printf '%s' "$line" | sed -E 's/\\\[\\e\[[0-9;]*m\\]//g; s/\x1b\[[0-9;]*m//g')" >> "$DAEMON_LOG" 2>/dev/null
}

is_daemon_pid() {
    local pid="$1" comm cmd
    [ -n "$pid" ] && [ "$pid" != "$$" ] || return 1
    [ -r "/proc/$pid/comm" ] || return 1
    comm=$(cat "/proc/$pid/comm" 2>/dev/null)
    [ "$comm" = "chard_launch_da" ] || return 1
    cmd=$(tr '\0' ' ' < "/proc/$pid/cmdline" 2>/dev/null | sed 's/  *$//')
    printf '%s' "$cmd" | grep -Eq 'chard_launch_daemon$'
}

daemon_pids() {
    local pid
    for pid in /proc/[0-9]*; do
        pid=${pid#/proc/}
        is_daemon_pid "$pid" && echo "$pid"
    done
}

clear_lock() {
    rm -f "$LOCK" 2>/dev/null
}

stop_daemon() {
    local pids pid waited
    pids=$(daemon_pids)
    if [ -z "$pids" ]; then
        note "${YELLOW}${DIM}[chard_launch_daemon] no running daemon found${RESET}"
    else
        for pid in $pids; do
            #note "${CYAN}[chard_launch_daemon] stopping daemon pid $pid${RESET}"
            kill -TERM "$pid" 2>/dev/null
            waited=0
            while [ "$waited" -lt 10 ]; do
                is_daemon_pid "$pid" || break
                sleep 0.2
                waited=$((waited + 1))
            done
            if is_daemon_pid "$pid"; then
                note "${YELLOW}[chard_launch_daemon] pid $pid did not exit, sending SIGKILL${RESET}"
                kill -9 "$pid" 2>/dev/null
            fi
        done
        #note "${YELLOW}[chard_launch_daemon] daemon stopped${RESET}"
    fi
    clear_lock
  #  note "${YELLOW}[chard_launch_daemon] lock removed: $LOCK${RESET}"
    return 0
}

status_daemon() {
    local pids pid
    pids=$(daemon_pids)
    if [ -z "$pids" ]; then
        echo "${YELLOW}${DIM}[chard_launch_daemon] stopped${RESET}"
        echo
    else
        for pid in $pids; do
            echo "${GREEN}[chard_launch_daemon] running: pid $pid${RESET}"
            echo
        done
    fi
    #echo "${BLUE}"
    #echo "shared dir : $SHARED"
    #echo "watch dir  : $WATCH_DIR"
    #echo "lock file  : $LOCK$( [ -f "$LOCK" ] && echo ' (present)' )"
    #if [ -f "$REGISTRY" ]; then
    #    echo "registry   : $(wc -l < "$REGISTRY") shortcuts"
    #else
    #    echo "registry   : none yet"
    #fi
    #echo "${RESET}"
    exit 0
}

if [ "$MODE" = "stop" ] || [ "$MODE" = "status" ]; then
    [ "$MODE" = "stop" ] && stop_daemon
    status_daemon
    exit 0
fi

if [ "$MODE" = "restart" ]; then
    stop_daemon
fi

if command -v flock >/dev/null 2>&1; then
    exec 9>"$LOCK" 2>/dev/null
    if ! flock -n 9 2>/dev/null; then
        echo "${YELLOW}[chard_launch_daemon] another instance already holds the lock, exiting${RESET}"
        exit 0
    fi
    printf '%s\n' "$$" >&9 2>/dev/null
fi

if [ -f "$ALIASES_FILE" ]; then
    declare -A ALIASES
    while IFS='=' read -r key val; do
        [ -n "$key" ] && ALIASES["$key"]="$val"
    done < "$ALIASES_FILE"
fi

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

registry_row() {
    awk -F'\t' -v id="$1" '$1 == id { print; exit }' "$REGISTRY" 2>/dev/null
}

registry_lookup() {
    local id="$1" row first hits
    row=$(registry_row "$id")

    if [ -z "$row" ]; then
        row=$(awk -F'\t' -v id="$id" 'tolower($2) == tolower(id) { print; exit }' "$REGISTRY" 2>/dev/null)
    fi

    if [ -z "$row" ]; then
        first=$(printf '%s' "$id" | awk '{print $1}' | tr 'A-Z' 'a-z')
        [ -z "$first" ] && return 1
        hits=$(awk -F'\t' -v f="$first" '
            {
                a = tolower($1); b = tolower($2)
                if (a == f || substr(a, 1, length(f) + 1) == f " ") c++
                if (b == f || substr(b, 1, length(f) + 1) == f " ") c++
            }
            END { print c + 0 }' "$REGISTRY" 2>/dev/null)
        if [ "$hits" = "1" ]; then
            row=$(awk -F'\t' -v f="$first" '
                {
                    a = tolower($1); b = tolower($2)
                    if (a == f || substr(a, 1, length(f) + 1) == f " " ||
                        b == f || substr(b, 1, length(f) + 1) == f " ") { print; exit }
                }' "$REGISTRY" 2>/dev/null)
        fi
    fi

    [ -z "$row" ] && return 1
    printf '%s\t%s\t%s' "$(printf '%s' "$row" | cut -f3)" \
                       "$(printf '%s' "$row" | cut -f5)" \
                       "$(printf '%s' "$row" | cut -f2)"
}

find_desktop() {
    local id="$1" dir df name want
    want=$(printf '%s' "$id" | tr 'A-Z' 'a-z')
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
    done
    for dir in "${SEARCH_DIRS[@]}"; do
        [ -d "$dir" ] || continue
        while IFS= read -r df; do
            [ -f "$df" ] || continue
            name=$(grep -m1 '^Name=' "$df" | cut -d= -f2-)
            [ -z "$name" ] && name=$(basename "$df" .desktop)
            name=$(printf '%s' "$name" | tr 'A-Z' 'a-z')
            [ "$name" = "$want" ] && { echo "$df"; return 0; }
            first=$(printf '%s' "$name" | awk '{print $1}')
            [ "$first" = "$want" ] && { echo "$df"; return 0; }
        done < <(find "$dir" -maxdepth 1 -name '*.desktop' 2>/dev/null)
    done
    return 1
}

launch_app() {
    local desktop_file_id="$1"
    local entry exec_raw terminal name df

    entry=$(registry_lookup "$desktop_file_id")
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
    note "${BLUE}[chard_launch_daemon] launching: ${BOLD}${name}${RESET} ${CYAN}->${RESET} ${GREEN}$exec_cmd ${RESET}"

    if [ "$DRY_RUN" = "1" ]; then
        return 0
    fi

    if [ "$terminal" = "true" ]; then
        DISPLAY=$DISPLAY xfce4-terminal -e "$exec_cmd" &
    else
        DISPLAY=$DISPLAY eval "$exec_cmd" &
    fi
    return 0
}

if [ "$MODE" = "list" ]; then
    echo "${CYAN}[chard_launch_daemon] shared dir: $SHARED${RESET}"
    if [ -f "$REGISTRY" ]; then
        while IFS='' read -r line; do
            printf '  %-44s %s\n' "$(echo "$line" | cut -f2)" "$(echo "$line" | cut -f3)"
        done < "$REGISTRY"
    else
        echo "  no registry yet - run chard_shortcut in the ChromeOS shell"
    fi
    exit 0
fi

if [ -S /tmp/.X11-unix/X0 ]; then
    export DISPLAY=:0
else
    DISPLAY=$(ls /tmp/.X11-unix/ 2>/dev/null | sed 's/^X/:/' | head -1)
    export DISPLAY="${DISPLAY:-:0}"
fi

trap 'exit 0' TERM INT

if [ "$ONCE" != "1" ]; then
    echo "${CYAN}[chard_launch_daemon] DISPLAY=$DISPLAY watching $WATCH_DIR ${RESET}"
    if [ -f "$REGISTRY" ]; then
        echo "${GREEN}[chard_launch_daemon] registry loaded: $(wc -l < "$REGISTRY") shortcuts ${RESET}"
        echo
        echo "${YELLOW}Press ${BOLD}[ENTER]${RESET}${YELLOW} to continue${RESET}"
    else
        echo "${YELLOW}[chard_launch_daemon] no .chard_registry yet - run chard_shortcut in the ChromeOS shell ${RESET}"
        echo
        echo "${YELLOW}Press ${BOLD}[ENTER]${RESET}${YELLOW} to continue${RESET}"
    fi
    if [ -n "${ALIASES[@]}" ] 2>/dev/null; then
        echo "${GREEN}[chard_launch_daemon] loaded ${#ALIASES[@]} aliases ${RESET}"
    fi
fi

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
