"""Build the Counterfire map props at 256 px in the sharp look.

Run from the repo root:
    python3 tools/art_cf_props/build_props.py

Hard-edged shapes only, alpha is 0 or 255 (no soft shadow, no blur), so a
prop stays clean at 48 px. Every prop is drawn top down, facing up (N) unless
its manifest entry says otherwise.
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from hardpaint import C  # noqa: E402

ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(ROOT, "art", "props256")
SAND = (196, 173, 133, 255)
PANEL = (13, 15, 13, 255)

OL = (18, 20, 18, 255)
SHADOW = (10, 12, 10, 70)

# sandbags
BAG = (168, 148, 110, 255)
BAG_HI = (192, 172, 132, 255)
BAG_LO = (125, 108, 78, 255)
BAG_SEAM = (74, 63, 48, 255)
# concrete
CON = (154, 151, 143, 255)
CON_HI = (181, 178, 168, 255)
CON_LO = (110, 107, 100, 255)
REBAR = (122, 78, 48, 255)
# drum
DRUM = (107, 110, 74, 255)
DRUM_HI = (132, 135, 93, 255)
DRUM_LO = (75, 77, 51, 255)
RUST = (138, 84, 52, 255)
SCORCH = (46, 44, 40, 255)
# car
CAR = (58, 56, 53, 255)
CAR_HI = (78, 75, 70, 255)
CAR_LO = (38, 37, 34, 255)
GLASS = (26, 26, 24, 255)
TYRE = (28, 28, 26, 255)
# net
NET = (79, 90, 58, 255)
NET_LO = (58, 67, 42, 255)
POLE = (72, 66, 54, 255)
# crate
CRATE = (79, 90, 58, 255)
CRATE_HI = (100, 112, 74, 255)
CRATE_LO = (57, 66, 42, 255)
STEEL = (141, 138, 122, 255)
STEEL_LO = (100, 98, 86, 255)


def ease(c, mask, base, hi, lo, w=6):
    """Flat fill with a light rim on the top-left edge and a shade rim opposite."""
    c.fill(mask, base)
    xs = [p[0] for p in mask]
    ys = [p[1] for p in mask]
    if not xs:
        return
    cx, cy = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2
    c.fill({p for p in mask - c.shift(mask, w, w) if p[0] + p[1] < cx + cy}, hi)
    c.fill({p for p in mask - c.shift(mask, -w, -w) if p[0] + p[1] > cx + cy}, lo)


# ---------------- props ----------------

def sandbag_wall():
    c = C(256, 256)
    rows, bags = 3, 3
    bw, bh = 62, 26
    x0, y0, gap = 30, 92, 4
    body = set()
    for r in range(rows):
        off = 0 if r % 2 == 0 else (bw + gap) // 2
        for b in range(bags + 1):
            bx = x0 + off + b * (bw + gap)
            if bx > 224:
                continue
            m = c.m_rrect(bx, y0 + r * (bh + gap), min(bx + bw, 226), y0 + r * (bh + gap) + bh, 9)
            body |= m
            c.fill(m, BAG_SEAM)
            inner = c.m_rrect(bx + 2, y0 + r * (bh + gap) + 2, min(bx + bw, 226) - 2,
                              y0 + r * (bh + gap) + bh - 2, 8)
            ease(c, inner, BAG, BAG_HI, BAG_LO, 4)
            # tie crease
            c.fill(c.m_rect(bx + bw // 2 - 1, y0 + r * (bh + gap) + 6,
                            bx + bw // 2 + 1, y0 + r * (bh + gap) + bh - 6) & inner, BAG_SEAM)
    c.shadow(body, 7, 9, SHADOW)
    c.outline(2, OL)
    return c


def jersey_barrier(damaged=False):
    c = C(256, 256)
    # horizontal: long axis east-west, sloping ends, narrow ridge on top
    body = c.m_poly([(34, 106), (222, 106), (208, 150), (48, 150)])
    ridge = c.m_poly([(58, 96), (198, 96), (206, 118), (50, 118)])
    full = body | ridge
    c.shadow(full, 7, 9, SHADOW)
    ease(c, body, CON, CON_HI, CON_LO, 7)
    ease(c, ridge, CON_HI, (206, 203, 192, 255), CON, 5)
    # lifting slots and centre seam
    for sx in (86, 152):
        c.fill(c.m_rrect(sx, 126, sx + 18, 140, 3), (74, 71, 66, 255))
    c.fill(c.m_rect(127, 118, 130, 150) & full, CON_LO)
    if damaged:
        # broken east end: one clean wedge gone, cracks inside, chunky rubble at the break
        bite = c.m_poly([(222, 106), (194, 106), (210, 128), (192, 138), (206, 150), (208, 150)])
        c.fill(full & bite, None)
        full = full - bite
        # rebuild the cast shadow for the broken outline, the old one followed the missing corner
        c.fill({(x, y) for y in range(256) for x in range(256) if c.px[y][x] == SHADOW}, None)
        c.shadow(full, 7, 9, SHADOW)
        for (x0, y0, x1, y1) in ((186, 110, 200, 126), (160, 118, 184, 140), (136, 116, 158, 126)):
            c.fill(c.m_capsule(x0, y0, x1, y1, 1) & full, CON_LO)
        for (rx, ry) in ((199, 112), (196, 134)):
            c.fill(c.m_ellipse(rx, ry, 2, 2) & full, REBAR)
        for (rx, ry, rw, rh) in ((192, 152, 24, 16), (214, 160, 13, 10)):
            ease(c, c.m_rrect(rx, ry, rx + rw, ry + rh, 3), CON, CON_HI, CON_LO, 3)
        c.outline(2, OL, mask=full)
        return c, full
    c.outline(2, OL)
    return c


def oil_drum(damaged=False):
    c = C(256, 256)
    outer = c.m_ellipse(128, 128, 46, 46)
    body = outer
    c.shadow(body, 7, 9, SHADOW)
    c.fill(body, DRUM_LO)
    c.fill(c.m_ellipse(128, 128, 40, 40), DRUM)
    c.fill(c.m_ellipse(126, 125, 34, 34), DRUM_HI)
    c.fill(c.m_ellipse(128, 128, 34, 34) - c.m_ellipse(126, 125, 32, 32), DRUM_LO)
    # lid bungs
    c.fill(c.m_ellipse(142, 114, 5, 5), DRUM_LO)
    c.fill(c.m_ellipse(112, 140, 4, 4), DRUM_LO)
    # light arc on the rim
    c.fill(c.crescent(124, 122, 44, 44, 14, 16) - c.m_ellipse(128, 128, 40, 40), (150, 153, 108, 255))
    if damaged:
        # dented rim, one burnt quadrant, a hole in the lid with a rust ring
        c.fill(body - c.m_ellipse(128, 128, 40, 40), DRUM_LO)
        c.fill(c.m_ellipse(160, 158, 26, 26) - c.m_ellipse(168, 166, 24, 24), DRUM_LO)
        c.fill(c.crescent(140, 150, 34, 34, -6, -8) & body, SCORCH)
        c.fill(c.m_ellipse(142, 114, 5, 5), DRUM_HI)
        c.fill(c.m_ellipse(118, 146, 18, 16) & body, (120, 76, 48, 255))
        c.fill(c.m_ellipse(118, 146, 14, 12), (30, 30, 27, 255))
        c.fill(c.m_ellipse(120, 148, 8, 7), (12, 13, 11, 255))
        c.fill(c.m_capsule(100, 106, 112, 98, 2) & body, RUST)
    c.outline(2, OL)
    return c


def burnt_car():
    c = C(256, 256)
    # faces east: nose on the right
    body = (c.m_poly([(58, 96), (186, 88), (216, 106), (222, 128), (216, 150),
                      (186, 168), (58, 160), (44, 140), (44, 116)]) |
            c.m_rrect(52, 92, 200, 164, 14))
    cabin = c.m_rrect(96, 96, 168, 160, 10)
    wheels = (c.m_rrect(66, 80, 96, 96, 5) | c.m_rrect(66, 160, 96, 176, 5) |
              c.m_rrect(172, 78, 202, 94, 5) | c.m_rrect(172, 162, 202, 178, 5))
    full = body | wheels
    c.shadow(full, 7, 9, SHADOW)
    c.fill(full, TYRE)
    ease(c, body, CAR, CAR_HI, CAR_LO, 8)
    # burnt out glass
    c.fill(c.m_rrect(100, 100, 166, 120, 4) & cabin, GLASS)
    c.fill(c.m_rrect(100, 136, 166, 156, 4) & cabin, GLASS)
    c.fill(c.m_rrect(104, 124, 162, 132, 3) & cabin, CAR_LO)
    # scorch and rust
    c.fill(c.m_ellipse(120, 132, 22, 16) & body, SCORCH)
    c.fill(c.m_ellipse(180, 146, 14, 10) & body, SCORCH)
    c.fill(c.m_ellipse(96, 112, 12, 8) & body, RUST)
    c.fill(c.m_ellipse(196, 110, 9, 7) & body, RUST)
    # missing door panel and dents
    c.fill(c.m_rrect(108, 122, 140, 150, 4) & body, SCORCH)
    for (x0, y0, x1, y1) in ((150, 98, 176, 116), (58, 104, 74, 128), (160, 152, 190, 162)):
        c.fill(c.m_capsule(x0, y0, x1, y1, 1) & body, CAR_LO)
    # burnt hood ribs
    for x in (176, 190, 204):
        c.fill(c.m_rect(x, 112, x + 2, 148) & body, CAR_LO)
    c.outline(2, OL)
    return c


def camo_net_frame():
    """Camo net on a four pole frame, seen from above: an open mesh of leaf
    patches with real gaps, so the ground shows through between them."""
    c = C(256, 256)
    x0, y0, x1, y1 = 40, 58, 216, 206
    seed = 20261221

    def rnd():
        nonlocal seed
        seed = (seed * 1103515245 + 12345) & 0x7FFFFFFF
        return seed / 0x7FFFFFFF

    mesh = set()
    # leaf patches on a jittered grid, two passes so the mesh looks woven
    for gy in range(y0 + 4, y1 - 2, 13):
        for gx in range(x0 + 4, x1 - 2, 13):
            px = gx + (rnd() - 0.5) * 9
            py = gy + (rnd() - 0.5) * 9
            rx = 6 + rnd() * 5
            ry = 4 + rnd() * 3
            mesh |= c.m_ellipse(px, py, rx, ry)
    for gy in range(y0 + 10, y1 - 2, 17):
        for gx in range(x0 + 10, x1 - 2, 17):
            px = gx + (rnd() - 0.5) * 7
            py = gy + (rnd() - 0.5) * 7
            mesh |= c.m_ellipse(px, py, 5 + rnd() * 4, 6 + rnd() * 3)
    frame = c.m_rect(x0, y0, x1, y1)
    # sagging corners: cut the four corners back
    for (cx, cy) in ((x0, y0), (x1, y0), (x0, y1), (x1, y1)):
        mesh -= c.m_ellipse(cx, cy, 16, 16) - c.m_ellipse(cx, cy, 12, 12)
    mesh &= frame
    c.fill(mesh, NET)
    lo = {p for p in mesh if (p[0] * 3 + p[1] * 5) % 11 < 4}
    c.fill(lo, NET_LO)
    # rope border along the four edges with a sag
    border = (c.m_rect(x0, y0, x1, y0 + 3) | c.m_rect(x0, y1 - 3, x1, y1) |
              c.m_rect(x0, y0, x0 + 3, y1) | c.m_rect(x1 - 3, y0, x1, y1))
    c.fill(border, POLE)
    # poles at the corners and mid edges
    for (px, py) in ((x0 + 1, y0 + 1), (x1 - 1, y0 + 1), (x0 + 1, y1 - 1), (x1 - 1, y1 - 1),
                     ((x0 + x1) // 2, y0 + 1), ((x0 + x1) // 2, y1 - 1)):
        c.fill(c.m_ellipse(px, py, 5, 5), POLE)
        c.fill(c.m_ellipse(px - 1, py - 1, 3, 3), (94, 87, 71, 255))
    c.outline(1, OL, mask=mesh | border)
    return c


def ammo_crates():
    c = C(256, 256)

    def crate(cx0, cy0, cx1, cy1):
        m = c.m_rrect(cx0, cy0, cx1, cy1, 6)
        c.fill(m, CRATE_LO)
        inner = c.m_rrect(cx0 + 3, cy0 + 3, cx1 - 3, cy1 - 3, 5)
        ease(c, inner, CRATE, CRATE_HI, CRATE_LO, 6)
        for t in (0.32, 0.66):
            y = cy0 + (cy1 - cy0) * t
            c.fill(c.m_rect(cx0 + 4, y, cx1 - 4, y + 2) & inner, CRATE_LO)
        # steel corner brackets
        for (bx0, by0, bx1, by1) in ((cx0, cy0, cx0 + 14, cy0 + 12), (cx1 - 14, cy0, cx1, cy0 + 12),
                                    (cx0, cy1 - 12, cx0 + 14, cy1), (cx1 - 14, cy1 - 12, cx1, cy1)):
            c.fill(c.m_rrect(bx0, by0, bx1, by1, 3) & m, STEEL)
            c.fill(c.m_rect(bx0 + 3, by0 + 3, bx1 - 3, by1 - 3) & m, STEEL_LO)
        # latch plate and amber band
        c.fill(c.m_rrect(cx0 + (cx1 - cx0) // 2 - 10, cy1 - 16, cx0 + (cx1 - cx0) // 2 + 10, cy1 - 6, 2) & m, STEEL)
        c.fill(c.m_rect(cx0 + 12, cy0 + (cy1 - cy0) // 2 - 3, cx1 - 12, cy0 + (cy1 - cy0) // 2 + 3) & inner,
               (150, 120, 62, 255))
        return m

    low_l = crate(34, 96, 124, 194)
    low_r = crate(120, 108, 210, 206)
    top = crate(74, 66, 188, 158)
    full = low_l | low_r | top
    c.shadow(full, 7, 9, SHADOW)
    # redraw order: shadow first, then lower crates, then top crate on top
    low_l = crate(34, 96, 124, 194)
    low_r = crate(120, 108, 210, 206)
    top = crate(74, 66, 188, 158)
    c.outline(2, OL)
    return c


# ---------------- export ----------------

PROPS = [
    # name, file, builder, footprint_m, facing, anchor note
    ("sandbag_wall", "sandbag_wall.png", sandbag_wall, [6.1, 2.8],
     "long axis east-west, wall face to the south",
     "Anchor (128,128) is the middle of the wall footprint."),
    ("jersey_barrier", "jersey_barrier.png", lambda: jersey_barrier(False), [6.0, 1.7],
     "long axis east-west, ridge on top, slopes to south",
     "Anchor (128,128) is the middle of the barrier footprint."),
    ("jersey_barrier_damaged", "jersey_barrier_damaged.png", lambda: jersey_barrier(True)[0], [5.2, 1.7],
     "long axis east-west, broken east end",
     "Anchor (128,128) is the middle of the barrier footprint; the break is at the east end."),
    ("oil_drum", "oil_drum.png", lambda: oil_drum(False), [2.9, 2.9],
     "upright, seen from straight above, no facing",
     "Anchor (128,128) is the centre of the drum base."),
    ("oil_drum_damaged", "oil_drum_damaged.png", lambda: oil_drum(True), [2.9, 2.9],
     "upright, seen from straight above, no facing",
     "Anchor (128,128) is the centre of the drum base; dent on the east rim, hole on the south-west lid."),
    ("burnt_car_wreck", "burnt_car_wreck.png", burnt_car, [5.6, 2.9],
     "faces east: nose to the right",
     "Anchor (128,128) is the middle of the chassis footprint."),
    ("camo_net_frame", "camo_net_frame.png", camo_net_frame, [5.5, 4.6],
     "square frame, square to the map, no facing",
     "Anchor (128,128) is the centre of the net opening; gaps in the mesh show the ground."),
    ("ammo_crates", "ammo_crates.png", ammo_crates, [5.5, 4.4],
     "stack seen from above, top crate square to the map",
     "Anchor (128,128) is the middle of the whole stack."),
]


def paste(dst, src, ox, oy):
    for y in range(src.h):
        for x in range(src.w):
            col = src.px[y][x]
            if col is not None and 0 <= ox + x < dst.w and 0 <= oy + y < dst.h:
                dst.px[oy + y][ox + x] = col


def scaled(src, size):
    out = C(size, size)
    step = src.w / size
    for y in range(size):
        sy = min(src.h - 1, int(y * step))
        for x in range(size):
            out.px[y][x] = src.px[sy][min(src.w - 1, int(x * step))]
    return out


def grid(canvases, cols, bg, pad=8):
    rows = (len(canvases) + cols - 1) // cols
    cw = max(c.w for c in canvases)
    ch = max(c.h for c in canvases)
    sheet = C(pad + cols * (cw + pad), pad + rows * (ch + pad), bg)
    for i, c in enumerate(canvases):
        r, k = divmod(i, cols)
        paste(sheet, c, pad + k * (cw + pad) + (cw - c.w) // 2, pad + r * (ch + pad) + (ch - c.h) // 2)
    return sheet


def main():
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(os.path.join(OUT, "previews"), exist_ok=True)
    made = []
    entries = []
    for name, fn, builder, footprint, facing, anchor in PROPS:
        c = builder()
        assert c.w == 256 and c.h == 256, name
        c.save(os.path.join(OUT, fn))
        made.append(c)
        entries.append({
            "name": name,
            "file": fn,
            "size_px": [256, 256],
            "anchor_px": [128, 128],
            "anchor_note": anchor,
            "footprint_m": footprint,
            "faces": facing,
        })
    # 4 x 2 grid of all eight props
    previews = [
        ("props_128_sand.png", grid([scaled(c, 128) for c in made], 4, SAND)),
        ("props_128_panel.png", grid([scaled(c, 128) for c in made], 4, PANEL)),
        ("props_48_sand.png", grid([scaled(c, 48) for c in made], 8, SAND)),
        ("props_48_panel.png", grid([scaled(c, 48) for c in made], 8, PANEL)),
    ]
    for fn, sheet in previews:
        sheet.save(os.path.join(OUT, "previews", fn))
    with open(os.path.join(OUT, "props256_manifest.json"), "w") as f:
        json.dump({
            "project": "counterfire",
            "set": "props256",
            "version": 1,
            "date": "2026-12-21",
            "style": "sharp top-down, hard edges, flat colour bands, no blur halo",
            "frame_px": [256, 256],
            "anchor_px": [128, 128],
            "scale": "32 px per metre, same as the art library; 256 px = 8 m",
            "alpha": "true alpha, every pixel is 0 or 255 except one flat cast shadow at alpha 70",
            "shadow": "flat shadow offset (+7,+9) px on the ground, on every prop except the camo net",
            "previews": [p[0] for p in previews],
            "preview_order": [e["name"] for e in entries],
            "props": entries,
        }, f, indent=2)
        f.write("\n")
    print("wrote", len(entries), "props to", os.path.normpath(OUT))


if __name__ == "__main__":
    main()
