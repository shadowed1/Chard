#!/usr/bin/env python3
"""chard_steam_icons - give every Steam window a shelf identity Ash can resolve.

- Ash only matches a window when sommelier reports org.chromium.guest_os.<vm>.wmclass.<WM_CLASS>
- Crostini's registry has EXACTLY ONE entry whose startup_wm_class equals <WM_CLASS>
- A Steam window's WM_CLASS is the name of the game binary (hopefully)

  chard_steam_icons                                  derive + probe + write (the usual case)
  chard_steam_icons --build                          derive from the installed library only
  chard_steam_icons --probe                          only look at windows that are open now
  chard_steam_icons --force                          rebuild the icon sets even when nothing changed
  chard_steam_icons --fill=none|edge|RRGGBB|shelf    how the corners outside the disc are painted
  chard_steam_icons --zoom=1.2                       magnify the artwork before clipping to the circle
  chard_steam_icons --art=icon|cover                 real app icon (default) or the store artwork
  chard_steam_icons --big=icon|cover                 what 96/128/256 are drawn from when the icon is small
  chard_steam_icons --list                           print the recorded identities
  chard_steam_icons --quiet                          keep the output short
"""

import glob
import os
import re
import subprocess
import sys

try:
    from PIL import Image, ImageDraw, ImageStat
    HAS_PIL = True
except ImportError:
    HAS_PIL = False

QUIET = "--quiet" in sys.argv
MODE = "all"
if "--build" in sys.argv:
    MODE = "build"
if "--probe" in sys.argv:
    MODE = "probe"
if "--list" in sys.argv:
    MODE = "list"
if "--icons" in sys.argv:
    MODE = "icons"
FORCE = "--force" in sys.argv

SHAPE = "disc"
if "--square" in sys.argv:
    SHAPE = "square"
INSIDE = "--inside" in sys.argv
ZOOM = 1.0
for arg in sys.argv:
    if arg.startswith("--zoom"):
        try:
            ZOOM = float(arg.split("=", 1)[1])
        except (IndexError, ValueError):
            pass

ART = "icon"
BIG_ART = "icon"
for arg in sys.argv:
    if arg.startswith("--art"):
        value = arg.split("=", 1)[1] if "=" in arg else "icon"
        ART = value if value in ("icon", "cover") else "icon"
    if arg.startswith("--big"):
        value = arg.split("=", 1)[1] if "=" in arg else "icon"
        BIG_ART = value if value in ("icon", "cover") else "icon"

FILL = "none"
for arg in sys.argv:
    if arg.startswith("--fill"):
        value = arg.split("=", 1)[1] if "=" in arg else "edge"
        if value in ("none", "transparent", "clear"):
            FILL = "none"
        elif value in ("edge", "shelf"):
            FILL = value
        else:
            try:
                value = value.lstrip("#")
                FILL = tuple(int(value[i:i + 2], 16) for i in (0, 2, 4)) + (255,)
            except (IndexError, ValueError):
                pass

RED, GREEN, YELLOW, BLUE, CYAN, BOLD, RESET = (
    "\033[31m", "\033[32m", "\033[33m", "\033[34m", "\033[36m", "\033[1m", "\033[0m"
)


def note(text):
    if not QUIET:
        print(text)


def steam_home():
    for cand in (os.path.expanduser("~/.local/share/Steam"),
                 os.path.expanduser("~/.steam/steam"),
                 os.path.expanduser("~/.steam/Steam")):
        if os.path.isdir(os.path.join(cand, "steamapps")):
            return cand
    return None


def shared_dir():
    try:
        chard_home = open("/.chard_home").read().strip()
    except OSError:
        chard_home = ""
    cands = []
    if chard_home:
        cands.append("/%s/user/MyFiles/Downloads/.chard_icons" % chard_home)
    for cand in cands:
        if cand and os.path.isdir(cand):
            return cand
    return cands[-1]


SHARED = shared_dir()
MAP_FILE = os.path.join(SHARED, ".chard_steam_wmclass")
DESKTOPS = os.path.join(SHARED, "desktops")
USER_APPS = os.path.expanduser("~/.local/share/applications")
ICON_STAGE = os.path.join(SHARED, "icons_src")
USER_ICONS = os.path.expanduser("~/.local/share/icons/hicolor")
ICON_SIZES = (16, 24, 32, 48, 64, 96, 128, 256)
STEAM_BG = (20, 32, 44)
MIN_OPAQUE = 0.55

ICON_RE = re.compile(r"^[0-9a-f]{40}\.(jpg|jpeg|png)$")
BANNER_WORDS = ("hero", "header", "banner", "capsule", "cover", "wallpaper",
                "background", "blur")

SKIP_WORDS = ("unityplayer", "launcher", "loader", "updater", "installer", "setup",
              "wineserver", "wine", "preloader", "runtime", "pressure-vessel",
              "entry-point", "run-in", "scout", "soldier", "sniper", "wrap",
              "system-info", "steam-runtime", "gld", "steam_api", "overlay")

RUNTIME_RE = re.compile(r"steam linux runtime|proton \d|proton experimental|"
                        r"steamworks common", re.IGNORECASE)


def magic(path):
    """ELF, PE or None."""
    try:
        with open(path, "rb") as fh:
            head = fh.read(4)
    except OSError:
        return None
    if head[:4] == b"\x7fELF":
        return "elf"
    if head[:2] == b"MZ":
        return "pe"
    return None


def slug(text):
    return re.sub(r"[^a-z0-9]", "", str(text).lower())


def manifest_sig(home, appid):
    """ detection for one title"""
    path = os.path.join(home, "steamapps", "appmanifest_%s.acf" % appid)
    try:
        return "%s:%d" % (appid, int(os.path.getmtime(path)))
    except OSError:
        return "%s:0" % appid


def read_manifests(home):
    apps = []
    for path in sorted(glob.glob(os.path.join(home, "steamapps", "appmanifest_*.acf"))):
        try:
            text = open(path, errors="ignore").read()
        except OSError:
            continue
        appid = re.search(r'"appid"\s+"(\d+)"', text)
        name = re.search(r'"name"\s+"([^"]*)"', text)
        installdir = re.search(r'"installdir"\s+"([^"]*)"', text)
        if not appid:
            continue
        apps.append({
            "appid": appid.group(1),
            "name": name.group(1) if name else appid.group(1),
            "installdir": installdir.group(1) if installdir else "",
        })
    return apps


def binaries(root):
    """Executables in the game folder."""
    seen = set()
    out = []
    for dirpath, dirnames, filenames in os.walk(root):
        depth = dirpath[len(root):].count("/") if dirpath.startswith(root) else 0
        if depth > 1:
            continue
        for fn in filenames:
            kind = magic(os.path.join(dirpath, fn))
            if not kind:
                continue
            low = fn.lower()
            if kind == "pe" and not low.endswith(".exe"):
                continue
            if ".so" in low or low.endswith((".debug", ".dll", ".py", ".sh", ".vdf", ".txt",
                                             ".asi", ".flt", ".mix", ".dat", ".cfg", ".png",
                                             ".fnt", ".bin", ".tp", ".frags", ".vsh", ".psh",
                                             ".h", ".diff")):
                continue
            key = fn.lower()
            if key in seen:
                continue
            seen.add(key)
            out.append((fn, kind, os.path.join(dirpath, fn)))
    return out


def derive_identity(app, home):
    """Best WM_CLASS guess for an installed Steam title without launching it.
    """
    name = app["name"]
    gameslug = slug(name)
    root = os.path.join(home, "steamapps", "common", app["installdir"])
    cands = binaries(root) if os.path.isdir(root) else []
    if not cands:
        return "steam_app_%s" % app["appid"], "guess"

    native = [(fn, kind, path) for fn, kind, path in cands if kind == "elf"]
    if not native:
        return "steam_app_%s" % app["appid"], "proton"

    scored = []
    for fn, kind, path in native:
        if any(word in fn.lower() for word in SKIP_WORDS):
            continue
        base = slug(fn.split(".")[0])
        if not base:
            continue
        if base == gameslug:
            score = 6
        elif base and gameslug and (base in gameslug or gameslug in base):
            score = 5
        elif os.path.isdir(os.path.join(os.path.dirname(path), fn.split(".")[0] + "_Data")):
            score = 4
        else:
            score = 1
        scored.append((score, os.path.getsize(path), fn))
    if not scored:
        return "steam_app_%s" % app["appid"], "guess"
    scored.sort(reverse=True)
    return scored[0][2], "derived"


def quality(im):
    """opaque fraction."""
    im = im.convert("RGBA")
    total = im.size[0] * im.size[1]
    alpha = im.getchannel("A").histogram()
    opaque = sum(alpha[128:]) / total if total else 0.0
    stat = ImageStat.Stat(im)
    return opaque, (stat.mean[0] + stat.mean[1] + stat.mean[2]) / 3.0, max(stat.stddev)


def square(im):
    """Center-crop to the square icon"""
    w, h = im.size
    if w == h:
        return im
    side = min(w, h)
    return im.crop(((w - side) // 2, (h - side) // 2, (w + side) // 2, (h + side) // 2))


def dominant(im, min_alpha=128):
    """Average colour of opaque pixels."""
    alpha = im.getchannel("A")
    count = sum(alpha.histogram()[min_alpha:])
    if not count:
        return STEAM_BG
    mask = alpha.point(lambda v: 255 if v >= min_alpha else 0)
    sel = Image.composite(im.convert("RGB"), Image.new("RGB", im.size), mask)
    stat = ImageStat.Stat(sel)
    return (int(stat.sum[0] // count), int(stat.sum[1] // count), int(stat.sum[2] // count))


def flatten(im):
    """Fill transparency."""
    im = im.convert("RGBA")
    opaque, _, _ = quality(im)
    if opaque > 0.98:
        return im
    r, g, b = dominant(im)
    if (r + g + b) / 3.0 > 185:
        r, g, b = STEAM_BG
    else:
        r, g, b = max(r - 25, 8), max(g - 25, 8), max(b - 25, 8)
    out = Image.new("RGBA", im.size, (r, g, b, 255))
    out.alpha_composite(im)
    return out


def content_box(im):
    """Remove empty padding
    """
    alpha = im.getchannel("A").point(lambda v: 255 if v >= 40 else 0)
    return alpha.getbbox()


def ring_colour(im):
    """Colour to paint the corners outside of the disc.
    """
    w, h = im.size
    strips = (im.crop((0, 0, w, 1)), im.crop((0, h - 1, w, h)),
              im.crop((0, 0, 1, h)), im.crop((w - 1, 0, w, h)))
    total = 0
    r = g = b = 0
    for strip in strips:
        alpha = strip.getchannel("A")
        count = sum(alpha.histogram()[128:])
        if not count:
            continue
        mask = alpha.point(lambda v: 255 if v >= 128 else 0)
        sel = Image.composite(strip.convert("RGB"), Image.new("RGB", strip.size), mask)
        stat = ImageStat.Stat(sel)
        r += int(stat.sum[0]); g += int(stat.sum[1]); b += int(stat.sum[2])
        total += count
    if not total:
        return STEAM_BG + (255,)
    r //= total; g //= total; b //= total
    if (r + g + b) / 3.0 > 170:
        return STEAM_BG + (255,)
    r = max(r - 30, 10); g = max(g - 30, 10); b = max(b - 30, 10)
    if (r + g + b) / 3.0 > 110:
        r = (r + STEAM_BG[0]) // 2
        g = (g + STEAM_BG[1]) // 2
        b = (b + STEAM_BG[2]) // 2
    return (r, g, b, 255)


def disc_icon(im, size, fill=None):
    """
    1. crop to the artwork's own outer limit
    2. scale to tile edge
    3. mask to a circle
    """
    im = im.convert("RGBA")
    box = content_box(im)
    if box:
        im = im.crop(box)
    im = flatten(im)
    w, h = im.size
    if INSIDE:
        import math
        scale = (size / math.hypot(w, h)) * ZOOM
    else:
        scale = (size / min(w, h)) * ZOOM
    scale = min(max(scale, 0.25), 6.0)
    nw, nh = max(1, int(round(w * scale))), max(1, int(round(h * scale)))
    im = im.resize((nw, nh), Image.LANCZOS)
    if nw < size or nh < size:
        pad = max(size - nw, size - nh)
        canvas = Image.new("RGBA", (nw + pad, nh + pad), ring_colour(im))
        canvas.paste(im, (pad // 2, pad // 2))
        im = canvas
    left = (im.size[0] - size) // 2
    top = (im.size[1] - size) // 2
    im = im.crop((left, top, left + size, top + size))

    if SHAPE == "square":
        return im

    big = max(size * 4, 64)
    mask = Image.new("L", (big, big), 0)
    ImageDraw.Draw(mask).ellipse([0, 0, big - 1, big - 1], fill=255)
    mask = mask.resize((size, size), Image.LANCZOS)

    used = FILL if fill is None else fill
    if used == "edge":
        corner = ring_colour(im)
    elif used == "shelf":
        corner = STEAM_BG + (255,)
    else:
        corner = used if isinstance(used, tuple) else (0, 0, 0, 0)
    out = Image.new("RGBA", (size, size), corner)
    out.paste(im, (0, 0), mask)
    return out


def load_image(path):
    try:
        im = Image.open(path)
        im.load()
        return im
    except Exception:
        return None


def icon_art(home, appid, installdir=""):
    """The real per-title icon.

    Steam keeps it in appcache/librarycache/<appid>/ under a hashed filename
    (32x32); the install folder often ships its own .ico or GameIcon.png.
    Store art (header.jpg, library_600x900.jpg, library_hero.jpg, logo.png)
    is never an icon, so it is scored in a tier below this one.
    """
    found = []
    cache = os.path.join(home, "appcache", "librarycache", appid)
    for path in glob.glob(os.path.join(cache, "*")):
        name = os.path.basename(path)
        if os.path.isdir(path) or "blur" in name:
            continue
        if ICON_RE.match(name) or name.lower().startswith(("icon", "appicon", "gameicon")):
            im = load_image(path)
            if im and min(im.size) >= 16:
                found.append((3000 + min(im.size), path, im, "steam icon"))
    root = os.path.join(home, "steamapps", "common", installdir)
    if installdir and os.path.isdir(root):
        wanted = ""
        for path in glob.glob(os.path.join(root, "*.desktop")):
            try:
                for line in open(path, errors="ignore"):
                    if line.startswith("Icon="):
                        wanted = line[5:].strip().lower()
                        break
            except OSError:
                pass
        for dirpath, dirnames, filenames in os.walk(root):
            if dirpath[len(root):].count("/") > 1:
                continue
            for fn in filenames:
                low = fn.lower()
                if not low.endswith((".ico", ".png", ".jpg", ".jpeg")):
                    continue
                if any(word in low for word in BANNER_WORDS):
                    continue
                if not (low.endswith(".ico") or "icon" in low or "logo" in low or low == wanted):
                    continue
                path = os.path.join(dirpath, fn)
                im = load_image(path)
                if im and min(im.size) >= 16:
                    found.append((2800 + min(im.size), path, im, "game icon"))
    return found


def cover_art(home, appid, stem=None):
    stem = stem or "steam_icon_%s" % appid
    candidates = []
    for root in (USER_ICONS, "/usr/share/icons/hicolor", "/usr/share/pixmaps"):
        paths = (glob.glob(os.path.join(root, "apps", stem + ".png")) +
                 glob.glob(os.path.join(root, "*x*", "apps", stem + ".png")) +
                 glob.glob(os.path.join(root, stem + ".png")))
        for path in paths:
            try:
                im = Image.open(path)
                im.load()
            except Exception:
                continue
            opaque, _, _ = quality(im)
            side = min(im.size)
            if stem.startswith("steam_icon_") and side in ICON_SIZES:
                candidates.append((50 + side, path, im, "previous set"))
            elif opaque >= MIN_OPAQUE:
                candidates.append((1000 + side, path, im, "library icon"))
            elif opaque >= 0.20:
                candidates.append((200 + side, path, im, "thin art"))
    cache = os.path.join(home, "appcache", "librarycache", appid)
    for name, bonus in (("library_600x900.jpg", 900), ("header.jpg", 500),
                        ("library_hero.jpg", 300), ("logo.png", 100)):
        path = os.path.join(cache, name)
        if not os.path.isfile(path):
            continue
        try:
            im = Image.open(path)
            im.load()
        except Exception:
            continue
        candidates.append((bonus + min(im.size), path, im, name))
    named = {c[1] for c in candidates}
    for path in glob.glob(os.path.join(cache, "*")):
        name = os.path.basename(path)
        if "blur" in name or path in named or os.path.isdir(path):
            continue
        try:
            im = Image.open(path)
            im.load()
        except Exception:
            continue
        opaque, _, _ = quality(im)
        if opaque >= 0.5 and min(im.size) >= 24:
            candidates.append((150 + min(im.size), path, im, "library tile"))
    return candidates


def art_source(home, appid, stem=None, installdir=""):
    """Pick the artwork for one title: the true icon beats the store art.
    """
    stem = stem or "steam_icon_%s" % appid
    icons = icon_art(home, appid, installdir)
    covers = cover_art(home, appid, stem)
    pool = icons + covers if ART == "icon" else covers + icons
    if not pool:
        stored = os.path.join(ICON_STAGE, stem, "source.png")
        if os.path.isfile(stored):
            try:
                im = Image.open(stored)
                im.load()
                return (0, stored, im, "cached source")
            except Exception:
                return None
        return None
    best = max(pool, key=lambda c: c[0])
    stored = os.path.join(ICON_STAGE, stem, "source.png")
    if best[3] == "previous set" and os.path.isfile(stored):
        try:
            im = Image.open(stored)
            im.load()
            if min(im.size) >= min(best[2].size):
                return (best[0], stored, im, "cached source")
        except Exception:
            pass
    pool.sort(key=lambda c: c[0], reverse=True)
    return pool[0]


def build_icon(home, appid, stem=None, to_hicolor=True, installdir=""):
    """shelf icon.

    """
    stem = stem or "steam_icon_%s" % appid
    picked = art_source(home, appid, stem, installdir)
    if picked is None:
        return None
    _, source, im, kind = picked

    big = im
    if BIG_ART == "cover" and min(im.size) < 96:
        covers = [c for c in cover_art(home, appid, stem)
                  if c[3] != "previous set" and min(c[2].size) >= 96]
        if covers:
            big = max(covers, key=lambda c: c[0])[2]

    stamp = os.path.join(ICON_STAGE, stem, ".built")
    params = "%s|%s|%s|%s|%s|%s|%d|%d" % (SHAPE, ZOOM, str(FILL), INSIDE,
                                          ART, BIG_ART,
                                          int(os.path.getmtime(source)),
                                          os.path.getsize(source))
    if (not FORCE and os.path.isfile(stamp) and
            all(os.path.isfile(os.path.join(ICON_STAGE, stem, "%d.png" % s))
                for s in ICON_SIZES)):
        try:
            if open(stamp).read().strip() == params:
                return kind, source, 0
        except OSError:
            pass

    try:
        os.makedirs(ICON_STAGE, exist_ok=True)
        im.convert("RGBA").save(os.path.join(ICON_STAGE, stem, "source.png"))
    except OSError:
        pass
    written = 0
    for size in ICON_SIZES:
        art = im if size <= 64 or big is im else big
        disc = disc_icon(art, size)
        flat = flatten(square(art)).resize((size, size), Image.LANCZOS)
        tile = disc_icon(art, size, STEAM_BG + (255,))
        targets = [(os.path.join(ICON_STAGE, stem, "%d.png" % size), disc),
                   (os.path.join(ICON_STAGE, stem, "%d-square.png" % size), flat),
                   (os.path.join(ICON_STAGE, stem, "%d-tile.png" % size), tile)]
        if to_hicolor:
            targets.append((os.path.join(USER_ICONS, "%dx%d" % (size, size), "apps",
                                        stem + ".png"), disc))
        for out, art in targets:
            try:
                os.makedirs(os.path.dirname(out), exist_ok=True)
                art.save(out)
                written += 1
            except OSError:
                pass
    if written:
        try:
            with open(stamp, "w") as fh:
                fh.write(params)
        except OSError:
            pass
    return kind, source, written


def steam_running():
    """Steam detection"""
    for entry in os.listdir("/proc"):
        if not entry.isdigit():
            continue
        try:
            with open("/proc/%s/comm" % entry, "r", errors="ignore") as fh:
                comm = fh.read().strip().lower()
            if comm in ("steam", "steamwebhelper"):
                return True
        except OSError:
            continue
    return False


def running_windows():
    """appid -> WM_CLASS class, from windows that are open right now."""
    if not steam_running():
        return {}
    if not os.environ.get("DISPLAY"):
        os.environ["DISPLAY"] = ":0"
    try:
        tree = subprocess.run(["xwininfo", "-root", "-tree"], capture_output=True,
                              text=True, timeout=15).stdout
    except Exception:
        return {}

    ids = []
    for line in tree.splitlines():
        m = re.search(r'(0x[0-9a-f]+)\s+(?:"([^"]*)"|\(has no name\))', line)
        if not m:
            continue
        size = re.search(r'(\d+)x(\d+)\+', line)
        if not size or int(size.group(1)) < 60 or int(size.group(2)) < 60:
            continue
        ids.append(m.group(1))

    found = {}
    for wid in ids:
        try:
            props = subprocess.run(["xprop", "-id", wid], capture_output=True,
                                   text=True, timeout=10).stdout
        except Exception:
            continue
        steam = re.search(r'STEAM_GAME\(CARDINAL\) = (\d+)', props)
        cls = re.search(r'WM_CLASS\(STRING\) = "([^"]*)", "([^"]*)"', props)
        if steam and cls:
            found[steam.group(1)] = cls.group(2) or cls.group(1)
    return found


def load_map():
    out = {}
    if os.path.exists(MAP_FILE):
        for line in open(MAP_FILE, errors="ignore"):
            parts = line.rstrip("\n").split("\t")
            if len(parts) >= 2:
                out[parts[0]] = {"wmclass": parts[1],
                                 "name": parts[2] if len(parts) > 2 else "",
                                 "source": parts[3] if len(parts) > 3 else "derived",
                                 "sig": parts[4] if len(parts) > 4 else ""}
    return out


def save_map(mapping):
    try:
        os.makedirs(SHARED, exist_ok=True)
        with open(MAP_FILE, "w") as fh:
            for appid in sorted(mapping, key=lambda a: int(a) if a.isdigit() else 0):
                entry = mapping[appid]
                fh.write("%s\t%s\t%s\t%s\t%s\n" % (appid, entry["wmclass"],
                                              entry["name"], entry["source"],
                                              entry.get("sig", "")))
    except OSError as exc:
        print(f"{RED}could not write {MAP_FILE}: {exc}{RESET}")


def desktop_files_for(appid, name):
    """Match shortcut name to app id"""
    found = []
    for base, prefix in ((USER_APPS, ""), (DESKTOPS, "chard-")):
        if not os.path.isdir(base):
            continue
        for variant in (name, re.sub(r"[^A-Za-z0-9._-]+", "-", name)):
            path = os.path.join(base, prefix + variant + ".desktop")
            if os.path.exists(path):
                found.append(path)
        needle = "steam://rungameid/%s" % appid
        for fn in os.listdir(base):
            if not fn.endswith(".desktop"):
                continue
            path = os.path.join(base, fn)
            try:
                text = open(path, errors="ignore").read()
            except OSError:
                continue
            if needle in text:
                found.append(path)
    out = []
    for path in found:
        if path not in out:
            out.append(path)
    return out


def entry_name(path):
    base = os.path.basename(path)
    if base.startswith("chard-"):
        base = base[len("chard-"):]
    if base.endswith(".desktop"):
        base = base[:-len(".desktop")]
    return base


def write_desktop(appid, name, wmclass):
    files = [p for p in desktop_files_for(appid, name) if p.startswith(USER_APPS)]
    exact = [p for p in files if entry_name(p) == name]
    fuzzy = [p for p in files if slug(entry_name(p)) == slug(name)]
    canonical = exact[0] if exact else (fuzzy[0] if fuzzy else (sorted(files)[0] if files else None))

    if canonical is None:
        stubs = [p for p in desktop_files_for(appid, name) if p.startswith(DESKTOPS)]
        canonical = sorted(stubs)[0] if stubs else None

    targets = []
    for path in files:
        identity = wmclass if path == canonical else "chard-no-match-%s" % slug(entry_name(path))
        targets.append((path, identity))
        stub = os.path.join(DESKTOPS, "chard-" + os.path.basename(path))
        if os.path.exists(stub):
            targets.append((stub, identity))
    for path in desktop_files_for(appid, name):
        if path.startswith(DESKTOPS) and path not in [t for t, _ in targets]:
            targets.append((path, wmclass if path == canonical else
                           "chard-no-match-%s" % slug(entry_name(path))))

    for path, identity in targets:
        try:
            text = open(path).read()
        except OSError:
            continue
        if "StartupWMClass=" in text:
            new = re.sub(r"StartupWMClass=.*", "StartupWMClass=" + identity, text, count=1)
        else:
            new = text.rstrip("\n") + "\nStartupWMClass=" + identity + "\n"
        if new != text:
            try:
                with open(path, "w") as fh:
                    fh.write(new)
            except OSError:
                pass
    try:
        open(os.path.join(SHARED, ".sync_now"), "w").close()
    except OSError:
        pass

def set_wmclass(path, identity):
    try:
        text = open(path).read()
    except OSError:
        return False
    if "StartupWMClass=" in text:
        new = re.sub(r"StartupWMClass=.*", "StartupWMClass=" + identity, text, count=1)
    else:
        new = text.rstrip("\n") + "\nStartupWMClass=" + identity + "\n"
    if new == text:
        return False
    try:
        with open(path, "w") as fh:
            fh.write(new)
        return True
    except OSError:
        return False


def dedupe_wmclasses(mapping):
    """Ash needs every StartupWMClass to be unique
    """
    claims = {}
    for path in glob.glob(os.path.join(USER_APPS, "*.desktop")):
        try:
            text = open(path, errors="ignore").read()
        except OSError:
            continue
        if "steam://rungameid/" not in text:
            continue
        m = re.search(r"StartupWMClass=(.*)", text)
        wm = (m.group(1).strip() if m else "").lower()
        if not wm or wm.startswith("chard-no-match"):
            continue
        claims.setdefault(wm, []).append(path)

    fixed = 0
    for wm, paths in claims.items():
        if len(paths) < 2:
            continue
        def installed(path):
            m = re.search(r"rungameid/(\d+)", open(path, errors="ignore").read())
            return bool(m and m.group(1) in mapping)
        paths.sort(key=lambda p: (not installed(p), p))
        for path in paths[1:]:
            identity = "chard-no-match-%s" % slug(entry_name(path))
            if set_wmclass(path, identity):
                fixed += 1
            stub = os.path.join(DESKTOPS, "chard-" + os.path.basename(path))
            if os.path.exists(stub):
                set_wmclass(stub, identity)
        note("%s: %d shortcut(s) share a WM_CLASS, defanged the uninstalled ones"
            % (wm, len(paths) - 1))
    return fixed


def main():
    home = steam_home()
    if not home:
        note("No Steam installation found - nothing to do.")
        return 0

    mapping = load_map()
    apps = read_manifests(home)
    observed = running_windows() if MODE in ("all", "probe") else {}

    if HAS_PIL and MODE in ("all", "icons"):
        rebuilt = 0
        for app in apps:
            info = build_icon(home, app["appid"], installdir=app.get("installdir", ""))
            if info is None:
                note(f"{YELLOW}  {app['name'][:38]}: no artwork found{RESET}")
                continue
            kind, path, written = info
            rebuilt += 1
            note(f"  {GREEN}{app['name'][:38]:<40}{RESET} icon <- {kind} "
                f"({written} sizes)")
        for stem, appid in (("steam", "769"), ("steam_tray_mono", "769")):
            info = build_icon(home, appid, stem)
            if info:
                rebuilt += 1
                note(f"  {GREEN}{stem:<40}{RESET} icon <- {info[0]} ({info[2]} sizes)")
        note(f"{CYAN}{rebuilt} Steam icon sets written{RESET} -> {ICON_STAGE}")
    elif not HAS_PIL and MODE in ("all", "icons"):
        note(f"{YELLOW}Pillow is not installed - shelf icons not rebuilt{RESET}")

    for app in apps:
        appid = app["appid"]
        sig = manifest_sig(home, appid)
        entry = mapping.get(appid, {"wmclass": "", "name": app["name"], "source": "guess",
                                    "sig": ""})
        entry["name"] = app["name"]
        if appid in observed:
            entry["wmclass"] = observed[appid]
            entry["source"] = "observed"
            entry["sig"] = sig
        elif entry["source"] == "observed":
            pass
        elif entry["sig"] == sig and entry.get("wmclass") and not FORCE:
            pass
        else:
            entry["wmclass"], entry["source"] = derive_identity(app, home)
            entry["sig"] = sig
        mapping[appid] = entry

    for appid, ident in observed.items():
        entry = mapping.get(appid)
        if entry is None or entry.get("source") != "observed" or entry["wmclass"] != ident:
            mapping[appid] = {"wmclass": ident,
                              "name": mapping.get(appid, {}).get("name") or
                                    ("Steam" if appid == "769" else "Steam window %s" % appid),
                              "source": "observed"}

    if "769" not in mapping:
        mapping["769"] = {"wmclass": "steam", "name": "Steam", "source": "derived"}

    seen = {}
    for appid, entry in sorted(mapping.items()):
        if RUNTIME_RE.search(entry.get("name") or ""):
            entry["wmclass"] = "chard-no-match-steam-runtime-%s" % appid
            entry["source"] = "runtime"
            continue
        key = entry["wmclass"].lower().replace(" ", "")
        if key in seen:
            winner = seen[key]
            if entry.get("source") == "observed" and mapping[winner].get("source") != "observed":
                winner, loser = appid, seen[key]
            else:
                loser = appid
            mapping[loser]["wmclass"] = "chard-no-match-%s" % loser
            mapping[loser]["source"] = "collision"
        else:
            seen[key] = appid

    save_map(mapping)
    for appid, entry in mapping.items():
        write_desktop(appid, entry.get("name", ""), entry["wmclass"])
    if MODE in ("all", "build", "probe"):
        dedupe_wmclasses(mapping)

    note(f"{CYAN}{BOLD}Steam shelf identities{RESET}  ({len(mapping)} titles)")
    colours = {"observed": GREEN, "derived": BLUE, "guess": YELLOW,
               "runtime": RESET, "collision": RED}
    for appid in sorted(mapping, key=lambda a: int(a) if a.isdigit() else 0):
        entry = mapping[appid]
        mark = colours.get(entry["source"], YELLOW)
        note(f"  {mark}{appid:>8}{RESET}  {entry['wmclass']:<34} "
            f"{entry['name']}  ({entry['source']})")
    note(f"{GREEN}identities{RESET} -> {MAP_FILE}")
    if MODE in ("all", "icons"):
        note(f"{GREEN}icons{RESET} -> {ICON_STAGE}")
    return 0

if __name__ == "__main__":
    sys.exit(main())
