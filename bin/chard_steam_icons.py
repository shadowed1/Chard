#!/usr/bin/env python3
"""chard_steam_icons - give every Steam window a shelf identity Ash can resolve.

Ash only matches a window when sommelier reports org.chromium.guest_os.<vm>.wmclass.<WM_CLASS>
and the crostini registry has EXACTLY ONE entry whose startup_wm_class equals <WM_CLASS>. A Steam window's WM_CLASS is the name of the game binary

  chard_steam_icons            derive + probe + write (the usual case)
  chard_steam_icons --build    derive from the installed library only
  chard_steam_icons --probe    only look at windows that are open now
  chard_steam_icons --list     print the recorded identities
  chard_steam_icons --quiet    keep the output short
"""

import glob
import os
import re
import subprocess
import sys

QUIET = "--quiet" in sys.argv
MODE = "all"
if "--build" in sys.argv:
    MODE = "build"
if "--probe" in sys.argv:
    MODE = "probe"
if "--list" in sys.argv:
    MODE = "list"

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
    cands.append("/mnt/chromeos/MyFiles/Downloads/.chard_icons")
    cands.append(os.path.expanduser("MyFiles/Downloads/.chard_icons"))
    for cand in cands:
        if cand and os.path.isdir(cand):
            return cand
    return cands[-1]


SHARED = shared_dir()
MAP_FILE = os.path.join(SHARED, ".chard_steam_wmclass")
DESKTOPS = os.path.join(SHARED, "desktops")
USER_APPS = os.path.expanduser("~/.local/share/applications")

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
    """Executables in the game folder (top level, and one level down)."""
    seen = set()
    out = []
    for dirpath, dirnames, filenames in os.walk(root):
        depth = dirpath[len(root):].count("/") if dirpath.startswith(root) else 0
        if depth > 1:
            continue
        for fn in filenames:
            key = fn.lower()
            if key in seen:
                continue
            seen.add(key)
            kind = magic(os.path.join(dirpath, fn))
            if not kind:
                continue
            low = fn.lower()
            if low.endswith((".so", ".debug", ".dll", ".py", ".sh", ".vdf", ".txt")):
                continue
            out.append((fn, kind, os.path.join(dirpath, fn)))
    return out


def derive_identity(app, home):
    """Best WM_CLASS guess for an installed Steam title: the binary's basename."""
    name = app["name"]
    gameslug = slug(name)
    root = os.path.join(home, "steamapps", "common", app["installdir"])
    cands = binaries(root) if os.path.isdir(root) else []
    if not cands:
        return "steam_app_%s" % app["appid"], "guess"

    scored = []
    for fn, kind, path in cands:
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
            score = 4  # Unity: the binary is the one with <name>_Data beside it
        elif kind == "pe":
            score = 2
        else:
            score = 1
        scored.append((score, os.path.getsize(path), fn))
    if not scored:
        return "steam_app_%s" % app["appid"], "guess"
    scored.sort(reverse=True)
    return scored[0][2], "derived"


def running_windows():
    """appid -> WM_CLASS class for Steam windows that are open right now."""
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
                                 "source": parts[3] if len(parts) > 3 else "derived"}
    return out


def save_map(mapping):
    try:
        os.makedirs(SHARED, exist_ok=True)
        with open(MAP_FILE, "w") as fh:
            for appid in sorted(mapping, key=lambda a: int(a) if a.isdigit() else 0):
                entry = mapping[appid]
                fh.write("%s\t%s\t%s\t%s\n" % (appid, entry["wmclass"],
                                              entry["name"], entry["source"]))
    except OSError as exc:
        print(f"{RED}could not write {MAP_FILE}: {exc}{RESET}")


def desktop_files_for(appid, name):
    """Every shortcut that launches this appid, however it happens to be named."""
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

def main():
    home = steam_home()
    if not home:
        note("No Steam installation found - nothing to do.")
        return 0

    mapping = load_map()
    apps = read_manifests(home)
    observed = running_windows() if MODE in ("all", "probe") else {}

    for app in apps:
        appid = app["appid"]
        entry = mapping.get(appid, {"wmclass": "", "name": app["name"], "source": "guess"})
        entry["name"] = app["name"]
        if appid in observed:
            entry["wmclass"] = observed[appid]
            entry["source"] = "observed"
        elif entry["source"] == "observed":
            pass
        else:
            entry["wmclass"], entry["source"] = derive_identity(app, home)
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

    note(f"{CYAN}{BOLD}Steam shelf identities{RESET}  ({len(mapping)} titles)")
    colours = {"observed": GREEN, "derived": BLUE, "guess": YELLOW,
               "runtime": RESET, "collision": RED}
    for appid in sorted(mapping, key=lambda a: int(a) if a.isdigit() else 0):
        entry = mapping[appid]
        mark = colours.get(entry["source"], YELLOW)
        note(f"  {mark}{appid:>8}{RESET}  {entry['wmclass']:<34} "
            f"{entry['name']}  ({entry['source']})")
    note(f"{GREEN}recorded{RESET} -> {MAP_FILE}")
    return 0

if __name__ == "__main__":
    sys.exit(main())
