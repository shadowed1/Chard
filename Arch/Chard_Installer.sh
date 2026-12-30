#!/bin/bash

RED=$'\033[31m'
GREEN=$'\033[32m'
YELLOW=$'\033[33m'
BLUE=$'\033[34m'
MAGENTA=$'\033[35m'
CYAN=$'\033[36m'
BOLD=$'\033[1m'
RESET=$'\033[0m'

START_TIME=$(date +%s)
MAX_RETRIES=10
RETRY_DELAY=30

cancel_chroot() {
    echo "${RED}Cancelled${RESET}"
	sleep 1
    exit 1
}

trap cancel_chroot INT TERM

if grep -q '^PRETTY_NAME="Debian' /etc/os-release && [ -d /opt/google/cros-containers ]; then
	echo ""
    echo "${RED}${BOLD}Chard cannot be installed inside Crostini. Please use Crosh instead! ${RESET}"
	echo "${YELLOW}To install Chard, please enable Developer mode, and install it via crosh (ctrl-alt-t) in ChromeOS. ${RESET}"
	sleep 5
    exit 0
fi

echo "${RESET}${GREEN}"
echo
echo
echo
echo
echo
echo
echo "                                                             AA"
echo "                                                            A${RESET}${RED}::${RESET}${GREEN}A"
echo "        CCCCCCCCCCCCCHHHHHHHHH     HHHHHHHHH               A${RESET}${RED}::::${RESET}${GREEN}A               RRRRRRRRRRRRRRRRR   DDDDDDDDDDDDD" 
echo "     CCC${RESET}${YELLOW}::::::::::::${RESET}${GREEN}CH${RESET}${YELLOW}:::::::${RESET}${GREEN}H     H${RESET}${YELLOW}:::::::${RESET}${GREEN}H              A${RESET}${RED}::::::${RESET}${GREEN}A              R${RESET}${YELLOW}::::::::::::::::${RESET}${GREEN}R  D${RESET}${YELLOW}::::::::::::${RESET}${GREEN}DDD"  
echo "   CC${RESET}${YELLOW}:::::::::::::::${RESET}${GREEN}CH${RESET}${YELLOW}:::::::${RESET}${GREEN}H     H${RESET}${YELLOW}:::::::${RESET}${GREEN}H             A${RESET}${RED}::::::::${RESET}${GREEN}A             R${RESET}${YELLOW}::::::${RESET}${GREEN}RRRRRR${RESET}${YELLOW}:::::${RESET}${GREEN}R D${RESET}${YELLOW}:::::::::::::::${RESET}${GREEN}DD"  
echo "  C${RESET}${YELLOW}:::::${RESET}${GREEN}CCCCCCCC${RESET}${YELLOW}::::${RESET}${GREEN}CHH${RESET}${YELLOW}::::::${RESET}${GREEN}H     H${RESET}${YELLOW}::::::${RESET}${GREEN}HH            A${RESET}${RED}::::::::::${RESET}${GREEN}A            RR${RESET}${YELLOW}:::::${RESET}${GREEN}R     R${RESET}${YELLOW}:::::${RESET}${GREEN}RDDD${RESET}${YELLOW}:::::${RESET}${GREEN}DDDDD${RESET}${YELLOW}:::::${RESET}${GREEN}D"  
echo " C${RESET}${YELLOW}:::::${RESET}${GREEN}C       CCCCCC  H${RESET}${YELLOW}:::::${RESET}${GREEN}H     H${RESET}${YELLOW}:::::${RESET}${GREEN}H             A${RESET}${RED}::::::::::::${RESET}${GREEN}A             R${RESET}${YELLOW}::::${RESET}${GREEN}R     R${RESET}${YELLOW}:::::${RESET}${GREEN}R  D${RESET}${YELLOW}:::::${RESET}${GREEN}D     D${RESET}${YELLOW}:::::${RESET}${GREEN}D"  
echo "C${RESET}${YELLOW}:::::${RESET}${GREEN}C                H${RESET}${YELLOW}:::::${RESET}${GREEN}H     H${RESET}${YELLOW}:::::${RESET}${GREEN}H            A${RESET}${RED}::::::::::::::${RESET}${GREEN}A            R${RESET}${YELLOW}::::${RESET}${GREEN}R     R${RESET}${YELLOW}:::::${RESET}${GREEN}R  D${RESET}${YELLOW}:::::${RESET}${GREEN}D     D${RESET}${YELLOW}:::::${RESET}${GREEN}D"
echo "C${RESET}${YELLOW}:::::${RESET}${GREEN}C                H${RESET}${YELLOW}::::::${RESET}${GREEN}HHHHH${RESET}${YELLOW}::::::${RESET}${GREEN}H           A${RESET}${RED}::            ::${RESET}${GREEN}A           R${RESET}${YELLOW}::::${RESET}${GREEN}RRRRRR${RESET}${YELLOW}:::::${RESET}${GREEN}R   D${RESET}${YELLOW}:::::${RESET}${GREEN}D     D${RESET}${YELLOW}:::::${RESET}${GREEN}D"  
echo "C${RESET}${YELLOW}:::::${RESET}${GREEN}C                H${RESET}${YELLOW}:::::::::::::::::${RESET}${GREEN}H          A${RESET}${RED}:::            :::${RESET}${GREEN}A          R${RESET}${YELLOW}:::::::::::::${RESET}${GREEN}RR    D${RESET}${YELLOW}:::::${RESET}${GREEN}D     D${RESET}${YELLOW}:::::${RESET}${GREEN}D"
echo "C${RESET}${YELLOW}:::::${RESET}${GREEN}C                H${RESET}${YELLOW}:::::::::::::::::${RESET}${GREEN}H         A${RESET}${RED}::::            ::::${RESET}${GREEN}A         R${RESET}${YELLOW}::::${RESET}${GREEN}RRRRRR${RESET}${YELLOW}:::::${RESET}${GREEN}R   D${RESET}${YELLOW}:::::${RESET}${GREEN}D     D${RESET}${YELLOW}:::::${RESET}${GREEN}D"    
echo "C${RESET}${YELLOW}:::::${RESET}${GREEN}C                H${RESET}${YELLOW}::::::${RESET}${GREEN}HHHHH${RESET}${YELLOW}::::::${RESET}${GREEN}H        A${RESET}${RED}:::::            :::::${RESET}${GREEN}A        R${RESET}${YELLOW}::::${RESET}${GREEN}R     R${RESET}${YELLOW}:::::${RESET}${GREEN}R  D${RESET}${YELLOW}:::::${RESET}${GREEN}D     D${RESET}${YELLOW}:::::${RESET}${GREEN}D"    
echo "C${RESET}${YELLOW}:::::${RESET}${GREEN}C                H${RESET}${YELLOW}:::::${RESET}${GREEN}H     H${RESET}${YELLOW}:::::${RESET}${GREEN}H       A${RESET}${RED}::::::            ::::::${RESET}${GREEN}A       R${RESET}${YELLOW}::::${RESET}${GREEN}R     R${RESET}${YELLOW}:::::${RESET}${GREEN}R  D${RESET}${YELLOW}:::::${RESET}${GREEN}D     D${RESET}${YELLOW}:::::${RESET}${GREEN}D"   
echo " C${RESET}${YELLOW}:::::${RESET}${GREEN}C       CCCCCC  H${RESET}${YELLOW}:::::${RESET}${GREEN}H     H${RESET}${YELLOW}:::::${RESET}${GREEN}H      A${RESET}${RED}:::::                :::::${RESET}${GREEN}A      R${RESET}${YELLOW}::::${RESET}${GREEN}R     R${RESET}${YELLOW}:::::${RESET}${GREEN}R  D${RESET}${YELLOW}:::::${RESET}${GREEN}D     D${RESET}${YELLOW}:::::${RESET}${GREEN}D"  
echo "  C${RESET}${YELLOW}:::::${RESET}${GREEN}CCCCCCCC${RESET}${YELLOW}::::${RESET}${GREEN}CHH${RESET}${YELLOW}::::::${RESET}${GREEN}H     H${RESET}${YELLOW}::::::${RESET}${GREEN}HH   A${RESET}${RED}:::::::::          :::::::::${RESET}${GREEN}A   RR${RESET}${YELLOW}:::::${RESET}${GREEN}R     R${RESET}${YELLOW}:::::${RESET}${GREEN}RDDD${RESET}${YELLOW}:::::${RESET}${GREEN}DDDDD${RESET}${YELLOW}:::::${RESET}${GREEN}D" 
echo "   CC${RESET}${YELLOW}:::::::::::::::${RESET}${GREEN}CH${RESET}${YELLOW}:::::::${RESET}${GREEN}H     H${RESET}${YELLOW}:::::::${RESET}${GREEN}H  A${RESET}${RED}:::::::::            :::::::::${RESET}${GREEN}A  R${RESET}${YELLOW}::::::${RESET}${GREEN}R     R${RESET}${YELLOW}:::::${RESET}${GREEN}RD${RESET}${YELLOW}:::::::::::::::${RESET}${GREEN}DD"  
echo "     CCC${RESET}${YELLOW}::::::::::::${RESET}${GREEN}CH${RESET}${YELLOW}:::::::${RESET}${GREEN}H     H${RESET}${YELLOW}:::::::${RESET}${GREEN}H A${RESET}${RED}::::::::                ::::::::${RESET}${GREEN}A R${RESET}${YELLOW}::::::${RESET}${GREEN}R     R${RESET}${YELLOW}:::::${RESET}${GREEN}RD${RESET}${YELLOW}::::::::::::${RESET}${GREEN}DDD"  
echo "        CCCCCCCCCCCCCHHHHHHHHH     HHHHHHHHHA${BOLD}======                      ======${RESET}${GREEN}ARRRRRRRR     RRRRRRRDDDDDDDDDDDDD"   
echo "                                           ${BOLD}A====                            ====A"
echo "                                          A====                              ====A"
echo "${RESET}"
echo               
echo "${RESET}"
echo ""
echo "${RED}- Chard Arch can take ${BOLD}20 to 240 minutes${RESET}${RED} depending on your CPU and storage speed. Requires ~11 GB of space. Supports ${BOLD}x86_64${RESET}${RED} and ${BOLD}ARM64${RESET}${RED}! ${RESET}"
echo "${RED}- Chard install location can be customized and will not affect ChromeOS system commands. Please be logged in as ${BOLD}chronos${RESET}${RED} if using VT-2${RESET}"
echo
echo "${YELLOW}- It is ${BOLD}semi-sandboxed within itself${RESET}${YELLOW}, but can rely on Host libraries.${RESET}"
echo "${YELLOW}- Chard has ${BOLD}not${RESET}${YELLOW} been tested with Brunch Toolchain or Chromebrew - this project uses a standalone implementation. It does ${BOLD}NOT${RESET}${YELLOW} require dev_install.${RESET}"
echo
echo "${GREEN}- Does not require altering current state of /usr/local/ during Install and Uninstall.${RESET}"
echo "${GREEN}- Chard is currently in development. ${BOLD}Bugs will exist${RESET}${GREEN}, so please have a ${BOLD}USB backup${RESET}${GREEN} in case of serious mistakes.${RESET}"
echo
echo "${CYAN}${BOLD}- Chard README: ${RESET}"
echo "${BLUE}- https://github.com/shadowed1/Chard/blob/main/README.md ${RESET}"
echo "${MAGENTA}${BOLD}"
echo "Please disable sleep during the install - Requires Developer Mode for ChromeOS users."
echo "${RESET}"
echo "${YELLOW}${BOLD}"
echo "If using crew-sudo please uninstall it and use Sudocrosh instead."
echo "${RESET}"


format_time() {
    local total_seconds=$1
    local hours=$((total_seconds / 3600))
    local minutes=$(((total_seconds % 3600) / 60))
    local seconds=$((total_seconds % 60))
    
    if [ $hours -gt 0 ]; then
        printf "%dh %dm %ds" $hours $minutes $seconds
    elif [ $minutes -gt 0 ]; then
        printf "%dm %ds" $minutes $seconds
    else
        printf "%ds" $seconds
    fi
}

show_progress() {
    local current_time=$(date +%s)
    local elapsed=$((current_time - START_TIME))
    local formatted_time=$(format_time $elapsed)
    echo "${CYAN}Setup Runtime (including Chariot): $formatted_time ${RESET} $1"
}

read -rp "${GREEN}${BOLD}Install Chard?${RESET} (Y/n):" response
response=${response:-Y}
case "$response" in
    y|Y|yes|YES|Yes)
        echo
        echo
        ;;
    *)
        echo -e "${RED}[EXIT]${RESET}"
		sleep 2
        exit 1
        ;;
esac

DEFAULT_CHARD_ROOT="/usr/local/chard"

if [ -n "$CHARD_ROOT" ] && [ -f "$CHARD_ROOT/.install_path" ]; then
    CHARD_ROOT=$(sudo cat "$CHARD_ROOT/.install_path")
    echo -e "${CYAN}Found existing Install Path: ${BOLD}$CHARD_ROOT${RESET}"
elif [ -f "$DEFAULT_CHARD_ROOT/.install_path" ]; then
    CHARD_ROOT=$(sudo cat "$DEFAULT_CHARD_ROOT/.install_path")
    echo -e "${CYAN}Found existing Install Path: ${BOLD}$CHARD_ROOT${RESET}"
else
    CHARD_ROOT="$DEFAULT_CHARD_ROOT"
fi

# Early USB support
ARCH="$(uname -m)"
if [ "$ARCH" = "aarch64" ] || [ "$ARCH" = "arm64" ]; then
	sudo mkdir -p /usr/local/bin 2>/dev/null
    sudo curl -fsSL "https://raw.githubusercontent.com/shadowed1/Chard/main/bin/bindfs_ARM64"            -o "/usr/local/bin/chard_bindfs" 2>/dev/null
	sudo chmod +x /usr/local/bin/chard_bindfs 2>/dev/null
else
	sudo mkdir -p /usr/local/bin 2>/dev/null
    sudo curl -fsSL "https://raw.githubusercontent.com/shadowed1/Chard/main/bin/bindfs_x86_64"            -o "/usr/local/bin/chard_bindfs" 2>/dev/null
	sudo chmod +x /usr/local/bin/chard_bindfs 2>/dev/null
fi

while true; do
    read -rp "${GREEN}Enter desired Install Path - ${RESET}${GREEN}${BOLD}leave blank for default: $CHARD_ROOT: ${RESET}" choice
    if [ -n "$choice" ]; then
        CHARD_ROOT="${choice}"
    fi
    CHARD_ROOT="${CHARD_ROOT%/}"
    echo -e "\n${CYAN}You entered: ${BOLD}$CHARD_ROOT${RESET}"
    echo
    read -rp "${BLUE}${BOLD}Confirm this install path? Enter key counts as yes! ${RESET}${BOLD} (Y/n): ${RESET}" confirm
    echo ""

    case "$confirm" in
        [Yy]* | "")
            sudo mkdir -p "$CHARD_ROOT"
            ;;
        [Nn]*)
            echo -e "${BLUE}Cancelled.${RESET}\n"
            continue
            ;;
        *)
            echo -e "${RED}Please answer Y/n.${RESET}\n"
            continue
            ;;
    esac

    CHARD_TEST_EXEC="$CHARD_ROOT/.chard_write_test"

	# shell --isolated
	if [ -f "/home/chronos/user/.bashrc" ] && [ -z "$HOME" ]; then
	    export HOME="${HOME:-/home/chronos/user}"
	    export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/chrome}"
	fi

    if ! printf '#!/bin/bash\nexit 0\n' | sudo tee "$CHARD_TEST_EXEC" >/dev/null; then
        echo "${RED}[!] Could not write a test file to $CHARD_ROOT — check permissions.${RESET}"
        echo "${YELLOW}Please choose a different install path.${RESET}\n"
        sudo rm -f "$CHARD_TEST_EXEC" 2>/dev/null
        continue
    fi

    if ! sudo chmod +x "$CHARD_TEST_EXEC"; then
        echo "${RED}[!] Could not chmod +x the test file at $CHARD_ROOT${RESET}"
        echo "${YELLOW}Please choose a different install path.${RESET}\n"
        sudo rm -f "$CHARD_TEST_EXEC" 2>/dev/null
        continue
    fi

    if ! sudo "$CHARD_TEST_EXEC"; then
        echo "${RED}[!] Install location has noexec mount! ${RESET}"
        echo "${YELLOW}Please choose a different install path.${RESET}\n"
        sudo rm -f "$CHARD_TEST_EXEC" 2>/dev/null
        continue
    fi

    sudo rm -f "$CHARD_TEST_EXEC"
    break
done

echo "$CHARD_ROOT" | sudo tee "$CHARD_ROOT/.install_path" >/dev/null
echo "${BOLD}${RED}INSTALL LOCATION SET: ${RESET}${GREEN}${BOLD}$CHARD_ROOT${RESET}"
echo
echo "$CHARD_ROOT" | sudo tee "/usr/local/.chard_install_path" >/dev/null

if [[ -z "$XDG_RUNTIME_DIR" ]]; then
    if [[ -d /run/chrome ]]; then
        XDG_RUNTIME_DIR="/run/chrome/"
    else
        XDG_RUNTIME_DIR="/run/user/1000/"
    fi
fi

echo "$XDG_RUNTIME_DIR" | sudo tee "$CHARD_ROOT/.xdg_runtime_dir" >/dev/null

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

chard_boot_setup() {
    local TEST_FILE="/etc/init/.boot_test"
    local CHROMEOS_BASHRC="/home/chronos/user/.bashrc"
    if [ ! -f "$CHROMEOS_BASHRC" ]; then
        echo "${GREEN}Skipping boot setup, not ChromeOS!${RESET}"
        return 0
    fi
    if ! sudo touch "$TEST_FILE" 2>/dev/null; then
        echo "${RED}Rootfs verification must be disabled for on-boot startup.${RESET}"
        echo ""
        while true; do
            read -rp "${BLUE}${BOLD}Disable rootfs verification now? Enter counts as yes! ${RESET}${BOLD}(Y/n): ${RESET}" verify
            echo ""
            case "$verify" in
                [Yy]* | "")
                    sudo /usr/libexec/debugd/helpers/dev_features_rootfs_verification
                    echo ""
                    echo "${GREEN}After install is finished, reboot and run ${BOLD}${YELLOW}chard_startup${RESET}${GREEN} to enable automatic startup.${RESET}"
                    echo ""
                    return 0
                    ;;
                [Nn]*)
                    echo "${BLUE}Skipping boot setup.${RESET}"
                    echo ""
                    return 0
                    ;;
                *)
                    echo "${RED}Please answer Y/n.${RESET}"
                    echo ""
                    ;;
            esac
        done
    fi
    sudo rm -f "$TEST_FILE"
    echo ""
    while true; do
        read -rp "${GREEN}${BOLD}Start Chard automatically on boot? Enter counts as yes! ${RESET}${BOLD}(Y/n): ${RESET}" confirm
        echo ""
        case "$confirm" in
            [Yy]* | "")
                break
                ;;
            [Nn]*)
                echo "${BLUE}Skipping boot setup.${RESET}"
                echo ""
                return 0
                ;;
            *)
                echo "${RED}Please answer Y/n.${RESET}"
                echo ""
                ;;
        esac
    done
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

    if vmc list 2>/dev/null | grep -q "^termina\b.*baguette"; then
        echo ""
        while true; do
            read -rp "${GREEN}${BOLD}Start Crostini automatically on boot for shortcut support? Enter counts as yes! ${RESET}${BOLD}(Y/n): ${RESET}" baguette_confirm
            echo ""
            case "$baguette_confirm" in
                [Yy]* | "")
                    sudo curl -fsSL "https://raw.githubusercontent.com/shadowed1/Chard/main/bin/chard_baguette.conf" -o "/etc/init/chard_baguette.conf"
                    sleep 0.05
                    if [ $? -ne 0 ] || [ ! -s "/etc/init/chard_baguette.conf" ]; then
                        echo "${RED}Failed to download chard_baguette.conf${RESET}"
                        echo ""
                        return 1
                    fi
                    sudo chmod 644 /etc/init/chard_baguette.conf
                    sudo initctl reload-configuration 2>/dev/null
                    echo "${GREEN}Crostini startup enabled (120s delay on login).${RESET}"
                    echo ""
                    break
                    ;;
                [Nn]*)
                    echo "${BLUE}Skipping Crostini boot setup.${RESET}"
                    echo ""
                    break
                    ;;
                *)
                    echo "${RED}Please answer Y/n.${RESET}"
                    echo ""
                    ;;
            esac
        done
    fi

    echo "${GREEN}Chard startup enabled.${RESET}"
	echo "${YELLOW}Run: ${BOLD}chard_startup${RESET}${YELLOW} in VT-2 logged in as chronos to change! ${RESET}"
    echo ""
	sleep 4
    return 0
}
sudo stop chard 2>/dev/null

chard_boot_setup

CHARD_ROOT="${CHARD_ROOT%/}"
CHARD_RC="$CHARD_ROOT/.chardrc"
BUILD_DIR="$CHARD_ROOT/var/tmp/build"

echo
echo "${RED}Chard Installs to ${CHARD_ROOT}${RESET}${YELLOW} - Install will eventually chroot into chard. ${RESET}${BOLD}${GREEN}This means / will be $CHARD_ROOT/ in reality.${RESET}"
echo
echo "${GREEN}[+] Creating ${RESET}${RED}Chard ${RESET}${YELLOW}Root${RESET}"

CHROMEOS_BASHRC="/home/chronos/user/.bashrc"
if [ -f "$CHROMEOS_BASHRC" ]; then
    CHROME_MILESTONE=$(grep '^CHROMEOS_RELEASE_CHROME_MILESTONE=' /etc/lsb-release | cut -d'=' -f2)
    echo "$CHROME_MILESTONE" | sudo tee "$CHARD_ROOT/.chard_chrome" > /dev/null
fi

cleanup_chroot() {
    echo "${RED}Unmounting Chard${RESET}"
	sudo stop chard 2>/dev/null
    sudo umount -l "$CHARD_ROOT/run/cras"                           2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/dev/input"                          2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/dev/dri"                            2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/run/chrome"                         2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/run/dbus"                           2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/etc/ssl"                            2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/dev/pts"                            2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/dev/shm"                            2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/dev"                                2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/sys"                                2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/proc"                               2>/dev/null || true
    sleep 0.2
    $CHARD_ROOT/bin/chard_unmount 2>/dev/null    
    $CHARD_ROOT/bin/chard_mtp_unmount 2>/dev/null
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/tmp/" 2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/$CHARD_HOME/user/MyFiles/Downloads" 2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/run/user/1000"                      2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/run/" 2>/dev/null || true
    sleep 0.2
    sudo umount -l -f "$CHARD_ROOT/$CHARD_HOME/bwrap"               2>/dev/null || true
    sleep 0.2
    sudo umount -l -f "$CHARD_ROOT/usr/local/bubblepatch/bin/bwrap" 2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT" 2>/dev/null || true
    sleep 0.2
    sudo setfacl -Rb /run/chrome 2>/dev/null
    sudo umount -l "$CHARD_ROOT/run/cras"                           2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/dev/input"                          2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/dev/dri"                            2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/run/chrome"                         2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/run/dbus"                           2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/etc/ssl"                            2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/dev/pts"                            2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/dev/shm"                            2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/dev"                                2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/sys"                                2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/proc"                               2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/tmp/usb_mount"                      2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/tmp/" 2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/$CHARD_HOME/user/MyFiles/Downloads" 2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/run/user/1000"                      2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/run/" 2>/dev/null || true
    sleep 0.2
    sudo umount -l -f "$CHARD_ROOT/$CHARD_HOME/bwrap"               2>/dev/null || true
    sleep 0.2
    sudo umount -l -f "$CHARD_ROOT/usr/local/bubblepatch/bin/bwrap" 2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT" 2>/dev/null || true
    sleep 0.2
    sudo setfacl -Rb /run/chrome 2>/dev/null
	sudo /usr/local/bin/nosleep stop >/dev/null 2>&1
    echo
}

existing_int_trap=$(trap -p INT | cut -d"'" -f2)
existing_term_trap=$(trap -p TERM | cut -d"'" -f2)

trap 'cleanup_chroot; '"$existing_int_trap" INT
trap 'cleanup_chroot; '"$existing_term_trap" TERM
trap cleanup_chroot EXIT

if [ -d "/home/chronos/user/MyFiles/Downloads" ]; then
	sudo mkdir -p /usr/local/bin
    sudo curl -fsSL "https://raw.githubusercontent.com/shadowed1/Chard/main/bin/nosleep.sh" -o "/usr/local/bin/nosleep" 2>/dev/null
    sudo chmod +x "/usr/local/bin/nosleep"
	sudo /usr/local/bin/nosleep start >/dev/null 2>&1 &
fi

echo "${RESET}${YELLOW}[*] Unmounting active bind mounts...${RESET}"
sudo umount -l "$CHARD_ROOT/run/cras"                           2>/dev/null || true
sleep 0.2
sudo umount -l "$CHARD_ROOT/dev/input"                          2>/dev/null || true
sleep 0.2
sudo umount -l "$CHARD_ROOT/dev/dri"                            2>/dev/null || true
sleep 0.2
sudo umount -l "$CHARD_ROOT/run/chrome"                         2>/dev/null || true
sleep 0.2
sudo umount -l "$CHARD_ROOT/run/dbus"                           2>/dev/null || true
sleep 0.2
sudo umount -l "$CHARD_ROOT/etc/ssl"                            2>/dev/null || true
sleep 0.2
sudo umount -l "$CHARD_ROOT/dev/pts"                            2>/dev/null || true
sleep 0.2
sudo umount -l "$CHARD_ROOT/dev/shm"                            2>/dev/null || true
sleep 0.2
sudo umount -l "$CHARD_ROOT/dev"                                2>/dev/null || true
sleep 0.2
sudo umount -l "$CHARD_ROOT/sys"                                2>/dev/null || true
sleep 0.2
sudo umount -l "$CHARD_ROOT/proc"                               2>/dev/null || true
sleep 0.2
$CHARD_ROOT/bin/chard_unmount 2>/dev/null
$CHARD_ROOT/bin/chard_mtp_unmount 2>/dev/null  
sleep 0.2
sudo umount -l "$CHARD_ROOT/tmp/" 2>/dev/null || true
sleep 0.2
sudo umount -l "$CHARD_ROOT/$CHARD_HOME/user/MyFiles/Downloads" 2>/dev/null || true
sleep 0.2
sudo umount -l "$CHARD_ROOT/run/user/1000"                      2>/dev/null || true
sleep 0.2
sudo umount -l "$CHARD_ROOT/run/" 2>/dev/null || true
sleep 0.2
sudo umount -l -f "$CHARD_ROOT/$CHARD_HOME/bwrap"               2>/dev/null || true
sleep 0.2
sudo umount -l -f "$CHARD_ROOT/usr/local/bubblepatch/bin/bwrap" 2>/dev/null || true
sleep 0.2
sudo umount -l "$CHARD_ROOT" 2>/dev/null || true
sleep 0.2
sudo setfacl -Rb /run/chrome 2>/dev/null
sudo umount -l "$CHARD_ROOT/run/cras"                           2>/dev/null || true
sleep 0.2
sudo umount -l "$CHARD_ROOT/dev/input"                          2>/dev/null || true
sleep 0.2
sudo umount -l "$CHARD_ROOT/dev/dri"                            2>/dev/null || true
sleep 0.2
sudo umount -l "$CHARD_ROOT/run/chrome"                         2>/dev/null || true
sleep 0.2
sudo umount -l "$CHARD_ROOT/run/dbus"                           2>/dev/null || true
sleep 0.2
sudo umount -l "$CHARD_ROOT/etc/ssl"                            2>/dev/null || true
sleep 0.2
sudo umount -l "$CHARD_ROOT/dev/pts"                            2>/dev/null || true
sleep 0.2
sudo umount -l "$CHARD_ROOT/dev/shm"                            2>/dev/null || true
sleep 0.2
sudo umount -l "$CHARD_ROOT/dev"                                2>/dev/null || true
sleep 0.2
sudo umount -l "$CHARD_ROOT/sys"                                2>/dev/null || true
sleep 0.2
sudo umount -l "$CHARD_ROOT/proc"                               2>/dev/null || true
sleep 0.2
sudo umount -l "$CHARD_ROOT/tmp/usb_mount"                      2>/dev/null || true
sleep 0.2
sudo umount -l "$CHARD_ROOT/tmp/" 2>/dev/null || true
sleep 0.2
sudo umount -l "$CHARD_ROOT/$CHARD_HOME/user/MyFiles/Downloads" 2>/dev/null || true
sleep 0.2
sudo umount -l "$CHARD_ROOT/run/user/1000"                      2>/dev/null || true
sleep 0.2
sudo umount -l "$CHARD_ROOT/run/" 2>/dev/null || true
sleep 0.2
sudo umount -l -f "$CHARD_ROOT/$CHARD_HOME/bwrap"               2>/dev/null || true
sleep 0.2
sudo umount -l -f "$CHARD_ROOT/usr/local/bubblepatch/bin/bwrap" 2>/dev/null || true
sleep 0.2
sudo umount -l "$CHARD_ROOT" 2>/dev/null || true
sleep 0.2
sudo setfacl -Rb /run/chrome 2>/dev/null
echo "${RED}[*] Removing $CHARD_ROOT...${RESET}"
sleep 0.2
sudo umount -l "$CHARD_ROOT/run/cras"                           2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/dev/input"                          2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/dev/dri"                            2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/run/chrome"                         2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/run/dbus"                           2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/etc/ssl"                            2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/dev/pts"                            2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/dev/shm"                            2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/dev"                                2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/sys"                                2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/proc"                               2>/dev/null || true
    sleep 0.2
    $CHARD_ROOT/bin/chard_unmount 2>/dev/null    
    $CHARD_ROOT/bin/chard_mtp_unmount 2>/dev/null
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/tmp/" 2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/$CHARD_HOME/user/MyFiles/Downloads" 2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/run/user/1000"                      2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/run/" 2>/dev/null || true
    sleep 0.2
    sudo umount -l -f "$CHARD_ROOT/$CHARD_HOME/bwrap"               2>/dev/null || true
    sleep 0.2
    sudo umount -l -f "$CHARD_ROOT/usr/local/bubblepatch/bin/bwrap" 2>/dev/null || true
    sleep 0.2
	sudo umount -l "$CHARD_ROOT/opt/lib64" 2>/dev/null || true
	sleep 0.2
	sudo umount -l "$CHARD_ROOT/opt/usr/lib64" 2>/dev/null || true
	sleep 0.2
	sudo umount -l "$CHARD_ROOT/opt/usr/bin" 2>/dev/null || true
	sleep 0.2
    sudo umount -l "$CHARD_ROOT" 2>/dev/null || true
    sleep 0.2
    sudo setfacl -Rb /run/chrome 2>/dev/null
    sudo umount -l "$CHARD_ROOT/run/cras"                           2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/dev/input"                          2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/dev/dri"                            2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/run/chrome"                         2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/run/dbus"                           2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/etc/ssl"                            2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/dev/pts"                            2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/dev/shm"                            2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/dev"                                2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/sys"                                2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/proc"                               2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/tmp/usb_mount"                      2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/tmp/" 2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/$CHARD_HOME/user/MyFiles/Downloads" 2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/run/user/1000"                      2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/run/" 2>/dev/null || true
    sleep 0.2
    sudo umount -l -f "$CHARD_ROOT/$CHARD_HOME/bwrap"               2>/dev/null || true
    sleep 0.2
    sudo umount -l -f "$CHARD_ROOT/usr/local/bubblepatch/bin/bwrap" 2>/dev/null || true
    sleep 0.2
	sudo umount -l "$CHARD_ROOT/opt/lib64" 2>/dev/null || true
	sleep 0.2
	sudo umount -l "$CHARD_ROOT/opt/usr/lib64" 2>/dev/null || true
	sleep 0.2
	sudo umount -l "$CHARD_ROOT/opt/usr/bin" 2>/dev/null || true
	sleep 0.2
    sudo umount -l "$CHARD_ROOT" 2>/dev/null || true
    sleep 0.2
    sudo setfacl -Rb /run/chrome 2>/dev/null
    echo
    echo "${YELLOW}Searching for processes running from: $CHARD_ROOT ${RESET}"
    echo ""
    found=0
	while IFS= read -r pid; do
	[[ "$pid" -eq "$$" ]] && continue
	exe=$(readlink -f "/proc/$pid/exe" 2>/dev/null) || continue
	cmdline=$(tr '\0' ' ' < "/proc/$pid/cmdline" 2>/dev/null)
	if [[ "$exe" == "$CHARD_ROOT"* ]] || [[ "$cmdline" == *"$CHARD_ROOT"* ]]; then
		if [[ "$cmdline" == *"$CHARD_ROOT/bin/chard"* ]] || \
		   [[ "$cmdline" == *"/usr/local/Chard_Installer"* ]] || \
		   [[ "$cmdline" == *"Chard_Installer"* ]]; then
		    echo "  ${GREEN}PID $pid: $cmdline"
		    echo "   (skipping) ${RESET}"
		    continue
		fi
		echo "  ${RED}PID $pid: $cmdline"
		echo "    (exe: $exe) ${RESET}"
		sudo kill "$pid" && echo "${RED}    Killed${RESET}" || echo "${RED}    Failed to kill${RESET}"
		found=1
	fi
	done < <(ls /proc | grep -E '^[0-9]+$')
					
	if [[ "$found" -eq 0 ]]; then
		echo "${GREEN}No processes found from $CHARD_ROOT ${RESET}"
		echo
	fi
sudo find "$CHARD_ROOT" -mindepth 1 -xdev -depth \
  ! -path "$CHARD_ROOT/$CHARD_HOME/user/MyFiles/Downloads*" \
  -exec timeout 5 rm -rf {} + 2>/dev/null; true
[ -z "$(ls -A "$CHARD_ROOT/$CHARD_HOME/user/MyFiles/Downloads" 2>/dev/null)" ] && \
  sudo timeout 10 rm -rf "$CHARD_ROOT" 2>/dev/null; true
sleep 2
sudo umount -l "$CHARD_ROOT" 2>/dev/null || true
sleep 0.2
sudo umount -l "$CHARD_ROOT" 2>/dev/null || true
sleep 0.2
sudo umount -l "$CHARD_ROOT" 2>/dev/null || true # triple lazy unmount just in case
sleep 0.2
if [[ -d "/usr/local/chard" ]]; then # batch removal 
  sudo find "/usr/local/chard" -mindepth 1 -xdev -depth -print0 2>/dev/null \
    | xargs -0 -r -n 500 sh -c 'rm -rf "$@" 2>/dev/null || true; sleep 0.05' _
  sudo rm -rf "/usr/local/chard" 2>/dev/null || true
fi
sleep 0.1
if [[ -n "${CHARD_ROOT:-}" && "$CHARD_ROOT" != "/" ]]; then
  sudo find "$CHARD_ROOT" -mindepth 1 -xdev -depth -print0 2>/dev/null \
    | xargs -0 -r -n 500 sh -c 'rm -rf "$@" 2>/dev/null || true; sleep 0.05' _
  sudo rm -rf "$CHARD_ROOT" 2>/dev/null || true
fi
sleep 0.1
sudo mkdir -p "$CHARD_ROOT/run/dbus"
sudo mkdir -p "$CHARD_ROOT/run/udev"
sudo mkdir -p "$CHARD_ROOT/tmp"
sudo mkdir -p "$CHARD_ROOT/run/cras"
sudo mkdir -p "$CHARD_ROOT/run/chrome"

CHROMEOS_BASHRC="/home/chronos/user/.bashrc"
DEFAULT_BASHRC="$HOME/.bashrc"
TARGET_FILE=""
        
if [ -f "$CHROMEOS_BASHRC" ]; then
    TARGET_FILE="$CHROMEOS_BASHRC"
    CHROME_MILESTONE=$(grep '^CHROMEOS_RELEASE_CHROME_MILESTONE=' /etc/lsb-release | cut -d'=' -f2)
    echo "${CYAN}ChromeOS Version: ${BOLD}$CHROME_MILESTONE ${RESET}${RED}"
    echo "$CHROME_MILESTONE" | sudo tee "$CHARD_ROOT/.chard_chrome" > /dev/null
    sudo mkdir -p $CHARD_ROOT/$CHARD_HOME/external 2>/dev/null
    sudo mkdir -p $CHARD_ROOT/$CHARD_HOME/mtp_devices 2>/dev/null
    sudo chown -R chronos:chronos-access $CHARD_ROOT/$CHARD_HOME/external 2>/dev/null
    sudo chown -R chronos:chronos-access $CHARD_ROOT/$CHARD_HOME/mtp_devices 2>/dev/null
elif [ -f "$DEFAULT_BASHRC" ]; then
    TARGET_FILE="$DEFAULT_BASHRC"
fi

if [ -n "$TARGET_FILE" ]; then
    sed -i '/^# <<< CHARD ENV MARKER <<</,/^# <<< END CHARD ENV MARKER <<</d' "$TARGET_FILE"
    tr -d '\0' < "$TARGET_FILE" > "${TARGET_FILE}.clean" && mv "${TARGET_FILE}.clean" "$TARGET_FILE"
else
    echo "${RED}No .bashrc found! ${RESET}"
fi

if ! grep -Fxq "# <<< CHARD ENV MARKER <<<" "$TARGET_FILE"; then
    {
        echo "# <<< CHARD ENV MARKER <<<"
        echo "source \"$CHARD_RC\""
        echo "# <<< END CHARD ENV MARKER <<<"
    } >> "$TARGET_FILE"
fi

echo "${RESET}${CYAN}Detected .bashrc: ${BOLD}${TARGET_FILE}${RESET}"
CHARD_HOME="$(dirname "$TARGET_FILE")"
CHARD_HOME="${CHARD_HOME#/}"

if [[ "$CHARD_HOME" == home/* ]]; then
    CHARD_HOME="${CHARD_HOME%%/user*}"

    CHARD_USER="${CHARD_HOME#*/}"
fi

sudo tee "$CHARD_ROOT/.chard_home" >/dev/null <<EOF
$CHARD_HOME
EOF

sudo tee "$CHARD_ROOT/.chard_user" >/dev/null <<EOF
$CHARD_USER
EOF

echo "${RESET}${GREEN}CHARD_HOME: ${BOLD}$CHARD_ROOT/$CHARD_HOME ${RESET}"
echo "${RESET}${GREEN}CHARD_USER: ${BOLD}$CHARD_USER ${RESET}${RED}"

CHROMEOS_BASHRC="/home/chronos/user/.bashrc"

if [ -f "$CHROMEOS_BASHRC" ]; then
    selected_locale=$(grep -ri "Selected '" "/home/chronos/user/log" 2>/dev/null | sed "s/.*Selected '\([^']*\)'.*/\1/" | tail -1)

    if [[ -n "$selected_locale" ]]; then
        echo "${YELLOW}Detected language: ${BOLD}$selected_locale ${RESET}"
        echo "$selected_locale" | sudo tee "$CHARD_ROOT/.chard_language" > /dev/null
    else
        echo "${RED}Could not determine language from /home/chronos/user/log ${RESET}"
    fi
fi

if [ -f "$CHROMEOS_BASHRC" ]; then
    FREE_SPACE_FILE="$CHARD_ROOT/.chard_free_space"
    STATEFUL_FREE_G=$(df -h /mnt/stateful_partition | awk 'NR==2 {print $4}' | sed 's/G//')
    #echo "${GREEN}Free space available: ${BOLD}${STATEFUL_FREE_G} GB ${RESET}"
    echo "$STATEFUL_FREE_G" | sudo tee "$FREE_SPACE_FILE" > /dev/null
fi

ARCH=$(uname -m)
case "$ARCH" in
    x86_64)
        ARCH_URL="https://mirror.rackspace.com/archlinux/iso/latest/archlinux-bootstrap-x86_64.tar.zst"
        ARCH_FILE="archlinux-bootstrap-x86_64.tar.zst"
        ARCH_DIR="root.x86_64"
        CHOST="x86_64-pc-linux-gnu"
        ;;
    aarch64|arm64)
        ARCH_URL="http://os.archlinuxarm.org/os/ArchLinuxARM-aarch64-latest.tar.gz"
        ARCH_FILE="ArchLinuxARM-aarch64-latest.tar.gz"
        ARCH_DIR="."
        CHOST="aarch64-unknown-linux-gnu"
        ;;
    *)
        echo "${RED}[!] Unsupported architecture: $ARCH${RESET}"
        exit 1
        ;;
esac

sudo mkdir -p "$CHARD_ROOT/var/tmp"
TMP_BOOTSTRAP="$CHARD_ROOT/var/tmp/$ARCH_FILE"

echo "${RED}[+] Downloading Arch Linux bootstrap for $ARCH"

if [[ "$ARCH" == "aarch64" || "$ARCH" == "arm64" ]]; then
    BASE_URL="http://os.archlinuxarm.org/os/ArchLinuxARM-aarch64-latest.tar.gz"
    echo "[*] Resolving latest Arch Linux ARM mirror..."
    MIRROR_URL=$(curl -sI -L "$BASE_URL" | awk -F': ' '/^Location:/ {print $2}' | tail -n1 | tr -d '\r')

    if [ -z "$MIRROR_URL" ]; then
        echo "[!] Failed to resolve mirror URL from $BASE_URL"
        exit 1
    fi

    echo "[+] Mirror resolved:"
    echo "    $MIRROR_URL"
    echo

    sudo curl -L --fail --retry 5 --retry-delay 5 \
        --progress-bar \
        -C - -o "$TMP_BOOTSTRAP" \
        "$MIRROR_URL"
else
    sudo curl -L --fail --retry 5 --retry-delay 5 -C - \
        --progress-bar -o "$TMP_BOOTSTRAP" \
        "$ARCH_URL"
fi

echo "${RESET}${YELLOW}[+] Extracting Arch Linux bootstrap"

if [[ "$ARCH_FILE" == *.tar.zst ]]; then
    sudo tar --use-compress-program=unzstd -xf "$TMP_BOOTSTRAP" -C "$CHARD_ROOT" \
        --strip-components=1 "$ARCH_DIR" \
        --checkpoint=.100 --checkpoint-action=echo="   extracted %u files"
else
    sudo tar -xzf "$TMP_BOOTSTRAP" -C "$CHARD_ROOT" --strip-components=1 \
        --checkpoint=.100 --checkpoint-action=echo="   extracted %u files"
fi

sudo rm -f "$TMP_BOOTSTRAP"

sudo mkdir -p "$CHARD_ROOT/usr/bin"
sudo chmod -R +x "$CHARD_ROOT/usr/bin"

CHARD_HOME=$(cat "$CHARD_ROOT/.chard_home")
CHARD_USER=$(cat "$CHARD_ROOT/.chard_user")

sudo mkdir -p "$CHARD_ROOT/etc/portage"
sudo mkdir -p "$CHARD_ROOT/etc/sandbox.d"
sudo mkdir -p "$CHARD_ROOT/etc/ssl"
sudo mkdir -p "$CHARD_ROOT/usr/bin"
sudo mkdir -p "$CHARD_ROOT/usr/lib"
sudo mkdir -p "$CHARD_ROOT/usr/lib64"
sudo mkdir -p "$CHARD_ROOT/usr/include"
sudo mkdir -p "$CHARD_ROOT/usr/share"
sudo mkdir -p "$CHARD_ROOT/usr/local/bin"
sudo mkdir -p "$CHARD_ROOT/usr/local/lib"
sudo mkdir -p "$CHARD_ROOT/usr/local/include"
sudo mkdir -p "$CHARD_ROOT/var/tmp/build"
sudo mkdir -p "$CHARD_ROOT/var/cache/distfiles"
sudo mkdir -p "$CHARD_ROOT/var/cache/packages"
sudo mkdir -p "$CHARD_ROOT/var/log"
sudo mkdir -p "$CHARD_ROOT/var/run"
sudo mkdir -p "$CHARD_ROOT/dev/shm"
sudo mkdir -p "$CHARD_ROOT/dev/pts"
sudo mkdir -p "$CHARD_ROOT/proc"
sudo mkdir -p "$CHARD_ROOT/sys"
sudo mkdir -p "$CHARD_ROOT/$CHARD_HOME/.local/share"
sudo mkdir -p "$CHARD_ROOT/$CHARD_HOME/Desktop"
sudo mkdir -p "$CHARD_ROOT/mnt"
sudo mkdir -p "$CHARD_ROOT/usr/local/src/gtest-1.16.0"
sudo mkdir -p "$(dirname "$LOG_FILE")"
sudo mkdir -p "$CHARD_ROOT/etc/portage/repos.conf"
sudo mkdir -p "$CHARD_ROOT/opt/usr/bin"
sudo mkdir -p "$CHARD_ROOT/opt/usr/lib64"
sudo mkdir -p "$CHARD_ROOT/opt/lib64"
sudo mkdir -p "$CHARD_ROOT/opt/lib"
sudo mkdir -p "$CHARD_ROOT/opt/usr/lib"

sudo rm -f \
    "$CHARD_ROOT/.chardrc" \
    "$CHARD_ROOT/.chard.env" \
    "$CHARD_ROOT/bin/chard"

    
sudo mkdir -p $CHARD_ROOT/run/user/1000
sudo mkdir -p /usr/local/bin
#sudo cp /run/user/1000/.Xauthority $CHARD_ROOT/run/user/1000/.Xauthority 2>/dev/null
#sudo cp /run/user/1000/.mutter-Xwaylandauth.ID0RE3 $CHARD_ROOT/run/user/1000/.mutter-Xwaylandauth.ID0RE3 2>/dev/null
sudo mkdir -p "$CHARD_ROOT/tmp"
sudo mkdir -p "$CHARD_ROOT/bin" "$CHARD_ROOT/usr/bin" "$CHARD_ROOT/usr/lib" "$CHARD_ROOT/usr/lib64"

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

sudo chown 1000:1000 "$CHARD_ROOT/bin/chard_version"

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
    sudo mkdir -p "$CHARD_ROOT/$CHARD_HOME/user/MyFiles/Downloads"
else
    TARGET_FILE="$DEFAULT_BASHRC"
fi

add_chard_marker() {
    local FILE="$1"
    sed -i '/^# <<< CHARD ENV MARKER <<</,/^# <<< END CHARD ENV MARKER <<</d' "$FILE"

    if ! grep -Fxq "# <<< CHARD ENV MARKER <<<" "$FILE"; then
        {
            echo "# <<< CHARD ENV MARKER <<<"
            echo "source \"$CHARD_RC\""
            echo "# <<< END CHARD ENV MARKER <<<"
        } >> "$FILE"
        echo "${BLUE}[+] Chard sourced to $FILE"
    else
        echo "${YELLOW}[!] Chard already sourced in $FILE"
    fi
}

chard_unmount() {        
    sudo umount -l "$CHARD_ROOT/run/cras"   2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/dev/input"  2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/dev/dri"    2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/run/dbus"   2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/run/chrome" 2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/etc/ssl"    2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/dev/pts"    2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/dev/shm"    2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/dev"        2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/sys"        2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/proc"       2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/tmp/usb_mount" 2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/tmp/" 2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/$CHARD_HOME/user/MyFiles/Downloads" 2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/run/user/1000" 2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT/run/" 2>/dev/null || true
    sleep 0.2
    sudo umount -l -f "$CHARD_ROOT/usr/bin/bwrap" 2>/dev/null || true
    sleep 0.2
    sudo umount -l -f "$CHARD_ROOT/$CHARD_HOME/bwrap"               2>/dev/null || true
    sleep 0.2
    sudo umount -l -f "$CHARD_ROOT/usr/local/bubblepatch/bin/bwrap" 2>/dev/null || true
    sleep 0.2
    sudo umount -l "$CHARD_ROOT" 2>/dev/null || true
    sleep 0.2
    sudo setfacl -Rb /run/chrome 2>/dev/null
    echo
    echo "${RESET}${YELLOW}Chard safely unmounted${RESET}"
    echo
}

add_chard_marker "$TARGET_FILE"
sudo rm "$CHARD_ROOT/etc/resolv.conf"
sudo cp /etc/resolv.conf "$CHARD_ROOT/etc/resolv.conf"
sudo cp /etc/asound.conf "$CHARD_ROOT/etc/asound.conf"

if [ -f "/home/chronos/user/.bashrc" ]; then
    sudo mountpoint -q "$CHARD_ROOT/run/chrome" || sudo mount --bind /run/chrome "$CHARD_ROOT/run/chrome" 2>/dev/null
    sudo mountpoint -q "$CHARD_ROOT/$CHARD_HOME/user/MyFiles/Downloads" || sudo mount --bind "/home/chronos/user/MyFiles/Downloads" "$CHARD_ROOT/$CHARD_HOME/user/MyFiles/Downloads" 2>/dev/null
    sudo mount -o remount,rw,bind "$CHARD_ROOT/$CHARD_HOME/user/MyFiles/Downloads" 2>/dev/null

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
    source \$HOME/.bashrc 2>/dev/null
    /bin/SMRT
    source \$HOME/.smrt_env.sh
    exec /bin/chardsetup
            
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

KERNEL_INDEX=$(curl -fsSL https://cdn.kernel.org/pub/linux/kernel/v6.x/ \
    | grep -o 'href="linux-[0-9]\+\.[0-9]\+\.[0-9]\+\.tar\.xz"' \
    | sed 's/href="linux-\(.*\)\.tar\.xz"/\1/' )
KERNEL_VER=$(echo "$KERNEL_INDEX" | sort -V | tail -n2 | head -n1)
KERNEL_TAR="linux-$KERNEL_VER.tar.xz"
KERNEL_URL="https://cdn.kernel.org/pub/linux/kernel/v6.x/$KERNEL_TAR"
KERNEL_BUILD="$BUILD_DIR/linux-$KERNEL_VER"
echo "$KERNEL_VER" | sudo tee $CHARD_ROOT/.chard_kernel >/dev/null

echo "${GREEN}Fetching kernel version: ${BOLD}$KERNEL_VER ${RESET}${GREEN}"
echo "URL: ${BOLD}$KERNEL_URL ${RESET}${GREEN}"

sudo mkdir -p "$BUILD_DIR"

if [ ! -f "$BUILD_DIR/$KERNEL_TAR" ]; then
    echo "${RESET}${GREEN}[+] Fetching $KERNEL_TAR..."
    sudo curl -L --progress-bar -o "$BUILD_DIR/$KERNEL_TAR" "$KERNEL_URL"
else
    echo "${RESET}${RED}[!] Kernel tarball already exists, skipping download."
fi

sudo rm -rf "$KERNEL_BUILD"
sudo tar -xf "$BUILD_DIR/$KERNEL_TAR" -C "$BUILD_DIR" \
    --checkpoint=.500 --checkpoint-action=echo="   extracted %u files"
    
echo
echo "${RESET}${CYAN}${BOLD}[+] Installing Linux headers into Chard Root... ${RESET}${CYAN}"
echo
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
CHARD_USER=\$(cat /.chard_user)
source \$HOME/.bashrc 2>/dev/null
cd /var/tmp/build/linux-$KERNEL_VER

HOST_ARCH=\$(uname -m)
case \"\$HOST_ARCH\" in
    x86_64) KERNEL_ARCH=x86_64 ;;
    aarch64) KERNEL_ARCH=arm64 ;;
    *) echo \"Unsupported Architecture: \$HOST_ARCH\"; exit 1 ;;
esac

make mrproper
make defconfig

rm -rf /usr/src/linux
cp -a . /usr/src/linux

make INSTALL_HDR_PATH=/usr headers_install

cp .config /usr/src/linux/.config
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

echo "${RESET}${BLUE}[+] Linux headers and sources installed to $CHARD_ROOT/usr/src/linux"
echo ""

sudo rm -rf "$KERNEL_BUILD"

CONFIG_FILE="$CHARD_ROOT/usr/src/linux/.config"
OPTIONS=(
    "CONFIG_CGROUP_BPF"
    "CONFIG_FANOTIFY"
    "CONFIG_USER_NS"
    "CONFIG_CRYPTO_USER_API_HASH"
    "CONFIG_INPUT_MOUSEDEV"
)

for opt in "${OPTIONS[@]}"; do
    sudo sed -i -E "s/^# $opt is not set/$opt=y/" "$CONFIG_FILE"
done

for opt in "${OPTIONS[@]}"; do
    if ! sudo grep -q "^$opt=" "$CONFIG_FILE"; then
        echo "$opt=y" | sudo tee -a "$CONFIG_FILE" >/dev/null
    fi
done

sudo grep -E "CONFIG_CGROUP_BPF|CONFIG_FANOTIFY|CONFIG_USER_NS|CONFIG_CRYPTO_USER_API_HASH|CONFIG_INPUT_MOUSEDEV" "$CHARD_ROOT/usr/src/linux/.config" | wc -l

USER_ID=1000
GROUP_ID=1000
PASSWD_FILE="$CHARD_ROOT/etc/passwd"

if grep -q "^${CHARD_USER}:x:${USER_ID}:${GROUP_ID}::" "$PASSWD_FILE"; then
    echo "Fixing empty GECOS field for $CHARD_USER"
    sudo sed -i "s/^${CHARD_USER}:x:${USER_ID}:${GROUP_ID}::/${CHARD_USER}:x:${USER_ID}:${GROUP_ID}:${CHARD_USER} User:/" "$PASSWD_FILE"
else
    echo "GECOS field for $CHARD_USER is already set."
fi

sudo mkdir -p "$(dirname "$LOG_FILE")"
sudo mkdir -p "$CHARD_ROOT/run/user/0"
sudo chmod 700 "$CHARD_ROOT/run/user/0"
sudo mkdir -p "$CHARD_ROOT/run/user/1000"
sudo chmod 700 "$CHARD_ROOT/run/user/1000"
sudo mkdir -p "$CHARD_ROOT/dev/dri"
sudo mkdir -p "$CHARD_ROOT/dev/input"

for pkg in "${PACKAGES[@]}"; do
    IFS="|" read -r NAME VERSION EXT URL DIR BUILDSYS <<< "$pkg"
    ARCHIVE="$NAME-$VERSION.$EXT"

    echo "${RESET}${GREEN}[+] Downloading $URL "

    attempt=1
    while true; do
        sudo curl -L --progress-bar -o "$BUILD_DIR/$ARCHIVE" "$URL" && break

        echo "${RED}[!] Download failed for $NAME-$VERSION (attempt $attempt/$MAX_RETRIES), retrying in $RETRY_DELAY seconds..."
        (( attempt++ ))

        if (( attempt > MAX_RETRIES )); then
            echo "${BOLD}${RED}[!] Failed to download $NAME-$VERSION after $MAX_RETRIES attempts. Aborting.${RESET}"
            exit 1
        fi
        sleep $RETRY_DELAY
    done

    echo "${RESET}${YELLOW}[+] Extracting $NAME-$VERSION"
    case "$EXT" in
        tar.gz|tgz)
            sudo tar -xzf "$BUILD_DIR/$ARCHIVE" -C "$BUILD_DIR" \
                --checkpoint=.500 --checkpoint-action=echo="   extracted %u files"
            ;;
        tar.xz)
            sudo tar -xJf "$BUILD_DIR/$ARCHIVE" -C "$BUILD_DIR" \
                --checkpoint=.500 --checkpoint-action=echo="   extracted %u files"
            ;;
        tar.bz2)
            sudo tar -xjf "$BUILD_DIR/$ARCHIVE" -C "$BUILD_DIR" \
                --checkpoint=.500 --checkpoint-action=echo="   extracted %u files"
            ;;
        zip)
            sudo bsdtar -xf "$BUILD_DIR/$ARCHIVE" -C "$BUILD_DIR"
            ;;
        *)
            echo "Unsupported Archive Format: $EXT"
    esac
done

sudo tee "$CHARD_ROOT/etc/profile.d/display.sh" > /dev/null <<'EOF'
export DISPLAY=:0
EOF
sudo chmod +x "$CHARD_ROOT/etc/profile.d/display.sh"

ARCH=$(uname -m)

case "$ARCH" in
    x86_64)
        sudo tee "$CHARD_ROOT/mesonrust.ini" > /dev/null <<'EOF'
[binaries]
c = '/usr/bin/gcc'
cpp = '/usr/bin/g++'
ar = '/usr/bin/gcc-ar'
ranlib = '/usr/bin/gcc-ranlib'
strip = '/usr/bin/strip'
pkgconfig = 'pkg-config'
cargo = '/$CHARD_HOME/.cargo/bin/cargo'
rust = '/$CHARD_HOME/.cargo/bin/rustc'

[properties]
rust_target = 'x86_64-pc-linux-gnu'

[host_machine]
system = 'linux'
cpu_family = 'x86_64'
cpu = 'x86_64'
endian = 'little'
EOF
        ;;
    aarch64|arm64)
        sudo tee "$CHARD_ROOT/mesonrust.ini" > /dev/null <<'EOF'
[binaries]
c = '/usr/bin/gcc'
cpp = '/usr/bin/g++'
ar = '/usr/bin/gcc-ar'
ranlib = '/usr/bin/gcc-ranlib'
strip = '/usr/bin/strip'
pkgconfig = 'pkg-config'
cargo = '/$CHARD_HOME/.cargo/bin/cargo'
rust = '/$CHARD_HOME/.cargo/bin/rustc'

[properties]
rust_target = 'aarch64-unknown-linux-gnu'

[host_machine]
system = 'linux'
cpu_family = 'aarch64'
cpu = 'aarch64'
endian = 'little'
EOF
        ;;
    *)
        echo "Unsupported architecture: $ARCH"
        exit 1
        ;;
esac

echo "${RESET}${BLUE}Created $CHARD_ROOT/mesonrust.ini for $ARCH ${RESET}"
ARCH=$(uname -m)
case "$ARCH" in
    x86_64)
        CHOST=x86_64-pc-linux-gnu
        CPU_FAMILY=x86_64
        ;;
    aarch64)
        CHOST=aarch64-unknown-linux-gnu
        CPU_FAMILY=arm64
        ;;
    *)
        echo "Unknown architecture: $ARCH"
        exit 1
        ;;
esac

MESON_FILE="$CHARD_ROOT/meson-cross.ini"

sudo tee "$MESON_FILE" > /dev/null <<EOF

c = '/usr/bin/gcc'
cpp = '/usr/bin/g++'
ar = '/usr/bin/gcc-ar'
ranlib = '/usr/bin/gcc-ranlib'
strip = '/usr/bin/strip'
pkgconfig = '/usr/bin/pkg-config'
pkg-config = '/usr/bin/pkg-config'
llvm-config = 'llvm-config'
fortran = 'false'
objc = 'false'
objcpp = 'false'
objcopy = '/usr/bin/gcc-objcopy'
windres = '/usr/bin/gcc-windres'
python = '/usr/bin/python3'
ninja = '/usr/bin/ninja'

[built-in options]
c_args = ['-march=native', '-O2', '-pipe', '-fPIC', '-I/usr/include']
c_link_args = ['-march=native', '-L/usr/lib64']
cpp_args = ['-march=native', '-O2', '-pipe', '-fPIC', '-I/usr/include']
cpp_link_args = ['-march=native', '-L/usr/lib64']
fortran_args = []
fortran_link_args = []
objc_args = []
objc_link_args = []
objcpp_args = []
objcpp_link_args = []

[properties]
needs_exe_wrapper = false
pkg_config_libdir = '/usr/lib64/pkgconfig'

[build_machine]
system = 'linux'
cpu_family = '$CPU_FAMILY'
cpu = '$CPU_FAMILY'
endian = 'little'
EOF

echo "${RESET}${BLUE}[+] Meson file created at $MESON_FILE for architecture $ARCH"

sudo mkdir -p "$CHARD_ROOT/etc/X11/xorg.conf.d"

XORG_CONF_DIR="$CHARD_ROOT/etc/X11/xorg.conf.d"
sudo mkdir -p "$XORG_CONF_DIR"

ARCH=$(uname -m)
case "$ARCH" in
    x86_64)
        CHOST="x86_64-pc-linux-gnu"
        CPU_FAMILY="x86_64"
        ;;
    aarch64)
        CHOST="aarch64-unknown-linux-gnu"
        CPU_FAMILY="arm64"
        ;;
    armv7*|armhf)
        CHOST="armv7a-unknown-linux-gnueabihf"
        CPU_FAMILY="arm"
        ;;
    *)
        echo "${YELLOW}Unknown architecture:${RESET} $ARCH"
        ;;
esac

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
            echo "${YELLOW}[*] Detected MediaTek GPU${RESET}"
        elif grep -qi "vivante" /sys/class/drm/*/device/uevent 2>/dev/null; then
            SOC_LABEL="vivante"
            echo "${MAGENTA}[*] Detected Vivante GPU${RESET}"
        elif grep -qi "asahi" /sys/class/drm/*/device/uevent 2>/dev/null; then
            SOC_LABEL="asahi"
            echo "${CYAN}[*] Detected Apple GPU${RESET}"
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
IDENTIFIER="Generic GPU"
DRIVER="modesetting"
ACCEL="glamor"

case "$GPU_VENDOR" in
    intel)
        IDENTIFIER="Intel Graphics"
        DRIVER="modesetting"
        ;;
    amd)
        IDENTIFIER="AMD Graphics"
        DRIVER="amdgpu"
        ;;
    nvidia)
        IDENTIFIER="NVIDIA Graphics"
        DRIVER="nvidia"
        ACCEL="nouveau"
        ;;
    mali)
        IDENTIFIER="ARM Mali Graphics"
        DRIVER="panfrost"
        ;;
    adreno)
        IDENTIFIER="Qualcomm Adreno Graphics"
        DRIVER="freedreno"
        ;;
    mediatek)
        IDENTIFIER="MediaTek GPU"
        DRIVER="panfrost"
        ;;
    vivante)
        IDENTIFIER="Vivante GPU"
        DRIVER="etnaviv"
        ;;
    *)
        IDENTIFIER="Generic GPU"
        DRIVER="modesetting"
        ;;
esac

sudo tee "$XORG_CONF_DIR/20-glamor.conf" > /dev/null <<EOF
Section "Device"
    Identifier "$IDENTIFIER"
    Driver "$DRIVER"
EOF

if [[ -n "$ACCEL" ]]; then
    echo "    Option \"AccelMethod\" \"$ACCEL\"" | sudo tee -a "$XORG_CONF_DIR/20-glamor.conf" > /dev/null
fi

echo "EndSection" | sudo tee -a "$XORG_CONF_DIR/20-glamor.conf" > /dev/null

if [[ -n "$GPU_VENDOR" && "$GPU_VENDOR" != "unknown" ]]; then
    echo "${BLUE}Detected GPU:${RESET}${GREEN} $GPU_VENDOR ($ARCH)${RESET}"
else
    echo "${YELLOW}Warning:${RESET}${RED} GPU not detected. Using generic Xorg configuration.${RESET}"
fi

sudo mkdir -p "$CHARD_ROOT/tmp/.X11-unix"
sudo chmod 1777 "$CHARD_ROOT/tmp/.X11-unix"

sudo mv "$CHARD_ROOT/usr/lib/libcrypt.so" "$CHARD_ROOT/usr/lib/libcrypt.so.bak" 2>/dev/null
sudo mkdir -p $CHARD_ROOT/etc/sudoers.d/
echo "$CHARD_USER ALL=(ALL) NOPASSWD: ALL" | sudo tee $CHARD_ROOT/etc/sudoers.d/$CHARD_USER > /dev/null

sudo chroot $CHARD_ROOT /bin/bash -c "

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
                        
                        CHARD_USER=\$(cat /.chard_user)
                        CHARD_HOME=\$(cat /.chard_home)
                        USER=\$CHARD_USER
                        HOME=/\$CHARD_HOME
                        source \$HOME/.bashrc 2>/dev/null
                        export PATH=/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin
                        userdel -f alarm 2>/dev/null
                        groupdel -f alarm 2>/dev/null
                        /usr/sbin/getent group 1000 >/dev/null    || groupadd -g 1000 chronos 2>/dev/null
                        /usr/sbin/getent group 601  >/dev/null    || groupadd -g 601 wayland 2>/dev/null
                        /usr/sbin/getent group 602  >/dev/null    || groupadd -g 602 arc-bridge 2>/dev/null
                        /usr/sbin/getent group 20205 >/dev/null   || groupadd -g 20205 arc-keymintd 2>/dev/null
                        /usr/sbin/getent group 604  >/dev/null    || groupadd -g 604 arc-sensor 2>/dev/null
                        /usr/sbin/getent group 665357 >/dev/null  || groupadd -g 665357 android-everybody 2>/dev/null
                        /usr/sbin/getent group 18   >/dev/null    || groupadd -g 18 audio 2>/dev/null
                        /usr/sbin/getent group 222  >/dev/null    || groupadd -g 222 input 2>/dev/null
                        /usr/sbin/getent group 10  >/dev/null     || groupadd -g 10 uinput 2>/dev/null
                        /usr/sbin/getent group 7    >/dev/null    || groupadd -g 7 lp 2>/dev/null
                        /usr/sbin/getent group 27   >/dev/null    || groupadd -g 27 video 2>/dev/null
                        /usr/sbin/getent group 423  >/dev/null    || groupadd -g 423 bluetooth-audio 2>/dev/null
                        /usr/sbin/getent group 600  >/dev/null    || groupadd -g 600 cras 2>/dev/null
                        /usr/sbin/getent group 85   >/dev/null    || groupadd -g 85 usb 2>/dev/null
                        /usr/sbin/getent group 20162 >/dev/null   || groupadd -g 20162 traced-producer 2>/dev/null
                        /usr/sbin/getent group 20164 >/dev/null   || groupadd -g 20164 traced-consumer 2>/dev/null
                        /usr/sbin/getent group 1001 >/dev/null    || groupadd -g 1001 chronos-access 2>/dev/null
                        /usr/sbin/getent group 240  >/dev/null    || groupadd -g 240 brltty 2>/dev/null
                        /usr/sbin/getent group 20150 >/dev/null   || groupadd -g 20150 arcvm-boot-notification-server 2>/dev/null
                        /usr/sbin/getent group 20189 >/dev/null   || groupadd -g 20189 arc-mojo-proxy 2>/dev/null
                        /usr/sbin/getent group 20152 >/dev/null   || groupadd -g 20152 arc-host-clock 2>/dev/null
                        /usr/sbin/getent group 608  >/dev/null    || groupadd -g 608 midis 2>/dev/null
                        /usr/sbin/getent group 415  >/dev/null    || groupadd -g 415 suzy-q 2>/dev/null
                        /usr/sbin/getent group 612  >/dev/null    || groupadd -g 612 ml-core 2>/dev/null
                        /usr/sbin/getent group 311  >/dev/null    || groupadd -g 311 fuse-archivemount 2>/dev/null
                        /usr/sbin/getent group 20137 >/dev/null   || groupadd -g 20137 crash 2>/dev/null
                        /usr/sbin/getent group 419  >/dev/null    || groupadd -g 419 crash-access 2>/dev/null
                        /usr/sbin/getent group 420  >/dev/null    || groupadd -g 420 crash-user-access 2>/dev/null
                        /usr/sbin/getent group 304  >/dev/null    || groupadd -g 304 fuse-drivefs 2>/dev/null
                        /usr/sbin/getent group 20215 >/dev/null   || groupadd -g 20215 regmond_senders 2>/dev/null
                        /usr/sbin/getent group 603  >/dev/null    || groupadd -g 603 arc-camera 2>/dev/null
                        /usr/sbin/getent group 20042 >/dev/null   || groupadd -g 20042 camera 2>/dev/null
                        /usr/sbin/getent group 208  >/dev/null    || groupadd -g 208 pkcs11 2>/dev/null
                        /usr/sbin/getent group 303  >/dev/null    || groupadd -g 303 policy-readers 2>/dev/null
                        /usr/sbin/getent group 20132 >/dev/null   || groupadd -g 20132 arc-keymasterd 2>/dev/null
                        /usr/sbin/getent group 605  >/dev/null    || groupadd -g 605 debugfs-access 2>/dev/null
                        /usr/sbin/getent group 222  >/dev/null    || groupadd -g 222 input 2>/dev/null
                        /usr/sbin/getent group portage >/dev/null || groupadd -g 250 portage 2>/dev/null
                        /usr/sbin/getent group steam >/dev/null   || groupadd -g 20001 steam 2>/dev/null
                        /usr/sbin/getent group render >/dev/null  || groupadd -g 989 render 2>/dev/null
                        /usr/sbin/getent group 238 >/dev/null     || groupadd -g 238 hidraw 2>/dev/null
                        /usr/sbin/getent group 213 >/dev/null     || groupadd -g 213 cros-disks 2>/dev/null

                        if id -u 1000 &>/dev/null; then
                            EXISTING_USER=\$(id -un 1000)
                            if [ \"\$EXISTING_USER\" != \"\$CHARD_USER\" ]; then
                                userdel -r \"\$EXISTING_USER\" 2>/dev/null || userdel \"\$EXISTING_USER\" 2>/dev/null || true
                            fi
                        fi
                        
                        if ! id \"\$CHARD_USER\" &>/dev/null; then
                            useradd -u 1000 -g 1000 -d \"/\$CHARD_HOME\" -M -s /bin/bash \"\$CHARD_USER\"
                        fi

                        usermod -aG chronos,wayland,arc-bridge,arc-keymintd,arc-sensor,android-everybody,audio,input,uinput,lp,video,bluetooth-audio,cras,usb,traced-producer,traced-consumer,chronos-access,brltty,arcvm-boot-notification-server,arc-mojo-proxy,arc-host-clock,midis,suzy-q,ml-core,fuse-archivemount,crash,crash-access,crash-user-access,fuse-drivefs,regmond_senders,arc-camera,camera,pkcs11,policy-readers,arc-keymasterd,debugfs-access,portage,steam,render,lp,input,hidraw,cros-disks \$CHARD_USER
                        
                        mkdir -p \"/\$CHARD_HOME\"
                        chown \$USER:\$USER \"/\$CHARD_HOME\"        
                        mkdir -p /etc/sudoers.d
                        chown root:root /etc/sudoers.d
                        chmod 755 /etc/sudoers.d
                        chown root:root /etc/sudoers.d/\$USER
                        chmod 440 /etc/sudoers.d/\$USER
                        chown root:root /usr/bin/sudo
                        chmod 4755 /usr/bin/sudo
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
echo "$CHARD_USER ALL=(ALL) NOPASSWD: ALL" | sudo tee $CHARD_ROOT/etc/sudoers.d/$CHARD_USER > /dev/null
echo "${MAGENTA}Passwordless sudo configured for $CHARD_USER ${RESET}"
ARCH=$(uname -m)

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
        VENDOR_ID=$(cat "$VENDOR_FILE" 2>/dev/null | tr '[:upper:]' '[:lower:]')
        case "$VENDOR_ID" in
            0x10de) GPU_TYPE="nvidia" ;;
            0x1002) GPU_TYPE="amd"    ;;
            0x8086) GPU_TYPE="intel"  ;;
        esac
    fi

    # Intel
    if [ "$GPU_TYPE" = "intel" ] || { [ "$GPU_TYPE" = "unknown" ] && [ -f "/sys/class/drm/card0/gt_max_freq_mhz" ]; }; then
        GPU_FREQ_PATH="/sys/class/drm/card0/gt_max_freq_mhz"
        GPU_MAX_FREQ=$(cat "$GPU_FREQ_PATH")
        GPU_TYPE="intel"
        echo "[*] Detected Intel GPU: max freq ${GPU_MAX_FREQ} MHz"
        return
    fi
    # NVIDIA / Nouveau
    if [ "$GPU_TYPE" = "nvidia" ]; then
        if command -v nvidia-smi &>/dev/null; then
            GPU_MAX_FREQ=$(nvidia-smi --query-gpu=clocks.max.gr \
                --format=csv,noheader,nounits 2>/dev/null | head -n1)
            GPU_FREQ_PATH="nvidia-smi"
        elif [ -f "/sys/class/drm/card0/gt_max_freq_mhz" ]; then
            GPU_FREQ_PATH="/sys/class/drm/card0/gt_max_freq_mhz"
            GPU_MAX_FREQ=$(cat "$GPU_FREQ_PATH")
        fi
        echo "[*] Detected NVIDIA GPU: max freq ${GPU_MAX_FREQ:-unknown} MHz"
        return
    fi

    # AMD 1
   for f in /sys/class/drm/card*/device/pp_od_clk_voltage; do
    [ -f "$f" ] || continue

    GPU_TYPE="amd"

    mapfile -t SCLK_LINES < <(grep -i '^sclk' "$f" 2>/dev/null)

    if [[ ${#SCLK_LINES[@]} -gt 0 ]]; then
        MAX_MHZ=$(
            printf '%s\n' "${SCLK_LINES[@]}" |
            sed -n 's/.*\([0-9]\+\)[Mm][Hh][Zz].*/\1/p' |
            sort -nr |
            head -n1
        )

        GPU_MAX_FREQ="$MAX_MHZ"
        GPU_FREQ_PATH="$f"

        echo "[*] Detected AMD GPU: max freq ${GPU_MAX_FREQ} MHz"
        return
    fi
done
                

    # AMD 2
    if [ -f "/sys/class/drm/card0/device/pp_dpm_sclk" ]; then
        GPU_TYPE="amd"
        PP_DPM_SCLK="/sys/class/drm/card0/device/pp_dpm_sclk"
        GPU_MAX_FREQ=$(grep -oi '[0-9]\+mhz' "$PP_DPM_SCLK" | grep -oi '[0-9]\+' | sort -nr | head -n1)
        GPU_FREQ_PATH="$PP_DPM_SCLK"
        echo "[*] Detected AMD GPU (pp_dpm): max freq ${GPU_MAX_FREQ} MHz"
        return
    fi

    # Mediatek
    if [[ -d /sys/class/drm ]]; then
        if grep -qi "mediatek" /sys/class/drm/*/device/uevent 2>/dev/null; then
            GPU_TYPE="mediatek"
            echo "[*] Detected MediaTek GPU"
            return
        elif grep -qi "vivante" /sys/class/drm/*/device/uevent 2>/dev/null; then
            GPU_TYPE="vivante"
            echo "[*] Detected Vivante GPU"
            return
        elif grep -qi "asahi" /sys/class/drm/*/device/uevent 2>/dev/null; then
            GPU_TYPE="asahi"
            echo "[*] Detected Asahi GPU"
            return
        elif grep -qi "panfrost" /sys/class/drm/*/device/uevent 2>/dev/null; then
            GPU_TYPE="mali"
            echo "[*] Detected Mali/Panfrost GPU"
            return
        fi
    fi

    # Mali
    for d in /sys/class/devfreq/*; do
        if grep -qi 'mali' <<< "$d" || grep -qi 'gpu' <<< "$d"; then
            if [ -f "$d/max_freq" ]; then
                GPU_FREQ_PATH="$d/max_freq"
                GPU_MAX_FREQ=$(cat "$GPU_FREQ_PATH")
                GPU_TYPE="mali"
                echo "[*] Detected Mali GPU via devfreq: max freq ${GPU_MAX_FREQ} Hz"
                return
            elif [ -f "$d/available_frequencies" ]; then
                GPU_FREQ_PATH="$d/available_frequencies"
                GPU_MAX_FREQ=$(tr ' ' '\n' < "$GPU_FREQ_PATH" | sort -nr | head -n1)
                GPU_TYPE="mali"
                echo "[*] Detected Mali GPU via devfreq: max freq ${GPU_MAX_FREQ} Hz"
                return
            fi
        fi
    done

    # Adreno
    if [ -d "/sys/class/kgsl/kgsl-3d0" ]; then
        if [ -f "/sys/class/kgsl/kgsl-3d0/max_gpuclk" ]; then
            GPU_FREQ_PATH="/sys/class/kgsl/kgsl-3d0/max_gpuclk"
            GPU_MAX_FREQ=$(cat "$GPU_FREQ_PATH")
            GPU_TYPE="adreno"
            echo "[*] Detected Adreno GPU: max freq ${GPU_MAX_FREQ} Hz"
            return
        elif [ -f "/sys/class/kgsl/kgsl-3d0/gpuclk" ]; then
            GPU_FREQ_PATH="/sys/class/kgsl/kgsl-3d0/gpuclk"
            GPU_MAX_FREQ=$(cat "$GPU_FREQ_PATH")
            GPU_TYPE="adreno"
            echo "[*] Detected Adreno GPU: max freq ${GPU_MAX_FREQ} Hz"
            return
        fi
    fi

    GPU_TYPE="unknown"
    echo "[!] GPU type unknown"
}
detect_gpu_freq
GPU_VENDOR="$GPU_TYPE"


case "$ARCH" in
    x86_64)
        case "$GPU_VENDOR" in
            amd)
                CONFIG_DRM_AMDGPU=y
                CONFIG_DRM_I915=n
                CONFIG_DRM_NOUVEAU=n
                CONFIG_LAVAPIPE=n
                CONFIG_KVM_INTEL=n
                CONFIG_KVM_AMD=y
                ;;
            intel)
                CONFIG_DRM_AMDGPU=n
                CONFIG_DRM_I915=y
                CONFIG_DRM_NOUVEAU=n
                CONFIG_LAVAPIPE=n
                CONFIG_KVM_INTEL=y
                CONFIG_KVM_AMD=n
				CONFIG_VIDEO_HI556=m
				CONFIG_VIDEO_INTEL_IPU6_ISYS=m
				CONFIG_INTEL_SKL_INT3472=m
                ;;
            nvidia)
                CONFIG_DRM_AMDGPU=n
                CONFIG_DRM_I915=n
                CONFIG_DRM_NOUVEAU=y
                CONFIG_LAVAPIPE=n
                CONFIG_KVM_INTEL=n
                CONFIG_KVM_AMD=n
                ;;
            *)
                CONFIG_DRM_AMDGPU=n
                CONFIG_DRM_I915=n
                CONFIG_DRM_NOUVEAU=n
                CONFIG_LAVAPIPE=y
                CONFIG_KVM_INTEL=n
                CONFIG_KVM_AMD=n
                ;;
        esac

sudo tee "$CHARD_ROOT/usr/src/linux/enable_features.cfg" > /dev/null <<EOF
CONFIG_SWAP=y
CONFIG_DRM=y
CONFIG_SWAPFILESYSTEM=y
CONFIG_ZRAM=y
CONFIG_BLK_DEV_RAM=y
CONFIG_MMU=y
CONFIG_ZRAM_WRITEBACK=y
CONFIG_CGROUP_SWAP=y 
CONFIG_PROC_FS=y
CONFIG_SYSFS=y
CONFIG_TMPFS=y
CONFIG_TMPFS_POSIX_ACL=y
CONFIG_DEVTMPFS=y
CONFIG_DEVTMPFS_MOUNT=y
CONFIG_DRM_I915=$CONFIG_DRM_I915
CONFIG_DRM_AMDGPU=$CONFIG_DRM_AMDGPU
CONFIG_DRM_NOUVEAU=$CONFIG_DRM_NOUVEAU
CONFIG_LAVAPIPE=$CONFIG_LAVAPIPE
CONFIG_NAMESPACES=y
CONFIG_USER_NS=y
CONFIG_UIDGID_STRICT_TYPE_CHECKS=y
CONFIG_PROC_CHILDREN=y
CONFIG_MULTIUSER=y
CONFIG_UID_MAP=y
CONFIG_PID_NS=y
CONFIG_NET_NS=y
CONFIG_IPC_NS=y
CONFIG_MNT_NS=y
CONFIG_UTS_NS=y
CONFIG_KEYS_NS=y
CONFIG_CGROUP_NS=y
CONFIG_SECCOMP=y
CONFIG_SECCOMP_FILTER=y
CONFIG_BPF=y
CONFIG_BPF_SYSCALL=y
CONFIG_BPF_JIT=y
CONFIG_CGROUP_BPF=y
CONFIG_FHANDLE=y
CONFIG_FANOTIFY=y
CONFIG_EPOLL=y
CONFIG_INOTIFY_USER=y
CONFIG_NET=y
CONFIG_FUSE_FS=y
CONFIG_EXT4_FS=y
CONFIG_EXT4_USE_FOR_EXT2=y
CONFIG_FS_POSIX_ACL=y
CONFIG_FS_SECURITY=y
CONFIG_CRYPTO_USER_API_HASH=y
CONFIG_CRYPTO_SHA1=y
CONFIG_CRYPTO_SHA256=y
CONFIG_CRYPTO_SHA512=y
CONFIG_KEY_DH_OPERATIONS=y
CONFIG_VIDEO_DEV=y
CONFIG_DRM_GEM_SHMEM_HELPER=y
CONFIG_KVM=y
CONFIG_KVM_INTEL=$CONFIG_KVM_INTEL
CONFIG_KVM_AMD=$CONFIG_KVM_AMD
CONFIG_TUN=y
CONFIG_ARM_MALI=n
CONFIG_DRM_ROCKCHIP=n
CONFIG_DRM_ARM_DC=n
CONFIG_DRM_VIRTIO_GPU=y
CONFIG_VIRTIO_MMIO=y
CONFIG_VIRTIO_PCI=y
CONFIG_DRM_SCHED=y
CONFIG_DRM_SCHED_JOB=y
CONFIG_DRM_SCHED_ENTITY=y
CONFIG_DRM_SCHED_FENCE=y
CONFIG_ANDROID=y
CONFIG_ANDROID_BINDER_IPC=m
CONFIG_ANDROID_BINDERFS=n
CONFIG_ANDROID_BINDER_DEVICES="binder,hwbinder,vndbinder"
CONFIG_NETFILTER_XT_TARGET_CHECKSUM=y
CONFIG_NF_NAT=y
CONFIG_IP_NF_NAT=y
CONFIG_IP_NF_IPTABLES=y
CONFIG_IP_NF_TARGET_MASQUERADE=y
CONFIG_NF_CONNTRACK=y
CONFIG_BRIDGE=y
CONFIG_BRIDGE_NF_EBTABLES=y
CONFIG_MEDIA_SUPPORT=y
CONFIG_MEDIA_CONTROLLER=y
CONFIG_V4L_PLATFORM_DRIVERS=y
CONFIG_IPU_BRIDGE=y
CONFIG_HID=y
CONFIG_HID_GENERIC=y
CONFIG_USB_HID=y
CONFIG_INPUT_EVDEV=y
CONFIG_INPUT_TABLET=y
CONFIG_I2C_HID=m
CONFIG_I2C_HID_ACPI=m
CONFIG_HID_MULTITOUCH=m
CONFIG_DRM_VMWG=m
CONFIG_BT=m
CONFIG_HID=m
CONFIG_INPUT=m
EOF
        ;;
    aarch64)
        case "$GPU_VENDOR" in
            mali)
                CONFIG_DRM_MALI=y
                CONFIG_DRM_ROCKCHIP=n
                CONFIG_DRM_ARM_DC=n
                CONFIG_DRM_MSM=n
                CONFIG_DRM_ETNAVIV=n
                CONFIG_LAVAPIPE=n
                CONFIG_DRM_MEDIATEK=n
                CONFIG_DRM_MEDIATEK_HDMI=n
                CONFIG_MEDIATEK_CMDQ=n
                CONFIG_MTK_CMDQ_MBOX=n
                CONFIG_MTK_IOMMU=n
                CONFIG_DRM_PANFROST=y
                ;;
            adreno)
                CONFIG_DRM_MALI=n
                CONFIG_DRM_ROCKCHIP=n
                CONFIG_DRM_ARM_DC=n
                CONFIG_DRM_MSM=y
                CONFIG_DRM_ETNAVIV=n
                CONFIG_LAVAPIPE=n
                CONFIG_DRM_MEDIATEK=n
                CONFIG_DRM_MEDIATEK_HDMI=n
                CONFIG_MEDIATEK_CMDQ=n
                CONFIG_MTK_CMDQ_MBOX=n
                CONFIG_MTK_IOMMU=n
                CONFIG_DRM_PANFROST=y
                ;;
            mediatek)
                CONFIG_DRM_MALI=n
                CONFIG_DRM_ROCKCHIP=n
                CONFIG_DRM_ARM_DC=n
                CONFIG_DRM_MSM=n
                CONFIG_DRM_ETNAVIV=n
                CONFIG_LAVAPIPE=n
                CONFIG_DRM_MEDIATEK=y
                CONFIG_DRM_MEDIATEK_HDMI=y
                CONFIG_MEDIATEK_CMDQ=y
                CONFIG_MTK_CMDQ_MBOX=y
                CONFIG_MTK_IOMMU=y
                CONFIG_DRM_PANFROST=y
                ;;
            vivante)
                CONFIG_DRM_MALI=n
                CONFIG_DRM_ROCKCHIP=n
                CONFIG_DRM_ARM_DC=n
                CONFIG_DRM_MSM=n
                CONFIG_DRM_ETNAVIV=y
                CONFIG_LAVAPIPE=n
                CONFIG_DRM_MEDIATEK=n
                CONFIG_DRM_MEDIATEK_HDMI=n
                CONFIG_MEDIATEK_CMDQ=n
                CONFIG_MTK_CMDQ_MBOX=n
                CONFIG_MTK_IOMMU=n
                CONFIG_DRM_PANFROST=n
                ;;
            *)
                CONFIG_DRM_MALI=n
                CONFIG_DRM_ROCKCHIP=n
                CONFIG_DRM_ARM_DC=n
                CONFIG_DRM_MSM=n
                CONFIG_DRM_ETNAVIV=n
                CONFIG_LAVAPIPE=y
                CONFIG_DRM_MEDIATEK=n
                CONFIG_DRM_MEDIATEK_HDMI=n
                CONFIG_MEDIATEK_CMDQ=n
                CONFIG_MTK_CMDQ_MBOX=n
                CONFIG_MTK_IOMMU=n
                CONFIG_DRM_PANFROST=n
                ;;
        esac
        
sudo tee "$CHARD_ROOT/usr/src/linux/enable_features.cfg" > /dev/null <<EOF
CONFIG_SWAP=y
CONFIG_DRM=y
CONFIG_DRM_FBDEV_EMULATION=y
CONFIG_DRM_KMS_HELPER=y
CONFIG_SWAPFILESYSTEM=y
CONFIG_ZRAM=y
CONFIG_BLK_DEV_RAM=y
CONFIG_MMU=y
CONFIG_ZRAM_WRITEBACK=y
CONFIG_CGROUP_SWAP=y 
CONFIG_PROC_FS=y
CONFIG_SYSFS=y
CONFIG_DRM_MALI=$CONFIG_DRM_MALI
CONFIG_DRM_ROCKCHIP=$CONFIG_DRM_ROCKCHIP
CONFIG_DRM_ARM_DC=$CONFIG_DRM_ARM_DC
CONFIG_DRM_MSM=$CONFIG_DRM_MSM
CONFIG_DRM_ETNAVIV=$CONFIG_DRM_ETNAVIV
CONFIG_DRM_AMDGPU=n
CONFIG_DRM_I915=n
CONFIG_DRM_NOUVEAU=n
CONFIG_LAVAPIPE=$CONFIG_LAVAPIPE
CONFIG_TMPFS=y
CONFIG_TMPFS_POSIX_ACL=y
CONFIG_DEVTMPFS=y
CONFIG_DEVTMPFS_MOUNT=y
CONFIG_NAMESPACES=y
CONFIG_USER_NS=y
CONFIG_UIDGID_STRICT_TYPE_CHECKS=y
CONFIG_PROC_CHILDREN=y
CONFIG_MULTIUSER=y
CONFIG_UID_MAP=y
CONFIG_PID_NS=y
CONFIG_NET_NS=y
CONFIG_IPC_NS=y
CONFIG_MNT_NS=y
CONFIG_UTS_NS=y
CONFIG_KEYS_NS=y
CONFIG_CGROUP_NS=y
CONFIG_SECCOMP=y
CONFIG_SECCOMP_FILTER=y
CONFIG_BPF=y
CONFIG_BPF_SYSCALL=y
CONFIG_BPF_JIT=y
CONFIG_CGROUP_BPF=y
CONFIG_FHANDLE=y
CONFIG_FANOTIFY=y
CONFIG_EPOLL=y
CONFIG_INOTIFY_USER=y
CONFIG_NET=y
CONFIG_FUSE_FS=y
CONFIG_EXT4_FS=y
CONFIG_EXT4_USE_FOR_EXT2=y
CONFIG_FS_POSIX_ACL=y
CONFIG_FS_SECURITY=y
CONFIG_CRYPTO_USER_API_HASH=y
CONFIG_CRYPTO_SHA1=y
CONFIG_CRYPTO_SHA256=y
CONFIG_CRYPTO_SHA512=y
CONFIG_KEY_DH_OPERATIONS=y
CONFIG_VIDEO_DEV=y
CONFIG_KVM=y
CONFIG_KVM_ARM_HOST=y
CONFIG_TUN=y
CONFIG_DRM_MEDIATEK=$CONFIG_DRM_MEDIATEK
CONFIG_DRM_MEDIATEK_HDMI=$CONFIG_DRM_MEDIATEK_HDMI
CONFIG_MEDIATEK_CMDQ=$CONFIG_MEDIATEK_CMDQ
CONFIG_MTK_CMDQ_MBOX=$CONFIG_MTK_CMDQ_MBOX
CONFIG_MTK_IOMMU=$CONFIG_MTK_IOMMU
CONFIG_DEVFREQ_THERMAL=y
CONFIG_DEVFREQ_GOV_SIMPLE_ONDEMAND=y
CONFIG_DRM_GEM_SHMEM_HELPER=y
CONFIG_DRM_VIRTIO_GPU=y
CONFIG_VIRTIO_MMIO=y
CONFIG_VIRTIO_PCI=y
CONFIG_DRM_SCHED=y
CONFIG_DRM_SCHED_JOB=y
CONFIG_DRM_SCHED_ENTITY=y
CONFIG_DRM_SCHED_FENCE=y
CONFIG_ANDROID=y
CONFIG_ANDROID_BINDER_IPC=m
CONFIG_ANDROID_BINDERFS=n
CONFIG_ANDROID_BINDER_DEVICES="binder,hwbinder,vndbinder"
CONFIG_NETFILTER_XT_TARGET_CHECKSUM=y
CONFIG_NF_NAT=y
CONFIG_IP_NF_NAT=y
CONFIG_IP_NF_IPTABLES=y
CONFIG_IP_NF_TARGET_MASQUERADE=y
CONFIG_NF_CONNTRACK=y
CONFIG_BRIDGE=y
CONFIG_BRIDGE_NF_EBTABLES=y
CONFIG_DRM_VMWG=m
CONFIG_BT=m
CONFIG_HID=m
CONFIG_INPUT=m
EOF
        ;;
    *)
        echo "${RED}Unknown architecture: $ARCH${RESET}"
        exit 1
        ;;
esac

if [[ -f /etc/lsb-release ]]; then
    BOARD_NAME=$(grep '^CHROMEOS_RELEASE_BOARD=' /etc/lsb-release 2>/dev/null | cut -d= -f2)
    BOARD_NAME=${BOARD_NAME:-$(crossystem board 2>/dev/null || crossystem hwid 2>/dev/null || echo "root")}
else
    BOARD_NAME=$(hostnamectl 2>/dev/null | awk -F: '/Chassis/ {print $2}' | xargs)
    BOARD_NAME=${BOARD_NAME:-$(uname -n)}
fi

BOARD_NAME=${BOARD_NAME%%-*}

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

WAYLAND_CONF_DIR="$CHARD_ROOT/etc/profile.d"
sudo mkdir -p "$WAYLAND_CONF_DIR"

WAYLAND_CONF_FILE="$WAYLAND_CONF_DIR/wayland_gpu.sh"
sudo tee "$WAYLAND_CONF_FILE" > /dev/null <<EOF
#!/bin/sh
# Wayland GPU environment setup for Chard
EOF

case "$GPU_TYPE" in
    intel)
        DRIVER="iris"
        echo "export MESA_LOADER_DRIVER_OVERRIDE='iris i965 i915'" | sudo tee -a "$WAYLAND_CONF_FILE" > /dev/null
        ;;
    amd)
        DRIVER="radeonsi"
        echo "export MESA_LOADER_DRIVER_OVERRIDE='radeonsi r600'" | sudo tee -a "$WAYLAND_CONF_FILE" > /dev/null
        ;;
    nvidia)
        DRIVER="nouveau"
        echo "export MESA_LOADER_DRIVER_OVERRIDE='nouveau nvk'" | sudo tee -a "$WAYLAND_CONF_FILE" > /dev/null
        ;;
    mali)
        DRIVER="panfrost"
        echo "export MESA_LOADER_DRIVER_OVERRIDE='panfrost lima'" | sudo tee -a "$WAYLAND_CONF_FILE" > /dev/null
        ;;
    adreno)
        DRIVER="freedreno"
        echo "export MESA_LOADER_DRIVER_OVERRIDE='freedreno'" | sudo tee -a "$WAYLAND_CONF_FILE" > /dev/null
        ;;
   mediatek)
        DRIVER="panfrost"
        sudo tee -a "$WAYLAND_CONF_FILE" > /dev/null <<'EOF'
export DRIVER="panfrost"
export MESA_LOADER_DRIVER_OVERRIDE=panfrost,lima
export MALI_PLATFORM_CONFIG=/etc/mali_platform.conf
EOF
    ;;

    vivante)
        DRIVER="etnaviv"
        echo "export MESA_LOADER_DRIVER_OVERRIDE='etnaviv'" | sudo tee -a "$WAYLAND_CONF_FILE" > /dev/null
        ;;
    *)
        DRIVER="llvmpipe"
        echo "export LIBGL_ALWAYS_SOFTWARE=1" | sudo tee -a "$WAYLAND_CONF_FILE" > /dev/null
        echo "export MESA_LOADER_DRIVER_OVERRIDE='llvmpipe'" | sudo tee -a "$WAYLAND_CONF_FILE" > /dev/null
        if [[ "$ARCH" == "x86_64" ]]; then
            echo "export VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json" | sudo tee -a "$WAYLAND_CONF_FILE" > /dev/null
        fi
        ;;
esac

if [[ -f /etc/lsb-release ]]; then
    BOARD_NAME=$(grep '^CHROMEOS_RELEASE_BOARD=' /etc/lsb-release 2>/dev/null | cut -d= -f2)
    BOARD_NAME=${BOARD_NAME:-$(crossystem board 2>/dev/null || crossystem hwid 2>/dev/null || echo "root")}
else
    BOARD_NAME=$(hostnamectl 2>/dev/null | awk -F: '/Chassis/ {print $2}' | xargs)
    BOARD_NAME=${BOARD_NAME:-$(uname -n)}
fi

BOARD_NAME=${BOARD_NAME%%-*}

if grep -q "CHROMEOS_RELEASE" /etc/lsb-release 2>/dev/null; then
    XDG_RUNTIME_VALUE='export XDG_RUNTIME_DIR="$ROOT/run/chrome"'
else
    XDG_RUNTIME_VALUE='export XDG_RUNTIME_DIR="$ROOT/run/user/1000"'
fi

sudo sed -i "/# <<< CHARD_XDG_RUNTIME_DIR >>>/,/# <<< END CHARD_XDG_RUNTIME_DIR >>>/c\
# <<< CHARD_XDG_RUNTIME_DIR >>>\n${XDG_RUNTIME_VALUE}\n# <<< END CHARD_XDG_RUNTIME_DIR >>>" \
"$CHARD_ROOT/$CHARD_HOME/.bashrc"

sudo sed -i "/# <<< CHARD_XDG_RUNTIME_DIR >>>/,/# <<< END CHARD_XDG_RUNTIME_DIR >>>/c\
# <<< CHARD_XDG_RUNTIME_DIR >>>\n${XDG_RUNTIME_VALUE}\n# <<< END CHARD_XDG_RUNTIME_DIR >>>" \
"$CHARD_ROOT/bin/chard_sommelier"

echo "export SOMMELIER_USE_WAYLAND=1" | sudo tee -a "$WAYLAND_CONF_FILE" > /dev/null
sudo chmod +x "$WAYLAND_CONF_FILE"

PULSEHOME="$CHARD_ROOT/$CHARD_HOME/.config/pulse"
sudo mkdir -p "$PULSEHOME"
sudo tee "${PULSEHOME}/default.pa" > /dev/null <<'EOF'
#!/usr/bin/pulseaudio -nF
# Copyright (c) 2016 The crouton Authors. All rights reserved.
.include /etc/pulse/default.pa
load-module module-alsa-sink device=cras sink_name=cras-sink
load-module module-alsa-source device=cras source_name=cras-source
set-default-sink cras-sink
set-default-source cras-source
EOF
    
sudo chown -R 1000:1000 "${PULSEHOME}"
sudo chown 1000:1000 $CHARD_ROOT/$CHARD_HOME/.bashrc  

if [ -x "/usr/local/bin/powercontrol" ] && \
	[ -d "/home/chronos/user/MyFiles/Downloads/ChromeOS_PowerControl_Config" ]; then
	sudo -E curl -fsSL "https://raw.githubusercontent.com/shadowed1/ChromeOS_PowerControl/main/gui.py" -o "$CHARD_ROOT/bin/powercontrol-gui" 2>/dev/null
	sudo chmod +x "$CHARD_ROOT/bin/powercontrol-gui" 2>/dev/null
fi
                
source "$CHARD_ROOT/.chardrc"
sudo mkdir -p $CHARD_ROOT/usr/local/bubblepatch/bin 2>/dev/null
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

sudo chmod +x $CHARD_ROOT/usr/local/bubblepatch/bin/uname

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

# Put your fun stuff here.
EOF
    sudo chown "$CHARD_USER:$CHARD_USER" "$CHRONOS_RC"
    echo "${GREEN}Created $CHRONOS_RC - Add your .bashrc entries here! ${RESET}"
else
    echo "${CYAN}Skipping $CHRONOS_RC - Already exists."
fi

CHROMEOS_BASHRC="/home/chronos/user/.bashrc"
if [ -f "$CHROMEOS_BASHRC" ]; then
    CHROME_MILESTONE=$(grep '^CHROMEOS_RELEASE_CHROME_MILESTONE=' /etc/lsb-release | cut -d'=' -f2)
    echo "$CHROME_MILESTONE" | sudo tee "$CHARD_ROOT/.chard_chrome" > /dev/null
    sudo ln -s $CHARD_ROOT/usr/bin/xkbcomp /usr/bin/xkbcomp 2>/dev/null
fi

sudo cp /etc/asound.conf $CHARD_ROOT/etc 2>/dev/null

if [ -f "$CHROMEOS_BASHRC" ]; then
    CHROME_MILESTONE=$(grep '^CHROMEOS_RELEASE_CHROME_MILESTONE=' /etc/lsb-release | cut -d'=' -f2)
    echo "$CHROME_MILESTONE" | sudo tee "$CHARD_ROOT/.chard_chrome" > /dev/null
fi

if [ -d "/home/chronos/user/MyFiles/Downloads" ]; then
    mkdir -p /home/chronos/user/MyFiles/Downloads/..chard_icons >/dev/null 2>&1
    sleep 0.2
    curl -fsSL "https://raw.githubusercontent.com/shadowed1/Chard/main/bin/chard_bridge_daemon.sh"            -o "/home/chronos/user/MyFiles/Downloads/..chard_icons/chard_bridge_daemon" 2>/dev/null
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
	sudo
    sudo chmod +x "/home/chronos/user/MyFiles/Downloads/.chard_icons/chard_bridge_daemon"
    vmc share termina Downloads/.chard_icons 2>/dev/null
fi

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

###########################################
# Chariot
###########################################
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
		U_HASH="$(sudo dbus-send --system --print-reply --dest=org.chromium.SessionManager /org/chromium/SessionManager org.chromium.SessionManagerInterface.RetrievePrimarySession | awk -F '"' '/string / {print $2}' | sed -n '2p')"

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
#$CHARD_ROOT/bin/chard_preload
sudo cp $CHARD_ROOT/usr/bin/bindfs /usr/local/bin/chard_bindfs 2>/dev/null
sudo chmod +x /usr/local/bin/chard_bindfs 2>/dev/null
$CHARD_ROOT/bin/chard_shortcut 2>/dev/null
sudo pkill -9 -f '[v]irgl_test_server' 2>/dev/null
sudo $CHARD_ROOT/usr/bin/killall -9 virgl_test_server 2>/dev/null
sudo rm -f /run/chrome/virgl_test_server 2>/dev/null
sudo mv "$CHARD_ROOT/usr/bin/reboot" "$CHARD_ROOT/$CHARD_HOME/.reboot.bak" 2>/dev/null
show_progress
echo "${GREEN}[+] Chard Root is ready! To use, open a new shell and run: ${BOLD}chard root${RESET}${GREEN} or ${BOLD}cr${RESET}. "
CHROMEOS_BASHRC="/home/chronos/user/.bashrc"
if [ -f "$CHROMEOS_BASHRC" ]; then
    echo "${YELLOW}[!] ChromeOS devices might need to reboot before proceeding. ${RESET}"
fi
echo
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
