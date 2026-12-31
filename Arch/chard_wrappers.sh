#!/bin/bash
RED=$'\033[31m'
GREEN=$'\033[32m'
YELLOW=$'\033[33m'
BLUE=$'\033[34m'
MAGENTA=$'\033[35m'
CYAN=$'\033[36m'
BOLD=$'\033[1m'
RESET=$'\033[0m'

sudo tee "/bin/chard_firefox" >/dev/null <<'EOF'
#!/bin/bash
CHARD_HOME=$(cat /.chard_home)
CHARD_USER=$(cat /.chard_user)
XDG_RUNTIME_DIR=$(cat /.xdg_runtime_dir)
HOME=/$CHARD_HOME
USER=$CHARD_USER
export HOME=/$CHARD_HOME
export USER=$CHARD_USER
export PATH=/usr/local/bubblepatch/bin:$PATH
xhost +SI:localuser:root >/dev/null 2>&1
exec sudo -u "$CHARD_USER" /bin/bash -c '
  XDG_RUNTIME_DIR=$(cat /.xdg_runtime_dir)
  export PATH=/usr/local/bubblepatch/bin:$PATH
  export PRESSURE_VESSEL_BWRAP=/usr/local/bubblepatch/bin/bwrap
  export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR}"
  PULSE_SERVER=unix:$XDG_RUNTIME_DIR/pulse/native
  export PULSE_SERVER=unix:$XDG_RUNTIME_DIR/pulse/native
  export MOZ_CUBEB_FORCE_PULSE=1
  export MOZ_ENABLE_WAYLAND=1
  export MOZ_GTK_TITLEBAR_DECORATION=client
  ARCH="$(uname -m)"
  if [ "$ARCH" = "aarch64" ]; then
    unset MESA_LOADER_DRIVER_OVERRIDE
    export LIBGL_ALWAYS_SOFTWARE=1
    export GALLIUM_DRIVER=virpipe
    export VTEST_SOCKET_NAME=/run/chrome/virgl_test_server
    export VK_DRIVER_FILES=/usr/share/vulkan/icd.d/virtio_icd.json
    export VK_ICD_FILENAMES=$VK_DRIVER_FILES
    export VN_DEBUG=vtest
    export DISPLAY="${DISPLAY:-:0}"
    export MOZ_WEBRENDER=1
    export MOZ_ACCELERATED=1
  fi
  exec /usr/bin/firefox "$@"
' bash "$@"
EOF

sudo chmod +x "/bin/chard_firefox"

sudo tee "/usr/bin/firefox" >/dev/null <<'EOF'
#!/bin/bash
CHARD_HOME=$(cat /.chard_home)
CHARD_USER=$(cat /.chard_user)
XDG_RUNTIME_DIR=$(cat /.xdg_runtime_dir)
HOME=/$CHARD_HOME
USER=$CHARD_USER
export HOME=/$CHARD_HOME
export USER=$CHARD_USER
export PATH=/usr/local/bubblepatch/bin:$PATH
xhost +SI:localuser:root >/dev/null 2>&1
exec sudo -u "$CHARD_USER" /bin/bash -c '
  XDG_RUNTIME_DIR=$(cat /.xdg_runtime_dir)
  export PATH=/usr/local/bubblepatch/bin:$PATH
  export PRESSURE_VESSEL_BWRAP=/usr/local/bubblepatch/bin/bwrap
  export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR}"
  PULSE_SERVER=unix:$XDG_RUNTIME_DIR/pulse/native
  export PULSE_SERVER=unix:$XDG_RUNTIME_DIR/pulse/native
  export MOZ_CUBEB_FORCE_PULSE=1
  export MOZ_ENABLE_WAYLAND=1
  export MOZ_GTK_TITLEBAR_DECORATION=client
  ARCH="$(uname -m)"
  if [ "$ARCH" = "aarch64" ]; then
    unset MESA_LOADER_DRIVER_OVERRIDE
    export LIBGL_ALWAYS_SOFTWARE=1
    export GALLIUM_DRIVER=virpipe
    export VTEST_SOCKET_NAME=/run/chrome/virgl_test_server
    export VK_DRIVER_FILES=/usr/share/vulkan/icd.d/virtio_icd.json
    export VK_ICD_FILENAMES=$VK_DRIVER_FILES
    export VN_DEBUG=vtest
    export DISPLAY="${DISPLAY:-:0}"
    export MOZ_WEBRENDER=1
    export MOZ_ACCELERATED=1
  fi
  exec /usr/lib/firefox/firefox "$@"
' bash "$@"
EOF

sudo chmod +x "/usr/bin/firefox"

sudo tee "/bin/chard_discord" >/dev/null <<'EOF'
#!/bin/bash
CHARD_HOME=$(cat /.chard_home)
CHARD_USER=$(cat /.chard_user)
XDG_RUNTIME_DIR=$(cat /.xdg_runtime_dir)
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR}"
HOME=/$CHARD_HOME
USER=$CHARD_USER
export HOME=/$CHARD_HOME
export USER=$CHARD_USER
fix_sandbox() {
    for base in \
        "$HOME/.config/discord" \
        "$HOME/.local/share/discord" \
        "/home/chronos/.config/discord" \
        "/home/chronos/user/.config/discord"
    do
        [ -d "$base" ] || continue
        find "$base" -type f -name chrome-sandbox 2>/dev/null | while read -r sb; do
            sudo chown root:root "$sb" 2>/dev/null || true
            sudo chmod 4755 "$sb" 2>/dev/null || true
        done
    done
}

fix_sandbox
exec /usr/bin/discord "$@"
EOF

sudo chmod +x "/bin/chard_discord"

sudo tee "/bin/chard_heroic" >/dev/null <<'EOF'
#!/bin/bash
CHARD_HOME=$(cat /.chard_home)
CHARD_USER=$(cat /.chard_user)
XDG_RUNTIME_DIR=$(cat /.xdg_runtime_dir)
HOME=/$CHARD_HOME
USER=$CHARD_USER
export HOME=/$CHARD_HOME
export USER=$CHARD_USER
export PATH=/usr/local/bubblepatch/bin:$PATH
export PRESSURE_VESSEL_BWRAP=/usr/local/bubblepatch/bin/bwrap
xhost +SI:localuser:$CHARD_USER >/dev/null 2>&1
sudo chown root:root /opt/Heroic/chrome-sandbox
sudo chmod 4755 /opt/Heroic/chrome-sandbox
exec /usr/bin/heroic "$@"
EOF

sudo chmod +x /bin/chard_heroic

sudo tee "/bin/chard_appfinder" >/dev/null <<'EOF'
#!/bin/bash
CHARD_HOME=$(cat /.chard_home)
CHARD_USER=$(cat /.chard_user)
XDG_RUNTIME_DIR=$(cat /.xdg_runtime_dir)
HOME=/$CHARD_HOME
USER=$CHARD_USER
export HOME=/$CHARD_HOME
export USER=$CHARD_USER
export HOME=/$CHARD_HOME
export USER=$CHARD_USER
sudo chmod u-s,g-s /usr/bin/xfce4-appfinder
exec /usr/bin/xfce4-appfinder "$@"
EOF

sudo chmod +x "/bin/chard_appfinder"

sudo tee "/bin/chard_gparted" >/dev/null <<'EOF'
#!/bin/bash
CHARD_HOME=$(cat /.chard_home)
CHARD_USER=$(cat /.chard_user)
XDG_RUNTIME_DIR=$(cat /.xdg_runtime_dir)
HOME=/$CHARD_HOME
USER=$CHARD_USER
export HOME=/$CHARD_HOME
export USER=$CHARD_USER
xhost +SI:localuser:root >/dev/null 2>&1
exec sudo /bin/bash -c '
  DISPLAY=:0
  ARCH="$(uname -m)"
  if [ "$ARCH" = "aarch64" ]; then
    unset MESA_LOADER_DRIVER_OVERRIDE
    export LIBGL_ALWAYS_SOFTWARE=1
    export GALLIUM_DRIVER=virpipe
    export VTEST_SOCKET_NAME=/run/chrome/virgl_test_server
    export VK_DRIVER_FILES=/usr/share/vulkan/icd.d/virtio_icd.json
    export VK_ICD_FILENAMES=$VK_DRIVER_FILES
    export VN_DEBUG=vtest
    export DISPLAY="${DISPLAY:-:0}"
    export MOZ_WEBRENDER=1
    export MOZ_ACCELERATED=1
  fi
  exec /usr/bin/gparted "$@"
' bash "$@"
EOF

sudo chmod +x "/bin/chard_gparted"

sudo tee "/bin/chard_tor" >/dev/null <<'EOF'
#!/bin/bash
CHARD_HOME=$(cat /.chard_home)
CHARD_USER=$(cat /.chard_user)
XDG_RUNTIME_DIR=$(cat /.xdg_runtime_dir)
HOME=/$CHARD_HOME
USER=$CHARD_USER
export HOME=/$CHARD_HOME
export USER=$CHARD_USER
xhost +SI:localuser:root >/dev/null 2>&1
exec sudo -u "$CHARD_USER" /bin/bash -c '
  XDG_RUNTIME_DIR=$(cat /.xdg_runtime_dir)
  PULSE_SERVER=unix:$XDG_RUNTIME_DIR/pulse/native
  export PULSE_SERVER=unix:$XDG_RUNTIME_DIR/pulse/native
  export MOZ_CUBEB_FORCE_PULSE=1
  export MOZ_ENABLE_WAYLAND=1
  export MOZ_GTK_TITLEBAR_DECORATION=client
  ARCH="$(uname -m)"
  if [ "$ARCH" = "aarch64" ]; then
    unset MESA_LOADER_DRIVER_OVERRIDE
    export LIBGL_ALWAYS_SOFTWARE=1
    export GALLIUM_DRIVER=virpipe
    export VTEST_SOCKET_NAME=/run/chrome/virgl_test_server
    export VK_DRIVER_FILES=/usr/share/vulkan/icd.d/virtio_icd.json
    export VK_ICD_FILENAMES=$VK_DRIVER_FILES
    export VN_DEBUG=vtest
    export DISPLAY="${DISPLAY:-:0}"
    export MOZ_WEBRENDER=1
    export MOZ_ACCELERATED=1
  fi
  exec /usr/bin/torbrowser-launcher "$@"
' bash "$@"
EOF

sudo chmod +x "/bin/chard_tor"

sudo tee "/bin/chard_thunderbird" >/dev/null <<'EOF'
#!/bin/bash
CHARD_HOME=$(cat /.chard_home)
CHARD_USER=$(cat /.chard_user)
XDG_RUNTIME_DIR=$(cat /.xdg_runtime_dir)
HOME=/$CHARD_HOME
USER=$CHARD_USER
export HOME=/$CHARD_HOME
export USER=$CHARD_USER
export PATH=/usr/local/bubblepatch/bin:$PATH
xhost +SI:localuser:root >/dev/null 2>&1
exec sudo -u "$CHARD_USER" /bin/bash -c '
  XDG_RUNTIME_DIR=$(cat /.xdg_runtime_dir)
  export PATH=/usr/local/bubblepatch/bin:$PATH
  export PRESSURE_VESSEL_BWRAP=/usr/local/bubblepatch/bin/bwrap
  PULSE_SERVER=unix:$XDG_RUNTIME_DIR/pulse/native
  export PULSE_SERVER=unix:$XDG_RUNTIME_DIR/pulse/native
  export MOZ_CUBEB_FORCE_PULSE=1
  export MOZ_ENABLE_WAYLAND=1
  export MOZ_GTK_TITLEBAR_DECORATION=client
  ARCH="$(uname -m)"
  if [ "$ARCH" = "aarch64" ]; then
    unset MESA_LOADER_DRIVER_OVERRIDE
    export LIBGL_ALWAYS_SOFTWARE=1
    export GALLIUM_DRIVER=virpipe
    export VTEST_SOCKET_NAME=/run/chrome/virgl_test_server
    export VK_DRIVER_FILES=/usr/share/vulkan/icd.d/virtio_icd.json
    export VK_ICD_FILENAMES=$VK_DRIVER_FILES
    export VN_DEBUG=vtest
    export DISPLAY="${DISPLAY:-:0}"
    export MOZ_WEBRENDER=1
    export MOZ_ACCELERATED=1
  fi
  exec /usr/bin/thunderbird "$@"
' bash "$@"
EOF

sudo chmod +x "/bin/chard_thunderbird"

sudo tee "/bin/chard_gedit" >/dev/null <<'EOF'
#!/bin/bash
CHARD_HOME=$(cat /.chard_home)
CHARD_USER=$(cat /.chard_user)
XDG_RUNTIME_DIR=$(cat /.xdg_runtime_dir)
HOME=/$CHARD_HOME
USER=$CHARD_USER
export HOME=/$CHARD_HOME
export USER=$CHARD_USER
export WAYLAND_DISPLAY="${WAYLAND_DISPLAY}"
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR}"
export DBUS_SESSION_BUS_ADDRESS="${DBUS_SESSION_BUS_ADDRESS}"
export GDK_BACKEND=wayland
export QT_QPA_PLATFORM=wayland
exec sudo -E gedit "$@"
EOF

sudo chmod +x "/bin/chard_gedit"

mkdir -p ~/.local/share/applications

sudo tee /bin/chard_steam >/dev/null <<'EOF'
#!/bin/bash
CHARD_HOME=$(cat /.chard_home)
CHARD_USER=$(cat /.chard_user)
XDG_RUNTIME_DIR_ORIG=$(cat /.xdg_runtime_dir)
XDG_RUNTIME_DIR="/$CHARD_HOME/.steam_runtime"
export XDG_RUNTIME_DIR
TMPDIR="/$CHARD_HOME/.steam_tmp"
TEMP="$TMPDIR"
TMP="$TMPDIR"
export TMPDIR TEMP TMP
mkdir -p "$XDG_RUNTIME_DIR"
chmod 700 "$XDG_RUNTIME_DIR"
mkdir -p "$TMPDIR"
find "$TMPDIR" -type f -mmin +60 -delete 2>/dev/null
find "$TMPDIR" -type d -empty -delete 2>/dev/null
HOME=/$CHARD_HOME
USER=$CHARD_USER
export HOME=/$CHARD_HOME
export USER=$CHARD_USER
export QT_QPA_PLATFORM=wayland
export STEAM_FREE_SPACE_CHECK=0
export STEAM_DISK_SPACE_MB=0
export SteamReservedSpace_MB=0
sudo chown -R $USER:1000 "$XDG_RUNTIME_DIR" 2>/dev/null
STEAM_USER_HOME=$CHARD_HOME/.local/share/Steam
export PATH=/usr/local/bubblepatch/bin:$PATH
export PRESSURE_VESSEL_BWRAP=/usr/local/bubblepatch/bin/bwrap
cd "/$CHARD_HOME"
xhost +SI:localuser:$USER
sudo setfacl -Rm u:$USER:rwx $XDG_RUNTIME_DIR 2>/dev/null
sudo setfacl -Rm u:root:rwx $XDG_RUNTIME_DIR 2>/dev/null

STEAM_ARGS=()
if ! pgrep -x steam >/dev/null && ! pgrep -x steamwebhelper >/dev/null; then
    rm -rf "$XDG_RUNTIME_DIR_ORIG"/steam* "$XDG_RUNTIME_DIR_ORIG"/SteamPipe* 2>/dev/null
    STEAM_ARGS+=(-forcesteamupdate)
fi

/usr/lib/steam/steam -console -system-composer -force-opaque-background "${STEAM_ARGS[@]}" "$@"
sudo setfacl -Rb $XDG_RUNTIME_DIR 2>/dev/null
EOF

sudo chmod +x /bin/chard_steam

mkdir -p ~/.local/share/applications

#tee ~/.local/share/applications/steam-chard.desktop >/dev/null <<'EOF'
#[Desktop Entry]
#Name=Steam (Chard)
#Comment=Wrapper to allow Steam to run on ChromeOS
#Exec=chard_steam
#Icon=steam
#Type=Application
#Categories=Game;
#Terminal=false
#StartupNotify=true
#EOF

sudo tee "/bin/chard_xfce4" >/dev/null <<'EOF'
#!/bin/bash
XFCE4="$1"
if [ -z "$XFCE4" ]; then
    exit 1
fi

shift

CHARD_HOME=$(cat /.chard_home)
CHARD_USER=$(cat /.chard_user)
XDG_RUNTIME_DIR=$(cat /.xdg_runtime_dir)
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR}"
HOME=/$CHARD_HOME
USER=$CHARD_USER
export HOME=/$CHARD_HOME
export USER=$CHARD_USER
export QT_QPA_PLATFORMTHEME=gtk3
xhost +SI:localuser:$CHARD_USER
[ -f "$HOME/.bashrc" ] && source "$HOME/.bashrc"
WRAPPED_PATH="/usr/local/bubblepatch/bin:$PATH"
export PATH="$WRAPPED_PATH"
FLATPAK_BWRAP="/usr/local/bubblepatch/bin/bwrap"
export FLATPAK_BWRAP
LWJGL_TMPDIR="$HOME/.local/tmp"
mkdir -p "$LWJGL_TMPDIR"
chmod 700 "$LWJGL_TMPDIR"
WINE_UID=$(id -u "$CHARD_USER")
WINE_GID=$(id -g "$CHARD_USER")
WINE_TMP="/tmp/.wine-${WINE_UID}"
mkdir -p "$WINE_TMP"
chown "$WINE_UID:$WINE_GID" "$WINE_TMP"
chmod 700 "$WINE_TMP"
sudo setfacl -Rm u:$CHARD_USER:rwx $XDG_RUNTIME_DIR 2>/dev/null
sudo setfacl -Rm u:root:rwx $XDG_RUNTIME_DIR 2>/dev/null

ARCH="$(uname -m)"

ENV_VARS=(
    HOME="$HOME"
    USER="$CHARD_USER"
    PULSE_SERVER="unix:$XDG_RUNTIME_DIR/pulse/native"
    DISPLAY="${DISPLAY:-:0}"
    XDG_RUNTIME_DIR="$XDG_RUNTIME_DIR"
    FLATPAK_BWRAP="$FLATPAK_BWRAP"
    XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
    GDK_SCALE="${GDK_SCALE:-1.25}"
    QT_QPA_PLATFORM=xcb
    ARCH="$ARCH"
)

for v in LD_LIBRARY_PATH LIBGL_DRIVERS_PATH LIBEGL_DRIVERS_PATH \
         DBUS_SESSION_BUS_ADDRESS XDG_DATA_DIRS; do
    [ -n "${!v}" ] && ENV_VARS+=("$v=${!v}")
done

ENV_UNSET=(-u WAYLAND_DISPLAY)
if [ "$ARCH" = "aarch64" ]; then
    ENV_UNSET+=(-u MESA_LOADER_DRIVER_OVERRIDE)
    ENV_VARS+=(
        LIBGL_ALWAYS_SOFTWARE=1
        GALLIUM_DRIVER=virpipe
        VTEST_SOCKET_NAME=/run/chrome/virgl_test_server
        VK_DRIVER_FILES=/usr/share/vulkan/icd.d/virtio_icd.json
        VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/virtio_icd.json
        VN_DEBUG=vtest
        MOZ_WEBRENDER=1
        MOZ_ACCELERATED=1
    )
fi

sudo -u $CHARD_USER env "${ENV_UNSET[@]}" "${ENV_VARS[@]}" "$XFCE4" "$@"
sudo setfacl -Rb "$XDG_RUNTIME_DIR" 2>/dev/null
EOF

sudo chmod +x "/bin/chard_xfce4"
    
sudo tee /bin/chard_flatpak >/dev/null <<'EOF'
#!/bin/bash

CHARD_HOME=$(cat /.chard_home)
CHARD_USER=$(cat /.chard_user)
XDG_RUNTIME_DIR=$(cat /.xdg_runtime_dir)
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR}"
HOME=/$CHARD_HOME
USER=$CHARD_USER
export HOME=/$CHARD_HOME
export USER=$CHARD_USER
export QT_QPA_PLATFORMTHEME=gtk3
xhost +SI:localuser:$CHARD_USER

[ -f "$HOME/.bashrc" ] && source "$HOME/.bashrc"
WRAPPED_PATH="/usr/local/bubblepatch/bin:/usr/local/bwrap-0.11/bin:/usr/local/flatpak-1.16.3/bin:$PATH"
export PATH="$WRAPPED_PATH"
FLATPAK_BWRAP="/usr/local/bubblepatch/bin/bwrap"
LWJGL_TMPDIR="$HOME/.local/tmp"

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
export LIBVA_DRIVER_NAME

mkdir -p "$LWJGL_TMPDIR"
chmod 700 "$LWJGL_TMPDIR"
ARCH="$(uname -m)"
  if [ "$ARCH" = "aarch64" ]; then
    BASE_DIR="/usr/local/lib/mali-native"
    ICD_JSON="$BASE_DIR/mali_icd.json"
    LAYER_DIR="$BASE_DIR/layers"
    export VK_DRIVER_FILES="$ICD_JSON"
    export VK_ICD_FILENAMES="$ICD_JSON"
    if [ -d "$LAYER_DIR" ]; then
        if [ -n "${VK_ADD_IMPLICIT_LAYER_PATH:-}" ]; then
            export VK_ADD_IMPLICIT_LAYER_PATH="$LAYER_DIR:$VK_ADD_IMPLICIT_LAYER_PATH"
        else
            export VK_ADD_IMPLICIT_LAYER_PATH="$LAYER_DIR"
        fi
    fi
    unset VN_DEBUG
    export SDL_VIDEODRIVER=wayland,x11
    export SDL_VIDEO_DRIVER=wayland,x11
    export MESA_LOADER_DRIVER_OVERRIDE=zink
    export LIBGL_ALWAYS_SOFTWARE=1 
    export DISPLAY="${DISPLAY:-:0}"
    export WAYLAND_DISPLAY="${WAYLAND_DISPLAY:-wayland-0}"
    export VN_DEBUG=vtest
    export GALLIUM_DRIVER=zink
    export VTEST_SOCKET_NAME=/run/chrome/virgl_test_server
    export MALI_ZINK_KOPPER_WAYLAND=1
  fi
WINE_UID=$(id -u "$CHARD_USER")
WINE_GID=$(id -g "$CHARD_USER")
WINE_TMP="/tmp/.wine-${WINE_UID}"
mkdir -p "$WINE_TMP"
chown "$WINE_UID:$WINE_GID" "$WINE_TMP"
chmod 700 "$WINE_TMP"

if [[ -e /dev/dri/card0 ]]; then
    sudo setfacl -Rm u:$USER:r /dev/dri/card0 2>/dev/null
    sudo setfacl -Rm g:video:r /dev/dri/card0 2>/dev/null
fi
if [[ -e /dev/dri/renderD128 ]]; then
    sudo setfacl -Rm u:$USER:r /dev/dri/renderD128 2>/dev/null
    sudo setfacl -Rm g:video:r /dev/dri/renderD128 2>/dev/null
fi

sudo setfacl -Rm u:$USER:rwx $XDG_RUNTIME_DIR 2>/dev/null
sudo setfacl -Rm u:root:rwx $XDG_RUNTIME_DIR 2>/dev/null

XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"

NO_USER_CMDS=(
  make-current enter ps kill
  documents document-export document-unexport document-info
  permissions permission-remove permission-set permission-show permission-reset
  remotes remote-add remote-modify remote-delete remote-ls remote-info
  build-init build build-finish build-export build-bundle build-import-bundle
  build-sign build-update-repo build-commit-from repo
)

if [[ $# -eq 0 ]]; then
    env \
    HOME="$HOME" \
    PULSE_SERVER=unix:$XDG_RUNTIME_DIR/pulse/native \
    DISPLAY="${DISPLAY:-:0}" \
    XDG_RUNTIME_DIR="$XDG_RUNTIME_DIR" \
    FLATPAK_BWRAP="$FLATPAK_BWRAP" \
    LD_LIBRARY_PATH="$LD_LIBRARY_PATH" \
    LIBVA_DRIVER_NAME="$LIBVA_DRIVER_NAME" \
    LIBVA_DISPLAY="drm" \
    LIBVA_DRIVERS_PATH="$LIBVA_DRIVERS_PATH" \
    LIBGL_DRIVERS_PATH="$LIBGL_DRIVERS_PATH" \
    LIBEGL_DRIVERS_PATH="$LIBEGL_DRIVERS_PATH" \
    MESA_LOADER_DRIVER_OVERRIDE="$MESA_LOADER_DRIVER_OVERRIDE" \
    DBUS_SESSION_BUS_ADDRESS="$DBUS_SESSION_BUS_ADDRESS" \
    XAUTHORITY="$XAUTHORITY" \
    OBS_VKCAPTURE=1 \
    OBS_GAMECAPTURE=1 \
    PATH="$WRAPPED_PATH" \
    LIBGL_ALWAYS_INDIRECT=0 \
    GDK_SCALE="${GDK_SCALE:-1.25}" \
    XDG_DATA_DIRS="$XDG_DATA_DIRS" \
    WAYLAND_DISPLAY="" \
    QT_QPA_PLATFORM=xcb \
    flatpak
    exit 0
fi

CMD="$1"
shift
USE_USER=1
for c in "${NO_USER_CMDS[@]}"; do
    [[ "$CMD" == "$c" ]] && USE_USER=0 && break
done
case "$CMD" in
  -h|--help|--version|--default-arch|--supported-arches|--gl-drivers|--installations|--print-updated-env|--print-system-only|-v|--verbose|--ostree-verbose)
    USE_USER=0
    ;;
esac

if [[ $USE_USER -eq 1 ]]; then
    FINAL_ARGS=(--user "$CMD" "$@")
else
    FINAL_ARGS=("$CMD" "$@")
fi

# Some apps need a stripped $DBUS_SESSION_BUS_ADDRESS
# This is a lazy solution that I dislike but idk how else to handle this problem.

STRIP_DBUS_APPS=(
  org.vinegarhq.Vinegar
  org.vinegarhq.Sober
)

APP_DBUS_ADDR="$DBUS_SESSION_BUS_ADDRESS"
if [[ "$CMD" == "run" ]]; then
    for a in "$@"; do
        for s in "${STRIP_DBUS_APPS[@]}"; do
            [[ "$a" == "$s" ]] && APP_DBUS_ADDR="" && break 2
        done
    done
fi


DISABLE_VK_APPS=(
  com.moonlight_stream.Moonlight
)
USE_X11_APPS=(
  com.moonlight_stream.Moonlight
)
DISABLE_VK=0
USE_X11=0
if [[ "$CMD" == "run" ]]; then
    for arg in "$@"; do
        for app in "${DISABLE_VK_APPS[@]}"; do
            if [[ "$arg" == "$app" ]]; then
                DISABLE_VK=1
            fi
        done
        for app in "${USE_X11_APPS[@]}"; do
            if [[ "$arg" == "$app" ]]; then
                USE_X11=1
            fi
        done
    done
fi

if [[ "$DISABLE_VK" == "1" ]]; then
    unset VK_DRIVER_FILES VK_ICD_FILENAMES VK_ADD_IMPLICIT_LAYER_PATH VN_DEBUG VTEST_SOCKET_NAME MALI_ZINK_KOPPER_WAYLAND
fi

if [[ "$USE_X11" == "1" ]]; then
    unset EGL_PLATFORM
fi

VK_ARGS=()
if [[ "$CMD" == "run" && "$ARCH" = "aarch64" && "${CHARD_VK:-1}" = "1" && "$DISABLE_VK" == "0" && -f "$ICD_JSON" ]]; then
    MALI_SB="$HOME/.local/share/mali-native"
    if [ ! -f "$MALI_SB/.synced" ] || [ "$ICD_JSON" -nt "$MALI_SB/.synced" ]; then
        mkdir -p "$MALI_SB"
        cp -a "$BASE_DIR/." "$MALI_SB/"
        find "$MALI_SB" -name '*.json' -exec sed -i "s|$BASE_DIR|$MALI_SB|g" {} +
        touch "$MALI_SB/.synced"
    fi
    VK_ARGS=(
        "--filesystem=$MALI_SB:ro"
        "--device=all"
        "--env=VK_DRIVER_FILES=$MALI_SB/mali_icd.json"
        "--env=VK_ICD_FILENAMES=$MALI_SB/mali_icd.json"
        "--env=VK_ADD_IMPLICIT_LAYER_PATH=$MALI_SB/layers"
    )
fi

if [[ "$CMD" == "run" ]]; then
    if [ "$ARCH" = "aarch64" ]; then
        SW_ARGS=()
        [ ${#VK_ARGS[@]} -eq 0 ] && SW_ARGS=("--env=PLVK_ALLOW_SOFTWARE=1")
        if [[ "$USE_X11" == "1" ]]; then
            FINAL_ARGS=("${FINAL_ARGS[@]:0:1}" \
                "--device=dri" \
                "${VK_ARGS[@]}" \
                "${SW_ARGS[@]}" \
                "--nosocket=wayland" \
                "--socket=x11" \
                "--env=WAYLAND_DISPLAY=" \
                "--env=QT_QPA_PLATFORM=xcb" \
                "--env=GDK_BACKEND=x11" \
                "--env=SDL_VIDEODRIVER=x11" \
                "--env=SDL_VIDEO_DRIVER=x11" \
                "--env=SDL_RENDER_DRIVER=software" \
                "--env=PLVK_ALLOW_SOFTWARE=0" \
                "--env=EGL_PLATFORM=" \
                "--env=DISPLAY=${DISPLAY:-:0}" \
                "--env=XAUTHORITY=$XAUTHORITY" \
                "--env=LIBVA_DRIVER_NAME=${LIBVA_DRIVER_NAME}" \
                "--env=LIBVA_DISPLAY=drm" \
                "--env=MESA_LOADER_DRIVER_OVERRIDE=${MESA_LOADER_DRIVER_OVERRIDE}" \
                "${FINAL_ARGS[@]:1}")
        else
            FINAL_ARGS=("${FINAL_ARGS[@]:0:1}" \
                "--device=dri" \
                "${VK_ARGS[@]}" \
                "${SW_ARGS[@]}" \
                "--nosocket=wayland" \
                "--env=WAYLAND_DISPLAY=wayland-0" \
                "--env=QT_QPA_PLATFORM=wayland" \
                "--env=DISPLAY=${DISPLAY:-:0}" \
                "--env=XAUTHORITY=$XAUTHORITY" \
                "--env=LIBVA_DRIVER_NAME=${LIBVA_DRIVER_NAME}" \
                "--env=LIBVA_DISPLAY=drm" \
                "--env=MESA_LOADER_DRIVER_OVERRIDE=${MESA_LOADER_DRIVER_OVERRIDE}" \
                "${FINAL_ARGS[@]:1}")
        fi
    else
        FINAL_ARGS=("${FINAL_ARGS[@]:0:1}" \
            "--device=dri" \
            "--env=WAYLAND_DISPLAY=" \
            "--env=QT_QPA_PLATFORM=xcb" \
            "--env=DISPLAY=${DISPLAY:-:0}" \
            "--env=XAUTHORITY=$XAUTHORITY" \
            "--env=LIBVA_DRIVER_NAME=${LIBVA_DRIVER_NAME}" \
            "--env=LIBVA_DISPLAY=drm" \
            "${FINAL_ARGS[@]:1}")
    fi
fi

if [ "$ARCH" = "aarch64" ]; then
    env \
        HOME="$HOME" \
        PULSE_SERVER=unix:$XDG_RUNTIME_DIR/pulse/native \
        DISPLAY="${DISPLAY:-:0}" \
        XDG_RUNTIME_DIR="$XDG_RUNTIME_DIR" \
        FLATPAK_BWRAP="$FLATPAK_BWRAP" \
        LD_LIBRARY_PATH="$LD_LIBRARY_PATH" \
        LIBGL_DRIVERS_PATH="$LIBGL_DRIVERS_PATH" \
        LIBEGL_DRIVERS_PATH="$LIBEGL_DRIVERS_PATH" \
        MESA_LOADER_DRIVER_OVERRIDE="$MESA_LOADER_DRIVER_OVERRIDE" \
        LIBVA_DRIVER_NAME="$LIBVA_DRIVER_NAME" \
        LIBVA_DISPLAY="drm" \
        LIBVA_DRIVERS_PATH="$LIBVA_DRIVERS_PATH" \
        DBUS_SESSION_BUS_ADDRESS="$APP_DBUS_ADDR" \
        XAUTHORITY="$XAUTHORITY" \
        OBS_VKCAPTURE=1 \
        OBS_GAMECAPTURE=1 \
        PATH="$WRAPPED_PATH" \
        LIBGL_ALWAYS_INDIRECT=0 \
        GDK_SCALE="${GDK_SCALE:-1.25}" \
        XDG_DATA_DIRS="$XDG_DATA_DIRS" \
    flatpak "${FINAL_ARGS[@]}"
else
    env \
        HOME="$HOME" \
        PULSE_SERVER=unix:$XDG_RUNTIME_DIR/pulse/native \
        DISPLAY="${DISPLAY:-:0}" \
        XDG_RUNTIME_DIR="$XDG_RUNTIME_DIR" \
        FLATPAK_BWRAP="$FLATPAK_BWRAP" \
        LD_LIBRARY_PATH="$LD_LIBRARY_PATH" \
        LIBGL_DRIVERS_PATH="$LIBGL_DRIVERS_PATH" \
        LIBEGL_DRIVERS_PATH="$LIBEGL_DRIVERS_PATH" \
        MESA_LOADER_DRIVER_OVERRIDE="$MESA_LOADER_DRIVER_OVERRIDE" \
        LIBVA_DRIVER_NAME="$LIBVA_DRIVER_NAME" \
        LIBVA_DISPLAY="drm" \
        LIBVA_DRIVERS_PATH="$LIBVA_DRIVERS_PATH" \
        DBUS_SESSION_BUS_ADDRESS="$APP_DBUS_ADDR" \
        XAUTHORITY="$XAUTHORITY" \
        OBS_VKCAPTURE=1 \
        OBS_GAMECAPTURE=1 \
        PATH="$WRAPPED_PATH" \
        LIBGL_ALWAYS_INDIRECT=0 \
        GDK_SCALE="${GDK_SCALE:-1.25}" \
        XDG_DATA_DIRS="$XDG_DATA_DIRS" \
        WAYLAND_DISPLAY="" \
        QT_QPA_PLATFORM=xcb \
    flatpak "${FINAL_ARGS[@]}"
fi

sudo setfacl -Rb $XDG_RUNTIME_DIR 2>/dev/null
sudo setfacl -Rb /dev/dri/card0 2>/dev/null
sudo setfacl -Rb /dev/dri/renderD128 2>/dev/null
EOF

sudo chmod +x /bin/chard_flatpak

sudo rm -f /bin/chard_flatpak_ns 2>/dev/null

sudo tee /bin/chard_plasma >/dev/null <<'EOF'
#!/bin/bash
export PATH=/usr/local/bubblepatch/bin:$PATH
CHARD_HOME=$(cat /.chard_home)
CHARD_USER=$(cat /.chard_user)
XDG_RUNTIME_DIR=$(cat /.xdg_runtime_dir)
HOME=/$CHARD_HOME
USER=$CHARD_USER
export HOME=/$CHARD_HOME
export USER=$CHARD_USER
export QT_QPA_PLATFORM=xcb
RUNTIME_DIR="$XDG_RUNTIME_DIR"
xhost +SI:localuser:$USER
ORIG_MODE=$(stat -c '%a' "$RUNTIME_DIR")
ORIG_OWNER=$(stat -c '%u:%g' "$RUNTIME_DIR")
sudo chown "$USER:$USER" "$RUNTIME_DIR"
sudo chmod 700 "$RUNTIME_DIR"
export XDG_RUNTIME_DIR="$RUNTIME_DIR"

if [ -z "$DBUS_SESSION_BUS_ADDRESS" ]; then
    eval $(dbus-launch --sh-syntax --exit-with-session)
fi

SCREEN_RES=$(xdpyinfo | awk '/dimensions/{print $2}' | head -n1)
SCREEN_W=$(echo $SCREEN_RES | cut -dx -f1)
SCREEN_H=$(echo $SCREEN_RES | cut -dx -f2)
kwin_wayland --x11-display "$DISPLAY" --width "$SCREEN_W" --height "$SCREEN_H" &
KWIN_PID=$!
sleep 2
WAYLAND_SOCKET=$(ls "$RUNTIME_DIR"/wayland-* 2>/dev/null | grep -v '\.lock' | sort | tail -n1)
export WAYLAND_DISPLAY=$(basename "$WAYLAND_SOCKET")
plasmashell &
PLASMA_PID=$!
wait $PLASMA_PID
kill $KWIN_PID 2>/dev/null
sudo chown "$ORIG_OWNER" "$RUNTIME_DIR"
sudo chmod "$ORIG_MODE" "$RUNTIME_DIR"
EOF

sudo chmod +x /bin/chard_plasma

sudo tee /bin/chard_qemu >/dev/null <<'EOF'
#!/bin/bash
CHARD_HOME=$(cat /.chard_home)
CHARD_USER=$(cat /.chard_user)
XDG_RUNTIME_DIR=$(cat /.xdg_runtime_dir)
HOME=/$CHARD_HOME
USER=$CHARD_USER
export HOME=/$CHARD_HOME
export USER=$CHARD_USER
ARCH=$(uname -m)
case "$ARCH" in
  x86_64)
    QEMU_BIN="qemu-system-x86_64"
    ;;
  aarch64|arm64)
    QEMU_BIN="qemu-system-aarch64"
    ;;
  *)
    echo "Unsupported architecture: $ARCH"
    exit 1
    ;;
esac
xhost +SI:localuser:root
sudo setfacl -Rm u:root:rwx $XDG_RUNTIME_DIR 2>/dev/null
source /$CHARD_HOME/.bashrc
WRAPPED_PATH="/usr/local/bubblepatch/bin:/usr/local/bwrap-0.11/bin:/usr/local/flatpak-1.16.3/bin:$PATH"

ENV_VARS=(
    HOME="/$CHARD_HOME"
    USER="$CHARD_USER"
    DISPLAY="${DISPLAY:-:0}"
    PULSE_SERVER="unix:$XDG_RUNTIME_DIR/pulse/native"
    PATH="$WRAPPED_PATH"
    LD_LIBRARY_PATH="$LD_LIBRARY_PATH"
    LIBGL_DRIVERS_PATH="$LIBGL_DRIVERS_PATH"
    LIBEGL_DRIVERS_PATH="$LIBEGL_DRIVERS_PATH"
    LIBGL_ALWAYS_INDIRECT=0
    GDK_BACKEND=wayland
    EGL_PLATFORM=wayland
    GDK_SCALE="${GDK_SCALE:-1.25}"
    XDG_DATA_DIRS="$XDG_DATA_DIRS"
    XDG_RUNTIME_DIR="$XDG_RUNTIME_DIR"
    ARCH="$ARCH"
)

ENV_UNSET=()
if [ "$ARCH" = "aarch64" ]; then
    ENV_UNSET+=(-u MESA_LOADER_DRIVER_OVERRIDE)
    ENV_VARS+=(
        LIBGL_ALWAYS_SOFTWARE=1
        GALLIUM_DRIVER=virpipe
        VTEST_SOCKET_NAME=/run/chrome/virgl_test_server
        VK_DRIVER_FILES=/usr/share/vulkan/icd.d/virtio_icd.json
        VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/virtio_icd.json
        VN_DEBUG=vtest
        MOZ_WEBRENDER=1
        MOZ_ACCELERATED=1
    )
fi

sudo env "${ENV_UNSET[@]}" "${ENV_VARS[@]}" "$QEMU_BIN" "$@"
sudo setfacl -Rb "$XDG_RUNTIME_DIR" 2>/dev/null
EOF

sudo chmod +x /bin/chard_qemu

sudo tee /bin/chard_bazaar >/dev/null <<'EOF'
#!/bin/bash
CHARD_HOME=$(cat /.chard_home)
CHARD_USER=$(cat /.chard_user)
XDG_RUNTIME_DIR=$(cat /.xdg_runtime_dir)
HOME=/$CHARD_HOME
USER=$CHARD_USER
export HOME=/$CHARD_HOME
export USER=$CHARD_USER
xhost +SI:localuser:$CHARD_USER
sudo setfacl -Rm u:$USER:rwx $XDG_RUNTIME_DIR 2>/dev/null
sudo setfacl -Rm u:root:rwx $XDG_RUNTIME_DIR 2>/dev/null
source /$CHARD_HOME/.bashrc
WRAPPED_PATH="/usr/local/bubblepatch/bin:/usr/local/bwrap-0.11/bin:/usr/local/flatpak-1.16.3/bin:$PATH"
LWJGL_TMPDIR="/$CHARD_HOME/.local/tmp"
mkdir -p "$LWJGL_TMPDIR"
chown $CHARD_USER:$CHARD_USER "$LWJGL_TMPDIR"
  env HOME=/$CHARD_HOME \
      PULSE_SERVER=unix:$XDG_RUNTIME_DIR/pulse/native \
      DISPLAY="${DISPLAY:-:0}" \
      PATH="$WRAPPED_PATH" \
      LD_LIBRARY_PATH="$LD_LIBRARY_PATH" \
      LIBGL_DRIVERS_PATH="$LIBGL_DRIVERS_PATH" \
      LIBEGL_DRIVERS_PATH="$LIBEGL_DRIVERS_PATH" \
      LIBGL_ALWAYS_INDIRECT=0 \
      GDK_BACKEND="wayland" \
      EGL_PLATFORM=wayland \
      GDK_SCALE="${GDK_SCALE:-1.25}" \
      XDG_DATA_DIRS="$XDG_DATA_DIRS" \
      ARCH="$(uname -m)"
  if [ "$ARCH" = "aarch64" ]; then
    unset MESA_LOADER_DRIVER_OVERRIDE
    export LIBGL_ALWAYS_SOFTWARE=1
    export GALLIUM_DRIVER=virpipe
    export VTEST_SOCKET_NAME=/run/chrome/virgl_test_server
    export VK_DRIVER_FILES=/usr/share/vulkan/icd.d/virtio_icd.json
    export VK_ICD_FILENAMES=$VK_DRIVER_FILES
    export VN_DEBUG=vtest
    export DISPLAY="${DISPLAY:-:0}"
    export MOZ_WEBRENDER=1
    export MOZ_ACCELERATED=1
  fi
  /usr/bin/bazaar "$@"
sudo setfacl -Rb $XDG_RUNTIME_DIR 2>/dev/null
EOF

sudo chmod +x /bin/chard_bazaar

sudo tee /bin/chard_blender >/dev/null <<'EOF'
#!/bin/bash
CHARD_HOME=$(cat /.chard_home)
CHARD_USER=$(cat /.chard_user)
XDG_RUNTIME_DIR=$(cat /.xdg_runtime_dir)
HOME=/$CHARD_HOME
USER=$CHARD_USER
export HOME=/$CHARD_HOME
export USER=$CHARD_USER
export PATH=/usr/local/bubblepatch/bin:$PATH
xhost +SI:localuser:root >/dev/null 2>&1
exec sudo -u "$CHARD_USER" /bin/bash -c '
  export PULSE_SERVER=unix:$XDG_RUNTIME_DIR/pulse/native
  ARCH="$(uname -m)"
  if [ "$ARCH" = "aarch64" ]; then
    unset MESA_LOADER_DRIVER_OVERRIDE
    export LIBGL_ALWAYS_SOFTWARE=1
    export GALLIUM_DRIVER=virpipe
    export VTEST_SOCKET_NAME=/run/chrome/virgl_test_server
    export VK_DRIVER_FILES=/usr/share/vulkan/icd.d/virtio_icd.json
    export VK_ICD_FILENAMES=$VK_DRIVER_FILES
    export VN_DEBUG=vtest
    export DISPLAY="${DISPLAY:-:0}"
    export MOZ_WEBRENDER=1
    export MOZ_ACCELERATED=1
  fi
  exec /usr/bin/blender "$@"
' bash "$@"
EOF

sudo chmod +x /bin/chard_blender

sudo tee /bin/chard_obs >/dev/null <<'EOF'
#!/bin/bash
CHARD_HOME=$(cat /.chard_home)
CHARD_USER=$(cat /.chard_user)
XDG_RUNTIME_DIR=$(cat /.xdg_runtime_dir)
HOME=/$CHARD_HOME
USER=$CHARD_USER
export HOME=/$CHARD_HOME
export USER=$CHARD_USER
export OBS_VKCAPTURE=1
export OBS_GAMECAPTURE=1
export QT_QPA_PLATFORM=xcb
XDG_RUNTIME_DIR=$(cat /.xdg_runtime_dir)
case ":$LD_LIBRARY_PATH:" in
    *:/usr/lib64/obs-plugins:*) ;;
    *) LD_LIBRARY_PATH="/usr/lib64/obs-plugins:$LD_LIBRARY_PATH" ;;
esac
case ":$LD_LIBRARY_PATH:" in
    *:/usr/lib64/obs_glcapture:*) ;;
    *) LD_LIBRARY_PATH="/usr/lib64/obs_glcapture:$LD_LIBRARY_PATH" ;;
esac
export LD_LIBRARY_PATH

chard_obs_mounts() {
    sudo mkdir -p /run/obs-glcapture /run/obs-plugins /run/obs-vklayer
    mountpoint -q /run/obs-glcapture || sudo mount --bind /usr/lib64/obs_glcapture /run/obs-glcapture
    mountpoint -q /run/obs-plugins   || sudo mount --bind /usr/lib64/obs-plugins /run/obs-plugins
    OBS_LAYER_JSON_SRC="/usr/share/vulkan/implicit_layer.d/obs_vkcapture_64.json"
    OBS_LAYER_JSON_DST="/run/obs-vklayer/obs_vkcapture_64.json"
    sudo cp "$OBS_LAYER_JSON_SRC" "$OBS_LAYER_JSON_DST"
    sudo sed -i 's|"library_path": *"/usr/lib/libVkLayer_obs_vkcapture.so"|"library_path": "/run/obs-vklayer/libVkLayer_obs_vkcapture.so"|' "$OBS_LAYER_JSON_DST"
    sudo touch /run/obs-vklayer/libVkLayer_obs_vkcapture.so
    mountpoint -q /run/obs-vklayer/libVkLayer_obs_vkcapture.so || sudo mount --bind /usr/lib/libVkLayer_obs_vkcapture.so /run/obs-vklayer/libVkLayer_obs_vkcapture.so
}

chard_obs_cleanup() {
    sudo umount -l /run/obs-vklayer/libVkLayer_obs_vkcapture.so 2>/dev/null
    sudo umount -l /run/obs-vklayer 2>/dev/null
    sudo umount -l /run/obs-glcapture 2>/dev/null
    sudo umount -l /run/obs-plugins 2>/dev/null
}

chard_obs_mounts
/usr/bin/obs "$@" &
OBS_PID=$!
wait $OBS_PID
chard_obs_cleanup
EOF

sudo chmod +x /bin/chard_obs

sudo tee /bin/chard_7z >/dev/null <<'EOF'
#!/bin/bash
CHARD_HOME=$(cat /.chard_home)
CHARD_USER=$(cat /.chard_user)
XDG_RUNTIME_DIR=$(cat /.xdg_runtime_dir)
HOME=/$CHARD_HOME
USER=$CHARD_USER
export HOME=/$CHARD_HOME
export USER=$CHARD_USER
export PATH=/usr/local/bubblepatch/bin:$PATH
xhost +SI:localuser:root >/dev/null 2>&1
exec sudo -u "$CHARD_USER" /bin/bash -c '
  ARCH="$(uname -m)"
  if [ "$ARCH" = "aarch64" ]; then
    unset MESA_LOADER_DRIVER_OVERRIDE
    export LIBGL_ALWAYS_SOFTWARE=1
    export GALLIUM_DRIVER=virpipe
    export VTEST_SOCKET_NAME=/run/chrome/virgl_test_server
    export VK_DRIVER_FILES=/usr/share/vulkan/icd.d/virtio_icd.json
    export VK_ICD_FILENAMES=$VK_DRIVER_FILES
    export VN_DEBUG=vtest
    export DISPLAY="${DISPLAY:-:0}"
    export MOZ_WEBRENDER=1
    export MOZ_ACCELERATED=1
  fi
  exec /usr/bin/7zFM "$@"
' bash "$@"
EOF

sudo chmod +x /bin/chard_7z

sudo tee /bin/chard_garcon >/dev/null <<'EOF'
#!/bin/bash
# chard_garcon by days (iamday)
# URL handling by shadowed1
# zenity logic by saragon

URL="$1"

if [[ "$URL" != http://* && "$URL" != https://* ]]; then
    URL="https://$URL"
fi

ERROR_MSG=$(sudo -n nsenter -t 1 -m -- vsh \
    --vm_name=termina \
    --target_container=penguin \
    --owner_id="$(cat /.chard_hash)" \
    -- /opt/google/cros-containers/bin/garcon --client --url "$URL" 2>&1)

STATUS=$?

if [[ $STATUS -ne 0 ]] || echo "$ERROR_MSG" | grep -q "ERROR vsh:"; then
    zenity --error \
        --title="Unable to open Link" \
        --text="Please start crostini (ChromeOS Linux) to open links." \
        --width=400
    exit 1
fi

exit 0
EOF
sudo chmod +x /bin/chard_garcon

sudo tee /usr/share/applications/chard-garcon.desktop >/dev/null <<'EOF'
[Desktop Entry]
Version=1.0
Type=Application
Name=Chard Garcon
Comment=Open links in ChromeOS Chrome via chard_garcon
Exec=/bin/chard_garcon %u
Terminal=false
Icon=chrome
OnlyShowIn=Never
NoDisplay=True
Categories=Network;WebBrowser;
MimeType=text/html;text/xml;application/xhtml+xml;x-scheme-handler/http;x-scheme-handler/https;x-scheme-handler/about;x-scheme-handler/unknown;x-scheme-handler/roblox;x-scheme-handler/roblox-player;x-scheme-handler/roblox-studio;x-scheme-handler/roblox-studio-auth;application/x-roblox-place;application/x-roblox-model;application/x-roblox-rbxm;application/x-roblox-rbxl;application/x-roblox-rbxlx;application/x-roblox-rbxmx;
EOF

sudo update-desktop-database /usr/share/applications

sudo tee /usr/bin/steam >/dev/null <<'EOF'
#!/bin/bash
CHARD_HOME=$(cat /.chard_home)
CHARD_USER=$(cat /.chard_user)
XDG_RUNTIME_DIR_ORIG=$(cat /.xdg_runtime_dir)
XDG_RUNTIME_DIR="/$CHARD_HOME/.steam_runtime"
export XDG_RUNTIME_DIR
TMPDIR="/$CHARD_HOME/.steam_tmp"
TEMP="$TMPDIR"
TMP="$TMPDIR"
export TMPDIR TEMP TMP
mkdir -p "$XDG_RUNTIME_DIR"
chmod 700 "$XDG_RUNTIME_DIR"
mkdir -p "$TMPDIR"
find "$TMPDIR" -type f -mmin +60 -delete 2>/dev/null
find "$TMPDIR" -type d -empty -delete 2>/dev/null
HOME=/$CHARD_HOME
USER=$CHARD_USER
export HOME=/$CHARD_HOME
export USER=$CHARD_USER
export QT_QPA_PLATFORM=wayland
export STEAM_FREE_SPACE_CHECK=0
export STEAM_DISK_SPACE_MB=0
export SteamReservedSpace_MB=0
sudo chown -R $USER:1000 "$XDG_RUNTIME_DIR" 2>/dev/null
STEAM_USER_HOME=$CHARD_HOME/.local/share/Steam
export PATH=/usr/local/bubblepatch/bin:$PATH
cd "/$CHARD_HOME"
xhost +SI:localuser:$USER
sudo setfacl -Rm u:$USER:rwx $XDG_RUNTIME_DIR 2>/dev/null
sudo setfacl -Rm u:root:rwx $XDG_RUNTIME_DIR 2>/dev/null

STEAM_ARGS=()
if ! pgrep -x steam >/dev/null && ! pgrep -x steamwebhelper >/dev/null; then
    rm -rf "$XDG_RUNTIME_DIR_ORIG"/steam* "$XDG_RUNTIME_DIR_ORIG"/SteamPipe* 2>/dev/null
    STEAM_ARGS+=(-forcesteamupdate)
fi

/usr/lib/steam/steam -console -system-composer -force-opaque-background "${STEAM_ARGS[@]}" "$@"
sudo setfacl -Rb $XDG_RUNTIME_DIR 2>/dev/null
EOF

sudo chmod +x /usr/bin/steam

sudo tee /bin/chard_faugus >/dev/null <<'EOF'
#!/bin/bash
CHARD_HOME=$(cat /.chard_home)
CHARD_USER=$(cat /.chard_user)
XDG_RUNTIME_DIR=$(cat /.xdg_runtime_dir)
HOME=/$CHARD_HOME
USER=$CHARD_USER
export HOME=/$CHARD_HOME
export USER=$CHARD_USER
export PATH=/usr/local/bubblepatch/bin:$PATH
xhost +SI:localuser:root >/dev/null 2>&1
exec sudo -u "$CHARD_USER" /bin/bash -c '
  export PATH=/usr/local/bubblepatch/bin:$PATH
  export PRESSURE_VESSEL_BWRAP=/usr/local/bubblepatch/bin/bwrap
  XDG_RUNTIME_DIR=$(cat /.xdg_runtime_dir)
  export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR}"
  PULSE_SERVER=unix:$XDG_RUNTIME_DIR/pulse/native
  export PULSE_SERVER=unix:$XDG_RUNTIME_DIR/pulse/native
  ARCH="$(uname -m)"
  if [ "$ARCH" = "aarch64" ]; then
    unset MESA_LOADER_DRIVER_OVERRIDE
    export LIBGL_ALWAYS_SOFTWARE=1
    export GALLIUM_DRIVER=virpipe
    export VTEST_SOCKET_NAME=/run/chrome/virgl_test_server
    export VK_DRIVER_FILES=/usr/share/vulkan/icd.d/virtio_icd.json
    export VK_ICD_FILENAMES=$VK_DRIVER_FILES
    export VN_DEBUG=vtest
    export DISPLAY="${DISPLAY:-:0}"
    export MOZ_WEBRENDER=1
    export MOZ_ACCELERATED=1
  fi
  exec /usr/bin/faugus-launcher "$@"
' bash "$@"
EOF

sudo chmod +x /bin/chard_faugus

# For sober players...
tee ~/.local/share/applications/org.vinegarhq.Sober.desktop >/dev/null <<'EOF'
[Desktop Entry]
Version=1.0
Type=Application
Name=Sober
Comment=Roblox through Chard
Exec=/bin/chard_flatpak run org.vinegarhq.Sober %u
Terminal=false
Categories=Game;
StartupNotify=true
x-scheme-handler/roblox;x-scheme-handler/roblox-player;x-scheme-handler/roblox-studio;x-scheme-handler/roblox-studio-auth;application/x-roblox-place;application/x-roblox-model;application/x-roblox-rbxm;application/x-roblox-rbxl;application/x-roblox-rbxlx;application/x-roblox-rbxmx;
EOF
