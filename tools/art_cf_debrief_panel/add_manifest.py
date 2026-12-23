"""Add the debrief frames, stat marks and grade stamps to art/manifest.json."""
import json
import os

MANIFEST = "art/manifest.json"

PANELS = [
    ("win", "Debrief panel, win: bone rim and an amber top bar"),
    ("loss", "Debrief panel, loss: muted rim and a soot top bar"),
    ("civ_fail", "Debrief panel, civilian failure: red rim, red top bar and the civilian limit mark"),
]

STATS = [
    ("stat_kills", "Debrief stat mark, kills: a target ring with an amber core"),
    ("stat_civ", "Debrief stat mark, civilians: a figure with a red count tick"),
    ("stat_squads", "Debrief stat mark, squads: three chevrons"),
    ("stat_time", "Debrief stat mark, time: a clock face"),
    ("stat_points", "Debrief stat mark, points: a coin and a spend bar"),
    ("stat_grade_1", "Debrief grade mark, one of five pips lit"),
    ("stat_grade_2", "Debrief grade mark, two of five pips lit"),
    ("stat_grade_3", "Debrief grade mark, three of five pips lit"),
    ("stat_grade_4", "Debrief grade mark, four of five pips lit"),
    ("stat_grade_5", "Debrief grade mark, five of five pips lit"),
]

STAMPS = [
    ("grade_a", "Debrief grade stamp A: gold ring and three chevrons up"),
    ("grade_b", "Debrief grade stamp B: bone ring and two chevrons up"),
    ("grade_fail", "Debrief grade stamp fail: red ring with the break mark"),
]


def main():
    m = json.load(open(MANIFEST))
    have = set(e["id"] for e in m["sheets"])
    add = []
    for state, label in PANELS:
        for w, h in ((320, 200), (240, 150)):
            add.append({
                "file": "debrief/debrief_%s_%d.png" % (state, w),
                "category": "ui_runtime",
                "id": "debrief_%s_%d" % (state, w),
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
    for name, label in STATS:
        add.append({
            "file": "debrief/" + name + ".png",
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
    for name, label in STAMPS:
        add.append({
            "file": "debrief/" + name + ".png",
            "category": "ui_runtime",
            "id": name,
            "label": label + ", 48x48",
            "size_px": [48, 48],
            "cell_px": [48, 48],
            "columns": 1,
            "rows": 1,
            "anchor_px": [24, 24],
            "frames": 1,
            "fps": 1,
            "loop": False,
        })
    added = fx = ui = 0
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
        if os.path.isdir("docs/art-previews/cfdebrief"):
            previews = len([f for f in os.listdir("docs/art-previews/cfdebrief")
                            if f.endswith(".png") and not f.endswith(".import")])
        s["all_png_files_incl_previews"] += added + previews
    open(MANIFEST, "w").write(json.dumps(m, indent=2, ensure_ascii=False) + "\n")
    print("added", added, "fx", fx, "ui", ui, "sheets", len(m["sheets"]))


if __name__ == "__main__":
    main()
