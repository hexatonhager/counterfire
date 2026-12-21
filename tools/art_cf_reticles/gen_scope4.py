"""Build the Counterfire 4X scope reticle into art/cfreticle/.

Run from tools/art_cf_reticles:  python3 gen_scope4.py
Needs ImageMagick `convert` and `montage` for the contact sheet.
New files only. No other reticle file is touched.
"""
import json
import os
import subprocess
import tempfile

from scope4 import build_scope4

SIZES = (128, 64)
NAME = "reticle_optic_scope4"
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(ROOT, "art", "cfreticle")
PREV = os.path.join(OUT, "previews")
TMP = tempfile.mkdtemp(prefix="cfscope4_")

BONE = (0xE8, 0xEC, 0xE6)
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
    for S in SIZES:
        out = os.path.join(OUT, "%s_%d.png" % (NAME, S))
        build_scope4(S).save(out)
        made[S] = out

    manifest = {
        "kind": "counterfire_reticles_scope4",
        "colour": "#e8ece6",
        "sizes": list(SIZES),
        "alpha": "0 or 255 only, transparent cuts for tinting",
        "base": "freebuff/art-cf-reticles cb590dd",
        "note": "The 4X optic reticle. Used with the scope4 art at 128 and 64. "
                "Crosshair gap 9 px on the 128 grid, 4.5 px at 64.",
        "reticles": [{
            "name": NAME,
            "files": {str(S): "%s_%d.png" % (NAME, S) for S in SIZES},
            "optic": "optic_scope4",
        }],
        "contrast": {},
    }
    cells = []
    for gname, gcol in GROUNDS:
        c = contrast(BONE, gcol)
        manifest["contrast"][gname] = {"ground": hexcol(gcol), "value": round(c, 2)}
        for S in SIZES:
            pad = 20
            w = max(S + pad * 2, 210)
            cell = os.path.join(TMP, "cell_%s_%d.png" % (gname, S))
            run(["convert", "-size", "%dx%d" % (w, w + 30), "xc:" + hexcol(gcol),
                 made[S], "-gravity", "north", "-geometry", "+0+%d" % pad,
                 "-composite", "-font", "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
                 "-pointsize", "13", "-fill", hexcol(BONE),
                 "-gravity", "south", "-annotate", "+0+6",
                 "%s %d px  %.2f:1" % (gname, S, c), cell])
            cells.append(cell)
    sheet = os.path.join(PREV, "contact-sheet_scope4_panel_bg_128_64.png")
    run(["montage"] + cells + ["-tile", "4x1", "-geometry", "+4+4",
                               "-background", "#0a0e14", sheet])
    manifest["sheet"] = os.path.relpath(sheet, OUT)

    with open(os.path.join(OUT, "cfreticle_scope4_manifest.json"), "w") as f:
        json.dump(manifest, f, indent=2)
        f.write("\n")
    print("wrote", ", ".join(os.path.basename(p) for p in made.values()), "and the sheet")


if __name__ == "__main__":
    main()
