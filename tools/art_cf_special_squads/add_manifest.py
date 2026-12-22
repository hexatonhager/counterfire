"""Add the special squads sheets to art/manifest.json.

The manifest is written by the original art pipeline, so this adds the seven
entries in the same shape and bumps the same summary numbers, keeping the rest
of the file byte for byte as it was (json round-trip is exact).
"""
import json
import os

MANIFEST = "art/manifest.json"

ENTRIES = [
    {
        "file": "special/sf_rifleman.png",
        "category": "fx",
        "id": "sf_rifleman",
        "label": "Special forces rifleman, idle plus four frame walk, light kit, goggles, short carbine, cell 96x96",
        "size_px": [480, 96],
        "cell_px": [96, 96],
        "columns": 5,
        "rows": 1,
        "anchor_px": [48, 72],
        "frames": 5,
        "fps": 8,
        "loop": True,
    },
    {
        "file": "special/sf_squad_leader.png",
        "category": "fx",
        "id": "sf_squad_leader",
        "label": "Special forces squad leader, idle plus four frame walk, radio pack and raised hand, cell 96x96",
        "size_px": [480, 96],
        "cell_px": [96, 96],
        "columns": 5,
        "rows": 1,
        "anchor_px": [48, 72],
        "frames": 5,
        "fps": 8,
        "loop": True,
    },
    {
        "file": "special/rebel_bomber.png",
        "category": "fx",
        "id": "rebel_bomber",
        "label": "Rebel suicide bomber, idle, four frame walk with the vest visible, and the hand on the detonator, cell 96x96",
        "size_px": [576, 96],
        "cell_px": [96, 96],
        "columns": 6,
        "rows": 1,
        "anchor_px": [48, 72],
        "frames": 6,
        "fps": 8,
        "loop": True,
    },
    {
        "file": "special/bomber_detonation.png",
        "category": "fx",
        "id": "bomber_detonation",
        "label": "Detonation burst, three frames: flash, fireball and smoke, cell 96x96",
        "size_px": [288, 96],
        "cell_px": [96, 96],
        "columns": 3,
        "rows": 1,
        "anchor_px": [48, 52],
        "frames": 3,
        "fps": 14,
        "loop": False,
    },
    {
        "file": "special/bomber_scorch.png",
        "category": "fx",
        "id": "bomber_scorch",
        "label": "Scorch mark left by a detonation, 56x40, stays on the ground",
        "size_px": [56, 40],
        "cell_px": [56, 40],
        "columns": 1,
        "rows": 1,
        "anchor_px": [28, 20],
        "frames": 1,
        "fps": 1,
        "loop": False,
    },
    {
        "file": "special/icon_special_forces.png",
        "category": "fx",
        "id": "icon_special_forces",
        "label": "Special forces picker icon, 32x32, goggles over a short carbine",
        "size_px": [32, 32],
        "cell_px": [32, 32],
        "columns": 1,
        "rows": 1,
        "anchor_px": [16, 16],
        "frames": 1,
        "fps": 1,
        "loop": False,
    },
    {
        "file": "special/icon_suicide_bomber.png",
        "category": "fx",
        "id": "icon_suicide_bomber",
        "label": "Suicide bomber picker icon, 32x32, vest of three sticks and a lit fuse",
        "size_px": [32, 32],
        "cell_px": [32, 32],
        "columns": 1,
        "rows": 1,
        "anchor_px": [16, 16],
        "frames": 1,
        "fps": 1,
        "loop": False,
    },
]


def main():
    m = json.load(open(MANIFEST))
    have = set(e["id"] for e in m["sheets"])
    added = 0
    for e in ENTRIES:
        if e["id"] in have:
            continue
        m["sheets"].append(e)
        added += 1
    if added:
        s = m["summary"]
        s["sheet_entries"] = len(m["sheets"])
        s["by_category"]["fx"] = s["by_category"].get("fx", 0) + added
        s["art_png_files"] += added
        previews = len([f for f in os.listdir("docs/art-previews/cfspecialsquads")
                        if f.endswith(".png") and not f.endswith(".import")]) if os.path.isdir("docs/art-previews/cfspecialsquads") else 0
        s["all_png_files_incl_previews"] += added + previews
    open(MANIFEST, "w").write(json.dumps(m, indent=2, ensure_ascii=False) + "\n")
    print("manifest entries added:", added, "sheets:", len(m["sheets"]))


if __name__ == "__main__":
    main()
