"""Build the Counterfire controller glyphs and menu focus frames into art/cfgamepad/.

Run from tools/art_cf_gamepad:  python3 gen_glyphs.py
Needs ImageMagick `convert` and `montage`.
"""
import json
import os
import subprocess
import tempfile

from glyphs import INK, NAMES, build

SIZES = (64, 32)
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(ROOT, "art", "cfgamepad")
PREV = os.path.join(OUT, "previews")
TMP = tempfile.mkdtemp(prefix="cfpad_")
FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
GROUNDS = (("panel", (0x0D, 0x0F, 0x0D)), ("background", (0x0C, 0x0E, 0x0D)))


def run(args):
    r = subprocess.run(args, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
    if r.returncode != 0:
        raise SystemExit("failed: %s\n%s" % (" ".join(args), r.stderr))


def hexcol(c):
    return "#%02x%02x%02x" % c


def lum(c):
    def f(v):
        v = v / 255.0
        return v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4
    return 0.2126 * f(c[0]) + 0.7152 * f(c[1]) + 0.0722 * f(c[2])


def contrast(a, b):
    la, lb = lum(a), lum(b)
    hi, lo = max(la, lb), min(la, lb)
    return (hi + 0.05) / (lo + 0.05)


def main():
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(PREV, exist_ok=True)
    made = {}
    for name in NAMES:
        for S in SIZES:
            path = os.path.join(OUT, "%s_%d.png" % (name, S))
            build(name, S).save(path)
            made[(name, S)] = path

    manifest = {
        "kind": "counterfire_controller_glyphs",
        "colour": hexcol(INK[:3]),
        "sizes": list(SIZES),
        "alpha": "0 or 255 only, tint in game",
        "base": "Counterfire main 70e240a",
        "design": "64 grid, letters cut from DejaVu Sans Bold and thresholded, "
                  "so no hand drawn letter shapes",
        "focus": "menu_focus 4 unit frame, menu_focus_soft 2 unit frame, corner "
                 "radius 8, safe to 9 slice with 12 px corners",
        "contrast": {},
        "glyphs": [],
    }
    for gname, gcol in GROUNDS:
        manifest["contrast"][gname] = {"ground": hexcol(gcol),
                                      "value": round(contrast(INK[:3], gcol), 2)}
    for name in NAMES:
        manifest["glyphs"].append({
            "name": name,
            "files": {str(S): "%s_%d.png" % (name, S) for S in SIZES},
        })

    for gname, gcol in GROUNDS:
        for S in SIZES:
            pad = 14 if S == 64 else 10
            cells = []
            for name in NAMES:
                cell = os.path.join(TMP, "cell_%s_%s_%d.png" % (gname, name, S))
                run(["convert", "-size", "%dx%d" % (S + pad * 2, S + pad * 2), "xc:" + hexcol(gcol),
                     made[(name, S)], "-gravity", "center", "-composite", cell])
                cells.append(cell)
            sheet = os.path.join(PREV, "contact-sheet_%s_%d.png" % (gname, S))
            run(["montage", "-font", FONT] + cells
                + ["-tile", "6x3", "-geometry", "+3+3", "-background", hexcol(gcol), sheet])

    print("glyphs:", len(NAMES), "files:", len(made),
          "contrast:", {k: v["value"] for k, v in manifest["contrast"].items()})


if __name__ == "__main__":
    main()
