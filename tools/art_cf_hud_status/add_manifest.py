"""Add the HUD status, order and fight effect art to art/manifest.json.

Same shape as the rest of the manifest, and the same summary bumps, keeping
every other entry as it was (json round-trip with indent 2 is byte exact).
"""
import json
import os

MANIFEST = "art/manifest.json"

STATUS = [
    ("status_ok", "Squad status icon, ok: a green check on a dark plate"),
    ("status_pinned", "Squad status icon, pinned: an amber down arrow into a line"),
    ("status_suppressed", "Squad status icon, suppressed: a figure under a heavy line, muted rim"),
    ("status_wounded", "Squad status icon, wounded: a bone bandage with a red cross, red rim"),
    ("status_no_ammo", "Squad status icon, no ammo: an empty magazine, muted rim"),
    ("status_broken", "Squad status icon, broken: a cracked chevron, red rim"),
    ("status_elite", "Squad status icon, elite: a gold star on a gold rim"),
]

ORDERS = [
    ("order_hold", "Order icon, hold: an amber shield"),
    ("order_move", "Order icon, move: a pale right arrow with a motion trail"),
    ("order_fire", "Order icon, fire: a red crosshair with a centre dot"),
    ("order_ambush", "Order icon, ambush: a green eye, watch then hit"),
    ("order_mount", "Order icon, mount: a hull with two wheels under an amber up arrow"),
]

FX = [
    ("hit_dust", "Hit dust: dust and grit where a bullet strikes a wall, four frames, cell 96x96",
     [384, 96], [96, 96], 4, 12, True),
    ("blast_smoke", "Blast smoke: a grey ball rising and spreading, four frames, cell 96x96",
     [384, 96], [96, 96], 4, 12, True),
    ("ground_scorch", "Ground scorch: a single faded scorch mark, 56x40, stays on the ground",
     [56, 40], [56, 40], 1, 1, False),
    ("tracers", "Tracer streak: a thin bright streak no longer than 40 px, three frames, cell 96x96",
     [288, 96], [96, 96], 3, 18, True),
]


def main():
    m = json.load(open(MANIFEST))
    have = set(e["id"] for e in m["sheets"])
    add = []
    for name, label in STATUS + ORDERS:
        add.append({
            "file": "hud/" + name + ".png",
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
    for name, label, size, cell, frames, fps, loop in FX:
        add.append({
            "file": "hud/" + name + ".png",
            "category": "fx",
            "id": name,
            "label": label,
            "size_px": size,
            "cell_px": cell,
            "columns": frames,
            "rows": 1,
            "anchor_px": [cell[0] // 2, cell[1] // 2],
            "frames": frames,
            "fps": fps,
            "loop": loop,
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
        s["by_category"]["fx"] = s["by_category"].get("fx", 0) + added
        s["art_png_files"] += added
        previews = 0
        if os.path.isdir("docs/art-previews/cfhudstatus"):
            previews = len([f for f in os.listdir("docs/art-previews/cfhudstatus")
                            if f.endswith(".png") and not f.endswith(".import")])
        s["all_png_files_incl_previews"] += added + previews
    open(MANIFEST, "w").write(json.dumps(m, indent=2, ensure_ascii=False) + "\n")
    print("manifest entries added:", added, "sheets:", len(m["sheets"]), "summary:", m["summary"])


if __name__ == "__main__":
    main()
