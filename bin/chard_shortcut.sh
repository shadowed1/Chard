#!/bin/bash
# Run in ChromeOS shell with sudo enabled or VT-2 logged in as chronos
# Thanks for Days for the early documentation!

# chard_shortcut            -> sync all shortcuts (progress printed per app)
# chard_shortcut check      -> what Ash can actually see, missing icons
# chard_shortcut list       -> registered apps
# chard_shortcut steam      -> sync, but rescan the Steam library first
# chard_shortcut clean      -> remove every Chard stub + icon dir

# Icons are prepared inside Chard with:  chard_svg
# which stages complete icon sets in ~/MyFiles/Downloads/.chard_icons/icons_src/

RED=$'\033[31m'
GREEN=$'\033[32m'
YELLOW=$'\033[33m'
BLUE=$'\033[34m'
MAGENTA=$'\033[35m'
CYAN=$'\033[36m'
BOLD=$'\033[1m'
RESET=$'\033[0m'

if [[ ! -f /home/chronos/user/.bashrc ]]; then
    echo "${RED}Please run this command in the ChromeOS shell."
    sleep 3
    exit 1
fi

CMD="${1:-sync}"

DEFAULT_CHARD_ROOT="/usr/local/chard"

if [ -n "$CHARD_ROOT" ] && [ -f "$CHARD_ROOT/.install_path" ]; then
    CHARD_ROOT=$(sudo cat "$CHARD_ROOT/.install_path")
    echo "${CYAN}Found existing Install Path: ${BOLD}$CHARD_ROOT${RESET}"
elif [ -f "$DEFAULT_CHARD_ROOT/.install_path" ]; then
    CHARD_ROOT=$(sudo cat "$DEFAULT_CHARD_ROOT/.install_path")
    echo "${CYAN}Found existing Install Path: ${BOLD}$CHARD_ROOT${RESET}"
else
    CHARD_ROOT="$DEFAULT_CHARD_ROOT"
fi

U_HASH=$(sudo ls /home/.shadow/ | grep -v 'salt\|root' | head -1)
echo "$U_HASH" | sudo tee "$CHARD_ROOT/.chard_hash" > /dev/null

CHARD_USER=$(cat "$CHARD_ROOT/.chard_user" 2>/dev/null || echo "chronos")
CHARD_HOME=$(cat "$CHARD_ROOT/.chard_home" 2>/dev/null || echo "/home/chronos")
CHARD_APPS="$CHARD_ROOT/usr/share/applications"
CHARD_APPS_USER="$CHARD_ROOT/$CHARD_HOME/.local/share/applications"
CHARD_APPS_FLATPAK="$CHARD_ROOT/$CHARD_HOME/.local/share/flatpak/exports/share/applications"

ICONS_HICOLOR="$CHARD_ROOT/usr/share/icons/hicolor"
ICONS_HICOLOR_USER="$CHARD_ROOT/$CHARD_HOME/.local/share/icons/hicolor"
ICONS_HICOLOR_FLATPAK="$CHARD_ROOT/$CHARD_HOME/.local/share/flatpak/exports/share/icons/hicolor"
ICONS_PIXMAPS="$CHARD_ROOT/usr/share/pixmaps"

CHRONOS_USER_DIR="/home/chronos/user"
if [ ! -d "$CHRONOS_USER_DIR" ]; then
    CHRONOS_USER_DIR=$(sudo ls -d /home/chronos/user 2>/dev/null || echo "$HOME")
fi
SHARED="$CHRONOS_USER_DIR/MyFiles/Downloads/.chard_icons"
mkdir -p "$SHARED"
SRC="$SHARED/icons_src"
ICON_SIZES="16 24 32 48 64 96 128 256"

if [ "$CMD" = "list" ]; then
    awk -F'\t' '{
        printf "%-42s %-24s %-32s %s\n", $1, $2, $4, $3
    }' "$SHARED/.chard_registry"
    exit 0
fi

if [ "$CMD" = "check" ]; then
    echo "${CYAN}${BOLD}Chard shortcut diagnostics${RESET}"
    echo "----------------------------------"
    echo "Chard root     : $CHARD_ROOT"
    echo "Shared folder  : $SHARED"
    echo "Staged icons   : $SRC ($(ls "$SRC" 2>/dev/null | wc -l) complete sets)"
    echo "Ash icon store : /home/user/$U_HASH/app_service/icons"
    echo "Stubs          : $SHARED/desktops ($(ls "$SHARED/desktops" 2>/dev/null | wc -l))"
    echo "Registry       : $(wc -l < "$SHARED/.chard_registry" 2>/dev/null || echo 0) apps"

    hb=$(sudo cat "$SHARED/.bridge_heartbeat" 2>/dev/null)
    if [ -z "$hb" ]; then
        echo "${RED}Crostini bridge daemon: NOT running - shortcuts cannot launch${RESET}"
        echo "${YELLOW}Open the Crostini terminal and run chard_share.sh (see the end of this output).${RESET}"
    else
        echo "${GREEN}Crostini bridge daemon: alive${RESET} (last heartbeat $hb)"
    fi

    queued=$(sudo ls "$SHARED/launch" 2>/dev/null | wc -l)
    if [ "$queued" -gt 0 ]; then
        echo "${YELLOW}${queued} launch request(s) sitting in $SHARED/launch - the launch daemon inside Chard is not consuming them.${RESET}"
    fi

    echo
    echo "${CYAN}Apps Ash cannot resolve an icon for:${RESET}"
    missing=0
    while IFS='' read -r line; do
        name=$(echo "$line" | cut -f2)
        icon=$(echo "$line" | cut -f4)
        app_id=$(echo "$line" | cut -f6)
        in_store=$(sudo ls "/home/user/$U_HASH/app_service/icons/$app_id" 2>/dev/null | grep -c '\.png$')
        in_vm=$(ls "$SHARED/icons/$app_id" 2>/dev/null | grep -c '\.png$')
        if [ "$in_store" = "0" ] || [ "$in_vm" = "0" ]; then
            printf "  ${RED}%-42s${RESET} ash=%s vm=%s icon=%s\n" "$name" "$in_store" "$in_vm" "$icon"
            missing=$((missing+1))
        fi
    done < "$SHARED/.chard_registry"
    [ "$missing" = "0" ] && echo "  ${GREEN}every registered app has a full icon set${RESET}"

    echo
    echo "${CYAN}Steam games in the library:${RESET}"
    STEAM="$CHARD_ROOT/$CHARD_HOME/.local/share/Steam"
    if [ -d "$STEAM/steamapps" ]; then
        for acf in "$STEAM"/steamapps/appmanifest_*.acf; do
            appname=$(sed -n 's/.*"name"[[:space:]]*"\([^"]*\)".*/\1/p' "$acf" | head -1)
            case "$appname" in
                *"Steam Linux Runtime"*|"Proton "*|"Steamworks Common"*) continue ;;
            esac
            in_reg=$(awk -F'\t' -v n="$appname" '$2 == n { found=1 } END { print found ? 1 : 0 }' "$SHARED/.chard_registry")
            if [ "$in_reg" = "1" ]; then
                printf "  ${GREEN}%-42s${RESET} registered\n" "$appname"
            else
                printf "  ${YELLOW}%-42s${RESET} not registered - run chard_svg inside Chard\n" "$appname"
            fi
        done
    fi
    exit 0
fi

if [ "$CMD" = "clean" ]; then
    echo "${YELLOW}Removing all Chard stubs and icon directories...${RESET}"
    rm -f "$SHARED/desktops"/chard-*.desktop 2>/dev/null
    for id in $(ls "$SHARED/icons" 2>/dev/null); do
        sudo rm -rf "/home/user/$U_HASH/app_service/icons/$id" 2>/dev/null
        rm -rf "$SHARED/icons/$id"
    done
    touch "$SHARED/.sync_now"
    echo "${RED}Done. Run chard_shortcut again to rebuild.${RESET}"
    exit 0
fi

echo "${CYAN}${BOLD}Preparing Chard app stubs for ChromeOS Ash...${RESET}"
echo

echo "${CYAN}Extracting Chard aliases...${RESET}"
mkdir -p "$SHARED"
BASHRC="$CHARD_ROOT/$CHARD_HOME/.bashrc"
ALIASES_FILE="$SHARED/.chard_aliases"
> "$ALIASES_FILE"
if [ -f "$BASHRC" ]; then
    grep -E "^alias " "$BASHRC" | while read -r line; do
        name=$(echo "$line" | sed "s/alias \([^=]*\)=.*/\1/")
        value=$(echo "$line" | sed "s/alias [^=]*=['\"]//;s/['\"]$//")
        echo "$name=$value" >> "$ALIASES_FILE"
    done
    echo "  $(wc -l < "$ALIASES_FILE") aliases written to .chard_aliases"
else
    echo "  No .bashrc found at $BASHRC"
fi

if [ -d "$SRC" ]; then
    echo "${CYAN}Staged icon sets available: ${BOLD}$(ls "$SRC" | wc -l)${RESET} (from chard_svg)"
else
    echo "${YELLOW}No staged icons yet - run ${BOLD}chard_svg${RESET} inside Chard for full-size icons.${RESET}"
fi
echo

find_png() {
    local icon_name="$1"
    for size in 256 128 96 64 48 32 24 16; do
        for dir in "$ICONS_HICOLOR" "$ICONS_HICOLOR_USER" "$ICONS_HICOLOR_FLATPAK"; do
            local p="$dir/${size}x${size}/apps/${icon_name}.png"
            [ -f "$p" ] && echo "$p" && return
            p="$dir/${size}x${size}/${icon_name}.png"
            [ -f "$p" ] && echo "$p" && return
        done
    done
    local p="$ICONS_PIXMAPS/${icon_name}.png"
    [ -f "$p" ] && echo "$p" && return
    find "$ICONS_HICOLOR" "$ICONS_HICOLOR_USER" "$ICONS_HICOLOR_FLATPAK" \
        -iname "${icon_name}.png" 2>/dev/null | head -1
}

icon_basename() {
    local value="$1"
    [ -z "$value" ] && { echo "chard-app-default"; return; }
    echo "$value" | sed -E 's/.*\///; s/\.(png|svg|jpg|jpeg|xpm|webp)$//'
}

install_icons() {
    local icon_name="$1"
    local app_id="$2"
    local icon_dir="/home/user/$U_HASH/app_service/icons/$app_id"
    local shared_icon_dir="$SHARED/icons/$app_id"
    local staged_dir="$SRC/$(echo "$icon_name" | sed -E 's/[^A-Za-z0-9._-]/-/g')"

    sudo mkdir -p "$icon_dir"
    sudo chmod 755 "$icon_dir"
    mkdir -p "$shared_icon_dir"

    local count=0 best_src=""

    if [ -d "$staged_dir" ]; then
        for size in $ICON_SIZES; do
            local src="$staged_dir/$size.png"
            [ -f "$src" ] || continue
            sudo cp "$src" "$icon_dir/$size.png"
            sudo chmod 644 "$icon_dir/$size.png"
            cp "$src" "$shared_icon_dir/$size.png"
            count=$((count + 1))
            [ -z "$best_src" ] && best_src="$src"
        done
    fi

    if [ "$count" = "0" ]; then
        for size in $ICON_SIZES; do
            local src=""
            src="$ICONS_HICOLOR/${size}x${size}/apps/${icon_name}.png"
            [ -f "$src" ] || src="$ICONS_HICOLOR_USER/${size}x${size}/apps/${icon_name}.png"
            [ -f "$src" ] || src="$ICONS_HICOLOR_FLATPAK/${size}x${size}/apps/${icon_name}.png"
            [ -f "$src" ] || src="$ICONS_HICOLOR/${size}x${size}/${icon_name}.png"
            [ -f "$src" ] || src="$ICONS_PIXMAPS/${icon_name}.png"
            [ -f "$src" ] || continue

            sudo cp "$src" "$icon_dir/$size.png"
            sudo chmod 644 "$icon_dir/$size.png"
            cp "$src" "$shared_icon_dir/$size.png"
            count=$((count + 1))
            [ -z "$best_src" ] && best_src="$src"
        done
    fi

    if [ "$count" = "0" ]; then
        best_src=$(find_png "$icon_name")
        [ -z "$best_src" ] && best_src="$SRC/chard-app-default/256.png"
        if [ -n "$best_src" ] && [ -f "$best_src" ]; then
            for size in $ICON_SIZES; do
                sudo cp "$best_src" "$icon_dir/$size.png" 2>/dev/null
                sudo chmod 644 "$icon_dir/$size.png" 2>/dev/null
                cp "$best_src" "$shared_icon_dir/$size.png" 2>/dev/null
                count=$((count + 1))
            done
        fi
    fi

    if [ -f "$icon_dir/256.png" ]; then
        sudo cp "$icon_dir/256.png" "$icon_dir/icon.png"
    elif [ -f "$icon_dir/128.png" ]; then
        sudo cp "$icon_dir/128.png" "$icon_dir/icon.png"
    fi
    sudo chmod 644 "$icon_dir/icon.png" 2>/dev/null

    echo "$icon_name" > "$shared_icon_dir/.icon_name"
    sudo chown -R 1000:1000 "$icon_dir" 2>/dev/null
    echo "$count"
}

generate_app_id() {
    echo -n "crostini:termina/penguin/chard-$1" | \
        sha256sum | head -c 32 | tr '[:lower:]' '[:upper:]' | \
        tr '0123456789ABCDEF' 'abcdefghijklmnop'
}

mkdir -p "$SHARED/desktops" "$SHARED/launch" "$SHARED/icons"

LOCK_DIR="$SHARED/.sync.lock"
if ! mkdir "$LOCK_DIR" 2>/dev/null; then
    echo "${YELLOW}Another chard_shortcut sync is already running - waiting for it.${RESET}"
    for i in 1 2 3 4 5 6 7 8 9 10; do
        sleep 2
        mkdir "$LOCK_DIR" 2>/dev/null && break
    done
    if ! [ -d "$LOCK_DIR" ]; then
        echo "${RED}Could not take the sync lock; skipping to avoid corrupting the registry.${RESET}"
        exit 1
    fi
fi
trap 'rmdir "$LOCK_DIR" 2>/dev/null' EXIT

rm -f "$SHARED/desktops"/chard-*.desktop 2>/dev/null
REG_TMP="$SHARED/.chard_registry.$$.tmp"
> "$REG_TMP"

count=0
skipped=0
iconless=0

for df in "$CHARD_APPS"/*.desktop "$CHARD_APPS_USER"/*.desktop "$CHARD_APPS_FLATPAK"/*.desktop; do
    [ -f "$df" ] || continue
    type=$(grep -m1 '^Type=' "$df" | cut -d= -f2 | tr -d '[:space:]')
    no_display=$(grep -m1 '^NoDisplay=' "$df" | cut -d= -f2 | tr -d '[:space:]')
    only_show=$(grep -m1 '^OnlyShowIn=' "$df" | cut -d= -f2)
    [ "$type" != "Application" ] && { skipped=$((skipped+1)); continue; }
    [ "$no_display" = "true" ] && { skipped=$((skipped+1)); continue; }
    echo "$only_show" | grep -q "XFCE" && { skipped=$((skipped+1)); continue; }

    base=$(basename "$df")
    case "$base" in
        *geo-handler*|panel-*|polkit-*|signon-*|*Xwayland*|*-settings.desktop)
            skipped=$((skipped+1)); continue ;;
    esac
    grep -qi 'Steam Linux Runtime\|Proton [0-9]\|Steamworks Common' "$df" && \
        { skipped=$((skipped+1)); continue; }

    desktop_file_id=$(basename "$df" .desktop)
    name=$(grep -m1 '^Name=' "$df" | cut -d= -f2-)
    icon=$(grep -m1 '^Icon=' "$df" | cut -d= -f2 | tr -d '[:space:]')
    [ -z "$icon" ] && icon="chard-app-default"

    exec_line=$(grep -m1 '^Exec=' "$df" | cut -d= -f2- | sed -E 's/%[a-zA-Z]//g; s/[[:space:]]+$//')
    [ -z "$exec_line" ] && exec_line=":"
    wm_class=$(grep -m1 '^StartupWMClass=' "$df" | cut -d= -f2 | tr -d '[:space:]')
    [ -z "$wm_class" ] && wm_class="$desktop_file_id"
    [ -z "$name" ] && name="$desktop_file_id"
    [ -z "$name" ] && name="$desktop_file_id"

    app_id=$(generate_app_id "$desktop_file_id")
    icon_name=$(icon_basename "$icon")
    icons_count=$(install_icons "$icon_name" "$app_id")
    [ "$icons_count" = "0" ] && iconless=$((iconless+1))

    cat > "$SHARED/desktops/chard-${desktop_file_id}.desktop" << DESKTOP
[Desktop Entry]
Type=Application
Name=$name
Exec=/bin/chard_bridge $desktop_file_id
Icon=$icon_name
Terminal=false
NoDisplay=false
StartupWMClass=$wm_class
DESKTOP

    printf '%s\t%s\t%s\t%s\t%s\t%s\n' \
        "$desktop_file_id" "$name" "$exec_line" "$icon_name" "$terminal" "$app_id" \
        >> "$REG_TMP"

    printf "  ${GREEN}%-42s${RESET} ${YELLOW}%s${RESET} (%s icons)\n" \
        "$name" "$app_id" "$icons_count"

    count=$((count+1))
done

mv "$REG_TMP" "$SHARED/.chard_registry"
chmod 644 "$SHARED/.chard_registry"

for dir in "$SHARED/icons"/*/; do
    [ -d "$dir" ] || continue
    id=$(basename "$dir")
    awk -F'\t' -v id="$id" '$6 == id { found = 1 } END { exit !found }' \
        "$SHARED/.chard_registry" 2>/dev/null || rm -rf "$dir"
done

touch "$SHARED/.sync_now"
sudo chown -R 1000:1000 /home/chronos/user/MyFiles/Downloads/.chard_icons/

echo
echo "${GREEN}${BOLD}Created $count shortcuts, skipped $skipped.${RESET}"
if [ "$iconless" -gt 0 ]; then
    echo "${YELLOW}${iconless} app(s) still have no icon - run chard_svg inside Chard.${RESET}"
fi
echo "${CYAN}Launch registry: ${BOLD}$SHARED/.chard_registry${RESET}"
echo "${GREEN}"
echo
echo "To enable icons and shortcuts for Chard, start Termina (Crostini), share your Downloads folder to Linux, and copy paste in Terminal: ${BOLD}"
echo
echo 'bash <(wget -qO- "https://raw.githubusercontent.com/shadowed1/Chard/main/bin/chard_share.sh")'
echo "${RESET}"
echo
