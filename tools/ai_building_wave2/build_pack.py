#!/usr/bin/env python3
"""Build the wave 2 input pack for the Counterfire building AI upscale.

Reads the roof-state sheets in art/buildings, crops the chosen cells (intact
column 0 and ruined column 4), puts each on a flat #00A0E0 background and
scales it to fit a 1024x1024 canvas. Writes refs/*.png, manifest.json and
prompts.md next to this script.

Run from the repo root:
    python3 tools/ai_building_wave2/build_pack.py
"""
from __future__ import annotations

import json
from pathlib import Path

from PIL import Image

HERE = Path(__file__).resolve().parent
REPO = HERE.parents[1]
BG = (0, 160, 224)  # #00A0E0
CANVAS = 1024

# name, cell w, cell h, building description for the prompt, game size text
BUILDINGS = [
    ("house_01", 448, 400, "a small two-storey house with a flat roof, a round water tank, a solar water heater, a skylight and two air-conditioning units", "224x200"),
    ("house_02", 544, 448, "a two-storey brick house with a flat roof, a roof access hatch, a skylight, a water tank and a vent", "272x224"),
    ("house_03", 640, 416, "a wide single-storey house with a flat roof, a roof access hatch, a skylight, a water tank and a vent", "320x208"),
    ("corner_shop", 544, 480, "a corner shop with a flat roof, a striped awning along the front, a green sign board, a skylight and two air-conditioning units", "272x240"),
    ("apartment_block", 736, 544, "an apartment block with a flat roof, three round water tanks, two roof access hatches, skylights, vents and air-conditioning units", "368x272"),
    ("warehouse", 800, 544, "a warehouse with a corrugated metal roof, two rows of skylights, a ridge line with round vents and a small access hatch", "400x272"),
    ("school", 736, 480, "a school with a flat roof, two roof access hatches, two skylights, three round water tanks and a blue sign board", "368x240"),
    ("mosque", 672, 608, "a mosque with a flat roof, a large round dome in the centre, a small square roof structure with a round vent, a skylight and a vent", "336x304"),
    ("clinic", 608, 480, "a clinic with a flat roof, a large round green medical cross emblem in the centre, a green sign board along the front, two air-conditioning units, a skylight and a vent", "304x240"),
    ("police_post", 480, 416, "a police post with a flat roof, a blue sign board along the front, a ring of sandbags around a roof position, a skylight, a vent and an air-conditioning unit", "240x208"),
]

BASE = (
    "Redraw this top-down game sprite as a detailed, realistic military illustration. "
    "Keep exactly the same top-down orthographic camera, the same orientation as the reference, "
    "the same overall design, footprint, proportions, silhouette and colour palette as the reference."
)

INTACT = (
    BASE
    + " The reference is the flat roof of {desc} seen straight from above. Keep the exact roof outline "
    "and footprint edges, the parapet, the roof surface, and every hatch, vent, air-conditioning unit, "
    "water tank, skylight, dome and awning in the same place. Do not add, remove or change any "
    "structures. No people, no vehicles, no ground shadow. The roof must be fully inside the frame, "
    "centred, with a wide empty margin. Single flat solid background colour #00A0E0, no ground, "
    "no shadow, no text, no border, no watermark, no UI. Crisp edges, roof materials, stains and wear "
    "that still read when shrunk to {game} pixels."
)

RUINED = (
    BASE
    + " The reference is the ruined, collapsed roof of {desc} seen straight from above. Keep the exact "
    "same roof outline, footprint edges and wall positions. Show a destroyed roof: collapsed roof "
    "slabs, dark holes into the rooms below, broken beams, exposed floor and furniture, rubble and "
    "debris inside and just outside the footprint, scorch marks and dust, keeping the same overall "
    "silhouette and footprint as the reference. No people, no vehicles, no ground shadow. The building "
    "must be fully inside the frame, centred, with a wide empty margin. Single flat solid background "
    "colour #00A0E0, no ground, no shadow, no text, no border, no watermark, no UI. Crisp edges and "
    "readable damage details when shrunk to {game} pixels."
)


def main() -> None:
    refs = HERE / "refs"
    refs.mkdir(exist_ok=True)
    entries = []
    n = 0
    for name, cw, ch, desc, game in BUILDINGS:
        sheet_rel = f"art/buildings/{name}/{name}_roof_states.png"
        sheet = Image.open(REPO / sheet_rel).convert("RGBA")
        for state, col, tmpl in (("intact", 0, INTACT), ("ruined", 4, RUINED)):
            n += 1
            out_id = f"{n:02d}_{name}_{state}"
            frame = sheet.crop((col * cw, 0, (col + 1) * cw, ch))
            canvas = Image.new("RGBA", (cw, ch), BG + (255,))
            canvas.alpha_composite(frame)
            scale = min(CANVAS / cw, CANVAS / ch)
            w, h = round(cw * scale), round(ch * scale)
            scaled = canvas.resize((w, h), Image.LANCZOS).convert("RGB")
            ref = Image.new("RGB", (CANVAS, CANVAS), BG)
            ref.paste(scaled, ((CANVAS - w) // 2, (CANVAS - h) // 2))
            ref_name = out_id + "_ref.png"
            ref.save(refs / ref_name, optimize=True)
            entries.append(
                {
                    "number": n,
                    "id": out_id,
                    "ref_file": "tools/ai_building_wave2/refs/" + ref_name,
                    "output_file": "tools/ai_building_wave2/out/" + out_id + ".png",
                    "prompt": tmpl.format(desc=desc, game=game),
                    "source": {
                        "sheet": sheet_rel,
                        "cell_px": [cw, ch],
                        "column": col,
                        "row": 0,
                        "state": state,
                        "direction": "top-down, same orientation as the sheet",
                    },
                }
            )
    manifest = {
        "wave": "counterfire-buildings-wave2",
        "background": "#00A0E0",
        "ref_size": [CANVAS, CANVAS],
        "note": "Paste each ref image into Google AI Studio with its prompt. Save the returned 1024x1024 image under out/<id>.png, then run process.py.",
        "entries": entries,
    }
    (HERE / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")
    (HERE / "prompts.md").write_text(render_prompts(manifest))
    print(f"Wrote {len(entries)} refs and manifest.json, prompts.md")


def render_prompts(manifest: dict) -> str:
    lines = [
        "# Counterfire building AI wave 2: prompts",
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
            f"- Source cell: `{s['sheet']}` cell {s['cell_px'][0]}x{s['cell_px'][1]}, column {s['column']}, row {s['row']} ({s['state']})",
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
