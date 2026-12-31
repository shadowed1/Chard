# <<< CHARD .BASHRC >>>
# To do - Organize, clean up, and then outsource.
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
RESET=$'\033[0m'

VERSION_FILE="/.chard_chrome"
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
CHROME_VER=$(cat /.chard_chrome 2>/dev/null)
HOME="/$CHARD_HOME"
USER="$CHARD_USER"
export LANG=C.UTF-8
export LC_ALL=C.UTF-8

if [[ "$ROOT" != "/" ]]; then
    ROOT="${ROOT%/}"
fi

export ARCH
export CHOST
export CHARD_RC="$ROOT/.chardrc"
export GIT_EXEC_PATH="$ROOT/usr/lib/git-core"
export PYTHONMULTIPROCESSING_START_METHOD=fork

# <<< CHARD_XDG_RUNTIME_DIR >>>
export XDG_RUNTIME_DIR=""
# <<< END CHARD_XDG_RUNTIME_DIR >>>

export XDG_SESSION_TYPE=x11
export CC="$ROOT/usr/bin/gcc"
export CXX="$ROOT/usr/bin/g++"
export AR="$ROOT/usr/bin/ar"
export NM="$ROOT/usr/bin/gcc-nm"
export RANLIB="$ROOT/usr/bin/gcc-ranlib"
export STRIP="$ROOT/usr/bin/strip"
export LD="$ROOT/usr/bin/ld"

# <<< CHARD_MARCH_NATIVE >>>
CFLAGS="-march=native -O2 -pipe "
[[ -d "$ROOT/usr/include" ]] && CFLAGS+="-I$ROOT/usr/include "
[[ -d "$ROOT/include" ]] && CFLAGS+="-I$ROOT/include "
export CFLAGS

COMMON_FLAGS="-march=native -O2 -pipe"
FCFLAGS="$COMMON_FLAGS"
FFLAGS="$COMMON_FLAGS"

CXXFLAGS="$CFLAGS"
# <<< END CHARD_MARCH_NATIVE >>>

LDFLAGS=""
[[ -d "$ROOT/usr/lib64" ]] && LDFLAGS+="-L$ROOT/usr/lib64 "
[[ -d "$ROOT/lib64" ]] && LDFLAGS+="-L$ROOT/lib64 "
[[ -d "$ROOT/usr/local/lib64" ]] && LDFLAGS+="-L$ROOT/usr/local/lib64 "
[[ -d "$ROOT/usr/lib" ]] && LDFLAGS+="-L$ROOT/usr/lib "
[[ -d "$ROOT/lib" ]] && LDFLAGS+="-L$ROOT/lib "
[[ -d "$ROOT/usr/local/lib" ]] && LDFLAGS+="-L$ROOT/usr/local/lib "

export LDFLAGS
export FCFLAGS
export FFLAGS
FLATPAK_BWRAP="/usr/local/bubblepatch/bin/bwrap"
export FLATPAK_BWRAP
export 

OPT_BINS=()
for d in "$ROOT/opt"/*/bin; do
    [[ -d "$d" ]] && OPT_BINS+=("$d")
done

PATHS_TO_ADD=(
    #"$ROOT/usr/local/bwrap-0.11/bin"
    "$ROOT/usr/local/bubblepatch/bin"
    "$ROOT/usr/local/flatpak-1.16.3/bin"
    "$ROOT/usr/local/sbin"
    "$ROOT/usr/local/bin"
    "$ROOT/usr/bin"
    "$HOME/.local/bin"
    "$HOME/.cargo/bin"
    "${OPT_BINS[@]}"
    "$ROOT/usr/local/google/cros-containers/bin"
)

LIBS_TO_ADD=(
	"$ROOT/usr/local/lib/mali-native"
    "$ROOT/usr/lib64"
    "$ROOT/lib64"
    "$ROOT/usr/lib"
    "$ROOT/usr/lib32"
    "$ROOT/lib"
    "$HOME/.local/lib"
    "$LLVM_DIR/lib"
    "$ROOT/usr/local/google/cros-containers/lib"
)

unique_join() {
    local seen=()
    local result=()
    local p part
    for arg in "$@"; do
        while IFS= read -r -d ':' part || [[ -n "$part" ]]; do
            p="${part%/}"
            [[ -z "$p" || ! -d "$p" ]] && continue
            local found=0
            for s in "${seen[@]}"; do [[ "$s" == "$p" ]] && found=1 && break; done
            (( found )) || { seen+=("$p"); result+=("$p"); }
        done < <(printf '%s:' "$arg")
    done
    local IFS=':'
    echo "${result[*]}"
}

export PATH="$(unique_join "${PATHS_TO_ADD[@]}" "$PATH")"
# Unset LD_LIBRARY_PATH for anything not ARM64
if [[ "$(uname -m)" == "aarch64" || "$(uname -m)" == "arm64" ]]; then
    export LD_LIBRARY_PATH="$(unique_join "${LIBS_TO_ADD[@]}" "$LD_LIBRARY_PATH")"
else
    unset LD_LIBRARY_PATH
fi
export MAGIC="$ROOT/usr/share/file/misc/magic.mgc"
export GIT_TEMPLATE_DIR="$ROOT/usr/share/git-core/templates"
export CPPFLAGS="-I$ROOT/usr/include"
export ACLOCAL_PATH="$ROOT/usr/share/aclocal${ACLOCAL_PATH:+:$ACLOCAL_PATH}"
export M4PATH="$ROOT/usr/share/m4${M4PATH:+:$M4PATH}"
export MANPATH="$ROOT/usr/share/man:$ROOT/usr/local/share/man${MANPATH:+:$MANPATH}"
export XDG_DATA_DIRS="$ROOT/usr/local/flatpak-1.16.3/var/lib/flatpak/exports/share:$ROOT/usr/share:$ROOT/usr/local/share:/usr/share/flatpak/exports/share:/var/lib/flatpak/exports/share:$HOME/.local/share/flatpak/exports/share"
export DISPLAY=":0"
export GDK_BACKEND="wayland"
export CLUTTER_BACKEND="wayland"
export WAYLAND_DISPLAY="$(find "$XDG_RUNTIME_DIR" -maxdepth 1 -type s -name 'wayland-*' -printf '%f\n' 2>/dev/null | sort -V | head -n1)"
WAYLAND_DISPLAY_NUMBER="${WAYLAND_DISPLAY##*wayland-}"
export WAYLAND_DISPLAY_LOW_DENSITY="wayland-$((WAYLAND_DISPLAY_NUMBER + 1))"
export EGL_PLATFORM=wayland

ARCH="$(uname -m)"

if [ "$ARCH" = "x86_64" ]; then
    export PULSE_SERVER=unix:/run/chrome/pulse/native
fi

if [ -z "$DBUS_SESSION_BUS_ADDRESS" ]; then
    eval "$(dbus-launch --sh-syntax)"
    export DBUS_SESSION_BUS_ADDRESS
    export DBUS_SESSION_BUS_PID
fi

case "$DBUS_SESSION_BUS_ADDRESS" in
    unix:path=$CHARD_ROOT/*)
        STRIPPED_DBUS_ADDRESS="unix:path=${DBUS_SESSION_BUS_ADDRESS#unix:path=$CHARD_ROOT}"
        ;;
    *)
        STRIPPED_DBUS_ADDRESS="$DBUS_SESSION_BUS_ADDRESS"
        ;;
esac

sudo tee "/.chard_dbus" >/dev/null <<EOF
export DBUS_SESSION_BUS_ADDRESS='$STRIPPED_DBUS_ADDRESS'
export DBUS_SESSION_BUS_PID='$DBUS_SESSION_BUS_PID'
EOF

ARCH=$(uname -m)
if [[ "$ARCH" == "x86_64" ]]; then
    export LIBGL_DRIVERS_PATH="$ROOT/usr/lib64/dri"
    export LIBEGL_DRIVERS_PATH="$ROOT/usr/lib64/dri"
elif [[ "$ARCH" == "aarch64" ]]; then
    export LIBGL_DRIVERS_PATH="$ROOT/usr/lib/dri"
    export LIBEGL_DRIVERS_PATH="$ROOT/usr/lib/dri"
fi

#export LD_LIBRARY_PATH=/usr/lib64${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}
export LIBGL_ALWAYS_INDIRECT=0
# export QT_QPA_PLATFORM=wayland 
# Moving to x11 for icon support
export QT_QPA_PLATFORM=xcb
export GDK_BACKEND=x11
export SOMMELIER_DRM_DEVICE=/dev/dri/renderD128
export SOMMELIER_GLAMOR=1
export SOMMELIER_VERSION=0.20

chard_sort() {
    pacman -Qi | awk '
    /^Name/ {name=$3}
    /^Installed Size/ {print name, $4 $5}
    ' | sort -h -k2
}

# Chard Scale
: "${CHARD_SCALE:=1.25}"
: "${XCURSOR_SIZE:=32}"
: "${XCURSOR_THEME:=Adwaita}"
export GDK_SCALE="$CHARD_SCALE"
export GDK_DPI_SCALE="$CHARD_SCALE"
export QT_SCALE_FACTOR="$CHARD_SCALE"
export QT_AUTO_SCREEN_SCALE_FACTOR=1
export QT_WAYLAND_FORCE_DPI=$(awk "BEGIN {print int(96 * $CHARD_SCALE)}")
export ELECTRON_FORCE_DEVICE_SCALE_FACTOR="$CHARD_SCALE"
export _JAVA_OPTIONS="-Dsun.java2d.uiScale=$CHARD_SCALE"
export XCURSOR_SIZE
export XCURSOR_THEME

safe_wine() {
    wineserver -k 2>/dev/null
    pkill -9 -f 'wine|winedevice|wineserver' 2>/dev/null
    sleep 0.5
    rm -rf ~/.wine/*.lock ~/.wine/dosdevices/* 2>/dev/null
    winegui
}

##################################################################################################
if [[ -z "$LIBVA_DRIVER_NAME" ]]; then
    if [[ -e /dev/dri/renderD128 ]]; then
        _DRIVER=$(LIBVA_DISPLAY=drm vainfo --display drm --device /dev/dri/renderD128 2>/dev/null \
            | grep -oP '(?<=Driver version: ).*' | head -1)
        case "$_DRIVER" in
            *iHD*)   LIBVA_DRIVER_NAME="iHD" ;;
            *i965*)  LIBVA_DRIVER_NAME="i965" ;;
            *radeon*|*r600*|*radeonsi*) LIBVA_DRIVER_NAME="radeonsi" ;;
            *nvidia*|*NVD*) LIBVA_DRIVER_NAME="nvidia" ;;
        esac
    fi
fi

export LIBVA_DRIVER_NAME="$LIBVA_DRIVER_NAME"
export LIBVA_DISPLAY="drm"
export LIBGL_DRIVERS_PATH="$LIBGL_DRIVERS_PATH"
export LIBEGL_DRIVERS_PATH="$LIBEGL_DRIVERS_PATH"

if [ "$ARCH" = "x86_64" ]; then
    GPU_ID="$(cat /sys/class/drm/${SOMMELIER_DRM_DEVICE#/dev/dri}/device/device 2>/dev/null)"
    GPU_DEC=$((0x${GPU_ID#0x}))

    if (( GPU_DEC >= 0x7d40 && GPU_DEC <= 0x7eff )); then
        export MESA_VK_WSI_DEBUG=buffer
    else
        export MESA_VK_WSI_DEBUG=linear
    fi
else
    export MESA_VK_WSI_DEBUG=linear
fi

REQUIRED_DIR="/home/chronos/user/MyFiles/Downloads"

if [ -d "$REQUIRED_DIR" ]; then
    if [ "$ARCH" = "aarch64" ]; then
        BASE_DIR="/usr/local/lib/mali-native"
        ICD_JSON="$BASE_DIR/mali_icd.json"
        LAYER_DIR="$BASE_DIR/layers"
        export SDL_VIDEODRIVER=wayland,x11
        export SDL_VIDEO_DRIVER=wayland,x11
        export DISPLAY="${DISPLAY:-:0}"
        export WAYLAND_DISPLAY="${WAYLAND_DISPLAY:-wayland-0}"
        export VTEST_SOCKET_NAME=/run/chrome/virgl_test_server
        export MALI_ZINK_KOPPER_WAYLAND=1
        unset LIBGL_ALWAYS_SOFTWARE GALLIUM_DRIVER MESA_LOADER_DRIVER_OVERRIDE VN_DEBUG
        CHARD_VK_BACKEND=default
        if [ -f "$ICD_JSON" ]; then
            export VK_DRIVER_FILES="$ICD_JSON"
            export VK_ICD_FILENAMES="$ICD_JSON"
            if [ -d "$LAYER_DIR" ]; then
                export VK_ADD_IMPLICIT_LAYER_PATH="$LAYER_DIR${VK_ADD_IMPLICIT_LAYER_PATH:+:$VK_ADD_IMPLICIT_LAYER_PATH}"
            fi
            CHARD_VK_BACKEND=mali
        else
            _venus=$(ls /usr/share/vulkan/icd.d/virtio_icd*.json 2>/dev/null | head -1)
            if [ -n "$_venus" ] && [ -S "$VTEST_SOCKET_NAME" ]; then
                export VK_DRIVER_FILES="$_venus"
                export VK_ICD_FILENAMES="$_venus"
                export VN_DEBUG=vtest
                CHARD_VK_BACKEND=venus
            else
                unset VK_DRIVER_FILES VK_ICD_FILENAMES
            fi
            unset _venus
        fi

        _gl="${CHARD_GL:-auto}"
        if [ "$_gl" = auto ]; then
            if [ -S "$VTEST_SOCKET_NAME" ]; then _gl=virgl
            elif [ "$CHARD_VK_BACKEND" != default ]; then _gl=zink
            else _gl=sw
            fi
        fi
        case "$_gl" in
            virgl)
                export GALLIUM_DRIVER=virpipe
                ;;
            zink)
                export MESA_LOADER_DRIVER_OVERRIDE=zink
                export GALLIUM_DRIVER=zink
                export LIBGL_ALWAYS_SOFTWARE=1
                ;;
            sw)
                export LIBGL_ALWAYS_SOFTWARE=1
                ;;
        esac
        export CHARD_VK_BACKEND CHARD_GL_BACKEND="$_gl"
        unset _gl
    fi
fi

# Fix me later
export LIBDECOR_PLUGIN_DIR=/nonexistent

# pressure-vessel
export PRESSURE_VESSEL_BWRAP=/usr/local/bubblepatch/bin/bwrap

alias winegui='safe_wine'
# KSP
alias ksp='LC_ALL=C ./KSP_x86_64'
# Blender
alias blender='/bin/chard_blender'
# Sober
alias sober='/bin/chard_flatpak run org.vinegarhq.Sober'
# Flatpak_ns
alias flatpak_ns='/bin/chard_flatpak_ns'
# xcb
alias pcsx2-qt='QT_QPA_PLATFORM=xcb pcsx2-qt'
alias kiwix-desktop='QT_QPA_PLATFORM=xcb kiwix-desktop'
alias seamonkey='GDK_BACKEND=x11 seamonkey'
alias gvim='wx gvim'
alias prismlauncher='chard_prismlauncher'
alias cs='chard_sommelier'
alias smrt='SMRT'
alias gparted='sudo -E gparted'
alias isoimagewriter='QT_QPA_PLATFORM=xcb isoimagewriter'
alias kdenlive='QT_QPA_PLATFORM=xcb kdenlive'

alias autoclicker='sudo -E autoclicker'
alias ls='ls --color=auto'
#dbus-daemon --system --fork 2>/dev/null

# Steam
alias steam='/bin/chard_steam'

# Firefox
alias firefox='/bin/chard_firefox'
alias torbrowser-launcher='/bin/chard_tor'
alias thunderbird='/bin/chard_thunderbird'

# Brave
alias brave='brave --force-dark-mode --enable-features=WebUIDarkMode'
# --ozone-platform=wayland causes crashes
# Chrome
alias chrome='google-chrome-stable'

# Flatpak
alias flatpak='/bin/chard_flatpak'

# Dolphin
alias dolphin='QT_QPA_PLATFORM=xcb dolphin'

# Gwenview
alias gwenview='QT_QPA_PLATFORM=xcb gwenview'

# Handbrake
alias handbrake='DBUS_SESSION_BUS_ADDRESS="" ghb'

# Handbrake
alias obs='chard_obs'

# virtm
alias virtm='sudo -E virtm'
# gedit
alias gedit='/bin/chard_gedit'
# KDE Plasma
alias plasmashell='/bin/chard_plasma'
# QEMU
alias qemu-system-x86_64='/bin/chard_qemu'
alias qemu-system-aarch64='/bin/chard_qemu'
# DennyL's FastFetch alias
alias ffa='fastfetch -c all.jsonc'
# Gparted
alias gparted='/bin/chard_gparted'
# Heroic
alias heroic='/bin/chard_heroic'
# Appfinder
alias xfce4-appfinder='/bin/chard_appfinder'
# Discord
alias discord='/bin/chard_discord'
# Bazaar
alias bazaar='/bin/chard_bazaar'
# GPU Screen Recorder Cli
alias gpusrc='/bin/chard_gpusrc'
# GPU Screen Recorder Ui
alias gpusr='/bin/chard_gpusr'
# XFCE4 commented out 
#alias xfce4-about='chard_xfce4 xfce4-about'
#alias xfce4-accessibility-settings='xfce4-accessibility-settings'
#alias xfce4-appearance-settings='chard_xfce4 xfce4-appearance-settings'
#alias xfce4-appfinder='chard_xfce4 xfce4-appfinder'
#alias xfce4-color-settings='chard_xfce4 xfce4-color-settings'
#alias xfce4-display-settings='chard_xfce4 xfce4-display-settings'
#alias xfce4-find-cursor='chard_xfce4 xfce4-find-cursor'
#alias xfce4-keyboard-settings='chard_xfce4 xfce4-keyboard-settings'
#alias xfce4-kiosk-query='chard_xfce4 xfce4-kiosk-query'
#alias xfce4-mime-helper='chard_xfce4 xfce4-mime-helper'
#alias xfce4-mime-settings='chard_xfce4 xfce4-mime-settings'
#alias xfce4-mouse-settings='chard_xfce4 xfce4-mouse-settings'
#alias xfce4-panel='chard_xfce4 xfce4-panel'
#alias xfce4-popup-applicationsmenu='chard_xfce4 xfce4-popup-applicationsmenu'
#alias xfce4-session-logout='chard_xfce4 xfce4-session-logout'
#alias xfce4-session-settings='chard_xfce4 xfce4-session-settings'
#alias xfce4-settings-editor='chard_xfce4 xfce4-settings-editor'
#alias xfce4-settings-manager='chard_xfce4 xfce4-settings-manager'
#alias xfce4-taskmanager='chard_xfce4 xfce4-taskmanager'
#alias xfce4-terminal='chard_xfce4 xfce4-terminal'
#alias powercontrol-gui='chard_xfce4 powercontrol-gui'
# chard_gpusr
alias rec='/bin/chard_gpusr'

export CROSD=~/user/MyFiles/Downloads/

command -v chard_refresh >/dev/null && chard_refresh

# vkgears bandaid
vkgears() { LIBDECOR_PLUGIN_DIR="" command vkgears "$@"; }

# ELF magic AppImage detection to drop LD_LIBRARY_PATH and re-source .bashrc after it closes. Thanks to i-am-days for this idea! 
_appimage_pre() {
  [[ -n ${LD_LIBRARY_PATH+x} ]] || return 0
  local re='^("[^"]*"|'\''[^'\'']*'\''|([^[:space:]\\;|&<>]|\\.)+)' w
  [[ $BASH_COMMAND =~ $re ]] || return 0
  w=${BASH_REMATCH[1]}
  case $w in
    \"*\"|\'*\') w=${w:1:${#w}-2} ;;
    *) w=${w//\\/} ;;
  esac
  [[ $w == "~/"* ]] && w=$HOME/${w:2}
  if [[ $w != */* ]]; then
    [[ $(type -t -- "$w") == file ]] || return 0
    w=$(type -P -- "$w")
  fi
  [[ -f $w && -r $w ]] || return 0
  [[ $(od -An -tx1 -j8 -N3 -- "$w" 2>/dev/null) == " 41 49 0"[12] ]] || return 0
  _appimage_saved=$LD_LIBRARY_PATH
  unset LD_LIBRARY_PATH
}

_appimage_post() {
  local rc=$?
  if [[ -n ${_appimage_saved+x} ]]; then
    export LD_LIBRARY_PATH=$_appimage_saved
    unset _appimage_saved
  fi
  return "$rc"
}

if [[ $- == *i* ]]; then
  trap '_appimage_pre' DEBUG
  [[ ${PROMPT_COMMAND[*]} == *_appimage_post* ]] ||
    PROMPT_COMMAND="_appimage_post${PROMPT_COMMAND:+; $PROMPT_COMMAND}"
fi

export EDITOR=gedit
source "$HOME/.${USER}rc"
# <<< CHARD_SMRT >>>
SMRT_ENV_FILE="$HOME/.smrt_env.sh"

smrt_refresh_prompt() {
    [[ -f "$SMRT_ENV_FILE" ]] && source "$SMRT_ENV_FILE" 2>/dev/null
}

case "$PROMPT_COMMAND" in
  *smrt_refresh_prompt*) ;;
  *) PROMPT_COMMAND="smrt_refresh_prompt; $PROMPT_COMMAND" ;;
esac
# <<< END_CHARD_SMRT >>>

# <<< END CHARD .BASHRC >>>
