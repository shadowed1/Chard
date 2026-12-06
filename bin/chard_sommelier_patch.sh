#!/bin/bash
# chard_sommelier_patch.sh - This is a lot of work and still missing some useful features.

# Red/Blue color inversion patch for ARM64
# Thanks to Days for finding registering apps as ArcVM enable mouse capture
# Right click context menus enabled for arc session registered apps
# Intel Xe Buffer fix applied for select chips

# We can copy/cut and paste from:
# Chromeos files app to chard,
# Chard to Chard apps
# Chard gui apps to mounted ChromeOS Downloads folder inside Chard.

# Current limitations:
# Cut functions as copy from ChromeOS Files app to Chard.
# Cannot copy paste from Chard to ChromeOS Files app directly, but we mount the downloads folder to bypass this issue. 
# Drag and drop from Chard apps to Chard apps is not working yet. 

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

echo "Applying clipboard (file copy/paste) patch..."
python3 << 'CLIPEOF'

from pathlib import Path

SOMMELIER_ROOT = Path("/usr/local/chardonnay/platform2/vm_tools/sommelier")

ENUM_OLD = """  ATOM_STEAM_GAME,
  ATOM_XWAYLAND_RANDR_EMU_MONITOR_RECTS,"""
ENUM_NEW = """  ATOM_STEAM_GAME,
  ATOM_URI_LIST,
  ATOM_GNOME_COPIED_FILES,
  ATOM_CLIPBOARD_URI,
  ATOM_CLIPBOARD_TARGET,
  ATOM_CLIPBOARD_INFO,
  ATOM_XWAYLAND_RANDR_EMU_MONITOR_RECTS,"""

FIELDS_OLD = "  int clipboard_manager;"
FIELDS_NEW = """  int clipboard_manager;
  int host_offers_uri_list;
  char host_uri_list_mime[64];
  int selection_file_target;
  int selection_copy_prefix;
  int chard_clip_cached;
  char chard_clip_cache[32768];
  size_t chard_clip_cache_len;
  std::unique_ptr<struct wl_event_source> chard_prefetch_source;

  int selection_source_file_copy;
  xcb_atom_t selection_source_gnome_atom;
  xcb_atom_t selection_source_uri_atom;
  int selection_source_transform;
  char selection_source_mime[64];
  int mirrored_to_host;
  long mirrored_time;"""

NAMES_OLD = """    case ATOM_STEAM_GAME:
      return "STEAM_GAME";"""
NAMES_NEW = """    case ATOM_STEAM_GAME:
      return "STEAM_GAME";
    case ATOM_URI_LIST:
      return "text/uri-list";
    case ATOM_GNOME_COPIED_FILES:
      return "x-special/gnome-copied-files";
    case ATOM_CLIPBOARD_URI:
      return "application/x-clipboard-uri";
    case ATOM_CLIPBOARD_TARGET:
      return "application/x-clipboard-target";
    case ATOM_CLIPBOARD_INFO:
      return "application/x-clipboard-info";"""

HELPERS = r"""

static void sl_send_selection_notify(struct sl_context* ctx,
                                     xcb_atom_t property);

static const char* chard_atom_name(struct sl_context* ctx, xcb_atom_t atom) {
  static char name[64];
  xcb_get_atom_name_reply_t* r =
      xcb_get_atom_name_reply(ctx->connection,
                              xcb_get_atom_name(ctx->connection, atom), nullptr);
  if (r) {
    int n = xcb_get_atom_name_name_length(r);
    if (n > (int)sizeof(name) - 1) n = (int)sizeof(name) - 1;
    memcpy(name, xcb_get_atom_name_name(r), n);
    name[n] = '\0';
    free(r);
    return name;
  }
  snprintf(name, sizeof name, "atom 0x%x", atom);
  return name;
}

static void chard_clip_log(const char* fmt, ...) {
  FILE* f = fopen("/home/chronos/.chard_clipboard.log", "a");
  if (!f) return;
  va_list ap;
  va_start(ap, fmt);
  vfprintf(f, fmt, ap);
  va_end(ap);
  fputc('\n', f);
  fclose(f);
}

static bool chard_is_utf16le(const char* data, size_t len) {
  if (len < 4 || (len % 2) != 0) return false;
  int zeros = 0, pairs = (int)(len / 2);
  for (size_t i = 1; i < len; i += 2)
    if (data[i] == 0) zeros++;
  return zeros >= pairs - 2;
}

static void chard_utf16le_to_utf8(char* data, size_t capacity, size_t* len) {
  if (!chard_is_utf16le(data, *len)) return;
  size_t o = 0;
  for (size_t i = 0; i + 1 < *len && o + 3 < capacity; i += 2) {
    unsigned cp = (unsigned char)data[i] | ((unsigned char)data[i + 1] << 8);
    if (cp < 0x80) {
      data[o++] = (char)cp;
    } else if (cp < 0x800) {
      data[o++] = (char)(0xC0 | (cp >> 6));
      data[o++] = (char)(0x80 | (cp & 0x3F));
    } else {
      data[o++] = (char)(0xE0 | (cp >> 12));
      data[o++] = (char)(0x80 | ((cp >> 6) & 0x3F));
      data[o++] = (char)(0x80 | (cp & 0x3F));
    }
  }
  *len = o;
}

static void chard_substitute(char* data, size_t capacity, size_t* len,
                             const char* from, const char* to) {
  size_t flen = strlen(from), tlen = strlen(to);
  if (flen == 0) return;
  for (size_t i = 0; i + flen <= *len;) {
    if (memcmp(data + i, from, flen) == 0) {
      if (*len - flen + tlen > capacity) return;   /* no room, bail out */
      memmove(data + i + tlen, data + i + flen, *len - i - flen);
      memcpy(data + i, to, tlen);
      *len = *len - flen + tlen;
      i += tlen;
    } else {
      i++;
    }
  }
}

static void chard_fix_chronos_user(char* data, size_t capacity, size_t* len) {
  static const char marker[] = "/home/chronos/u-";
  static const char repl[] = "/home/chronos/user";
  size_t mlen = sizeof(marker) - 1;
  size_t rlen = sizeof(repl) - 1;
  for (size_t i = 0; i + mlen <= *len;) {
    if (memcmp(data + i, marker, mlen) == 0) {
      size_t j = i + mlen;
      while (j < *len && data[j] != '/' && data[j] != '\r' && data[j] != '\n')
        j++;
      if (*len - (j - i) + rlen > capacity) return;
      memmove(data + i + rlen, data + j, *len - j);
      memcpy(data + i, repl, rlen);
      *len = *len - (j - i) + rlen;
      i += rlen;
    } else {
      i++;
    }
  }
}

static void chard_map_host_paths(char* data, size_t capacity, size_t* len) {
  static const struct { const char* from; const char* to; } kMaps[] = {
      {"content://org.chromium.arc.volumeprovider/download/",
       "file:///home/chronos/user/MyFiles/Downloads/"},
      {"chrome-content://org.chromium.arc.volumeprovider/download/",
       "file:///home/chronos/user/MyFiles/Downloads/"},
      {"content://org.chromium.arc.volumeprovider/MyFiles/Downloads/",
       "file:///home/chronos/user/MyFiles/Downloads/"},
      {"content://org.chromium.arc.volumeprovider/",
       "file:///home/chronos/user/MyFiles/"},
      {"chrome-content://org.chromium.arc.volumeprovider/"
       "0000000000000000000000000000CAFEF00D2019/",
       "file:///home/chronos/user/"},
      {"chrome-content://org.chromium.arc.volumeprovider/",
       "file:///home/chronos/user/MyFiles/"},
      {"chrome-content://", "file:///home/chronos/user/"},
      {"content://", "file:///home/chronos/user/MyFiles/"},
      {"file:///mnt/chromeos/MyFiles", "file:///home/chronos/user/MyFiles"},
      {"/mnt/chromeos/MyFiles", "/home/chronos/user/MyFiles"},
      {"file://vmfile:termina_penguin:", "file://"},
      {"file://vmfile:termina:", "file://"},
      {"vmfile:termina_penguin:", ""},
      {"vmfile:termina:", ""},
      {"file://vmfile:", "file://"},
      {"vmfile:", ""},
  };
  if (!data || !*len) return;
  for (size_t m = 0; m < sizeof(kMaps) / sizeof(kMaps[0]); m++)
    chard_substitute(data, capacity, len, kMaps[m].from, kMaps[m].to);
  chard_fix_chronos_user(data, capacity, len);
}

static void chard_percent_decode(char* data, size_t* len) {
  size_t i = 0, o = 0;
  while (i < *len) {
    if (data[i] == '%' && i + 2 < *len) {
      int hi = data[i + 1], lo = data[i + 2], v = -1;
      if ((hi >= '0' && hi <= '9') || (hi >= 'a' && hi <= 'f') ||
          (hi >= 'A' && hi <= 'F')) {
        v = (hi <= '9') ? hi - '0' : (hi <= 'f' ? hi - 'a' + 10 : hi - 'A' + 10);
        if ((lo >= '0' && lo <= '9') || (lo >= 'a' && lo <= 'f') ||
            (lo >= 'A' && lo <= 'F')) {
          v = v * 16 +
              ((lo <= '9') ? lo - '0' : (lo <= 'f' ? lo - 'a' + 10 : lo - 'A' + 10));
        } else {
          v = -1;
        }
      }
      if (v >= 0) {
        data[o++] = (char)v;
        i += 3;
        continue;
      }
    }
    data[o++] = data[i++];
  }
  *len = o;
}

static bool chard_looks_like_paths(const char* data, size_t len) {
  if (!data || !len) return false;
  size_t i = 0;
  int lines = 0;
  while (i < len) {
    while (i < len && (data[i] == '\r' || data[i] == '\n')) i++;
    if (i >= len) break;
    size_t j = i;
    while (j < len && data[j] != '\n' && data[j] != '\r') j++;
    if (j - i > 1) {
      if (data[i] != '/' && memcmp(data + i, "file://", 7) != 0 &&
          memcmp(data + i, "vmfile:", 7) != 0 &&
          memcmp(data + i, "content://", 10) != 0 &&
          memcmp(data + i, "chrome-content://", 17) != 0)
        return false;
      lines++;
    }
    i = j;
  }
  return lines > 0;
}

static void chard_ensure_file_uris(char* data, size_t capacity, size_t* len) {
  static const char kFilePrefix[] = "file://";
  size_t plen = sizeof(kFilePrefix) - 1;
  size_t i = 0;
  while (i < *len) {
    while (i < *len && (data[i] == '\r' || data[i] == '\n')) i++;
    if (i >= *len) break;
    size_t j = i;
    while (j < *len && data[j] != '\r' && data[j] != '\n') j++;
    int has_scheme = 0;
    if (j - i >= 7) {
      if (memcmp(data + i, kFilePrefix, 7) == 0 ||
          memcmp(data + i, "http://", 7) == 0 ||
          memcmp(data + i, "vmfile:", 7) == 0)
        has_scheme = 1;
      if (j - i >= 8 && memcmp(data + i, "https://", 8) == 0) has_scheme = 1;
    }
    if (!has_scheme && j > i && *len + plen <= capacity) {
      memmove(data + i + plen, data + i, *len - i);
      memcpy(data + i, kFilePrefix, plen);
      *len += plen;
      i = j + plen;
    } else {
      i = j;
    }
  }
}

static bool chard_is_file_target(struct sl_context* ctx, xcb_atom_t atom) {
  return atom == ctx->atoms[ATOM_URI_LIST].value ||
         atom == ctx->atoms[ATOM_GNOME_COPIED_FILES].value ||
         atom == ctx->atoms[ATOM_CLIPBOARD_URI].value ||
         atom == ctx->atoms[ATOM_CLIPBOARD_TARGET].value ||
         atom == ctx->atoms[ATOM_CLIPBOARD_INFO].value;
}

static void chard_prepend_copy(struct sl_context* ctx) {
  static const char kPrefix[] = "copy\n";
  const size_t plen = sizeof(kPrefix) - 1;
  size_t len = ctx->selection_data.size;
  if (ctx->selection_data.alloc < len + plen) {
    size_t nalloc = len + plen + 128;
    char* fresh = static_cast<char*>(malloc(nalloc));
    if (!fresh) return;
    if (ctx->selection_data.data) memcpy(fresh, ctx->selection_data.data, len);
    free(ctx->selection_data.data);
    ctx->selection_data.data = fresh;
    ctx->selection_data.alloc = nalloc;
  }
  memmove((char*)ctx->selection_data.data + plen, ctx->selection_data.data, len);
  memcpy(ctx->selection_data.data, kPrefix, plen);
  ctx->selection_data.size = len + plen;
}

static void chard_clear_cache(struct sl_context* ctx) {
  ctx->chard_clip_cached = 0;
  ctx->chard_clip_cache_len = 0;
  if (ctx->chard_prefetch_source) ctx->chard_prefetch_source.reset();
}

static void chard_normalise(char* data, size_t capacity, size_t* len) {
  chard_substitute(data, capacity, len, "\r\n", "\n");
  chard_substitute(data, capacity, len, "\r", "\n");
  while (*len && (data[*len - 1] == '\n')) (*len)--;
  chard_map_host_paths(data, capacity, len);
  chard_ensure_file_uris(data, capacity, len);
  chard_percent_decode(data, len);
}

static void chard_cache_store(struct sl_context* ctx) {
  size_t len = ctx->selection_data.size;
  if (!len || len > sizeof(ctx->chard_clip_cache)) return;
  memcpy(ctx->chard_clip_cache, ctx->selection_data.data, len);
  ctx->chard_clip_cache_len = len;
  ctx->chard_clip_cached = 1;
  chard_clip_log("CHARD: cached file clipboard, %zu bytes: %.*s", len,
                 (int)(len > 200 ? 200 : len), ctx->chard_clip_cache);
}

static size_t chard_first_uri(const char* cache, size_t len, char* out,
                              size_t outsz) {
  size_t i = 0;
  while (i < len && (cache[i] == '\r' || cache[i] == '\n')) i++;
  size_t j = i;
  while (j < len && cache[j] != '\r' && cache[j] != '\n') j++;
  size_t n = j - i;
  if (n >= outsz) n = outsz - 1;
  memcpy(out, cache + i, n);
  out[n] = '\0';
  return n;
}

static int chard_cache_payload(struct sl_context* ctx, xcb_atom_t data_type,
                               char* out, size_t outsz) {
  size_t len = ctx->chard_clip_cache_len;
  if (!len) return -1;

  if (data_type == ctx->atoms[ATOM_GNOME_COPIED_FILES].value) {
    if (len + 6 > outsz) return -1;
    memcpy(out, "copy\n", 5);
    memcpy(out + 5, ctx->chard_clip_cache, len);
    return (int)(len + 5);
  }

  if (data_type == ctx->atoms[ATOM_CLIPBOARD_TARGET].value) {
    char uri[512];
    chard_first_uri(ctx->chard_clip_cache, len, uri, sizeof uri);
    const char* p = uri;
    if (!strncmp(p, "file://", 7)) p += 7;
    const char* slash = strrchr(p, '/');
    if (!slash) return -1;
    size_t dlen = (size_t)(slash - p);
    if (dlen >= outsz) return -1;
    memcpy(out, p, dlen);
    return (int)dlen;
  }

  if (data_type == ctx->atoms[ATOM_CLIPBOARD_INFO].value) {
    char uri[512];
    chard_first_uri(ctx->chard_clip_cache, len, uri, sizeof uri);
    const char* path = uri;
    if (!strncmp(path, "file://", 7)) path += 7;
    struct stat st;
    int info_len;
    if (stat(path, &st) == 0)
      info_len = snprintf(out, outsz, "mime-type: application/octet-stream\n"
                                      "file-size: %lld", (long long)st.st_size);
    else
      info_len = snprintf(out, outsz, "mime-type: text/plain");
    if (info_len < 0 || (size_t)info_len >= outsz) return -1;
    return info_len;
  }

  if (data_type == ctx->atoms[ATOM_URI_LIST].value ||
      data_type == ctx->atoms[ATOM_CLIPBOARD_URI].value ||
      data_type == ctx->atoms[ATOM_UTF8_STRING].value ||
      data_type == XCB_ATOM_STRING) {
    if (len + 1 > outsz) return -1;
    memcpy(out, ctx->chard_clip_cache, len);
    return (int)len;
  }

  return -1;
}

static int chard_handle_prefetch_fd_readable(int fd, uint32_t mask,
                                            void* data) {
  struct sl_context* ctx = static_cast<sl_context*>(data);
  size_t cap = sizeof(ctx->chard_clip_cache);
  int bytes = 0;

  if (ctx->chard_clip_cache_len < cap)
    bytes = read(fd, ctx->chard_clip_cache + ctx->chard_clip_cache_len,
                 cap - ctx->chard_clip_cache_len);

  if (bytes > 0) {
    ctx->chard_clip_cache_len += (size_t)bytes;
    return 1;
  }

  if (bytes < 0 && errno == EAGAIN) return 1;

  if (ctx->chard_clip_cache_len) {
    bool was_utf16 = chard_is_utf16le(ctx->chard_clip_cache,
                                      ctx->chard_clip_cache_len);
    if (was_utf16)
      chard_utf16le_to_utf8(ctx->chard_clip_cache, cap,
                            &ctx->chard_clip_cache_len);
    if (chard_looks_like_paths(ctx->chard_clip_cache, ctx->chard_clip_cache_len)) {
      chard_normalise(ctx->chard_clip_cache, cap, &ctx->chard_clip_cache_len);
      ctx->chard_clip_cached = 1;
      chard_clip_log("CHARD: file clipboard ready (%zu bytes, %s): %.*s",
                     ctx->chard_clip_cache_len, was_utf16 ? "utf16" : "utf8",
                     (int)(ctx->chard_clip_cache_len > 200
                           ? 200 : ctx->chard_clip_cache_len),
                     ctx->chard_clip_cache);
    } else {
      int raw = (int)ctx->chard_clip_cache_len;
      ctx->chard_clip_cache_len = 0;
      ctx->chard_clip_cached = 0;
      chard_clip_log("CHARD: prefetch got %d bytes, not a file list", raw);
    }
  } else {
    chard_clip_log("CHARD: prefetch returned no data");
  }

  close(fd);
  ctx->chard_prefetch_source.reset();
  return 1;
}

static void chard_prefetch_selection(struct sl_context* ctx) {
  if (!ctx->host_offers_uri_list) return;
  if (ctx->chard_clip_cached || ctx->chard_prefetch_source) return;
  if (!ctx->selection_data_offer) return;

  const char* mime = ctx->host_uri_list_mime[0] ? ctx->host_uri_list_mime
                                                : "text/uri-list";

  int fd_receive, fd_wayland;
  if (ctx->channel == nullptr) {
    int p[2];
    if (pipe2(p, O_CLOEXEC | O_NONBLOCK)) {
      chard_clip_log("CHARD: prefetch pipe2 failed: %s", strerror(errno));
      return;
    }
    fd_receive = p[0];
    fd_wayland = p[1];
  } else {
    if (ctx->channel->create_pipe(fd_receive)) {
      chard_clip_log("CHARD: prefetch create_pipe failed");
      return;
    }
    fd_wayland = fd_receive;
  }

  ctx->chard_clip_cache_len = 0;
  ctx->chard_clip_cached = 0;
  wl_data_offer_receive(ctx->selection_data_offer->internal, mime,
                        fd_wayland);
  ctx->chard_prefetch_source.reset(wl_event_loop_add_fd(
      wl_display_get_event_loop(ctx->host_display), fd_receive,
      WL_EVENT_READABLE, chard_handle_prefetch_fd_readable, ctx));

  if (fd_receive != fd_wayland) close(fd_wayland);
  chard_clip_log("CHARD: prefetching host selection as %s", mime);
}

static void chard_advertise_file_targets(struct sl_context* ctx,
                                         struct sl_data_offer* offer) {
  static const int kFileAtoms[] = {
      ATOM_URI_LIST,
      ATOM_GNOME_COPIED_FILES,
      ATOM_CLIPBOARD_URI,
      ATOM_CLIPBOARD_TARGET,
      ATOM_CLIPBOARD_INFO,
  };
  for (size_t j = 0; j < sizeof(kFileAtoms) / sizeof(kFileAtoms[0]); j++) {
    xcb_atom_t a = ctx->atoms[kFileAtoms[j]].value;
    if (!a) continue;
    size_t count = offer->atoms.size / sizeof(xcb_atom_t);
    xcb_atom_t* list = reinterpret_cast<xcb_atom_t*>(offer->atoms.data);
    int dup = 0;
    for (size_t k = 0; k < count; k++)
      if (list[k] == a) { dup = 1; break; }
    if (dup) continue;
    wl_array_add(&offer->atoms, sizeof(xcb_atom_t));
    list = reinterpret_cast<xcb_atom_t*>(offer->atoms.data);
    list[offer->atoms.size / sizeof(xcb_atom_t) - 1] = a;
  }
}


static int chard_host_clip_mode(void) {
  FILE* f = fopen("/home/chronos/.chard_clip_mode", "r");
  if (!f) return 0;
  char buf[32] = {0};
  size_t n = fread(buf, 1, sizeof(buf) - 1, f);
  fclose(f);
  while (n && (buf[n - 1] == '\n' || buf[n - 1] == '\r')) buf[--n] = '\0';
  if (!strcmp(buf, "arc16")) return 1;
  if (!strcmp(buf, "paths")) return 2;
  return 0;
}

static int chard_stage_to_downloads(const char* path) {
  static const char kDownloads[] = "/home/chronos/user/MyFiles/Downloads/";
  if (!strncmp(path, kDownloads, sizeof(kDownloads) - 1)) return 1;
  pid_t pid = fork();
  if (pid == 0) {
    execl("/bin/cp", "cp", path, "/home/chronos/user/MyFiles/Downloads/", NULL);
    _exit(1);
  }
  int status = 0;
  waitpid(pid, &status, 0);
  chard_clip_log("CHARD: staged %s into ChromeOS Downloads (status %d)", path, status);
  return status == 0;
}

static void chard_percent_encode(const char* in, char* out, size_t outsz) {
  size_t o = 0;
  static const char hex[] = "0123456789ABCDEF";
  for (size_t i = 0; in[i] && o + 1 < outsz; i++) {
    unsigned char c = (unsigned char)in[i];
    if (c == '/' || c == '-' || c == '_' || c == '.' ||
        (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') ||
        (c >= '0' && c <= '9')) {
      out[o++] = (char)c;
    } else if (o + 3 <= outsz) {
      out[o++] = '%';
      out[o++] = hex[c >> 4];
      out[o++] = hex[c & 0xF];
    }
  }
  out[o] = '\0';
}

static void chard_line_to_path(const char* line, char* out, size_t outsz) {
  const char* p = line;
  while (*p == ' ' || *p == '\t' || *p == '\r') p++;
  if (!strncmp(p, "file://", 7)) p += 7;
  size_t o = 0;
  while (*p && o + 1 < outsz) {
    if (p[0] == '%' && p[1] && p[2]) {
      int hi = p[1], lo = p[2], v = -1;
      if ((hi >= '0' && hi <= '9') || (hi >= 'a' && hi <= 'f') ||
          (hi >= 'A' && hi <= 'F')) {
        v = (hi <= '9') ? hi - '0' : (hi <= 'f' ? hi - 'a' + 10 : hi - 'A' + 10);
        if ((lo >= '0' && lo <= '9') || (lo >= 'a' && lo <= 'f') ||
            (lo >= 'A' && lo <= 'F'))
          v = v * 16 +
              ((lo <= '9') ? lo - '0' : (lo <= 'f' ? lo - 'a' + 10 : lo - 'A' + 10));
        else v = -1;
      }
      if (v >= 0) { out[o++] = (char)v; p += 3; continue; }
    }
    out[o++] = *p++;
  }
  out[o] = '\0';
}

static void chard_path_to_arc_uri(const char* path, char* out, size_t outsz) {
  static const char kDownloads[] = "/home/chronos/user/MyFiles/Downloads/";
  static const char kMyFiles[] = "/home/chronos/user/MyFiles/";
  static const char kMnt[] = "/mnt/chromeos/MyFiles/";
  if (!strncmp(path, kDownloads, sizeof(kDownloads) - 1))
    snprintf(out, outsz,
             "content://org.chromium.arc.volumeprovider/download/%s",
             path + sizeof(kDownloads) - 1);
  else if (!strncmp(path, kMyFiles, sizeof(kMyFiles) - 1))
    snprintf(out, outsz,
             "content://org.chromium.arc.volumeprovider/MyFiles/%s",
             path + sizeof(kMyFiles) - 1);
  else if (!strncmp(path, kMnt, sizeof(kMnt) - 1))
    snprintf(out, outsz,
             "content://org.chromium.arc.volumeprovider/MyFiles/%s",
             path + sizeof(kMnt) - 1);
  else
    snprintf(out, outsz, "file://%s", path);
}

static size_t chard_utf16_le(const char* in, size_t len, char* out, size_t outsz) {
  size_t o = 0;
  for (size_t i = 0; i < len && o + 2 <= outsz; i++) {
    out[o++] = in[i];
    out[o++] = 0;
  }
  return o;
}

static size_t chard_build_host_file_payload(struct sl_context* ctx,
                                           const char* data, size_t len,
                                           char* out, size_t outsz) {
  if (!data || !len) return 0;
  static char paths[64][2048];
  int npaths = 0;
  size_t i = 0;
  while (i < len && npaths < 64) {
    while (i < len && (data[i] == '\r' || data[i] == '\n' || data[i] == ' ')) i++;
    if (i >= len) break;
    size_t j = i;
    while (j < len && data[j] != '\r' && data[j] != '\n') j++;
    char line[2200];
    size_t l = j - i;
    if (l > sizeof(line) - 1) l = sizeof(line) - 1;
    memcpy(line, data + i, l);
    line[l] = '\0';
    i = j;
    if (l == 4 && memcmp(line, "copy", 4) == 0) continue;
    if (l == 3 && memcmp(line, "cut", 3) == 0) continue;
    if (l < 2) continue;
    if (line[0] != '/' && memcmp(line, "file://", 7) != 0) continue;
    chard_line_to_path(line, paths[npaths], sizeof(paths[npaths]));
    if (!paths[npaths][0]) continue;
    chard_clip_log("CHARD: Chard copy contains %s", paths[npaths]);
    npaths++;
  }
  if (!npaths) return 0;

  int mode = chard_host_clip_mode();

  if (ctx->selection_source_transform == 2 || mode == 2) {
    size_t o = 0;
    for (int k = 0; k < npaths && o + strlen(paths[k]) + 1 < outsz; k++) {
      memcpy(out + o, paths[k], strlen(paths[k]));
      o += strlen(paths[k]);
      out[o++] = '\n';
    }
    return o;
  }

  static char utf8[32768];
  size_t o = 0;
  const char prefix[] = "content://org.chromium.arc.volumeprovider/";
  for (int k = 0; k < npaths && o + 300 < sizeof(utf8); k++) {
    if (!chard_stage_to_downloads(paths[k])) continue;
    static const char kDownloads[] = "/home/chronos/user/MyFiles/Downloads/";
    if (strncmp(paths[k], kDownloads, sizeof(kDownloads) - 1) != 0) {
      const char* base = strrchr(paths[k], '/');
      if (base) {
        char staged[2100];
        snprintf(staged, sizeof staged, "%s%s", kDownloads, base + 1);
        memcpy(paths[k], staged, strlen(staged) + 1);
      }
    }
    char uri[2304];
    chard_path_to_arc_uri(paths[k], uri, sizeof uri);
    if (!strncmp(uri, prefix, sizeof(prefix) - 1)) {
      char enc[2400];
      size_t plen = sizeof(prefix) - 1;
      memcpy(utf8 + o, prefix, plen);
      o += plen;
      chard_percent_encode(uri + plen, enc, sizeof enc);
      memcpy(utf8 + o, enc, strlen(enc));
      o += strlen(enc);
    } else {
      memcpy(utf8 + o, uri, strlen(uri));
      o += strlen(uri);
    }
    if (mode == 1) { utf8[o++] = '\r'; utf8[o++] = '\n'; }
    else           { utf8[o++] = '\n'; }
  }
  if (mode == 1) return chard_utf16_le(utf8, o, out, outsz);
  if (o > outsz) o = outsz;
  memcpy(out, utf8, o);
  return (int)o;
}
"""

OFFER_OLD = """static void sl_internal_data_offer_offer(void* data,
                                         struct wl_data_offer* data_offer,
                                         const char* type) {
  TRACE_EVENT("other", "sl_internal_data_offer_offer");
  struct sl_data_offer* host = static_cast<sl_data_offer*>(data);
  xcb_intern_atom_cookie_t* cookie = static_cast<xcb_intern_atom_cookie_t*>(
      wl_array_add(&host->cookies, sizeof(xcb_intern_atom_cookie_t)));
  *cookie = xcb_intern_atom(host->ctx->connection, 0, strlen(type), type);
}"""

OFFER_NEW = """static void sl_internal_data_offer_offer(void* data,
                                         struct wl_data_offer* data_offer,
                                         const char* type) {
  TRACE_EVENT("other", "sl_internal_data_offer_offer");
  struct sl_data_offer* host = static_cast<sl_data_offer*>(data);
  xcb_intern_atom_cookie_t* cookie = static_cast<xcb_intern_atom_cookie_t*>(
      wl_array_add(&host->cookies, sizeof(xcb_intern_atom_cookie_t)));
  *cookie = xcb_intern_atom(host->ctx->connection, 0, strlen(type), type);
  host->mime_types.push_back(type);
  chard_clip_log("CHARD: host offers mime: %s", type);

  if (strcmp(type, "text/uri-list") == 0 ||
      strcmp(type, "application/x-arc-uri-list") == 0) {
    host->ctx->host_offers_uri_list = 1;
    snprintf(host->ctx->host_uri_list_mime,
             sizeof(host->ctx->host_uri_list_mime), "%s", type);
    chard_clip_log("CHARD: host offers a uri-list (%s)", type);
  }

  if (host->ctx->host_offers_uri_list &&
      host->ctx->selection_data_offer == host) {
    chard_advertise_file_targets(host->ctx, host);
    chard_prefetch_selection(host->ctx);
  }
}"""

DATAOFFER_OLD = """  struct sl_data_offer* host_data_offer = new sl_data_offer();

  host_data_offer->ctx = ctx;
  host_data_offer->internal = data_offer;"""

DATAOFFER_NEW = """  struct sl_data_offer* host_data_offer = new sl_data_offer();

  ctx->host_offers_uri_list = 0;
  ctx->host_uri_list_mime[0] = '\\0';
  chard_clear_cache(ctx);

  host_data_offer->ctx = ctx;
  host_data_offer->internal = data_offer;"""

SETSEL_OLD = """      if (reply) {
        (reinterpret_cast<xcb_atom_t*>(data_offer->atoms.data))[i + 2] =
            reply->atom;
        free(reply);
      }
    }

    xcb_set_selection_owner(ctx->connection, ctx->selection_window,"""

SETSEL_NEW = """      if (reply) {
        (reinterpret_cast<xcb_atom_t*>(data_offer->atoms.data))[i + 2] =
            reply->atom;
        free(reply);
      }
    }

    if (ctx->mirrored_to_host &&
        (long)time(nullptr) - ctx->mirrored_time < 30 &&
        ctx->selection_owner != XCB_WINDOW_NONE &&
        ctx->selection_owner != ctx->selection_window) {
      chard_clip_log(
          "CHARD: host echo without a uri-list; leaving the Chard clipboard "
          "with its owner 0x%x", ctx->selection_owner);
      return;
    }

    {
      xcb_atom_t* list = reinterpret_cast<xcb_atom_t*>(data_offer->atoms.data);
      size_t total = data_offer->atoms.size / sizeof(xcb_atom_t);
      size_t kept = 0;
      for (size_t k = 0; k < total; k++)
        if (list[k]) list[kept++] = list[k];
      data_offer->atoms.size = kept * sizeof(xcb_atom_t);
    }

    if (ctx->host_offers_uri_list) {
      chard_advertise_file_targets(ctx, data_offer);
      chard_clip_log("CHARD: selection set with %d host mime(s), file targets added",
                     atoms);
    }

    xcb_set_selection_owner(ctx->connection, ctx->selection_window,"""

SEND_OLD = """static void sl_send_data(struct sl_context* ctx, xcb_atom_t data_type) {
  TRACE_EVENT("other", "sl_send_data");
  int rv, fd_to_receive, fd_to_wayland;"""

SEND_NEW = """static void sl_send_data(struct sl_context* ctx, xcb_atom_t data_type) {
  TRACE_EVENT("other", "sl_send_data");
  int rv, fd_to_receive, fd_to_wayland;

  if (ctx->chard_clip_cached) {
    static char chard_reply[33000];
    int chard_len =
        chard_cache_payload(ctx, data_type, chard_reply, sizeof(chard_reply));
    if (chard_len >= 0) {
      xcb_change_property(ctx->connection, XCB_PROP_MODE_REPLACE,
                          ctx->selection_request.requestor,
                          ctx->selection_request.property, data_type,
                          8, chard_len, chard_reply);
      sl_send_selection_notify(ctx, ctx->selection_request.property);
      xcb_flush(ctx->connection);
      return;
    }
  }

  const char* chard_host_mime = nullptr;
  ctx->selection_copy_prefix = 0;
  ctx->selection_file_target = 0;
  if (chard_is_file_target(ctx, data_type)) {
    ctx->selection_file_target = 1;
    chard_host_mime = ctx->host_offers_uri_list && ctx->host_uri_list_mime[0]
                          ? ctx->host_uri_list_mime
                          : "text/uri-list";
    if (data_type == ctx->atoms[ATOM_GNOME_COPIED_FILES].value)
      ctx->selection_copy_prefix = 1;
  }"""

NAME_OLD = """  // We will need the name of this atom later to tell the wayland server what
  // type of data to send us, so start the request now.
  xcb_get_atom_name_cookie_t atom_name_cookie =
      xcb_get_atom_name(ctx->connection, data_type);"""

NAME_NEW = """

  char chard_mime_name[64] = {0};
  if (chard_host_mime) {
    snprintf(chard_mime_name, sizeof(chard_mime_name), "%s", chard_host_mime);
  }
  xcb_get_atom_name_cookie_t atom_name_cookie =
      xcb_get_atom_name(ctx->connection, data_type);"""

RECV_OLD = """  xcb_get_atom_name_reply_t* atom_name_reply =
      xcb_get_atom_name_reply(ctx->connection, atom_name_cookie, nullptr);
  if (atom_name_reply) {"""

RECV_NEW = """  if (chard_host_mime) {

    ctx->selection_data_offer_receive_fd = fd_to_receive;
    wl_data_offer_receive(ctx->selection_data_offer->internal, chard_mime_name,
                          fd_to_wayland);

    ctx->selection_event_source.reset(wl_event_loop_add_fd(
        wl_display_get_event_loop(ctx->host_display),
        ctx->selection_data_offer_receive_fd, WL_EVENT_READABLE,
        sl_handle_selection_fd_readable, ctx));
    return;
  }

  xcb_get_atom_name_reply_t* atom_name_reply =
      xcb_get_atom_name_reply(ctx->connection, atom_name_cookie, nullptr);
  if (atom_name_reply) {"""

PREFETCH_OLD = """  sl_set_selection(ctx, host_data_offer);
}"""

PREFETCH_NEW = """  sl_set_selection(ctx, host_data_offer);

  chard_prefetch_selection(ctx);
}"""

DATA_OLD = """static void sl_send_selection_data(struct sl_context* ctx) {
  assert(!ctx->selection_data_ack_pending);
  xcb_change_property("""

DATA_NEW = """static void sl_send_selection_data(struct sl_context* ctx) {
  assert(!ctx->selection_data_ack_pending);

  if (ctx->selection_file_target && ctx->selection_data.data &&
      ctx->selection_data.size &&
      chard_looks_like_paths((char*)ctx->selection_data.data,
                             ctx->selection_data.size)) {
    chard_normalise((char*)ctx->selection_data.data, ctx->selection_data.alloc,
                    &ctx->selection_data.size);
    if (!ctx->selection_incremental_transfer) chard_cache_store(ctx);
    if (ctx->selection_copy_prefix) chard_prepend_copy(ctx);
  }

  xcb_change_property("""

TARGETS_OLD = """    if (ctx->selection_data_device && ctx->default_seat) {
      wl_data_device_set_selection(ctx->selection_data_device,
                                   data_source->internal,
                                   ctx->default_seat->seat->last_serial);
    }"""

TARGETS_NEW = """

    ctx->selection_source_file_copy = 0;
    ctx->selection_source_gnome_atom = 0;
    ctx->selection_source_uri_atom = 0;
    for (i = 0; i < reply->value_len; i++) {
      if (value[i] == ctx->atoms[ATOM_GNOME_COPIED_FILES].value)
        ctx->selection_source_gnome_atom = value[i];
      else if (value[i] == ctx->atoms[ATOM_URI_LIST].value)
        ctx->selection_source_uri_atom = value[i];
    }
    ctx->mirrored_to_host = 1;
    ctx->mirrored_time = (long)time(nullptr);
    if (ctx->selection_source_gnome_atom || ctx->selection_source_uri_atom) {
      ctx->selection_source_file_copy = 1;
      wl_data_source_offer(data_source->internal, "chromium/x-file-system-files");
      wl_data_source_offer(data_source->internal, "application/x-arc-uri-list");
      chard_clip_log("CHARD: mirroring a Chard file copy to the host");
    }

    if (ctx->selection_data_device && ctx->default_seat) {
      wl_data_device_set_selection(ctx->selection_data_device,
                                   data_source->internal,
                                   ctx->default_seat->seat->last_serial);
    }"""

SENDX_OLD = """  struct sl_data_source* host = static_cast<sl_data_source*>(data);
  struct sl_context* ctx = host->ctx;

  xcb_intern_atom_cookie_t cookie =
      xcb_intern_atom(ctx->connection, false, strlen(mime_type), mime_type);"""

SENDX_NEW = """  struct sl_data_source* host = static_cast<sl_data_source*>(data);
  struct sl_context* ctx = host->ctx;

  chard_clip_log("CHARD: host asked for clipboard mime: %s", mime_type);

  xcb_intern_atom_cookie_t cookie;
  ctx->selection_source_transform = 0;
  if (ctx->selection_source_file_copy &&
      (strcmp(mime_type, "chromium/x-file-system-files") == 0 ||
       strcmp(mime_type, "application/x-arc-uri-list") == 0 ||
       strcmp(mime_type, "text/uri-list") == 0)) {
    ctx->selection_source_transform =
        (strcmp(mime_type, "chromium/x-file-system-files") == 0) ? 2 : 1;
    snprintf(ctx->selection_source_mime, sizeof(ctx->selection_source_mime),
             "%s", mime_type);
    const char* real_atom = ctx->selection_source_gnome_atom
                                ? "x-special/gnome-copied-files"
                                : "text/uri-list";
    cookie = xcb_intern_atom(ctx->connection, 0, strlen(real_atom), real_atom);
  } else {
    cookie = xcb_intern_atom(ctx->connection, false, strlen(mime_type),
                             mime_type);
  }"""

WRITABLE_OLD = """static int sl_handle_selection_fd_writable(int fd, uint32_t mask, void* data) {
  struct sl_context* ctx = static_cast<sl_context*>(data);
  int bytes, bytes_left;"""

WRITABLE_NEW = """static int sl_handle_selection_fd_writable(int fd, uint32_t mask, void* data) {
  struct sl_context* ctx = static_cast<sl_context*>(data);
  int bytes, bytes_left;

  if (ctx->selection_source_transform && ctx->selection_property_reply) {
    unsigned char* value = static_cast<unsigned char*>(
        xcb_get_property_value(ctx->selection_property_reply));
    int total = xcb_get_property_value_length(ctx->selection_property_reply);
    static char chard_out[33000];
    size_t out_len = chard_build_host_file_payload(ctx, (const char*)value,
                                                  (size_t)total, chard_out,
                                                  sizeof(chard_out));
    chard_clip_log("CHARD: sending %s to the host (%zu bytes)",
                   ctx->selection_source_mime, out_len);
    size_t off = 0;
    while (off < out_len) {
      int w = write(fd, chard_out + off, out_len - off);
      if (w <= 0) break;
      off += (size_t)w;
    }
    free(ctx->selection_property_reply);
    ctx->selection_property_reply = nullptr;
    ctx->selection_source_transform = 0;
    if (ctx->selection_send_event_source) ctx->selection_send_event_source.reset();
    close(fd);
    ctx->selection_data_source_send_fd = -1;
    sl_process_data_source_send_pending_list(ctx);
    return 1;
  }"""

REQLOG_OLD = """static void sl_handle_selection_request(struct sl_context* ctx,
                                        xcb_selection_request_event_t* event) {
  ctx->selection_request = *event;
  ctx->selection_incremental_transfer = 0;"""

REQLOG_NEW = """static void sl_handle_selection_request(struct sl_context* ctx,
                                        xcb_selection_request_event_t* event) {
  ctx->selection_request = *event;
  ctx->selection_incremental_transfer = 0;

  chard_clip_log("CHARD: X clipboard request from 0x%x for %s",
                 event->requestor, chard_atom_name(ctx, event->target));"""

NULLSEL_OLD = """    if (!data_offer) {
      if (ctx->selection_owner == ctx->selection_window) {"""

NULLSEL_NEW = """    if (!data_offer) {

      if (ctx->selection_owner != XCB_WINDOW_NONE &&
          ctx->selection_owner != ctx->selection_window) {
        chard_clip_log("CHARD: host selection cleared, keeping Chard clipboard 0x%x",
                       ctx->selection_owner);
        return;
      }
      if (ctx->selection_owner == ctx->selection_window) {"""

HDR_OLD = """struct sl_data_offer {
  struct sl_context* ctx;
  struct wl_data_offer* internal;
  struct wl_array atoms;    // Contains xcb_atom_t
  struct wl_array cookies;  // Contains xcb_intern_atom_cookie_t
};"""

HDR_NEW = """struct sl_data_offer {
  struct sl_context* ctx;
  struct wl_data_offer* internal;
  struct wl_array atoms;
  struct wl_array cookies;

  std::vector<std::string> mime_types;
};"""

HELPER_OLD = """static void sl_send_selection_notify(struct sl_context* ctx,
                                     xcb_atom_t property);"""

HELPER_NEW = """
static std::string chard_pick_host_mime(struct sl_context* ctx,
                                        const char* requested) {
  if (!ctx->selection_data_offer) return std::string();
  const std::vector<std::string>& types = ctx->selection_data_offer->mime_types;
  for (const std::string& m : types)
    if (m == requested) return m;

  if (!strncmp(requested, "text/plain", 10) ||
      strcmp(requested, "UTF8_STRING") == 0) {
    for (const std::string& m : types)
      if (m.compare(0, 10, "text/plain") == 0 || m == "UTF8_STRING") return m;
  }
  if (!strncmp(requested, "text/html", 9)) {
    for (const std::string& m : types)
      if (m.compare(0, 9, "text/html") == 0) return m;
  }
  if (!strncmp(requested, "text/uri-list", 13)) {
    for (const std::string& m : types)
      if (m == "text/uri-list" || m == "application/x-arc-uri-list") return m;
  }
  return std::string();
}

static void sl_send_selection_notify(struct sl_context* ctx,
                                     xcb_atom_t property);"""

LOOP_OLD = """    int atoms = data_offer->cookies.size / sizeof(xcb_intern_atom_cookie_t);
    wl_array_add(&data_offer->atoms, sizeof(xcb_atom_t) * (atoms + 2));
    (reinterpret_cast<xcb_atom_t*>(data_offer->atoms.data))[0] =
        ctx->atoms[ATOM_TARGETS].value;
    (reinterpret_cast<xcb_atom_t*>(data_offer->atoms.data))[1] =
        ctx->atoms[ATOM_TIMESTAMP].value;
    for (int i = 0; i < atoms; i++) {
      xcb_intern_atom_cookie_t cookie =
          (reinterpret_cast<xcb_intern_atom_cookie_t*>(
              data_offer->cookies.data))[i];
      xcb_intern_atom_reply_t* reply =
          xcb_intern_atom_reply(ctx->connection, cookie, nullptr);
      if (reply) {
        (reinterpret_cast<xcb_atom_t*>(data_offer->atoms.data))[i + 2] =
            reply->atom;
        free(reply);
      }
    }"""

LOOP_NEW = """    wl_array_add(&data_offer->atoms, sizeof(xcb_atom_t) * 2);
    reinterpret_cast<xcb_atom_t*>(data_offer->atoms.data)[0] =
        ctx->atoms[ATOM_TARGETS].value;
    reinterpret_cast<xcb_atom_t*>(data_offer->atoms.data)[1] =
        ctx->atoms[ATOM_TIMESTAMP].value;

    for (const std::string& mime : data_offer->mime_types) {
      xcb_generic_error_t* err = nullptr;
      xcb_intern_atom_reply_t* reply = xcb_intern_atom_reply(
          ctx->connection,
          xcb_intern_atom(ctx->connection, 0, mime.size(), mime.c_str()), &err);
      if (!reply) continue;
      xcb_atom_t* list = reinterpret_cast<xcb_atom_t*>(data_offer->atoms.data);
      size_t count = data_offer->atoms.size / sizeof(xcb_atom_t);
      int dup = 0;
      for (size_t k = 0; k < count; k++)
        if (list[k] == reply->atom) { dup = 1; break; }
      if (!dup) {
        wl_array_add(&data_offer->atoms, sizeof(xcb_atom_t));
        reinterpret_cast<xcb_atom_t*>(data_offer->atoms.data)[
            data_offer->atoms.size / sizeof(xcb_atom_t) - 1] = reply->atom;
      }
      free(reply);
    }

    int text_offered = 0;
    for (const std::string& mime : data_offer->mime_types) {
      if (mime.compare(0, 10, "text/plain") == 0 || mime == "UTF8_STRING") {
        text_offered = 1;
        break;
      }
    }
    if (text_offered) {
      const xcb_atom_t aliases[] = {ctx->atoms[ATOM_UTF8_STRING].value,
                                    XCB_ATOM_STRING};
      for (xcb_atom_t a : aliases) {
        if (!a) continue;
        xcb_atom_t* list = reinterpret_cast<xcb_atom_t*>(data_offer->atoms.data);
        size_t count = data_offer->atoms.size / sizeof(xcb_atom_t);
        int dup = 0;
        for (size_t k = 0; k < count; k++)
          if (list[k] == a) { dup = 1; break; }
        if (dup) continue;
        wl_array_add(&data_offer->atoms, sizeof(xcb_atom_t));
        reinterpret_cast<xcb_atom_t*>(data_offer->atoms.data)[
            data_offer->atoms.size / sizeof(xcb_atom_t) - 1] = a;
      }
    }"""

LOGFIX_OLD = """      chard_clip_log("CHARD: selection set with %d host mime(s), file targets added",
                     atoms);"""

LOGFIX_NEW = """      chard_clip_log("CHARD: selection set with %zu host mime(s), file targets added",
                     data_offer->mime_types.size());"""

RECVN_OLD = """    ctx->selection_data_offer_receive_fd = fd_to_receive;
    char* name = sl_copy_atom_name(atom_name_reply);
    wl_data_offer_receive(ctx->selection_data_offer->internal, name,
                          fd_to_wayland);"""

RECVN_NEW = """    ctx->selection_data_offer_receive_fd = fd_to_receive;
    char* name = sl_copy_atom_name(atom_name_reply);

    std::string chard_picked = chard_pick_host_mime(ctx, name);
    if (ctx->selection_source_file_copy &&
        (strcmp(name, "text/uri-list") == 0 ||
         strcmp(name, "application/x-arc-uri-list") == 0)) {
      ctx->selection_source_transform = 1;
    }
    if (!chard_picked.empty()) {
      if (chard_picked != name)
        chard_clip_log("CHARD: mapping X target %s to host mime %s", name,
                       chard_picked.c_str());
      wl_data_offer_receive(ctx->selection_data_offer->internal,
                            chard_picked.c_str(), fd_to_wayland);
    } else {
      wl_data_offer_receive(ctx->selection_data_offer->internal, name,
                            fd_to_wayland);
    }"""

def patch(path, old, new, label):
    if not path.exists():
        print("  %s: %s not found" % (label, path))
        return False
    text = path.read_text()
    if new in text:
        print("  %s: already applied" % label)
        return True
    if old in text:
        path.write_text(text.replace(old, new, 1))
        print("  %s: applied" % label)
        return True
    print("  %s: anchor not found" % label)
    return False

def main():
    ctx_h = SOMMELIER_ROOT / "sommelier-ctx.h"
    ctx_cc = SOMMELIER_ROOT / "sommelier-ctx.cc"
    main_cc = SOMMELIER_ROOT / "sommelier.cc"

    patch(Path(str(SOMMELIER_ROOT) + "/sommelier.h"), HDR_OLD, HDR_NEW, "data offer mime list")
    patch(ctx_h, ENUM_OLD, ENUM_NEW, "clipboard atom enum")
    patch(ctx_h, FIELDS_OLD, FIELDS_NEW, "clipboard context fields")
    patch(ctx_cc, NAMES_OLD, NAMES_NEW, "clipboard atom names")

    text = main_cc.read_text()
    if "chard_clip_log" not in text:
        anchor = "static void sl_set_selection(struct sl_context* ctx,"
        if anchor in text:
            main_cc.write_text(text.replace(anchor, HELPERS + "\n" + anchor, 1))
            print("  clipboard helpers: added")
        else:
            print("  clipboard helpers: anchor not found")

    patch(main_cc, OFFER_OLD, OFFER_NEW, "uri-list detection + late offers")
    patch(main_cc, DATAOFFER_OLD, DATAOFFER_NEW, "reset state on new offer")
    patch(main_cc, SETSEL_OLD, SETSEL_NEW, "advertise GNOME targets")
    patch(main_cc, PREFETCH_OLD, PREFETCH_NEW, "eager prefetch")
    patch(main_cc, SEND_OLD, SEND_NEW, "sl_send_data cache + host mime")
    patch(main_cc, NAME_OLD, NAME_NEW, "atom name lookup")
    patch(main_cc, RECV_OLD, RECV_NEW, "data receive")
    patch(main_cc, DATA_OLD, DATA_NEW, "selection payload rewrite")
    patch(main_cc, TARGETS_OLD, TARGETS_NEW, "host file mimes (Chard->Ash)")
    patch(main_cc, SENDX_OLD, SENDX_NEW, "host mime interception")
    patch(main_cc, WRITABLE_OLD, WRITABLE_NEW, "host payload transform")
    patch(main_cc, REQLOG_OLD, REQLOG_NEW, "log X clipboard requests")
    patch(main_cc, NULLSEL_OLD, NULLSEL_NEW, "protect Chard-owned clipboard")
    patch(main_cc, HELPER_OLD, HELPER_NEW, "mime picker helper")
    patch(main_cc, LOOP_OLD, LOOP_NEW, "reliable TARGETS (synchronous interns)")
    patch(main_cc, LOGFIX_OLD, LOGFIX_NEW, "log mime count")
    patch(main_cc, RECVN_OLD, RECVN_NEW, "host mime mapping for text targets")

if __name__ == "__main__":
    main()
CLIPEOF
echo "Installing clipboard tools..."
cat > /tmp/chard_clip_probe.c << 'PROBEEOF'
#include <X11/Xlib.h>
#include <X11/Xatom.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

static const char *kTargets[] = {"TARGETS", "TIMESTAMP", "text/uri-list",
                                 "x-special/gnome-copied-files",
                                 "application/x-clipboard-uri",
                                 "application/x-clipboard-target",
                                 "application/x-clipboard-info",
                                 "application/x-arc-uri-list",
                                 "text/plain;charset=utf-8", "text/plain",
                                 "UTF8_STRING", "image/png", NULL};

int main(int argc, char **argv) {
  setvbuf(stdout, NULL, _IONBF, 0);
  const char *sel = (argc > 1) ? argv[1] : "CLIPBOARD";

  Display *d = XOpenDisplay(NULL);
  if (!d) { printf("chard_clip_probe: cannot open display\n"); return 1; }

  Window req = XCreateSimpleWindow(d, DefaultRootWindow(d), 0, 0, 1, 1, 0, 0, 0);
  XSelectInput(d, req, PropertyChangeMask);

  Atom SEL = XInternAtom(d, sel, False);
  Atom PROP = XInternAtom(d, "CHARD_CLIP_PROBE", False);

  Window owner = XGetSelectionOwner(d, SEL);
  printf("selection %s owner = 0x%lx\n", sel, owner);
  if (owner == None) { printf("nobody owns the selection\n"); return 0; }

  for (int i = 0; kTargets[i]; i++) {
    Atom t = XInternAtom(d, kTargets[i], False);
    XDeleteProperty(d, req, PROP);
    XFlush(d);
    XConvertSelection(d, SEL, t, PROP, req, CurrentTime);

    XEvent ev;
    int got = 0;
    for (int k = 0; k < 120 && !got; k++) {
      while (XPending(d)) {
        XNextEvent(d, &ev);
        if (ev.type == SelectionNotify) { got = 1; break; }
      }
      if (!got) usleep(25000);
    }
    if (!got) { printf("  %-34s <no reply>\n", kTargets[i]); continue; }
    if (ev.xselection.property == None) {
      printf("  %-34s not offered\n", kTargets[i]);
      continue;
    }

    Atom actual_type;
    int actual_format;
    unsigned long nitems, bytes_after;
    unsigned char *data = NULL;
    if (XGetWindowProperty(d, req, ev.xselection.property, 0, 100000, False,
                           AnyPropertyType, &actual_type, &actual_format, &nitems,
                           &bytes_after, &data) != Success) {
      printf("  %-34s <read failed>\n", kTargets[i]);
      continue;
    }

    if (actual_type == XA_ATOM && actual_format == 32) {
      printf("  %-34s %lu target(s):\n", kTargets[i], nitems);
      unsigned long *atoms = (unsigned long *)data;
      for (unsigned long k = 0; k < nitems; k++) {
        char *nm = atoms[k] ? XGetAtomName(d, (Atom)atoms[k]) : NULL;
        printf("      %s\n", nm ? nm : "<invalid atom>");
        if (nm) XFree(nm);
      }
    } else if (data) {
      size_t bytes = (size_t)nitems;
      if (actual_format == 16) bytes = nitems * 2;
      if (actual_format == 32) bytes = nitems * 4;
      printf("  %-34s %zu byte(s): ", kTargets[i], bytes);
      int lim = (int)(bytes > 400 ? 400 : bytes);
      printf("\"%.*s\"\n", lim, (char *)data);
      if (bytes > 400) printf("      ... (%zu more bytes)\n", bytes - 400);
    } else {
      printf("  %-34s <empty>\n", kTargets[i]);
    }
    XFree(data);
    usleep(250000);
  }

  XCloseDisplay(d);
  return 0;
}
PROBEEOF
gcc -o /tmp/chard_clip_probe /tmp/chard_clip_probe.c -lX11 && sudo -n cp /tmp/chard_clip_probe /bin/chard_clip_probe && sudo -n chmod 755 /bin/chard_clip_probe && echo "  /bin/chard_clip_probe installed" || echo "  probe build failed"
cat > /tmp/chard_clip_copy.c << 'COPYEOF'
#include <X11/Xlib.h>
#include <X11/Xatom.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/stat.h>

static char uris[8192];
static char gnome[8300];
static unsigned long targets[12];
static int ntargets = 0;
static Atom A_TARGETS, A_TS, A_GNOME, A_URI, A_GURI, A_GTGT, A_GINFO, A_UTF8;

int main(int argc, char** argv) {
  setvbuf(stdout, NULL, _IONBF, 0);
  if (argc < 2) { printf("usage: chard_clip_copy <file> [file...]\n"); return 1; }

  Display* d = XOpenDisplay(NULL);
  if (!d) { printf("cannot open display\n"); return 1; }

  Window w = XCreateSimpleWindow(d, DefaultRootWindow(d), 0, 0, 1, 1, 0, 0, 0);
  XSelectInput(d, w, PropertyChangeMask);

  A_TARGETS = XInternAtom(d, "TARGETS", False);
  A_TS      = XInternAtom(d, "TIMESTAMP", False);
  A_GNOME   = XInternAtom(d, "x-special/gnome-copied-files", False);
  A_URI     = XInternAtom(d, "text/uri-list", False);
  A_GURI    = XInternAtom(d, "application/x-clipboard-uri", False);
  A_GTGT    = XInternAtom(d, "application/x-clipboard-target", False);
  A_GINFO   = XInternAtom(d, "application/x-clipboard-info", False);
  A_UTF8    = XInternAtom(d, "UTF8_STRING", False);

  strcpy(gnome, "copy\n");
  for (int i = 1; i < argc; i++) {
    struct stat st;
    if (stat(argv[i], &st) != 0) { printf("not found: %s\n", argv[i]); continue; }
    char line[2048];
    if (argv[i][0] == '/') snprintf(line, sizeof line, "file://%s", argv[i]);
    else snprintf(line, sizeof line, "file://%s/%s", getenv("HOME") ? getenv("HOME") : "", argv[i]);
    if (strlen(uris) + strlen(line) + 2 < sizeof(uris)) {
      strcat(uris, line); strcat(uris, "\n");
    }
    if (strlen(gnome) + strlen(line) + 1 < sizeof(gnome)) {
      strcat(gnome, line + 7); strcat(gnome, "\n");
    }
    printf("copy: %s\n", line + 7);
  }

  if (!uris[0]) { printf("nothing to copy\n"); return 1; }

  targets[ntargets++] = (unsigned long)A_TARGETS;
  targets[ntargets++] = (unsigned long)A_TS;
  targets[ntargets++] = (unsigned long)A_GNOME;
  targets[ntargets++] = (unsigned long)A_URI;
  targets[ntargets++] = (unsigned long)A_GURI;
  targets[ntargets++] = (unsigned long)A_GTGT;
  targets[ntargets++] = (unsigned long)A_GINFO;
  targets[ntargets++] = (unsigned long)A_UTF8;

  XSetSelectionOwner(d, XInternAtom(d, "CLIPBOARD", False), w, CurrentTime);

  while (1) {
    XEvent ev;
    XNextEvent(d, &ev);
    if (ev.type != SelectionRequest) continue;
    XSelectionRequestEvent* r = &ev.xselectionrequest;
    Atom prop = r->property;
    if (r->target == A_TARGETS) {
      XChangeProperty(d, r->requestor, prop, XA_ATOM, 32, PropModeReplace,
                      (unsigned char*)targets, ntargets);
    } else if (r->target == A_GNOME) {
      XChangeProperty(d, r->requestor, prop, XA_STRING, 8, PropModeReplace,
                      (unsigned char*)gnome, (int)strlen(gnome));
    } else if (r->target == A_URI || r->target == A_GURI || r->target == A_UTF8) {
      XChangeProperty(d, r->requestor, prop, XA_STRING, 8, PropModeReplace,
                      (unsigned char*)uris, (int)strlen(uris));
    } else if (r->target == A_GTGT) {
      char dir[2048];
      char* slash = strrchr(uris, '/');
      if (slash) {
        size_t n = (size_t)(slash - uris);
        if (n >= sizeof(dir)) n = sizeof(dir) - 1;
        memcpy(dir, uris, n);
        dir[n] = '\0';
      } else dir[0] = '\0';
      XChangeProperty(d, r->requestor, prop, XA_STRING, 8, PropModeReplace,
                      (unsigned char*)dir, (int)strlen(dir));
    } else if (r->target == A_GINFO) {
      const char* info = "mime-type: application/octet-stream\nfile-size: 0";
      XChangeProperty(d, r->requestor, prop, XA_STRING, 8, PropModeReplace,
                      (unsigned char*)info, (int)strlen(info));
    } else {
      prop = None;
    }
    XSelectionEvent sn;
    memset(&sn, 0, sizeof sn);
    sn.type = SelectionNotify;
    sn.selection = r->selection;
    sn.target = r->target;
    sn.property = prop;
    sn.time = r->time;
    XSendEvent(d, r->requestor, False, 0, (XEvent*)&sn);
    XFlush(d);
  }
  return 0;
}
COPYEOF
gcc -o /tmp/chard_clip_copy /tmp/chard_clip_copy.c -lX11 && sudo -n cp /tmp/chard_clip_copy /bin/chard_clip_copy && sudo -n chmod 755 /bin/chard_clip_copy && echo "  /bin/chard_clip_copy installed" || echo "  clip_copy build failed"
cat > /tmp/chard_clipd.c << 'CLIPDEOF'
#include <X11/Xlib.h>
#include <X11/Xatom.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/stat.h>
#include <limits.h>

#define MAXF 64
#define BUFSZ 16384

static Display *dpy;
static Window self;
static Atom A_CLIP, A_TGT, A_TS, A_URI, A_GNOME, A_GURI, A_GTGT, A_GINFO,
            A_PLAIN, A_UTF8;
static Atom targets[10];
static int ntargets;

static char paths[MAXF][PATH_MAX];
static int npaths;
static char buf_uri[BUFSZ];
static char buf_gnome[BUFSZ];
static char buf_info[BUFSZ];

static void serve(Display *d, Window w, Atom prop, Atom type, int fmt,
                  const void *data, int n) {
  XChangeProperty(d, w, prop, type, fmt, PropModeReplace,
                  (const unsigned char *)data, n);
}

static void notify(Display *d, XSelectionRequestEvent *rq, Atom prop) {
  XSelectionEvent sn;
  memset(&sn, 0, sizeof sn);
  sn.type = SelectionNotify;
  sn.selection = rq->selection;
  sn.target = rq->target;
  sn.property = prop;
  sn.time = rq->time;
  XSendEvent(d, rq->requestor, False, 0, (XEvent *)&sn);
}

static char *fetch(Window owner, const char *name) {
  Atom t = XInternAtom(dpy, name, False);
  Atom prop = XInternAtom(dpy, "CHARD_CLIPD_TMP", False);
  XDeleteProperty(dpy, self, prop);
  XFlush(dpy);
  XConvertSelection(dpy, A_CLIP, t, prop, self, CurrentTime);
  XEvent ev;
  for (int i = 0; i < 300; i++) {
    while (XPending(dpy)) {
      XNextEvent(dpy, &ev);
      if (ev.type != SelectionNotify || ev.xselection.property == None) continue;
      Atom at; int fmt; unsigned long ni, ba; unsigned char *data = NULL;
      if (XGetWindowProperty(dpy, self, ev.xselection.property, 0, ~0L, False,
                             AnyPropertyType, &at, &fmt, &ni, &ba, &data) != Success)
        return NULL;
      int n = (int)(ni * (fmt == 8 ? 1 : 4));
      char *out = calloc((size_t)n + 1, 1);
      if (data && n > 0) memcpy(out, data, (size_t)n);
      XFree(data);
      return out;
    }
    usleep(10000);
  }
  return NULL;
}

static void add_path(const char *p) {
  if (!p || !*p || npaths >= MAXF) return;
  struct stat st;
  if (stat(p, &st) != 0) return;
  for (int i = 0; i < npaths; i++) if (strcmp(paths[i], p) == 0) return;
  strncpy(paths[npaths], p, PATH_MAX - 1);
  npaths++;
}

static void percent_decode(const char *in, char *out, size_t sz) {
  size_t j = 0;
  while (*in && j < sz - 1) {
    if (*in == '%' && in[1] && in[2]) {
      int v = 0, ok = 1;
      for (int k = 1; k < 3; k++) {
        int c = in[k], dig;
        if (c >= '0' && c <= '9') dig = c - '0';
        else if (c >= 'a' && c <= 'f') dig = c - 'a' + 10;
        else if (c >= 'A' && c <= 'F') dig = c - 'A' + 10;
        else { ok = 0; break; }
        v = v * 16 + dig;
      }
      if (ok) { out[j++] = (char)v; in += 3; continue; }
    }
    out[j++] = *in++;
  }
  out[j] = 0;
}

static void to_chard_path(const char *in, char *out, size_t sz) {
  const char *p = in;
  if (!strncmp(p, "file://", 7)) p += 7;
  if (!strncmp(p, "chrome-content://", 17) || !strncmp(p, "content://", 10)) {
    const char *myf = strstr(p, "MyFiles");
    if (myf) { snprintf(out, sz, "/home/chronos/user/%s", myf); return; }
  }
  if (!strncmp(p, "vmfile:", 7)) {
    const char *colon = strchr(p, ':');
    if (colon) p = colon + 1;
  }
  if (!strncmp(p, "/mnt/chromeos/MyFiles", 21)) {
    snprintf(out, sz, "/home/chronos/user/MyFiles%s", p + 21);
    return;
  }
  if (!strncmp(p, "/home/chronos/u-", 16)) {
    const char *rest = strchr(p + 16, '/');
    if (rest) { snprintf(out, sz, "/home/chronos/user%s", rest); return; }
  }
  snprintf(out, sz, "%s", p);
}

static void scan(const char *s) {
  if (!s) return;
  const char *p = s;
  while (*p) {
    char line[BUFSZ / 2];
    size_t i = 0;
    while (*p && *p != '\n' && i < sizeof(line) - 1) line[i++] = *p++;
    line[i] = 0;
    while (*p == '\n' || *p == '\r') p++;
    if (!i) continue;
    if (line[0] != '/' && strncmp(line, "file://", 7) != 0 &&
        strncmp(line, "vmfile:", 7) != 0 &&
        strncmp(line, "chrome-content://", 17) != 0 &&
        strncmp(line, "content://", 10) != 0)
        continue;
    char mapped[BUFSZ / 2], dec[BUFSZ / 2];
    to_chard_path(line, mapped, sizeof mapped);
    percent_decode(mapped, dec, sizeof dec);
    add_path(dec);
  }
}

static void build(void) {
  snprintf(buf_gnome, sizeof buf_gnome, "copy\n");
  buf_uri[0] = 0;
  for (int i = 0; i < npaths; i++) {
    char u[PATH_MAX + 16];
    snprintf(u, sizeof u, "file://%s", paths[i]);
    if (strlen(buf_gnome) + strlen(u) + 1 < sizeof buf_gnome) {
      strcat(buf_gnome, u); strcat(buf_gnome, "\n");
    }
    if (strlen(buf_uri) + strlen(u) + 1 < sizeof buf_uri) {
      strcat(buf_uri, u); strcat(buf_uri, "\n");
    }
  }
  snprintf(buf_info, sizeof buf_info, "mime-type: text/plain");
}

int main(int argc, char **argv) {
  setvbuf(stdout, NULL, _IONBF, 0);
  int poll = argc > 1 ? atoi(argv[1]) : 2;
  int maxiter = argc > 2 ? atoi(argv[2]) : 0;

  dpy = XOpenDisplay(NULL);
  if (!dpy) { printf("chard_clipd: cannot open display\n"); return 1; }
  self = XCreateSimpleWindow(dpy, DefaultRootWindow(dpy), 0, 0, 1, 1, 0, 0, 0);
  XSelectInput(dpy, self, PropertyChangeMask);

  A_CLIP  = XInternAtom(dpy, "CLIPBOARD", False);
  A_TGT   = XInternAtom(dpy, "TARGETS", False);
  A_TS    = XInternAtom(dpy, "TIMESTAMP", False);
  A_URI   = XInternAtom(dpy, "text/uri-list", False);
  A_GNOME = XInternAtom(dpy, "x-special/gnome-copied-files", False);
  A_GURI  = XInternAtom(dpy, "application/x-clipboard-uri", False);
  A_GTGT  = XInternAtom(dpy, "application/x-clipboard-target", False);
  A_GINFO = XInternAtom(dpy, "application/x-clipboard-info", False);
  A_PLAIN = XInternAtom(dpy, "text/plain", False);
  A_UTF8  = XInternAtom(dpy, "UTF8_STRING", False);

  ntargets = 0;
  targets[ntargets++] = A_TGT;  targets[ntargets++] = A_TS;
  targets[ntargets++] = A_URI;  targets[ntargets++] = A_GNOME;
  targets[ntargets++] = A_GURI;  targets[ntargets++] = A_GTGT;
  targets[ntargets++] = A_GINFO; targets[ntargets++] = A_PLAIN;
  targets[ntargets++] = A_UTF8;

  printf("chard_clipd: watching CLIPBOARD (poll %d s)\n", poll);
  char last[BUFSZ] = "";
  int iter = 0;

  while (1) {
    XEvent ev;
    while (XPending(dpy)) {
      XNextEvent(dpy, &ev);
      if (ev.type != SelectionRequest) continue;
      XSelectionRequestEvent *rq = &ev.xselectionrequest;
      if (rq->selection != A_CLIP || rq->requestor == self) continue;
      if (rq->target == A_TGT) {
        serve(dpy, rq->requestor, rq->property, XA_ATOM, 32, targets, ntargets);
        notify(dpy, rq, rq->property);
      } else if (rq->target == A_TS) {
        unsigned int ts = rq->time;
        serve(dpy, rq->requestor, rq->property, XA_INTEGER, 32, &ts, 1);
        notify(dpy, rq, rq->property);
      } else if (rq->target == A_GNOME) {
        serve(dpy, rq->requestor, rq->property, XA_STRING, 8, buf_gnome, strlen(buf_gnome));
        notify(dpy, rq, rq->property);
      } else if (rq->target == A_GINFO) {
        serve(dpy, rq->requestor, rq->property, XA_STRING, 8, buf_info, strlen(buf_info));
        notify(dpy, rq, rq->property);
      } else if (rq->target == A_URI || rq->target == A_GURI ||
                 rq->target == A_GTGT || rq->target == A_PLAIN ||
                 rq->target == A_UTF8) {
        Atom ty = (rq->target == A_UTF8) ? A_UTF8 : XA_STRING;
        serve(dpy, rq->requestor, rq->property, ty, 8, buf_uri, strlen(buf_uri));
        notify(dpy, rq, rq->property);
      } else {
        notify(dpy, rq, None);
      }
    }

    Window owner = XGetSelectionOwner(dpy, A_CLIP);
    if (owner != self && owner != None) {
      npaths = 0;
      char *u = fetch(owner, "text/uri-list");
      scan(u); free(u);
      if (!npaths) {
        char *t = fetch(owner, "UTF8_STRING");
        if (!t) t = fetch(owner, "text/plain");
        scan(t); free(t);
      }
      char joined[BUFSZ] = "";
      for (int i = 0; i < npaths; i++) { strcat(joined, paths[i]); strcat(joined, "|"); }
      if (npaths && strcmp(joined, last) != 0) {
        strncpy(last, joined, sizeof last - 1);
        build();
        XSetSelectionOwner(dpy, A_CLIP, self, CurrentTime);
        XFlush(dpy);
        printf("chard_clipd: file clipboard ready (%d item(s))\n", npaths);
      }
    }

    if (maxiter && ++iter >= maxiter) break;
    usleep(poll * 1000000);
  }
  return 0;
}
CLIPDEOF
gcc -o /tmp/chard_clipd /tmp/chard_clipd.c -lX11 && sudo -n cp /tmp/chard_clipd /bin/chard_clipd && sudo -n chmod 755 /bin/chard_clipd && echo "  /bin/chard_clipd installed" || echo "  chard_clipd build failed"

echo "Building patched Sommelier..."
if [ -d build ]; then
    meson setup --rebuild build
else
    meson setup build
fi
ninja -C build || { echo "  BUILD FAILED - leaving the existing binary untouched"; exit 1; }

sudo -n cp build/sommelier /tmp/sommelier.chard
sudo -n chmod 755 /tmp/sommelier.chard
if sudo -n mv -f /tmp/sommelier.chard /usr/local/bin/sommelier; then
    echo "  /usr/local/bin/sommelier updated (restart Chard to use it)"
else
    echo "  mv failed, falling back to ninja install"
    sudo -E ninja -C build install
fi

echo "Testing Chardonnay:"
for sym in sl_chard_gpu_is_xe sl_chard_drm_pci_ids chard_clip_log \
           chard_advertise_file_targets chard_prefetch_selection \
           chard_build_host_file_payload chard_pick_host_mime \
           chard_stage_to_downloads; do
    if nm -C /usr/local/bin/sommelier | grep -q "$sym"; then
        echo "  ok: $sym"
    else
        echo "  MISSING: $sym"
    fi
done
echo "  host file mimes: $(strings -a /usr/local/bin/sommelier | grep -c 'x-file-system-files')"
echo "  launcher Xe dmabuf guard: $(grep -c 'CHARD_NO_DMABUF' /bin/chard_sommelier)"

cd /usr/local
sudo rm -rf /usr/local/chardonnay 2>/dev/null
