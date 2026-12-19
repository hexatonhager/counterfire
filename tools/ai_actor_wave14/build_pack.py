#!/usr/bin/env python3
"""Build the wave 14 input pack for the Counterfire actor AI upscale.

Reads the stand sheets in art/sprites/actors and crops the second fire frame
(column 11), 8 facings, for the 6 insurgent actors from waves 8 and 10 (48 frames).

Each cell is put on a flat #00A0E0 background and scaled to 1024x1024.
Writes refs/*.png, manifest.json and prompts.md.

Run from the repo root:
    python3 tools/ai_actor_wave14/build_pack.py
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
FIRE2_COL = 11
HIT_COL = 18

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

INS = "art/sprites/actors/insurgent"

FIRE2_POSE = ("standing with the weapon raised and aimed forward, the shot just left, the weapon kicked up in recoil "
              "and the muzzle flash gone, with a small brass shell casing in the air beside the weapon")
FIRE2_POSE_BIPOD = ("standing with the long machine gun raised and aimed forward, its bipod legs spread, the shot just left, "
                    "the weapon kicked up in recoil and the muzzle flash gone, with a small brass shell casing in the air beside the weapon")
FIRE2_POSE_RPG = ("standing with the shoulder-fired rocket launcher raised and aimed forward, just fired, the bright flash gone "
                  "and the launcher kicked up in recoil, with a fading puff of light grey backblast smoke behind the rear of the launcher")

# (actor, sheet path, column, state id, pose description, soldier description)
FRAMES = [
    ("ins_rifleman_2", INS + "/ins_rifleman_2/ins_rifleman_2_stand.png", FIRE2_COL,
     "fire2", FIRE2_POSE,
     "an insurgent rifleman in dark grey and olive clothing, a dark helmet, a chest rig with pouches, tan knee pads and an assault rifle"),
    ("ins_lmg_gunner", INS + "/ins_lmg_gunner/ins_lmg_gunner_stand.png", FIRE2_COL,
     "fire2", FIRE2_POSE_BIPOD,
     "an insurgent machine gunner in dark clothing, a light grey head wrap, a chest rig with pouches and a long light machine gun with a bipod"),
    ("ins_leader", INS + "/ins_leader/ins_leader_stand.png", FIRE2_COL,
     "fire2", FIRE2_POSE,
     "an insurgent leader in black clothing with a red armband on the arm, a dark head wrap, a chest rig and a rifle"),
    ("ins_rpg_gunner", INS + "/ins_rpg_gunner/ins_rpg_gunner_stand.png", FIRE2_COL,
     "fire2", FIRE2_POSE_RPG,
     "an insurgent rocket gunner in dark clothing, a red and white checkered head wrap, a chest rig and a rocket-propelled grenade launcher with a round warhead"),
    ("ins_rpg_leader", INS + "/ins_rpg_leader/ins_rpg_leader_stand.png", FIRE2_COL,
     "fire2", FIRE2_POSE,
     "an insurgent rocket team leader in dark clothing, a pale tan head wrap, an orange-red armband, a chest rig and an assault rifle"),
    ("ins_rpg_loader", INS + "/ins_rpg_loader/ins_rpg_loader_stand.png", FIRE2_COL,
     "fire2", FIRE2_POSE,
     "an insurgent rocket loader in dark clothing, a dark helmet, a pack and chest rig with pouches and an assault rifle"),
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
                    "ref_file": "tools/ai_actor_wave14/refs/" + ref_name,
                    "output_file": "tools/ai_actor_wave14/out/" + out_id + ".png",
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
        "wave": "counterfire-actors-wave14",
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
        "# Counterfire actor AI wave 14: prompts",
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
