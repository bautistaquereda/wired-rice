#!/usr/bin/env python3
"""Builds ~/.local/share/icons/Papirus-Wired-Pink: every Papirus icon recolored to the wired pink hue.
Color icons keep their light/shade (only hue+saturation change); small symbolic icons become flat pastel pink.
Usage: pinkify-icons.py [--only name1,name2]   (--only = quick test on a few icon names)"""
import os, re, sys, colorsys, shutil
HOME = os.path.expanduser("~")
SRC = f"{HOME}/.local/share/icons/Papirus-Wired"
DARK = "/usr/share/icons/Papirus-Dark"
OUT = f"{HOME}/.local/share/icons/Papirus-Wired-Pink"
HUE = 335 / 360
PINK, LIGHT, HOT = "#f5a9c8", "#ffc4dc", "#e0607e"
SYMBOLIC = {"8x8", "16x16", "16x16@2x", "18x18", "18x18@2x", "22x22", "22x22@2x", "24x24", "24x24@2x"}
HEX = re.compile(r'(?<![\w(&])#([0-9a-fA-F]{6}|[0-9a-fA-F]{3})(?![\w-])')
STYLE = re.compile(r'(\.ColorScheme-(\w+)\s*\{\s*color\s*:\s*)#[0-9a-fA-F]{3,6}')
SCHEME = {"Text": PINK, "Background": "#0b0a0f", "Highlight": LIGHT, "ViewText": PINK, "ViewBackground": "#0b0a0f",
          "ViewHover": LIGHT, "ViewFocus": LIGHT, "ButtonText": PINK, "ButtonBackground": "#0b0a0f",
          "ButtonHover": LIGHT, "ButtonFocus": LIGHT, "NeutralText": LIGHT, "PositiveText": LIGHT, "NegativeText": HOT}

def tint(hexs, symbolic):
    h = hexs if len(hexs) == 6 else "".join(c * 2 for c in hexs)
    r, g, b = (int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))
    hh, l, s = colorsys.rgb_to_hls(r, g, b)
    if symbolic and s < 0.15:
        if l > 0.55: return PINK          # light strokes of dark-theme symbolic icons
        if l < 0.12: return "#" + h        # keep near-black shadows
    ns = min(0.72, 0.28 + 0.50 * s) if s >= 0.06 else 0.20
    l = l + (1 - l) * 0.16                  # lean toward the pastel palette
    if l > 0.96 or l < 0.04: ns = 0        # pure white / black stay neutral highlights
    r, g, b = colorsys.hls_to_rgb(HUE, l, ns)
    return "#%02x%02x%02x" % (round(r * 255), round(g * 255), round(b * 255))

def recolor(text, symbolic):
    text = STYLE.sub(lambda m: m.group(1) + SCHEME.get(m.group(2), PINK), text)
    return HEX.sub(lambda m: tint(m.group(1), symbolic), text)

def main():
    only = None
    if "--only" in sys.argv: only = set(sys.argv[sys.argv.index("--only") + 1].split(","))
    if not only and os.path.isdir(OUT): shutil.rmtree(OUT)
    os.makedirs(OUT, exist_ok=True)
    done = {}   # (realpath, symbolic) -> first output path (later copies are hardlinks)
    n_new = n_link = n_png = 0
    for size in sorted(os.listdir(SRC)):
        sp = os.path.join(SRC, size)
        if not os.path.isdir(sp): continue
        sym = size in SYMBOLIC
        for ctx in sorted(os.listdir(sp)):
            d = os.path.join(sp, ctx)
            dark = os.path.join(DARK, size, ctx)
            if ctx != "places" and os.path.isdir(dark) and not os.path.islink(dark): d = dark
            if not os.path.isdir(d): continue
            od = os.path.join(OUT, size, ctx); os.makedirs(od, exist_ok=True)
            for name in os.listdir(d):
                if only and os.path.splitext(name)[0] not in only: continue
                src = os.path.join(d, name); real = os.path.realpath(src)
                if not os.path.isfile(real): continue
                dst = os.path.join(od, name)
                if os.path.lexists(dst): continue
                key = (real, sym)
                if key in done:
                    os.link(done[key], dst); n_link += 1; continue
                if real.endswith(".svg"):
                    with open(real, encoding="utf-8", errors="surrogateescape") as f: t = f.read()
                    with open(dst, "w", encoding="utf-8", errors="surrogateescape") as f: f.write(recolor(t, sym))
                    n_new += 1
                else:
                    shutil.copy2(real, dst); n_png += 1
                done[key] = dst
    idx = open(os.path.join(SRC, "index.theme")).read()
    idx = idx.replace("Name=Papirus-Wired", "Name=Papirus-Wired-Pink", 1)
    idx = idx.replace("Comment=Papirus icon theme for dark themes", "Comment=Papirus recolored to wired pink", 1)
    idx = re.sub(r"^Inherits=.*$", "Inherits=Papirus-Wired,Papirus-Dark,breeze-dark,hicolor", idx, count=1, flags=re.M)
    idx = re.sub(r"^FollowsColorScheme=.*$", "FollowsColorScheme=false", idx, count=1, flags=re.M)
    open(os.path.join(OUT, "index.theme"), "w").write(idx)
    print(f"recolored {n_new} svg, {n_link} hardlinks, {n_png} other files copied -> {OUT}")
main()
