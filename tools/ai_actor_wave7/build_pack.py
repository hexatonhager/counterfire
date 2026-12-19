#!/usr/bin/env python3
"""Build the wave 7 input pack for the Counterfire actor AI upscale.

Reads the stand sheets in art/sprites/actors and crops:
- the idle frame (column 0), 8 facings, for the 5 remaining us_army actors
  (40 frames);
- the fire frame (column 10), 8 facings, for the two wave 6 gunners
  mil_at_gunner and psf_at_gunner (16 frames).

Each cell is put on a flat #00A0E0 background and scaled to 1024x1024.
Writes refs/*.png, manifest.json and prompts.md.

Run from the repo root:
    python3 tools/ai_actor_wave7/build_pack.py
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
# stand sheet columns: idle 0, walk 1-8, aim 9, fire 10-11, reload 12-17,
# hit 18, surrender 19-20, dead 21
IDLE_COL = 0
FIRE_COL = 10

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

US = "art/sprites/actors/us_army"
MIL = "art/sprites/actors/militia/mil_at_gunner/mil_at_gunner_stand.png"
PSF = "art/sprites/actors/philippine_sf/psf_at_gunner/psf_at_gunner_stand.png"

# (actor, sheet path, column, state id, pose description, soldier description)
FRAMES = [
    # The 5 remaining us_army actors, idle column 0, 8 facings = 40 frames.
    ("usa_auto_rifleman", US + "/usa_auto_rifleman/usa_auto_rifleman_stand.png", IDLE_COL,
     "idle", "standing at the ready, holding a squad automatic rifle across the body",
     "a US Army automatic rifleman in an olive drab and khaki uniform, a round olive helmet, a load-bearing vest with pouches and a light machine gun with a bipod"),
    ("usa_combat_medic", US + "/usa_combat_medic/usa_combat_medic_stand.png", IDLE_COL,
     "idle", "standing at the ready, holding a rifle across the body",
     "a US Army combat medic in an olive drab and khaki uniform, a round helmet with a red cross marking, a specialist vest, red cross arm patch and a medical bag"),
    ("usa_grenadier", US + "/usa_grenadier/usa_grenadier_stand.png", IDLE_COL,
     "idle", "standing at the ready, holding a rifle with an underbarrel grenade launcher across the body",
     "a US Army grenadier in an olive drab and khaki uniform, a round olive helmet and a vest with pouches, carrying a rifle with a thick underbarrel grenade launcher and grenade pouches"),
    ("usa_squad_leader", US + "/usa_squad_leader/usa_squad_leader_stand.png", IDLE_COL,
     "idle", "standing at the ready, holding a rifle across the body",
     "a US Army squad leader in an olive drab and khaki uniform, a round olive helmet and a vest with pouches, with a radio antenna, a backpack and a sidearm"),
    ("usa_team_leader", US + "/usa_team_leader/usa_team_leader_stand.png", IDLE_COL,
     "idle", "standing at the ready, holding a rifle across the body",
     "a US Army team leader in an olive drab and khaki uniform, a round olive helmet and a vest with pouches, with a radio antenna, a backpack and extra gear"),
    # The two wave 6 gunners, fire column 10, 8 facings = 16 frames.
    ("mil_at_gunner", MIL, FIRE_COL,
     "fire", "standing with the shoulder-fired rocket launcher raised and aimed forward, just fired, with a puff of light grey backblast smoke behind the rear of the launcher",
     "a militia anti-tank gunner in brown and tan clothing, a round helmet, a chest rig and a shoulder-fired rocket launcher"),
    ("psf_at_gunner", PSF, FIRE_COL,
     "fire", "standing with the shoulder-fired rocket launcher raised and aimed forward, just fired, with a puff of light grey backblast smoke behind the rear of the launcher",
     "a Philippine special forces anti-tank gunner in a dark teal and green uniform, a teal helmet, webbing and a shoulder-fired rocket launcher"),
]

PROMPT = (
    "Redraw this top-down game sprite as a detailed, realistic military illustration. "
    "The reference is a single infantryman seen straight from above, {dir_word}. "
    "Keep exactly the same top-down orthographic camera, the same facing direction, the same pose "
    "({pose}), the same body proportions, the same uniform, colours, helmet, rig, pack and weapon, "
    "and the same overall silhouette. The soldier is {desc}. "
    "Do not add, remove or change any equipment. "
    "The soldier must be fully inside the frame, centred, with a wide empty margin. "
    "Single flat solid background colour #00A0E0, no ground, no shadow on the background, no text, no border, "
    "no watermark, no UI. Crisp edges and clear shapes that still read when shrunk to 48 pixels."
)


def main() -> None:
    refs = HERE / "refs"
    refs.mkdir(exist_ok=True)
    entries = []
    n = 0
    for actor, sheet_rel, col, state, pose, desc in FRAMES:
        sheet = Image.open(REPO / sheet_rel).convert("RGBA")
        if sheet.size != (CELL * 22, CELL * 8):
            raise SystemExit(f"unexpected sheet size for {sheet_rel}: {sheet.size}")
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
                    "ref_file": "tools/ai_actor_wave7/refs/" + ref_name,
                    "output_file": "tools/ai_actor_wave7/out/" + out_id + ".png",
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
        "wave": "counterfire-actors-wave7",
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
        "# Counterfire actor AI wave 7: prompts",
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
