#!/bin/bash
# shadowed1
# charon - runs inside Chard and sends commands to a charon_daemon.

#   charon            <cmd>        host channel (ChromeOS) - default
#   charon --cros     <cmd>        ChromeOS host channel (explicit)
#   charon --crosvm   <cmd>        Crostini (Termina/Penguin) channel
#   charon --crostini <cmd>        same as --crosvm  (also --termina, --penguin, -x)
#   charon --all      <cmd>        run on every live channel
#   charon --status                show which channels are alive
#   charon --timeout N <cmd>       seconds to wait for a reply (default 5m)
#   charon --no-tty   <cmd>        do not pass a controlling tty to the daemon
#   charon --dir PATH <cmd>        force a channel directory

# Channels are found by looking for a live daemon:
#   host     : /${CHARD_HOME}/charon/   (also the legacy hidden .charon dir)
#   crostini : <shared Downloads>/charon or .charon
# Chard mounts ChromeOS Downloads to /home/chronos/user/MyFiles/Downloads internally
# Crostini has 3 or 4 different paths for ChromeOS downloads - run in chromeos: vmc share Downloads termina

# charon_daemon must be manually started in either ChromeOS or in Crostini.
# charon_daemon will never be run automatically by Chard; only by the user. 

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
FORCE_STDIN=0
ENV_FORWAR=()

CHARD_HOME=""
if [[ -f "/.chard_home" ]]; then
    CHARD_HOME=$(cat "/.chard_home" | tr -d '[:space:]')
fi
CHARD_BASE=""
[[ -n "$CHARD_HOME" ]] && CHARD_BASE="/${CHARD_HOME}"

HOST_DIRS=()
for base in "${CHARD_BASE}" /home/chronos /usr/local/chard/home/chronos; do
    [[ -z "$base" ]] && continue
    HOST_DIRS+=("$base/charon" "$base/.charon")
done

VALID_DIRS=()
for base in /home/chronos/user/MyFiles/Downloads "$HOME/MyFiles/Downloads" \
            /mnt/chromeos/MyFiles/Downloads /mnt/shared/MyFiles/Downloads; do
    [[ -d "$base" || -L "$base" ]] || continue
    VALID_DIRS+=("$base/.charon" "$base/charon")
done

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
        --stdin) FORCE_STDIN=1; shift ;;
        --env)
            [[ $# -ge 2 ]] || { echo "${RED}[charon] --env needs NAME or NAME=VALUE${RESET}" >&2; exit 1; }
            ENV_FORWAR+=("$2"); shift 2 ;;
        --env=*) ENV_FORWAR+=("${1#--env=}"); shift ;;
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

# Resolve --env entries: NAME=VALUE passes through; bare NAME copies the
# value from charon's own environment (so `FOO=x charon --env FOO cmd` works
# even though the shell would not expand $FOO in its own arguments).
ENV_RESOLVED=()
for e in "${ENV_FORWAR[@]}"; do
    if [[ "$e" == *=* ]]; then
        ENV_RESOLVED+=("$e")
    elif [[ -n ${!e+x} ]]; then
        ENV_RESOLVED+=("$e=${!e}")
    else
        echo "${YELLOW}[charon] --env $e: not set in this shell, skipping${RESET}" >&2
    fi
done

# Capture stdin (heredoc / pipe) unless it is a tty and --stdin was not given.
STDIN_FILE=""
if [[ "$FORCE_STDIN" == 1 || ! -t 0 ]]; then
    STDIN_FILE=$(mktemp "${TMPDIR:-/tmp}/charon.stdin.XXXXXX") || STDIN_FILE=""
    if [[ -n "$STDIN_FILE" ]]; then
        cat >"$STDIN_FILE" 2>/dev/null || true
        [[ -s "$STDIN_FILE" ]] || : >"$STDIN_FILE"
    fi
fi

if [[ ${#CMD[@]} -eq 0 ]]; then
    if [[ -n "$STDIN_FILE" && -s "$STDIN_FILE" ]]; then
        # Heredoc/pipe with no command: run bash on the provided stdin.
        CMD=(bash)
    else
        echo "${GREEN}[charon] usage: charon [--cros|--crosvm|--all] [--status] [--env NAME] [--stdin] <command>${RESET}"
        show_status
        exit 1
    fi
fi

TTY_DEV=""
if [[ "$USE_TTY" == 1 ]]; then
    t=$(tty 2>/dev/null)
    [[ "$t" == /dev/* && -c "$t" ]] && TTY_DEV="$t"
fi

run_on_channel() {
    CHARON_DIR="$1"

    # Decide wire format: v3 if the daemon advertises it, else legacy.
    CAP=""
    [[ -f "$CHARON_DIR/.charon.cap" ]] && CAP=$(head -1 "$CHARON_DIR/.charon.cap" 2>/dev/null | tr -d '[:space:]')

    if [[ "$CAP" == "v3" ]]; then
        b64_argv=$(printf '%s\0' "${CMD[@]}" | base64 | tr -d '\n')
        b64_env=""
        ((${#ENV_RESOLVED[@]})) && b64_env=$(printf '%s\0' "${ENV_RESOLVED[@]}" | base64 | tr -d '\n')
        b64_stdin=""
        [[ -n "$STDIN_FILE" && -s "$STDIN_FILE" ]] && b64_stdin=$(base64 <"$STDIN_FILE" | tr -d '\n')
        payload="v3:${b64_argv}:${b64_stdin}:${b64_env}"
    else
        cmd="${CMD[*]}"
        if [[ -n "$STDIN_FILE" && -s "$STDIN_FILE" ]]; then
            echo "${RED}[charon] Daemon at $CHARON_DIR is older than v1.2 (no .charon.cap):${RESET}" >&2
            echo "${RED}  cannot forward stdin/heredoc or --env; restart charon_daemon after updating it.${RESET}" >&2
            return 1
        fi
        if [[ "$cmd" == *$'\n'* ]]; then
            payload="b64:$(printf '%s' "$cmd" | base64 | tr -d '\n')"
        else
            payload="$cmd"
        fi
    fi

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

    ID="$$.${RANDOM}"
    SEQ=$(date +%s%N 2>/dev/null || date +%s)

    if [[ "$TRANSPORT" == "fifo" ]]; then
        if [[ "$PROTOCOL" == "v2" ]]; then
            REPLY_NAME="reply.$ID"
        else
            REPLY_NAME="${CHARD_BASE}/charon/reply.$ID"
        fi

        REPLY_FIFO="$CHARON_DIR/reply.$ID"
        [[ "$PROTOCOL" == "v1" ]] && REPLY_FIFO="$REPLY_NAME"

        mkfifo "$REPLY_FIFO" 2>/dev/null || true
        chmod 600 "$REPLY_FIFO" 2>/dev/null || true

        { printf '%s|%s|%s|%s\n' "$AUTH_TOKEN" "$REPLY_NAME" "$TTY_DEV" "$payload"; } >"$CMD_FIFO" &
        writer=$!
        waited=0
        while kill -0 "$writer" 2>/dev/null; do
            if (( waited >= 10 )); then
                kill "$writer" 2>/dev/null
                echo "${RED}[charon] Daemon is not reading $CMD_FIFO (is charon_daemon running?)${RESET}" >&2
                rm -f "$REPLY_FIFO" 2>/dev/null
                return 1
            fi
            sleep 1
            (( waited++ ))
        done
        wait "$writer" 2>/dev/null
        if [[ $? -ne 0 ]]; then
            echo "${RED}[charon] Failed to write to $CMD_FIFO${RESET}" >&2
            rm -f "$REPLY_FIFO" 2>/dev/null
            return 1
        fi

        exit_code=0
        found_exit=false
        deadline=$(( $(date +%s) + TIMEOUT ))
        while :; do
            remain=$(( deadline - $(date +%s) ))
            (( remain < 1 )) && break
            if ! IFS= read -r -t "$remain" line; then break; fi
            if [[ "$line" == "__CHARD_EXIT__:"* || "$line" == "__CHARON_EXIT__:"* ]]; then
                if [[ "$line" == "__CHARD_EXIT__:"* ]]; then
                    code="${line#__CHARD_EXIT__:}"
                else
                    code="${line#__CHARON_EXIT__:}"
                fi
                [[ "$code" =~ ^[0-9]+$ ]] && { exit_code="$code"; found_exit=true; }
                break
            else
                echo "$line"
            fi
        done <"$REPLY_FIFO"

        rm -f "$REPLY_FIFO" 2>/dev/null
        if [[ "$found_exit" != "true" ]]; then
            echo "${RED}[charon] No exit marker received from daemon${RESET}" >&2
            return 1
        fi
        return "$exit_code"
    else
        INBOX="$CHARON_DIR/inbox"
        OUTBOX="$CHARON_DIR/outbox"

        mkdir -p "$INBOX" "$OUTBOX" 2>/dev/null || {
            echo "${RED}[charon] Cannot create spool directories in $CHARON_DIR${RESET}" >&2
            return 1
        }

        RES="$OUTBOX/res.$ID"
        REPLY_ARG="outbox/res.$ID"
        [[ "$PROTOCOL" == "v1" ]] && REPLY_ARG="${CHARD_BASE}/charon/outbox/res.$ID"

        TMP="$INBOX/.tmp.$ID"
        printf '%s|%s|%s|%s\n' "$AUTH_TOKEN" "$REPLY_ARG" "$TTY_DEV" "$payload" >"$TMP" || {
            echo "${RED}[charon] Failed to write request to $INBOX${RESET}" >&2
            rm -f "$TMP" 2>/dev/null
            return 1
        }
        mv -f "$TMP" "$INBOX/req.$SEQ.$ID" 2>/dev/null || {
            echo "${RED}[charon] Failed to move request into $INBOX${RESET}" >&2
            rm -f "$TMP" 2>/dev/null
            return 1
        }

        exit_code=0
        found_exit=false
        deadline=$(( $(date +%s) + TIMEOUT ))
        while [[ $(date +%s) -lt $deadline ]]; do
            if [[ -f "$RES" ]]; then
                content=$(cat "$RES" 2>/dev/null)
                if [[ "$content" == *"__CHARD_EXIT__:"* || "$content" == *"__CHARON_EXIT__:"* ]]; then
                    code="${content##*__CHARD_EXIT__:}"
                    code="${code##*__CHARON_EXIT__:}"
                    [[ "$code" =~ ^[0-9]+$ ]] && { exit_code="$code"; found_exit=true; }
                    body="${content%%__CHARD_EXIT__:*}"
                    body="${body%%__CHARON_EXIT__:*}"
                    [[ -n "$body" ]] && printf '%s\n' "$body"
                    break
                fi
            fi
            sleep 0.25
        done

        rm -f "$RES" 2>/dev/null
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
rc=$?
[[ -n "$STDIN_FILE" ]] && rm -f "$STDIN_FILE"
exit $rc
