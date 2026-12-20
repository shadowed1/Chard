#!/bin/bash
# shadowed1

# when shell --isolated is run in crosh and the tab is closed without a clean exit
# a 100% cpu usage bug occurs with debugd process - this attempts to kill zombie debugd processes
# it might have issues

RED=$'\033[31m'
GREEN=$'\033[32m'
YELLOW=$'\033[33m'
BLUE=$'\033[34m'
MAGENTA=$'\033[35m'
CYAN=$'\033[36m'
BOLD=$'\033[1m'
DIM=$'\033[2m'
RESET=$'\033[0m'

LOCKDIR=/tmp/debugd-zombie-watch.lock
INTERVAL=${INTERVAL:-10}
GRACE=${GRACE:-5}
LOG=${LOG:-/tmp/debugd-zombie-watch.log}
TARGET=${TARGET:-debugd}
STALE_MIN_TIME=${STALE_MIN_TIME:-0}
CPU_SECONDS=${CPU_SECONDS:-15}
ZOMBIE_MAX=${ZOMBIE_MAX:-5}
TICKS=$(getconf CLK_TCK 2>/dev/null || echo 100)
declare -A TERMED REAPSTAGE

log() {
  if [ -f "$LOG" ] && [ "$(wc -c <"$LOG" 2>/dev/null || echo 0)" -gt 1048576 ]; then
    : >"$LOG"
  fi
  printf '%s %s\n' "$(date '+%F %T')" "$*" >>"$LOG"
}

read_stat() {
  local s
  IFS= read -r s 2>/dev/null <"/proc/$1/stat" || return 1
  S_COMM=${s#*(}; S_COMM=${S_COMM%%)*}
  s=${s##*) }
  set -- $s
  S_STATE=$1 S_PPID=$2 S_UTIME=${12} S_STIME=${13} S_START=${20}
}

protected_parent() {
  [ "$1" = 1 ] && return 0
  read_stat "$1" || return 0
  case $S_COMM in
    init|launcherd|session_manager|shill|systemd) return 0 ;;
  esac
  return 1
}

reap() {
  local id=$1
  local rec
  rec=${REAPSTAGE[$id]:-}
  if [ -z "$rec" ]; then
    log "$2 zombies: SIGCHLD -> parent $id (reap nudge)"
    kill -CHLD "$id" 2>/dev/null
    REAPSTAGE[$id]="1 $SECONDS"
  else
    local st ts
    st=${rec%% *}
    ts=${rec##* }
    [ $((SECONDS - ts)) -ge "$GRACE" ] || return 0
    if [ "$st" = 1 ]; then
      log "$2 zombies: not reaping, SIGTERM -> parent $id (init restarts it)"
      kill -TERM "$id" 2>/dev/null
      REAPSTAGE[$id]="2 $SECONDS"
    else
      log "$2 zombies: still there, SIGKILL -> parent $id"
      kill -KILL "$id" 2>/dev/null
      unset "REAPSTAGE[$id]"
    fi
  fi
}

escalate() {
  local id=$1
  if [ -z "${TERMED[$id]:-}" ]; then
    log "$2: SIGTERM -> $id"
    kill -TERM "$id" 2>/dev/null
    TERMED[$id]=$SECONDS
  elif [ $((SECONDS - TERMED[$id])) -ge "$GRACE" ]; then
    log "$2: still present, SIGKILL -> $id"
    kill -KILL "$id" 2>/dev/null
    unset "TERMED[$id]"
  fi
}

scan() {
  local d pid k now age p
  local -A ZCOUNT
  now=$(</proc/uptime); now=${now%% *}; now=${now%.*}
  for d in /proc/[0-9]*; do
    pid=${d#/proc/}
    read_stat "$pid" || continue
    if [ "$S_STATE" = Z ]; then
      case $S_COMM in debug|debugd) ZCOUNT[$S_PPID]=$(( ${ZCOUNT[$S_PPID]:-0} + 1 ));; esac
      continue
    fi
    [ "$S_COMM" = "$TARGET" ] || continue
    if [ "$CPU_SECONDS" -gt 0 ]; then
      cpu=$(( (S_UTIME + S_STIME) / TICKS ))
      if [ "$cpu" -ge "$CPU_SECONDS" ]; then
        escalate "$pid" "runaway $TARGET (state $S_STATE, cpu ${cpu}s)"
      fi
    fi
    if [ "$STALE_MIN_TIME" -gt 0 ] && [ -d /proc/$pid ]; then
      age=$(( (now * 100 - S_START) / 100 / 60 ))
      [ "$age" -ge "$STALE_MIN_TIME" ] && escalate "$pid" "stale $TARGET (${age}m old)"
    fi
  done
  if [ "$ZOMBIE_MAX" -gt 0 ]; then
    for p in "${!ZCOUNT[@]}"; do
      [ "${ZCOUNT[$p]}" -ge "$ZOMBIE_MAX" ] || continue
      protected_parent "$p" && continue
      reap "$p" "${ZCOUNT[$p]}"
    done
  fi
  for k in "${!TERMED[@]}"; do [ -d /proc/$k ] || unset "TERMED[$k]"; done
  for k in "${!REAPSTAGE[@]}"; do
    if [ ! -d /proc/$k ] || [ -z "${ZCOUNT[$k]:-}" ] || [ "${ZCOUNT[$k]}" -lt "$ZOMBIE_MAX" ]; then
      unset "REAPSTAGE[$k]"
    fi
  done
}

acquire() {
  if mkdir "$LOCKDIR" 2>/dev/null; then
    echo $$ >"$LOCKDIR/pid"
    return 0
  fi
  local holder
  holder=$(cat "$LOCKDIR/pid" 2>/dev/null)
  if [ -n "$holder" ] && [ -d "/proc/$holder" ]; then
    echo "${YELLOW}debugd_cleanup already running (pid $holder)${RESET}" >&2
    return 1
  fi
  rm -rf "$LOCKDIR"
  mkdir "$LOCKDIR" 2>/dev/null || { echo "lock busy" >&2; return 1; }
  echo $$ >"$LOCKDIR/pid"
}

release() { rm -rf "$LOCKDIR"; }

case ${1:-run} in
  start)
    acquire || exit 1
    trap 'release; log "daemon stopped"; exit 0' TERM INT
    log "daemon started (pid $$, interval ${INTERVAL}s, target $TARGET)"
    while :; do
      scan
      sleep "$INTERVAL"
    done
    ;;
  stop)
    holder=$(cat "$LOCKDIR/pid" 2>/dev/null)
    if [ -n "$holder" ] && [ -d "/proc/$holder" ]; then
      kill "$holder" && echo "${RED}debugd_cleanup stopped (pid $holder)"
    else
      rm -rf "$LOCKDIR" 2>/dev/null
      echo "${RED}debugd_cleanup not running ${RESET}"
    fi
    ;;
  status)
    holder=$(cat "$LOCKDIR/pid" 2>/dev/null)
    if [ -n "$holder" ] && [ -d "/proc/$holder" ]; then
      echo "${GREEN}debugd_cleanup (pid $holder) is running! ${RESET}"
    else
      echo "${RED}debugd_cleanup not running - be wary of zombies! ${RESET}"
    fi
    ;;
  *)
    echo "${GREEN}usage: $0 [start|stop|status] ${RESET}"; exit 2
    status
    ;;
esac
