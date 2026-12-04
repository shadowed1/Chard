#!/bin/bash
# chard_gpu_sr_setup.sh (v2) - Downgrade, patch and install GPU Screen Recorder with X11 fallback
# Designed for ChromeOS/Arch (Chard) systems with Wayland/Xwayland issues.
#
# v2 fixes: remove nvidia stuff

RED=$'\033[31m'
GREEN=$'\033[32m'
YELLOW=$'\033[33m'
BLUE=$'\033[34m'
MAGENTA=$'\033[35m'
CYAN=$'\033[36m'
BOLD=$'\033[1m'
RESET=$'\033[0m'

echo_in_color() { echo -e "$1$2$RESET"; }
fail() { echo_in_color "$RED" "$1"; exit 1; }

GSR_VERSION="5.13.3"
UI_VERSION="1.13.9"
SRC_DIR="/tmp/gpu-screen-recorder"
UI_DIR="/tmp/gpu-screen-recorder-ui"

ARCH=$(uname -m)
if [[ "$ARCH" != "x86_64" ]]; then
    echo_in_color "$YELLOW" "Unsupported architecture: $ARCH (requires x86_64)"
    sleep 3
    exit 0
fi

# sudo wrapper: nothing if we are already root
if [ "$(id -u)" -eq 0 ]; then
    SUDO=""
elif command -v sudo >/dev/null 2>&1; then
    SUDO="sudo"
else
    SUDO=""
    echo_in_color "$YELLOW" "Warning: not running as root and sudo is unavailable; install steps may fail."
fi

echo_in_color "$CYAN" "Step 1: Removing existing GPU Screen Recorder packages..."
for pkg in gpu-screen-recorder-ui gpu-screen-recorder-notification gpu-screen-recorder; do
    $SUDO pacman -R --noconfirm "$pkg" 2>/dev/null
done

echo_in_color "$CYAN" "Step 2: Installing dependencies..."
DEPS=(
    git gcc make meson ninja pkgconf python ffmpeg
    libva libva-utils libdrm mesa mesa-demos vulkan-icd-loader vulkan-headers
    wayland wayland-protocols libx11 libxcomposite libxrandr libxfixes
    libxdamage libpulse pipewire dbus libcap
)
$SUDO pacman -S --needed --noconfirm "${DEPS[@]}" 2>&1 | tail -3

echo_in_color "$CYAN" "Step 3: Downloading gpu-screen-recorder $GSR_VERSION and applying patches..."

$SUDO rm -rf "$SRC_DIR" "$SRC_DIR".* 2>/dev/null
mkdir -p "$SRC_DIR"
if ! wget -c -O /tmp/gpu-screen-recorder.git.$GSR_VERSION.tar.gz "https://dec05eba.com/snapshot/gpu-screen-recorder.git.$GSR_VERSION.tar.gz"; then
    fail "ERROR: could not download gpu-screen-recorder source"
fi
tar -xf /tmp/gpu-screen-recorder.git.$GSR_VERSION.tar.gz -C "$SRC_DIR"
cd "$SRC_DIR"

if [ ! -f "src/main.cpp" ] || [ ! -f "meson.build" ]; then
    echo_in_color "$YELLOW" "ERROR: Source files not found in $SRC_DIR"
    ls -la src/ 2>&1 | head -10
    exit 1
fi

cp -n src/window/wayland.c src/window/wayland.c.orig
cp -n src/main.cpp src/main.cpp.orig
cp -n include/cuda.h include/cuda.h.orig

echo_in_color "$CYAN" "Applying patches to source code..."

python3 <<'PY_PATCH' || fail "ERROR: patching failed (see message above)"
from pathlib import Path
import re

# -----------------------------
# FIX: src/../include/cuda.h - CUDA_ARRAY3D_DESCRIPTOR shim
# FFmpeg >= 7.0 hwcontext_cuda.h declares CUDA_ARRAY3D_DESCRIPTOR in
# AVCUDAFramesContext. GSR defines CUDA_VERSION itself so <cuda.h> is never
# included, and its own shim stops at CUDA_MEMCPY2D. Add the missing types.
# -----------------------------
p = Path("include/cuda.h")
s = p.read_text()
if "CUDA_ARRAY3D_DESCRIPTOR" not in s:
    anchor = "typedef struct CUgraphicsResource_st *CUgraphicsResource;"
    shim = '''typedef enum CUarrayFormat_enum {
    CU_ARRAY_FORMAT_SCALAR  = 0,
    CU_ARRAY_FORMAT_VECTOR  = 1,
    CU_ARRAY_FORMAT_SURFACE = 2
} CUarrayFormat;

typedef struct CUDA_ARRAY3D_DESCRIPTOR_st {
    size_t Width;
    size_t Height;
    size_t Depth;
    CUarrayFormat Format;
    unsigned int NumDimensions;
    unsigned int Flags;
} CUDA_ARRAY3D_DESCRIPTOR;

'''
    if anchor in s:
        s = s.replace(anchor, shim + anchor, 1)
    else:
        s = s.replace("typedef struct gsr_cuda gsr_cuda;", shim + "typedef struct gsr_cuda gsr_cuda;", 1)
    p.write_text(s)
    print("patched include/cuda.h (CUDA_ARRAY3D_DESCRIPTOR shim)")
else:
    print("include/cuda.h already has CUDA_ARRAY3D_DESCRIPTOR")

# -----------------------------
# Patch src/window/wayland.c
# -----------------------------
p = Path("src/window/wayland.c")
s = p.read_text()

old = '''    } else if(strcmp(interface, wl_output_interface.name) == 0) {
        if(version < 4) {
            fprintf(stderr, "gsr warning: wl output interface version is < 4, expected >= 4 to capture a monitor\\n");
            return;
        }

        if(window_wayland->num_outputs == GSR_MAX_OUTPUTS) {'''

new = '''    } else if(strcmp(interface, wl_output_interface.name) == 0) {
        const uint32_t output_version = version < 4 ? version : 4;

        if(version < 4) {
            fprintf(stderr, "gsr warning: wl output interface version is < 4; continuing with limited wl_output metadata\\n");
        }

        if(window_wayland->num_outputs == GSR_MAX_OUTPUTS) {'''

if old in s:
    s = s.replace(old, new, 1)
elif "const uint32_t output_version = version < 4 ? version : 4;" not in s:
    raise SystemExit("Could not patch wl_output version guard in src/window/wayland.c")

s = s.replace(
    '''            .output = wl_registry_bind(registry, name, &wl_output_interface, 4),''',
    '''            .output = wl_registry_bind(registry, name, &wl_output_interface, output_version),'''
)

listener = '''        wl_output_add_listener(gsr_output->output, &output_listener, gsr_output);'''

fallback = '''        wl_output_add_listener(gsr_output->output, &output_listener, gsr_output);

        if(output_version < 4 && !gsr_output->name) {
            char fallback_output_name[32];
            snprintf(fallback_output_name, sizeof(fallback_output_name), "WL-%u", name);
            gsr_output->name = strdup(fallback_output_name);
        }'''

if "fallback_output_name" not in s:
    if listener not in s:
        raise SystemExit("Could not find wl_output_add_listener line")
    s = s.replace(listener, fallback, 1)

function_header = '''static void gsr_window_wayland_set_monitor_outputs_from_xdg_output(gsr_window_wayland *self) {
'''
if function_header in s:
    start = s.index(function_header) + len(function_header)
    nearby = s[start:start + 300]
    if "if(!self->xdg_output_manager)" not in nearby:
        s = s[:start] + '''    if(!self->xdg_output_manager) {
        fprintf(stderr, "gsr warning: zxdg_output_manager not found. registered monitor positions might be incorrect\\n");
        return;
    }

''' + s[start:]

old_loop = '''    for(int i = 0; i < self->num_outputs; ++i) {
        self->outputs[i].xdg_output = zxdg_output_manager_v1_get_xdg_output(self->xdg_output_manager, self->outputs[i].output);
        zxdg_output_v1_add_listener(self->outputs[i].xdg_output, &xdg_output_listener, &self->outputs[i]);
    }'''

new_loop = '''    for(int i = 0; i < self->num_outputs; ++i) {
        if(!self->outputs[i].output) {
            fprintf(stderr, "gsr warning: wl_output is null for output %d, skipping xdg output setup\\n", i);
            continue;
        }

        self->outputs[i].xdg_output = zxdg_output_manager_v1_get_xdg_output(self->xdg_output_manager, self->outputs[i].output);
        if(!self->outputs[i].xdg_output) {
            fprintf(stderr, "gsr warning: failed to create xdg_output for output %d, monitor position/name metadata may be incomplete\\n", i);
            continue;
        }

        zxdg_output_v1_add_listener(self->outputs[i].xdg_output, &xdg_output_listener, &self->outputs[i]);
    }'''

if old_loop in s:
    s = s.replace(old_loop, new_loop, 1)

s = s.replace(
'''            zxdg_output_v1_destroy(self->outputs[i].xdg_output);
            self->outputs[i].output = NULL;''',
'''            zxdg_output_v1_destroy(self->outputs[i].xdg_output);
            self->outputs[i].xdg_output = NULL;'''
)

s = re.sub(r'^\s*fprintf\(stderr, "GSRDBG[^;]+;\n', '', s, flags=re.M)
p.write_text(s)

# -----------------------------
# Patch src/main.cpp
# -----------------------------
p = Path("src/main.cpp")
s = p.read_text()

old = '''static bool is_xwayland(Display *display) {
    int opcode, event, error;
    if(XQueryExtension(display, "XWAYLAND", &opcode, &event, &error))
        return true;

    bool xwayland_found = false;
    for_each_active_monitor_output_x11_not_cached(display, xwayland_check_callback, &xwayland_found);
    return xwayland_found;
}'''

new = '''static bool is_xwayland(Display *display) {
    const char *force_x11_env = getenv("GSR_FORCE_X11");
    if(force_x11_env && strcmp(force_x11_env, "0") != 0) {
        fprintf(stderr, "gsr warning: GSR_FORCE_X11 is set; treating Xwayland as X11\\n");
        return false;
    }

    int opcode, event, error;
    if(XQueryExtension(display, "XWAYLAND", &opcode, &event, &error))
        return true;

    bool xwayland_found = false;
    for_each_active_monitor_output_x11_not_cached(display, xwayland_check_callback, &xwayland_found);
    return xwayland_found;
}'''

if old in s:
    s = s.replace(old, new, 1)
elif "GSR_FORCE_X11 is set; treating Xwayland as X11" not in s:
    raise SystemExit("Could not patch is_xwayland in src/main.cpp")

old = '''    bool wayland = false;
    setup.dpy = XOpenDisplay(nullptr);
    if (!setup.dpy) {
        wayland = true;
        fprintf(stderr, "gsr warning: failed to connect to the X server. Assuming wayland is running without Xwayland\\n");
    }

    XSetErrorHandler(x11_error_handler);
    XSetIOErrorHandler(x11_io_error_handler);

    if(!wayland)
        wayland = is_xwayland(setup.dpy);'''

new = '''    const char *force_x11_env = getenv("GSR_FORCE_X11");
    const bool force_x11 = force_x11_env && strcmp(force_x11_env, "0") != 0;

    bool wayland = false;
    setup.dpy = XOpenDisplay(nullptr);
    if (!setup.dpy) {
        if(force_x11) {
            fprintf(stderr, "gsr error: GSR_FORCE_X11 is set but failed to connect to the X server\\n");
            _exit(1);
        }

        wayland = true;
        fprintf(stderr, "gsr warning: failed to connect to the X server. Assuming wayland is running without Xwayland\\n");
    }

    XSetErrorHandler(x11_error_handler);
    XSetIOErrorHandler(x11_io_error_handler);

    if(force_x11) {
        wayland = false;
        fprintf(stderr, "gsr warning: GSR_FORCE_X11 is set; forcing X11 windowing even if the X server reports Xwayland\\n");
    } else if(!wayland) {
        wayland = is_xwayland(setup.dpy);
    }'''

if old in s:
    s = s.replace(old, new, 1)
elif "GSR_FORCE_X11 is set; forcing X11 windowing even if the X server reports Xwayland" not in s:
    raise SystemExit("Could not patch setup_windowing in src/main.cpp")

p.write_text(s)

print("gpu-screen-recorder ChromeOS patches applied successfully")
PY_PATCH

echo_in_color "$CYAN" "Step 4: Building and installing gpu-screen-recorder..."

$SUDO rm -rf "$SRC_DIR/build" 2>/dev/null
meson setup build \
  --prefix=/usr \
  --libdir=/usr/lib \
  --buildtype=release \
  -Dstrip=true \
  -Dportal=false 2>&1 | tee /tmp/gsr_meson_log.txt

if [ ! -f "build/meson-info/meson-info.json" ]; then
    echo_in_color "$RED" "ERROR: Meson configuration failed. See /tmp/gsr_meson_log.txt"
    tail -20 /tmp/gsr_meson_log.txt
    exit 1
fi

echo_in_color "$CYAN" "Compiling gpu-screen-recorder..."
meson compile -C build 2>&1 | tee /tmp/gsr_compile_log.txt

if [ ! -f "build/gpu-screen-recorder" ] || [ ! -f "build/gsr-kms-server" ]; then
    echo_in_color "$RED" "ERROR: gpu-screen-recorder binaries were not built"
    echo_in_color "$YELLOW" "Compiler errors found in the build log:"
    grep -E 'error:|FAILED:' /tmp/gsr_compile_log.txt | head -20
    if [ -z "$(grep -E 'error:|FAILED:' /tmp/gsr_compile_log.txt)" ]; then
        echo_in_color "$YELLOW" "Last 30 lines of compile log:"
        tail -30 /tmp/gsr_compile_log.txt
    fi
    exit 1
fi

$SUDO meson install -C build
hash -r

if [ ! -x "/usr/bin/gpu-screen-recorder" ] || [ ! -x "/usr/bin/gsr-kms-server" ]; then
    fail "ERROR: gpu-screen-recorder / gsr-kms-server binaries not found in /usr/bin"
fi

echo_in_color "$CYAN" "Step 5: Downloading and installing GPU Screen Recorder UI $UI_VERSION..."

cd /tmp
$SUDO rm -rf "$UI_DIR" "$UI_DIR".* 2>/dev/null
mkdir -p "$UI_DIR"
if ! wget -c -O /tmp/gpu-screen-recorder-ui.git.$UI_VERSION.tar.gz "https://dec05eba.com/snapshot/gpu-screen-recorder-ui.git.$UI_VERSION.tar.gz"; then
    echo_in_color "$YELLOW" "Warning: could not download the UI - the CLI recorder is still usable."
else
    tar -xf /tmp/gpu-screen-recorder-ui.git.$UI_VERSION.tar.gz -C "$UI_DIR"
    cd "$UI_DIR"

    meson setup build --prefix=/usr --libdir=/usr/lib --buildtype=release 2>&1 | tee /tmp/gsr_ui_meson_log.txt
    meson compile -C build 2>&1 | tee /tmp/gsr_ui_compile_log.txt

    if [ -f "build/gsr-ui" ]; then
        $SUDO meson install -C build
        hash -r
    else
        echo_in_color "$YELLOW" "Warning: gsr-ui was not built - CLI only install."
        grep -E 'error:|FAILED:' /tmp/gsr_ui_compile_log.txt | head -20
    fi
fi
cd "$HOME"

echo_in_color "$CYAN" "Step 6: Creating CLI wrapper scripts..."

$SUDO tee /bin/chard_gpusrc >/dev/null <<'GPUSR_CLI_EOF'
#!/bin/bash
exec env \
  GSR_FORCE_X11=1 \
  __EGL_EXTERNAL_PLATFORM_CONFIG_DIRS="" \
  WAYLAND_DISPLAY="" \
  DISPLAY=:0 \
  EGL_PLATFORM=x11 \
  LD_LIBRARY_PATH=/usr/lib:/usr/lib64 \
  LIBGL_DRIVERS_PATH=/usr/lib64/dri \
  LIBEGL_DRIVERS_PATH=/usr/lib64/dri \
  /usr/bin/gpu-screen-recorder "$@"
GPUSR_CLI_EOF
$SUDO chmod +x /bin/chard_gpusrc

$SUDO tee /bin/chard_gpusr >/dev/null <<'GPUSR_UI_EOF'
#!/bin/bash
CHARD_HOME=$(cat /.chard_home)
CHARD_USER=$(cat /.chard_user)
RUNTIME_DIR=$(cat /.xdg_runtime_dir)
HOME=/$CHARD_HOME
USER=$CHARD_USER
export HOME=/$CHARD_HOME
export USER=$CHARD_USER
SOCKET="$RUNTIME_DIR/gsr-ui"
mkdir -p "$RUNTIME_DIR" 2>/dev/null || true
if [ -S "$SOCKET" ] && ! pgrep -u "$(id -u)" -x gsr-ui >/dev/null 2>&1; then
  rm -f "$SOCKET"
fi
exec env \
  GSR_FORCE_X11=1 \
  __EGL_EXTERNAL_PLATFORM_CONFIG_DIRS="" \
  WAYLAND_DISPLAY="" \
  PULSE_SERVER=unix:$RUNTIME_DIR/pulse/native \
  DISPLAY=:0 \
  EGL_PLATFORM=x11 \
  LD_LIBRARY_PATH=/usr/lib:/usr/lib64 \
  LIBGL_DRIVERS_PATH=/usr/lib64/dri \
  LIBEGL_DRIVERS_PATH=/usr/lib64/dri \
  /usr/bin/gsr-ui launch-show
GPUSR_UI_EOF
$SUDO chmod +x /bin/chard_gpusr

echo_in_color "$CYAN" "Step 7: Creating desktop entry..."

$SUDO tee /usr/share/applications/gpu-screen-recorder.desktop >/dev/null <<'DESKTOP_EOF'
[Desktop Entry]
Version=1.0
Type=Application
Name=GPU Screen Recorder
Exec=/bin/chard_gpusr
Icon=gpu-screen-recorder
Terminal=false
StartupNotify=true
Categories=AudioVideo;Recorder;
DESKTOP_EOF
$SUDO update-desktop-database /usr/share/applications 2>/dev/null || true

echo_in_color "$CYAN" "Step 8: Ensuring proper video group permissions..."

CURRENT_GID=$(getent group video | cut -d: -f3)
if [ -n "$CURRENT_GID" ] && [ "$CURRENT_GID" != "27" ]; then
    echo "Current video GID: $CURRENT_GID (will attempt to set to 27)"
    $SUDO groupmod -g 27 video 2>/dev/null || echo "Could not change GID (may conflict with other groups)"
fi

$SUDO rm -rf /tmp/gpu-screen-recorder* 2>/dev/null

echo
echo_in_color "$CYAN" "=== Installation Complete ==="
echo_in_color "$GREEN" "Installation completed successfully!"
echo
echo_in_color "$YELLOW" "Usage instructions:"
echo_in_color "$CYAN" "  CLI (capture screen):  /bin/chard_gpusrc -w XWAYLAND0 -s 1920x1080 -f 60 -o ~/recording.mp4"
echo_in_color "$CYAN" "  GUI (launch app):      /bin/chard_gpusr"
echo
echo_in_color "$YELLOW" "Verification commands:"
echo_in_color "$CYAN" "  Check binaries:  ls -l /usr/bin/gpu-screen-recorder /usr/bin/gsr-kms-server /usr/bin/gsr-ui"
echo_in_color "$CYAN" "  Verify patches:  strings /usr/bin/gpu-screen-recorder | grep -F 'GSR_FORCE_X11'"
echo_in_color "$CYAN" "  Test CLI:        /bin/chard_gpusrc --help"
echo_in_color "$CYAN" "  Test GUI:        /bin/chard_gpusr"
echo
