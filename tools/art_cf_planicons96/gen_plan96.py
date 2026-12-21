"""Build the Counterfire 96 plan icon set into art/cfplan96/.

Run from tools/art_cf_planicons96:  python3 gen_plan96.py
Needs ImageMagick `convert` and `montage`.

The eight locked slot icons at 96, 48 and 32. Flat fill, one diagonal slash
cut, no dither. New files only, the cfplan set is unchanged.
"""
import json
import os
import subprocess
import tempfile

from plan96 import LOCKED, build

SIZES = (96, 48, 32)
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(ROOT, "art", "cfplan96")
PREV = os.path.join(OUT, "previews")
TMP = tempfile.mkdtemp(prefix="cfplan96_")

BONE = (0xE8, 0xEC, 0xE6)
GROUNDS = (("panel", (0x0D, 0x0F, 0x0D)), ("background", (0x0C, 0x0E, 0x0D)))
FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"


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
    for name in LOCKED:
        for S in SIZES:
            out = os.path.join(OUT, "%s_%d.png" % (name, S))
            build(name, S).save(out)
            made[(name, S)] = out

    contrast_out = {}
    for gname, gcol in GROUNDS:
        contrast_out[gname] = {
            "ground": hexcol(gcol),
            "value": round(contrast(BONE, gcol), 2),
        }

    manifest = {
        "kind": "counterfire_planning_attachment_icons_96",
        "colour": "#e8ece6",
        "sizes": list(SIZES),
        "alpha": "0 or 255 only, transparent cuts for tinting",
        "base": "Counterfire main 70e240a",
        "locked": "full silhouette, flat fill, one diagonal slash cut, gap 6 and "
                  "bar 3.5 on the 64 grid, no dither",
        "names": "same as the cfplan set, so a swap is by name",
        "note": "State pips are unchanged. They stay in the cfatt set at 32.",
        "contrast": contrast_out,
        "icons": [],
    }
    for name in LOCKED:
        manifest["icons"].append({
            "slot": name.split("_")[0],
            "name": name,
            "files": {str(S): "%s_%d.png" % (name, S) for S in SIZES},
        })

    # Contact sheet: one block per icon, panel row then background row, all three sizes.
    box = 96 + 2 * 10
    cells = []
    for name in LOCKED:
        for gname, gcol in GROUNDS:
            for S in SIZES:
                cell = os.path.join(TMP, "c_%s_%s_%d.png" % (name, gname, S))
                run(["convert", "-size", "%dx%d" % (box, box + 34), "xc:" + hexcol(gcol),
                     made[(name, S)], "-gravity", "north", "-geometry", "+0+%d" % ((box - S) // 2),
                     "-composite", "-font", FONT, "-pointsize", "12", "-fill", hexcol(BONE),
                     "-gravity", "south", "-annotate", "+0+4",
                     "%s %d\n%.2f:1" % (gname, S, contrast(BONE, gcol)), cell])
                cells.append(cell)
    sheet = os.path.join(PREV, "contact-sheet_locked_96_48_32.png")
    run(["montage"] + cells + ["-tile", "6x8", "-geometry", "+3+3",
                               "-background", "#0a0e14", sheet])
    manifest["sheet"] = os.path.relpath(sheet, OUT)

    with open(os.path.join(OUT, "cfplan96_manifest.json"), "w") as f:
        json.dump(manifest, f, indent=2)
        f.write("\n")
    print("icons:", len(LOCKED), "files:", len(made))


if __name__ == "__main__":
    main()
