#!/bin/bash
# shadowed1

# chard_svg            everything
# chard_svg steam      Steam library only
# chard_svg --force    rewrite icons that already exist
# Thanks for Days for the early documentation!
# inkscape is now needed but a command is included to install it. 

RED=$'\033[31m'
GREEN=$'\033[32m'
YELLOW=$'\033[33m'
BLUE=$'\033[34m'
MAGENTA=$'\033[35m'
CYAN=$'\033[36m'
BOLD=$'\033[1m'
RESET=$'\033[0m'

if ! ls /.chardrc > /dev/null 2>&1; then
    echo "${RED}This script must be run inside Chard, not the ChromeOS shell.${RESET}"
    sleep 3
    exit 1
fi

SIZES="16 24 32 48 64 96 128 256"
MODE="all"
FORCE=0
for a in "$@"; do
    case "$a" in
        steam)  MODE="steam" ;;
        icons)  MODE="icons" ;;
        --force) FORCE=1 ;;
        --help|-h) echo "Usage: chard_svg [all|steam|icons] [--force]"; exit 0 ;;
    esac
done

if ! command -v inkscape &>/dev/null && ! command -v rsvg-convert &>/dev/null; then
    echo "${RED}Inkscape is not installed. Installing Inkscape${RESET}"
    sleep 3
    sudo pacman -S --noconfirm inkscape librsvg 2>/dev/null
    sudo -E emerge -S inkscape librsvg 2>/dev/null
fi

CHARD_HOME=$(cat /.chard_home 2>/dev/null | tr -d '[:space:]')
[ -z "$CHARD_HOME" ] && CHARD_HOME="home/chronos"

SHARED=""
for d in "/$CHARD_HOME/user/MyFiles/Downloads" "/mnt/chromeos/MyFiles/Downloads"; do
    [ -d "$d" ] && { SHARED="$d"; break; }
done
[ -z "$SHARED" ] && SHARED="$HOME/MyFiles/Downloads"
STAGE="$SHARED/.chard_icons/icons_src"
mkdir -p "$STAGE"
sudo chown -R 1000:1000 $SHARED/.chard_icons/ 2>/dev/null

ICON_ROOTS=(
    "/usr/share/icons/hicolor"
    "$HOME/.local/share/icons/hicolor"
    "$HOME/.local/share/flatpak/exports/share/icons/hicolor"
)
ICONS_PIXMAPS="/usr/share/pixmaps"

PROCESSED_FILE="$HOME/.chard_processed_svgs"
touch "$PROCESSED_FILE"

converted=0
skipped=0
failed=0
normalised=0
steam_done=0

HAS_PIL=0
python3 -c "import PIL" 2>/dev/null && HAS_PIL=1

if [ "$MODE" != "steam" ]; then
    echo "${CYAN}${BOLD}Converting SVG icons to PNG for ChromeOS compatibility...${RESET}"
    echo
    echo "${CYAN}Target sizes: ${BOLD}$SIZES${RESET}"
    echo
    echo "${CYAN}Processing scalable icons${RESET}"
    echo
fi
svg_seen=0

icon_dest() {
    local root="$1" size="$2" stem="$3" dir
    dir="$root/${size}x${size}/apps"
    if [ -w "$dir" ] || { mkdir -p "$dir" 2>/dev/null && [ -w "$dir" ]; }; then
        echo "$dir/$stem.png"
    else
        dir="$HOME/.local/share/icons/hicolor/${size}x${size}/apps"
        mkdir -p "$dir" 2>/dev/null
        echo "$dir/$stem.png"
    fi
}

convert_svg() {
    local src="$1" dest="$2" size="$3"

    [ -f "$dest" ] && [ "$FORCE" = "0" ] && return 0

    mkdir -p "$(dirname "$dest")"

    if command -v rsvg-convert &>/dev/null; then
        timeout 10s rsvg-convert -w "$size" -h "$size" "$src" -o "$dest" >/dev/null 2>&1
        if [ $? -eq 0 ] && [ -s "$dest" ]; then
            converted=$((converted + 1))
            return 0
        fi
    fi

    timeout 20s inkscape \
        --export-type=png \
        --export-width="$size" \
        --export-height="$size" \
        --export-filename="$dest" \
        "$src" >/dev/null 2>&1

    case $? in
        0)
            converted=$((converted + 1))
            return 0
            ;;
        124)
            echo "  ${RED}Timed out:${RESET} $(basename "$src")"
            ;;
        *)
            echo "  ${RED}Failed:${RESET} $(basename "$src")"
            ;;
    esac

    failed=$((failed + 1))
    return 1
}

stage_set() {
    local stem="$1" dir="$2"
    local outdir="$STAGE/$stem"
    mkdir -p "$outdir" 2>/dev/null || return 0
    sig=""
    for root in "${ICON_ROOTS[@]}"; do
        for size in 256 128 96; do
            f="$root/${size}x${size}/apps/$stem.png"
            [ -f "$f" ] && sig="$sig$(md5sum "$f" 2>/dev/null | cut -d' ' -f1)"
        done
    done
    f="$ICONS_PIXMAPS/$stem.png"
    [ -f "$f" ] && sig="$sig$(md5sum "$f" 2>/dev/null | cut -d' ' -f1)"
    if [ -n "$sig" ] && [ -f "$outdir/128.png" ] && [ -f "$outdir/.staged" ] &&
       [ "$(cat "$outdir/.staged" 2>/dev/null)" = "$sig" ]; then
        return 0
    fi
    staged_new=1

    if [ "$HAS_PIL" = "1" ]; then
        python3 - "$stem" "$STAGE" "$SIZES" "${ICON_ROOTS[@]}" "$ICONS_PIXMAPS" <<'PY'
import os, shutil, sys
from PIL import Image

stem, stage = sys.argv[1], sys.argv[2]
sizes = [int(x) for x in sys.argv[3].split()]
roots, pixmaps = sys.argv[4:-1], sys.argv[-1]
outdir = os.path.join(stage, stem)
os.makedirs(outdir, exist_ok=True)

def opaque(path):
    try:
        im = Image.open(path).convert("RGBA")
        hist = im.getchannel("A").histogram()
        total = sum(hist)
        return sum(hist[128:]) / total if total else 0.0
    except Exception:
        return 0.0

for size in sizes:
    cands = []
    for root in roots:
        for path in (os.path.join(root, f"{size}x{size}", "apps", stem + ".png"),
                     os.path.join(root, f"{size}x{size}", stem + ".png")):
            if os.path.isfile(path):
                cands.append(path)
    path = os.path.join(pixmaps, stem + ".png")
    if os.path.isfile(path):
        cands.append(path)
    if not cands:
        continue
    best = max(cands, key=lambda p: (round(opaque(p), 3), os.path.getsize(p)))
    try:
        shutil.copyfile(best, os.path.join(outdir, f"{size}.png"))
    except OSError:
        pass
PY
        if [ -n "$sig" ]; then
            sudo chown -R 1000:1000 $outdir 2>/dev/null
            echo "$sig" > "$outdir/.staged" 2>/dev/null || true
        fi
        return 0
    fi

    local n=0
    for size in $SIZES; do
        for root in "${ICON_ROOTS[@]}"; do
            src="$root/${size}x${size}/apps/$stem.png"
            [ -f "$src" ] || src="$root/${size}x${size}/$stem.png"
            [ -f "$src" ] && break
        done
        [ -f "$src" ] || src="$ICONS_PIXMAPS/$stem.png"
        [ -f "$src" ] && { cp "$src" "$outdir/$size.png" 2>/dev/null && n=$((n+1)); }
    done
    if [ -n "$sig" ]; then
        echo "$sig" > "$outdir/.staged" 2>/dev/null || true
    fi
    return $n
}

if [ "$MODE" != "steam" ]; then
    for root in "${ICON_ROOTS[@]}"; do
        for d in "$root/scalable/apps" "$root/scalable"; do
            [ -d "$d" ] || continue
            while IFS= read -r -d '' svg; do
                svg_seen=$((svg_seen + 1))
                if [ $((svg_seen % 15)) = 0 ]; then
                    printf "\r  scanned %d scalable icons (%d converted so far)" "$svg_seen" "$converted"
                fi
                already_processed=$(grep -Fxq "$svg" "$PROCESSED_FILE" && echo 1 || echo 0)
                if [ "$already_processed" = "1" ]; then
                    stage_set "$icon_name" 2>/dev/null || true
                    stage_set "$(basename "$svg" .svg)"
                    continue
                fi
                icon_name=$(basename "$svg" .svg)

                for size in $SIZES; do
                    dest=$(icon_dest "$root" "$size" "$icon_name")
                    [ -f "$dest" ] && { skipped=$((skipped + 1)); continue; }
                    printf "  ${YELLOW}%-40s${RESET} ${GREEN}->${RESET} ${BLUE}%sx%s${RESET}\n" \
                        "$icon_name" "$size" "$size"
                    convert_svg "$svg" "$dest" "$size" || break
                done
                stage_set "$icon_name"
                echo "$svg" >> "$PROCESSED_FILE"
            done < <(find "$d" -maxdepth 1 -name "*.svg" -print0 2>/dev/null)
        done
    done

    printf "\n  ${CYAN}scanned %d scalable icon(s)${RESET}\n" "$svg_seen"
    echo
    echo "${CYAN}Normalising existing sized icons...${RESET}"
    checked=0
    needed=0
    declare -A SEEN_STEMS
    for root in "${ICON_ROOTS[@]}"; do
        for size in $SIZES; do
            dir="$root/${size}x${size}/apps"
            [ -d "$dir" ] || continue
            for png in "$dir"/*.png; do
                [ -f "$png" ] || continue
                stem=$(basename "$png" .png)
                key="$root|$stem"
                [ -n "${SEEN_STEMS[$key]}" ] && continue
                SEEN_STEMS[$key]=1

                missing=0
                for s in $SIZES; do
                    [ -f "$root/${s}x${s}/apps/$stem.png" ] ||                     [ -f "$HOME/.local/share/icons/hicolor/${s}x${s}/apps/$stem.png" ] ||                     missing=$((missing + 1))
                done

                checked=$((checked + 1))
                if [ "$missing" = "0" ]; then
                    stage_set "$stem"
                    if [ $((checked % 20)) = 0 ]; then
                        printf "\r  %d icon stems checked, %d need sizes" "$checked" "$needed"
                    fi
                    continue
                fi

                needed=$((needed + 1))
                printf "\r  %-40s %d missing sizes\n" "$stem" "$missing"

                if [ "$HAS_PIL" = "1" ]; then
                    python3 - "$root" "$stem" "$SIZES" <<'PY'
import sys, os
from PIL import Image
root, stem, sizes = sys.argv[1], sys.argv[2], [int(x) for x in sys.argv[3].split()]
roots = [root, os.path.expanduser("~/.local/share/icons/hicolor")]
src = None
best = 0
for r in roots:
    for s in sizes:
        p = os.path.join(r, f"{s}x{s}", "apps", stem + ".png")
        if os.path.exists(p) and os.path.getsize(p) > best:
            best, src = os.path.getsize(p), p
if not src:
    sys.exit(0)
im = Image.open(src).convert("RGBA")
w, h = im.size
if w != h:
    side = max(w, h)
    canvas = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    canvas.paste(im, ((side - w) // 2, (side - h) // 2))
    im = canvas
for s in sizes:
    out = os.path.join(root, f"{s}x{s}", "apps", stem + ".png")
    if not os.access(os.path.dirname(out), os.W_OK):
        out = os.path.join(roots[1], f"{s}x{s}", "apps", stem + ".png")
    if os.path.exists(out):
        continue
    os.makedirs(os.path.dirname(out), exist_ok=True)
    im.resize((s, s), Image.LANCZOS).save(out)
PY
                    normalised=$((normalised + 1))
                else
                    for s in $SIZES; do
                        dest=$(icon_dest "$root" "$s" "$stem")
                        [ -f "$dest" ] || { mkdir -p "$(dirname "$dest")"; cp "$png" "$dest"; }
                    done
                    normalised=$((normalised + 1))
                fi
                stage_set "$stem"
            done
        done
    done

    for pm in "$ICONS_PIXMAPS"/*.png; do
        [ -f "$pm" ] || continue
        stage_set "$(basename "$pm" .png)"
    done
    printf "\n  ${CYAN}checked %d icon stems, normalised %d of them${RESET}\n" "$checked" "$needed"
fi

if [ "$MODE" = "all" ] || [ "$MODE" = "steam" ]; then
    echo
    echo "${CYAN}${BOLD}Steam games read:${RESET}"

    STEAM="$HOME/.local/share/Steam"
    [ -d "$STEAM/steamapps" ] || STEAM="$HOME/.steam/steam"

    if [ -d "$STEAM/steamapps" ]; then
        USER_APPS="$HOME/.local/share/applications"
        USER_ICONS="$HOME/.local/share/icons/hicolor"
        STEAM_IDS="$SHARED/.chard_icons/.chard_steam_wmclass"
        if command -v chard_steam_icons >/dev/null 2>&1; then
            chard_steam_icons --quiet >/dev/null 2>&1
        fi
        mkdir -p "$USER_APPS"
        for s in $SIZES; do mkdir -p "$USER_ICONS/${s}x${s}/apps"; done

        for acf in "$STEAM"/steamapps/appmanifest_*.acf; do
            [ -f "$acf" ] || continue
            appid=$(sed -n 's/.*"appid"[[:space:]]*"\([0-9]*\)".*/\1/p' "$acf" | head -1)
            gname=$(sed -n 's/.*"name"[[:space:]]*"\([^"]*\)".*/\1/p' "$acf" | head -1)
            [ -z "$appid" ] || [ -z "$gname" ] && continue

            case "$gname" in
                *"Steam Linux Runtime"*|"Proton "*|"Steamworks Common"*) continue ;;
            esac

            icon="steam_icon_$appid"
            cdir="$STEAM/appcache/librarycache/$appid"

            if ! command -v chard_steam_icons >/dev/null 2>&1; then
                have=$(ls "$USER_ICONS/128x128/apps/$icon.png" 2>/dev/null)
                if [ -z "$have" ]; then
                    src=""; small=0
                    for f in "$cdir"/*; do
                        [ -f "$f" ] || continue
                        case "${f##*/}" in
                            library_hero.jpg|library_hero_blur.jpg|header.jpg|library_600x900.jpg|logo.png) continue ;;
                        esac
                        sz=$(stat -c%s "$f")
                        [ "$sz" -ge 300 ] || continue
                        if [ -z "$src" ] || [ "$sz" -lt "$small" ]; then src="$f"; small=$sz; fi
                    done
                    if [ -z "$src" ]; then
                        for f in logo.png header.jpg library_600x900.jpg library_hero.jpg; do
                            if [ -f "$cdir/$f" ] && [ "$(stat -c%s "$cdir/$f")" -gt 2000 ]; then
                                src="$cdir/$f"
                                break
                            fi
                        done
                    fi
                    if [ -n "$src" ]; then
                        for s in $SIZES; do
                            dest="$USER_ICONS/${s}x${s}/apps/$icon.png"
                            mkdir -p "$(dirname "$dest")"
                            cp "$src" "$dest"
                        done
                    fi
                fi
            fi
            if ! ls "$STAGE/$icon/128.png" >/dev/null 2>&1; then
                stage_set "$icon"
            fi
            printf "  ${GREEN}%-42s${RESET} ${BLUE}%s${RESET} icon: %s\n" "$gname" "$appid" "$icon"

            wmclass=$(awk -F'\t' -v a="$appid" '$1==a {print $2; exit}' \
                       "$STEAM_IDS" 2>/dev/null)
            [ -z "$wmclass" ] && wmclass="steam_app_$appid"

            desktop="$USER_APPS/${gname}.desktop"
            if [ ! -f "$desktop" ]; then
                cat > "$desktop" << ENTRY
[Desktop Entry]
Type=Application
Name=$gname
Comment=Play this game on Steam
Exec=chard_steam steam://rungameid/$appid
Icon=$icon
Terminal=false
Categories=Game;
StartupWMClass=$wmclass
ENTRY
                steam_done=$((steam_done + 1))
                printf "  ${MAGENTA}created shortcut:${RESET} ${BOLD}%s${RESET}\n" "$gname"
            else
                fixed=""
                if ! grep -q "^Icon=$icon$" "$desktop"; then
                    if grep -q '^Icon=' "$desktop"; then
                        sed -i "s|^Icon=.*|Icon=$icon|" "$desktop"
                    else
                        printf "Icon=%s\n" "$icon" >> "$desktop"
                    fi
                    fixed="icon"
                fi
                if ! grep -q '^Exec=chard_steam steam://rungameid/' "$desktop"; then
                    if grep -q '^Exec=' "$desktop"; then
                        sed -i "s|^Exec=.*|Exec=chard_steam steam://rungameid/$appid|" "$desktop"
                    else
                        printf "Exec=chard_steam steam://rungameid/%s\n" "$appid" >> "$desktop"
                    fi
                    fixed="${fixed}+exec"
                fi
                if ! grep -q "^StartupWMClass=$wmclass$" "$desktop"; then
                    if grep -q '^StartupWMClass=' "$desktop"; then
                        sed -i "s/^StartupWMClass=.*/StartupWMClass=$wmclass/" "$desktop"
                    else
                        printf "StartupWMClass=%s\n" "$wmclass" >> "$desktop"
                    fi
                    fixed="${fixed}+wmclass"
                fi
                if [ -n "$fixed" ]; then
                    printf "  ${YELLOW}%-42s${RESET} ${BLUE}repaired %s${RESET}\n" "$gname" "$fixed"
                fi
            fi
        done
    else
        echo "  ${YELLOW}No Steam installation found - skipping.${RESET}"
    fi
fi

if [ "$HAS_PIL" = "1" ]; then
    python3 - "$STAGE/chard-app-default" "$ICONS_PIXMAPS" <<'PY'
import sys, os
from PIL import Image, ImageDraw
out, pixmaps = sys.argv[1], sys.argv[2]
os.makedirs(out, exist_ok=True)
for s in (16, 24, 32, 48, 64, 96, 128, 256):
    im = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    pad = max(1, s // 8)
    d.rounded_rectangle([pad, pad, s - pad, s - pad], radius=max(1, s // 5),
                        fill=(28, 54, 82, 255))
    d.rounded_rectangle([pad + s // 6, pad + s // 6, s - pad - s // 6, s - pad - s // 6],
                        radius=max(1, s // 8), fill=(233, 244, 255, 220))
    im.save(os.path.join(out, f"{s}.png"))
try:
    os.makedirs(pixmaps, exist_ok=True)
    import shutil
    shutil.copyfile(os.path.join(out, "256.png"), os.path.join(pixmaps, "chard-app-default.png"))
except Exception:
    pass
PY
fi

echo
echo "${RESET}${GREEN}Converted:           ${BOLD}${GREEN}$converted${RESET}"
echo "${MAGENTA}Already existed:     ${BOLD}${MAGENTA}$skipped${RESET}"
echo "${BLUE}Normalised:          ${BOLD}${BLUE}$normalised${RESET}"
echo "${GREEN}Steam shortcuts:     ${BOLD}${GREEN}$steam_done${RESET}"
echo "${RED}Failed:              ${BOLD}${RED}$failed${RESET}"
echo
echo "${CYAN}Staged icons: ${BOLD}$STAGE${RESET}"
echo "${YELLOW}Now run in the ChromeOS shell: ${BOLD}chard_shortcut${RESET}"
echo
