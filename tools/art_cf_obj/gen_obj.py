#!/usr/bin/env python3
"""Build the Counterfire objective icons and status pips.

Writes, into art/cfobj/:
  objective_<mode>_96.png   six icons, 96 x 96
  objective_<mode>_48.png   the same six drawn again at 48 x 48
  pip_held_32.png           32 x 32
  pip_contested_32.png      32 x 32
  contact.png               every icon at 96 with its file name, the 48 row below
  cfobj_manifest.json
  previews/                 contact sheet on dark and light, 48 row on the map ground

Needs ImageMagick (montage, convert) for the contact sheet and previews only.
Run from this directory: python3 gen_obj.py
"""
import json
import os
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import obj  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(REPO, "art", "cfobj")
PREV = os.path.join(OUT, "previews")
FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"

NOTE = {
    "capture": "a flag planted on a base plate, inner notch cut out",
    "defend": "a shield with a chevron cut out of it",
    "extract": "an arrow rising out of an open box",
    "destroy": "an eight point burst with a clear core",
    "escort": "two arrows moving right together",
    "survive": "an hourglass, pinched at the waist, with two sand lines",
}


def main():
    os.makedirs(PREV, exist_ok=True)
    for mode, draw in obj.MODES:
        for size in (96, 48):
            obj.render(draw, size, os.path.join(OUT, "objective_%s_%d.png" % (mode, size)), 96.0)
    for name, draw in obj.PIPS:
        obj.render(draw, 32, os.path.join(OUT, "%s_32.png" % name), 32.0)

    big = [os.path.join(OUT, "objective_%s_96.png" % m) for m, _ in obj.MODES]
    small = [os.path.join(OUT, "objective_%s_48.png" % m) for m, _ in obj.MODES]
    pips = [os.path.join(OUT, "%s_32.png" % n) for n, _ in obj.PIPS]

    dark = "#14160f"
    row96 = os.path.join(PREV, "_r96.png")
    row48 = os.path.join(PREV, "_r48.png")
    def labelled(items):
        out = []
        for path, label in items:
            out += ["-label", label, path]
        return out

    subprocess.run(["montage"] + labelled([(f, "%s 96" % m) for (m, _), f in zip(obj.MODES, big)]) + [
        "-font", FONT, "-pointsize", "11", "-fill", "#e8ece6",
        "-background", dark, "-tile", "6x1", "-geometry", "96x96+14+8", "-border", "0",
        row96], check=True)
    small_items = [(f, "%s 48" % m) for (m, _), f in zip(obj.MODES, small)]
    pip_items = [(f, "%s 32" % n.replace("pip_", "")) for (n, _), f in zip(obj.PIPS, pips)]
    subprocess.run(["montage"] + labelled(small_items + pip_items) + [
        "-font", FONT, "-pointsize", "11", "-fill", "#e8ece6",
        "-background", dark, "-tile", "8x1", "-geometry", "88x62+12+8", "-border", "0",
        row48], check=True)
    def box(path):
        out = subprocess.run(["identify", "-format", "%w %h", path], capture_output=True, text=True).stdout.split()
        return int(out[0]), int(out[1])

    w96, h96 = box(row96)
    w48, h48 = box(row48)
    w = max(w96, w48)
    for path, hh in ((row96, h96), (row48, h48)):
        subprocess.run(["convert", path, "-background", dark, "-gravity", "west",
                        "-extent", "%dx%d" % (w, hh), path], check=True)
    subprocess.run(["convert", row96, row48, "-background", dark, "-gravity", "west",
                    "-append", os.path.join(OUT, "contact.png")], check=True)
    subprocess.run(["convert", os.path.join(OUT, "contact.png"),
        "-background", "#e8ece6", "-bordercolor", "#e8ece6", "-border", "12",
        os.path.join(PREV, "contact_light.png")], check=True)
    subprocess.run(["montage"] + small + [
        "-background", "#0c0e0d", "-tile", "6x1", "-geometry", "+8+8",
        os.path.join(PREV, "icons_48_dark.png")], check=True)
    subprocess.run(["montage"] + small + [
        "-background", "#2c2c26", "-tile", "6x1", "-geometry", "+8+8",
        os.path.join(PREV, "icons_48_map.png")], check=True)
    subprocess.run(["montage"] + pips + [
        "-background", dark, "-tile", "4x1", "-geometry", "+8+8",
        os.path.join(PREV, "pips_dark.png")], check=True)
    for tmp in ("_r96.png", "_r48.png", "_row_tmp.png"):
        f = os.path.join(PREV, tmp)
        if os.path.exists(f):
            os.remove(f)

    manifest = {
        "set": "cfobj",
        "game": "Counterfire",
        "style": "one colour silhouettes, holes for the inner detail, so the game can tint them",
        "fill": "#e8ece6",
        "alpha": "0 or 255 only",
        "design_units": 96,
        "frames": {"objective_96": [96, 96], "objective_48": [48, 48], "pip_32": [32, 32]},
        "content_box": [8, 8, 88, 88],
        "objectives": [
            {
                "mode": m,
                "note": NOTE[m],
                "file_96": "art/cfobj/objective_%s_96.png" % m,
                "file_48": "art/cfobj/objective_%s_48.png" % m,
            }
            for m, _ in obj.MODES
        ],
        "pips": [
            {"state": "held", "note": "one solid block", "file": "art/cfobj/pip_held_32.png"},
            {"state": "contested", "note": "the block split in two with a gap", "file": "art/cfobj/pip_contested_32.png"},
        ],
        "contact": "art/cfobj/contact.png",
    }
    with open(os.path.join(OUT, "cfobj_manifest.json"), "w") as f:
        json.dump(manifest, f, indent=2)
        f.write("\n")
    print("wrote %d icons, %d pips, contact.png and manifest" % (len(obj.MODES), len(obj.PIPS)))


if __name__ == "__main__":
    main()
