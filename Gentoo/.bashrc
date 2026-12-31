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

ARCH=$(uname -m)
case "$ARCH" in
    x86_64) CHOST=x86_64-pc-linux-gnu ;;
    aarch64) CHOST=aarch64-unknown-linux-gnu ;;
    *) echo "Unknown architecture: $ARCH"; exit 1 ;;
esac

ARCH="aarch64"
sed -n -e "s|^${ARCH}[[:space:]]\+\([^[:space:]]\+\)[[:space:]]\+\([^[:space:]]\+\).*$|\1::\2|p" /usr/portage/profiles/profiles.desc > /dev/null 2>&1
ARCH="arm64"
sed -n -e "s|^${ARCH}[[:space:]]\+\([^[:space:]]\+\)[[:space:]]\+\([^[:space:]]\+\).*$|\1::\2|p" /usr/portage/profiles/profiles.desc > /dev/null 2>&1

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
export SANDBOX="$ROOT/usr/bin/sandbox"
export GIT_EXEC_PATH="$ROOT/usr/libexec/git-core"
export PYTHONMULTIPROCESSING_START_METHOD=fork

export PORTDIR="$ROOT/usr/portage"
export DISTDIR="$ROOT/var/cache/distfiles"
export PKGDIR="$ROOT/var/cache/packages"
export PORTAGE_TMPDIR="$ROOT/var/tmp"

# <<< CHARD_XDG_RUNTIME_DIR >>>
export XDG_RUNTIME_DIR=""
# <<< END CHARD_XDG_RUNTIME_DIR >>>

all_perl_versions=()

if [[ ${#all_perl_versions[@]} -eq 0 ]]; then
    PERL_BASES=("$ROOT/usr/lib64/perl5" "$ROOT/usr/local/lib64/perl5" "$ROOT/usr/lib/perl5" "$ROOT/usr/lib64/perl5")
    for base in "${PERL_BASES[@]}"; do
        [[ -d "$base" ]] || continue
        for dir in "$base"/*; do
            [[ -d "$dir" ]] || continue
            ver=$(basename "$dir" | grep -oP '^[0-9]+\.[0-9]+')
            [[ -n "$ver" ]] && all_perl_versions+=("$ver")
        done
    done
fi

mapfile -t all_perl_versions < <(printf '%s\n' "${all_perl_versions[@]}" | sort -V | uniq)

third_latest_perl=""
if (( ${#all_perl_versions[@]} >= 3 )); then
    third_latest_perl="${all_perl_versions[-3]}"
elif (( ${#all_perl_versions[@]} > 0 )); then
    third_latest_perl="${all_perl_versions[0]}"
fi

PERL5LIB=""
if [[ -n "$third_latest_perl" ]]; then
    PERL_BASES=("$ROOT/usr/lib64/perl5" "$ROOT/usr/local/lib64/perl5" "$ROOT/usr/lib/perl5" "$ROOT/usr/lib64/perl5")
    for base in "${PERL_BASES[@]}"; do
        for sub in "" "vendor_perl" "$CHOST" "vendor_perl/$CHOST"; do
            dir="$base/$third_latest_perl/$sub"
            if [[ -d "$dir" ]]; then
                PERL5LIB="$dir${PERL5LIB:+:$PERL5LIB}"
            fi
        done
    done
    export PERL5LIB
fi

PYEXEC_BASE="$ROOT/usr/lib/python-exec"
all_python_versions=()

if (( ${#all_python_versions[@]} == 0 )); then
    mapfile -t all_python_dirs < <(ls -1 "$PYEXEC_BASE" 2>/dev/null | grep -E '^python[0-9]+\.[0-9]+$' | sort -V)
    for d in "${all_python_dirs[@]}"; do
        ver="${d#python}"
        [[ -n "$ver" ]] && all_python_versions+=("$ver")
    done
fi

mapfile -t all_python_versions < <(printf '%s\n' "${all_python_versions[@]}" | sort -V | uniq)

latest_python=""
third_latest_python=""

if (( ${#all_python_versions[@]} > 0 )); then
    latest_python="${all_python_versions[-1]}"
fi
if (( ${#all_python_versions[@]} >= 3 )); then
    third_latest_python="${all_python_versions[-3]}"
elif (( ${#all_python_versions[@]} > 0 )); then
    third_latest_python="${all_python_versions[0]}"
fi

second_underscore="${third_latest_python//./_}"

export PYTHON_TARGETS="python${second_underscore}"
export PYTHON_SINGLE_TARGET="python${second_underscore}"

python_site_third="$ROOT/usr/lib/python${third_latest_python}/site-packages"
python_site_latest="$ROOT/usr/lib/python${latest_python}/site-packages"
export PYTHONPATH="${python_site_third}:${python_site_latest}${PYTHONPATH:+:$(realpath -m "$PYTHONPATH")}"

export PYEXEC_DIR="${PYEXEC_BASE}/python${third_latest_python}"
export EPYTHON="python${third_latest_python}"
export PYTHON="python${third_latest_python}"
export PORTAGE_PYTHON="python${third_latest_python}"

if command -v python3 >/dev/null && python3 --version 2>&1 | grep -q "$latest_python"; then
    alias python3="$ROOT/usr/bin/python${third_latest_python}"
fi

all_gcc_versions=()

if [[ ${#all_gcc_versions[@]} -eq 0 && -d "$ROOT/usr/$CHOST/gcc-bin" ]]; then
    for dir in "$ROOT/usr/$CHOST/gcc-bin"/*; do
        [[ -d "$dir" ]] || continue
        ver=$(basename "$dir")
        [[ $ver =~ ^[0-9]+$ ]] && all_gcc_versions+=("$ver")
    done
fi

mapfile -t all_gcc_versions < <(printf '%s\n' "${all_gcc_versions[@]}" | sort -V | uniq)

third_latest_gcc=""
if (( ${#all_gcc_versions[@]} >= 3 )); then
    third_latest_gcc="${all_gcc_versions[-3]}"
elif (( ${#all_gcc_versions[@]} > 0 )); then
    third_latest_gcc="${all_gcc_versions[0]}"
fi

if [[ -n "$third_latest_gcc" && -n "$CHOST" ]]; then
    gcc_bin_path="$ROOT/usr/$CHOST/gcc-bin/${third_latest_gcc}"
    gcc_lib_path="$ROOT/usr/lib/gcc/$CHOST/${third_latest_gcc}"
fi

#export PATH="$gcc_bin_path:$PATH"
#export LD_LIBRARY_PATH="$gcc_lib_path${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

LLVM_BASE="$ROOT/usr/lib/llvm"
all_llvm_versions=()
if [[ -d "$LLVM_BASE" ]]; then
    for d in "$LLVM_BASE"/*/; do
        [[ -d "$d" ]] || continue
        ver=$(basename "$d" | grep -oP '^[0-9]+(\.[0-9]+)?')
        [[ -n "$ver" ]] && all_llvm_versions+=("$ver")
    done
fi

mapfile -t all_llvm_versions < <(printf '%s\n' "${all_llvm_versions[@]}" | sort -V | uniq)

latest_llvm=""
third_latest_llvm=""

if (( ${#all_llvm_versions[@]} > 0 )); then
    latest_llvm="${all_llvm_versions[-1]}"
fi
if (( ${#all_llvm_versions[@]} >= 3 )); then
    third_latest_llvm="${all_llvm_versions[-3]}"
elif (( ${#all_llvm_versions[@]} > 0 )); then
    third_latest_llvm="${all_llvm_versions[0]}"
fi

LLVM_DIR=""
LLVM_LIB_DIR=""

if [[ -n "$third_latest_llvm" ]]; then
    LLVM_DIR="$LLVM_BASE/$third_latest_llvm"
    export LLVM_DIR
    export LLVM_VERSION="$third_latest_llvm"
    if [[ -d "$LLVM_DIR/lib64" ]]; then
        LLVM_LIB_DIR="$LLVM_DIR/lib64"
    elif [[ -d "$LLVM_DIR/lib" ]]; then
        LLVM_LIB_DIR="$LLVM_DIR/lib"
    fi
fi

LLVM_LATEST_LIB_DIR=""
if [[ -n "$latest_llvm" && "$latest_llvm" != "$third_latest_llvm" ]]; then
    if [[ -d "$LLVM_BASE/$latest_llvm/lib64" ]]; then
        LLVM_LATEST_LIB_DIR="$LLVM_BASE/$latest_llvm/lib64"
    elif [[ -d "$LLVM_BASE/$latest_llvm/lib" ]]; then
        LLVM_LATEST_LIB_DIR="$LLVM_BASE/$latest_llvm/lib"
    fi
fi

export CC="$ROOT/usr/bin/gcc"
export CXX="$ROOT/usr/bin/g++"
export AR="$ROOT/usr/bin/ar"
export NM="$ROOT/usr/bin/gcc-nm"
export RANLIB="$ROOT/usr/bin/gcc-ranlib"
export STRIP="$ROOT/usr/bin/strip"
export LD="$ROOT/usr/bin/ld"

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

# <<< CHARD_MARCH_NATIVE >>>
CFLAGS="-march=tigerlake -mabm -mno-kl -mno-sgx -mno-widekl -mshstk --param=l1-cache-line-size=64 --param=l1-cache-size=48 --param=l2-cache-size=6144 -O2 -pipe"
COMMON_FLAGS="-march=tigerlake -mabm -mno-kl -mno-sgx -mno-widekl -mshstk --param=l1-cache-line-size=64 --param=l1-cache-size=48 --param=l2-cache-size=6144 -O2 -pipe"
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

PATHS_TO_ADD=(
    #"$ROOT/usr/local/bwrap-0.11/bin"
    "$ROOT/usr/local/bubblepatch/bin"
    "$ROOT/usr/local/flatpak-1.16.3/bin"
    "$PYEXEC_DIR"
    "$ROOT/usr/bin"
    "$ROOT/bin"
    "$gcc_bin_path"
    "$LLVM_BASE/$latest_llvm/bin"
    "$LLVM_DIR/bin"
    "$ROOT/usr/local/bin"
)
LIBS_TO_ADD=(
    "$ROOT/usr/local/lib/mali-native"
    "$ROOT/usr/lib64"
    "$ROOT/lib64"
    "$ROOT/usr/lib"
    "$ROOT/lib"
    "$gcc_lib_path"
    "$LLVM_LATEST_LIB_DIR"
    "$LLVM_LIB_DIR"
)
PKG_TO_ADD=(
    "$ROOT/usr/lib64/pkgconfig"
    "$ROOT/usr/lib/pkgconfig"
    "$ROOT/usr/local/lib/pkgconfig"
    "$ROOT/usr/local/share/pkgconfig"
    "$LLVM_LATEST_LIB_DIR/pkgconfig"
    "$LLVM_LIB_DIR/pkgconfig"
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
export LD_LIBRARY_PATH="$(unique_join "${LIBS_TO_ADD[@]}" "$LD_LIBRARY_PATH")"
export PKG_CONFIG_PATH="$(unique_join "${PKG_TO_ADD[@]}" "$PKG_CONFIG_PATH")"
export MAGIC="$ROOT/usr/share/misc/magic.mgc"
export GIT_TEMPLATE_DIR="$ROOT/usr/share/git-core/templates"
export CPPFLAGS="-I$ROOT/usr/include"
export ACLOCAL_PATH="$ROOT/usr/share/aclocal${ACLOCAL_PATH:+:$ACLOCAL_PATH}"
export M4PATH="$ROOT/usr/share/m4${M4PATH:+:$M4PATH}"
export MANPATH="$ROOT/usr/share/man:$ROOT/usr/local/share/man${MANPATH:+:$MANPATH}"
export XDG_DATA_DIRS="$ROOT/usr/local/flatpak-1.16.3/var/lib/flatpak/exports/share:$ROOT/usr/share:$ROOT/usr/local/share:/usr/share/flatpak/exports/share:/var/lib/flatpak/exports/share:$HOME/.local/share/flatpak/exports/share"
export DISPLAY=":0"
export GDK_BACKEND="wayland"
export CLUTTER_BACKEND="wayland"
export WAYLAND_DISPLAY=wayland-0
export WAYLAND_DISPLAY_LOW_DENSITY=wayland-1
export EGL_PLATFORM=wayland

# For Icon Support
export QT_QPA_PLATFORM=xcb
export GDK_BACKEND=x11

if [ -z "$DBUS_SESSION_BUS_ADDRESS" ]; then
    eval "$(dbus-launch --sh-syntax )"
    export DBUS_SESSION_BUS_ADDRESS
    export DBUS_SESSION_BUS_PID
fi

CHARD_DBUS_ADDRESS="${DBUS_SESSION_BUS_ADDRESS/unix:path=\/tmp\//unix:path=$CHARD_ROOT\/tmp\/}"

sudo tee "/.chard_dbus" >/dev/null <<EOF
export DBUS_SESSION_BUS_ADDRESS='$CHARD_DBUS_ADDRESS'
export DBUS_SESSION_BUS_PID='$DBUS_SESSION_BUS_PID'
EOF

export LIBGL_DRIVERS_PATH="/usr/lib64/dri:/usr/lib/dri"
export LIBEGL_DRIVERS_PATH="/usr/lib64/dri:/usr/lib/dri"

#export LD_LIBRARY_PATH=/usr/lib64${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}
export LIBGL_ALWAYS_INDIRECT=0
export QT_QPA_PLATFORM=wayland
export SOMMELIER_DRM_DEVICE=/dev/dri/renderD128
export SOMMELIER_GLAMOR=1
export SOMMELIER_VERSION=0.20
export PULSE_SERVER=unix:/run/chrome/pulse/native

obs() {
    export QT_QPA_PLATFORM=xcb
    export OBS_VKCAPTURE=1
    export OBS_GAMECAPTURE=1
    local LD_PRELOAD_LIBS=(
        "/usr/lib64/obs-plugins/linux-vkcapture.so"
        "/usr/lib64/obs_glcapture/libobs_glcapture.so"
    )
    local LD_PRELOAD=""
    for lib in "${LD_PRELOAD_LIBS[@]}"; do
        [[ -f "$lib" ]] && LD_PRELOAD="${LD_PRELOAD:+$LD_PRELOAD:}$lib"
    done
    export LD_PRELOAD
    /usr/bin/obs "$@" &
}

if [ -z "$XFCE_STARTED" ] && [ ! -f /tmp/.xfce_started ]; then
    export XFCE_STARTED=1
    if ! pgrep -x "startxfce4" >/dev/null 2>&1; then
        nohup sudo -u $USER bash -c 'DISPLAY=:1 startxfce4 >/tmp/xfce4.log 2>&1 &' &
        touch /tmp/.xfce_started
    fi
fi

MAKECONF="$ROOT/etc/portage/make.conf"
if [[ -w "$MAKECONF" ]]; then
    sed -i "/^PYTHON_TARGETS=/d" "$MAKECONF"
    sed -i "/^PYTHON_SINGLE_TARGET=/d" "$MAKECONF"
    echo "PYTHON_TARGETS=\"python${second_underscore}\"" >> "$MAKECONF"
    echo "PYTHON_SINGLE_TARGET=\"python${second_underscore}\"" >> "$MAKECONF"
fi

eselect python set "python${second_underscore}" 2>/dev/null || true
eselect python set --python3 "python${second_underscore}" 2>/dev/null || true

# Chard Scale
: "${CHARD_SCALE:=1.25}"
: "${XCURSOR_SIZE:=32}"
: "${XCURSOR_THEME:=Adwaita}"
export GDK_SCALE="$CHARD_SCALE"
export GDK_DPI_SCALE=1
export QT_SCALE_FACTOR="$CHARD_SCALE"
export QT_AUTO_SCREEN_SCALE_FACTOR=1
export QT_WAYLAND_FORCE_DPI=$(awk "BEGIN {print int(96 * $CHARD_SCALE)}")
export ELECTRON_FORCE_DEVICE_SCALE_FACTOR="$CHARD_SCALE"
export _JAVA_OPTIONS="-Dsun.java2d.uiScale=$CHARD_SCALE"
export XCURSOR_SIZE
export XCURSOR_THEME

# pressure-vessel
export PRESSURE_VESSEL_BWRAP=/usr/local/bubblepatch/bin/bwrap

# Steam
alias steam='/bin/chard_steam'

# Firefox
alias firefox-bin='chard_firefox'
alias firefox='chard_firefox'
alias torbrowser-launcher='/bin/chard_tor'
alias thunderbird='/bin/chard_thunderbird'
alias torbrowser-launcher-bin='/bin/chard_tor'
alias thunderbird-bin='/bin/chard_thunderbird'

# Brave
alias brave='brave-browser-stable --force-dark-mode --enable-features=WebUIDarkMode'

# xcb
alias pcsx2-qt='QT_QPA_PLATFORM=xcb pcsx2-qt'
alias seamonkey='GDK_BACKEND=x11 seamonkey'
alias cs='chard_sommelier'
alias smrt='SMRT'

# Gparted
alias gparted='/bin/chard_gparted'
export EMERGE_DEFAULT_OPTS=--quiet-build=y
dbus-daemon --system --fork 2>/dev/null

# GPU Screen Recorder Cli
alias gpusrc='/bin/chard_gpusrc'
# GPU Screen Recorder Ui
alias gpusr='/bin/chard_gpusr'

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

# XFCE4
alias xfce4-about='chard_xfce4 xfce4-about'
alias xfce4-accessibility-settings='xfce4-accessibility-settings'
alias xfce4-appearance-settings='chard_xfce4 xfce4-appearance-settings'
alias xfce4-appfinder='chard_xfce4 xfce4-appfinder'
alias xfce4-color-settings='chard_xfce4 xfce4-color-settings'
alias xfce4-display-settings='chard_xfce4 xfce4-display-settings'
alias xfce4-find-cursor='chard_xfce4 xfce4-find-cursor'
alias xfce4-keyboard-settings='chard_xfce4 xfce4-keyboard-settings'
alias xfce4-kiosk-query='chard_xfce4 xfce4-kiosk-query'
alias xfce4-mime-helper='chard_xfce4 xfce4-mime-helper'
alias xfce4-mime-settings='chard_xfce4 xfce4-mime-settings'
alias xfce4-mouse-settings='chard_xfce4 xfce4-mouse-settings'
alias xfce4-panel='chard_xfce4 xfce4-panel'
alias xfce4-popup-applicationsmenu='chard_xfce4 xfce4-popup-applicationsmenu'
alias xfce4-session-logout='chard_xfce4 xfce4-session-logout'
alias xfce4-session-settings='chard_xfce4 xfce4-session-settings'
alias xfce4-settings-editor='chard_xfce4 xfce4-settings-editor'
alias xfce4-settings-manager='chard_xfce4 xfce4-settings-manager'
alias xfce4-taskmanager='chard_xfce4 xfce4-taskmanager'
alias xfce4-terminal='chard_xfce4 xfce4-terminal'
alias powercontrol-gui='chard_xfce4 powercontrol-gui'

# virtm
alias virtm='sudo -E virtm'
# gedit
alias gedit='/bin/chard_gedit'
# autoclicker
alias autoclicker='sudo -E autoclicker'
# DennyL's FastFetch alias
alias ffa='fastfetch -c all.jsonc'
# Flatpak
alias flatpak='/bin/chard_flatpak'

# Patch Sober automatically
flatpak() {
    if [[ "$*" == "run org.vinegarhq.Sober" ]]; then
        exec /bin/chard_flatpak override --user --nosocket=wayland org.vinegarhq.Sober
    fi

    command flatpak "$@"
}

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
export FILEMANAGER=thunar
printf "y\n" | xdg-mime default thunar.desktop inode/directory 2>/dev/null
source "$HOME/.${USER}rc"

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

export CROSD=~/user/MyFiles/Downloads/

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
