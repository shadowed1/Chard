#!/bin/bash
# chard_sommelier_patch.sh

cd /usr/local
sudo rm -rf /usr/local/chardonnay 2>/dev/null
sudo mkdir -p /usr/local/chardonnay
sudo chown -R 1000:1000 /usr/local/chardonnay
git clone https://github.com/shadowed1/chardonnay.git /usr/local/chardonnay
cd /usr/local/chardonnay/platform2/vm_tools/sommelier

CHROMEOS_VERSION="$(cat "/.chard_chrome" 2>/dev/null | tr -d '[:space:]')"
if [ -n "$CHROMEOS_VERSION" ] && [ "$CHROMEOS_VERSION" -ge 145 ] && \
   [ "$(uname -m)" = "aarch64" ]; then
    echo "Applying Exo Red/Blue Color Inversion Patch (aarch64, ChromeOS 145+)..."
    python3 << 'SHMEOF'
with open("/usr/local/chardonnay/platform2/vm_tools/sommelier/compositor/sommelier-shm.cc", "r") as f:
    content = f.read()
old = """    sl_create_host_buffer(host->shm->ctx, client, id,
                          wl_shm_pool_create_buffer(host->proxy, offset, width,
                                                    height, stride, format),
                          width, height, /*is_drm=*/true);
    return;"""
new = """#if defined(__aarch64__)
    if (format == WL_SHM_FORMAT_XRGB8888) format = WL_SHM_FORMAT_ARGB8888;
#endif
    sl_create_host_buffer(host->shm->ctx, client, id,
                          wl_shm_pool_create_buffer(host->proxy, offset, width,
                                                    height, stride, format),
                          width, height, /*is_drm=*/true);
    return;"""
if old in content:
    content = content.replace(old, new)
    with open("/usr/local/chardonnay/platform2/vm_tools/sommelier/compositor/sommelier-shm.cc", "w") as f:
        f.write(content)
    print("Color inversion patch applied")
else:
    print("Color inversion patch not applied")
SHMEOF
else
    echo "Skipping Exo Color Inversion Patch."
fi

echo "Applying arc.session + unmanaged popup fix patches..."
python3 << 'ARCEOF'
results = []

with open("/usr/local/chardonnay/platform2/vm_tools/sommelier/sommelier-window.cc", "r") as f:
    content = f.read()

old = """  if (ctx->application_id) {
    zaura_surface_set_application_id(window->aura_surface, ctx->application_id);
    return;
  }"""
new = """  if (ctx->application_id) {
    if (strstr(ctx->application_id, "arc.session") != nullptr) {
      zaura_surface_set_application_id(window->aura_surface, ctx->application_id);
    } else {
      zaura_surface_set_application_id(window->aura_surface, ctx->application_id);
      return;
    }
  }"""
if old in content:
    content = content.replace(old, new)
    results.append("arc.session shelf icon patch")
else:
    results.append("arc.session shelf icon patch")

old = """    zaura_surface_set_startup_id(window->aura_surface, window->startup_id);
    sl_update_application_id(ctx, window);"""
new = """    zaura_surface_set_startup_id(window->aura_surface, window->startup_id);
    if (window->managed || !ctx->application_id ||
        strstr(ctx->application_id, "arc.session") == nullptr) {
      sl_update_application_id(ctx, window);
    }"""
if old in content:
    content = content.replace(old, new)
    results.append("Patched unmanaged popup application_id guard")
else:
    results.append("popup application_id not found")

with open("/usr/local/chardonnay/platform2/vm_tools/sommelier/sommelier-window.cc", "w") as f:
    f.write(content)

for r in results:
    print(r)
ARCEOF

#
#   Meteor Lake and later GBM
#   buffers are linear (modifier 0, stride == width*4), so the image is read as
#   tiled: sheared, stretched, transparent, and the compositor stalls!
#
#   The patch reports those buffers as LINEAR and gives them a real sync point.

SOMMELIER_DRM_DEVICE="${SOMMELIER_DRM_DEVICE:-/dev/dri/renderD128}"
GPU_ID="$(cat /sys/class/drm/${SOMMELIER_DRM_DEVICE#/dev/dri}/device/device 2>/dev/null)"
CHARD_XE=0
case "$GPU_ID" in
    0x7d40|0x7d45|0x7d55|0x7d60|0x7dd5|0x7dc0|0x7dc5)
        CHARD_XE=1 ;;
    *)
        if [ -n "$GPU_ID" ]; then
            GPU_DEC=$((0x${GPU_ID#0x}))
            if (( GPU_DEC >= 0x7d40 && GPU_DEC <= 0x7dff )) || (( GPU_DEC >= 0x7e00 && GPU_DEC <= 0x7eff )); then
                CHARD_XE=1
            fi
        fi
        ;;
esac
echo "GPU: ${GPU_ID:-unknown}  Meteor Lake / Xe: ${CHARD_XE}"

if [ "$CHARD_XE" = 1 ]; then
    echo "Applying Meteor Lake / Intel Xe Sommelier patch..."
    python3 << 'XEEOF'
from pathlib import Path

SOMMELIER_ROOT = Path("/usr/local/chardonnay/platform2/vm_tools/sommelier")

HELPER = r"""
// CHARD Meteor Lake / Intel Xe quirk helpers.
static bool sl_chard_drm_pci_ids(const char* drm_device,
                                 unsigned long* out_vendor,
                                 unsigned long* out_id) {
  if (!drm_device || !out_id) {
    return false;
  }

  const char* dri = strstr(drm_device, "/dev/dri/");
  if (!dri) {
    return false;
  }

  char path[512];
  snprintf(path, sizeof(path), "/sys/class/drm/%s/device/uevent", dri + 9);

  FILE* f = fopen(path, "r");
  if (f) {
    char line[64];
    while (fgets(line, sizeof(line), f)) {
      if (strncmp(line, "PCI_ID=", 7) == 0) {
        unsigned long vendor = 0;
        unsigned long id = 0;
        if (sscanf(line, "PCI_ID=%04lx:%04lx", &vendor, &id) == 2) {
          if (out_vendor) {
            *out_vendor = vendor;
          }
          *out_id = id;
          fclose(f);
          return true;
        }
      }
    }
    fclose(f);
  }

  snprintf(path, sizeof(path), "/sys/class/drm/%s/device/device", dri + 9);
  f = fopen(path, "r");
  if (f) {
    unsigned long id = 0;
    if (fscanf(f, "%lx", &id) == 1 && id != 0) {
      if (out_vendor) {
        *out_vendor = 0;
      }
      *out_id = id;
      fclose(f);
      return true;
    }
    fclose(f);
  }

  return false;
}

static bool sl_chard_gpu_is_xe(const char* drm_device) {
  unsigned long vendor = 0;
  unsigned long id = 0;

  if (!sl_chard_drm_pci_ids(drm_device, &vendor, &id)) {
    return false;
  }

  if (vendor != 0 && vendor != 0x8086) {
    return false;
  }

  // Meteor Lake (0x7d40/0x7d45/0x7d55/0x7d60/0x7dd5), Lunar Lake, Arrow Lake,
  // Battlemage and later Xe families.
  return (id >= 0x7d40 && id <= 0x7dff) ||
         (id >= 0x7e00 && id <= 0x7eff);
}

"""

CTX_H_OLD = "  bool drm_has_virtgpu_resource_info_type;"
CTX_H_NEW = "  bool drm_has_virtgpu_resource_info_type;\n  bool drm_is_xe;"

CTX_INIT_OLD = "  ctx->drm_device = nullptr;"
CTX_INIT_NEW = "  ctx->drm_device = nullptr;\n  ctx->drm_is_xe = false;"

CTX_SET_OLD = """      ctx.drm_has_virtgpu_resource_info_type =
        sl_linux_dmabuf_has_virtgpu_resource_info_type(drm_fd);

      ctx.drm_device = drm_device;"""

CTX_SET_NEW = """      ctx.drm_has_virtgpu_resource_info_type =
        sl_linux_dmabuf_has_virtgpu_resource_info_type(drm_fd);

      ctx.drm_is_xe = sl_chard_gpu_is_xe(drm_device);

      ctx.drm_device = drm_device;"""

OLD_SYNC_FALLBACK = """  } else if (create_info->dmabuf_fd >= 0) {
    close(create_info->dmabuf_fd);
  }"""

NEW_SYNC_FALLBACK = """  } else if (create_info->dmabuf_fd >= 0) {
    // CHARD: native Prime buffers need an explicit sync point, otherwise
    // ChromeOS composites a buffer the GPU is still writing into.  The sync
    // point owns the fd (sl_sync_point_destroy closes it), so do not close it
    // here.
    host_buffer->sync_point = sl_sync_point_create(create_info->dmabuf_fd);
    host_buffer->sync_point->sync = sl_dmabuf_sync;
  }"""

OLD_PARAMS = """    host_params->plane0.stride = stride;
    host_params->plane0.dmabuf_fd = dup(fd);
    host_params->is_virtgpu_buffer = is_virtgpu_buffer;
  }"""

NEW_PARAMS = """    // CHARD: Xe buffers are linear.  Leaving the modifier INVALID makes
    // ChromeOS' minigbm assume an Intel tile layout and shear the image.
    if (ctx->drm_is_xe && !is_virtgpu_buffer) {
      modifier_hi = DRM_FORMAT_MOD_LINEAR >> 32;
      modifier_lo = DRM_FORMAT_MOD_LINEAR & 0xFFFFFFFF;
    }

    host_params->plane0.stride = stride;
    host_params->plane0.dmabuf_fd = dup(fd);
    host_params->is_virtgpu_buffer = is_virtgpu_buffer;
  }"""

OLD_PRIME = """  if (ctx->gbm) {
    is_virtgpu_buffer = sl_linux_dmabuf_fixup_plane0_params(
        ctx, name, &host_stride0, &host_modifier_hi, &host_modifier_lo);
  }"""

NEW_PRIME = """  if (ctx->gbm) {
    is_virtgpu_buffer = sl_linux_dmabuf_fixup_plane0_params(
        ctx, name, &host_stride0, &host_modifier_hi, &host_modifier_lo);
    // CHARD: state native Prime buffers as linear for ChromeOS minigbm.
    if (ctx->drm_is_xe && !is_virtgpu_buffer) {
      host_modifier_hi = DRM_FORMAT_MOD_LINEAR >> 32;
      host_modifier_lo = DRM_FORMAT_MOD_LINEAR & 0xFFFFFFFF;
    }
  }"""

OLD_VIEWPORT = """  if (surface && surface->window && surface->window->viewport_override) {
    *width = surface->window->viewport_width;
    *height = surface->window->viewport_height;
  } else if (ctx->use_direct_scale) {"""

NEW_VIEWPORT = """  if (surface && surface->window && surface->window->viewport_override) {
    int32_t vw = surface->window->viewport_width;
    int32_t vh = surface->window->viewport_height;
    uint32_t bw = surface->contents_width;
    uint32_t bh = surface->contents_height;

    // CHARD: clamp the destination viewport to the aspect of the attached
    // buffer so Ash cannot scale the window anisotropically.
    if (ctx->drm_is_xe && vw > 0 && vh > 0 && bw > 0 && bh > 0) {
      double src_aspect = (double)bw / (double)bh;
      double dst_aspect = (double)vw / (double)vh;
      if (fabs(dst_aspect - src_aspect) > 0.01) {
        if (dst_aspect > src_aspect) {
          vw = (int32_t)llround((double)vh * src_aspect);
        } else {
          vh = (int32_t)llround((double)vw / src_aspect);
        }
        if (vw < 1) vw = 1;
        if (vh < 1) vh = 1;
      }
    }

    *width = vw;
    *height = vh;
  } else if (ctx->use_direct_scale) {"""

OLD_SPAWN = """    if (!ctx->drm_device || !glamor || !strcmp(glamor, "0")) {
      args[i++] = "-shm";
    }"""

NEW_SPAWN = """    // CHARD: CHARD_XE_XWAYLAND_SHM=1 forces Xwayland back to wl_shm, which
    // removes every GPU buffer from the compositor path.  Diagnostic only;
    // X11 apps then render in software.
    const char* force_shm = getenv("CHARD_XE_XWAYLAND_SHM");
    if (!ctx->drm_device || !glamor || !strcmp(glamor, "0") ||
        (ctx->drm_is_xe && force_shm && atoi(force_shm) > 0)) {
      args[i++] = "-shm";
    }"""


def patch(path, old, new, label):
    if not path.exists():
        print("  %s: %s not found" % (label, path))
        return
    text = path.read_text()
    if new in text:
        print("  %s: already applied" % label)
        return
    if old in text:
        path.write_text(text.replace(old, new, 1))
        print("  %s: applied" % label)
    else:
        print("  %s: anchor not found" % label)


main_cc = SOMMELIER_ROOT / "sommelier.cc"
dmabuf_cc = SOMMELIER_ROOT / "compositor/sommelier-linux-dmabuf.cc"
drm_cc = SOMMELIER_ROOT / "compositor/sommelier-drm.cc"
transform_cc = SOMMELIER_ROOT / "sommelier-transform.cc"
ctx_h = SOMMELIER_ROOT / "sommelier-ctx.h"
ctx_init_cc = SOMMELIER_ROOT / "sommelier-ctx.cc"

if "sl_chard_gpu_is_xe" not in main_cc.read_text():
    text = main_cc.read_text()
    anchor = "void sl_registry_handler(void* data,\n"
    if anchor in text:
        main_cc.write_text(text.replace(anchor, HELPER + anchor, 1))
        print("  Xe detection helpers: added")
    else:
        print("  Xe detection helpers: anchor not found")

patch(ctx_h, CTX_H_OLD, CTX_H_NEW, "ctx field declaration")
patch(ctx_init_cc, CTX_INIT_OLD, CTX_INIT_NEW, "ctx field init")
patch(main_cc, CTX_SET_OLD, CTX_SET_NEW, "ctx->drm_is_xe assignment")
patch(dmabuf_cc, OLD_SYNC_FALLBACK, NEW_SYNC_FALLBACK, "native Prime sync point")
patch(dmabuf_cc, OLD_PARAMS, NEW_PARAMS, "dmabuf linear modifier")
patch(drm_cc, OLD_PRIME, NEW_PRIME, "wl_drm linear modifier")
patch(transform_cc, OLD_VIEWPORT, NEW_VIEWPORT, "viewport aspect guard")
patch(main_cc, OLD_SPAWN, NEW_SPAWN, "Xwayland -shm switch")
XEEOF

    python3 << 'LAUENCHEOF'
from pathlib import Path
import re

LAUNCHER = Path("/bin/chard_sommelier")
OUT = Path("/tmp/chard_sommelier.patched")

DETECT_BLOCK = """# <<< CHARD_GPU_DMABUF_DETECT >>>
# Meteor Lake and newer Intel Xe GPUs.
GPU_ID="$(cat /sys/class/drm/${SOMMELIER_DRM_DEVICE#/dev/dri}/device/device 2>/dev/null)"
case "$GPU_ID" in
    0x7d40|0x7d45|0x7d55|0x7d60|0x7dd5|0x7dc0|0x7dc5) CHARD_NO_DMABUF=1 ;;
    *)
        GPU_DEC=$((0x${GPU_ID#0x}))
        if (( GPU_DEC >= 0x7d40 && GPU_DEC <= 0x7dff )) || (( GPU_DEC >= 0x7e00 && GPU_DEC <= 0x7eff )); then
            CHARD_NO_DMABUF=1
        else
            CHARD_NO_DMABUF=0
        fi
        ;;
esac
export CHARD_NO_DMABUF
# <<< END CHARD_GPU_DMABUF_DETECT >>>

"""

text = LAUNCHER.read_text()
marker = "# <<< CHARD_GPU_DMABUF_DETECT >>>"
if marker in text:
    text = re.sub(
        r"# <<< CHARD_GPU_DMABUF_DETECT >>>.*?# <<< END CHARD_GPU_DMABUF_DETECT >>>\n",
        DETECT_BLOCK, text, flags=re.S)
else:
    text = text.replace("SOMMELIER_CMD=(", DETECT_BLOCK + "SOMMELIER_CMD=(", 1)

text = text.replace("    #--enable-linux-dmabuf\n", "")
text = text.replace("    --enable-linux-dmabuf\n", "")
if "SOMMELIER_CMD+=(--enable-linux-dmabuf)" not in text:
    anchor = "    --only-client-can-exit-fullscreen\n)\n"
    if anchor in text:
        text = text.replace(
            anchor,
            anchor + "\nif [[ \"${CHARD_NO_DMABUF:-0}\" != \"1\" ]]; then\n"
                    "    SOMMELIER_CMD+=(--enable-linux-dmabuf)\n"
                    "fi\n", 1)

OUT.write_text(text)
print("  staged new /bin/chard_sommelier")
LAUENCHEOF

    sudo -n cp /tmp/chard_sommelier.patched /bin/chard_sommelier
    sudo -n chmod 755 /bin/chard_sommelier
    echo "  /bin/chard_sommelier: dmabuf selection updated"
fi

meson setup build
ninja -C build
sudo -E ninja -C build install
cd /usr/local
sudo rm -rf /usr/local/chardonnay 2>/dev/null
