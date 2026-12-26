    #!/bin/bash
    RED=$'\033[31m'
    GREEN=$'\033[32m'
    YELLOW=$'\033[33m'
    BLUE=$'\033[34m'
    MAGENTA=$'\033[35m'
    CYAN=$'\033[36m'
    BOLD=$'\033[1m'
    RESET=$'\033[0m'


    _add_chrome_dev_flag() {
        local conf="$1"
        local entry="$2"
        local flag="${entry%%=*}"
        local feat="${entry#*=}"
        if ! grep -qE "^${flag}=([^,]*,)*${feat}([,:<]|$)" "$conf"; then
            [ -s "$conf" ] && [ "$(tail -c 1 "$conf" | wc -l)" -eq 0 ] && printf '\n' | sudo tee -a "$conf" >/dev/null
            printf '%s\n' "$entry" | sudo tee -a "$conf" >/dev/null
            #echo "${MAGENTA}Added ${entry} to ${conf}${RESET}"
            return 0
        else
            #echo "${MAGENTA}Already configured in ${conf}: ${entry}${RESET}"
            return 1
        fi
    }

    _remove_chrome_dev_flag() {
        local conf="$1"
        local entry="$2"
        local flag="${entry%%=*}"
        local feat="${entry#*=}"
        if grep -qE "^${flag}=([^,]*,)*${feat}([,:<]|$)" "$conf"; then
            local tmp
            tmp=$(mktemp) || return 1
            if awk -v flag="$flag" -v feat="$feat" '
                index($0, flag "=") == 1 {
                    val = substr($0, length(flag) + 2)
                    n = split(val, parts, ",")
                    kept = ""
                    for (i = 1; i <= n; i++) {
                        tok = parts[i]
                        sub(/[:<].*$/, "", tok)
                        if (tok != feat) {
                            kept = (kept == "" ? parts[i] : kept "," parts[i])
                        }
                    }
                    if (kept != "") print flag "=" kept
                    next
                }
                { print }
            ' "$conf" > "$tmp"; then
                sudo tee "$conf" < "$tmp" >/dev/null
                rm -f "$tmp"
                echo "${YELLOW}Removed ${entry} from ${conf}${RESET}"
                return 0
            fi
            rm -f "$tmp"
        fi
        return 1
    }

    chard_boot_setup() {
        local TEST_FILE="/etc/init/.boot_test"
        local CHROMEOS_BASHRC="/home/chronos/user/.bashrc"
        local ASH_SWITCHES="/run/chromeos-config/v1/ui/serialized-ash-switches"
        local CHROME_DEV_CONF="/etc/chrome_dev.conf"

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
        echo "${MAGENTA}Rootfs is writable (rootfs verification disabled).${RESET}"
        echo ""

        local enable_chard_boot=0
        while true; do
			echo "${GREEN}╔════════════════════════════════════════════════════════════════════════════════════════════════╗${RESET}"
            read -rp "  ${GREEN}${BOLD}Start Chard automatically on boot? Enter counts as yes! ${RESET}${BOLD}(Y/n): ${RESET}" confirm
            case "$confirm" in
                [Yy]* | "")
                    echo "  ${GREEN}Chard startup enabled.${RESET}"
                    enable_chard_boot=1
                    sleep 0.1
                    break
                    ;;
                [Nn]*)
                    echo "  ${BLUE}Skipping boot setup.${RESET}"
                    sudo rm -f /etc/init/chard.conf 2>/dev/null
                    echo ""
                    break
                    ;;
                *)
                    echo "  ${RED}Please answer Y/n.${RESET}"
                    echo ""
                    ;;
            esac
        done
    
        if [ "$enable_chard_boot" -eq 1 ]; then
            sudo curl -fsSL "https://raw.githubusercontent.com/shadowed1/Chard/main/bin/chard.conf" -o "/etc/init/chard.conf"
            sleep 0.05
            if [ $? -ne 0 ] || [ ! -s "/etc/init/chard.conf" ]; then
                echo ""
                echo "  ${RED}Failed to download chard.conf${RESET}"
                echo ""
                return 1
            fi
			
            sudo chmod 644 /etc/init/chard.conf
            sudo initctl reload-configuration 2>/dev/null
		echo "${GREEN}╚════════════════════════════════════════════════════════════════════════════════════════════════╝${RESET}"

            if vmc list 2>/dev/null | grep -q "^termina\b.*baguette"; then
                echo ""
                while true; do
					echo "${BLUE}╔════════════════════════════════════════════════════════════════════════════════════════════════╗${RESET}"
                    read -rp "  ${CYAN}${BOLD}Start Crostini automatically on boot for shortcut support? Enter counts as yes! ${RESET}${BOLD}(Y/n): ${RESET}" baguette_confirm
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
                            echo "  ${CYAN}Crostini startup enabled (120s delay after login for safety).${RESET}"
                            break
                            ;;
                        [Nn]*)
                            echo "  ${BLUE}Skipping Crostini boot setup.${RESET}"
                            sudo rm -f /etc/init/chard_baguette.conf 2>/dev/null
                            break
                            ;;
                        *)
                            echo "  ${RED}Please answer Y/n.${RESET}"
                            ;;
                    esac
                done
            fi
        fi
		echo "${BLUE}╚════════════════════════════════════════════════════════════════════════════════════════════════╝${RESET}"

    	echo
		echo "${MAGENTA}╔════════════════════════════════════════════════════════════════════════════════════════════════╗${RESET}"

        # VRR / Refresh Rate setup (only prompt on supported hardware)
        if [ -f "$CHROME_DEV_CONF" ]; then
            local has_vrr=0
            local has_seamless=0
            local vrr_conns=""
            local chrome_dev_changed=0
    
            if command -v modetest >/dev/null 2>&1; then
                vrr_conns=$(modetest -c 2>/dev/null | awk '
                    /^[0-9]+[[:space:]]+[0-9]+[[:space:]]+connected[[:space:]]+/ { conn=$4; in_conn=1; in_vrr=0; next }
                    /^[0-9]+[[:space:]]+[0-9]+[[:space:]]+(disconnected|unknown)[[:space:]]+/ { in_conn=0; in_vrr=0; next }
                    in_conn && /[[:space:]]vrr_capable:/ { in_vrr=1; next }
                    in_conn && in_vrr && /^[[:space:]]*value:[[:space:]]*1([[:space:]]|$)/ { out = (out ? out ", " : "") conn; in_vrr=0; next }
                    in_conn && in_vrr && /^[[:space:]]*value:/ { in_vrr=0; next }
                    END { print out }
                ')
            fi
    
            if [ -n "$vrr_conns" ]; then
                has_vrr=1
                #echo "  ${MAGENTA}Detected VRR-capable display(s): ${BOLD}${vrr_conns}${RESET}"
            elif [ -f "$ASH_SWITCHES" ] && grep -q "VariableRefreshRateAvailable" "$ASH_SWITCHES"; then
                has_vrr=1
                #echo "  ${MAGENTA}VRR support detected via ChromeOS config (VariableRefreshRateAvailable).${RESET}"
            fi
    
            if [ -f "$ASH_SWITCHES" ] && grep -q "SeamlessRefreshRateSwitching" "$ASH_SWITCHES"; then
                has_seamless=1
                #echo "  ${MAGENTA}SeamlessRefreshRateSwitching enabled in ChromeOS config.${RESET}"
            fi
    
            if [ "$has_vrr" -eq 1 ]; then
                while true; do
                    read -rp "  ${MAGENTA}${BOLD}Enable Variable Refresh Rate (VRR)? Enter counts as yes! ${RESET}${BOLD}(Y/n): ${RESET}" vrr_confirm
                    case "$vrr_confirm" in
                        [Yy]* | "")
                            if _add_chrome_dev_flag "$CHROME_DEV_CONF" "--enable-features=EnableVariableRefreshRateAlwaysOn"; then
                                chrome_dev_changed=1
                            fi
                            break
                            ;;
                        [Nn]*)
                            if _remove_chrome_dev_flag "$CHROME_DEV_CONF" "--enable-features=EnableVariableRefreshRateAlwaysOn"; then
                                chrome_dev_changed=1
                            fi
                            echo "${MAGENTA}Skipping VRR setup.${RESET}"
                            break
                            ;;
                        *)
                            echo "${RED}Please answer Y/n.${RESET}"
                            ;;
                    esac
                done
            fi
    		
            if [ "$has_seamless" -eq 1 ]; then
                while true; do
                    read -rp "  ${MAGENTA}${BOLD}Allow maximum refresh rate on battery? Can impact battery life. Enter counts as yes! ${RESET}${BOLD}(Y/n): ${RESET}" seamless_confirm
                    case "$seamless_confirm" in
                        [Yy]* | "")
                            if _add_chrome_dev_flag "$CHROME_DEV_CONF" "--disable-features=SeamlessRefreshRateSwitching"; then
                                chrome_dev_changed=1
                            fi
                            break
                            ;;
                        [Nn]*)
                            if _remove_chrome_dev_flag "$CHROME_DEV_CONF" "--disable-features=SeamlessRefreshRateSwitching"; then
                                chrome_dev_changed=1
                            fi
                            echo "  ${MAGENTA}Skipping Seamless Refresh Rate Switching override.${RESET}"
                            break
                            ;;
                        *)
                            echo "${RED}Please answer Y/n.${RESET}"
                            ;;
                    esac
                done
            fi

            if [ "$chrome_dev_changed" -eq 1 ]; then
                echo "${RED}Reboot required for VRR / refresh rate changes to take effect.${RESET}"
            fi
        fi
		echo "${MAGENTA}╚════════════════════════════════════════════════════════════════════════════════════════════════╝${RESET}"
		echo
		echo "${RED}╔════════════════════════════════════════════════════════════════════════════════════════════════╗${RESET}"
        echo "${RED}║${RESET}                 ${YELLOW}Run: ${BOLD}chard_startup${RESET}${YELLOW} in ${RESET}${RED}shell --isolated${RESET}${YELLOW} to make changes again.${RESET}${RED} 		 ║${RESET}"
		echo "${RED}╚════════════════════════════════════════════════════════════════════════════════════════════════╝${RESET}"
        echo ""
        return 0
    }
    chard_boot_setup
