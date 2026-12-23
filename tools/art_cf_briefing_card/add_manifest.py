"""Add the briefing map frames, objective icons and budget line to art/manifest.json.

The map frames are ui_runtime, the same as the slot frames; the objective icons
and the budget line are fx like the other small HUD art.
"""
import json
import os

MANIFEST = "art/manifest.json"

STATES = [
    ("plain", "Map card, plain: soot edge and a 1 px bone rim"),
    ("picked", "Map card, picked: a 2 px amber rim and a corner slash"),
    ("locked", "Map card, locked: muted edge and a dark break mark on the left"),
]

OBJECTIVES = [
    ("obj_hold", "Objective icon, hold: a shield with a line under it"),
    ("obj_take", "Objective icon, take: a flag with a chevron"),
    ("obj_escort", "Objective icon, escort: two figures with an arrow between"),
    ("obj_survive", "Objective icon, survive: a clock face"),
    ("obj_civ_safe", "Objective icon, civilians safe: a figure inside a green ring"),
    ("obj_civ_limit", "Objective icon, civilian limit: a figure with a red count tick under it"),
]


def main():
    m = json.load(open(MANIFEST))
    have = set(e["id"] for e in m["sheets"])
    add = []
    for state, label in STATES:
        for w, h in ((192, 120), (256, 160)):
            add.append({
                "file": "briefing/frame_%s_%d.png" % (state, w),
                "category": "ui_runtime",
                "id": "frame_%s_%d" % (state, w),
                "label": "%s, %dx%d" % (label, w, h),
                "size_px": [w, h],
                "cell_px": [w, h],
                "columns": 1,
                "rows": 1,
                "anchor_px": [0, 0],
                "frames": 1,
                "fps": 1,
                "loop": False,
            })
    for size in (32, 16):
        for name, label in OBJECTIVES:
            add.append({
                "file": "briefing/%s_%d.png" % (name, size),
                "category": "fx",
                "id": "%s_%d" % (name, size),
                "label": "%s, %dx%d" % (label, size, size),
                "size_px": [size, size],
                "cell_px": [size, size],
                "columns": 1,
                "rows": 1,
                "anchor_px": [size // 2, size // 2],
                "frames": 1,
                "fps": 1,
                "loop": False,
            })
    add.append({
        "file": "briefing/budget_line.png",
        "category": "fx",
        "id": "budget_line",
        "label": "Points budget line icon: two coins and a spend bar, 24x24",
        "size_px": [24, 24],
        "cell_px": [24, 24],
        "columns": 1,
        "rows": 1,
        "anchor_px": [12, 12],
        "frames": 1,
        "fps": 1,
        "loop": False,
    })
    added = 0
    fx = 0
    ui = 0
    for e in add:
        if e["id"] in have:
            continue
        m["sheets"].append(e)
        added += 1
        if e["category"] == "fx":
            fx += 1
        else:
            ui += 1
    if added:
        s = m["summary"]
        s["sheet_entries"] = len(m["sheets"])
        if fx:
            s["by_category"]["fx"] = s["by_category"].get("fx", 0) + fx
        if ui:
            s["by_category"]["ui_runtime"] = s["by_category"].get("ui_runtime", 0) + ui
        s["art_png_files"] += added
        previews = 0
        if os.path.isdir("docs/art-previews/cfbrief"):
            previews = len([f for f in os.listdir("docs/art-previews/cfbrief")
                            if f.endswith(".png") and not f.endswith(".import")])
        s["all_png_files_incl_previews"] += added + previews
    open(MANIFEST, "w").write(json.dumps(m, indent=2, ensure_ascii=False) + "\n")
    print("added", added, "fx", fx, "ui", ui, "sheets", len(m["sheets"]))


if __name__ == "__main__":
    main()
