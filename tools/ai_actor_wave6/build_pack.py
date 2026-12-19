#!/usr/bin/env python3
"""Build the wave 6 input pack for the Counterfire actor AI upscale.

Reads the stand sheets in art/sprites/actors, crops the aim frame (column 9)
for the 8 facings of the militia and Philippine special forces anti-tank gunners, puts each on a flat #00A0E0 background and
scales it to 1024x1024. Writes refs/*.png, manifest.json and prompts.md.

Run from the repo root:
    python3 tools/ai_actor_wave6/build_pack.py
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
AIM_COL = 9  # stand sheet: idle 0, walk 1-8, aim 9, fire 10-11, reload 12-17, hit 18, surrender 19-20, dead 21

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
    ("mil_at_gunner", "art/sprites/actors/militia/mil_at_gunner/mil_at_gunner_stand.png",
     "a militia anti-tank gunner in brown and tan clothing, a round helmet, a chest rig and a shoulder-fired rocket launcher"),
    ("psf_at_gunner", "art/sprites/actors/philippine_sf/psf_at_gunner/psf_at_gunner_stand.png",
     "a Philippine special forces anti-tank gunner in a dark teal and green uniform, a teal helmet, webbing and a shoulder-fired rocket launcher"),
]

PROMPT = (
    "Redraw this top-down game sprite as a detailed, realistic military illustration. "
    "The reference is a single infantryman seen straight from above, {dir_word}. "
    "Keep exactly the same top-down orthographic camera, the same facing direction, the same pose "
    "(standing, shoulder-fired launcher raised and aimed forward), the same body proportions, the same uniform, "
    "colours, helmet, rig, pack and launcher with its round warhead, and the same overall silhouette. "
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
        for row, (dname, dword) in enumerate(DIRS):
            n += 1
            out_id = f"{n:02d}_{actor}_aim_{dname}"
            frame = sheet.crop((AIM_COL * CELL, row * CELL, (AIM_COL + 1) * CELL, (row + 1) * CELL))
            canvas = Image.new("RGBA", (CELL, CELL), BG + (255,))
            canvas.alpha_composite(frame)
            ref = canvas.resize((SIZE, SIZE), Image.LANCZOS).convert("RGB")
            ref_name = out_id + "_ref.png"
            ref.save(refs / ref_name, optimize=True)
            entries.append(
                {
                    "number": n,
                    "id": out_id,
                    "ref_file": "tools/ai_actor_wave6/refs/" + ref_name,
                    "output_file": "tools/ai_actor_wave6/out/" + out_id + ".png",
                    "prompt": PROMPT.format(dir_word=dword, desc=desc),
                    "source": {
                        "sheet": sheet_rel,
                        "cell_px": [CELL, CELL],
                        "column": AIM_COL,
                        "row": row,
                        "state": "stand aim",
                        "direction": dname,
                    },
                }
            )
    manifest = {
        "wave": "counterfire-actors-wave3",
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
        "# Counterfire actor AI wave 6: prompts",
        "",
        "Use one ref image per prompt. Save each answer as `out/<id>.png` (1024x1024 PNG, exactly the id shown).",
        "Do not add a second reference image; one image and its prompt per request keeps results consistent.",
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
