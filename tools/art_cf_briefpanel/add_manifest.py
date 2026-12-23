"""Add the briefing panel frames to art/manifest.json."""
import json
import os

MANIFEST = "art/manifest.json"

SHEETS = [
    ("briefpanel_9slice", "briefpanel/panel_9slice.png", 96, 96,
     "Briefing panel nine slice, 96x96 with a 16 px border: soot edge, bone rim, plate fill, amber corner cuts"),
    ("briefpanel_header_9slice", "briefpanel/header_9slice.png", 96, 32,
     "Briefing panel title bar nine slice, 96x32 with 12 px side borders: amber bar under a soot edge"),
    ("briefpanel_edge_1280", "briefpanel/panel_edge_1280.png", 612, 436,
     "Briefing panel frame at 1280x720, 612x436: the whole block with row hairlines"),
    ("briefpanel_edge_1080", "briefpanel/panel_edge_1080.png", 612, 364,
     "Briefing panel frame at 1080x608, 612x364: the compact block with row hairlines"),
]


def main():
    m = json.load(open(MANIFEST))
    have = set(e["id"] for e in m["sheets"])
    add = []
    for i, f, w, h, label in SHEETS:
        add.append({
            "file": f, "category": "ui_runtime", "id": i, "label": "%s, %dx%d" % (label, w, h),
            "size_px": [w, h], "cell_px": [w, h], "columns": 1, "rows": 1,
            "anchor_px": [0, 0], "frames": 1, "fps": 1, "loop": False,
        })
    added = 0
    for e in add:
        if e["id"] in have:
            continue
        m["sheets"].append(e)
        added += 1
    if added:
        s = m["summary"]
        s["sheet_entries"] = len(m["sheets"])
        s["by_category"]["ui_runtime"] = s["by_category"].get("ui_runtime", 0) + added
        s["art_png_files"] += added
        previews = 0
        if os.path.isdir("docs/art-previews/cfbriefpanel"):
            previews = len([f for f in os.listdir("docs/art-previews/cfbriefpanel")
                            if f.endswith(".png") and not f.endswith(".import")])
        s["all_png_files_incl_previews"] += added + previews
        open(MANIFEST, "w").write(json.dumps(m, indent=2, ensure_ascii=False) + "\n")
    print("added", added, "ui", added, "sheets", len(m["sheets"]))


if __name__ == "__main__":
    main()
