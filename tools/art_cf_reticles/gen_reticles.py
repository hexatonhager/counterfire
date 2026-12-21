"""Build the Counterfire reticle set into art/cfreticle/.

Run from tools/art_cf_reticles:  python3 gen_reticles.py
Needs ImageMagick `montage` for the contact sheets.
"""
import json
import os
import subprocess
import tempfile

from reticles import NAMES, build

SIZES = (128, 64)
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(ROOT, "art", "cfreticle")
PREV = os.path.join(OUT, "previews")
TMP = tempfile.mkdtemp(prefix="cfreticle_")


def run(args):
    r = subprocess.run(args, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
    if r.returncode != 0:
        raise SystemExit("failed: %s\n%s" % (" ".join(args), r.stderr))


def main():
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(PREV, exist_ok=True)
    manifest = {
        "kind": "counterfire_reticles",
        "colour": "#e8ece6",
        "sizes": list(SIZES),
        "alpha": "0 or 255 only, transparent cuts for tinting",
        "base": "main 70e240a",
        "notes": "centre clear, a 12 px margin at 64 is kept empty, no text",
        "reticles": [],
    }
    made = {}
    for name in NAMES:
        for S in SIZES:
            out = os.path.join(OUT, "%s_%d.png" % (name, S))
            build(name, S).save(out)
            made[(name, S)] = out

    for name in NAMES:
        manifest["reticles"].append({
            "name": name,
            "files": {str(S): "%s_%d.png" % (name, S) for S in SIZES},
        })
    with open(os.path.join(OUT, "cfreticle_manifest.json"), "w") as f:
        json.dump(manifest, f, indent=2)
        f.write("\n")

    for tag, bg in (("dark", "#14160f"), ("light", "#a8b0b4")):
        for S in SIZES:
            pad = 24 if S == 128 else 16
            cells = []
            for name in NAMES:
                cell = os.path.join(TMP, "cell_%s_%s_%d.png" % (tag, name, S))
                run(["convert", "-size", "%dx%d" % (S + pad * 2, S + pad * 2), "xc:" + bg,
                     made[(name, S)], "-gravity", "center", "-composite", cell])
                cells.append(cell)
            tile = "4x2"
            sheet = os.path.join(PREV, "contact-sheet_%s_%d.png" % (tag, S))
            run(["montage"] + cells + ["-tile", tile, "-geometry", "+3+3",
                                       "-background", bg, sheet])
    print("reticles:", len(NAMES), "files:", len(made))


if __name__ == "__main__":
    main()
