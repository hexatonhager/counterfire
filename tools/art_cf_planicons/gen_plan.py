"""Build the Counterfire planning attachment icons into art/cfplan/.

Run from tools/art_cf_planicons:  python3 gen_plan.py
"""
import json
import os
import subprocess
import tempfile

from planicons import LOCKED, SLOTS, build, icon_list

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(ROOT, "art", "cfplan")
PREV = os.path.join(OUT, "previews")
SIZES = (64, 32)
TMP = tempfile.mkdtemp(prefix="cfplan_")


def run(args):
    r = subprocess.run(args, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
    if r.returncode != 0:
        raise SystemExit("failed: %s\n%s" % (" ".join(args), r.stderr))


def main():
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(PREV, exist_ok=True)
    items = icon_list()
    manifest = {
        "kind": "counterfire_planning_attachment_icons",
        "colour": "#e8ece6",
        "sizes": list(SIZES),
        "alpha": "0 or 255 only, transparent cuts for tinting",
        "base": "main 70e240a",
        "locked": "same shape dithered to about 60 percent fill plus a diagonal slash",
        "slots": {k: v for k, v in SLOTS.items()},
        "locked_names": LOCKED,
        "icons": [],
    }
    made = {}
    for slot, name in items:
        entry = {"slot": slot, "name": name, "files": {}}
        for S in SIZES:
            out = os.path.join(OUT, "%s_%d.png" % (name, S))
            build(name, S).save(out)
            made[(name, S)] = out
            entry["files"][str(S)] = "%s_%d.png" % (name, S)
        manifest["icons"].append(entry)

    with open(os.path.join(OUT, "cfplan_manifest.json"), "w") as f:
        json.dump(manifest, f, indent=2)
        f.write("\n")

    for tag, bg in (("dark", "#14160f"), ("light", "#d2d6d8")):
        for S in SIZES:
            cells = []
            for slot, name in items:
                cell = os.path.join(TMP, "cell_%s_%s_%d.png" % (tag, name, S))
                run(["convert", "-size", "%dx%d" % (S + 16, S + 16), "xc:" + bg,
                     made[(name, S)], "-gravity", "center", "-composite", cell])
                cells.append(cell)
            sheet = os.path.join(PREV, "contact-sheet_%s_%d.png" % (tag, S))
            run(["montage"] + cells + ["-tile", "6x5" if S == 64 else "8x4",
                                       "-geometry", "%dx%d+5+5" % (S + 16, S + 16),
                                       "-background", bg, sheet])
    print("icons:", len(items), "files:", len(made))


if __name__ == "__main__":
    main()
