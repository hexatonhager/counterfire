"""Add the civilian warning sheets to art/manifest.json."""
import json
import os

MANIFEST = "art/manifest.json"

SHEETS = [
    ("civwarn_band_9slice", "cfcivwarn/civwarn_band_9slice_640x72.png", 640, 72,
     "Civilian lost brief band nine slice, 640x72 with a 24 px border: plate ground, red lost bar and cap, worn ink"),
    ("civwarn_band_limit_9slice", "cfcivwarn/civwarn_band_limit_9slice_640x72.png", 640, 72,
     "Civilian limit brief band nine slice, 640x72 with a 24 px border: plate ground, fail red bar, amber limit ticks"),
    ("civwarn_stamp_9slice", "cfcivwarn/civwarn_stamp_9slice_512x160.png", 512, 160,
     "Civilian failure stamp nine slice, 512x160 with a 32 px border: worn red double rim, clear centre for the word"),
    ("civwarn_rule_512x8", "cfcivwarn/civwarn_rule_512x8.png", 512, 8,
     "Civilian warning rule, 512x8: worn red hairline, tiles in x"),
    ("civwarn_hatch_64x64", "cfcivwarn/civwarn_hatch_64x64.png", 64, 64,
     "Danger hatch tile, 64x64: single pixel diagonal red stripes, seamless both axes"),
    ("civwarn_mark_lost_128", "cfcivwarn/civwarn_mark_lost_128.png", 128, 128,
     "Stamped civilian lost mark, 128x128: pressed ring and a cross"),
    ("civwarn_mark_lost_96", "cfcivwarn/civwarn_mark_lost_96.png", 96, 96, "Stamped civilian lost mark, 96x96"),
    ("civwarn_mark_lost_64", "cfcivwarn/civwarn_mark_lost_64.png", 64, 64, "Stamped civilian lost mark, 64x64, band size"),
    ("civwarn_mark_limit_128", "cfcivwarn/civwarn_mark_limit_128.png", 128, 128,
     "Stamped civilian limit mark, 128x128: pressed ring and a full bar"),
    ("civwarn_mark_limit_96", "cfcivwarn/civwarn_mark_limit_96.png", 96, 96, "Stamped civilian limit mark, 96x96"),
    ("civwarn_mark_limit_64", "cfcivwarn/civwarn_mark_limit_64.png", 64, 64, "Stamped civilian limit mark, 64x64, band size"),
]


def main():
    m = json.load(open(MANIFEST))
    have = set(e["id"] for e in m["sheets"])
    added = 0
    for i, f, w, h, label in SHEETS:
        if i in have:
            continue
        m["sheets"].append({
            "file": f, "category": "ui_runtime", "id": i, "label": "%s, %dx%d" % (label, w, h),
            "size_px": [w, h], "cell_px": [w, h], "columns": 1, "rows": 1,
            "anchor_px": [0, 0], "frames": 1, "fps": 1, "loop": False,
        })
        added += 1
    if added:
        s = m["summary"]
        s["sheet_entries"] = len(m["sheets"])
        s["by_category"]["ui_runtime"] = s["by_category"].get("ui_runtime", 0) + added
        s["art_png_files"] += added
        previews = 0
        if os.path.isdir("docs/art-previews/cfcivwarn"):
            previews = len([f for f in os.listdir("docs/art-previews/cfcivwarn")
                            if f.endswith(".png") and not f.endswith(".import")])
        s["all_png_files_incl_previews"] += added + previews
        open(MANIFEST, "w").write(json.dumps(m, indent=2, ensure_ascii=False) + "\n")
    print("added", added, "ui", added, "sheets", len(m["sheets"]))


if __name__ == "__main__":
    main()
