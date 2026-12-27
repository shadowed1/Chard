#!/bin/bash
# Chard Reinstaller
RED=$'\033[31m'
GREEN=$'\033[32m'
YELLOW=$'\033[33m'
BLUE=$'\033[34m'
MAGENTA=$'\033[35m'
CYAN=$'\033[36m'
BOLD=$'\033[1m'
RESET=$'\033[0m'

if ls /.chardrc > /dev/null 2>&1; then
    echo "${RED}Reinstall_Chard must be run from the host shell, not inside Chard.${RESET}"
    sleep 3
    exit 1
fi

# shell --isolated
if [ -f "/home/chronos/user/.bashrc" ] && [ -z "$HOME" ]; then
     export HOME="${HOME:-/home/chronos/user}"
	 export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/chrome}"
fi

USER=$(eval echo "~$CHARD_USER")
if [ "$USER_HOME" = "/home/chronos/user" ] || [ -z "$USER_HOME" ]; then
    USER_HOME="/home/chronos/user"
fi
USER_BASHRC="$USER_HOME/.bashrc"
HOME="/$CHARD_HOME"
CHARD_RC="$CHARD_ROOT/.chardrc"
USER=$CHARD_USER

source $HOME/.bashrc 2>/dev/null

cleanup_chroot() {
	sudo stop chard 2>/dev/null
    sudo umount -l "$CHARD_ROOT/etc/hosts"   2>/dev/null || true
    sleep 0.05
    sudo umount -l "$CHARD_ROOT/etc/resolv.conv"   2>/dev/null || true
    sleep 0.05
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
    sudo umount -l "$CHARD_ROOT/tmp/usb_mount" 2>/dev/null || true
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
	sudo umount -l "$CHARD_ROOT/opt/lib64" 2>/dev/null || true
	sleep 0.05
	sudo umount -l "$CHARD_ROOT/opt/usr/lib64" 2>/dev/null || true
	sleep 0.05
	sudo umount -l "$CHARD_ROOT/opt/usr/bin" 2>/dev/null || true
	sleep 0.05
    sudo umount -l "$CHARD_ROOT" 2>/dev/null || true
    sleep 0.05
    sudo setfacl -Rb /run/chrome 2>/dev/null
	sudo /usr/local/bin/nosleep stop >/dev/null 2>&1
    echo
}

trap cleanup_chroot EXIT INT TERM

detect_gpu_freq() {
    GPU_FREQ_PATH=""
    GPU_MAX_FREQ=""
    GPU_TYPE="unknown"
    local VENDOR_FILE=""
    for card in /sys/class/drm/card[0-9]/device/vendor; do
        [ -f "$card" ] && VENDOR_FILE="$card" && break
    done

    if [ -f "$VENDOR_FILE" ]; then
        local VENDOR_ID
        VENDOR_ID=$(sudo cat "$VENDOR_FILE" 2>/dev/null | tr '[:upper:]' '[:lower:]')
        case "$VENDOR_ID" in
            0x10de) GPU_TYPE="nvidia" ;;
            0x1002) GPU_TYPE="amd"    ;;
            0x8086) GPU_TYPE="intel"  ;;
        esac
    fi

    # Intel
    if [ "$GPU_TYPE" = "intel" ] || [ "$GPU_TYPE" = "unknown" ]; then
        for f in /sys/class/drm/card*/gt_max_freq_mhz; do
            [ -f "$f" ] || continue

            GPU_FREQ_PATH="$f"
            GPU_MAX_FREQ=$(sudo cat "$GPU_FREQ_PATH" 2>/dev/null)
            GPU_TYPE="intel"

            echo "${BLUE}[*] Detected Intel GPU: max freq ${BOLD}${GPU_MAX_FREQ}${RESET}${BLUE} MHz${RESET}"
            return
        done
    fi

     # NVIDIA / Nouveau
    if [ "$GPU_TYPE" = "nvidia" ]; then
        if command -v nvidia-smi >/dev/null 2>&1 &&
           nvidia-smi -L >/dev/null 2>&1; then

            GPU_MAX_FREQ=$(
                nvidia-smi --query-gpu=clocks.max.graphics \
                    --format=csv,noheader,nounits |
                head -n1
            )
            GPU_FREQ_PATH="nvidia-smi"

        elif [ -f "/sys/class/drm/card0/gt_max_freq_mhz" ]; then
            GPU_FREQ_PATH="/sys/class/drm/card0/gt_max_freq_mhz"
            GPU_MAX_FREQ=$(sudo cat "$GPU_FREQ_PATH" 2>/dev/null)
        else
            GPU_MAX_FREQ="unknown"
        fi

        echo "${GREEN}[*] Detected NVIDIA GPU: max freq ${BOLD}${GPU_MAX_FREQ}${RESET}${GREEN} MHz"
        return
    fi

    # AMD 1
    for f in /sys/class/drm/card*/device/pp_od_clk_voltage; do
        [ -f "$f" ] || continue
        GPU_TYPE="amd"
        mapfile -t SCLK_LINES < <(sudo grep -i '^sclk' "$f" 2>/dev/null)
        if [[ ${#SCLK_LINES[@]} -gt 0 ]]; then
            MAX_MHZ=$(
                printf '%s\n' "${SCLK_LINES[@]}" |
                sed -n 's/.*\([0-9]\+\)[Mm][Hh][Zz].*/\1/p' |
                sort -nr |
                head -n1
            )

            GPU_MAX_FREQ="${MAX_MHZ:-0}"
            GPU_FREQ_PATH="$f"

            echo "${RED}[*] Detected AMD GPU: max freq ${BOLD}${GPU_MAX_FREQ}${RESET}${RED} MHz"
            return
        fi
    done

    # AMD 2
    if [ -f "/sys/class/drm/card0/device/pp_dpm_sclk" ]; then
        GPU_TYPE="amd"
        PP_DPM_SCLK="/sys/class/drm/card0/device/pp_dpm_sclk"
        GPU_MAX_FREQ=$(sudo grep -oi '[0-9]\+mhz' "$PP_DPM_SCLK" 2>/dev/null | grep -oi '[0-9]\+' | sort -nr | head -n1)
        GPU_FREQ_PATH="$PP_DPM_SCLK"
        GPU_MAX_FREQ="${GPU_MAX_FREQ:-0}"
        echo "${RED}[*] Detected AMD GPU (pp_dpm): max freq ${BOLD}${GPU_MAX_FREQ}${RESET}${RED} MHz"
        return
    fi

    # Mediatek / Vivante / Asahi / Panfrost
    SOC_LABEL=""
    if [[ -d /sys/class/drm ]]; then
        if grep -qi "mediatek" /sys/class/drm/*/device/uevent 2>/dev/null; then
            SOC_LABEL="mediatek"
            echo "${YELLOW}[*] Detected MediaTek SoC${RESET}"
        elif grep -qi "vivante" /sys/class/drm/*/device/uevent 2>/dev/null; then
            SOC_LABEL="vivante"
            echo "${MAGENTA}[*] Detected Vivante GPU${RESET}"
        elif grep -qi "asahi" /sys/class/drm/*/device/uevent 2>/dev/null; then
            SOC_LABEL="asahi"
            echo "${CYAN}[*] Detected Apple SoC${RESET}"
        elif grep -qi "panfrost" /sys/class/drm/*/device/uevent 2>/dev/null; then
            SOC_LABEL="mali"
            echo "${GREEN}[*] Detected Mali/Panfrost GPU${RESET}"
        fi
    fi

    # Mali
    for d in /sys/class/devfreq/*; do
        if grep -qi 'mali' <<< "$d" || grep -qi 'gpu' <<< "$d"; then
            if [ -f "$d/max_freq" ]; then
                GPU_FREQ_PATH="$d/max_freq"
                GPU_MAX_FREQ=$(sudo cat "$GPU_FREQ_PATH" 2>/dev/null)
                GPU_TYPE="${SOC_LABEL:-mali}"
                echo "${GREEN}[*] Detected Mali GPU via devfreq: max freq ${BOLD}${GPU_MAX_FREQ} ${RESET}${GREEN}Hz"
                return
            elif [ -f "$d/available_frequencies" ]; then
                GPU_FREQ_PATH="$d/available_frequencies"
                GPU_MAX_FREQ=$(sudo tr ' ' '\n' < "$GPU_FREQ_PATH" 2>/dev/null | sort -nr | head -n1)
                GPU_TYPE="${SOC_LABEL:-mali}"
                echo "${GREEN}[*] Detected Mali GPU via devfreq: max freq ${BOLD}${GPU_MAX_FREQ}${RESET}${GREEN} Hz"
                return
            fi
        fi
    done

    if [ -n "$SOC_LABEL" ]; then
        GPU_TYPE="$SOC_LABEL"
        GPU_MAX_FREQ="unknown"
        return
    fi

    # Adreno
    if [ -d "/sys/class/kgsl/kgsl-3d0" ]; then
        if [ -f "/sys/class/kgsl/kgsl-3d0/max_gpuclk" ]; then
            GPU_FREQ_PATH="/sys/class/kgsl/kgsl-3d0/max_gpuclk"
            GPU_MAX_FREQ=$(sudo cat "$GPU_FREQ_PATH" 2>/dev/null)
            GPU_TYPE="adreno"
            echo "${CYAN}[*] Detected Adreno GPU: max freq ${BOLD}${GPU_MAX_FREQ}${RESET}${CYAN} Hz"
            return
        elif [ -f "/sys/class/kgsl/kgsl-3d0/gpuclk" ]; then
            GPU_FREQ_PATH="/sys/class/kgsl/kgsl-3d0/gpuclk"
            GPU_MAX_FREQ=$(sudo cat "$GPU_FREQ_PATH" 2>/dev/null)
            GPU_TYPE="adreno"
            echo "${BLUE}[*] Detected Adreno GPU: max freq ${BOLD}${GPU_MAX_FREQ}${RESET}${BLUE} Hz"
            return
        fi
    fi

    GPU_TYPE="unknown"
    echo "${RED}[!] GPU type ${BOLD}unknown${RESET}"
}

detect_gpu_freq
GPU_VENDOR="$GPU_TYPE"

download_file() {
    local url="$1"
    local output="$2"
    local use_sudo="${3:-1}"
    local attempt=1
    local max_attempts=10
    local wait=2

    while [ $attempt -le $max_attempts ]; do
        local http_code

        if [ "$use_sudo" -eq 1 ]; then
            http_code=$(sudo curl \
                -L \
                --silent \
                --show-error \
                --output "$output" \
                --write-out "%{http_code}" \
                "$url")
        else
            http_code=$(curl \
                -L \
                --silent \
                --show-error \
                --output "$output" \
                --write-out "%{http_code}" \
                "$url")
        fi

        if [ "$http_code" = "200" ] && [ -s "$output" ]; then
            return 0
        fi

        if [ "$use_sudo" -eq 1 ]; then
            sudo rm -f "$output"
        else
            rm -f "$output"
        fi

        case "$http_code" in
            429|500|502|503|504)
                echo "${YELLOW}Download failed (HTTP $http_code) - Retrying in ${wait}s (${attempt}/${max_attempts})...${RESET}"
                sleep "$wait"
                wait=$((wait * 2))
                ;;
            *)
                echo "${RED}Download failed (HTTP $http_code) - ${RESET}"
                return 1
                ;;
        esac

        attempt=$((attempt + 1))
    done

    return 1
}
		
 		echo "${RESET}${GREEN}"
        echo "[1] Quick Reinstall (Update Chard - This will close all running apps in Chard but not remove data) ${RESET}${YELLOW}"
        echo "[2] Full Reinstall (Run Chard Installer and Remove Chard) ${RESET}${CYAN}"
		echo "[3] Toggle on/off Chard starting on boot ${RESET}${MAGENTA}"
		echo "[r] Repair Chard - (Reassign install path - Closes all running apps in Chard, updates core files, and does not remove data) ${RESET}${RED}"
        echo "[q] Cancel"
        echo "${RESET}${GREEN}"
        read -p "Choose an option [1/2/3/q]: " choice
        
        case "$choice" in
            1)
                echo
                echo "${RESET}${GREEN}[*] Performing Quick Reinstall!"
				sudo stop chard 2>/dev/null
				
                if [[ -z "$CHARD_ROOT" || "$CHARD_ROOT" == "/" ]]; then
                    echo "${RED}${BOLD}ERROR: CHARD_ROOT variable is empty. Entering Repair Mode!${RESET}"
					sleep 2
					sudo mkdir -p /usr/local/bin
					sudo curl -fsSL "https://raw.githubusercontent.com/shadowed1/Chard/main/Arch/chard_repair.sh" -o "/usr/local/bin/chard_repair" 2>/dev/null
					sudo chmod +x /usr/local/bin/chard_repair 2>/dev/null
					/usr/local/bin/chard_repair 2>/dev/null
                fi
				
                if [ -d "/home/chronos/user/MyFiles/Downloads" ]; then
					sudo mv /home/chronos/user/MyFiles/Downloads/chard_icons /home/chronos/user/MyFiles/Downloads/.chard_icons 2>/dev/null
                    mkdir -p /home/chronos/user/MyFiles/Downloads/.chard_icons >/dev/null 2>&1
                    sleep 0.2
                    curl -fsSL "https://raw.githubusercontent.com/shadowed1/Chard/main/bin/chard_bridge_daemon.sh"            -o "/home/chronos/user/MyFiles/Downloads/.chard_icons/chard_bridge_daemon" 2>/dev/null
					sleep 0.2
                    sudo curl -fsSL "https://raw.githubusercontent.com/shadowed1/Chard/main/bin/chard_launch_daemon.sh"            -o "$CHARD_ROOT/bin/chard_launch_daemon" 2>/dev/null
                    sleep 0.2
                    sudo curl -fsSL "https://raw.githubusercontent.com/shadowed1/Chard/main/bin/chard_shortcut.sh"            -o "$CHARD_ROOT/bin/chard_shortcut" 2>/dev/null
                    sleep 0.2
					sudo curl -fsSL "https://raw.githubusercontent.com/shadowed1/Chard/main/bin/chard_shortcut_daemon.sh"            -o "$CHARD_ROOT/bin/chard_shortcut_daemon" 2>/dev/null
					sleep 0.2
					curl -fsSL "https://raw.githubusercontent.com/shadowed1/Chard/main/bin/chard_bridge_daemon.service"            -o "/home/chronos/user/MyFiles/Downloads/.chard_icons/chard_bridge_daemon.service" 2>/dev/null
					sleep 0.2
                    sudo chmod +x "$CHARD_ROOT/bin/chard_launch_daemon"
                    sudo chmod +x "$CHARD_ROOT/bin/chard_shortcut"
					sudo chmod +x "$CHARD_ROOT/bin/chard_shortcut_daemon"
                    sudo chmod +x "/home/chronos/user/MyFiles/Downloads/.chard_icons/chard_bridge_daemon"
                    vmc share termina Downloads/.chard_icons 2>/dev/null
					echo
                fi

				if [ -d "/home/chronos/user/MyFiles/Downloads" ]; then
					sudo mkdir -p /usr/local/bin
				    sudo curl -fsSL "https://raw.githubusercontent.com/shadowed1/Chard/main/bin/nosleep.sh" -o "/usr/local/bin/nosleep" 2>/dev/null
				    sudo chmod +x "/usr/local/bin/nosleep"
					sudo /usr/local/bin/nosleep start >/dev/null 2>&1 &
				fi
				
    chard_unmount() { 
		sudo stop chard 2>/dev/null
        sudo umount -l "$CHARD_ROOT/etc/hosts"   2>/dev/null || true
        sleep 0.05
        sudo umount -l "$CHARD_ROOT/etc/resolv.conv"   2>/dev/null || true
        sleep 0.05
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
		sudo umount -l "$CHARD_ROOT/opt/lib64" 2>/dev/null || true
		sleep 0.05
		sudo umount -l "$CHARD_ROOT/opt/usr/lib64" 2>/dev/null || true
		sleep 0.05
		sudo umount -l "$CHARD_ROOT/opt/usr/bin" 2>/dev/null || true
		sleep 0.05
        sudo umount -l "$CHARD_ROOT" 2>/dev/null || true
        sleep 0.05
        sudo setfacl -Rb /run/chrome 2>/dev/null
        echo
		sudo $CHARD_ROOT/bin/killall -9 cras_test_client 2>/dev/null
        #sudo $CHARD_ROOT/bin/killall -9 pipewire 2>/dev/null
        #sudo $CHARD_ROOT/bin/killall -9 pipewire-pulse 2>/dev/null
        #sudo $CHARD_ROOT/bin/killall -9 pulseaudio 2>/dev/null
        #sudo $CHARD_ROOT/bin/killall -9 steam 2>/dev/null
		#sudo $CHARD_ROOT/bin/killall -9 powercontrol-gui 2>/dev/null
		#sudo $CHARD_ROOT/bin/killall -9 gedit 2>/dev/null
		sudo $CHARD_ROOT/bin/chard_launch_daemon stop 2>/dev/null
		sudo $CHARD_ROOT/bin/killall -9 chard_launch_daemon 2>/dev/null
		sudo $CHARD_ROOT/bin/killall -9 chardwire 2>/dev/null
		sudo pkill -9 -f '[v]irgl_test_server' 2>/dev/null
		sudo $CHARD_ROOT/usr/bin/killall -9 virgl_test_server 2>/dev/null
		sudo rm -f /run/chrome/virgl_test_server 2>/dev/null
        sudo pkill -f xfce4-session 2>/dev/null
        sudo pkill -f xfwm4 2>/dev/null
        sudo pkill -f xfce4-panel 2>/dev/null
        sudo pkill -f xfdesktop 2>/dev/null
        sudo pkill -f xfce4-terminal 2>/dev/null
        sudo pkill -f xfce4-* 2>/dev/null
        sudo pkill -f Xorg 2>/dev/null
		sudo pkill -f powercontrol-gui 2>/dev/null
		sudo pkill -f gedit 2>/dev/null
		sudo umount -l "$CHARD_ROOT/etc/hosts"   2>/dev/null || true
        sleep 0.05
        sudo umount -l "$CHARD_ROOT/etc/resolv.conv"   2>/dev/null || true
        sleep 0.05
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
        echo "${RESET}${GREEN}Chard safely unmounted${RESET}"
        echo
}
$CHARD_ROOT/bin/chard unmount 2>/dev/null
sudo cp /etc/resolv.conf "$CHARD_ROOT/etc/resolv.conf" 2>/dev/null
sudo rm $CHARD_ROOT/bin/Reinstall_Chard.sh 2>/dev/null
sudo mkdir -p "$CHARD_ROOT/run/udev"
sudo mkdir -p /usr/local/bin

echo "${CYAN}[*] Downloading Chard components...${RESET}"
echo ""
BASE_URL="https://raw.githubusercontent.com/shadowed1/Chard/main"

FILES=(
    "Arch/.chardrc|$CHARD_ROOT/.chardrc|0"
    "Arch/.chard.env|$CHARD_ROOT/.chard.env|0"
	"Arch/chard_repair.sh|/usr/local/bin/chard_repair|1"
    "bin/Uninstall_Chard.sh|$CHARD_ROOT/bin/Uninstall_Chard.sh|1"
    "Arch/chard.sh|$CHARD_ROOT/bin/chard|1"
    "Arch/.bashrc|$CHARD_ROOT/$CHARD_HOME/.bashrc|0"
    "bin/chard_version|$CHARD_ROOT/bin/chard_version|1"
    "LICENSE|$CHARD_ROOT/$CHARD_HOME/CHARD_LICENSE|0"
    "Arch/.rootrc|$CHARD_ROOT/.rootrc|1"
    "Arch/chariot.sh|$CHARD_ROOT/bin/chariot|1"
    "bin/chard_debug.sh|$CHARD_ROOT/bin/chard_debug|1"
    "Arch/chard_sommelier.sh|$CHARD_ROOT/bin/chard_sommelier|1"
    "bin/chard_scale.sh|$CHARD_ROOT/bin/chard_scale|1"
    "bin/wx|$CHARD_ROOT/bin/wx|1"
    "Arch/SMRT.sh|$CHARD_ROOT/bin/SMRT|1"
    "bin/chard_mount|$CHARD_ROOT/bin/chard_mount|1"
    "bin/chard_unmount|$CHARD_ROOT/bin/chard_unmount|1"
    "Arch/chardsetup.sh|$CHARD_ROOT/bin/chardsetup|1"
    "Arch/root.sh|$CHARD_ROOT/bin/root|1"
    "bin/chard_volume.sh|$CHARD_ROOT/bin/chard_volume|1"
    "bin/chardwire.sh|$CHARD_ROOT/bin/chardwire|1"
    "Arch/.chard.preload|$CHARD_ROOT/.chard.preload|1"
    "Arch/chard_ucm.sh|$CHARD_ROOT/bin/chard_ucm|1"
    "bin/chard_preload.sh|$CHARD_ROOT/bin/chard_preload|1"
	"Arch/chard_wrappers.sh|$CHARD_ROOT/bin/chard_wrappers|1"
	"bin/chard_svg.sh|$CHARD_ROOT/bin/chard_svg|1"
	"bin/chard_downgrade_bwrap_flatpak.sh|$CHARD_ROOT/bin/chard_downgrade_bwrap_flatpak|1"
	"bin/error_color.sh|$CHARD_ROOT/bin/error_color|1"
	"bin/color_reset.sh|$CHARD_ROOT/bin/color_reset|1"
	"bin/gpu_test.sh|$CHARD_ROOT/bin/gpu_test|1"
	"bin/chard_timezone_daemon.sh|$CHARD_ROOT/bin/chard_timezone_daemon|1"
	"bin/chard_sommelier_patch.sh|$CHARD_ROOT/bin/chard_sommelier_patch|1"
	"bin/chard_startup.sh|$CHARD_ROOT/bin/chard_startup|1"
	"Arch/chard_mesa.sh|$CHARD_ROOT/bin/chard_mesa|1"
	"bin/chard_mtp_mount.sh|$CHARD_ROOT/bin/chard_mtp_mount|1"
	"bin/autoclicker.c|$CHARD_ROOT/tmp/chard_startup|1"
	"bin/chard_mtp_unmount.sh|$CHARD_ROOT/bin/chard_mtp_unmount|1"
	"bin/virtm.c|$CHARD_ROOT/tmp/virtm.c|1"
	"bin/rainbow.sh|$CHARD_ROOT/bin/rainbow|1"
	"bin/chard_browser.sh|$CHARD_ROOT/bin/chard_browser|1"
	"bin/chard_sudo.sh|$CHARD_ROOT/bin/chard_sudo|1"
	"bin/charon.sh|$CHARD_ROOT/bin/charon|1"
	"bin/charon_daemon.sh|$CHARD_ROOT/bin/charon_daemon|1"
	"bin/chard_bindfs.sh|$CHARD_ROOT/bin/chard_bindfs|1"
	"bin/chard_hidraw.sh|$CHARD_ROOT/bin/chard_hidraw|1"
	"bin/chard_virtio.sh|$CHARD_ROOT/bin/chard_virtio|1"
	"bin/vulkan_for_mali.sh|$CHARD_ROOT/bin/vulkan_for_mali|1"
	"Arch/chard_gpu_sr_setup.sh|$CHARD_ROOT/bin/chard_gpu_sr_setup|1"
	"bin/chard_modetest.sh|$CHARD_ROOT/bin/chard_modetest|1"
	"bin/chard_steam_icons.py|$CHARD_ROOT/bin/chard_steam_icons|1"
	"bin/debugd_cleanup.sh|$CHARD_ROOT/bin/debugd_cleanup|1"
	
)

for entry in "${FILES[@]}"; do
    IFS='|' read -r source target executable <<< "$entry"

    sudo mkdir -p "$(dirname "$target")"

    if download_file "$BASE_URL/$source" "$target"; then
        echo "${BLUE}${BOLD}$target${RESET}"

        if [ "$executable" = "1" ]; then
            sudo chmod +x "$target"
        fi
    else
        echo "${RED}Failed: ${BOLD}$source${RESET}"
    fi
    sleep 0.2
done

    MAX_FPS=$(sudo modetest -c | awk '
    /connected/ { connected=($3=="connected") }
    /^[[:space:]]*#/ && connected {
        if ($3+0 > max) max=$3+0
    }
    END { printf "%d", max + 0.5 }
    ')

	echo
    echo "${BLUE}Detected maximum refresh rate: ${BOLD}${MAX_FPS}Hz${RESET}"

    sudo tee "$CHARD_ROOT/bin/chard_Xwayland" >/dev/null <<EOF
#!/bin/sh
exec /usr/bin/Xwayland -fakescreenfps ${MAX_FPS} "\$@"
EOF

    sudo chmod +x "$CHARD_ROOT/bin/chard_Xwayland"

for file in \
    "$CHARD_ROOT/.chardrc" \
    "$CHARD_ROOT/.chard.env" \
    "$CHARD_ROOT/$CHARD_HOME/.bashrc" \
    "$CHARD_ROOT/.rootrc" \
    "$CHARD_ROOT/bin/chariot" \
    "$CHARD_ROOT/bin/chard_debug" \
    "$CHARD_ROOT/bin/SMRT" \
    "$CHARD_ROOT/bin/chardsetup" \
    "$CHARD_ROOT/bin/chard"; do

    if [ -f "$file" ]; then
        if sudo grep -q '^# <<< CHARD_ROOT_MARKER >>>' "$file"; then
            sudo sed -i -E "/^# <<< CHARD_ROOT_MARKER >>>/,/^# <<< END_CHARD_ROOT_MARKER >>>/c\
# <<< CHARD_ROOT_MARKER >>>\n\
CHARD_ROOT=\"$CHARD_ROOT\"\n\
CHARD_HOME=\"$CHARD_HOME\"\n\
CHARD_USER=\"$CHARD_USER\"\n\
# <<< END_CHARD_ROOT_MARKER >>>" "$file"
        else
            sudo sed -i "1i # <<< CHARD_ROOT_MARKER >>>\n\
CHARD_ROOT=\"$CHARD_ROOT\"\n\
CHARD_HOME=\"$CHARD_HOME\"\n\
CHARD_USER=\"$CHARD_USER\"\n\
# <<< END_CHARD_ROOT_MARKER >>>\n" "$file"
        fi

        sudo chmod +x "$file"
    else
        echo "${RED}[!] Missing: $file ${RESET}"
    fi
done

sudo mv "$CHARD_ROOT/bin/.rootrc" "$CHARD_ROOT/.bashrc" 2>/dev/null

CHROMEOS_BASHRC="/home/chronos/user/.bashrc"
DEFAULT_BASHRC="$HOME/.bashrc"
TARGET_FILE=""
        
if [ -f "$CHROMEOS_BASHRC" ]; then
    TARGET_FILE="$CHROMEOS_BASHRC"
    CHROME_MILESTONE=$(grep '^CHROMEOS_RELEASE_CHROME_MILESTONE=' /etc/lsb-release | cut -d'=' -f2)
    echo "$CHROME_MILESTONE" | sudo tee "$CHARD_ROOT/.chard_chrome" > /dev/null
elif [ -f "$DEFAULT_BASHRC" ]; then
    TARGET_FILE="$DEFAULT_BASHRC"
fi

add_chard_marker() {
    local FILE="$1"
    sed -i '/^# <<< CHARD ENV MARKER <<</,/^# <<< END CHARD ENV MARKER <<</d' "$FILE"
    tr -d '\0' < "$FILE" > "${FILE}.clean" && mv "${FILE}.clean" "$FILE"
    if ! grep -Fxq "# <<< CHARD ENV MARKER <<<" "$FILE"; then
        {
            echo "# <<< CHARD ENV MARKER <<<"
            echo "source \"$CHARD_RC\""
            echo "# <<< END CHARD ENV MARKER <<<"
        } >> "$FILE"
		echo
        echo "${BLUE}[+] Chard sourced to $FILE"
        echo
    else
        echo "${YELLOW}[!] Chard already sourced in $FILE"
        echo
    fi
}

# Debugging
#echo $CHARD_ROOT
#echo $CHARD_RC

add_chard_marker "$TARGET_FILE"

if [ -f "/etc/init/chard.conf" ]; then
    sudo curl -fsSL "https://raw.githubusercontent.com/shadowed1/Chard/main/bin/chard.conf" -o "/etc/init/chard.conf"
    sleep 0.05
    if [ $? -ne 0 ] || [ ! -s "/etc/init/chard.conf" ]; then
        echo ""
        echo "${RED}Failed to download chard.conf${RESET}"
        echo ""
        return 1
    fi
    sudo chmod 644 /etc/init/chard.conf
    sudo initctl reload-configuration 2>/dev/null
fi

if [ -f "/etc/init/chard_baguette.conf" ]; then
    sudo curl -fsSL "https://raw.githubusercontent.com/shadowed1/Chard/main/bin/chard_baguette.conf" -o "/etc/init/chard_baguette.conf"
    sleep 0.05
    if [ $? -ne 0 ] || [ ! -s "/etc/init/chard_baguette.conf" ]; then
        echo ""
        echo "${RED}Failed to download chard_baguette.conf${RESET}"
        echo ""
        return 1
    fi
    sudo chmod 644 /etc/init/chard_baguette.conf
    sudo initctl reload-configuration 2>/dev/null
fi

sudo tee "$CHARD_ROOT/.chard_home" >/dev/null <<EOF
$CHARD_HOME
EOF

sudo tee "$CHARD_ROOT/.chard_user" >/dev/null <<EOF
$CHARD_USER
EOF

if grep -q "CHROMEOS_RELEASE" /etc/lsb-release 2>/dev/null; then
    XDG_RUNTIME_VALUE='export XDG_RUNTIME_DIR="$ROOT/run/chrome/"'
else
    XDG_RUNTIME_VALUE='export XDG_RUNTIME_DIR="$ROOT/run/user/1000/"'
fi

if [[ -z "$XDG_RUNTIME_DIR" ]]; then
    if [[ -d /run/chrome ]]; then
        XDG_RUNTIME_DIR="/run/chrome/"
    else
        XDG_RUNTIME_DIR="/run/user/1000/"
    fi
fi

echo "$XDG_RUNTIME_DIR" | sudo tee "$CHARD_ROOT/.xdg_runtime_dir" >/dev/null

sudo sed -i "/# <<< CHARD_XDG_RUNTIME_DIR >>>/,/# <<< END CHARD_XDG_RUNTIME_DIR >>>/c\
# <<< CHARD_XDG_RUNTIME_DIR >>>\n${XDG_RUNTIME_VALUE}\n# <<< END CHARD_XDG_RUNTIME_DIR >>>" \
"$CHARD_ROOT/$CHARD_HOME/.bashrc"

sudo sed -i "/# <<< CHARD_XDG_RUNTIME_DIR >>>/,/# <<< END CHARD_XDG_RUNTIME_DIR >>>/c\
# <<< CHARD_XDG_RUNTIME_DIR >>>\n${XDG_RUNTIME_VALUE}\n# <<< END CHARD_XDG_RUNTIME_DIR >>>" \
"$CHARD_ROOT/bin/chard_sommelier"

if [[ -f /etc/lsb-release ]]; then
    BOARD_NAME=$(grep '^CHROMEOS_RELEASE_BOARD=' /etc/lsb-release 2>/dev/null | cut -d= -f2)
    BOARD_NAME=${BOARD_NAME:-$(crossystem board 2>/dev/null || crossystem hwid 2>/dev/null || echo "root")}
else
    BOARD_NAME=$(hostnamectl 2>/dev/null | awk -F: '/Chassis/ {print $2}' | xargs)
    BOARD_NAME=${BOARD_NAME:-$(uname -n)}
fi

BOARD_NAME=${BOARD_NAME%%-*}

echo

sudo tee "$CHARD_ROOT/usr/.chard_prompt.sh" >/dev/null <<EOF
#!/bin/bash
BOLD='\\[\\e[1m\\]'
RED='\\[\\e[31m\\]'
YELLOW='\\[\\e[33m\\]'
GREEN='\\[\\e[32m\\]'
RESET='\\[\\e[0m\\]'
PS1="\${BOLD}\${RED}\\u\${BOLD}\${YELLOW}@\${BOLD}\${GREEN}$BOARD_NAME\${RESET} \\w # "
export PS1
EOF

sudo chmod +x "$CHARD_ROOT/usr/.chard_prompt.sh"
if ! grep -q '/usr/.chard_prompt.sh' "$CHARD_ROOT/$CHARD_HOME/.bashrc" 2>/dev/null; then
    sudo tee -a "$CHARD_ROOT/$CHARD_HOME/.bashrc" > /dev/null <<'EOF'
source /usr/.chard_prompt.sh
EOF
fi

sudo chown 1000:1000 "$CHARD_ROOT/usr/.chard_prompt.sh" 
sudo chown 1000:1000 $CHARD_ROOT/$CHARD_HOME/.bashrc

KERNEL_INDEX=$(curl -fsSL https://cdn.kernel.org/pub/linux/kernel/v6.x/ \
    | grep -o 'href="linux-[0-9]\+\.[0-9]\+\.[0-9]\+\.tar\.xz"' \
    | sed 's/href="linux-\(.*\)\.tar\.xz"/\1/' )
KERNEL_VER=$(echo "$KERNEL_INDEX" | sort -V | tail -n2 | head -n1)
KERNEL_TAR="linux-$KERNEL_VER.tar.xz"
KERNEL_URL="https://cdn.kernel.org/pub/linux/kernel/v6.x/$KERNEL_TAR"
KERNEL_BUILD="$BUILD_DIR/linux-$KERNEL_VER"
echo "$KERNEL_VER" | sudo tee $CHARD_ROOT/.chard_kernel >/dev/null

if [ -f "/home/chronos/user/.bashrc" ]; then
        CHROMEOS_BASHRC="/home/chronos/user/.bashrc"
        BASHRC_PATH="$CHROMEOS_BASHRC"
        IS_CHROMEOS=1
else
    DEFAULT_BASHRC="$HOME/.bashrc"
    BASHRC_PATH="$DEFAULT_BASHRC"
    IS_CHROMEOS=0
fi

if [ "$IS_CHROMEOS" -eq 1 ]; then
    ARCH="$(uname -m)"
    if [ "$ARCH" = "aarch64" ] || [ "$ARCH" = "arm64" ]; then
        sudo curl -fsSL "https://raw.githubusercontent.com/shadowed1/Chard/main/bin/bindfs_ARM64" \
            -o "/usr/local/bin/chard_bindfs" 2>/dev/null
        sudo chmod +x /usr/local/bin/chard_bindfs 2>/dev/null
    else
        sudo curl -fsSL "https://raw.githubusercontent.com/shadowed1/Chard/main/bin/bindfs_x86_64" \
            -o "/usr/local/bin/chard_bindfs" 2>/dev/null
        sudo chmod +x /usr/local/bin/chard_bindfs 2>/dev/null
    fi
fi

if [ "$IS_CHROMEOS" -eq 1 ]; then
    sudo tee "$CHARD_ROOT/etc/asound.conf" 2>/dev/null << 'EOF'
pcm.!default {
        type cras
}
ctl.!default {
        type cras
}
EOF

ARCH="$(uname -m)"

if [[ -f "/home/chronos/user/.bashrc" ]] && [[ "$ARCH" == "aarch64" || "$ARCH" == "arm64" ]]; then
    sudo mkdir -p "$CHARD_ROOT/opt/libmali/" 2>/dev/null
    MALI_LIB=$(sudo find /usr/lib64 -name 'libmali.so.0.*' -type f 2>/dev/null | head -n 1)
    if [ -n "$MALI_LIB" ]; then
        echo
        echo "${GREEN}Found Mali library: $MALI_LIB ${RESET}"
        echo
        sudo cp -a "$MALI_LIB" "$CHARD_ROOT/opt/libmali/"
    else
        echo
        echo "${RED}libmali.so.0.* not found ${RESET}"
        echo
    fi
else
    echo
    echo "${BLUE}Not ChromeOS or unsupported architecture, skipping ${BOLD}chard_virtio ${RESET}"
    echo
fi

sudo mkdir -p $CHARD_ROOT/$CHARD_HOME/external 2>/dev/null
sudo mkdir -p $CHARD_ROOT/$CHARD_HOME/mtp_devices 2>/dev/null
sudo chown -R chronos:chronos-access $CHARD_ROOT/$CHARD_HOME/external 2>/dev/null
sudo chown -R chronos:chronos-access $CHARD_ROOT/$CHARD_HOME/mtp_devices 2>/dev/null
sudo mkdir -p "$CHARD_ROOT/opt/usr/bin"
sudo mkdir -p "$CHARD_ROOT/opt/usr/lib64"
sudo mkdir -p "$CHARD_ROOT/opt/lib64"
sudo mkdir -p "$CHARD_ROOT/opt/lib"
sudo mkdir -p "$CHARD_ROOT/opt/usr/lib"

else
sudo tee "$CHARD_ROOT/etc/asound.conf" 2>/dev/null << 'EOF'
pcm.!default {
        type pipewire
}
ctl.!default {
        type pipewire
}
EOF
fi
echo
sudo tee "$CHARD_ROOT/etc/pulse/default.pa.d/10-cras.pa" > /dev/null << 'EOF'
load-module module-alsa-sink device=default sink_name=cras_sink control=none
load-module module-softvol-sink sink_name=linear_sink master=cras_sink
set-default-sink linear_sink
load-module module-alsa-source device=default source_name=cras-source control=none
set-default-source cras-source
load-module module-suspend-on-idle
EOF

sudo tee "$CHARD_ROOT/etc/pulse/default.pa.d/99-disable-hw.pa" > /dev/null << 'EOF'
unload-module module-udev-detect
unload-module module-alsa-card
EOF

sudo sed -i '/^load-module module-udev-detect/s/^/#/' "$CHARD_ROOT/etc/pulse/default.pa"

sudo cp $CHARD_ROOT/etc/pulse/daemon.conf $CHARD_ROOT/etc/pulse/daemon.conf.bak.$(date +%s) 2>/dev/null

# New patch thanks to LolWRLDD
sudo sed -i \
    -e 's/^[[:space:]#]*avoid-resampling[[:space:]]*=.*/avoid-resampling = true/' \
    -e 's/^[[:space:]#]*flat-volumes[[:space:]]*=.*/flat-volumes = no/' \
    -e 's/^[[:space:]#]*default-fragments[[:space:]]*=.*/default-fragments = 2/' \
    -e 's/^[[:space:]#]*default-fragment-size-msec[[:space:]]*=.*/default-fragment-size-msec = 10/' \
    -e 's/^[[:space:]#]*resample-method[[:space:]]*=.*/resample-method = trivial/' \
    -e 's/^[[:space:]#]*enable-deferred-volume[[:space:]]*=.*/enable-deferred-volume = no/' \
    $CHARD_ROOT/etc/pulse/daemon.conf

for setting in \
    'avoid-resampling = true' \
    'flat-volumes = no' \
    'default-fragments = 2' \
    'default-fragment-size-msec = 10' \
    'resample-method = trivial' \
    'enable-deferred-volume = no'
do
    key=${setting%% =*}
    if ! grep -Eq "^[[:space:]]*${key}[[:space:]]*=" $CHARD_ROOT/etc/pulse/daemon.conf; then
        printf '%s\n' "$setting" | sudo tee -a $CHARD_ROOT/etc/pulse/daemon.conf >/dev/null
    fi
done


sudo cp $CHARD_ROOT/$CHARD_HOME/.config/pulse/default.pa $CHARD_ROOT/$CHARD_HOME/.config/pulse/default.pa.bak.$(date +%s) 2>/dev/null
grep -qxF ".include /etc/pulse/default.pa" "$CHARD_ROOT/$CHARD_HOME/.config/pulse/default.pa" 2>/dev/null || \
( sed '/^\.fail$/a\.include /etc/pulse/default.pa' "$CHARD_ROOT/$CHARD_HOME/.config/pulse/default.pa" 2>/dev/null > "$CHARD_ROOT/$CHARD_HOME/.config/pulse/default.pa.tmp" && \
mv "$CHARD_ROOT/$CHARD_HOME/.config/pulse/default.pa.tmp" "$CHARD_ROOT/$CHARD_HOME/.config/pulse/default.pa" )
sudo mkdir -p $CHARD_ROOT/media

sudo tee $CHARD_ROOT/usr/local/bubblepatch/bin/uname >/dev/null <<'EOF'
#!/bin/bash

if [ -f /.chard_kernel ]; then
    FAKE_KERNEL=$(cat /.chard_kernel)
else
    FAKE_KERNEL=$(ls -1 /usr/src/ 2>/dev/null | grep '^linux-[0-9]' | sed 's/^linux-//' | sort -V | tail -n1)
fi

if [ -z "$FAKE_KERNEL" ]; then
    exec /bin/uname "$@"
fi

case "$1" in
    -r|--kernel-release)
        echo "$FAKE_KERNEL"
        ;;
    -a|--all)
        REAL_OUTPUT=$(/bin/uname -a)
        REAL_KERNEL=$(/bin/uname -r)
        echo "$REAL_OUTPUT" | sed "s/$REAL_KERNEL/$FAKE_KERNEL/"
        ;;
    -v|--kernel-version)
        echo "#1 SMP PREEMPT_DYNAMIC $(date +'%a %b %d %H:%M:%S UTC %Y')"
        ;;
    *)
        /bin/uname "$@"
        ;;
esac
EOF
				
				sudo chmod +x $CHARD_ROOT/usr/local/bubblepatch/bin/uname 2>/dev/null
				sudo cp /usr/share/vulkan/icd.d/asahi_icd.aarch64.json  $CHARD_ROOT/usr/share/vulkan/icd.d/ 2>/dev/null
				sudo cp /usr/lib64/libvulkan_asahi.so $CHARD_ROOT/usr/lib64/libvulkan_asahi.so 2>/dev/null


                CHROMEOS_BASHRC="/home/chronos/user/.bashrc"
                if [ -f "$CHROMEOS_BASHRC" ]; then
                    CHROME_MILESTONE=$(grep '^CHROMEOS_RELEASE_CHROME_MILESTONE=' /etc/lsb-release | cut -d'=' -f2)
                    echo "$CHROME_MILESTONE" | sudo tee "$CHARD_ROOT/.chard_chrome" > /dev/null
                    #sudo ln -sf /usr/local/chard/usr/bin/xkbcomp /usr/bin/xkbcomp 2>/dev/null
                fi
                # Remove .chard.preload
                # sudo rm $CHARD_ROOT/.chard.preload 2>/dev/null
                
				if [ -x "/usr/local/bin/powercontrol" ] && \
				   [ -d "/home/chronos/user/MyFiles/Downloads/ChromeOS_PowerControl_Config" ]; then
				    sudo -E curl -fsSL "https://raw.githubusercontent.com/shadowed1/ChromeOS_PowerControl/main/gui.py" -o "$CHARD_ROOT/bin/powercontrol-gui" 2>/dev/null
				    sudo chmod +x "$CHARD_ROOT/bin/powercontrol-gui" 2>/dev/null
				fi

                CHRONOS_RC="$CHARD_ROOT/$CHARD_HOME/.${CHARD_USER}rc"

                if [[ ! -f "$CHRONOS_RC" ]]; then
                    sudo tee "$CHRONOS_RC" >/dev/null <<'EOF'
# /etc/skel/.bashrc
#
# This file is sourced by all *interactive* bash shells on startup,
# including some apparently interactive shells such as scp and rcp
# that can't tolerate any output.  So make sure this doesn't display
# anything or bad things will happen !

# Test for an interactive shell.  There is no need to set anything
# past this point for scp and rcp, and it's important to refrain from
# outputting anything in those cases.
if [[ $- != *i* ]] ; then
        # Shell is non-interactive.  Be done now!
        return
fi

# Put your fun stuff here.f
EOF
                    sudo chown "$CHARD_USER:$CHARD_USER" "$CHRONOS_RC"
                    echo "${GREEN}Created $CHRONOS_RC - Add your .bashrc entries here! ${RESET}"
                else
                    echo "${CYAN}Skipping $CHRONOS_RC - Already exists."
                fi
                sudo rm -rf $CHARD_ROOT/$CHARD_HOME/.cache/bazel/ 2>/dev/null
                if [ -f "$CHROMEOS_BASHRC" ]; then
                    selected_locale=$(grep -ri "Selected '" "/home/chronos/user/log" 2>/dev/null | sed "s/.*Selected '\([^']*\)'.*/\1/" | tail -1)

                    if [[ -n "$selected_locale" ]]; then
                        echo "${YELLOW}Detected language: ${BOLD}$selected_locale ${RESET}"
                        echo "$selected_locale" | sudo tee "$CHARD_ROOT/.chard_language" > /dev/null
						sudo curl -fsSL "https://raw.githubusercontent.com/shadowed1/Chard/main/Arch/locale.gen"            -o "$CHARD_ROOT/etc/locale.gen" 2>/dev/null
						chmod 644 "$CHARD_ROOT/etc/locale.gen" 2>/dev/null
						locale_raw=$(cat "$CHARD_ROOT/.chard_language")
						locale_code=$(echo "$locale_raw" | sed 's/-/_/').UTF-8
						sudo sed -i "s/^#\s*\(${locale_code}[[:space:]]\+UTF-8\)/\1/" "$CHARD_ROOT/etc/locale.gen"
                    else
                        echo "${RED}Could not determine language from /home/chronos/user/log ${RESET}"
                    fi
                fi
     			sudo chown root:root "$CHARD_ROOT/opt/Heroic/chrome-sandbox" 2>/dev/null
				sudo chmod 4755 "$CHARD_ROOT/opt/Heroic/chrome-sandbox" 2>/dev/null
				sudo mv "$CHARD_ROOT/usr/bin/reboot" "$CHARD_ROOT/$CHARD_HOME/.reboot.bak" 2>/dev/null
                echo "$CHARD_ROOT" | sudo tee "$CHARD_ROOT/.install_path" >/dev/null
				echo "$CHARD_ROOT" | sudo tee "/usr/local/.chard_install_path" >/dev/null
				sudo rm -rf "$CHARD_ROOT/$CHARD_HOME/.cache/yay/*" 2>/dev/null
				# Enable the Pacman reference!
				sudo grep -q '^ILoveCandy$' "$CHARD_ROOT/etc/pacman.conf" || \
				sudo sed -i '/^# Misc options$/a ILoveCandy' "$CHARD_ROOT/etc/pacman.conf"
				sudo chown 1000:1000 "$CHARD_ROOT/$CHARD_HOME/.local/share/recently-used.xbel" 2>/dev/null

if [ "$GPU_TYPE" = "asahi" ]; then
	sudo mkdir -p "$CHARD_ROOT/usr/lib64"
	sudo cp "/usr/lib64/libvulkan_asahi.so" "$CHARD_ROOT/usr/lib64" 2>/dev/null
	sudo mkdir -p "$CHARD_ROOT/usr/share/vulkan/icd.d" 2>/dev/null
	sudo cp "/usr/share/vulkan/icd.d/asahi_icd.aarch64.json" "$CHARD_ROOT/usr/share/vulkan/icd.d" 2>/dev/null
fi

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
		        sudo nsenter -t 1 -m -- env -u LD_LIBRARY_PATH virgl_test_server --use-gles --use-egl-surfaceless --venus --multi-clients --socket-path=/run/chrome/virgl_test_server >/dev/null 2>&1 &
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
				                [ -f \"\$HOME/.bashrc\" ] && source \"\$HOME/.bashrc\" 2>/dev/null
				                [ -f \"\$HOME/.smrt_env.sh\" ] && source \"\$HOME/.smrt_env.sh\"
				                cd ~/
								sudo pacman -S --noconfirm ostree 2>/dev/null
								sudo pacman -S --noconfirm nautilus 2>/dev/null
								sudo pacman -S --noconfirm glycin 2>/dev/null
								sudo pacman -S --noconfirm appstream 2>/dev/null
    							xdg-mime default org.gnome.Nautilus.desktop inode/directory 2>/dev/null
    							xdg-mime default org.gnome.Nautilus.desktop application/x-gnome-saved-search 2>/dev/null
				                /bin/chard_downgrade_bwrap_flatpak 2>/dev/null
								/bin/chard_bindfs 2>/dev/null
								/bin/vulkan_for_mali 2>/dev/null
								sudo groupmod -g 27 video
								sudo groupmod -g 403 hidraw
								sudo groupmod -g 222 input
								#/bin/chard_svg 2>/dev/null
				                "
				            /bin/error_color
				            setfacl -Rb /run/chrome/pulse 2>/dev/null
				            setfacl -Rb /run/chrome 2>/dev/null
				            killall -9 pipewire 2>/dev/null
				            killall -9 pipewire-pulse 2>/dev/null
				            killall -9 pulseaudio 2>/dev/null
				            killall -9 chardwire 2>/dev/null
							killall -9 powercontrol-gui 2>/dev/null
				            #sudo chown -R root:audio /dev/snd 2>/dev/null
				            #sudo chown -R root:root /dev/snd/by-path 2>/dev/null
				            sudo chown -R root:root /run/chrome/dconf 2>/dev/null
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
				        sudo $CHARD_ROOT/bin/killall -9 chard_volume 2>/dev/null
				        chard_unmount 2>/dev/null
						chard_mtp_unmount 2>/dev/null
				        sudo rm -f /run/chrome/pulse/native 2>/dev/null
				        sudo rm -f /run/chrome/pulse/* 2>/dev/null
				        sudo mkdir -p /run/chrome/pulse 2>/dev/null
				        sudo chown chronos:chronos /run/chrome/pulse 2>/dev/null
				        sudo chmod 770 /run/chrome/pulse 2>/dev/null
				        sudo $CHARD_ROOT/bin/killall -9 cras_test_client 2>/dev/null
				        #killall -9 pipewire 2>/dev/null
				        #killall -9 pipewire-pulse 2>/dev/null
				        #killall -9 pulseaudio 2>/dev/null
				        #killall -9 steam 2>/dev/null
						#killall -9 powercontrol-gui 2>/dev/null
						#killall -9 gedit 2>/dev/null
						sudo $CHARD_ROOT/bin/killall -9 chard_launch_daemon 2>/dev/null
						#killall -9 xfce4-terminal 2>/dev/null
						sudo $CHARD_ROOT/bin/killall -9 chardwire 2>/dev/null
						sudo $CHARD_ROOT/bin/killall -9 chard_timezone_daemon 2>/dev/null
						$CHARD_ROOT/bin/chard_shortcut_daemon stop 2>/dev/null
				        sudo pkill -f xfce4-session 2>/dev/null
				        sudo pkill -f xfwm4 2>/dev/null
				        sudo pkill -f xfce4-panel 2>/dev/null
				        sudo pkill -f xfdesktop 2>/dev/null
				        sudo pkill -f xfce4-terminal 2>/dev/null
				        sudo pkill -f xfce4-* 2>/dev/null
				        sudo pkill -f Xorg 2>/dev/null
						sudo pkill -f powercontrol-gui 2>/dev/null
						sudo pkill -f gedit 2>/dev/null
						sudo pkill -f chard_timezone_daemon 2>/dev/null
						if [ -s "$VERSION_FILE" ]; then
						    CHROMEOS_VERSION="$(cat "$VERSION_FILE" 2>/dev/null)"
						    if [ "$CHROMEOS_VERSION" -le 103 ]; then
								sudo umount -l "$CHARD_ROOT/dev/"    2>/dev/null || true
								sudo umount -l "$CHARD_ROOT/proc/"    2>/dev/null || true
						    fi
						fi
				        $CHARD_ROOT/bin/color_reset
						if [ -s "$VERSION_FILE" ]; then
						    CHROMEOS_VERSION="$(cat "$VERSION_FILE")"
						
						    if [ "$CHROMEOS_VERSION" -lt 106 ]; then
						        sudo chown root:video /dev/dri/card0
						        sudo chown root:video /dev/dri/renderD128
						    fi
						fi
						
				sleep 0.2
				
				if [ -f "/home/chronos/user/.bashrc" ]; then
                    sudo mountpoint -q "$CHARD_ROOT/run/chrome" || sudo mount --bind /run/chrome "$CHARD_ROOT/run/chrome" 2>/dev/null
                    sudo mountpoint -q "$CHARD_ROOT/$CHARD_HOME/user/MyFiles/Downloads" || sudo mount --bind "/home/chronos/user/MyFiles/Downloads" "$CHARD_ROOT/$CHARD_HOME/user/MyFiles/Downloads" 2>/dev/null
                    sudo mount -o remount,rw,bind "$CHARD_ROOT/$CHARD_HOME/user/MyFiles/Downloads"
                
                else
                    sudo mountpoint -q "$CHARD_ROOT/run/user/1000" || sudo mount --bind /run/user/1000 "$CHARD_ROOT/run/user/1000" 2>/dev/null
                fi

				VERSION_FILE="$CHARD_ROOT/.chard_chrome"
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
                        source \$HOME/.bashrc 2>/dev/null
                        #sudo chown -R 1000:1000 \$HOME 2>/dev/null
                        cd \$HOME
						sudo rm -f /var/lib/pacman/db.lck 2>/dev/null
                        sudo rm /etc/pipewire/pipewire.conf.d/crostini-audio.conf 2>/dev/null
                        sudo mv /usr/share/libalpm/hooks/90-packagekit-refresh.hook /usr/share/libalpm/hooks/90-packagekit-refresh.hook.disabled 2>/dev/null
                        gpg --batch --pinentry-mode loopback --passphrase '' --quick-gen-key \"dummy-kde-wallet\" default default never 2>/dev/null
                        sudo flatpak remote-delete flathub -y 2>/dev/null
                        sudo -E pacman -Sy
                        echo
                        sudo -E pacman -Fy
                        echo
                        #flatpak --user update --appstream
                        sudo -E gcc /tmp/virtm.c -o /bin/virtm -lm 2>/dev/null
                        sudo chmod +x /bin/virtm 2>/dev/null
                        sudo -E gcc /tmp/autoclicker.c -o /bin/autoclicker 2>/dev/null
                        sudo chmod +x /bin/autoclicker 2>/dev/null
                        sudo rm /tmp/virtm.c 2>/dev/null
                        sudo rm /tmp/autoclicker.c 2>/dev/null
						sudo /bin/chard_wrappers 2>/dev/null
						unalias xfce4-about 2>/dev/null
						unalias xfce4-accessibility-settings 2>/dev/null
						unalias xfce4-appearance-settings 2>/dev/null
						unalias xfce4-appfinder 2>/dev/null
						unalias xfce4-color-settings 2>/dev/null
						unalias xfce4-display-settings 2>/dev/null
						unalias xfce4-find-cursor 2>/dev/null
						unalias xfce4-keyboard-settings 2>/dev/null
						unalias xfce4-kiosk-query 2>/dev/null
						unalias xfce4-mime-helper 2>/dev/null
						unalias xfce4-mime-settings 2>/dev/null
						unalias xfce4-mouse-settings 2>/dev/null
						unalias xfce4-panel 2>/dev/null
						unalias xfce4-popup-applicationsmenu 2>/dev/null
						unalias xfce4-session-logout 2>/dev/null
						unalias xfce4-session-settings 2>/dev/null
						unalias xfce4-settings-editor 2>/dev/null
						unalias xfce4-settings-manager 2>/dev/null
						unalias xfce4-taskmanager 2>/dev/null
						unalias xfce4-terminal 2>/dev/null
						unalias powercontrol-gui 2>/dev/null
						chard_virtio 2>/dev/null
						chard_svg 2>/dev/null
						sudo pacman -S --noconfirm libva-utils 2>/dev/null
						chard_browser 2>/dev/null
                    "
  
                    killall -9 pipewire 2>/dev/null
                    killall -9 pulseaudio 2>/dev/null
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
                
                $CHARD_ROOT/bin/chard_unmount 2>/dev/null
				$CHARD_ROOT/bin/chard_shortcut 2>/dev/null
                sudo rm -f /run/chrome/pipewire-0.lock /run/chrome/pipewire-0-manager.lock 2>/dev/null
                sudo rm -f /run/chrome/pulse/native /run/chrome/pulse/* 2>/dev/null
				sudo cp $CHARD_ROOT/usr/bin/bindfs /usr/local/bin/chard_bindfs 2>/dev/null
				sudo chmod +x /usr/local/bin/chard_bindfs 2>/dev/null
				sudo /usr/local/bin/nosleep stop >/dev/null 2>&1
                echo "${MAGENTA}${BOLD}[*] Quick Reinstall complete.${RESET}"
                echo
                
                source $CHARD_ROOT/.chardrc
                ;;
            2)
                echo "${RESET}${YELLOW}[*] Performing full reinstall..."
				sudo rm /usr/local/Chard_Installer.sh 2>/dev/null
                bash <(curl -s "https://raw.githubusercontent.com/shadowed1/Chard/main/bin/chard_download?$(date +%s)")
                ;;
			3)	
				echo
				bash <(curl -s "https://raw.githubusercontent.com/shadowed1/Chard/main/bin/chard_startup.sh")
				;;
			r|R)
				echo
				bash <(curl -s "https://raw.githubusercontent.com/shadowed1/Chard/main/Arch/chard_repair.sh")
			    ;;
            q|Q|*)
                echo "${RESET}${RED}[*] Reinstall cancelled. Exiting.${RESET}"
				sleep 3
				exit 0
                ;;
         esac

