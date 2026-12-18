#!/bin/bash

# <<< CHARD_ROOT_MARKER >>>
CHARD_ROOT=""
CHARD_HOME=""
CHARD_USER=""
# <<< END_CHARD_ROOT_MARKER >>>

RED=$'\033[31m'
GREEN=$'\033[32m'
YELLOW=$'\033[33m'
BLUE=$'\033[34m'
MAGENTA=$'\033[35m'
CYAN=$'\033[36m'
BOLD=$'\033[1m'
DIM=$'\033[2m'
RESET=$'\033[0m'

if [[ "${CHARD_TRACE:-1}" == 1 ]]; then
    printf '%s argv=[%s] ppid=%s parent=[%s]\n' \
        "$(date -Is)" "$*" "$PPID" \
        "$(tr '\0' ' ' < "/proc/$PPID/cmdline" 2>/dev/null | tr -d '\n' | cut -c1-140)" \
        >> /tmp/chard_calls.log 2>/dev/null
fi

CLEANUP_ENABLED=0
CHARD_KILLED=0
CHARD_PROTECTED=" "
CHARD_APPS=""
CHARD_DISPLAY=""
CHARD_XWAYLAND=""
CHARD_SESSION_LIST=""
CHARD_VERBOSE="${CHARD_VERBOSE:-0}"
CHARD_SESSION=0
CHARD_DRY_RUN="${CHARD_DRY_RUN:-0}"
CHARDQUIET="${CHARDQUIET:-0}"
CHARD_KEEP=()
CHARD_DENY=" chrome chrome_crashpad_handler chrome-sandbox arc_manager arc_keymintd arcvm crostini cicerone cras cros-disks cupsd "
CHARD_CHILDREN=" "
CHARD_STOPPED=0

# shell --isolated
if [ -f "/home/chronos/user/.bashrc" ] && [ -z "$HOME" ]; then
     export HOME="${HOME:-/home/chronos/user}"
	 export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/chrome}"
fi
	
chard_is_chain() {
    local cmd="$1"
    [[ "$cmd" == *chroot* ]] && return 0
    [[ "$cmd" == *mountpoint* ]] && return 0
    [[ "$cmd" == *killall* || "$cmd" == *pkill* ]] && return 0
    [[ "$cmd" == *"sudo -u"* ]] && return 0
    [[ "$cmd" == *chard_unmount* || "$cmd" == *cleanup_chroot* ]] && return 0
    return 1
}

chard_protect_ancestors() {
    local pid="$$" parent
    CHARD_PROTECTED+=" $pid "
    while parent=$(grep -m1 '^PPid' "/proc/$pid/status" 2>/dev/null | tr -dc '0-9'); do
        [[ -z "$parent" || "$parent" -le 1 ]] && break
        CHARD_PROTECTED+=" $parent "
        pid="$parent"
    done
}

chard_build_children() {
    local -A kids
    local st pid pp cur
    for st in /proc/[0-9]*/status; do
        pid=${st#/proc/}; pid=${pid%%/status}
        pp=$(grep -m1 '^PPid' "$st" 2>/dev/null | tr -dc '0-9')
        [[ -z "$pp" ]] && continue
        kids[$pp]+=" $pid"
    done
    CHARD_CHILDREN=" "
    local stack=("$$")
    while [[ ${#stack[@]} -gt 0 ]]; do
        cur=${stack[-1]}; unset "stack[-1]"
        [[ "$CHARD_CHILDREN" == *" $cur "* ]] && continue
        CHARD_CHILDREN+=" $cur "
        for pid in ${kids[$cur]}; do
            stack+=("$pid")
        done
    done
}

chard_is_chard_proc() {
    local pid="$1" comm exe arg
    [[ -z "$CHARD_ROOT" || ! -d "$CHARD_ROOT" ]] && return 1
    comm=$(cat "/proc/$pid/comm" 2>/dev/null)
    [[ "$CHARD_DENY" == *" $comm "* ]] && return 1
    exe=$(readlink -f "/proc/$pid/exe" 2>/dev/null)
    [[ "$exe" == /opt/google/chrome* ]] && return 1
    [[ -n "$exe" && "$exe" == "$CHARD_ROOT"/* ]] && return 0

    if [[ "$comm" == "sommelier" || "$comm" == "chard_sommelier" || "$comm" == Xwayland* || "$comm" == "chard_Xwayland" ]]; then
        grep -aq 'chard' "/proc/$pid/cmdline" 2>/dev/null && return 0
        return 1
    fi
    while IFS= read -r -d '' arg; do
        [[ "$arg" == "$CHARD_ROOT"* ]] && return 0
        [[ "$arg" == /bin/chard* || "$arg" == /usr/bin/chard* || "$arg" == /usr/local/bin/chard* ]] && return 0
    done < "/proc/$pid/cmdline" 2>/dev/null
    [[ "$CHARD_CHILDREN" == *" $pid "* ]] && return 0
    return 1
}

chard_scan_pids() {
    local -A cand
    local line pid

    if [[ -z "$CHARD_ROOT" || ! -d "$CHARD_ROOT" ]]; then
        return 0
    fi
    chard_build_children

    while IFS= read -r line; do
        [[ "$line" == *" -> $CHARD_ROOT"* ]] || continue
        pid=${line##*/proc/}; pid=${pid%%/*}
        cand[$pid]=1
    done < <(ls -l /proc/[0-9]*/exe 2>/dev/null)

    while IFS= read -r line; do
        pid=${line#/proc/}; pid=${pid%%/cmdline}
        cand[$pid]=1
    done < <(grep -al "$CHARD_ROOT" /proc/[0-9]*/cmdline 2>/dev/null)

    for pid in ${CHARD_CHILDREN}; do
        cand[$pid]=1
    done

    for pid in "${!cand[@]}"; do
        [[ "$pid" == "$$" ]] && continue
        [[ "$CHARD_PROTECTED" == *" $pid "* ]] && continue
        [[ -e "/proc/$pid/cmdline" ]] || continue
        chard_is_chard_proc "$pid" || continue
        if [[ "$CHARD_KEEP" ]]; then
            local cmd
            cmd=$(tr '\0' ' ' < "/proc/$pid/cmdline" 2>/dev/null)
            for name in "${CHARD_KEEP[@]}"; do
                [[ "$cmd" == *"$name"* ]] && continue 2
            done
        fi
        echo "$pid"
    done
}

chard_split_pids() {
    CHARD_APPS=""
    CHARD_DISPLAY=""
    CHARD_XWAYLAND=""
    local pid comm parent pcomm
    for pid in $(chard_scan_pids); do
        comm=$(cat "/proc/$pid/comm" 2>/dev/null)
        [[ -z "$comm" ]] && continue
        if [[ "$comm" == "sommelier" || "$comm" == "chard_sommelier" ]]; then
            CHARD_DISPLAY+=" $pid"
        elif [[ "$comm" == Xwayland* || "$comm" == "chard_Xwayland" ]]; then
            CHARD_XWAYLAND+=" $pid"
        else
            CHARD_APPS+=" $pid"
        fi
    done

    for pid in $CHARD_XWAYLAND; do
        parent=$(grep -m1 '^PPid' "/proc/$pid/status" 2>/dev/null | tr -dc '0-9')
        [[ -z "$parent" ]] && continue
        pcomm=$(cat "/proc/$parent/comm" 2>/dev/null)
        [[ "$pcomm" == sommelier || "$pcomm" == chard_sommelier ]] || continue
        [[ " $CHARD_DISPLAY $CHARD_PROTECTED " == *" $parent "* ]] && continue
        CHARD_DISPLAY+=" $parent"
    done
}

chard_kill_session() {
    if [[ "$CHARD_DRY_RUN" -ne 1 ]]; then
        [[ "$CLEANUP_ENABLED" -eq 1 ]] || return 0
    fi
    [[ "$CHARD_KILLED" -eq 1 ]] && return 0
    CHARD_KILLED=1
    chard_protect_ancestors
    for j in $(jobs -p 2>/dev/null); do disown "$j" 2>/dev/null; done
    chard_split_pids
    local survivors pid
    CHARD_SESSION_LIST="${CHARD_APPS} ${CHARD_DISPLAY} ${CHARD_XWAYLAND}"
    [[ -z "${CHARD_APPS}${CHARD_DISPLAY}${CHARD_XWAYLAND}" ]] && return 0

    if [[ "$CHARD_DRY_RUN" -eq 1 ]]; then
        echo "${YELLOW}Chard processes that will be closed:${RESET}"
        for pid in ${CHARD_APPS}; do
            [[ -e "/proc/$pid/cmdline" ]] && echo "  ${CYAN}PID $pid: $(tr '\0' ' ' < "/proc/$pid/cmdline" 2>/dev/null | tr -d '\n' | cut -c1-70)${RESET}"
        done
        for pid in ${CHARD_DISPLAY}; do
            [[ -e "/proc/$pid/cmdline" ]] && echo "  ${MAGENTA}PID $pid (sommelier, closes Xwayland itself): $(tr '\0' ' ' < "/proc/$pid/cmdline" 2>/dev/null | tr -d '\n' | cut -c1-70)${RESET}"
        done
        for pid in ${CHARD_XWAYLAND}; do
            [[ -e "/proc/$pid/cmdline" ]] && echo "  ${BLUE}PID $pid (Xwayland, last): $(tr '\0' ' ' < "/proc/$pid/cmdline" 2>/dev/null | tr -d '\n' | cut -c1-70)${RESET}"
        done
        return 0
    fi

    [[ "$CHARD_VERBOSE" -eq 1 ]] && echo "${YELLOW}Closing Chard processes...${RESET}"
    if [[ -n "$CHARD_APPS" ]]; then sudo kill -TERM $CHARD_APPS 2>/dev/null; sleep 0.4; fi
    if [[ -n "$CHARD_DISPLAY" ]]; then sudo kill -TERM $CHARD_DISPLAY 2>/dev/null; sleep 0.3; fi
    survivors=$(chard_scan_pids)
    if [[ -n "$survivors" ]]; then
        [[ "$CHARD_VERBOSE" -eq 1 ]] && echo "${RED}Forcing closed: $survivors${RESET}"
        sudo kill -9 $survivors 2>/dev/null
        sleep 0.2
    fi
    CHARD_SESSION_LIST="$(chard_scan_pids)"
    return 0
}

cleanup_chroot() {
    [[ "$CLEANUP_ENABLED" -eq 1 ]] || return 0
    if [[ -z "$CHARD_ROOT" || "$CHARD_ROOT" == "/" || ! -d "$CHARD_ROOT" ]]; then
        return 0
    fi
   
    chard_kill_session
    echo "${RESET}"
    sudo umount -l "$CHARD_ROOT/run/cras"   2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/dev/input"  2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/dev/dri"    2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/run/chrome" 2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/run/udev"    2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/run/dbus"   2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/etc/ssl"    2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/dev/pts"    2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/dev/shm"    2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/dev"        2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/sys"        2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/proc"       2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/$CHARD_HOME/external" 2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/tmp/" 2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/$CHARD_HOME/user/MyFiles/Downloads" 2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/run/user/1000" 2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/run/" 2>/dev/null || true
    sleep 0.05
    sudo umount -l -f "$CHARD_ROOT/usr/bin/bwrap" 2>/dev/null || true
    sleep 0.05
    sudo umount -l -f "$CHARD_ROOT/$CHARD_HOME/bwrap"               2>/dev/null || true
    sleep 0.05
    sudo umount -l -f "$CHARD_ROOT/usr/local/bubblepatch/bin/bwrap" 2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT" 2>/dev/null || true
    sleep 0.05
    sudo setfacl -Rb /run/chrome 2>/dev/null
    sudo umount -l "$CHARD_ROOT/run/cras"   2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/dev/input"  2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/dev/dri"    2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/run/chrome" 2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/run/udev"    2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/run/dbus"   2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/etc/ssl"    2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/dev/pts"    2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/dev/shm"    2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/dev"        2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/sys"        2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/proc"       2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/tmp/" 2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/$CHARD_HOME/user/MyFiles/Downloads" 2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/run/user/1000" 2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/run/" 2>/dev/null || true
    sleep 0.05
    sudo umount -l -f "$CHARD_ROOT/usr/bin/bwrap" 2>/dev/null || true
    sleep 0.05
    sudo umount -l -f "$CHARD_ROOT/$CHARD_HOME/bwrap"               2>/dev/null || true
    sleep 0.05
    sudo umount -l -f "$CHARD_ROOT/usr/local/bubblepatch/bin/bwrap" 2>/dev/null || true
    sleep 0.05
	sudo umount -l "$CHARD_ROOT/opt/lib64" 2>/dev/null || true
	sleep 0.05
	sudo umount -l "$CHARD_ROOT/opt/usr/lib64" 2>/dev/null || true
	sleep 0.05
	sudo umount -l "$CHARD_ROOT/opt/usr/bin" 2>/dev/null || true
	sleep 0.05
    sudo umount -l "$CHARD_ROOT" 2>/dev/null || true
    sleep 0.05
	 if [[ "$CHARD_STOPPED" -eq 0 ]]; then
        CHARD_STOPPED=1
        sudo stop chard & 2>/dev/null
    fi
    sudo setfacl -Rb /run/chrome 2>/dev/null
	echo "${BLUE}Disabling Game Mode ${DIM}"
	dbus-send --system --dest=org.chromium.ResourceManager /org/chromium/ResourceManager org.chromium.ResourceManager.SetGameMode byte:0 >/dev/null 2>&1
	if [[ -n "$CHARD_SESSION_LIST" ]]; then
		sudo kill -9 $CHARD_SESSION_LIST 2>/dev/null
	fi
	printf '\033[?25h\033[0m'
	if [[ "$CHARDQUIET" -ne 1 ]]; then
		echo
		echo "${GREEN}Chard safely unmounted${RESET}"
	fi
}

trap cleanup_chroot EXIT
trap 'chard_kill_session' INT TERM HUP

CHARD_RC="$CHARD_ROOT/.chardrc"

if [ -f "$CHARD_RC" ]; then
    source "$CHARD_RC"
else
    echo "Please run Chard commands outside of Chard Root"
    exit 1
fi

CHARD_BASH="/bin/bash"
if [ ! -x "$CHARD_BASH" ]; then
    echo "ERROR: /bin/bash not found on host system!"
    return 1
fi

ARCH=$(uname -m)
case "$ARCH" in
    x86_64)
        CHOST="x86_64-pc-linux-gnu"
        ;;
    aarch64|arm64)
        CHOST="aarch64-unknown-linux-gnu"
        ;;
    *)
        echo "[!] Unsupported architecture: $ARCH"
        ;;
esac


chard_unmount() { 
    echo
    if [[ -z "$CHARD_ROOT" || "$CHARD_ROOT" == "/" || ! -d "$CHARD_ROOT" ]]; then
        echo "${RED}CHARD_ROOT is not set - refusing to unmount.${RESET}"
        return 1
    fi
    if [[ "$CHARD_STOPPED" -eq 0 ]]; then
        CHARD_STOPPED=1
        sudo stop chard 2>/dev/null
        echo "${YELLOW}Unmounting Chard..."${RESET}
        sleep 2
        return 1
    fi
    chard_kill_session
    [[ "$CHARDQUIET" -ne 1 ]] && echo "${YELLOW}Unmounting Chard... ${RESET}"
    sudo umount -l "$CHARD_ROOT/run/cras"   2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/dev/input"  2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/dev/dri"    2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/run/udev"    2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/run/dbus"   2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/run/chrome" 2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/etc/ssl"    2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/dev/pts"    2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/dev/shm"    2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/dev"        2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/sys"        2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/proc"       2>/dev/null || true
    sleep 0.05
    $CHARD_ROOT/bin/chard_unmount 2>/dev/null
	$CHARD_ROOT/bin/chard_mtp_unmount 2>/dev/null
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/tmp/" 2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/$CHARD_HOME/user/MyFiles/Downloads" 2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/run/user/1000" 2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/run/" 2>/dev/null || true
    sleep 0.05
    sudo umount -l -f "$CHARD_ROOT/usr/bin/bwrap" 2>/dev/null || true
    sleep 0.05
    sudo umount -l -f "$CHARD_ROOT/$CHARD_HOME/bwrap"               2>/dev/null || true
    sleep 0.05
    sudo umount -l -f "$CHARD_ROOT/usr/local/bubblepatch/bin/bwrap" 2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT" 2>/dev/null || true
    sleep 0.05
    sudo setfacl -Rb /run/chrome 2>/dev/null
    #sudo chown -R root:audio /dev/snd 2>/dev/null
    #sudo chown -R root:root /dev/snd/by-path 2>/dev/null
    sudo umount -l "$CHARD_ROOT/run/cras"   2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/dev/input"  2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/dev/dri"    2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/run/udev"    2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/run/dbus"   2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/run/chrome" 2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/etc/ssl"    2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/dev/pts"    2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/dev/shm"    2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/dev"        2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/sys"        2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/proc"       2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/$CHARD_HOME/external" 2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/tmp/" 2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/$CHARD_HOME/user/MyFiles/Downloads" 2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/run/user/1000" 2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/run/" 2>/dev/null || true
    sleep 0.05
    sudo umount -l -f "$CHARD_ROOT/usr/bin/bwrap" 2>/dev/null || true
    sleep 0.05
    sudo umount -l -f "$CHARD_ROOT/$CHARD_HOME/bwrap"               2>/dev/null || true
    sleep 0.05
    sudo umount -l -f "$CHARD_ROOT/usr/local/bubblepatch/bin/bwrap" 2>/dev/null || true
    sleep 0.05
	sudo umount -l "$CHARD_ROOT/opt/lib64" 2>/dev/null || true
	sleep 0.05
	sudo umount -l "$CHARD_ROOT/opt/usr/lib64" 2>/dev/null || true
	sleep 0.05
	sudo umount -l "$CHARD_ROOT/opt/usr/bin" 2>/dev/null || true
	sleep 0.05
    sudo umount -l "$CHARD_ROOT" 2>/dev/null || true
    sleep 0.05
    sudo setfacl -Rb /run/chrome 2>/dev/null
	sleep 0.05
	echo
	if [[ -n "$CHARD_SESSION_LIST" ]]; then
		sudo kill -9 $CHARD_SESSION_LIST 2>/dev/null
	fi
    #sudo chown -R root:audio /dev/snd 2>/dev/null
    #sudo chown -R root:root /dev/snd/by-path 2>/dev/null
}

chard_size() {
	echo "${GREEN}Reading the amount of space $CHARD_ROOT is using... Please wait or ctrl-c to cancel. ${RESET}"
	EXCLUDES=(
	  "${CHARD_ROOT%/}/home/$CHARD_USER/user"
	  "${CHARD_ROOT%/}/sys"
	  "${CHARD_ROOT%/}/dev"
	  "${CHARD_ROOT%/}/proc"
	  "${CHARD_ROOT%/}/run"
	)
	
	sudo du -sh $(printf -- '--exclude=%q ' "${EXCLUDES[@]}") "$CHARD_ROOT"
	echo
}

chard_uninstall() {
    if [ -z "$CHARD_ROOT" ]; then
        echo "Error: CHARD_ROOT not found."
        exit 1
    fi

    local script="$CHARD_ROOT/Uninstall_Chard.sh"

    if [ -d "$CHARD_ROOT" ]; then
        if [ -x "$script" ]; then
            echo "Uninstalling Chard..."
            sudo bash "$script"
        else
            sudo curl -fsSL "https://raw.githubusercontent.com/shadowed1/Chard/main/bin/Uninstall_Chard.sh"  -o "$CHARD_ROOT/bin/Uninstall_Chard.sh"
            sudo chmod +x "$CHARD_ROOT/bin/Uninstall_Chard.sh"
            $CHARD_ROOT/bin/Uninstall_Chard.sh
        fi
    else
        echo "${RED}Installation directory not found: $CHARD_ROOT ${RESET}"
        exit 1
    fi
}

chard_log() {
    LOG_PATH="$CHARD_ROOT/$CHARD_HOME/chariot.log"
    TIMESTAMP=$(date +%Y%m%d_%H%M%S)

    if [ ! -f "$LOG_PATH" ]; then
        echo "Log file not found: $LOG_PATH"
        return 1
    fi

    if [ -f "/home/chronos/user/.bashrc" ]; then
        DEST_DIR="/home/chronos/user/MyFiles/Downloads"
    else
        DEST_DIR="$HOME/Downloads"
    fi

    ARCHIVE_NAME="chard_log_${TIMESTAMP}.tar.gz"
    DEST_PATH="$DEST_DIR/$ARCHIVE_NAME"
    sudo tar -czf "$DEST_PATH" -C "$(dirname "$LOG_PATH")" "$(basename "$LOG_PATH")"

    if [ $? -ne 0 ]; then
        echo "Failed to create archive"
        return 1
    fi

    sudo chown 1000:1000 "$DEST_PATH"
	echo
    echo "${GREEN}Log created at: ${BOLD}$DEST_PATH${RESET}"
	echo
}

cmd="$1"; shift || true

case "$cmd" in
    ""|help)
        CLEANUP_ENABLED=0
        echo
        echo "${GREEN}Chard commands:"
echo
        echo	
        echo
        echo "                    ${RED}[ ${BOLD}Chard commands: ${RESET}${RED}]${YELLOW}"
 		echo
 		echo
        echo "  chard root | cr               -- Enter Chard Chroot with Sommelier Xwayland"
        echo "  chard safe | cs		-- Enter Chard Safe mode for incomplete/broken installs."
        echo "${RESET}${GREEN}"
        echo "  chard reinstall               -- Option 1 for quick reinstall. Option 2 is a full reinstall. Option 3 to alter startup."
        echo "  chard uninstall               -- Remove Chard environment and entries"
        echo "${RESET}${CYAN}"
        echo "  chariot      			-- Chard's companion tool for setting itself up. Resumes to last checkpoint. "
        echo "  chard version                 -- Check for updates"
        echo "${RESET}${BLUE}"
        echo "  chard help                    -- Show this help message"
        echo "${RESET}"
        echo
        ;;
    uninstall)
         chard_uninstall
        ;;
    root)
        CLEANUP_ENABLED=1
        CHARD_SESSION=1
		VERSION_FILE="$CHARD_ROOT/.chard_chrome"
		if [ -s "$VERSION_FILE" ]; then
		    CHROMEOS_VERSION="$(cat "$VERSION_FILE" 2>/dev/null)"
		
		    #if [ "$CHROMEOS_VERSION" -lt 106 ]; then
		        sudo chown -R $USER:video /dev/dri/card0
		        sudo chown -R $USER:video /dev/dri/renderD128
		    #fi
		fi

		
		# Write our user hash to Chard for preliminary shortcut support
		U_HASH=""
		if [ -d /home/.shadow ]; then
		    U_HASH=$(sudo find /home/.shadow -mindepth 1 -maxdepth 1 -type d \
		        -regextype posix-extended -regex '.*/[0-9a-f]{40}$' \
		        -printf '%f\n' 2>/dev/null | head -n1)
		fi
		
		if [ -n "$U_HASH" ]; then
		    echo "$U_HASH" | sudo tee "$CHARD_ROOT/.chard_hash" > /dev/null
		fi
		
		if [[ -z "$XDG_RUNTIME_DIR" ]]; then
		    if [[ -d /run/chrome ]]; then
		        XDG_RUNTIME_DIR="/run/chrome/"
		    else
		        XDG_RUNTIME_DIR="/run/user/1000/"
		    fi
		fi

		echo "$XDG_RUNTIME_DIR" | sudo tee "$CHARD_ROOT/.xdg_runtime_dir" >/dev/null
		sudo -v 2>/dev/null
		sudo chown 1000:1000 "$CHARD_ROOT/$CHARD_HOME/.local/share/recently-used.xbel" 2>/dev/null
        $CHARD_ROOT/bin/chard_volume > /dev/null 2>&1 &
		$CHARD_ROOT/bin/chard_shortcut_daemon start 2>/dev/null &
		$CHARD_ROOT/bin/chard_timezone_daemon 2>/dev/null &
        sudo rm -f /run/chrome/pipewire-0.lock /run/chrome/pipewire-0-manager.lock 2>/dev/null
        sudo rm -f /run/chrome/pulse/native /run/chrome/pulse/* 2>/dev/null
		
		sudo cp /etc/resolv.conf "$CHARD_ROOT/etc/resolv.conf" 2>/dev/null
        sudo mount --bind "$CHARD_ROOT" "$CHARD_ROOT"
        sudo mount --make-rslave "$CHARD_ROOT"
        sudo mount --bind "$CHARD_ROOT/$CHARD_HOME/bwrap" "$CHARD_ROOT/usr/bin/bwrap" 2>/dev/null
        sudo chown root:root "$CHARD_ROOT/usr/bin/bwrap" 2>/dev/null
        sudo chmod u+s "$CHARD_ROOT/usr/bin/bwrap" 2>/dev/null
        sudo chown root:root "$CHARD_ROOT/usr/local/bubblepatch/bin/bwrap" 2>/dev/null
        sudo chmod u+s "$CHARD_ROOT/usr/local/bubblepatch/bin/bwrap" 2>/dev/null
        
        if [ -f "/home/chronos/user/.bashrc" ]; then
            sudo mountpoint -q "$CHARD_ROOT/run/chrome" || sudo mount --bind /run/chrome "$CHARD_ROOT/run/chrome" 2>/dev/null
			sudo umount -l "$CHARD_ROOT/run/chrome/gvfs" 2>/dev/null || true
			sudo umount -l "$CHARD_ROOT/run/chrome/doc" 2>/dev/null || true
            sudo mountpoint -q "$CHARD_ROOT/$CHARD_HOME/user/MyFiles/Downloads" || sudo mount --bind "/home/chronos/user/MyFiles/Downloads" "$CHARD_ROOT/$CHARD_HOME/user/MyFiles/Downloads" 2>/dev/null
            sudo mount -o remount,rw,bind "$CHARD_ROOT/$CHARD_HOME/user/MyFiles/Downloads" 2>/dev/null
            $CHARD_ROOT/bin/chard_mount 2>/dev/null
			$CHARD_ROOT/bin/chard_mtp_mount 2>/dev/null
			# Thanks to i-am-days for finding this. Run:
		    echo "${GREEN}Enabling Game Mode: ${DIM}"
		    dbus-send --system --print-reply --dest=org.chromium.ResourceManager /org/chromium/ResourceManager org.chromium.ResourceManager.SetGameMode byte:1 2>/dev/null
		    echo "${RESET}"
			sudo chmod 666 /dev/hidraw* 2>/dev/null
        else
            sudo mountpoint -q "$CHARD_ROOT/run/user/1000" || sudo mount --bind /run/user/1000 "$CHARD_ROOT/run/user/1000" 2>/dev/null
        fi
		
        if [ -s "$VERSION_FILE" ]; then
		    CHROMEOS_VERSION="$(cat "$VERSION_FILE" 2>/dev/null)"
		    if [ "$CHROMEOS_VERSION" -le 103 ]; then
		        sudo mountpoint -q "$CHARD_ROOT/dev"  || sudo mount --bind /dev  "$CHARD_ROOT/dev"  2>/dev/null
		        sudo mountpoint -q "$CHARD_ROOT/proc" || sudo mount --bind /proc "$CHARD_ROOT/proc" 2>/dev/null
		    fi
		fi

        sudo mountpoint -q "$CHARD_ROOT/run/dbus"   || sudo mount --bind /run/dbus "$CHARD_ROOT/run/dbus" 2>/dev/null
        sudo mountpoint -q "$CHARD_ROOT/run/udev"   || sudo mount --bind /run/udev "$CHARD_ROOT/run/udev" 2>/dev/null
        sudo mountpoint -q "$CHARD_ROOT/dev/dri"    || sudo mount --bind /dev/dri "$CHARD_ROOT/dev/dri" 2>/dev/null
        sudo mountpoint -q "$CHARD_ROOT/dev/input"  || sudo mount --bind /dev/input "$CHARD_ROOT/dev/input" 2>/dev/null
        
        if [ -f "/home/chronos/user/.bashrc" ]; then
            sudo mountpoint -q "$CHARD_ROOT/run/cras" || sudo mount --bind /run/cras "$CHARD_ROOT/run/cras" 2>/dev/null
            sudo mount --rbind /usr/bin $CHARD_ROOT/opt/usr/bin 2>/dev/null
			sudo mount --make-rslave $CHARD_ROOT/opt/usr/bin 2>/dev/null
			sudo mount --rbind /usr/lib64 $CHARD_ROOT/opt/usr/lib64 2>/dev/null
			sudo mount --make-rslave $CHARD_ROOT/opt/usr/lib64 2>/dev/null
			sudo mount --rbind /lib64 $CHARD_ROOT/opt/lib64 2>/dev/null
			sudo mount --make-rslave $CHARD_ROOT/opt/lib64 2>/dev/null
			sudo mount --rbind /run $CHARD_ROOT/run 2>/dev/null
			sudo mount --make-rslave $CHARD_ROOT/run 2>/dev/null
        else
            sudo mountpoint -q "$CHARD_ROOT/run/cras" || sudo mount --bind /run/user/1000/pulse "$CHARD_ROOT/run/cras" 2>/dev/null
        fi

		REQUIRED_DIR="/home/chronos/user/MyFiles/Downloads"

		if [ -d "$REQUIRED_DIR" ]; then
		    ARCH="$(uname -m)"
		    if [ "$ARCH" = "aarch64" ] || [ "$ARCH" = "arm64" ]; then
		        sudo pkill -9 -f '[v]irgl_test_server' 2>/dev/null
		        sudo $CHARD_ROOT/usr/bin/killall -9 virgl_test_server 2>/dev/null
		        sudo rm -f /run/chrome/virgl_test_server 2>/dev/null
		        sudo nsenter -t 1 -m -- env -u LD_LIBRARY_PATH virgl_test_server --use-gles --use-egl-surfaceless --venus --multi-clients --socket-path=/run/chrome/virgl_test_server &
		        sleep 1
		        sudo chmod 666 /run/chrome/virgl_test_server
		        sudo ss -xlnp | grep virgl
		    fi
		fi
		
        $CHARD_ROOT/bin/error_color
        sudo chroot "$CHARD_ROOT" /bin/bash -c '
            mountpoint -q /proc       || mount -t proc proc /proc 2>/dev/null
            mountpoint -q /sys        || mount -t sysfs sys /sys 2>/dev/null
            mountpoint -q /dev        || mount -t devtmpfs devtmpfs /dev 2>/dev/null
            mountpoint -q /dev/shm    || mount -t tmpfs tmpfs /dev/shm 2>/dev/null
            mountpoint -q /dev/pts    || mount -t devpts devpts /dev/pts 2>/dev/null
            mountpoint -q /etc/ssl    || mount --bind /etc/ssl /etc/ssl 2>/dev/null
            mountpoint -q /run/dbus   || mount --bind /run/dbus /run/dbus 2>/dev/null
            mountpoint -q /run/udev   || mount --bind /run/udev /run/udev 2>/dev/null
            mountpoint -q /run/chrome || mount --bind /run/chrome /run/chrome 2>/dev/null
        
            if [ -e /dev/zram0 ]; then
                mount --rbind /dev/zram0 /dev/zram0 2>/dev/null
                mount --make-rslave /dev/zram0 2>/dev/null
            fi
        
            chmod 1777 /tmp /var/tmp
        
            [ -e /dev/null    ] || mknod -m 666 /dev/null c 1 3
            [ -e /dev/tty     ] || mknod -m 666 /dev/tty c 5 0
            [ -e /dev/random  ] || mknod -m 666 /dev/random c 1 8
            [ -e /dev/urandom ] || mknod -m 666 /dev/urandom c 1 9
        
            CHARD_HOME=$(cat /.chard_home)
            HOME=$CHARD_HOME
            CHARD_USER=$(cat /.chard_user)
            USER=$CHARD_USER
            GROUP_ID=1000
            USER_ID=1000
            sudo -u "$USER" bash -c "
                sudo rm -f /run/chrome/pipewire-0.lock /run/chrome/pipewire-0-manager.lock 2>/dev/null
                sudo rm -f /run/chrome/pulse/native /run/chrome/pulse/* 2>/dev/null
                killall -9 pipewire 2>/dev/null
                killall -9 pipewire-pulse 2>/dev/null
                killall -9 pulseaudio 2>/dev/null
				sudo chmod +x /bin/powercontrol-gui 2>/dev/null
                #sudo chown -R 1000:audio /dev/snd 2>/dev/null
                #sudo chown -R 1000:1000 /dev/snd/by-path 2>/dev/null
                sudo mkdir -p /run/chrome/pulse 2>/dev/null
                sudo chown 1000:1000 /run/chrome/pulse 2>/dev/null
                sudo chown -R 1000:1000 /run/chrome/dconf 2>/dev/null
                sudo chmod 770 /run/chrome/pulse 2>/dev/null
                sudo setfacl -Rm u:1000:rwx /root 2>/dev/null
				sudo chmod 1777 /dev/shm 2>/dev/null
				/bin/chard_modetest 2>/dev/null
                [ -f \"\$HOME/.bashrc\" ] && source \"\$HOME/.bashrc\" 2>/dev/null
                [ -f \"\$HOME/.smrt_env.sh\" ] && source \"\$HOME/.smrt_env.sh\"
                #cd ~/
                exec chard_sommelier
                "
            /bin/error_color
            setfacl -Rb /run/chrome/pulse 2>/dev/null
            setfacl -Rb /run/chrome 2>/dev/null

            exec 2>/dev/null
            #sudo chown -R root:audio /dev/snd 2>/dev/null
            #sudo chown -R root:root /dev/snd/by-path 2>/dev/null
            sudo chown -R root:root /run/chrome/dconf 2>/dev/null
			chard_launch_daemon stop 2>/dev/null
            setfacl -Rb /root 2>/dev/null
            umount -l /tmp/usb_mount 2>/dev/null || true
            umount -l /dev/zram0   2>/dev/null || true
            umount -l /run/chrome  2>/dev/null || true
            umount -l /run/udev    2>/dev/null || true
            umount -l /run/dbus    2>/dev/null || true
            umount -l /etc/ssl     2>/dev/null || true
            umount -l /dev/pts     2>/dev/null || true
            umount -l /dev/shm     2>/dev/null || true
            umount -l /dev         2>/dev/null || true
            umount -l /sys         2>/dev/null || true
            umount -l /proc        2>/dev/null || true
        '
        $CHARD_ROOT/bin/error_color
        chard_unmount 2>/dev/null
		chard_mtp_unmount 2>/dev/null
        sudo rm -f /run/chrome/pulse/native 2>/dev/null
        sudo rm -f /run/chrome/pulse/* 2>/dev/null
        sudo mkdir -p /run/chrome/pulse 2>/dev/null
        sudo chown chronos:chronos /run/chrome/pulse 2>/dev/null
        sudo chmod 770 /run/chrome/pulse 2>/dev/null
        sudo $CHARD_ROOT/bin/killall -9 cras_test_client 2>/dev/null
		chard_shortcut_daemon stop >/dev/null 2>&1
		if [ -s "$VERSION_FILE" ]; then
		    CHROMEOS_VERSION="$(cat "$VERSION_FILE" 2>/dev/null)"
		    if [ "$CHROMEOS_VERSION" -le 103 ]; then
				sudo umount -l "$CHARD_ROOT/dev/"    2>/dev/null || true
				sudo umount -l "$CHARD_ROOT/proc/"    2>/dev/null || true
		    fi
		fi
		sudo pkill -9 -f '[v]irgl_test_server' 2>/dev/null
		sudo $CHARD_ROOT/usr/bin/killall -9 virgl_test_server 2>/dev/null
		sudo rm -f /run/chrome/virgl_test_server 2>/dev/null
        $CHARD_ROOT/bin/color_reset
		if [ -s "$VERSION_FILE" ]; then
		    CHROMEOS_VERSION="$(cat "$VERSION_FILE")"
		
		    #if [ "$CHROMEOS_VERSION" -lt 106 ]; then
		        sudo chown root:video /dev/dri/card0
		        sudo chown root:video /dev/dri/renderD128
		    #fi
		fi
        ;;
    chariot)
        CLEANUP_ENABLED=1
        CHARD_SESSION=1
		VERSION_FILE="$CHARD_ROOT/.chard_chrome"
        sudo mount --bind "$CHARD_ROOT" "$CHARD_ROOT"
        sudo mount --make-rslave "$CHARD_ROOT"
        if [ -f "/home/chronos/user/.bashrc" ]; then
            sudo mountpoint -q "$CHARD_ROOT/run/chrome" || sudo mount --bind /run/chrome "$CHARD_ROOT/run/chrome" 2>/dev/null
            sudo mountpoint -q "$CHARD_ROOT/$CHARD_HOME/user/MyFiles/Downloads" || sudo mount --bind "/home/chronos/user/MyFiles/Downloads" "$CHARD_ROOT/$CHARD_HOME/user/MyFiles/Downloads" 2>/dev/null
            sudo mount -o remount,rw,bind "$CHARD_ROOT/$CHARD_HOME/user/MyFiles/Downloads" 2>/dev/null
        
        else
            sudo mountpoint -q "$CHARD_ROOT/run/user/1000" || sudo mount --bind /run/user/1000 "$CHARD_ROOT/run/user/1000" 2>/dev/null
        fi

		if [ -s "$VERSION_FILE" ]; then
		    CHROMEOS_VERSION="$(cat "$VERSION_FILE" 2>/dev/null)"
		    if [ "$CHROMEOS_VERSION" -le 103 ]; then
		        sudo mountpoint -q "$CHARD_ROOT/dev"  || sudo mount --bind /dev  "$CHARD_ROOT/dev"  2>/dev/null
		        sudo mountpoint -q "$CHARD_ROOT/proc" || sudo mount --bind /proc "$CHARD_ROOT/proc" 2>/dev/null
		    fi
		fi
                
        sudo mountpoint -q "$CHARD_ROOT/run/dbus"   || sudo mount --bind /run/dbus "$CHARD_ROOT/run/dbus" 2>/dev/null
        sudo mountpoint -q "$CHARD_ROOT/dev/dri"    || sudo mount --bind /dev/dri "$CHARD_ROOT/dev/dri" 2>/dev/null
        sudo mountpoint -q "$CHARD_ROOT/dev/input"  || sudo mount --bind /dev/input "$CHARD_ROOT/dev/input" 2>/dev/null
                
        if [ -f "/home/chronos/user/.bashrc" ]; then
            sudo mountpoint -q "$CHARD_ROOT/run/cras" || sudo mount --bind /run/cras "$CHARD_ROOT/run/cras" 2>/dev/null
			sudo mountpoint -q "$CHARD_ROOT/$CHARD_HOME/user/MyFiles/Downloads" || sudo mount --bind "/home/chronos/user/MyFiles/Downloads" "$CHARD_ROOT/$CHARD_HOME/user/MyFiles/Downloads" 2>/dev/null
            sudo mount -o remount,rw,bind "$CHARD_ROOT/$CHARD_HOME/user/MyFiles/Downloads" 2>/dev/null
        else
            sudo mountpoint -q "$CHARD_ROOT/run/cras" || sudo mount --bind /run/user/1000/pulse "$CHARD_ROOT/run/cras" 2>/dev/null
        fi
        
        sudo mount --bind "$CHARD_ROOT" "$CHARD_ROOT"
        sudo mount --make-rslave "$CHARD_ROOT"
        
        sudo chroot "$CHARD_ROOT" /bin/bash -c '
            mountpoint -q /proc       || mount -t proc proc /proc 2>/dev/null
            mountpoint -q /sys        || mount -t sysfs sys /sys 2>/dev/null
            mountpoint -q /dev        || mount -t devtmpfs devtmpfs /dev 2>/dev/null
            mountpoint -q /dev/shm    || mount -t tmpfs tmpfs /dev/shm 2>/dev/null
            mountpoint -q /dev/pts    || mount -t devpts devpts /dev/pts 2>/dev/null
            mountpoint -q /etc/ssl    || mount --bind /etc/ssl /etc/ssl 2>/dev/null
            mountpoint -q /run/dbus   || mount --bind /run/dbus /run/dbus 2>/dev/null
            mountpoint -q /run/chrome || mount --bind /run/chrome /run/chrome 2>/dev/null
        
            if [ -e /dev/zram0 ]; then
                mount --rbind /dev/zram0 /dev/zram0 2>/dev/null
                mount --make-rslave /dev/zram0 2>/dev/null
            fi
        
            chmod 1777 /tmp /var/tmp
        
            [ -e /dev/null    ] || mknod -m 666 /dev/null c 1 3
            [ -e /dev/tty     ] || mknod -m 666 /dev/tty c 5 0
            [ -e /dev/random  ] || mknod -m 666 /dev/random c 1 8
            [ -e /dev/urandom ] || mknod -m 666 /dev/urandom c 1 9
        
            CHARD_HOME=$(cat /.chard_home)
            HOME=$CHARD_HOME
            CHARD_USER=$(cat /.chard_user)
            USER=$CHARD_USER
            GROUP_ID=1000
            USER_ID=1000
        
            sudo -u "$USER" bash -c "
                cleanup() {
                    echo \"Logging out $USER\"
                }
                trap cleanup EXIT INT TERM
                source \$HOME/.bashrc 2>/dev/null
                sudo chown -R 1000:1000 $HOME
                cd \$HOME
                /bin/chariot
            "
        
            umount -l /dev/zram0   2>/dev/null || true
            umount -l /run/chrome  2>/dev/null || true
            umount -l /run/dbus    2>/dev/null || true
            umount -l /etc/ssl     2>/dev/null || true
            umount -l /dev/pts     2>/dev/null || true
            umount -l /dev/shm     2>/dev/null || true
            umount -l /dev         2>/dev/null || true
            umount -l /sys         2>/dev/null || true
            umount -l /proc        2>/dev/null || true
        '
        
        chard_unmount
		if [ -s "$VERSION_FILE" ]; then
		    CHROMEOS_VERSION="$(cat "$VERSION_FILE" 2>/dev/null)"
		    if [ "$CHROMEOS_VERSION" -le 103 ]; then
				sudo umount -l "$CHARD_ROOT/dev/"    2>/dev/null || true
				sudo umount -l "$CHARD_ROOT/proc/"    2>/dev/null || true
		    fi
		fi
        ;;
    safe)
        CLEANUP_ENABLED=1
        CHARD_SESSION=1
		VERSION_FILE="$CHARD_ROOT/.chard_chrome"
        sudo mount --bind "$CHARD_ROOT" "$CHARD_ROOT"
        sudo mount --make-rslave "$CHARD_ROOT"
		sudo cp /etc/resolv.conf "$CHARD_ROOT/etc/resolv.conf" 2>/dev/null
        if [ -f "/home/chronos/user/.bashrc" ]; then
            sudo mountpoint -q "$CHARD_ROOT/run/chrome" || sudo mount --bind /run/chrome "$CHARD_ROOT/run/chrome" 2>/dev/null
            sudo mountpoint -q "$CHARD_ROOT/$CHARD_HOME/user/MyFiles/Downloads" || sudo mount --bind "/home/chronos/user/MyFiles/Downloads" "$CHARD_ROOT/$CHARD_HOME/user/MyFiles/Downloads" 2>/dev/null
            sudo mount -o remount,rw,bind "$CHARD_ROOT/$CHARD_HOME/user/MyFiles/Downloads" 2>/dev/null
        else
            sudo mountpoint -q "$CHARD_ROOT/run/user/1000" || sudo mount --bind /run/user/1000 "$CHARD_ROOT/run/user/1000" 2>/dev/null
        fi

		if [ -s "$VERSION_FILE" ]; then
		    CHROMEOS_VERSION="$(cat "$VERSION_FILE" 2>/dev/null)"
		    if [ "$CHROMEOS_VERSION" -le 103 ]; then
		        sudo mountpoint -q "$CHARD_ROOT/dev"  || sudo mount --bind /dev  "$CHARD_ROOT/dev"  2>/dev/null
		        sudo mountpoint -q "$CHARD_ROOT/proc" || sudo mount --bind /proc "$CHARD_ROOT/proc" 2>/dev/null
		    fi
		fi
        
        sudo mountpoint -q "$CHARD_ROOT/run/dbus"   || sudo mount --bind /run/dbus "$CHARD_ROOT/run/dbus" 2>/dev/null
        sudo mountpoint -q "$CHARD_ROOT/dev/dri"    || sudo mount --bind /dev/dri "$CHARD_ROOT/dev/dri" 2>/dev/null
        sudo mountpoint -q "$CHARD_ROOT/dev/input"  || sudo mount --bind /dev/input "$CHARD_ROOT/dev/input" 2>/dev/null
        
        if [ -f "/home/chronos/user/.bashrc" ]; then
            sudo mountpoint -q "$CHARD_ROOT/run/cras" || sudo mount --bind /run/cras "$CHARD_ROOT/run/cras" 2>/dev/null
			sudo mountpoint -q "$CHARD_ROOT/$CHARD_HOME/user/MyFiles/Downloads" || sudo mount --bind "/home/chronos/user/MyFiles/Downloads" "$CHARD_ROOT/$CHARD_HOME/user/MyFiles/Downloads" 2>/dev/null
            sudo mount -o remount,rw,bind "$CHARD_ROOT/$CHARD_HOME/user/MyFiles/Downloads" 2>/dev/null
        else
            sudo mountpoint -q "$CHARD_ROOT/run/cras" || sudo mount --bind /run/user/1000/pulse "$CHARD_ROOT/run/cras" 2>/dev/null
        fi
                
        sudo mountpoint -q "$CHARD_ROOT/run/dbus"   || sudo mount --bind /run/dbus "$CHARD_ROOT/run/dbus" 2>/dev/null
        sudo mountpoint -q "$CHARD_ROOT/dev/dri"    || sudo mount --bind /dev/dri "$CHARD_ROOT/dev/dri" 2>/dev/null
        sudo mountpoint -q "$CHARD_ROOT/dev/input"  || sudo mount --bind /dev/input "$CHARD_ROOT/dev/input" 2>/dev/null
        
        sudo chroot "$CHARD_ROOT" /bin/bash -c "

            mountpoint -q /proc       || mount -t proc proc /proc 2>/dev/null
            mountpoint -q /sys        || mount -t sysfs sys /sys 2>/dev/null
            mountpoint -q /dev        || mount -t devtmpfs devtmpfs /dev 2>/dev/null
            mountpoint -q /dev/shm    || mount -t tmpfs tmpfs /dev/shm 2>/dev/null
            mountpoint -q /dev/pts    || mount -t devpts devpts /dev/pts 2>/dev/null
            mountpoint -q /etc/ssl    || mount --bind /etc/ssl /etc/ssl 2>/dev/null
            mountpoint -q /run/dbus   || mount --bind /run/dbus /run/dbus 2>/dev/null
            mountpoint -q /run/chrome || mount --bind /run/chrome /run/chrome 2>/dev/null
        
            if [ -e /dev/zram0 ]; then
                mount --rbind /dev/zram0 /dev/zram0 2>/dev/null
                mount --make-rslave /dev/zram0 2>/dev/null
            fi
        
            chmod 1777 /tmp /var/tmp
        
            [ -e /dev/null    ] || mknod -m 666 /dev/null c 1 3
            [ -e /dev/tty     ] || mknod -m 666 /dev/tty c 5 0
            [ -e /dev/random  ] || mknod -m 666 /dev/random c 1 8
            [ -e /dev/urandom ] || mknod -m 666 /dev/urandom c 1 9
            
            CHARD_HOME=\$(cat /.chard_home)
            HOME=\$CHARD_HOME
            CHARD_USER=\$(cat /.chard_user)
            USER=\$CHARD_USER
            GROUP_ID=1000
            USER_ID=1000
            su \$USER
            source \$HOME/.bashrc 2>/dev/null        
            /bin/bash
            umount -l /dev/zram0   2>/dev/null || true
            umount -l /run/chrome  2>/dev/null || true
            umount -l /run/dbus    2>/dev/null || true
            umount -l /etc/ssl     2>/dev/null || true
            umount -l /dev/pts     2>/dev/null || true
            umount -l /dev/shm     2>/dev/null || true
            umount -l /dev         2>/dev/null || true
            umount -l /sys         2>/dev/null || true
            umount -l /proc        2>/dev/null || true
        "
        
        chard_unmount
		if [ -s "$VERSION_FILE" ]; then
		    CHROMEOS_VERSION="$(cat "$VERSION_FILE" 2>/dev/null)"
		    if [ "$CHROMEOS_VERSION" -le 103 ]; then
				sudo umount -l "$CHARD_ROOT/dev/"    2>/dev/null || true
				sudo umount -l "$CHARD_ROOT/proc/"    2>/dev/null || true
		    fi
		fi
        ;;
        version)
			# Denny's Version Checker
            if [[ "$CHARD_KILLED" -eq 1 || "$CHARD_SESSION" -eq 1 || ! -t 0 ]]; then
                exit 0
            fi
            pcmd=$(tr '\0' ' ' < "/proc/$PPID/cmdline" 2>/dev/null)
            case "$pcmd" in
                *chard*|*sommelier*|*daemon*|*steam*|*chariot*)
                    echo "chard version called by: [$pcmd]" >> /tmp/chard_calls.log
                    exit 0 ;;
            esac
		    if [[ -f "$CHARD_ROOT/bin/chard_version" ]]; then
			CURRENT_CLEAN=$(grep '^VERSION=' "$CHARD_ROOT/bin/chard_version" | sed -E 's/.*"?([0-9]+\.[0-9]+)"?/\1/')
			LATEST_RAW=$(curl -Ls "https://raw.githubusercontent.com/shadowed1/Chard/main/bin/chard_version")
			LATEST_CLEAN=$(echo "$LATEST_RAW" | grep '^VERSION=' | sed -E 's/.*"?([0-9]+\.[0-9]+)"?/\1/')
			CURRENT_VER_NO=$(echo "$CURRENT_CLEAN" | awk -F. '{ printf("%d%02d\n", $1, $2) }')
			LATEST_VER_NO=$(echo "$LATEST_CLEAN" | awk -F. '{ printf("%d%02d\n", $1, $2) }')
			if [[ "$CURRENT_VER_NO" =~ ^[0-9]+$ && "$LATEST_VER_NO" =~ ^[0-9]+$ ]]; then
			    if (( 10#$CURRENT_VER_NO < 10#$LATEST_VER_NO )); then
			        echo "${CYAN}You're using v$CURRENT_CLEAN (latest is v$LATEST_CLEAN)${RESET}"
					echo
			        echo "${YELLOW}Changelog:${RESET}"
			        echo "$LATEST_RAW" | sed -n '/changelog()/,/^}/p' | sed '1d;$d' | sed -E 's/^[[:space:]]*echo[[:space:]]*["\x27]?//; s/["\x27]?$//'
			        read -rp "Reinstall to update? (Y/n): " choice
			        if [[ "$choice" =~ ^[Yy]$ || -z "$choice" ]]; then
			            bash <(curl -s "https://raw.githubusercontent.com/shadowed1/Chard/main/Arch/Reinstall_Chard.sh?$(date +%s)")
			        fi
			    else
			        echo "${GREEN}You're up-to-date (v$CURRENT_CLEAN)${RESET}"
					echo
			        echo "${CYAN}Changelog:${RESET}"
					echo
			        source "$CHARD_ROOT/bin/chard_version"
			        changelog
			    fi
			else
			    echo "${RED}Version parsing failed.${RESET}"
			fi
		    else
			echo "${RED}Version file not found.${RESET}"
			exit 1
		    fi
		;;
		log)
			chard_log
		;;
		size)
			chard_size
		;;
		procs|cleanup-test)
			CHARD_DRY_RUN=1
			CHARD_KILLED=0
			chard_kill_session
			if [[ -z "$CHARD_SESSION_LIST" ]]; then
				echo "${GREEN}No Chard processes running${RESET}"
			fi
		;;
		reinstall|update)
		    CLEANUP_ENABLED=1
			$CHARD_ROOT/bin/chard_reinstall
		;;
		repair)
			CLEANUP_ENABLED=1
			echo
			bash <(curl -s "https://raw.githubusercontent.com/shadowed1/Chard/main/Arch/chard_repair.sh")
		;;
		uninstall)
			CLEANUP_ENABLED=1
			echo
			bash <(curl -s "https://raw.githubusercontent.com/shadowed1/Chard/main/bin/Uninstall_Chard.sh")
		;;
    	unmount)
        	CLEANUP_ENABLED=1
        	chard_unmount
        ;;
        share)
        	echo "${YELLOW}${BOLD}"
			echo
			echo "To enable icons and shortcuts for Chard, start Termina (Crostini), share your Downloads folder to Linux, and copy paste in Terminal: ${BOLD}${RED}"
			echo
			echo 'bash <(wget -qO- "https://raw.githubusercontent.com/shadowed1/Chard/main/bin/chard_share.sh")'
			echo "${YELLOW}"
			echo "If you are using Crostini to launch Chard apps, please use the above link to update the Chard Bridge daemon."
			echo "${RESET}"
			echo
        ;;
esac
