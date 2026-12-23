"""Add the attachment icons, slot frames and effect marks to art/manifest.json.

Icons are fx like the other small HUD art; the two slot frames are ui_runtime,
the same as the budget strips.
"""
import json
import os

MANIFEST = "art/manifest.json"

SCOPES = [
    ("scope_iron", "Scope icon, iron sights: a small notch and post"),
    ("scope_acog", "Scope icon, ACOG: a short tube with a wide front lens"),
    ("scope_thermal", "Scope icon, thermal: a tube with a cold blue lens and a heat blob"),
    ("scope_none", "Scope icon, none: an empty mount rail"),
]

GEARS = [
    ("gear_sling", "Gear icon, sling: a strap loop on two hooks"),
    ("gear_laser", "Gear icon, laser: a small pod with a thin red beam"),
    ("gear_suppressor", "Gear icon, suppressor: a fat tube with a ring"),
    ("gear_bipod", "Gear icon, bipod: a hinge block with two legs down"),
    ("gear_mount", "Gear icon, mount: a rail plate with two bolts"),
    ("gear_none", "Gear icon, none: a bare bracket"),
]

FRAMES = [
    ("slot_96_empty", 96, "Slot frame 96 wide, empty: a dashed well", "ui_runtime"),
    ("slot_96_filled", 96, "Slot frame 96 wide, filled: a solid well with a bone rim", "ui_runtime"),
    ("slot_128_empty", 128, "Slot frame 128 wide, empty: a dashed well", "ui_runtime"),
    ("slot_128_filled", 128, "Slot frame 128 wide, filled: a solid well with a bone rim", "ui_runtime"),
]

MARKS = [
    ("eff_range", "Effect mark, range: two arrows apart"),
    ("eff_accuracy", "Effect mark, accuracy: a crosshair with a centre dot"),
    ("eff_spot", "Effect mark, spotting: an eye"),
]


def main():
    m = json.load(open(MANIFEST))
    have = set(e["id"] for e in m["sheets"])
    add = []
    for size in (32, 16):
        for name, label in SCOPES + GEARS:
            add.append({
                "file": "attach/%s_%d.png" % (name, size),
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
    for name, w, label, cat in FRAMES:
        add.append({
            "file": "attach/" + name + ".png",
            "category": cat,
            "id": name,
            "label": label,
            "size_px": [w, 32],
            "cell_px": [w, 32],
            "columns": 1,
            "rows": 1,
            "anchor_px": [0, 0],
            "frames": 1,
            "fps": 1,
            "loop": False,
        })
    for name, label in MARKS:
        add.append({
            "file": "attach/" + name + ".png",
            "category": "fx",
            "id": name,
            "label": label + ", 16x16",
            "size_px": [16, 16],
            "cell_px": [16, 16],
            "columns": 1,
            "rows": 1,
            "anchor_px": [8, 8],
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
        if os.path.isdir("docs/art-previews/cfattach"):
            previews = len([f for f in os.listdir("docs/art-previews/cfattach")
                            if f.endswith(".png") and not f.endswith(".import")])
        s["all_png_files_incl_previews"] += added + previews
    open(MANIFEST, "w").write(json.dumps(m, indent=2, ensure_ascii=False) + "\n")
    print("added", added, "fx", fx, "ui", ui, "sheets", len(m["sheets"]))


if __name__ == "__main__":
    main()
