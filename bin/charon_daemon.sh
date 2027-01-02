#!/bin/bash
# shadowed1
# Charon daemon 1.2
# Tridirectional command bridge: Chard <-> ChromeOS <->  Crostini

RED=$'\033[31m'
GREEN=$'\033[32m'
YELLOW=$'\033[33m'
BLUE=$'\033[34m'
MAGENTA=$'\033[35m'
CYAN=$'\033[36m'
BOLD=$'\033[1m'
DIM=$'\033[2m'
RESET=$'\033[0m'

NOW=$(date +"%Y-%m-%d_%H-%M-%S")

echo ""
echo "${DIM}${RED}"          
echo "   ░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░▓████▓░░░░░░░░░░░░░░░░░░░░░░░░   "
echo "   ░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░▓██████████░░░░░░░░░░░░░░░░░░░░░░   "
echo "   ░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░▒█████████████▒░░░░░░░░░░░░░░░░░░░░░   "
echo "   ░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░▒░▓███▓▒░▒█████▓░░░░░░░░░░░░░░░░░░░░░   "
echo "   ░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░▒░▒████▒░░▒▒▒██▒░░░░░░░░░░░░░░░░░░░░░░   "
echo "   ░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░▓░░░▓████▓░░░░░░░░░░░░░░░░░░░░░░░░░░░░   "
echo "   ░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░ █▓░░░░░▓░░░░░░████████▒░░░░░░░░░░░░░░░░░░░░░░   "
echo "   ░░░░░░░░░░░░░░░░░░░░░░░░░░░░▒▓██░░░░░░░▒▒░░░░░░░░░▒▓▓██████▓▒░░░░░░░░░░░░░░░░░   "
echo "   ░░░░░░░░░░░░░░░░░░░░░░░░░░░▓█████░░░░░░▒░░░░░░░░░░░░░░░░▓▒████▓░░░░░░░░░░░░░░░   "
echo "   ░░░░░░░░░░▒▓▓████▒░░░░░░░▒██████▒██▓▒░░▓░░░░░░░░░░░░░░░░░░░░▒███▒░░░░░░░░░░░░░   "
echo "   ░░░░░░░░░▓▓████▒░░░░░░░▒████▒░▒██▒▒░░░░▓░░░░░░░░░░░░░░░░░░░░░░███▒░░░░░░░░░░░░   "
echo "   ░░░░░░░░▓███▒░░░░░░░░░▓████▓░░░░░░░░░▒▒▓░░░░░░░░░░░░░░░░░░░░░░▒██▒░░░░░░░░░░░░   "
echo "   ░░░░░░░▒███▒░░░░░░░░░█████████▒░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░▒██▒░░░░░░░░░░░░   "
echo "   ░░░░▒▓▓████░░░░░░░░░░██████▓▒▓███▒░░░░▓░░░░░░░░░░░░░░░░░░░░░░▒███░░░░░░░░░░░░░   "
echo "   ░░░░░░▒████▒░░░░░░░░░▒██▓▒▒░░░░░███▒░░▓░░░░░░░░░░░░░░░░░░░░▒███▓░░░░░░░░░░░░░░   "
echo "   ░░░░░▒▒▓█████▓░░░░▒████▓░░░░░░░░░░░▓█░▒░░░░░░░░░░░░░░░▒▓▒▒███████▓░░░░░░░░░░░░   "
echo "   ░░░░░░░░░▓█████████████▓▓████▓▓█▓▓██▓██▓█████▓███████████████████▒▒▒▒░░░░░░░░░   "
echo "   ░░░░░░▒░░░█████████████████████████████████████████████████████▒▓▒▒▒▒▒░░░░░░░░   "
echo "            ▓███████████████████████████████████████████████████░░                  "
echo "${RESET}${RED}"
echo "                                      CHARON"
echo "${RESET}"
echo "${MAGENTA}"
echo "To enable charon inside Crostini for tridirectional communication"
echo "(Chard <-> ChromeOS <-> Crostini): open Terminal, share your Downloads"
echo "folder to Linux, then run:"
echo "${BOLD}"
echo "sudo wget -O /usr/local/bin/charon_daemon https://raw.githubusercontent.com/shadowed1/Chard/main/bin/charon_daemon.sh"
echo "sudo chmod +x /usr/local/bin/charon_daemon"
echo "charon_daemon"
echo "${RESET}"

echo "${CYAN}Return back to Chard to use charon to send and recieve commands. ${RESET}"

MODE="auto"
SHARED_DIR=""
CHARON_DIR_OVERRIDE=""

while [[ $# -gt 0 ]]; do
    case "$1" in
        --mode)  MODE="${2:-auto}"; shift 2 ;;
        --dir)   CHARON_DIR_OVERRIDE="$2"; shift 2 ;;
        --spool) FORCE_TRANSPORT=spool; shift ;;
        --fifo)  FORCE_TRANSPORT=fifo; shift ;;
        --transport) FORCE_TRANSPORT="${2:-auto}"; shift 2 ;;
        --help|-h)
            echo "usage: charon_daemon [--mode host|crostini|auto] [--dir PATH] [--spool]"
            exit 0 ;;
        *) shift ;;
    esac
done

find_shared_downloads() {
    for p in \
        /mnt/chromeos/MyFiles/Downloads \
        /mnt/shared/MyFiles/Downloads \
        /mnt/chromeos/shared/MyFiles/Downloads \
        /mnt/chromeos/MyFiles/Download \
        /mnt/shared/MyFiles/Download \
        /mnt/chromeos/Download ; do
        if [[ -d "$p" ]]; then
            SHARED_DIR="$p"
            return 0
        fi
    done
    return 1
}

is_crostini() {
    if [[ -f /etc/cros_container_type ]] && grep -q "tux" /etc/cros_container_type 2>/dev/null; then
        return 0
    fi
    find_shared_downloads && return 0
    return 1
}

in_chard() {
    [[ -f "/.chardrc" || -f "/.chard_home" || -f "/.chard.env" ]]
}

if [[ "$MODE" == "auto" ]]; then
    if in_chard && [[ -z "$CHARON_DIR_OVERRIDE" ]]; then
        echo "${RED}[charon_daemon] You are inside Chard.${RESET}"
        echo "${YELLOW}charon_daemon belongs on the ChromeOS host (or inside Crostini),${RESET}"
        echo "${YELLOW}not inside the chroot. Run it from the ChromeOS shell or from Termina.${RESET}"
        exit 1
    fi
    if is_crostini; then
        MODE="crostini"
    else
        MODE="host"
    fi
fi

find_shared_downloads || SHARED_DIR=""

CHARD_ROOT=""
CHARD_HOME=""
CHARD_USER=""

if [[ "$MODE" == "host" && -z "$CHARON_DIR_OVERRIDE" ]]; then
    BASHRC_PATH=""
    if [[ -f "/home/chronos/user/.bashrc" ]]; then
        BASHRC_PATH="/home/chronos/user/.bashrc"
    else
        CURRENT_USER=$(whoami 2>/dev/null || echo "")
        if [[ -n "$CURRENT_USER" && -f "/home/$CURRENT_USER/.bashrc" ]]; then
            BASHRC_PATH="/home/$CURRENT_USER/.bashrc"
        fi
    fi

    if [[ -z "$BASHRC_PATH" ]]; then
        echo "${RED}[charon_daemon] Error: No .bashrc found to discover chard config${RESET}" >&2
        sleep 5
        exit 1
    fi

    CHARDRC_PATH=$(sed -n '/# <<< CHARD ENV MARKER <<</,/# <<< END CHARD ENV MARKER <<< /p' "$BASHRC_PATH" 2>/dev/null | grep 'source' | sed 's/.*source[[:space:]]*"\([^"]*\)".*/\1/' | head -1)

    if [[ -z "$CHARDRC_PATH" ]]; then
        echo "${RED}[charon_daemon] Warning: No source command found inside CHARD ENV MARKER in $BASHRC_PATH${RESET}" >&2
        echo "Expected: source \"<path-to-chardrc>\" inside CHARD ENV MARKER block" >&2
        exit 1
    fi

    if [[ -f "$CHARDRC_PATH" ]]; then
        CHARD_CONFIG=$(sed -n '/# <<< CHARD_ROOT_MARKER >>>/,/# <<< END_CHARD_ROOT_MARKER >>>/p' "$CHARDRC_PATH")
        CHARD_ROOT=$(printf '%s\n' "$CHARD_CONFIG" | sed -n 's/^[[:space:]]*CHARD_ROOT="[[:space:]]*\([^"]*\)"[[:space:]]*$/\1/p' | head -1)
        CHARD_HOME=$(printf '%s\n' "$CHARD_CONFIG" | sed -n 's/^[[:space:]]*CHARD_HOME="[[:space:]]*\([^"]*\)"[[:space:]]*$/\1/p' | head -1)
        CHARD_USER=$(printf '%s\n' "$CHARD_CONFIG" | sed -n 's/^[[:space:]]*CHARD_USER="[[:space:]]*\([^"]*\)"[[:space:]]*$/\1/p' | head -1)

        if [[ -z "$CHARD_ROOT" ]]; then
            echo "${RED}[charon_daemon] Error: CHARD_ROOT not found in $CHARDRC_PATH${RESET}" >&2
            sleep 5
            exit 1
        fi
    else
        echo "${RED}[charon_daemon] Error: $CHARDRC_PATH not found${RESET}" >&2
        sleep 5
        exit 1
    fi

    [[ -z "$CHARD_HOME" ]] && CHARD_HOME="home/chronos"
    [[ -z "$CHARD_USER" ]] && CHARD_USER="chronos"

    CHARON_DIR="${CHARD_ROOT}/${CHARD_HOME}/.charon"
else
    if [[ -z "$SHARED_DIR" && -z "$CHARON_DIR_OVERRIDE" ]]; then
        echo "${RED}[charon_daemon] Error: No shared Downloads folder found.${RESET}" >&2
        echo "${YELLOW}In ChromeOS: Files app -> Downloads -> 'Share with Linux'.${RESET}" >&2
        echo "${YELLOW}Expected one of: /mnt/chromeos/MyFiles/Downloads  /mnt/shared/MyFiles/Downloads${RESET}" >&2
        sleep 5
        exit 1
    fi
   
CHARON_DIR="${SHARED_DIR}/.charon"

fi

if [[ -n "$CHARON_DIR_OVERRIDE" ]]; then CHARON_DIR="$CHARON_DIR_OVERRIDE"; fi

CMD_FIFO="${CHARON_DIR}/charon.fifo"
LOCK_FILE="${CHARON_DIR}/.charon.lock"
AUTH_FILE="${CHARON_DIR}/.charon.auth"
HEARTBEAT_FILE="${CHARON_DIR}/.charon.alive"
CHANNEL_FILE="${CHARON_DIR}/.charon.channel"
TRANSPORT_FILE="${CHARON_DIR}/.charon.transport"
SPOOL_IN="${CHARON_DIR}/inbox"
SPOOL_OUT="${CHARON_DIR}/outbox"

mkdir -p "$CHARON_DIR" 2>/dev/null || {
    echo "${RED}[charon_daemon] Error: cannot create $CHARON_DIR${RESET}" >&2
    exit 1
}

exec 200>"$LOCK_FILE" || exit 1
flock -n 200 || {
    echo "${YELLOW}[charon_daemon] A daemon is already using ${CHARON_DIR}${RESET}"
    exit 1
}

if [[ ! -f "$AUTH_FILE" ]]; then
    head -c 32 /dev/urandom | base64 | tr -d '/+=' | head -c 43 > "$AUTH_FILE"
    chmod 400 "$AUTH_FILE"
    chown -R chronos:chronos "$CHARON_DIR" 2>/dev/null || true
    echo "${GREEN}${NOW}[charon_daemon] Generated new authentication token${RESET}"
fi

AUTH_TOKEN=$(cat "$AUTH_FILE")

if [[ "${FORCE_TRANSPORT:-auto}" == "spool" ]]; then
    SPOOL_MODE=1
elif [[ -p "$CMD_FIFO" ]]; then
    SPOOL_MODE=0
elif mkfifo "$CMD_FIFO" 2>/dev/null; then
    chmod 600 "$CMD_FIFO"
    SPOOL_MODE=0
else
    SPOOL_MODE=1
fi

if [[ "$SPOOL_MODE" == "1" ]]; then
    mkdir -p "$SPOOL_IN" "$SPOOL_OUT" 2>/dev/null
    echo "${YELLOW}[charon_daemon] FIFO not supported on this mount (${CMD_FIFO})${RESET}"
    echo "${YELLOW}[charon_daemon] Using the file-spool queue: ${BOLD}${SPOOL_IN}${RESET} -> ${BOLD}${SPOOL_OUT}${RESET}"
else
    chmod 600 "$CMD_FIFO" 2>/dev/null || true
fi
chown -R chronos:chronos "$CHARON_DIR" 2>/dev/null || true

echo "${MODE}" > "$CHANNEL_FILE"
echo "v3" > "$CHARON_DIR/.charon.cap" 2>/dev/null || true
if [[ "${SPOOL_MODE:-0}" == "1" ]]; then echo "spool" > "$TRANSPORT_FILE"; else echo "fifo" > "$TRANSPORT_FILE"; fi
printf '%s %s\n' "$$" "$(date +%s)" > "$HEARTBEAT_FILE"

resolve_reply() {
    local r="$1"
    if [[ "$r" != /* ]]; then
        echo "${CHARON_DIR}/${r}"
    elif [[ "$MODE" == "host" && -n "$CHARD_ROOT" && "${r#$CHARD_ROOT}" == "$r" ]]; then
        echo "${CHARD_ROOT}${r}"
    else
        echo "$r"
    fi
}

execute_command() {
    local token="$1"
    local reply_fifo="$2"
    local tty_dev="$3"
    local cmd="$4"
    local stdin_file="${5:-}"
    local env_b64="${6:-}"
    local now=$(date +"%Y-%m-%d_%H-%M-%S ")

    if [[ "$token" != "$AUTH_TOKEN" ]]; then
        echo "${RED}[charon_daemon] Authentication failed ${RESET}" >&2
        {
            echo "${RED}[charon_daemon] Authentication failed${RESET}"
            echo "__CHARD_EXIT__:1"
        } >"$reply_fifo" 2>/dev/null
        return
    fi

    reply_fifo="$(resolve_reply "$reply_fifo")"
    reply_dir="$(dirname "$reply_fifo")"
    mkdir -p "$reply_dir" 2>/dev/null || true
    if [[ "${SPOOL_MODE:-0}" == "1" ]]; then
        mkdir -p "$SPOOL_OUT" 2>/dev/null || true
    elif [[ ! -p "$reply_fifo" ]]; then
        mkfifo "$reply_fifo" 2>/dev/null || true
    fi

    echo "${MAGENTA}${now}[charon_daemon:${MODE}]: ${RESET}${CYAN} $cmd ${RESET}" >&2

    local result=""
    local exit_code=0

    {
        if [[ "$MODE" == "host" ]]; then
            [[ -n "$CHARD_ROOT" ]] && export CHARD_ROOT
            [[ -n "$CHARD_HOME" ]] && export CHARD_HOME
            [[ -n "$CHARD_USER" ]] && export CHARD_USER
        fi
        if [[ -n "$env_b64" ]]; then
            while IFS= read -r -d '' e; do
                [[ -n "$e" ]] && export "${e%%=*}"="${e#*=}"
            done < <(printf '%s' "$env_b64" | base64 -d 2>/dev/null)
        fi
        if [[ -n "$stdin_file" && -s "$stdin_file" ]]; then
            result=$(cat "$stdin_file" | /bin/bash -c "$cmd" 2>&1)
        elif [[ -n "$tty_dev" && -c "$tty_dev" ]]; then
            result=$(/bin/bash -c "$cmd" <"$tty_dev" 2>&1)
        else
            result=$(/bin/bash -c "$cmd" 2>&1)
        fi
        exit_code=$?
        printf '%s\n' "$result"
        echo "__CHARD_EXIT__:$exit_code"
    } >"$reply_fifo" 2>/dev/null
    [[ -n "$stdin_file" ]] && rm -f "$stdin_file"
}

read_request() {
    if [[ "${SPOOL_MODE:-0}" == "0" ]]; then
        IFS= read -r line <&3 || return 1
        return 0
    fi

    while :; do
        f=""
        for cand in "$SPOOL_IN"/req.*; do
            if [[ -f "$cand" ]]; then f="$cand"; break; fi
        done
        if [[ -n "$f" ]]; then
            IFS= read -r line < "$f"
            rm -f "$f"
            [[ -n "$line" ]] && return 0
            continue
        fi
        now=$(date +%s)
        for stale in "$SPOOL_OUT"/res.* "$SPOOL_IN"/req.*; do
            if [[ -f "$stale" ]]; then
                age=$(( now - $(stat -c %Y "$stale" 2>/dev/null || echo "$now") ))
                [[ $age -gt 300 ]] && rm -f "$stale"
            fi
        done
        sleep 0.25
    done
}

cleanup() {
    jobs -p | xargs -r kill 2>/dev/null
    wait 2>/dev/null
    rm -f "$CMD_FIFO" 2>/dev/null
    rm -f "$HEARTBEAT_FILE" 2>/dev/null
    rm -f "$LOCK_FILE" 2>/dev/null
    echo "${RED}${NOW}[charon_daemon] Stopped${RESET}"
}

trap cleanup EXIT
trap 'exit 0' SIGINT SIGTERM

heartbeat() {
    while :; do
        printf '%s %s\n' "$$" "$(date +%s)" > "$HEARTBEAT_FILE"
        sleep 5
    done
}

heartbeat &

echo
echo "${GREEN}[charon_daemon] Mode: ${BOLD}${MODE}${RESET}"
if [[ "$MODE" == "host" ]]; then
    echo "${GREEN}[charon_daemon] CHARD_ROOT=${BOLD}$CHARD_ROOT${RESET}${RED}  CHARD_HOME=${BOLD}$CHARD_HOME${RESET}${YELLOW}  CHARD_USER=${BOLD}$CHARD_USER${RESET}"
else
    echo "${GREEN}[charon_daemon] Shared Downloads=${BOLD}$SHARED_DIR${RESET}${RED}  VM user=${BOLD}$(whoami)${RESET}"
fi

if [[ "$SPOOL_MODE" == "1" ]]; then
    echo "${GREEN}[charon_daemon] Listening on ${BOLD}$SPOOL_IN${RESET}"
else
    echo "${GREEN}[charon_daemon] Listening on ${BOLD}$CMD_FIFO${RESET}"
fi
echo "${GREEN}[charon_daemon] Authentication enabled - Ctrl-C to exit.${RESET}"
echo

if [[ "${SPOOL_MODE:-0}" == "0" ]]; then
    exec 3<>"$CMD_FIFO"
fi

while read_request; do
    line="${line//$'\r'/}"
    [[ -z "$line" ]] && continue

    req_token="${line%%|*}"
    rest="${line#*|}"
    req_reply="${rest%%|*}"
    rest="${rest#*|}"
    req_tty="${rest%%|*}"
    req_cmd="${rest#*|}"

    CHARON_STDIN_FILE=""
    b64_env=""
    if [[ "$req_cmd" == v3:* ]]; then
        rest="${req_cmd#v3:}"
        b64_argv="${rest%%:*}"; rest="${rest#*:}"
        b64_stdin="${rest%%:*}"; b64_env="${rest#*:}"
        CHARON_ARGV=()
        while IFS= read -r -d '' a; do CHARON_ARGV+=("$a"); done < <(printf '%s' "$b64_argv" | base64 -d 2>/dev/null)
        if [[ -n "$b64_stdin" ]]; then
            CHARON_STDIN_FILE=$(mktemp "${TMPDIR:-/tmp}/charon.stdin.XXXXXX" 2>/dev/null || true)
            if [[ -n "$CHARON_STDIN_FILE" ]]; then
                printf '%s' "$b64_stdin" | base64 -d >"$CHARON_STDIN_FILE" 2>/dev/null
            fi
        fi
        if [[ ${#CHARON_ARGV[@]} -eq 1 ]]; then
            req_cmd="${CHARON_ARGV[0]}"
        elif [[ ${#CHARON_ARGV[@]} -gt 1 ]]; then
            req_cmd=$(printf '%q ' "${CHARON_ARGV[@]}")
        else
            req_cmd=""
        fi
    elif [[ "$req_cmd" == b64:* ]]; then
        decoded=$(printf '%s' "${req_cmd#b64:}" | base64 -d 2>/dev/null)
        [[ -n "$decoded" ]] && req_cmd="$decoded"
    fi

    if [[ -z "$req_token" || -z "$req_reply" || -z "$req_cmd" ]]; then
        echo "${RED}${NOW}[charon_daemon] Malformed request: $line ${RESET}" >&2
        continue
    fi

    execute_command "$req_token" "$req_reply" "$req_tty" "$req_cmd" "$CHARON_STDIN_FILE" "$b64_env" &
    CHARON_STDIN_FILE=""
done

echo "${RED}${NOW}[charon_daemon] Command stream closed, exiting. ${RESET}" >&2
