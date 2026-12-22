"""Add the civilian sheets to art/manifest.json.

The manifest is written by the original art pipeline, so this adds the seven
entries in the same shape and bumps the same summary numbers, keeping the rest
of the file as it was (json round-trip with indent 2 is byte exact).
"""
import json
import os

MANIFEST = "art/manifest.json"

ENTRIES = [
    {
        "file": "civilian/civ_man.png",
        "category": "fx",
        "id": "civ_man",
        "label": "Civilian man, idle, four frame walk and hands up, muted shirt, cell 96x96",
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
        "file": "civilian/civ_woman.png",
        "category": "fx",
        "id": "civ_woman",
        "label": "Civilian woman, idle, four frame walk and hands up, shawl and long hair, cell 96x96",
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
        "file": "civilian/civ_elder.png",
        "category": "fx",
        "id": "civ_elder",
        "label": "Civilian elder, idle, three short walk frames and hands up, skull cap and white hair, cell 96x96",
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
        "file": "civilian/civ_flee.png",
        "category": "fx",
        "id": "civ_flee",
        "label": "Civilian in flight, six frames: hands up startle, four fast steps with the head turned back, last step, cell 96x96",
        "size_px": [576, 96],
        "cell_px": [96, 96],
        "columns": 6,
        "rows": 1,
        "anchor_px": [48, 72],
        "frames": 6,
        "fps": 10,
        "loop": True,
    },
    {
        "file": "civilian/civ_down.png",
        "category": "fx",
        "id": "civ_down",
        "label": "Civilian going down, three frames: falling, on the ground, still. No gore, cell 96x96",
        "size_px": [288, 96],
        "cell_px": [96, 96],
        "columns": 3,
        "rows": 1,
        "anchor_px": [48, 72],
        "frames": 3,
        "fps": 8,
        "loop": False,
    },
    {
        "file": "civilian/icon_civ_safe.png",
        "category": "fx",
        "id": "icon_civ_safe",
        "label": "Civilian safe icon, 32x32, a standing figure with both arms up, amber rim, 32x32",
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
        "file": "civilian/icon_civ_lost.png",
        "category": "fx",
        "id": "icon_civ_lost",
        "label": "Civilian lost icon, 32x32, a figure on the ground under a red cross, red rim",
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
        previews = 0
        if os.path.isdir("docs/art-previews/cfcivflee"):
            previews = len([f for f in os.listdir("docs/art-previews/cfcivflee")
                            if f.endswith(".png") and not f.endswith(".import")])
        s["all_png_files_incl_previews"] += added + previews
    open(MANIFEST, "w").write(json.dumps(m, indent=2, ensure_ascii=False) + "\n")
    print("manifest entries added:", added, "sheets:", len(m["sheets"]))


if __name__ == "__main__":
    main()
