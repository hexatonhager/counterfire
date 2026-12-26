#!/usr/bin/env python3
"""Faction art for Counterfire: emblems, squad card marks, unit sprites and
vehicle sprites for the Soviet, Halberd, Chinese and NATO factions.

Style follows the runtime sets: flat muted palette, soot outlines, 96x96 soldier
cells (8 directions, same action columns), 8-direction / 3-state vehicle sheets,
48 and 32 px flat amber squad marks with hard alpha, 256x256 shields for the
faction emblems, and 112x44 weapon icon cells.

Unit sprites are palette reworks of the existing library actor sheets at the
same cell size and action layout, so the resolution and animation data stay
identical to the current sets. Vehicle sprites are drawn top-down in the same
palette and seeded, so a run gives the same sheets every time.

Run: python3 tools/gen_faction_art.py
"""
import json
import math
import os

from PIL import Image, ImageDraw, ImageOps, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ART = os.path.join(ROOT, "art")
MANIFEST = os.path.join(ART, "manifest.json")
GAME_MANIFEST = os.path.join(ART, "game_manifest.json")

SOOT = (0x1A, 0x17, 0x14)
BONE = (0xE2, 0xDC, 0xCB)
AMBER = (0xE0, 0xA0, 0x30)
STEEL = (0x4A, 0x4D, 0x48)
STEEL_L = (0x7A, 0x7D, 0x74)
STEEL_D = (0x2E, 0x30, 0x2D)


def save(im, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    im.save(path, optimize=True)
    print("wrote", os.path.relpath(path, ROOT), im.size)


# ---------------------------------------------------------------------------
# 1. Faction emblems, 256x256 shields
# ---------------------------------------------------------------------------

def star(d, cx, cy, r, fill, outline=None):
    pts = []
    for i in range(10):
        ang = -math.pi / 2 + i * math.pi / 5
        rad = r if i % 2 == 0 else r * 0.42
        pts.append((cx + math.cos(ang) * rad, cy + math.sin(ang) * rad))
    d.polygon(pts, fill=fill)
    if outline:
        d.line(pts + [pts[0]], fill=outline, width=6)


def shield_base(d, body, rim, dark):
    # Outer shield outline, cream rim, inner body.
    outer = [(70, 44), (442, 44), (442, 300), (256, 486), (70, 300)]
    d.polygon(outer, fill=SOOT)
    d.line(outer + [outer[0]], fill=SOOT, width=18, joint="curve")
    inner = [(92, 68), (420, 68), (420, 290), (256, 452), (92, 290)]
    d.polygon(inner, fill=BONE)
    d.line(inner + [inner[0]], fill=SOOT, width=10, joint="curve")
    face = [(112, 90), (400, 90), (400, 284), (256, 420), (112, 284)]
    d.polygon(face, fill=body)
    d.line(face + [face[0]], fill=dark, width=8, joint="curve")
    # Label bar.
    d.rectangle([148, 432, 364, 492], fill=BONE, outline=SOOT, width=10)
    return face


def emblem(kind):
    S = 2
    W = 512
    im = Image.new("RGBA", (W * S, W * S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # scale helper: draw on 512 grid then scale by working directly at 2x.
    def P(x, y):
        return (x * S, y * S)

    def rect(x0, y0, x1, y1, fill, outline=None, w=0):
        d.rectangle([x0 * S, y0 * S, x1 * S, y1 * S], fill=fill, outline=outline, width=w * S)

    def circ(cx, cy, r, fill, outline=None, w=0):
        d.ellipse([(cx - r) * S, (cy - r) * S, (cx + r) * S, (cy + r) * S], fill=fill, outline=outline, width=w * S)

    def poly(pts, fill, outline=None, w=0):
        sp = [(x * S, y * S) for x, y in pts]
        d.polygon(sp, fill=fill)
        if outline:
            d.line(sp + [sp[0]], fill=outline, width=w * S, joint="curve")

    def line(pts, fill, w):
        d.line([(x * S, y * S) for x, y in pts], fill=fill, width=w * S, joint="curve")

    def st(cx, cy, r, fill, outline=None):
        star(d, cx * S, cy * S, r * S, fill, outline)

    def label(text, col):
        # simple block letters made from rectangles, no font dependency
        pass

    if kind == "soviet":
        body, rim, dark = (0x7A, 0x24, 0x1E), BONE, (0x4A, 0x14, 0x10)
        outer = [(70, 44), (442, 44), (442, 300), (256, 486), (70, 300)]
        poly(outer, SOOT)
        inner = [(92, 68), (420, 68), (420, 290), (256, 452), (92, 290)]
        poly(inner, BONE, SOOT, 5)
        face = [(112, 90), (400, 90), (400, 284), (256, 420), (112, 284)]
        poly(face, body, dark, 4)
        circ(256, 230, 78, dark, SOOT, 5)
        circ(256, 230, 68, (0x9A, 0x30, 0x26))
        st(256, 222, 50, (0xD9, 0xB4, 0x5E), SOOT)
        # hammer and sickle, simple strokes
        line([(226, 250), (288, 196)], BONE, 9)
        rect(276, 184, 306, 200, BONE, SOOT, 3)
        line([(240, 208), (272, 252)], BONE, 7)
        rect(148, 432, 364, 492, BONE, SOOT, 5)
        # "SOV" blocks
        for i, bx in enumerate((190, 254, 306)):
            rect(bx, 450, bx + 36, 474, SOOT)
            rect(bx + 10, 452, bx + 26, 462, BONE)
    elif kind == "halberd":
        body, rim, dark = (0x2B, 0x2C, 0x30), BONE, (0x15, 0x16, 0x18)
        outer = [(96, 52), (416, 52), (416, 300), (256, 470), (96, 300)]
        poly(outer, SOOT)
        inner = [(116, 74), (396, 74), (396, 290), (256, 438), (116, 290)]
        poly(inner, BONE, SOOT, 5)
        face = [(134, 94), (378, 94), (378, 286), (256, 410), (134, 286)]
        poly(face, body, dark, 4)
        # halberd: pole up the middle, axe head left, spike tip
        line([(256, 150), (256, 360)], (0x8A, 0x6A, 0x3E), 14)
        line([(256, 150), (256, 360)], SOOT, 3)
        poly([(256, 150), (188, 140), (176, 196), (200, 232), (256, 214)], (0xC9, 0xA2, 0x5A), SOOT, 5)
        poly([(256, 150), (312, 148), (302, 188), (256, 200)], (0x9A, 0x7B, 0x44), SOOT, 5)
        poly([(256, 150), (240, 116), (256, 76), (272, 116)], (0xC9, 0xA2, 0x5A), SOOT, 5)
        rect(148, 432, 364, 492, BONE, SOOT, 5)
        rect(174, 452, 196, 474, SOOT)
        rect(208, 452, 230, 474, SOOT)
        rect(242, 452, 264, 474, SOOT)
        rect(276, 452, 298, 474, SOOT)
        rect(310, 452, 332, 474, SOOT)
    elif kind == "china":
        body, rim, dark = (0x2F, 0x4A, 0x3A), BONE, (0x1B, 0x2C, 0x22)
        outer = [(70, 44), (442, 44), (442, 300), (256, 486), (70, 300)]
        poly(outer, SOOT)
        inner = [(92, 68), (420, 68), (420, 290), (256, 452), (92, 290)]
        poly(inner, BONE, SOOT, 5)
        face = [(112, 90), (400, 90), (400, 284), (256, 420), (112, 284)]
        poly(face, body, dark, 4)
        circ(256, 230, 76, (0x24, 0x38, 0x2C), SOOT, 5)
        st(256, 212, 56, (0xD9, 0xB4, 0x5E), SOOT)
        # wheat ears / chevron arcs
        line([(170, 290), (214, 252), (256, 238)], (0xB9, 0xA8, 0x7A), 8)
        line([(342, 290), (298, 252), (256, 238)], (0xB9, 0xA8, 0x7A), 8)
        rect(148, 432, 364, 492, BONE, SOOT, 5)
        for bx in (190, 242, 286):
            rect(bx, 450, bx + 30, 474, SOOT)
    else:  # nato
        body, rim, dark = (0x1F, 0x33, 0x57), BONE, (0x11, 0x1E, 0x36)
        outer = [(70, 44), (442, 44), (442, 300), (256, 486), (70, 300)]
        poly(outer, SOOT)
        inner = [(92, 68), (420, 68), (420, 290), (256, 452), (92, 290)]
        poly(inner, BONE, SOOT, 5)
        face = [(112, 90), (400, 90), (400, 284), (256, 420), (112, 284)]
        poly(face, body, dark, 4)
        circ(256, 230, 86, (0x2A, 0x47, 0x74), (0xD9, 0xB4, 0x5E), 6)
        # compass rose
        poly([(256, 150), (272, 214), (256, 230), (240, 214)], BONE, SOOT, 3)
        poly([(256, 310), (240, 246), (256, 230), (272, 246)], BONE, SOOT, 3)
        poly([(176, 230), (240, 214), (256, 230), (240, 246)], BONE, SOOT, 3)
        poly([(336, 230), (272, 246), (256, 230), (272, 214)], BONE, SOOT, 3)
        circ(256, 230, 12, (0xD9, 0xB4, 0x5E), SOOT, 3)
        rect(148, 432, 364, 492, BONE, SOOT, 5)
        for bx in (170, 222, 274, 326):
            rect(bx, 450, bx + 36, 474, SOOT)
            rect(bx + 10, 452, bx + 26, 462, BONE)
    im = im.resize((W, W), Image.LANCZOS)
    save(im, os.path.join(ART, "ui", "emblems", "emblem_%s.png" % kind))


# ---------------------------------------------------------------------------
# 2. Squad card marks, 48 and 32 px, flat amber, hard alpha
# ---------------------------------------------------------------------------

def mask_draw(size, fn):
    """Draw the mark on a 4x mask, threshold alpha, return RGBA at `size`."""
    k = 4
    big = size * k
    im = Image.new("L", (big, big), 0)
    d = ImageDraw.Draw(im)
    fn(d, big, k)
    im = im.resize((size, size), Image.LANCZOS)
    out = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    px = im.load()
    op = out.load()
    for y in range(size):
        for x in range(size):
            if px[x, y] >= 110:
                op[x, y] = (AMBER[0], AMBER[1], AMBER[2], 255)
    return out


def mark_fn(kind, fac=""):
    def fn(d, S, k):
        u = S / 48.0  # design on a 48 grid

        def rect(x0, y0, x1, y1):
            d.rectangle([x0 * u, y0 * u, x1 * u, y1 * u], fill=255)

        def poly(pts):
            d.polygon([(x * u, y * u) for x, y in pts], fill=255)

        def circ(cx, cy, r):
            d.ellipse([(cx - r) * u, (cy - r) * u, (cx + r) * u, (cy + r) * u], fill=255)

        def line(pts, w):
            d.line([(x * u, y * u) for x, y in pts], fill=255, width=max(1, int(round(w * u))), joint="curve")

        if kind in ("rifle",):
            # diagonal rifle with stock, magazine and barrel
            line([(8, 36), (38, 14)], 3.2)
            rect(7, 33, 16, 40)
            rect(17, 26, 22, 35)
            rect(31, 10, 35, 17)
            rect(24, 24, 29, 30)
        elif kind == "assault":
            # rifle over a burst chevron
            line([(7, 31), (35, 12)], 2.8)
            rect(6, 28, 14, 35)
            rect(27, 12, 31, 19)
            poly([(10, 40), (20, 30), (26, 36), (36, 26), (40, 30), (26, 44), (20, 38), (14, 44)])
        elif kind == "heavy":
            # machine gun on a bipod
            line([(6, 22), (38, 22)], 3.6)
            rect(4, 18, 12, 28)
            rect(26, 15, 31, 20)
            line([(30, 26), (40, 40)], 2.4)
            line([(30, 26), (20, 40)], 2.4)
            rect(13, 26, 21, 34)
        elif kind == "recon":
            # binoculars
            poly([(6, 20), (20, 26), (20, 34), (6, 30)])
            poly([(42, 20), (28, 26), (28, 34), (42, 30)])
            rect(20, 27, 28, 33)
        elif kind == "at":
            # launcher tube with rocket flame
            line([(6, 34), (36, 16)], 5.0)
            rect(4, 31, 11, 39)
            poly([(40, 16), (44, 10), (38, 12), (42, 6), (34, 11)])
            rect(18, 20, 24, 30)
        elif kind == "team":
            # contract team: three men under a chevron
            circ(14, 25, 5)
            circ(24, 21, 5)
            circ(34, 25, 5)
            rect(9, 31, 19, 41)
            rect(19, 27, 29, 41)
            rect(29, 31, 39, 41)
            line([(10, 12), (24, 5), (38, 12)], 2.6)
        elif kind == "halberd":
            # halberd axe
            line([(18, 42), (32, 8)], 3.2)
            poly([(30, 10), (42, 16), (40, 28), (28, 22)])
            poly([(24, 12), (16, 16), (22, 22)])
        elif kind == "halberd_assault":
            line([(16, 42), (30, 8)], 3.0)
            poly([(28, 10), (40, 16), (38, 26), (26, 21)])
            poly([(8, 40), (16, 32), (22, 38), (30, 28), (36, 34), (22, 44)])
        # Faction tag in the top-left corner so each nation's mark is its own.
        if fac == "sov":
            d.polygon([(6 * u, 6 * u), (10.5 * u, 11 * u), (4 * u, 11 * u)], fill=255)
        elif fac == "pla":
            rect(4, 5, 7, 8)
            rect(8.5, 5, 11.5, 8)
            rect(13, 5, 16, 8)
        elif fac == "nato":
            circ(7, 7, 2.6)
            circ(13, 7, 2.6)
    return fn


MARK_SPECS = {}
for tok in ("sov", "pla", "nato"):
    for opt in ("rifle", "assault", "heavy", "recon", "at"):
        MARK_SPECS["%s_%s" % (tok, opt)] = opt
MARK_SPECS["halberd_team"] = "team"
MARK_SPECS["halberd_assault"] = "halberd_assault"


def make_marks():
    for key, kind in MARK_SPECS.items():
        fac = key.split("_")[0] if key.startswith(("sov_", "pla_", "nato_")) else ""
        fn = mark_fn(kind, fac)
        for size in (48, 32):
            im = mask_draw(size, fn)
            save(im, os.path.join(ART, "cfsquadmarks_factions", "%s_%d.png" % (key, size)))


# ---------------------------------------------------------------------------
# 3. Unit sprites: palette rework of the library actor sheets
# ---------------------------------------------------------------------------

ACTOR_SRC = {
    "leader": "ins_leader",
    "mg": "ins_lmg_gunner",
    "rifleman": "ins_rifleman",
    "rifleman_2": "ins_rifleman_2",
    "dmr": "ins_rifleman_2",
    "at": "ins_rpg_leader",
}
STANCES = ("stand", "crouch", "prone")
PALETTES = {
    "soviet": {"prefix": "sov", "black": (28, 22, 18), "mid": (104, 84, 52), "white": (174, 150, 96), "midpoint": 96},
    "halberd": {"prefix": "hlb", "black": (22, 22, 24), "mid": (66, 68, 74), "white": (150, 146, 132), "midpoint": 100},
    "china": {"prefix": "pla", "black": (22, 28, 24), "mid": (58, 92, 74), "white": (126, 164, 136), "midpoint": 96},
    "nato": {"prefix": "nato", "black": (18, 20, 18), "mid": (56, 66, 50), "white": (112, 122, 92), "midpoint": 96},
}


def recolor(path, pal):
    im = Image.open(path).convert("RGBA")
    alpha = im.getchannel("A")
    rgb = im.convert("RGB")
    gray = ImageOps.grayscale(rgb)
    mapped = ImageOps.colorize(gray, black=pal["black"], mid=pal["mid"], white=pal["white"], midpoint=pal["midpoint"])
    mapped = mapped.convert("RGBA")
    mapped.putalpha(alpha)
    return mapped


def make_units(manifest):
    by_id = {s.get("id"): s for s in manifest["sheets"] if s.get("category") == "soldier"}
    added = []
    for fac, pal in PALETTES.items():
        prefix = pal["prefix"]
        for role, src in ACTOR_SRC.items():
            out_id = "%s_%s" % (prefix, role)
            for stance in STANCES:
                src_id = "%s:%s" % (src, stance)
                tmpl = by_id.get(src_id)
                if tmpl is None:
                    print("missing template", src_id)
                    continue
                src_path = os.path.join(ART, "sprites", "actors", "insurgent", src, "%s_%s.png" % (src, stance))
                dst_rel = "sprites/actors/%s/%s/%s_%s.png" % (fac, out_id, out_id, stance)
                dst_path = os.path.join(ART, dst_rel)
                if not os.path.exists(src_path):
                    print("missing source", src_path)
                    continue
                im = recolor(src_path, pal)
                if role == "dmr":
                    # Distinct sheet from the rifleman_2 it shares a base with.
                    r, g, b, a = im.split()
                    r = r.point(lambda v: int(v * 0.86))
                    g = g.point(lambda v: int(v * 0.90))
                    b = b.point(lambda v: int(v * 0.82))
                    im = Image.merge("RGBA", (r, g, b, a))
                save(im, dst_path)
                e = json.loads(json.dumps(tmpl))
                e["file"] = dst_rel
                e["id"] = "%s:%s" % (out_id, stance)
                e["label"] = "%s - %s" % (out_id, stance)
                e["actor"] = out_id
                e["faction"] = fac
                e["size_px"] = [im.width, im.height]
                added.append(e)
    return added


# ---------------------------------------------------------------------------
# 4. Vehicle sprites: top-down, 8 directions x 3 states
# ---------------------------------------------------------------------------

VEHICLES = [
    # id, cell, class, label, body, dark, light, accent, wheels/tracks
    ("t72b3", 352, "tank", "T-72B3 main battle tank", (0x5C, 0x63, 0x44), (0x3A, 0x40, 0x2C), (0x84, 0x8C, 0x64), (0x9A, 0x2A, 0x22), "tracks"),
    ("tigr", 238, "mrap", "GAZ Tigr-M MRAP", (0x5E, 0x62, 0x48), (0x3A, 0x3E, 0x2E), (0x86, 0x8A, 0x6A), (0x9A, 0x2A, 0x22), "4x4"),
    ("btr82a", 206, "light", "BTR-82A light armour", (0x56, 0x5E, 0x46), (0x35, 0x3C, 0x2C), (0x7E, 0x88, 0x66), (0x9A, 0x2A, 0x22), "8x8"),
    ("ztz99a", 352, "tank", "ZTZ-99A main battle tank", (0x5A, 0x62, 0x46), (0x38, 0x40, 0x2E), (0x86, 0x90, 0x68), (0xC9, 0xA2, 0x5A), "tracks"),
    ("mengshi", 238, "mrap", "Dongfeng Mengshi MRAP", (0x52, 0x5E, 0x48), (0x32, 0x3B, 0x2E), (0x7C, 0x8E, 0x6C), (0xC9, 0xA2, 0x5A), "4x4"),
    ("zbl08", 206, "light", "ZBL-08 light armour", (0x4E, 0x5C, 0x48), (0x30, 0x39, 0x2D), (0x76, 0x8A, 0x6A), (0xC9, 0xA2, 0x5A), "8x8"),
    ("leopard2a7", 352, "tank", "Leopard 2A7 main battle tank", (0x55, 0x5E, 0x3E), (0x35, 0x3D, 0x27), (0x7E, 0x88, 0x5C), (0x2F, 0x4A, 0x7A), "tracks"),
    ("dingo", 238, "mrap", "ATF Dingo 1 MRAP", (0x5A, 0x5E, 0x42), (0x36, 0x3A, 0x29), (0x82, 0x88, 0x64), (0x2F, 0x4A, 0x7A), "4x4"),
    ("amx10rc", 206, "light", "AMX-10RC light armour", (0x52, 0x5A, 0x42), (0x32, 0x38, 0x29), (0x78, 0x82, 0x60), (0x2F, 0x4A, 0x7A), "6x6"),
]


def draw_vehicle(vid, cell, vclass, body, dark, light, accent, drive, state):
    """Draw one top-down vehicle pointing north in a cell x cell transparent image."""
    W = cell
    im = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    cx = W / 2.0
    cy = W / 2.0
    u = W / 224.0  # design grid is 224

    def rect(x0, y0, x1, y1, fill, outline=SOOT, w=2.0):
        d.rectangle([cx + x0 * u, cy + y0 * u, cx + x1 * u, cy + y1 * u], fill=fill, outline=outline, width=max(1, int(round(w * u))))

    def ell(x0, y0, x1, y1, fill, outline=SOOT, w=2.0):
        d.ellipse([cx + x0 * u, cy + y0 * u, cx + x1 * u, cy + y1 * u], fill=fill, outline=outline, width=max(1, int(round(w * u))))

    def poly(pts, fill, outline=SOOT, w=2.0):
        sp = [(cx + x * u, cy + y * u) for x, y in pts]
        d.polygon(sp, fill=fill)
        if outline:
            d.line(sp + [sp[0]], fill=outline, width=max(1, int(round(w * u))), joint="curve")

    wreck = state == "wreck"
    damaged = state == "damaged"
    if wreck:
        body, dark, light = (0x3A, 0x36, 0x32), (0x22, 0x20, 0x1E), (0x55, 0x4E, 0x46)
    # Ground shadow (SE).
    d.ellipse([cx - 66 * u + 6 * u, cy - 88 * u + 6 * u, cx + 66 * u + 6 * u, cy + 88 * u + 6 * u], fill=(0, 0, 0, 90))
    # Running gear.
    if drive == "tracks":
        for side in (-1, 1):
            x0, x1 = (46 * side - 14, 46 * side + 14) if side > 0 else (46 * side - 14, 46 * side + 14)
            rect(x0, -82, x1, 82, (0x2B, 0x2C, 0x28), SOOT, 2.5)
            for i in range(7):
                yy = -66 + i * 22
                rect(x0 + 3, yy - 6, x1 - 3, yy + 6, (0x44, 0x45, 0x40), SOOT, 1.4)
    else:
        n = {"4x4": 4, "6x6": 6, "8x8": 8}[drive]
        per = n // 2
        for side in (-1, 1):
            for i in range(per):
                yy = -64 + (i + 0.5) * (128.0 / per)
                wx = side * 54
                rect(wx - 10, yy - 13, wx + 10, yy + 13, (0x25, 0x25, 0x23), SOOT, 2.2)
                rect(wx - 5, yy - 8, wx + 5, yy + 8, (0x3C, 0x3D, 0x39), None, 0)
    # Hull.
    if vclass == "mbt":
        poly([(-44, -84), (44, -84), (52, -62), (52, 66), (40, 84), (-40, 84), (-52, 66), (-52, -62)], body, SOOT, 3.0)
        poly([(-36, -76), (36, -76), (42, -58), (-42, -58)], light, None, 0)
        rect(-46, 54, 46, 78, dark, None, 0)
        for i in range(5):
            rect(-38 + i * 16, 58, -30 + i * 16, 74, (0x2C, 0x2E, 0x27), SOOT, 1.2)
        rect(-30, -44, 30, -26, dark, SOOT, 1.6)
    else:
        poly([(-48, -78), (48, -78), (58, -56), (58, 62), (46, 80), (-46, 80), (-58, 62), (-58, -56)], body, SOOT, 3.0)
        poly([(-40, -70), (40, -70), (48, -52), (-48, -52)], light, None, 0)
        # windscreen and roof hatch
        poly([(-30, -36), (30, -36), (24, -18), (-24, -18)], (0x2A, 0x33, 0x36), SOOT, 1.8)
        rect(-14, 6, 14, 30, dark, SOOT, 1.8)
        rect(-44, 52, 44, 70, dark, None, 0)
    # Camo blotches.
    if not wreck:
        for bx, by, r in ((-24, 40, 15), (22, -52, 12), (30, 58, 13), (-30, -10, 10)):
            ell(bx - r, by - r * 0.7, bx + r, by + r * 0.7, dark, None, 0)
    # Faction marking.
    rect(20, 40, 34, 52, accent, SOOT, 1.4)
    # Turret + gun.
    if not wreck:
        if vclass == "tank":
            ell(-34, -30, 34, 38, body, SOOT, 3.0)
            ell(-24, -20, 24, 28, light, None, 0)
            rect(-6, -104, 6, -24, dark, SOOT, 2.4)
            rect(-8, -112, 8, -98, dark, SOOT, 2.0)
            ell(-8, -18, 8, -2, dark, SOOT, 1.6)
            rect(-18, 10, -4, 22, accent, SOOT, 1.2)
        else:
            ell(-22, -18, 22, 26, body, SOOT, 2.6)
            rect(-4, -66, 4, -14, dark, SOOT, 2.0)
            if vclass == "light":
                rect(-5, -80, 5, -62, dark, SOOT, 1.8)
            ell(-10, -8, 10, 10, light, None, 0)
            ell(-5, -3, 5, 7, dark, SOOT, 1.6)
    else:
        # Blown turret ring and burnt hulk.
        ell(-26, -22, 26, 26, (0x1E, 0x1C, 0x1A), SOOT, 2.4)
        ell(-14, -10, 14, 12, (0x2C, 0x28, 0x24), None, 0)
        rect(-4, -50, 4, -16, (0x2A, 0x26, 0x22), SOOT, 1.6)
    if damaged:
        for bx, by, r in ((-30, 20, 12), (26, -40, 10), (10, 60, 9)):
            ell(bx - r, by - r * 0.7, bx + r, by + r * 0.7, (0x2A, 0x26, 0x22), None, 0)
    # Headlights.
    if not wreck:
        rect(-52, -78, -44, -70, (0xE0, 0xD2, 0xA0), SOOT, 1.0)
        rect(44, -78, 52, -70, (0xE0, 0xD2, 0xA0), SOOT, 1.0)
    return im


def make_vehicles(manifest):
    added = []
    for vid, cell, vclass, label, body, dark, light, accent, drive in VEHICLES:
        S = 2
        big_cell = cell * S
        sheet = Image.new("RGBA", (cell * 8, cell * 3), (0, 0, 0, 0))
        for row, state in enumerate(("intact", "damaged", "wreck")):
            base = draw_vehicle(vid, big_cell, vclass, body, dark, light, accent, drive, state)
            for col in range(8):
                rot = base.rotate(-45.0 * col, resample=Image.BICUBIC, center=(big_cell / 2.0, big_cell / 2.0))
                rot = rot.resize((cell, cell), Image.LANCZOS)
                sheet.alpha_composite(rot, (col * cell, row * cell))
        rel = "vehicles/%s/%s.png" % (vid, vid)
        save(sheet, os.path.join(ART, rel))
        e = {
            "file": rel, "category": "vehicle", "id": vid,
            "label": label, "size_px": [sheet.width, sheet.height],
            "cell_px": [cell, cell], "columns": 8, "rows": 3,
            "anchor_px": [cell // 2, cell // 2],
            "states": {"intact": 0, "damaged": 1, "wreck": 2},
            "rotations": 8, "rotation_step_deg": 45.0,
            "frame_order": "col = rotation clockwise from N; row = state index",
            "vehicle": vid,
            "rotation_pivot_px": [cell // 2, cell // 2],
        }
        added.append(e)
    return added


# ---------------------------------------------------------------------------
# 5. Weapon icon sheet for the new weapons, 4x2 cells 112x44
# ---------------------------------------------------------------------------

WEAPON_ICONS = [
    ("g36", "G36 rifle"), ("minimi", "Minimi LMG"), ("nlaw", "NLAW"), ("carl_gustaf", "Carl Gustaf"),
    ("pkt", "PKT vehicle MG"), ("qjc88", "QJZ-89 HMG"), ("fnmag", "FN MAG"), ("none", "spare"),
]


def weapon_cell(kind):
    W, H = 112, 44
    S = 4
    im = Image.new("RGBA", (W * S, H * S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)

    def rect(x0, y0, x1, y1, fill, outline=SOOT, w=1.0):
        d.rectangle([x0 * S, y0 * S, x1 * S, y1 * S], fill=fill, outline=outline, width=max(1, int(round(w * S))))

    def poly(pts, fill, outline=SOOT, w=1.0):
        sp = [(x * S, y * S) for x, y in pts]
        d.polygon(sp, fill=fill)
        if outline:
            d.line(sp + [sp[0]], fill=outline, width=max(1, int(round(w * S))), joint="curve")
    if kind == "none":
        return im.resize((W, H), Image.LANCZOS)
    # ground shadow bar
    d.rectangle([10 * S, 38 * S, 102 * S, 41 * S], fill=(0, 0, 0, 70))
    if kind == "g36":
        rect(14, 20, 58, 28, STEEL)
        rect(54, 21, 96, 25, STEEL_L)
        rect(90, 20, 100, 23, STEEL_D)
        rect(24, 27, 34, 35, STEEL_D)
        rect(6, 21, 16, 29, STEEL)
        rect(40, 16, 56, 20, STEEL_D)  # carry handle / rail
        rect(68, 27, 76, 34, STEEL_D)
    elif kind == "minimi":
        rect(8, 21, 52, 29, STEEL)
        rect(48, 20, 104, 26, STEEL_L)
        rect(96, 21, 106, 24, STEEL_D)
        rect(52, 27, 66, 36, STEEL_D)  # box magazine
        rect(22, 28, 30, 36, STEEL_D)
        poly([(74, 30), (82, 30), (78, 38)], STEEL_D)
        rect(2, 19, 12, 30, STEEL)
    elif kind == "nlaw":
        poly([(8, 26), (100, 16), (104, 24), (12, 34)], (0x6A, 0x6E, 0x52), SOOT, 1.2)
        rect(28, 22, 46, 30, (0x4A, 0x52, 0x3C), SOOT, 1.0)
        rect(78, 14, 92, 20, (0x4A, 0x52, 0x3C), SOOT, 1.0)
        rect(102, 16, 108, 24, AMBER, SOOT, 1.0)
    elif kind == "carl_gustaf":
        rect(10, 20, 88, 27, (0x5A, 0x62, 0x48))
        rect(84, 21, 102, 25, (0x3A, 0x40, 0x30))
        rect(92, 25, 102, 35, STEEL_D)
        rect(22, 27, 30, 35, STEEL_D)
        rect(12, 16, 24, 20, (0x4A, 0x52, 0x3C))
    elif kind == "pkt":
        rect(14, 20, 84, 28, STEEL)
        rect(80, 21, 106, 25, STEEL_L)
        rect(30, 12, 62, 19, STEEL_D)
        rect(22, 28, 34, 36, STEEL_D)
        rect(6, 18, 16, 30, STEEL_D)
    elif kind == "qjc88":
        rect(10, 18, 76, 28, (0x4A, 0x52, 0x3C))
        rect(72, 20, 108, 25, STEEL_L)
        rect(26, 10, 66, 17, STEEL_D)
        rect(20, 28, 34, 36, STEEL_D)
        rect(2, 15, 14, 30, STEEL_D)
        rect(84, 12, 96, 18, AMBER, SOOT, 0.8)
    elif kind == "fnmag":
        rect(12, 20, 84, 28, STEEL)
        rect(80, 20, 104, 25, STEEL_L)
        rect(48, 18, 72, 25, STEEL_D)
        rect(22, 28, 32, 36, STEEL_D)
        rect(4, 18, 16, 30, (0x4A, 0x3E, 0x2C))
        poly([(62, 30), (70, 30), (66, 38)], STEEL_D)
    return im.resize((W, H), Image.LANCZOS)


def make_weapon_icons(manifest):
    cell_w, cell_h = 112, 44
    sheet = Image.new("RGBA", (cell_w * 4, cell_h * 2), (0, 0, 0, 0))
    for i, (kind, _lab) in enumerate(WEAPON_ICONS):
        sheet.alpha_composite(weapon_cell(kind), ((i % 4) * cell_w, (i // 4) * cell_h))
    rel = "ui/icons/weapon_icons_factions.png"
    save(sheet, os.path.join(ART, rel))
    e = {
        "file": rel, "category": "ui_icon_sheet", "id": "weapon_icons_factions",
        "label": "Modern faction weapon icons (7): G36, Minimi, NLAW, Carl Gustaf, PKT, QJZ-89, FN MAG (4x2)",
        "size_px": [sheet.width, sheet.height], "cell_px": [cell_w, cell_h],
        "columns": 4, "rows": 2, "anchor_px": [56, 22],
        "keys": [k for k, _l in WEAPON_ICONS],
    }
    return e


# ---------------------------------------------------------------------------
# Manifest updates
# ---------------------------------------------------------------------------

def update_manifests(unit_entries, vehicle_entries, weapon_entry):
    with open(MANIFEST) as f:
        m = json.load(f)
    own_ids = set()
    for e in unit_entries + vehicle_entries + [weapon_entry]:
        own_ids.add(e["id"])
    m["sheets"] = [s for s in m["sheets"] if s.get("id") not in own_ids]
    m["sheets"].extend(unit_entries)
    m["sheets"].extend(vehicle_entries)
    m["sheets"].append(weapon_entry)
    # Keep the summary counts in step with the sheet list.
    counts = {}
    for s in m["sheets"]:
        c = String_cat = s.get("category", "")
        counts[c] = counts.get(c, 0) + 1
    m["summary"]["sheet_entries"] = len(m["sheets"])
    m["summary"]["by_category"] = counts
    with open(MANIFEST, "w") as f:
        json.dump(m, f, indent=2)
        f.write("\n")
    print("manifest sheets:", len(m["sheets"]))

    with open(GAME_MANIFEST) as f:
        g = json.load(f)
    roster = g.setdefault("actor_roster", {})
    for fac, pal in PALETTES.items():
        p = pal["prefix"]
        roster[fac] = {
            "leader": p + "_leader", "mg": p + "_mg", "dmr": p + "_dmr",
            "medic": p + "_rifleman", "rifleman": p + "_rifleman", "rifleman2": p + "_rifleman_2",
            "atgm": p + "_at", "recoilless": p + "_at", "rpg": p + "_at",
        }
    wi = g.setdefault("weapon_icons", {})
    for wid, ikey in (("g36", "g36"), ("minimi", "minimi"), ("nlaw", "nlaw"),
                      ("carl_gustaf", "carl_gustaf"), ("pkt", "pkt"), ("qjc88", "qjc88"),
                      ("fnmag", "fnmag")):
        wi[wid] = ["weapon_icons_factions", ikey]
    with open(GAME_MANIFEST, "w") as f:
        json.dump(g, f, indent=2)
        f.write("\n")
    print("game_manifest updated")


def main():
    for kind in ("soviet", "halberd", "china", "nato"):
        emblem(kind)
    make_marks()
    with open(MANIFEST) as f:
        m = json.load(f)
    units = make_units(m)
    vehicles = make_vehicles(m)
    weapon = make_weapon_icons(m)
    update_manifests(units, vehicles, weapon)
    print("done: %d unit sheets, %d vehicle sheets, %d marks sets" % (len(units), len(vehicles), len(MARK_SPECS)))


if __name__ == "__main__":
    main()
