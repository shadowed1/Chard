#!/bin/bash
# Chard Uninstaller

RED=$(tput setaf 1)
GREEN=$(tput setaf 2)
YELLOW=$(tput setaf 3)
BLUE=$(tput setaf 4)
MAGENTA=$(tput setaf 5)
CYAN=$(tput setaf 6)
BOLD=$(tput bold)
RESET=$(tput sgr0)

if ls /.chard* > /dev/null 2>&1; then
    echo "${RED}Uninstall_Chard must be run from the host shell, not inside Chard.${RESET}"
    sleep 3
    exit 1
fi

# shell --isolated
if [ -f "/home/chronos/user/.bashrc" ] && [ -z "$HOME" ]; then
     export HOME="${HOME:-/home/chronos/user}"
	 export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/chrome}"
fi

read -r -p "${RED}${BOLD}Remove $CHARD_ROOT and Chard entry from ~/.bashrc? [y/N] ${RESET}" ans

if [[ "$ans" =~ ^[Yy]$ ]]; then

            if [[ -z "$CHARD_ROOT" || "$CHARD_ROOT" == "/" ]]; then
                        echo "${RED}${BOLD}ERROR: CHARD_ROOT variable is empty.${RESET}"
                        sleep 4
                        exit 1
            fi
            unset LD_PRELOAD
		"$CHARD_ROOT/bin/chard unmount" 2>/dev/null
        echo "${RESET}${RED}[*] Unmounting active bind mounts...${RESET}"
        unset LD_PRELOAD
				sudo stop chard 2>/dev/null
                sudo umount -l "$CHARD_ROOT/etc/hosts"   2>/dev/null || true
                sleep 0.05
                sudo umount -l "$CHARD_ROOT/etc/resolv.conv"   2>/dev/null || true
                sleep 0.05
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
                sudo umount -l "$CHARD_ROOT/tmp"                                2>/dev/null || true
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
                sleep 0.2
                sudo umount -l "$CHARD_ROOT/tmp"                                2>/dev/null || true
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
				sudo umount -l "$CHARD_ROOT/opt/lib64"
				sleep 0.2
				sudo umount -l "$CHARD_ROOT/opt/usr/lib64"
				sleep 0.2
				sudo umount -l "$CHARD_ROOT/opt/usr/bin"
				sleep 0.2
                sudo umount -l "$CHARD_ROOT" 2>/dev/null || true
                sleep 1
                sudo setfacl -Rb /run/chrome 2>/dev/null
                echo
		        echo "${RESET}${YELLOW}Chard safely unmounted${RESET}"
		        echo
            
            unset LD_PRELOAD
            echo "${RED}[*] Removing $CHARD_ROOT...${RESET}"
            sudo find "$CHARD_ROOT" -mindepth 1 -xdev -depth \
              ! -path "$CHARD_ROOT/$CHARD_HOME/user/MyFiles/Downloads*" \
              -exec timeout 5 rm -rf {} + 2>/dev/null; true
            [ -z "$(ls -A "$CHARD_ROOT/$CHARD_HOME/user/MyFiles/Downloads" 2>/dev/null)" ] && \
              sudo timeout 10 rm -rf "$CHARD_ROOT" 2>/dev/null; true
  #unset LD_PRELOAD
            sudo umount -l "$CHARD_ROOT/etc/hosts"   2>/dev/null || true
                sleep 0.05
                sudo umount -l "$CHARD_ROOT/etc/resolv.conv"   2>/dev/null || true
                sleep 0.05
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
                sudo umount -l "$CHARD_ROOT/tmp/"                               2>/dev/null || true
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
                sleep 0.2
                sudo umount -l "$CHARD_ROOT/tmp/"                               2>/dev/null || true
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
				sudo umount -l "$CHARD_ROOT/opt/lib64"
				sleep 0.2
				sudo umount -l "$CHARD_ROOT/opt/usr/lib64"
				sleep 0.2
				sudo umount -l "$CHARD_ROOT/opt/usr/bin"
				sleep 0.2
                sudo umount -l "$CHARD_ROOT" 2>/dev/null || true
                sleep 1
                sudo setfacl -Rb /run/chrome 2>/dev/null
                found=0
				while IFS= read -r pid; do
				    [[ "$pid" -eq "$$" ]] && continue
				    exe=$(readlink -f "/proc/$pid/exe" 2>/dev/null) || continue
				    cmdline=$(tr '\0' ' ' < "/proc/$pid/cmdline" 2>/dev/null)
				    if [[ "$exe" == "$CHARD_ROOT"* ]] || [[ "$cmdline" == *"$CHARD_ROOT"* ]]; then
				        if [[ "$cmdline" == *"$CHARD_ROOT/bin/chard"* ]]; then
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
            CHROMEOS_BASHRC="/home/chronos/user/.bashrc"
            DEFAULT_BASHRC="$HOME/.bashrc"
            TARGET_FILE=""
        
            if [ -f "$CHROMEOS_BASHRC" ]; then
                TARGET_FILE="$CHROMEOS_BASHRC"
            elif [ -f "$DEFAULT_BASHRC" ]; then
                TARGET_FILE="$DEFAULT_BASHRC"
            fi
        
            if [ -n "$TARGET_FILE" ]; then
                sed -i '/^# <<< CHARD ENV MARKER <<</,/^# <<< END CHARD ENV MARKER <<</d' "$TARGET_FILE"
                tr -d '\0' < "$TARGET_FILE" > "${TARGET_FILE}.clean" && mv "${TARGET_FILE}.clean" "$TARGET_FILE"
            else
                echo "${RED}No .bashrc found! ${RESET}"
            fi

            unset LD_PRELOAD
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
			sudo rm -f /usr/local/bin/chard_bindfs 2>/dev/null
			sudo rm -rf /home/chronos/user/MyFiles/Downloads/chard_icons 2>/dev/null
			sudo rm -rf /home/chronos/user/MyFiles/Downloads/.chard_icons 2>/dev/null
			sudo rm -f /usr/local/.chard_install_path 2>/dev/null
			sudo rm -f /usr/local/bin/nosleep 2>/dev/null
        echo "${CYAN}[+] Uninstalled - Exiting in 10 seconds...${RESET}"
        sleep 8
        unset LD_PRELOAD
else
        echo "${RED}[*] Cancelled.${RESET}"
fi

exit 0
