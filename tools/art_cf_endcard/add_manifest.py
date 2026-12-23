"""Add the end of mission card sheets to art/manifest.json."""
import json
import os

MANIFEST = "art/manifest.json"

SHEETS = [
    ("endcard_panel_9slice", "cfendcard/endcard_panel_9slice_384x384.png", 384, 384,
     "End of mission card panel nine slice, 384x384 with a 40 px border: soot edge, bone rim, plate fill, amber corner cuts"),
    ("endcard_band_win_9slice", "cfendcard/endcard_band_win_9slice_640x96.png", 640, 96,
     "Win result band nine slice, 640x96 with a 28 px border: amber fill under a soot edge, gold hairline, dark left cap"),
    ("endcard_band_fail_9slice", "cfendcard/endcard_band_fail_9slice_640x96.png", 640, 96,
     "Fail result band nine slice, 640x96 with a 28 px border: red fill under a soot edge, bone hairline, dark left cap"),
    ("endcard_rule_512x8", "cfendcard/endcard_rule_512x8.png", 512, 8,
     "Debrief rule, 512x8: bone hairline with an amber tick at each end, tiles in x"),
    ("endcard_reason_9slice", "cfendcard/endcard_reason_9slice_512x112.png", 512, 112,
     "Reason line well nine slice, 512x112 with a 20 px border: inset dark well, muted left bar"),
    ("endcard_pay_9slice", "cfendcard/endcard_pay_9slice_448x64.png", 448, 64,
     "Pay row nine slice, 448x64 with a 14 px border: raised plate with an amber tick at the left"),
    ("endcard_button_9slice", "cfendcard/endcard_button_9slice_256x72.png", 256, 72,
     "Debrief primary button nine slice, 256x72 with a 16 px border: amber outline, cut corner"),
    ("endcard_button_hover_9slice", "cfendcard/endcard_button_hover_9slice_256x72.png", 256, 72,
     "Debrief primary button hover nine slice, 256x72 with a 16 px border: gold outline, brighter fill"),
    ("endcard_button_secondary_9slice", "cfendcard/endcard_button_secondary_9slice_256x72.png", 256, 72,
     "Debrief secondary button nine slice, 256x72 with a 16 px border: muted outline, plate fill"),
    ("endcard_button_secondary_hover_9slice", "cfendcard/endcard_button_secondary_hover_9slice_256x72.png", 256, 72,
     "Debrief secondary button hover nine slice, 256x72 with a 16 px border: bone outline, brighter fill"),
    ("endcard_badge_win_128", "cfendcard/endcard_badge_win_128.png", 128, 128,
     "Win shield mark, 128x128: amber shield, gold rim, chevron and bar"),
    ("endcard_badge_win_96", "cfendcard/endcard_badge_win_96.png", 96, 96, "Win shield mark, 96x96"),
    ("endcard_badge_win_64", "cfendcard/endcard_badge_win_64.png", 64, 64, "Win shield mark, 64x64, card row size"),
    ("endcard_badge_fail_128", "cfendcard/endcard_badge_fail_128.png", 128, 128,
     "Fail shield mark, 128x128: red shield, broken bar and a crack"),
    ("endcard_badge_fail_96", "cfendcard/endcard_badge_fail_96.png", 96, 96, "Fail shield mark, 96x96"),
    ("endcard_badge_fail_64", "cfendcard/endcard_badge_fail_64.png", 64, 64, "Fail shield mark, 64x64, card row size"),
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
        if os.path.isdir("docs/art-previews/cfendcard"):
            previews = len([f for f in os.listdir("docs/art-previews/cfendcard")
                            if f.endswith(".png") and not f.endswith(".import")])
        s["all_png_files_incl_previews"] += added + previews
        open(MANIFEST, "w").write(json.dumps(m, indent=2, ensure_ascii=False) + "\n")
    print("added", added, "ui", added, "sheets", len(m["sheets"]))


if __name__ == "__main__":
    main()
