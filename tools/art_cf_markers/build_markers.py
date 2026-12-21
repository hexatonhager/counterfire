"""Build the Counterfire faction markers and rank badges.

Run from the repo root:
    python3 tools/art_cf_markers/build_markers.py

All art is hard-edged: alpha is 0 or 255, so a marker stays clean at 48 px.
"""
import json
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

from hardpaint import C  # noqa: E402

ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
OUT_M = os.path.join(ROOT, "art", "markers")
OUT_B = os.path.join(ROOT, "art", "rankbadges")

OL = (18, 20, 18, 255)
DARK = (20, 23, 21, 255)

# faction id -> accent, silhouette
FACTIONS = [
    ("us_army", "#8fae5a", "shield"),
    ("us_navy_sf", "#4b9ab5", "circle"),
    ("philippine_army", "#6aa653", "hex"),
    ("philippine_sf", "#3fa89d", "diamond"),
    ("un_peacekeepers", "#4b8fe0", "rsquare"),
    ("insurgent", "#c65b35", "tri"),
    ("militia", "#c99a3d", "pin"),
]


def rgb(h):
    return (int(h[1:3], 16), int(h[3:5], 16), int(h[5:7], 16), 255)


def star(c, cx, cy, r, s, col):
    pts = []
    for i in range(10):
        a = -math.pi / 2 + i * math.pi / 5
        rr = r if i % 2 == 0 else r * 0.42
        pts.append((cx + math.cos(a) * rr, cy + math.sin(a) * rr))
    c.fill(c.m_poly(pts), col)


def silhouette(c, kind, s):
    R = 108 * s
    cx = cy = 128 * s
    if kind == "circle":
        return c.m_ellipse(cx, cy, R, R)
    if kind == "shield":
        m = c.m_poly([(cx - R, cy - R * 0.92), (cx + R, cy - R * 0.92),
                      (cx + R * 0.86, cy + R * 0.30), (cx, cy + R),
                      (cx - R * 0.86, cy + R * 0.30)])
        return m | c.m_ellipse(cx, cy - R * 0.92, R, R * 0.42)
    if kind == "hex":
        pts = [(cx + math.cos(math.pi / 3 * i - math.pi / 2) * R,
                cy + math.sin(math.pi / 3 * i - math.pi / 2) * R) for i in range(6)]
        return c.m_poly(pts)
    if kind == "diamond":
        return c.m_poly([(cx, cy - R), (cx + R * 0.86, cy), (cx, cy + R), (cx - R * 0.86, cy)])
    if kind == "rsquare":
        return c.m_rrect(cx - R * 0.92, cy - R * 0.92, cx + R * 0.92, cy + R * 0.92, R * 0.30)
    if kind == "tri":
        return c.m_poly([(cx, cy + R), (cx + R, cy - R * 0.72), (cx - R, cy - R * 0.72)])
    # pin: teardrop, point down
    body = c.m_ellipse(cx, cy - R * 0.22, R * 0.80, R * 0.80)
    tip = c.m_poly([(cx - R * 0.62, cy + R * 0.28), (cx + R * 0.62, cy + R * 0.28), (cx, cy + R)])
    return body | tip


def glyph(c, fid, s, col):
    cx = cy = 128 * s
    r = 44 * s
    if fid == "us_army":
        star(c, cx, cy, r, s, col)
    elif fid == "us_navy_sf":
        c.fill(c.m_rect(cx - 5 * s, cy - r, cx + 5 * s, cy + r * 0.62), col)
        c.fill(c.m_capsule(cx - r * 0.72, cy - r * 0.52, cx, cy - r * 0.06, 4 * s), col)
        c.fill(c.m_capsule(cx + r * 0.72, cy - r * 0.52, cx, cy - r * 0.06, 4 * s), col)
        c.fill(c.m_capsule(cx - r * 0.52, cy + r * 0.52, cx, cy + r * 0.72, 4 * s), col)
        c.fill(c.m_capsule(cx + r * 0.52, cy + r * 0.52, cx, cy + r * 0.72, 4 * s), col)
    elif fid == "philippine_army":
        c.fill(c.m_ellipse(cx, cy, r * 0.42, r * 0.42), col)
        for i in range(8):
            a = i * math.pi / 4
            c.fill(c.m_capsule(cx + math.cos(a) * r * 0.58, cy + math.sin(a) * r * 0.58,
                               cx + math.cos(a) * r, cy + math.sin(a) * r, 4 * s), col)
    elif fid == "philippine_sf":
        c.fill(c.m_poly([(cx + r * 0.30, cy - r), (cx - r * 0.36, cy + r * 0.14),
                         (cx + r * 0.02, cy + r * 0.14), (cx - r * 0.26, cy + r),
                         (cx + r * 0.52, cy - r * 0.10), (cx + r * 0.10, cy - r * 0.10)]), col)
    elif fid == "un_peacekeepers":
        ring = c.m_ellipse(cx, cy, r * 0.94, r * 0.94) - c.m_ellipse(cx, cy, r * 0.66, r * 0.66)
        c.fill(ring, col)
        c.fill(c.m_rect(cx - r * 0.94, cy - 4 * s, cx + r * 0.94, cy + 4 * s), col)
        c.fill(c.m_ellipse(cx, cy, r * 0.34, r * 0.94) - c.m_ellipse(cx, cy, r * 0.20, r * 0.80), col)
    elif fid == "insurgent":
        c.fill(c.m_poly([(cx, cy - r), (cx + r * 0.56, cy + r * 0.10),
                         (cx + r * 0.24, cy + r * 0.10), (cx + r * 0.36, cy + r),
                         (cx - r * 0.36, cy + r * 0.72), (cx - r * 0.56, cy + r * 0.10),
                         (cx - r * 0.24, cy + r * 0.10)]), col)
    elif fid == "militia":
        c.fill(c.m_capsule(cx - r, cy - r * 0.62, cx + r, cy + r * 0.62, 5 * s), col)
        c.fill(c.m_capsule(cx - r, cy + r * 0.62, cx + r, cy - r * 0.62, 5 * s), col)


def mix(col, other, f):
    return tuple(max(0, min(255, round(col[i] + (other[i] - col[i]) * f))) for i in range(3)) + (255,)


def marker(size, fid, kind, accent):
    c = C(size, size)
    s = size / 256.0
    body = silhouette(c, kind, s)
    base = rgb(accent)
    c.fill(body, base)
    cx = cy = 128 * s
    hi = {p for p in body - c.shift(body, 5 * s, 5 * s) if p[0] + p[1] < 2 * (cx + cy) - 6 * s}
    lo = {p for p in body - c.shift(body, -5 * s, -5 * s) if p[0] + p[1] > 2 * (cx + cy) + 6 * s}
    c.fill(hi, mix(base, (255, 255, 255), 0.22))
    c.fill(lo, mix(base, (0, 0, 0), 0.28))
    glyph(c, fid, s, DARK)
    c.outline(max(1, round(3 * s)), OL)
    return c





# ---------------- rank badges ----------------

METALS = {
    "bronze": ("#b06a3a", "#d18a54", "#7a4522", 1),
    "silver": ("#c8d2dc", "#eaf0f5", "#8d98a3", 2),
    "gold": ("#e0a030", "#f5c85e", "#a06e1a", 3),
}


def chevron(c, cx, y, w, rise, t, col):
    pts = [(cx - w, y), (cx, y + rise), (cx + w, y),
           (cx + w, y + t), (cx, y + rise + t), (cx - w, y + t)]
    m = c.m_poly(pts)
    c.fill(m, col)
    return m


def badge(name):
    base_h, hi_h, lo_h, bars = METALS[name]
    base, hi, lo = rgb(base_h), rgb(hi_h), rgb(lo_h)
    c = C(256, 256)
    cx = 128
    plate = (c.m_poly([(40, 34), (216, 34), (216, 150), (128, 232), (40, 150)]) |
             c.m_ellipse(128, 34, 88, 26))
    c.fill(plate, base)
    c.fill({p for p in plate - c.shift(plate, 7, 7) if p[0] + p[1] < 300}, hi)
    c.fill({p for p in plate - c.shift(plate, -7, -7) if p[0] + p[1] > 390}, lo)
    # inner border line
    inner = c.m_poly([(56, 48), (200, 48), (200, 146), (128, 214), (56, 146)])
    c.fill(inner - c.m_poly([(62, 54), (194, 54), (194, 144), (128, 205), (62, 144)]), lo)
    stack = (bars - 1) * 40 + 46
    top = 112 - stack // 2
    masks = []
    for i in range(bars):
        masks.append(chevron(c, cx, top + i * 40, 60, 30, 16, lo))
    for m in masks:
        c.outline(2, OL, mask=m)
    c.outline(3, OL, mask=plate)
    # small buckle at the bottom point
    c.fill(c.m_ellipse(128, 192, 11, 11), hi)
    c.outline(2, OL, mask=c.m_ellipse(128, 192, 11, 11))
    return c


# ---------------- export ----------------

SAND = (196, 173, 133, 255)
PANEL = (13, 15, 13, 255)
GLYPH_NAMES = {
    "us_army": "five point star",
    "us_navy_sf": "trident",
    "philippine_army": "sun with eight rays",
    "philippine_sf": "lightning bolt",
    "un_peacekeepers": "globe",
    "insurgent": "flame",
    "militia": "crossed bars",
}
SHAPE_NAMES = {
    "shield": "shield",
    "circle": "circle",
    "hex": "hexagon",
    "diamond": "diamond",
    "rsquare": "rounded square",
    "tri": "triangle, point down",
    "pin": "pin, point down",
}


def paste(dst, src, ox, oy):
    for y in range(src.h):
        for x in range(src.w):
            col = src.px[y][x]
            if col is not None:
                if 0 <= ox + x < dst.w and 0 <= oy + y < dst.h:
                    dst.px[oy + y][ox + x] = col


def row_items(canvases, bg, pad=8):
    w = pad + sum(c.w + pad for c in canvases)
    h = max(c.h for c in canvases) + 2 * pad
    sheet = C(w, h, bg)
    x = pad
    for c in canvases:
        paste(sheet, c, x, pad + (h - 2 * pad - c.h) // 2)
        x += c.w + pad
    return sheet


def main():
    os.makedirs(OUT_M, exist_ok=True)
    os.makedirs(os.path.join(OUT_M, "previews"), exist_ok=True)
    os.makedirs(OUT_B, exist_ok=True)
    os.makedirs(os.path.join(OUT_B, "previews"), exist_ok=True)

    entries = []
    for fid, accent, kind in FACTIONS:
        for size in (256, 128, 48):
            marker(size, fid, kind, accent).save(os.path.join(OUT_M, "marker_%s_%d.png" % (fid, size)))
        entries.append({
            "faction": fid,
            "accent": accent,
            "shape": SHAPE_NAMES[kind],
            "glyph": GLYPH_NAMES[fid],
            "files": {"256": "marker_%s_256.png" % fid,
                      "128": "marker_%s_128.png" % fid,
                      "48": "marker_%s_48.png" % fid},
        })
    m48 = [marker(48, f, k, a) for f, a, k in FACTIONS]
    m128 = [marker(128, f, k, a) for f, a, k in FACTIONS]
    m256 = [marker(256, f, k, a) for f, a, k in FACTIONS]
    previews = [
        ("markers_48_sand.png", row_items(m48, SAND, 6)),
        ("markers_48_panel.png", row_items(m48, PANEL, 6)),
        ("markers_128_sand.png", row_items(m128, SAND)),
        ("markers_256_panel.png", row_items(m256, PANEL)),
    ]
    for fn, sheet in previews:
        sheet.save(os.path.join(OUT_M, "previews", fn))
    with open(os.path.join(OUT_M, "markers_manifest.json"), "w") as f:
        json.dump({
            "project": "counterfire",
            "set": "faction_markers",
            "version": 1,
            "date": "2026-12-21",
            "style": "flat accent silhouette, dark glyph, hard alpha, no text",
            "sizes": [48, 128, 256],
            "facing": "no facing, drawn upright for map and roster use",
            "notes": "one colour, one shape and one glyph per faction, so a marker still reads if the colour is lost",
            "previews": [p[0] for p in previews],
            "order": [f[0] for f in FACTIONS],
            "markers": entries,
        }, f, indent=2)
        f.write("\n")

    badges = []
    for name in ("bronze", "silver", "gold"):
        c = badge(name)
        c.save(os.path.join(OUT_B, "badge_%s_256.png" % name))
        for size in (96, 48):
            sc = C(size, size)
            step = 256 / size
            for y in range(size):
                for x in range(size):
                    sc.px[y][x] = c.px[min(255, int(y * step))][min(255, int(x * step))]
            sc.save(os.path.join(OUT_B, "badge_%s_%d.png" % (name, size)))
        base_h, hi_h, lo_h, bars = METALS[name]
        badges.append({"rank": name, "chevrons": bars, "base": base_h, "light": hi_h, "shade": lo_h,
                       "files": {"256": "badge_%s_256.png" % name,
                                 "96": "badge_%s_96.png" % name,
                                 "48": "badge_%s_48.png" % name}})
    bc = [badge(n) for n in ("bronze", "silver", "gold")]
    bprev = [("badges_256_panel.png", row_items(bc, PANEL)),
             ("badges_256_sand.png", row_items(bc, SAND))]
    for fn, sheet in bprev:
        sheet.save(os.path.join(OUT_B, "previews", fn))
    with open(os.path.join(OUT_B, "rankbadges_manifest.json"), "w") as f:
        json.dump({
            "project": "counterfire",
            "set": "rank_badges",
            "version": 1,
            "date": "2026-12-21",
            "style": "shield plate with chevrons, hard alpha, no text",
            "sizes": [256, 96, 48],
            "count_by_rank": {"bronze": 1, "silver": 2, "gold": 3},
            "previews": [p[0] for p in bprev],
            "badges": badges,
        }, f, indent=2)
        f.write("\n")
    print("markers and badges written")


if __name__ == "__main__":
    main()
