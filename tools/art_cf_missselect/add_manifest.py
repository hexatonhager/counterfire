"""Add the mission select backdrops to art/manifest.json."""
import json
import os

MANIFEST = "art/manifest.json"

BGS = [
    (1280, 720, "Mission select backdrop, 1280x720: night town on the horizon, a road in, vignette on the left and the bottom"),
    (1920, 1080, "Mission select backdrop, 1920x1080: the same scene at 1080p"),
    (960, 540, "Mission select backdrop, 960x540: the small-screen cut"),
]


def main():
    m = json.load(open(MANIFEST))
    have = set(e["id"] for e in m["sheets"])
    add = []
    for w, h, label in BGS:
        add.append({
            "file": "missselect/bg_%d.png" % w,
            "category": "ui_runtime",
            "id": "missselect_bg_%d" % w,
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
        if os.path.isdir("docs/art-previews/cfmissselect"):
            previews = len([f for f in os.listdir("docs/art-previews/cfmissselect")
                            if f.endswith(".png") and not f.endswith(".import")])
        s["all_png_files_incl_previews"] += added + previews
        open(MANIFEST, "w").write(json.dumps(m, indent=2, ensure_ascii=False) + "\n")
    print("added", added, "ui", added, "sheets", len(m["sheets"]))


if __name__ == "__main__":
    main()
