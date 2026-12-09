#!/bin/bash
# shadowed1
# charon - runs inside Chard and sends commands to a charon_daemon.
#
#   charon            <cmd>        host channel (ChromeOS) - default
#   charon --cros     <cmd>        ChromeOS host channel (explicit)
#   charon --crosvm   <cmd>        Crostini (Termina/Penguin) channel
#   charon --crostini <cmd>        same as --crosvm  (also --termina, --penguin, -x)
#   charon --all      <cmd>        run on every live channel
#   charon --status                show which channels are alive
#   charon --timeout N <cmd>       seconds to wait for a reply (default 5m)
#   charon --no-tty   <cmd>        do not pass a controlling tty to the daemon
#   charon --dir PATH <cmd>        force a channel directory
#
# Channels are found by looking for a live daemon:
#   host     : /${CHARD_HOME}/charon/charon.fifo
#   crostini : <shared Downloads>/charon/charon.fifo
#              Chard sees Downloads at /home/chronos/user/MyFiles/Downloads,
#              the VM sees the same folder at /mnt/chromeos/MyFiles/Downloads.

# charon_daemon must be running on either ChromeOS or in Crostini!

RED=$'\033[31m'
GREEN=$'\033[32m'
YELLOW=$'\033[33m'
BLUE=$'\033[34m'
MAGENTA=$'\033[35m'
CYAN=$'\033[36m'
BOLD=$'\033[1m'
DIM=$'\033[2m'
RESET=$'\033[0m'

TIMEOUT=300
CHANNEL="auto"
USE_TTY=1
FORCED_DIR=""
do_status=0
run_all=0

CHARD_HOME=""
if [[ -f "/.chard_home" ]]; then
    CHARD_HOME=$(cat "/.chard_home" | tr -d '[:space:]')
fi
CHARD_BASE=""
[[ -n "$CHARD_HOME" ]] && CHARD_BASE="/${CHARD_HOME}"

HOST_DIRS=()
for d in "${CHARD_BASE}/charon" /home/chronos/charon /usr/local/chard/home/chronos/charon; do
    [[ -n "$d" ]] && HOST_DIRS+=("$d")
done

VALID_DIRS=(
    /home/chronos/user/MyFiles/Downloads/.charon
    "$HOME/MyFiles/Downloads/.charon"
    /mnt/chromeos/MyFiles/Downloads/.charon
    /mnt/shared/MyFiles/Downloads/.charon
)

dedupe() {
    local seen=" " out=()
    for d in "$@"; do
        [[ -z "$d" ]] && continue
        case "$seen" in *" $d "*) continue ;; esac
        seen="$seen$d "
        out+=("$d")
    done
    printf '%s\n' "${out[@]}"
}
HOST_DIRS=($(dedupe "${HOST_DIRS[@]}"))
VALID_DIRS=($(dedupe "${VALID_DIRS[@]}"))
if [[ -n "$FORCED_DIR" ]]; then HOST_DIRS=("$FORCED_DIR"); VALID_DIRS=("$FORCED_DIR"); fi

channel_state() {
    local d="$1"
    local fifo="$d/charon.fifo"
    if [[ ! -d "$d" ]]; then echo "absent"; return; fi
    if [[ ! -p "$fifo" && ! -d "$d/inbox" ]]; then echo "no-daemon"; return; fi
    if [[ -f "$d/.charon.alive" ]]; then
        ts=$(awk '{print $2}' "$d/.charon.alive" 2>/dev/null)
        now=$(date +%s)
        if [[ -n "$ts" && $(( now - ts )) -le 20 ]]; then
            echo "alive"
        else
            echo "stale"
        fi
    elif [[ -p "$fifo" ]]; then
        echo "maybe"
    else
        echo "leftover"
    fi
}

pick_channel() {
    local want="$1"
    if [[ -n "$FORCED_DIR" ]]; then
        st=$(channel_state "$FORCED_DIR")
        if [[ "$st" == "alive" || "$st" == "maybe" ]]; then echo "$FORCED_DIR"; return; fi
        return 1
    fi
    local dirs
    if [[ "$want" == "host" ]]; then dirs="${HOST_DIRS[*]}"; else dirs="${VALID_DIRS[*]}"; fi
    for d in $dirs; do
        st=$(channel_state "$d")
        if [[ "$st" == "alive" || "$st" == "maybe" ]]; then echo "$d"; return; fi
    done
    return 1
}

live_channels() {
    local found=()
    for d in "${HOST_DIRS[@]}"; do
        st=$(channel_state "$d")
        [[ "$st" == "alive" || "$st" == "maybe" ]] && found+=("$d")
    done
    for d in "${VALID_DIRS[@]}"; do
        st=$(channel_state "$d")
        [[ "$st" == "alive" || "$st" == "maybe" ]] && found+=("$d")
    done
    dedupe "${found[@]}"
}

show_status() {
    echo "${MAGENTA}[charon] channels${RESET}"
    for d in "${HOST_DIRS[@]}"; do
        st=$(channel_state "$d")
        color=$RED; [[ "$st" == "alive" ]] && color=$GREEN; [[ "$st" == "maybe" ]] && color=$YELLOW
        printf '  %shost%s     %s%s%s  %s(%s)%s\n' "$color" "$RESET" "$BOLD" "$d" "$RESET" "$DIM" "$st" "$RESET"
    done
    for d in "${VALID_DIRS[@]}"; do
        st=$(channel_state "$d")
        color=$RED; [[ "$st" == "alive" ]] && color=$GREEN; [[ "$st" == "maybe" ]] && color=$YELLOW
        printf '  %scrostini%s %s%s%s  %s(%s)%s\n' "$color" "$RESET" "$BOLD" "$d" "$RESET" "$DIM" "$st" "$RESET"
    done
}

CMD=()
while [[ $# -gt 0 ]]; do
    case "$1" in
        --cros|--host|--chrome|--chromeos) CHANNEL="host"; shift ;;
        --crosvm|--crostini|--termina|--penguin|--vm|-x) CHANNEL="crostini"; shift ;;
        --all) run_all=1; shift ;;
        --status) do_status=1; shift ;;
        --timeout) TIMEOUT="${2:-60}"; shift 2 ;;
        --no-tty) USE_TTY=0; shift ;;
        --dir) FORCED_DIR="$2"; shift 2 ;;
        --) shift; while [[ $# -gt 0 ]]; do CMD+=("$1"); shift; done ;;
        *) CMD+=("$1"); shift ;;
    esac
done
if [[ -n "$FORCED_DIR" ]]; then HOST_DIRS=("$FORCED_DIR"); VALID_DIRS=("$FORCED_DIR"); fi

if [[ "$do_status" == 1 ]]; then
    show_status
    exit 0
fi

if [[ ${#CMD[@]} -eq 0 ]]; then
    echo "${GREEN}[charon] usage: charon [--cros|--crosvm|--all] [--status] <command>${RESET}"
    show_status
    exit 1
fi

TTY_DEV=""
if [[ "$USE_TTY" == "1" ]]; then
    TTY_DEV=$(tty 2>/dev/null | grep -E '^/dev/' || echo "/dev/tty1")
fi
cmd=$(printf '%q ' "${CMD[@]}" | sed 's/ $//')

run_on_channel() {
    CHARON_DIR="$1"

    if [[ ! -f "$CHARON_DIR/.charon.auth" ]]; then
        echo "${RED}[charon] Authentication file not found at $CHARON_DIR/.charon.auth${RESET}" >&2
        return 1
    fi
    AUTH_TOKEN=$(cat "$CHARON_DIR/.charon.auth")

    CMD_FIFO="$CHARON_DIR/charon.fifo"

    TRANSPORT="fifo"
    PROTOCOL="v1"
    if [[ -f "$CHARON_DIR/.charon.transport" ]]; then
        TRANSPORT=$(head -1 "$CHARON_DIR/.charon.transport" | tr -d '[:space:]')
        PROTOCOL="v2"
    elif [[ -f "$CHARON_DIR/.charon.channel" ]]; then
        PROTOCOL="v2"
    fi
    if [[ "$PROTOCOL" == "v2" && ! -p "$CMD_FIFO" ]]; then TRANSPORT="spool"; fi

    ID="$$.$RANDOM"
    SEQ=$(date +%s%N 2>/dev/null || date +%s)
    NAME="req.$SEQ.$ID"

    if [[ "$TRANSPORT" == "fifo" ]]; then
        if [[ "$PROTOCOL" == "v2" ]]; then
            REPLY_NAME="reply.$ID"
            REPLY_FIFO="$CHARON_DIR/$REPLY_NAME"
        else
            REPLY_NAME="${CHARD_BASE}/charon/reply.$ID"
            REPLY_FIFO="${CHARD_BASE}/charon/reply.$ID"
        fi

        mkfifo "$REPLY_FIFO" 2>/dev/null || true
        chmod 600 "$REPLY_FIFO" 2>/dev/null || true

        ( sleep "$TIMEOUT"; kill -TERM "$$" 2>/dev/null ) &
        WATCHDOG=$!

        { printf '%s|%s|%s|%s\n' "$AUTH_TOKEN" "$REPLY_NAME" "$TTY_DEV" "$cmd"; } >"$CMD_FIFO" || {
            echo "${RED}[charon] Failed to write to $CMD_FIFO${RESET}" >&2
            kill "$WATCHDOG" 2>/dev/null
            return 1
        }

        exit_code=0
        found_exit=false
        while IFS= read -r line; do
            if [[ "$line" == "__CHARD_EXIT__:"* ]]; then
                exit_code="${line#__CHARD_EXIT__:}"
                [[ "$exit_code" =~ ^[0-9]+$ ]] && found_exit=true
                break
            else
                echo "$line"
            fi
        done <"$REPLY_FIFO"

        kill "$WATCHDOG" 2>/dev/null
        rm -f "$REPLY_FIFO" 2>/dev/null

        if [[ "$found_exit" != "true" ]]; then
            echo "${RED}[charon] No exit marker received from daemon${RESET}" >&2
            return 1
        fi
        return "$exit_code"
    else
        INBOX="$CHARON_DIR/inbox"
        OUTBOX="$CHARON_DIR/outbox"
        REQ="$INBOX/$NAME"
        RES="$OUTBOX/res.$ID"

        mkdir -p "$INBOX" "$OUTBOX" 2>/dev/null || {
            echo "${RED}[charon] Cannot create spool directories in $CHARON_DIR${RESET}" >&2
            return 1
        }
        touch "$RES"

        deadline=$(( $(date +%s) + TIMEOUT ))
        printf '%s|%s|%s|%s\n' "$AUTH_TOKEN" "outbox/res.$ID" "$TTY_DEV" "$cmd" > "$REQ"

        exit_code=0
        found_exit=false
        while [[ $(date +%s) -lt $deadline ]]; do
            if [[ -f "$RES" ]]; then
                content=$(cat "$RES" 2>/dev/null)
                if [[ "$content" == *"__CHARD_EXIT__:"* ]]; then
                    exit_code="${content##*__CHARD_EXIT__:}"
                    exit_code="${exit_code//[^0-9]/}"
                    found_exit=true
                    printf '%s\n' "${content%__CHARD_EXIT__:*}"
                    break
                fi
            fi
            sleep 0.25
        done

        rm -f "$REQ" "$RES" 2>/dev/null
        if [[ "$found_exit" != "true" ]]; then
            echo "${RED}[charon] Timed out waiting for a reply (${TIMEOUT}s)${RESET}" >&2
            return 1
        fi
        return "$exit_code"
    fi
}

if [[ "$run_all" == 1 ]]; then
    channels=$(live_channels)
    if [[ -z "$channels" ]]; then
        echo "${RED}[charon] No running charon_daemon found.${RESET}" >&2
        show_status
        exit 1
    fi
    rc=0
    while IFS= read -r d; do
        [[ -z "$d" ]] && continue
        echo "${MAGENTA}[charon] channel: ${BOLD}$d${RESET}"
        run_on_channel "$d" || rc=1
    done <<< "$channels"
    exit "$rc"
fi

if [[ "$CHANNEL" == "auto" ]]; then
    CHARON_DIR=$(pick_channel host) || CHARON_DIR=$(pick_channel crostini)
    if [[ -z "$CHARON_DIR" ]]; then
        echo "${RED}[charon] No running charon_daemon found.${RESET}" >&2
        show_status
        echo "${YELLOW}On the host:    sudo charon_daemon${RESET}" >&2
        echo "${YELLOW}In Crostini:    charon_daemon${RESET}" >&2
        exit 1
    fi
else
    CHARON_DIR=$(pick_channel "$CHANNEL") || {
        echo "${RED}[charon] No live ${CHANNEL} channel found.${RESET}" >&2
        show_status
        exit 1
    }
fi

run_on_channel "$CHARON_DIR"
exit $?
