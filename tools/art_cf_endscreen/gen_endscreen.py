"""Write the Counterfire win and loss panels, a tinted preview and a contact sheet."""
import json
import os
import subprocess

from endscreen import draw_panel

OUT = "art/cfend"
TMP = "art/cfend/tmp"
SIZES = [(512, 288), (256, 144)]
KINDS = ["win", "loss"]

os.makedirs(OUT, exist_ok=True)
os.makedirs(TMP, exist_ok=True)

for kind in KINDS:
    for (w, h) in SIZES:
        draw_panel(kind, w, h).save(os.path.join(OUT, "%s_panel_%dx%d.png" % (kind, w, h)))

# previews: the same plate on the dark UI ground, and tinted as the game will
DARK = "rgb(12,14,13)"
TINTS = {"win": "rgb(224,160,48)", "loss": "rgb(194,59,46)"}
for kind in KINDS:
    src = os.path.join(OUT, "%s_panel_512x288.png" % kind)
    plain = os.path.join(OUT, "previews", "%s_on_dark.png" % kind)
    tinted = os.path.join(OUT, "previews", "%s_tinted.png" % kind)
    os.makedirs(os.path.join(OUT, "previews"), exist_ok=True)
    subprocess.run(["convert", src, "-background", DARK, "-alpha", "remove", "-alpha", "off",
                    "-bordercolor", DARK, "-border", "12", plain], check=True)
    subprocess.run(["convert", src, "-fill", TINTS[kind], "-colorize", "100",
                    "-background", DARK, "-alpha", "remove", "-alpha", "off",
                    "-bordercolor", DARK, "-border", "12", tinted], check=True)

# contact sheet: plain and tinted, 2 columns
cells = []
for kind in KINDS:
    for tag in ("on_dark", "tinted"):
        cells.append(os.path.join(OUT, "previews", "%s_%s.png" % (kind, tag)))
subprocess.run(["montage"] + cells + ["-tile", "2x2", "-geometry", "+6+6",
                                     "-background", "rgb(20,27,35)",
                                     os.path.join(OUT, "contact-sheet.png")], check=True)

sizes = {}
for kind in KINDS:
    for (w, h) in SIZES:
        path = os.path.join(OUT, "%s_panel_%dx%d.png" % (kind, w, h))
        out = subprocess.check_output(["identify", "-format", "%wx%h %[channels]", path]).decode()
        sizes[os.path.basename(path)] = out

manifest = {
    "set": "cf_end_screens",
    "game": "Counterfire",
    "design": [512, 288],
    "sizes": [[512, 288], [256, 144]],
    "fill": "one colour, bone #e8ece6, tint in game (amber for win, red #c23b2e for loss)",
    "ground": "transparent interior, so the dark end screen shows through",
    "layout": {
        "frame": "4 px ring, r 18, inner guide hairline at inset 14",
        "header_rule_y": 96,
        "score_band": [112, 196],
        "retry_button": [158, 226, 354, 270],
        "emblem": {"centre": [64, 56], "radius": 34},
    },
    "files": ["art/cfend/%s_panel_%dx%d.png" % (k, w, h) for k in KINDS for (w, h) in SIZES],
    "previews": ["art/cfend/previews/%s_on_dark.png" % k for k in KINDS]
                + ["art/cfend/previews/%s_tinted.png" % k for k in KINDS],
    "checked": sizes,
}
with open(os.path.join(OUT, "cfend_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=2)
    f.write("\n")

print("done")
