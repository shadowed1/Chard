#!/bin/bash
# Thanks to Days for enabling native mouse capture with --application-id=org.chromium.arc.session.1
# export WAYLAND_DEBUG=1
shopt -s nullglob
wayland_sockets=("$XDG_RUNTIME_DIR"/wayland-*)
shopt -u nullglob
ARCH="$(uname -m)"
CHARD_VERBOSE=0

RED=$'\033[31m'
GREEN=$'\033[32m'
YELLOW=$'\033[33m'
BLUE=$'\033[34m'
MAGENTA=$'\033[35m'
CYAN=$'\033[36m'
BOLD=$'\033[1m'
RESET=$'\033[0m'

if [[ ${#wayland_sockets[@]} -eq 0 ]]; then
    echo "Error: No Wayland sockets found" >&2
    SOMMELIER_DISPLAY="$XDG_RUNTIME_DIR/wayland-0"
fi

REQUIRED_DIR="/home/chronos/user/MyFiles/Downloads"

if [ -d "$REQUIRED_DIR" ]; then
    if [ "$ARCH" = "aarch64" ]; then
        export SDL_VIDEODRIVER=wayland
        export MESA_LOADER_DRIVER_OVERRIDE=virtio_gpu
        unset LIBGL_ALWAYS_SOFTWARE GALLIUM_DRIVER
        export VK_DRIVER_FILES=/usr/share/vulkan/icd.d/virtio_icd.json
        export VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/virtio_icd.json
        export VN_DEBUG=vtest
        export VTEST_SOCKET_NAME=/run/chrome/virgl_test_server
    fi
fi

SOMMELIER_DISPLAY="${wayland_sockets[0]}"
SOMMELIER_DRM_DEVICE="/dev/dri/renderD128"
# <<< CHARD_GPU_DMABUF_DETECT >>>
# Meteor Lake and newer Intel Xe GPUs.
GPU_ID="$(cat /sys/class/drm/${SOMMELIER_DRM_DEVICE#/dev/dri}/device/device 2>/dev/null)"

case "$GPU_ID" in
    0x7d[0-9a-fA-F][0-9a-fA-F]|0x7e[0-9a-fA-F][0-9a-fA-F])
        CHARD_NO_DMABUF=1
        ;;
    *)
        CHARD_NO_DMABUF=0
        ;;
esac

export CHARD_NO_DMABUF
# <<< END CHARD_GPU_DMABUF_DETECT >>>

echo "${MAGENTA}"
SOMMELIER_CMD=(
    sommelier
    -X
    --log-level=1
    --glamor
    --force-drm-device="$SOMMELIER_DRM_DEVICE"
    --display="$SOMMELIER_DISPLAY"
    --noop-driver
    --fullscreen-mode=plain
    --direct-scale
    --stable-scaling
    --enable-xshape
    --sd-notify=READY=1
    --allow-xwayland-emulate-screen-pos-size
    --only-client-can-exit-fullscreen
    --application-id=org.chromium.arc.session.1
    --accelerators="<Shift><Control>w,<Alt>tab,<Shift><Alt>tab,<Alt>minus," 
    --windowed-accelerators="Super_L,<Shift><Control>q,<Alt><Control>slash,<Control>n,<Shift><Control>n,<Control>t,<Shift><Control>t,<Shift><Alt>l,<Alt>bracketleft,<Alt>bracketright,<Alt>equal,<Shift><Alt>m,<Shift><Alt>s,<Alt>1,<Alt>2,<Alt>3,<Alt>4,<Alt>5,<Alt>6,<Alt>7,<Alt>8,<Alt>9,<Shift><Alt>n,<Shift><Control>plus,<Shift><Control>minus,<Shift><Control>0,<Alt><Control>period,<Alt><Control>comma,<Shift><Control>XF86Reload,<Control>XF86Forward,<Control>XF86Back,"
    --frame-color="#202020"
    --xwayland-path=/bin/chard_Xwayland
    --only-client-can-exit-fullscreen
)

if [[ "${CHARD_NO_DMABUF:-0}" != "1" ]]; then
    SOMMELIER_CMD+=(--enable-linux-dmabuf)
fi

SUPPRESS_XKEYBOARD='The XKEYBOARD keymap compiler|Errors from xkbcomp are not fatal|^> (Warning|Fatal Error|Error):|X11 cannot support keycodes above 255|added to map for multiple modifiers|Using Mod3, ignoring Lock|Unsupported maximum keycode'

CHARD_SOMMELIER_CMD='
    sleep 0.1
    export DISPLAY=$(ls /tmp/.X11-unix | sed "s/^X/:/" | head -n1)
    CHARD_HOME="/$(cat /.chard_home)"
    [ -f "$CHARD_HOME/.bashrc" ] && source "$CHARD_HOME/.bashrc"
    if [ -z "$DBUS_SESSION_BUS_ADDRESS" ]; then
        eval "$(dbus-launch --sh-syntax)"
    fi
    cd "$CHARD_HOME"
    xhost +SI:localuser:$CHARD_USER
    powercontrol-gui >/dev/null 2>&1 &
    sleep 0.05
    sudo -E chard_scale daemon >/dev/null 2>&1 &
    sleep 0.05
    pipewire >/dev/null 2>&1 &
    sleep 0.05
    pulseaudio >/dev/null 2>&1 &
    sleep 0.05
    chardwire >/dev/null 2>&1 &
    sleep 0.05
    xfce4-terminal >/dev/null 2>&1 &
    sleep 0.05
    chard_launch_daemon >/dev/null 2>&1 &
    sleep 0.05
    chard_sudo >/dev/null 2>&1 &
    sleep 0.05
    chard_hidraw >/dev/null 2>&1 &
    sleep 0.05
    color_reset >/dev/null 2>&1 &
    sleep 0.05
    exec 2>&1
    exec bash
'

if [ "${CHARD_VERBOSE:-0}" = "1" ]; then
    "${SOMMELIER_CMD[@]}" -- bash -c "$CHARD_SOMMELIER_CMD"
else
    "${SOMMELIER_CMD[@]}" -- bash -c "$CHARD_SOMMELIER_CMD" 3>&2 2> >(grep -vE "$SUPPRESS_XKEYBOARD" >&3)
fi
error_color
sudo setfacl -Rb /root 2>/dev/null
killall -9 chardwire >/dev/null 2>&1

if [ -f /tmp/.pulseaudio_pid ]; then
    kill "$(cat /tmp/.pulseaudio_pid)" 2>/dev/null
    rm -f /tmp/.pulseaudio_pid
fi
