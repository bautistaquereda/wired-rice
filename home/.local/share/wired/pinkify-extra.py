#!/usr/bin/env python3
"""Adds pink versions of app icons that Papirus doesn't have (hicolor / pixmaps / flatpak / absolute paths)
into Papirus-Wired-Pink/<size>/apps. Absolute-path icons are written to ~/.local/share/wired/pink-icons/."""
import os, sys, glob, re, colorsys, importlib.util
from PIL import Image
H = os.path.expanduser("~")
T = f"{H}/.local/share/icons/Papirus-Wired-Pink"
spec = importlib.util.spec_from_file_location("pk", f"{H}/.local/share/wired/pinkify-icons.py")
src = open(spec.origin).read().replace("\nmain()", "\n")
pk = {}; exec(compile(src, "pk", "exec"), pk)
ROOTS = ["/usr/share/icons/hicolor", "/var/lib/flatpak/exports/share/icons/hicolor",
         f"{H}/.local/share/flatpak/exports/share/icons/hicolor", f"{H}/.local/share/icons/hicolor"]

def find(name):
    c = []
    for r in ROOTS:
        c += glob.glob(f"{r}/*/apps/{name}.png") + glob.glob(f"{r}/*/apps/{name}.svg")
    c += glob.glob(f"/usr/share/pixmaps/{name}.png") + glob.glob(f"/usr/share/pixmaps/{name}.svg")
    def score(p):
        if p.endswith(".svg"): return 10 ** 6
        try: return Image.open(p).size[0]
        except Exception: return 0
    return max(c, key=score) if c else None

def pink_png(src, dst):
    im = Image.open(src).convert("RGBA"); px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a == 0: continue
            hexs = "%02x%02x%02x" % (r, g, b)
            t = pk["tint"](hexs, False)
            px[x, y] = (int(t[1:3], 16), int(t[3:5], 16), int(t[5:7], 16), a)
    os.makedirs(os.path.dirname(dst), exist_ok=True); im.save(dst)

def do(name, path=None):
    p = path or find(name)
    if not p: print(f"  ?? {name}: source not found"); return None
    if p.endswith(".svg"):
        dst = f"{T}/64x64/apps/{name}.svg" if not path else f"{H}/.local/share/wired/pink-icons/{name}.svg"
        os.makedirs(os.path.dirname(dst), exist_ok=True)
        open(dst, "w").write(pk["recolor"](open(p, encoding="utf-8", errors="ignore").read(), False))
    else:
        w = Image.open(p).size[0]
        sz = min([s for s in (16, 22, 24, 32, 48, 64, 96, 128) if s >= w] or [128])
        dst = f"{T}/{sz}x{sz}/apps/{name}.png" if not path else f"{H}/.local/share/wired/pink-icons/{name}.png"
        pink_png(p, dst)
    print(f"  ok {name} <- {p}"); return dst

def theme_names():
    have = set()
    for d in glob.glob(T + "/*/*/"): have |= {os.path.splitext(f)[0] for f in os.listdir(d)}
    return have

def auto():
    """scan every visible app launcher; give a pink icon to the ones that don't have one yet"""
    have = theme_names(); seen = set(); app_dir = f"{H}/.local/share/applications"
    dirs = [f"{H}/.local/share"] + os.environ.get("XDG_DATA_DIRS", "/usr/local/share:/usr/share").split(":") + ["/var/lib/snapd/desktop"]
    for d in dirs:
        for f in sorted(glob.glob(d.rstrip("/") + "/applications/**/*.desktop", recursive=True)):
            b = os.path.basename(f)
            if b in seen: continue
            seen.add(b)
            icon = None; nd = False; entry = False
            for line in open(f, encoding="utf-8", errors="ignore").read().splitlines():
                if line.startswith("["): entry = line.strip() == "[Desktop Entry]"; continue
                if not entry: continue
                if line.startswith("Icon="): icon = line[5:].strip()
                elif line.strip() in ("NoDisplay=true", "Hidden=true"): nd = True
            if nd or not icon or icon.startswith(f"{H}/.local/share/wired/pink-icons/"): continue
            if not icon.startswith("/"):
                if icon in have or icon.startswith("wired-"): continue
                if do(icon): have.add(icon)
                continue
            # absolute path icon (snaps, installers): prefer a Papirus design with a similar name, else recolor the file
            stem = os.path.splitext(b)[0].split("_")[0].lower(); cands = [stem]
            while "-" in stem: stem = stem.rsplit("-", 1)[0]; cands.append(stem)
            new = next((c for c in cands if c in have), None)
            if not new and os.path.isfile(icon):
                dst = do(os.path.splitext(os.path.basename(b))[0], icon); new = dst
            if not new: continue
            out = os.path.join(app_dir, b)
            if os.path.realpath(f) != os.path.realpath(out):
                os.makedirs(app_dir, exist_ok=True); open(out, "w").write(open(f, encoding="utf-8", errors="ignore").read())
            txt = open(out).read().split("\n")
            entry = False
            for i, line in enumerate(txt):
                if line.startswith("["): entry = line.strip() == "[Desktop Entry]"
                elif entry and line.startswith("Icon="): txt[i] = "Icon=" + new
            open(out, "w").write("\n".join(txt)); print(f"  launcher {b} -> {new}")

if sys.argv[1:] == ["--auto"]: auto()
else:
    for a in sys.argv[1:]:
        if a.startswith("/"): do(os.path.splitext(os.path.basename(a))[0], a)
        else: do(a)
