#!/usr/bin/env python3
"""Build the wave 1 input pack for the Counterfire vehicle AI upscale.

Reads the vehicle sheets in art/vehicles, crops the chosen cells, puts each on
a flat #00A0E0 background and scales it to 1024x1024. Writes refs/*.png and
manifest.json next to this script.

Run from the repo root:
    python3 tools/ai_vehicle_wave1/build_pack.py
"""
from __future__ import annotations

import json
from pathlib import Path

from PIL import Image

HERE = Path(__file__).resolve().parent
REPO = HERE.parents[1]
BG = (0, 160, 224)  # #00A0E0, flat background colour asked for in the prompts
SIZE = 1024

DIR_WORD = {
    "N": "to the top of the image",
    "E": "to the right of the image",
    "S": "to the bottom of the image",
    "W": "to the left of the image",
}

MBT_BASE = (
    "Redraw this top-down game sprite as a detailed, realistic military illustration. "
    "Keep exactly the same top-down orthographic camera, the same orientation as the reference "
    "(the front of the vehicle points {dir_word}), the same overall design, proportions, "
    "silhouette and colour palette as the reference."
)

MBT_INTACT = (
    MBT_BASE
    + " The reference is the bare hull of an M1A2-style main battle tank. Show only the bare hull: "
    "keep the hull outline, the tracks and side skirts, the engine deck grille, the hatches and the "
    "round turret ring in the same places. No turret, no gun barrel, no people, no ground shadow. "
    "Do not add, remove or change any equipment. The vehicle must be fully inside the frame, centred, "
    "with a wide empty margin. Single flat solid background colour #00A0E0, no ground, no shadow, "
    "no text, no border, no watermark, no UI. Crisp edges, panel lines, bolts and worn paint that "
    "still read when shrunk to 176 pixels."
)

MBT_WRECK = (
    MBT_BASE
    + " The reference is the burnt-out wreck of an M1A2-style main battle tank hull. Show only the "
    "bare hull wreck: no turret, no gun barrel, no people. Make it a destroyed, burnt, scorched hull "
    "with dark soot, rust, heat stains, blown hatches, debris and battle damage, keeping the same "
    "hull outline, track layout, thrown track and footprint as the reference. "
    "The vehicle must be fully inside the frame, centred, with a wide empty margin. Single flat solid "
    "background colour #00A0E0, no ground, no shadow, no text, no border, no watermark, no UI. "
    "Crisp edges and readable damage details when shrunk to 176 pixels."
)

MRAP_INTACT = (
    MBT_BASE
    + " The reference is a Cougar 4x4 MRAP armoured truck. Keep the bonnet, windscreen, roof hatches, "
    "gun ring, side doors, wheels and colours in the same places. Do not add, remove or change any "
    "equipment; no people, no ground shadow. "
    "The vehicle must be fully inside the frame, centred, with a wide empty margin. Single flat solid "
    "background colour #00A0E0, no ground, no shadow, no text, no border, no watermark, no UI. "
    "Crisp edges, bolts, doors and worn paint that still read when shrunk to 119 pixels."
)

# (id, sheet file, cell px, columns, state, row, direction, column, prompt builder, source note)
ENTRIES = [
    # MBT hull: 16 columns clockwise from N (22.5 deg step), rows intact 0, scarred 1, disabled 2, wreck 3.
    ("01_mbt_hull_intact_N", "art/vehicles/mbt_vanguard/mbt_vanguard_hull.png", 352, "intact", 0, "N", 0, MBT_INTACT),
    ("02_mbt_hull_intact_E", "art/vehicles/mbt_vanguard/mbt_vanguard_hull.png", 352, "intact", 0, "E", 4, MBT_INTACT),
    ("03_mbt_hull_intact_S", "art/vehicles/mbt_vanguard/mbt_vanguard_hull.png", 352, "intact", 0, "S", 8, MBT_INTACT),
    ("04_mbt_hull_intact_W", "art/vehicles/mbt_vanguard/mbt_vanguard_hull.png", 352, "intact", 0, "W", 12, MBT_INTACT),
    ("05_mbt_hull_wreck_N", "art/vehicles/mbt_vanguard/mbt_vanguard_hull.png", 352, "wreck", 3, "N", 0, MBT_WRECK),
    ("06_mbt_hull_wreck_E", "art/vehicles/mbt_vanguard/mbt_vanguard_hull.png", 352, "wreck", 3, "E", 4, MBT_WRECK),
    ("07_mbt_hull_wreck_S", "art/vehicles/mbt_vanguard/mbt_vanguard_hull.png", 352, "wreck", 3, "S", 8, MBT_WRECK),
    ("08_mbt_hull_wreck_W", "art/vehicles/mbt_vanguard/mbt_vanguard_hull.png", 352, "wreck", 3, "W", 12, MBT_WRECK),
    # MRAP: 8 columns clockwise from N (45 deg step), rows intact 0, damaged 1, wreck 2.
    ("09_mrap_intact_N", "art/vehicles/mrap_cougar/mrap_cougar.png", 238, "intact", 0, "N", 0, MRAP_INTACT),
    ("10_mrap_intact_E", "art/vehicles/mrap_cougar/mrap_cougar.png", 238, "intact", 0, "E", 2, MRAP_INTACT),
    ("11_mrap_intact_S", "art/vehicles/mrap_cougar/mrap_cougar.png", 238, "intact", 0, "S", 4, MRAP_INTACT),
    ("12_mrap_intact_W", "art/vehicles/mrap_cougar/mrap_cougar.png", 238, "intact", 0, "W", 6, MRAP_INTACT),
]


def main() -> None:
    refs = HERE / "refs"
    refs.mkdir(exist_ok=True)
    entries = []
    for idx, (out_id, sheet_rel, cell, state, row, direction, col, prompt_t) in enumerate(ENTRIES):
        sheet = Image.open(REPO / sheet_rel).convert("RGBA")
        box = (col * cell, row * cell, (col + 1) * cell, (row + 1) * cell)
        frame = sheet.crop(box)
        canvas = Image.new("RGBA", (cell, cell), BG + (255,))
        canvas.alpha_composite(frame)
        ref = canvas.resize((SIZE, SIZE), Image.LANCZOS).convert("RGB")
        ref_name = out_id + "_ref.png"
        ref.save(refs / ref_name, optimize=True)
        entries.append(
            {
                "number": idx + 1,
                "id": out_id,
                "ref_file": "tools/ai_vehicle_wave1/refs/" + ref_name,
                "output_file": "tools/ai_vehicle_wave1/out/" + out_id + ".png",
                "prompt": prompt_t.format(dir_word=DIR_WORD[direction]),
                "source": {
                    "sheet": sheet_rel,
                    "cell_px": [cell, cell],
                    "column": col,
                    "row": row,
                    "state": state,
                    "direction": direction,
                },
            }
        )
    manifest = {
        "wave": "counterfire-vehicles-wave1",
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
        "# Counterfire vehicle AI wave 1: prompts",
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
