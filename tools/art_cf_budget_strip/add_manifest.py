"""Add the point budget strips and picker icons to art/manifest.json.

The strips are runtime UI art: ui_runtime category, five states at three
widths. The three picker icons follow the HUD icons as fx, which is where the
other 32x32 state icons live.
"""
import json
import os

MANIFEST = "art/manifest.json"

STRIP_STATES = [
    ("empty", "no squad picked, the dashed well is empty"),
    ("ok", "spend inside the budget, good green fill at half"),
    ("near", "spend at 60 to 99 percent of the budget, gold fill"),
    ("full", "spend at exactly the budget, gold fill across"),
    ("over", "spend over the budget, red fill with a dark break mark"),
]

ICONS = [
    ("budget_ok", "Budget icon, ok: a coin ring with a check, amber rim"),
    ("budget_short", "Budget icon, short: a coin ring with a minus and a dark notch"),
    ("budget_blocked", "Budget icon, blocked: a coin ring with a squad mark crossed by a bar, red rim"),
]


def main():
    m = json.load(open(MANIFEST))
    have = set(e["id"] for e in m["sheets"])
    add = []
    for w in (96, 144, 192):
        for state, what in STRIP_STATES:
            add.append({
                "file": "budget/strip_%d_%s.png" % (w, state),
                "category": "ui_runtime",
                "id": "budget_strip_%d_%s" % (w, state),
                "label": "Points strip %d wide, %s" % (w, what),
                "size_px": [w, 32],
                "cell_px": [w, 32],
                "columns": 1,
                "rows": 1,
                "anchor_px": [0, 0],
                "frames": 1,
                "fps": 1,
                "loop": False,
            })
    for name, label in ICONS:
        add.append({
            "file": "budget/" + name + ".png",
            "category": "fx",
            "id": name,
            "label": label + ", 32x32",
            "size_px": [32, 32],
            "cell_px": [32, 32],
            "columns": 1,
            "rows": 1,
            "anchor_px": [16, 16],
            "frames": 1,
            "fps": 1,
            "loop": False,
        })
    added = 0
    strips = 0
    icons = 0
    for e in add:
        if e["id"] in have:
            continue
        m["sheets"].append(e)
        added += 1
        if e["category"] == "ui_runtime":
            strips += 1
        else:
            icons += 1
    if added:
        s = m["summary"]
        s["sheet_entries"] = len(m["sheets"])
        if icons:
            s["by_category"]["fx"] = s["by_category"].get("fx", 0) + icons
        if strips:
            s["by_category"]["ui_runtime"] = s["by_category"].get("ui_runtime", 0) + strips
        s["art_png_files"] += added
        previews = 0
        if os.path.isdir("docs/art-previews/cfbudgetstrip"):
            previews = len([f for f in os.listdir("docs/art-previews/cfbudgetstrip")
                            if f.endswith(".png") and not f.endswith(".import")])
        s["all_png_files_incl_previews"] += added + previews
    open(MANIFEST, "w").write(json.dumps(m, indent=2, ensure_ascii=False) + "\n")
    print("added", added, "strips", strips, "icons", icons, "sheets", len(m["sheets"]), m["summary"])


if __name__ == "__main__":
    main()
