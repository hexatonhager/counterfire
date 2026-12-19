#!/usr/bin/env python3
"""Build the wave 5 input pack for the Counterfire actor AI upscale.

Reads the stand sheets in art/sprites/actors, crops the stand idle frame
(column 0) and the first stand fire frame (column 10) for the 8 facings of two
riflemen, puts each on a flat #00A0E0 background and scales it to 1024x1024.
Writes refs/*.png, manifest.json and prompts.md.

Run from the repo root:
    python3 tools/ai_actor_wave5/build_pack.py
"""
from __future__ import annotations

import json
from pathlib import Path

from PIL import Image

HERE = Path(__file__).resolve().parent
REPO = HERE.parents[1]
BG = (0, 160, 224)  # #00A0E0
SIZE = 1024
CELL = 96
# stand sheet: idle 0, walk 1-8, aim 9, fire 10-11, reload 12-17, hit 18,
# surrender 19-20, dead 21. Wave 3 took aim (9); this wave takes idle (0) and
# the first fire frame (10). Column 11 is the second fire frame and is not taken.
STATES = [
    (0, "idle", "standing relaxed, weapon held low and ready"),
    (10, "fire", "standing, weapon raised and firing forward with a muzzle flash"),
]

DIRS = [
    ("N", "facing the top of the image"),
    ("NE", "facing the top right of the image"),
    ("E", "facing the right of the image"),
    ("SE", "facing the bottom right of the image"),
    ("S", "facing the bottom of the image"),
    ("SW", "facing the bottom left of the image"),
    ("W", "facing the left of the image"),
    ("NW", "facing the top left of the image"),
]

ACTORS = [
    ("usa_rifleman", "art/sprites/actors/us_army/usa_rifleman/usa_rifleman_stand.png",
     "a US Army rifleman in desert tan uniform, helmet, plate carrier, backpack and a carbine"),
    ("ins_rifleman", "art/sprites/actors/insurgent/ins_rifleman/ins_rifleman_stand.png",
     "an insurgent rifleman in dark olive and brown clothing, a red-and-white checked headscarf, chest rig and an AK-style rifle"),
]

PROMPT = (
    "Redraw this top-down game sprite as a detailed, realistic military illustration. "
    "The reference is a single infantryman seen straight from above, {dir_word}. "
    "Keep exactly the same top-down orthographic camera, the same facing direction, the same pose "
    "({pose}), the same body proportions, the same uniform, "
    "colours, helmet, vest, backpack and weapon, and the same overall silhouette. "
    "The soldier is {desc}. Do not add, remove or change any equipment. "
    "The soldier must be fully inside the frame, centred, with a wide empty margin. "
    "Single flat solid background colour #00A0E0, no ground, no shadow, no text, no border, "
    "no watermark, no UI. Crisp edges and clear shapes that still read when shrunk to 48 pixels."
)


def main() -> None:
    refs = HERE / "refs"
    refs.mkdir(exist_ok=True)
    entries = []
    n = 0
    for actor, sheet_rel, desc in ACTORS:
        sheet = Image.open(REPO / sheet_rel).convert("RGBA")
        for col, state, pose in STATES:
            for row, (dname, dword) in enumerate(DIRS):
                n += 1
                out_id = f"{n:02d}_{actor}_{state}_{dname}"
                frame = sheet.crop((col * CELL, row * CELL, (col + 1) * CELL, (row + 1) * CELL))
                canvas = Image.new("RGBA", (CELL, CELL), BG + (255,))
                canvas.alpha_composite(frame)
                ref = canvas.resize((SIZE, SIZE), Image.LANCZOS).convert("RGB")
                ref_name = out_id + "_ref.png"
                ref.save(refs / ref_name, optimize=True)
                entries.append(
                    {
                        "number": n,
                        "id": out_id,
                        "ref_file": "tools/ai_actor_wave5/refs/" + ref_name,
                        "output_file": "tools/ai_actor_wave5/out/" + out_id + ".png",
                        "prompt": PROMPT.format(dir_word=dword, pose=pose, desc=desc),
                        "source": {
                            "sheet": sheet_rel,
                            "cell_px": [CELL, CELL],
                            "column": col,
                            "row": row,
                            "state": "stand " + state,
                            "direction": dname,
                        },
                    }
                )
    manifest = {
        "wave": "counterfire-actors-wave5",
        "background": "#00A0E0",
        "ref_size": [SIZE, SIZE],
        "note": "Paste each ref image into Google AI Studio with its prompt. Save the returned 1024x1024 image under out/<id>.png, then run process.py.",
        "entries": entries,
    }
    (HERE / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")
    (HERE / "prompts.md").write_text(render_prompts(manifest))
    print(f"Wrote {len(entries)} refs and manifest.json, prompts.md")


def render_prompts(manifest: dict) -> str:
    lines = [
        "# Counterfire actor AI wave 5: prompts",
        "",
        "Use one ref image per prompt. Save each answer as `out/<id>.png` (1024x1024 PNG, exactly the id shown).",
        "Do not add a second reference image; one image and its prompt per request keeps results consistent.",
        "Keep the fire frames (column 10) consistent with the wave 3 aim frames and the idle frames: same uniform, same helmet, same rifle length.",
        "",
    ]
    for e in manifest["entries"]:
        s = e["source"]
        lines += [
            f"## {e['number']:02d}. {e['id']}",
            "",
            f"- Ref image: `{e['ref_file']}`",
            f"- Source cell: `{s['sheet']}` cell {s['cell_px'][0]}x{s['cell_px'][1]}, column {s['column']}, row {s['row']} ({s['state']}, facing {s['direction']})",
            f"- Save answer as: `{e['output_file']}`",
            "",
            "Prompt:",
            "",
            "> " + e["prompt"],
            "",
        ]
    return "\n".join(lines)


if __name__ == "__main__":
    main()
