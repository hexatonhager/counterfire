"""Build the 21 plain Counterfire plan icons at 96 into art/cfplan96/.

Run from tools/art_cf_planicons96:  python3 gen_plain96.py
Needs ImageMagick `convert` and `montage`.

Same shapes and same 64 design grid as the locked set, no slash cut, so a plain
mark and its locked mark line up pixel for pixel. New files only, the cfplan and
cfplan96 locked files are not touched.
"""
import json
import os
import subprocess
import tempfile

from plan96 import SLOTS, build

SIZES = (96, 48, 32)
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(ROOT, "art", "cfplan96")
PREV = os.path.join(OUT, "previews")
TMP = tempfile.mkdtemp(prefix="cfplan96plain_")

BONE = (0xE8, 0xEC, 0xE6)
GROUNDS = (("panel", (0x0D, 0x0F, 0x0D)), ("background", (0x0C, 0x0E, 0x0D)))
FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"

PLAIN = []
for _slot in ("optic", "muzzle", "under", "mag", "stock", "rail"):
    PLAIN.extend(SLOTS[_slot])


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
    for name in PLAIN:
        for S in SIZES:
            out = os.path.join(OUT, "%s_%d.png" % (name, S))
            build(name, S).save(out)
            made[(name, S)] = out

    man_path = os.path.join(OUT, "cfplan96_manifest.json")
    with open(man_path) as f:
        manifest = json.load(f)
    contrast_out = {}
    for gname, gcol in GROUNDS:
        contrast_out[gname] = {"ground": hexcol(gcol),
                               "value": round(contrast(BONE, gcol), 2)}
    got = {i["name"]: i for i in manifest["icons"]}
    for name in PLAIN:
        got[name] = {"slot": name.split("_")[0], "name": name,
                     "files": {str(S): "%s_%d.png" % (name, S) for S in SIZES}}
    manifest["icons"] = [got[i["name"]] for i in manifest["icons"]]
    for name in PLAIN:
        if got[name] not in manifest["icons"]:
            manifest["icons"].append(got[name])
    manifest["plain"] = ("21 plain marks at 96, 48 and 32, same shapes as the "
                         "cfplan set, no slash cut, so plain and locked line up")
    manifest["contrast"] = contrast_out
    manifest["sheets"] = {
        "locked": "previews/contact-sheet_locked_96_48_32.png",
        "all": "previews/contact-sheet_all_96_48_32.png",
    }

    # Contact sheet: 29 marks, panel row then background row, all three sizes.
    box = 96 + 2 * 10
    cells = []
    for name in PLAIN + [i["name"] for i in manifest["icons"] if i["name"] not in PLAIN]:
        for gname, gcol in GROUNDS:
            for S in SIZES:
                cell = os.path.join(TMP, "c_%s_%s_%d.png" % (name, gname, S))
                run(["convert", "-size", "%dx%d" % (box, box + 34), "xc:" + hexcol(gcol),
                     made.get((name, S), os.path.join(OUT, "%s_%d.png" % (name, S))),
                     "-gravity", "north", "-geometry", "+0+%d" % ((box - S) // 2),
                     "-composite", "-font", FONT, "-pointsize", "12", "-fill", hexcol(BONE),
                     "-gravity", "south", "-annotate", "+0+4",
                     "%s %d\n%.2f:1" % (gname, S, contrast(BONE, gcol)), cell])
                cells.append(cell)
    sheet = os.path.join(PREV, "contact-sheet_all_96_48_32.png")
    run(["montage"] + cells + ["-tile", "12x", "-geometry", "+3+3",
                               "-background", "#0a0e14", sheet])

    with open(man_path, "w") as f:
        json.dump(manifest, f, indent=2)
        f.write("\n")
    print("plain icons:", len(PLAIN), "files:", len(made),
          "total in manifest:", len(manifest["icons"]))


if __name__ == "__main__":
    main()
