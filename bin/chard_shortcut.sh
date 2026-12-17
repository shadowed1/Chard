#!/bin/bash
# shadowed1
# Run in ChromeOS shell with sudo enabled or VT-2 logged in as chronos
# Thanks for Days for the early documentation!

# chard_shortcut            - sync all shortcuts (progress printed per app)
# chard_shortcut check      - what Ash can actually see, missing icons
# chard_shortcut list       - registered apps
# chard_shortcut steam      - sync, but rescan the Steam library first
# chard_shortcut clean      - remove every Chard stub + icon dir
# chard_shortcut force      - sync, overwriting files that already exist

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

FORCE=0
if [ "$CMD" = "force" ]; then
    FORCE=1
    CMD="sync"
elif [ "${2:-}" = "force" ] || [ "${2:-}" = "--force" ]; then
    FORCE=1
fi


exists_root() { [ -e "$1" ] || sudo test -e "$1" 2>/dev/null; }

install_file() {
    local src="$1" dest="$2"
    if [ "$FORCE" != "1" ] && exists_root "$dest"; then
        return 1
    fi
    sudo cp "$src" "$dest" && sudo chmod 644 "$dest" 2>/dev/null
    return 0
}

install_file_plain() {
    local src="$1" dest="$2"
    if [ -e "$dest" ] && files_match "$src" "$dest"; then
        return 1
    fi
    sudo cp "$src" "$dest" && sudo chmod 644 "$dest" 2>/dev/null
    return 0
}

write_if_absent() {
    local dest="$1"
    if [ "$FORCE" != "1" ] && [ -e "$dest" ]; then
        cat > /dev/null
        return 1
    fi
    cat > "$dest"
    return 0
}

files_match() {
    local a="$1" b="$2" ha hb
    [ -f "$a" ] && [ -f "$b" ] || return 1
    if command -v md5sum >/dev/null 2>&1; then
        ha=$(md5sum "$a" 2>/dev/null); ha=${ha%% *}
        hb=$(md5sum "$b" 2>/dev/null); hb=${hb%% *}
        [ "$ha" = "$hb" ] && return 0
        return 1
    fi
    [ "$(cat "$a")" = "$(cat "$b")" ]
}

sync_icon() {
    local src="$1" dest="$2"
    [ -f "$src" ] || return 1
    if [ -f "$dest" ] && files_match "$src" "$dest"; then
        return 1
    fi
    sudo cp "$src" "$dest" && sudo chmod 644 "$dest" 2>/dev/null
    return 0
}

icon_signature() {
    local dir="$1" size
    for size in 256 128 96 64; do
        [ -f "$dir/$size.png" ] && { md5sum "$dir/$size.png" | cut -d' ' -f1; return; }
    done
    echo none
}

steam_icon_gap() {
    local missing=0 icon
    [ -f "$SHARED/.chard_registry" ] || return 0
    while IFS='' read -r line; do
        icon=$(echo "$line" | cut -f4)
        case "$icon" in steam*) ;; *) continue ;; esac
        [ -f "$SHARED/icons_src/$icon/128.png" ] || missing=$((missing + 1))
    done < "$SHARED/.chard_registry"
    echo "$missing"
}

build_steam_icons() {
    [ "${CHARD_AUTO_ICONS:-1}" = "1" ] || return 0
    [ -f "$CHARD_ROOT/bin/chard_steam_icons" ] || return 0
    gap=$(steam_icon_gap)
    [ "$gap" = "0" ] && return 0
    echo "  ${YELLOW}building $gap missing Steam icon set(s) inside Chard${RESET}"
    timeout 180 nice -n 19 sudo chroot "$CHARD_ROOT" /bin/bash -c \
        'HOME=/home/chronos PATH=/bin:/usr/bin /bin/chard_steam_icons --quiet'
}

replace_if_changed() {
    local tmp="$1" dest="$2"
    if [ -f "$dest" ] && files_match "$tmp" "$dest"; then
        rm -f "$tmp"
        return 1
    fi
    mv "$tmp" "$dest"
    return 0
}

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
if [ "$FORCE" = "1" ] || ! sudo grep -qx "$U_HASH" "$CHARD_ROOT/.chard_hash" 2>/dev/null; then
    echo "$U_HASH" | sudo tee "$CHARD_ROOT/.chard_hash" > /dev/null
fi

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
	echo
	echo
    echo "${GREEN}${BOLD}					Chard Shortcut Diagnostics:	${RESET}${CYAN}${BOLD}"
    echo
    echo "╔══════════════════════════════════════════════════════════════════════════════════════════════════╗"
	echo "${RESET}${GREEN}${BOLD}"
    echo "  Chard Root     ${RESET}${BOLD}${MAGENTA}:${RESET}${BLUE}${BOLD} $CHARD_ROOT"
    echo "${RESET}${GREEN}${BOLD}  Shared Folder  ${RESET}${BOLD}${MAGENTA}:${RESET}${BLUE}${BOLD} $SHARED"
    echo "${RESET}${GREEN}${BOLD}  Staged Icons   ${RESET}${BOLD}${MAGENTA}:${RESET}${BLUE}${BOLD} $SRC ($(ls "$SRC" 2>/dev/null | wc -l) sets)"
    echo "${RESET}${GREEN}${BOLD}  Ash Icon Store ${RESET}${BOLD}${MAGENTA}:${RESET}${BLUE}${BOLD} /home/user/$U_HASH/app_service/icons"
    echo "${RESET}${GREEN}${BOLD}  Desktop Stubs  ${RESET}${BOLD}${MAGENTA}:${RESET}${BLUE}${BOLD} $SHARED/desktops ($(ls "$SHARED/desktops" 2>/dev/null | wc -l))"
    echo "${RESET}${GREEN}${BOLD}  App Registry   ${RESET}${BOLD}${MAGENTA}:${RESET}${BLUE}${BOLD} $(wc -l < "$SHARED/.chard_registry" 2>/dev/null || echo 0) apps"
    echo "${RESET}${CYAN}${BOLD}"
	echo "╚══════════════════════════════════════════════════════════════════════════════════════════════════╝${RESET}"

    queued=$(sudo ls "$SHARED/launch" 2>/dev/null | wc -l)
    if [ "$queued" -gt 0 ]; then
        echo "${YELLOW}${queued} launch request(s) sitting in $SHARED/launch - the launch daemon inside Chard is not consuming them.${RESET}"
    fi

    echo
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
    [ "$missing" = "0" ] && echo "${GREEN}${BOLD}All registered non-Steam apps have a detected icon set.${RESET}"

    echo
    echo "${CYAN}${BOLD}Steam Games:${RESET}"
    echo
    STEAM="$CHARD_ROOT/$CHARD_HOME/.local/share/Steam"
    if [ -d "$STEAM/steamapps" ]; then
        for acf in "$STEAM"/steamapps/appmanifest_*.acf; do
            appname=$(sed -n 's/.*"name"[[:space:]]*"\([^"]*\)".*/\1/p' "$acf" | head -1)
            case "$appname" in
                *"Steam Linux Runtime"*|"Proton "*|"Steamworks Common"*) continue ;;
            esac
            in_reg=$(awk -F'\t' -v n="$appname" '$2 == n { found=1 } END { print found ? 1 : 0 }' "$SHARED/.chard_registry")
            if [ "$in_reg" = "1" ]; then
                printf "  ${GREEN}%-42s${RESET}${MAGENTA} registered\n" "$appname ${RESET}"
            else
                printf "  ${YELLOW}%-42s${RESET}${YELLOW} not registered\n" "$appname ${RESET}"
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
    sudo touch "$SHARED/.sync_now" 2>/dev/null
	sudo chown 1000:1000 "$SHARED/.sync_now" 2>/dev/null
    echo "${RED}Done. Run chard_shortcut again to rebuild.${RESET}"
    exit 0
fi

echo "${CYAN}${BOLD}Preparing Chard app stubs for ChromeOS Ash...${RESET}"
echo

echo "${CYAN}Extracting Chard aliases...${RESET}"
mkdir -p "$SHARED"
BASHRC="$CHARD_ROOT/$CHARD_HOME/.bashrc"
ALIASES_FILE="$SHARED/.chard_aliases"
ALIASES_TMP="$SHARED/.chard_aliases.$$.tmp"
> "$ALIASES_TMP"
if [ -f "$BASHRC" ]; then
    grep -E "^alias " "$BASHRC" | while read -r line; do
        name=$(echo "$line" | sed "s/alias \([^=]*\)=.*/\1/")
        value=$(echo "$line" | sed "s/alias [^=]*=['\"]//;s/['\"]$//")
        echo "$name=$value" >> "$ALIASES_TMP"
    done
    if replace_if_changed "$ALIASES_TMP" "$ALIASES_FILE"; then
        echo "${GREEN}  $(wc -l < "$ALIASES_FILE") aliases written to .chard_aliases ${RESET}"
    else
        echo "${CYAN}  aliases unchanged - existing .chard_aliases left alone ${RESET}"
    fi
else
    echo "${RED}  No .bashrc found at $BASHRC ${RED}"
    rm -f "$ALIASES_TMP"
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
    local new=0 present=0 best_src=""
    local sig stamp want
    
    want=$(echo $ICON_SIZES | wc -w)
    sig=$(icon_signature "$staged_dir")
    stamp="$SHARED/.icon_stamp/$app_id"

    local crostini_dir="$CHRONOS_USER_DIR/crostini.icons/$app_id"
    local mode="${CHARD_ICON_MODE:-tile}"
    local suffix=""
    case "$mode" in
        square) suffix="-square" ;;
        tile)   suffix="-tile" ;;
    esac
    local mirror_big="$staged_dir/256$suffix.png"
    [ -f "$mirror_big" ] || mirror_big="$staged_dir/256.png"
    local mirror_mid="$staged_dir/128$suffix.png"
    [ -f "$mirror_mid" ] || mirror_mid="$staged_dir/128.png"

    if [ -d "$crostini_dir" ]; then
        sudo chmod 755 "$crostini_dir" 2>/dev/null
    fi

    cached=0
    for size in $ICON_SIZES; do
        exists_root "$icon_dir/$size.png" && cached=$((cached + 1))
    done
    cmode=$(sudo stat -c "%a" "$crostini_dir" 2>/dev/null || echo 0)
    if [ "$FORCE" != "1" ] && [ "$sig" != "none" ] && [ -f "$stamp" ] &&
       [ "$(cat "$stamp")" = "$sig" ] && [ "$cached" = "$want" ] &&
       files_match "$staged_dir/128.png" "$icon_dir/128.png" &&
       files_match "$mirror_mid" "$crostini_dir/icon_100p.png" &&
       [ "$cmode" != "644" ]; then
        echo "0 $cached"
        return
    fi

    if [ -d "$staged_dir" ]; then
        for size in $ICON_SIZES; do
            src="$staged_dir/$size.png"
            [ -f "$src" ] || continue
            sync_icon "$src" "$icon_dir/$size.png" && new=$((new + 1))
            sync_icon "$src" "$icon_dir/mask_$size.png"
            install_file_plain "$src" "$shared_icon_dir/$size.png"
            install_file_plain "$src" "$shared_icon_dir/mask_$size.png"
            exists_root "$icon_dir/$size.png" && present=$((present + 1))
            [ -z "$best_src" ] && best_src="$src"
        done
    fi

    if [ "$present" = "0" ]; then
        for size in $ICON_SIZES; do
            src=""
            src="$ICONS_HICOLOR/${size}x${size}/apps/${icon_name}.png"
            [ -f "$src" ] || src="$ICONS_HICOLOR_USER/${size}x${size}/apps/${icon_name}.png"
            [ -f "$src" ] || src="$ICONS_HICOLOR_FLATPAK/${size}x${size}/apps/${icon_name}.png"
            [ -f "$src" ] || src="$ICONS_HICOLOR/${size}x${size}/${icon_name}.png"
            [ -f "$src" ] || src="$ICONS_PIXMAPS/${icon_name}.png"
            [ -f "$src" ] || continue

            sync_icon "$src" "$icon_dir/$size.png" && new=$((new + 1))
            install_file_plain "$src" "$shared_icon_dir/$size.png"
            exists_root "$icon_dir/$size.png" && present=$((present + 1))
            [ -z "$best_src" ] && best_src="$src"
        done
    fi

    if [ "$present" = "0" ]; then
        best_src=$(find_png "$icon_name")
        [ -z "$best_src" ] && best_src="$SRC/chard-app-default/256.png"
        if [ -n "$best_src" ] && [ -f "$best_src" ]; then
            for size in $ICON_SIZES; do
                sync_icon "$best_src" "$icon_dir/$size.png" 2>/dev/null && new=$((new + 1))
                install_file_plain "$best_src" "$shared_icon_dir/$size.png" 2>/dev/null
                exists_root "$icon_dir/$size.png" && present=$((present + 1))
            done
        fi
    fi

    if exists_root "$icon_dir/icon.png" && [ "$FORCE" != "1" ] && [ "$new" = "0" ]; then
        :
    elif [ -f "$icon_dir/256.png" ]; then
        sudo cp "$icon_dir/256.png" "$icon_dir/icon.png" 2>/dev/null
    elif [ -f "$icon_dir/128.png" ]; then
        sudo cp "$icon_dir/128.png" "$icon_dir/icon.png" 2>/dev/null
    fi
    sudo chmod 644 "$icon_dir/icon.png" 2>/dev/null

    if [ "$FORCE" = "1" ] || [ ! -e "$shared_icon_dir/.icon_name" ]; then
        echo "$icon_name" > "$shared_icon_dir/.icon_name"
    fi

    crostini_dir="$CHRONOS_USER_DIR/crostini.icons/$app_id"
    if [ -d "$CHRONOS_USER_DIR/crostini.icons" ] && [ -d "$staged_dir" ]; then
        sudo mkdir -p "$crostini_dir"
        sudo chmod 755 "$crostini_dir" 2>/dev/null
        sync_icon "$mirror_mid" "$crostini_dir/icon_100p.png"
        sync_icon "$mirror_big" "$crostini_dir/icon_200p.png"
        sync_icon "$mirror_big" "$crostini_dir/icon_300p.png"
        sudo chmod 644 "$crostini_dir"/*.png 2>/dev/null
        sudo chown 1000:1000 "$crostini_dir" 2>/dev/null
    fi

    sudo chown -R 1000:1000 "$icon_dir" 2>/dev/null
    if [ "$sig" != "none" ]; then
        mkdir -p "$SHARED/.icon_stamp" 2>/dev/null
        echo "$sig" > "$stamp" 2>/dev/null
    fi
    echo "$new $present"
}

generate_app_id() {
    echo -n "crostini:termina/penguin/chard-$1" | \
        sha256sum | head -c 32 | tr '[:lower:]' '[:upper:]' | \
        tr '0123456789ABCDEF' 'abcdefghijklmnop'
}

mkdir -p "$SHARED/desktops" "$SHARED/launch" "$SHARED/icons" "$SHARED/.icon_stamp"
build_steam_icons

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

STEAM_MAP="$SHARED/.chard_steam_wmclass"

declare -A STEAM_CANON
declare -A SEEN_ID
for df in "$CHARD_APPS"/*.desktop "$CHARD_APPS_USER"/*.desktop "$CHARD_APPS_FLATPAK"/*.desktop; do
    [ -f "$df" ] || continue
    aid=$(grep -m1 '^Exec=' "$df" | sed -n 's/.*rungameid\/\([0-9][0-9]*\).*/\1/p')
    [ -z "$aid" ] && continue
    cur="${STEAM_CANON[$aid]}"
    if [ -z "$cur" ]; then
        STEAM_CANON[$aid]="$df"
    elif grep -q '^Exec=chard_steam' "$df" && ! grep -q '^Exec=chard_steam' "$cur"; then
        STEAM_CANON[$aid]="$df"
    fi
done

REG_TMP="$SHARED/.chard_registry.$$.tmp"
> "$REG_TMP"

count=0
count_new=0
skipped=0
iconless=0
stubs_skipped=0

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

    if [ -n "${SEEN_ID[$desktop_file_id]}" ]; then
        skipped=$((skipped + 1))
        continue
    fi
    SEEN_ID[$desktop_file_id]=1

    app_id=$(generate_app_id "$desktop_file_id")
    icon_name=$(icon_basename "$icon")

    appid=$(echo "$exec_line" | sed -n 's/.*rungameid\/\([0-9][0-9]*\).*/\1/p')
    if [ -n "$appid" ]; then
        if [ -n "${STEAM_CANON[$appid]}" ] && [ "${STEAM_CANON[$appid]}" != "$df" ]; then
            rm -f "$SHARED/desktops/chard-${desktop_file_id}.desktop"
            skipped=$((skipped + 1))
            continue
        fi
        stem="steam_icon_$appid"
        [ -d "$SRC/$stem" ] && icon_name="$stem"
        map_wm=$(awk -F'\t' -v a="$appid" '$1 == a { print $2; exit }' "$STEAM_MAP" 2>/dev/null)
        [ -n "$map_wm" ] && wm_class="$map_wm"
    fi

    icons_info=$(install_icons "$icon_name" "$app_id")
    icons_new=${icons_info% *}
    icons_total=${icons_info#* }
    [ "$icons_total" = "0" ] && iconless=$((iconless+1))

    stub="$SHARED/desktops/chard-${desktop_file_id}.desktop"
    stub_tmp="$SHARED/desktops/.tmp-chard-${desktop_file_id}.desktop"
    cat > "$stub_tmp" << DESKTOP
# CHARD-STUB
[Desktop Entry]
Type=Application
Name=$name
Exec=/bin/chard_bridge "$desktop_file_id"
Icon=$icon_name
Terminal=false
NoDisplay=false
StartupWMClass=$wm_class
DESKTOP
    if replace_if_changed "$stub_tmp" "$stub"; then
        count_new=$((count_new+1))
    else
        stubs_skipped=$((stubs_skipped+1))
    fi

    printf '%s\t%s\t%s\t%s\t%s\t%s\n' \
        "$desktop_file_id" "$name" "$exec_line" "$icon_name" "$terminal" "$app_id" \
        >> "$REG_TMP"

    if [ "$icons_new" = "0" ]; then
        printf "  ${GREEN}%-42s${RESET} ${BLUE}%s${RESET}${CYAN}   (%s icons already present)\n" \
            "$name" "$app_id" "$icons_total"
    else
        printf "  ${GREEN}%-42s${RESET} ${YELLOW}%s${RESET} (%s new icons, %s total)\n" \
            "$name" "$app_id" "$icons_new" "$icons_total"
    fi

    count=$((count+1))
done

if replace_if_changed "$REG_TMP" "$SHARED/.chard_registry"; then
    chmod 644 "$SHARED/.chard_registry"
    echo
    echo "  registry updated"
else
	echo
    echo "  registry unchanged - existing .chard_registry left alone"
fi

if [ "$count" -gt 0 ]; then
    for stub in "$SHARED/desktops"/chard-*.desktop; do
        [ -f "$stub" ] || continue
        grep -q '^Exec=/bin/chard_bridge' "$stub" || continue
        id=$(basename "$stub" .desktop)
        id="${id#chard-}"
        awk -F'\t' -v id="$id" '$1 == id { found = 1 } END { exit !found }' \
            "$SHARED/.chard_registry" 2>/dev/null || {
                mkdir -p "$SHARED/desktops_removed"
                mv "$stub" "$SHARED/desktops_removed/$(basename "$stub").$(date +%Y%m%d-%H%M%S)"
            }
    done
fi

if [ "$count" -gt 0 ]; then
    for dir in "$SHARED/icons"/*/; do
        [ -d "$dir" ] || continue
        id=$(basename "$dir")
        awk -F'\t' -v id="$id" '$6 == id { found = 1 } END { exit !found }' \
            "$SHARED/.chard_registry" 2>/dev/null || rm -rf "$dir"
    done
fi
touch "$SHARED/.sync_now"
sudo chown -R 1000:1000 /home/chronos/user/MyFiles/Downloads/.chard_icons/

echo
echo "${GREEN}${BOLD}$count shortcuts registered (${BOLD}$count_new${RESET} ${GREEN}new, ${BOLD}$stubs_skipped${RESET} ${GREEN}already existed). Skipped $skipped non-app entries.${RESET}"
if [ "$stubs_skipped" -gt 0 ]; then
    echo "${YELLOW}${stubs_skipped} existing stub(s) left untouched - use ${BOLD}chard_shortcut force${RESET} to rebuild them.${RESET}"
fi
if [ "$iconless" -gt 0 ]; then
    echo "${YELLOW}${iconless} app(s) still have no icon - run chard_svg inside Chard.${RESET}"
fi
echo "${CYAN}Launch registry: ${BOLD}$SHARED/.chard_registry${RESET}"
echo "${YELLOW}${BOLD}"
echo
echo "To enable icons and shortcuts for Chard, start Termina (Crostini), share your Downloads folder to Linux, and copy paste in Terminal: ${BOLD}${RED}"
echo
echo 'bash <(wget -qO- "https://raw.githubusercontent.com/shadowed1/Chard/main/bin/chard_share.sh")'
echo "${YELLOW}"
echo "If you are using Crostini to launch Chard apps, please use the above link to update the Chard Bridge daemon."
echo "${RESET}"
echo
