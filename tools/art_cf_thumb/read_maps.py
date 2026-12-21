"""Read the Counterfire map table (data/maps.gd) and pull the shape data out.
No Godot needed: the map layouts are plain literals in the GDScript."""
import re, json, os

SRC = os.path.join(os.path.dirname(__file__), "..", "..", "data", "maps.gd")


def sect(src, name):
    i = src.index("static func _%s()" % name)
    j = src.find("\nstatic func", i + 10)
    return src[i:j]


def parse():
    src = open(SRC).read()
    out = {}
    for n in ["test", "district", "valley", "citadel", "grand"]:
        s = sect(src, n)
        m = re.search(r'"width": ([0-9.]+), "height": ([0-9.]+)', s)
        w, h = float(m.group(1)), float(m.group(2))
        covers = []
        for mm in re.finditer(r'_cover\("(\w+)",\s*([0-9.]+),\s*([0-9.]+),\s*([0-9.]+),\s*([0-9.]+)', s):
            covers.append([mm.group(1)] + [float(x) for x in mm.groups()[1:]])
        buildings = []
        for mm in re.finditer(r'"rect":\s*Rect2\(\s*([0-9.]+),\s*([0-9.]+),\s*([0-9.]+),\s*([0-9.]+)\s*\)', s):
            buildings.append([float(x) for x in mm.groups()])
        roads = []
        for mm in re.finditer(r'(?:main_road(?:: Rect2)?\s*=\s*Rect2|"road_rect":\s*Rect2)\(\s*([0-9.]+),\s*([0-9.]+),\s*([0-9.]+),\s*([0-9.]+)\s*\)', s):
            roads.append([float(x) for x in mm.groups()])
        if n == "grand":
            for mm in re.finditer(r'Rect2\(\s*([0-9.]+),\s*([0-9.]+),\s*([0-9.]+),\s*([0-9.]+)\s*\)', s):
                r = [float(x) for x in mm.groups()]
                if r not in roads:
                    roads.append(r)
        objs = []
        for mm in re.finditer(r'"name":\s*"([A-Z0-9 ]+)",\s*"pos":\s*Vector2\(\s*([0-9.]+),\s*([0-9.]+)\s*\),\s*"radius":\s*([0-9.]+)', s):
            objs.append({"name": mm.group(1), "x": float(mm.group(2)), "y": float(mm.group(3)), "r": float(mm.group(4))})
        out[n] = {"w": w, "h": h, "covers": covers, "buildings": buildings, "roads": roads, "objectives": objs}
    # Grand: 16 city blocks from the fixed col_x / row_y tables.
    col_x, col_w = [250.0, 1360.0, 4200.0, 6920.0], [930.0, 2600.0, 2560.0, 1020.0]
    row_y, row_h = [190.0, 1360.0, 4200.0, 6920.0], [990.0, 2600.0, 2560.0, 1020.0]
    blocks = []
    for ry, rh in zip(row_y, row_h):
        for cx, cw in zip(col_x, col_w):
            blocks.append([cx, ry, cw, rh])
    out["grand"]["blocks"] = blocks
    out["grand"]["roads"] = [[0.0, 4000.0, 8192.0, 160.0], [0.0, 1240.0, 8192.0, 80.0], [0.0, 6800.0, 8192.0, 80.0],
                             [1240.0, 0.0, 80.0, 8192.0], [4000.0, 0.0, 160.0, 8192.0], [6800.0, 0.0, 80.0, 8192.0]]
    # Grand builds its 140 buildings from a fixed table plus a seeded jitter we
    # leave out: cell centres and building sizes are exact, only the few pixels
    # of jitter are dropped. Landmark centres are exact.
    specs = [[2, 2, -1], [5, 2, 3], [5, 2, 6], [2, 2, -1],
             [2, 4, 6], [4, 4, 3], [4, 4, 12], [2, 4, 6],
             [2, 4, 2], [4, 4, 9], [4, 4, 3], [2, 4, 2],
             [2, 2, -1], [5, 2, 3], [5, 2, 6], [2, 2, -1]]
    lms = {(1, 1, 5): (470.0, 300.0, "GRAND MOSQUE"), (1, 2, 5): (500.0, 300.0, "GRAND BAZAAR HALL"),
           (2, 2, 5): (500.0, 310.0, "DEPOT WAREHOUSE"), (1, 0, 3): (410.0, 260.0, "CITADEL GATEHOUSE"),
           (1, 3, 2): (430.0, 275.0, "BAZAAR CLINIC"), (2, 3, 5): (440.0, 285.0, "RIVERSIDE STATION"),
           (2, 0, 5): (420.0, 270.0, "SOUTH SOUQ HALL")}
    buildings, centres = [], {}
    for bi in range(16):
        brow, bcol = bi // 4, bi % 4
        cols, rows, skip = specs[bi]
        bx, by = col_x[bcol], row_y[brow]
        bw, bh = col_w[bcol], row_h[brow]
        cw, ch = bw / cols, bh / rows
        for idx in range(cols * rows):
            cr, cc = idx // cols, idx % cols
            cx = bx + (cc + 0.5) * cw
            cy = by + (cr + 0.5) * ch
            if idx == skip:
                if brow == 2 and bcol == 1 and idx == 9:
                    centres["GARDEN PARK"] = (cx, cy)
                continue
            if (brow, bcol, idx) in lms:
                lw, lh, name = lms[(brow, bcol, idx)]
                centres[name] = (cx, cy)
                buildings.append([cx - lw / 2, cy - lh / 2, lw, lh])
                continue
            buildings.append([cx - 175.0, cy - 107.5, 350.0, 215.0])
    out["grand"]["buildings"] = buildings
    obj_names = ["GRAND BAZAAR", "BAZAAR CLINIC", "DEPOT YARD", "RIVERSIDE STATION",
                 "GRAND MOSQUE", "CITADEL GATE", "GARDEN PARK", "SOUTH SOUQ"]
    src_name = {"GRAND BAZAAR": "GRAND BAZAAR HALL", "BAZAAR CLINIC": "BAZAAR CLINIC", "DEPOT YARD": "DEPOT WAREHOUSE",
                "RIVERSIDE STATION": "RIVERSIDE STATION", "GRAND MOSQUE": "GRAND MOSQUE", "CITADEL GATE": "CITADEL GATEHOUSE",
                "GARDEN PARK": "GARDEN PARK", "SOUTH SOUQ": "SOUTH SOUQ HALL"}
    out["grand"]["objectives"] = [{"name": n, "x": centres[src_name[n]][0], "y": centres[src_name[n]][1], "r": 240.0} for n in obj_names]
    # Spawn anchors, from the map table.
    out["grand"]["us_spawn"] = (170.0, 620.0)
    out["grand"]["ins_spawn"] = (8022.0, 620.0)
    return out


if __name__ == "__main__":
    d = parse()
    for k, v in d.items():
        print(k, v["w"], v["h"], "covers", len(v["covers"]), "buildings", len(v["buildings"]), "roads", len(v["roads"]), "objs", len(v["objectives"]))
        print("  roads", v["roads"][:3])
        print("  objs", [(o["name"], o["x"], o["y"]) for o in v["objectives"]])
