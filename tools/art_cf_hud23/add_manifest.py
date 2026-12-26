"""Add the revive ring sheets to art/manifest.json."""
import json
import os

MANIFEST = "art/manifest.json"

SHEETS = [
    ("cfrevive_ring_fill_32", "cfrevive/revive_ring_fill_32.png", 32, 32,
     "Revive ring fill, 32 grid: cream band 4 px wide at radius 12, a 1 px dark keyline on both sides"),
    ("cfrevive_ring_fill_64", "cfrevive/revive_ring_fill_64.png", 64, 64,
     "Revive ring fill, 64 grid: the 32 master stepped 2x2, never a resample"),
    ("cfrevive_ring_track_32", "cfrevive/revive_ring_track_32.png", 32, 32,
     "Revive ring track, 32 grid: dim band 2 px wide at radius 12, the faint circle under the fill"),
    ("cfrevive_ring_track_64", "cfrevive/revive_ring_track_64.png", 64, 64,
     "Revive ring track, 64 grid: the 32 master stepped 2x2"),
    ("cfrevive_medic_32", "cfrevive/revive_medic_32.png", 32, 32,
     "Revive medic mark, 32 grid: a cream cross on a dark tile, 14 canvas px at the top of the ring"),
    ("cfrevive_medic_64", "cfrevive/revive_medic_64.png", 64, 64,
     "Revive medic mark, 64 grid: the 32 master stepped 2x2"),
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
        if os.path.isdir("docs/art-previews/cfrevive"):
            previews = len([f for f in os.listdir("docs/art-previews/cfrevive")
                            if f.endswith(".png") and not f.endswith(".import")])
        s["all_png_files_incl_previews"] += added + previews
        open(MANIFEST, "w").write(json.dumps(m, indent=2, ensure_ascii=False) + "\n")
    print("added", added, "ui", added, "sheets", len(m["sheets"]))


if __name__ == "__main__":
    main()
