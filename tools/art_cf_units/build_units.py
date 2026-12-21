"""Build the Counterfire sharp unit frames, manifest and previews.

Run from the repo root:
    python3 tools/art_cf_units/build_units.py

Hard-edged shapes only, alpha is 0 or 255 (plus one flat cast shadow), so
there is no blur halo at any scale.
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

from hardpaint import C  # noqa: E402
import units  # noqa: E402

OUT = os.path.join(HERE, "..", "..", "art", "units256")
SAND = (196, 173, 133, 255)
PANEL = (13, 15, 13, 255)

FRAMES = [
    ("usa_rifleman_stand", "usa_rifleman", "stand", lambda: units.stand()),
    ("usa_rifleman_prone", "usa_rifleman", "prone", lambda: units.prone()),
    ("usa_squad_leader_stand", "usa_squad_leader", "stand", lambda: units.stand(leader=True)),
    ("usa_team_leader_stand", "usa_team_leader", "stand", lambda: units.stand(team=True)),
]


def scale_nearest(c, w, h):
    out = C(w, h)
    sx, sy = c.w / w, c.h / h
    for y in range(h):
        syy = min(c.h - 1, int(y * sy))
        for x in range(w):
            out.px[y][x] = c.px[syy][min(c.w - 1, int(x * sx))]
    return out


def paste(dst, src, ox, oy):
    for y in range(src.h):
        for x in range(src.w):
            col = src.px[y][x]
            if col is not None:
                dx, dy = ox + x, oy + y
                if 0 <= dx < dst.w and 0 <= dy < dst.h:
                    dst.px[dy][dx] = col


def row_sheet(canvases, bg, cell=128, pad=8):
    n = len(canvases)
    w = pad + n * (cell + pad)
    h = cell + 2 * pad
    sheet = C(w, h, bg)
    for i, c in enumerate(canvases):
        paste(sheet, scale_nearest(c, cell, cell), pad + i * (cell + pad), pad)
    return sheet


def main():
    os.makedirs(os.path.join(OUT, "previews"), exist_ok=True)
    made = []
    for name, actor, stance, fn in FRAMES:
        c = fn()
        assert c.w == 256 and c.h == 256
        c.save(os.path.join(OUT, name + ".png"))
        made.append(c)
    previews = [
        ("units_sand.png", row_sheet(made, SAND)),
        ("units_panel.png", row_sheet(made, PANEL)),
        ("units_48px_sand.png", row_sheet([scale_nearest(c, 48, 48) for c in made], SAND, cell=48, pad=6)),
        ("units_48px_panel.png", row_sheet([scale_nearest(c, 48, 48) for c in made], PANEL, cell=48, pad=6)),
    ]
    for fn, sheet in previews:
        sheet.save(os.path.join(OUT, "previews", fn))
    manifest = {
        "project": "counterfire",
        "set": "units256",
        "version": 1,
        "date": "2026-12-21",
        "style": "sharp top-down, hard edges, flat colour bands, no blur halo",
        "frame_px": [256, 256],
        "anchor_px": [128, 128],
        "anchor": "ground point under the torso centre, same as the 96 px library cells",
        "facing": "N (north, rifle to the top of the frame); the game picks a direction row today, these single frames are the N pose",
        "alpha": "true alpha, every pixel is 0 or 255; one flat cast shadow at alpha 70",
        "previews": [p[0] for p in previews],
        "preview_order": [f[0] for f in FRAMES],
        "frames": [
            {
                "file": name + ".png",
                "id": actor + ":" + stance + ":n",
                "actor": actor,
                "stance": stance,
                "swaps": "sprites/actors/us_army/%s/%s_%s.png (96 px library cell), N row frame 0" % (actor, actor, stance),
            }
            for name, actor, stance, _ in FRAMES
        ],
    }
    with open(os.path.join(OUT, "units256_manifest.json"), "w") as f:
        json.dump(manifest, f, indent=2)
        f.write("\n")
    print("wrote", len(FRAMES), "frames to", os.path.normpath(OUT))


if __name__ == "__main__":
    main()
