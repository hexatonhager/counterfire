#!/usr/bin/env python3
"""Generate the Phase 2 top-down interior and cleared-ground art in the Counterfire palette.

Run with: PYTHONPATH=/tmp/cf_pylibs python3 tools/gen_phase2_art.py
Outputs (runtime files; no previews):
  art/generated/interior_kit.png     4x2 cells of 96x96, anchor (48,48)
  art/generated/ground_cleared.png   472x316 scorched slab overlay
The style follows STYLE.md: NW key light, soft SE shadow, warm dusty palette, grain.
"""
import math
import random
import os
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "art", "generated")
S = 3  # supersample

PAL = {
    "shadow": (22, 20, 17),
    "wood": (128, 92, 58),
    "wood_light": (168, 128, 84),
    "wood_dark": (82, 56, 34),
    "stucco": (190, 172, 140),
    "cream": (214, 198, 164),
    "olive": (104, 108, 86),
    "olive_dark": (66, 70, 56),
    "rust": (150, 78, 56),
    "red": (132, 58, 48),
    "amber": (196, 150, 86),
    "steel": (126, 134, 128),
    "steel_dark": (78, 86, 84),
    "blue": (86, 108, 112),
    "glass": (120, 152, 160),
    "ash": (42, 39, 35),
    "char": (28, 26, 24),
}


def rgba(*args):
    if len(args) == 1:
        return (args[0][0], args[0][1], args[0][2], 255)
    if len(args) == 2 and isinstance(args[0], tuple):
        return (args[0][0], args[0][1], args[0][2], args[1])
    if len(args) == 3:
        return (args[0], args[1], args[2], 255)
    return (args[0], args[1], args[2], args[3])


def grain(img, strength=10, seed=7):
    rnd = random.Random(seed)
    px = img.load()
    w, h = img.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            n = rnd.randint(-strength, strength)
            px[x, y] = (max(0, min(255, r + n)), max(0, min(255, g + n)), max(0, min(255, b + n)), a)
    return img


def soft_shadow(canvas, cx, cy, w, h, alpha=90, blur=6):
    sh = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(sh)
    d.rounded_rectangle([(cx - w / 2 + 4) * S, (cy - h / 2 + 5) * S, (cx + w / 2 + 4) * S, (cy + h / 2 + 5) * S], radius=6 * S, fill=(*PAL["shadow"], alpha))
    sh = sh.filter(ImageFilter.GaussianBlur(blur * S / 2))
    canvas.alpha_composite(sh)


def rrect(d, cx, cy, w, h, rad, fill, outline=None, width=1):
    d.rounded_rectangle([(cx - w / 2) * S, (cy - h / 2) * S, (cx + w / 2) * S, (cy + h / 2) * S], radius=rad * S, fill=fill, outline=outline, width=max(1, int(width * S)))


def line(d, x0, y0, x1, y1, fill, width=1):
    d.line([x0 * S, y0 * S, x1 * S, y1 * S], fill=fill, width=max(1, int(width * S)))


def ellipse(d, cx, cy, rx, ry, fill, outline=None, width=1):
    d.ellipse([(cx - rx) * S, (cy - ry) * S, (cx + rx) * S, (cy + ry) * S], fill=fill, outline=outline, width=max(1, int(width * S)))


def poly(d, pts, fill, outline=None, width=1):
    d.polygon([(x * S, y * S) for x, y in pts], fill=fill)
    if outline:
        d.line([(x * S, y * S) for x, y in pts] + [(pts[0][0] * S, pts[0][1] * S)], fill=outline, width=max(1, int(width * S)))


def cell_image():
    im = Image.new("RGBA", (96 * S, 96 * S), (0, 0, 0, 0))
    return im


def draw_table(im):
    d = ImageDraw.Draw(im)
    soft_shadow(im, 48, 48, 56, 38, 105)
    d = ImageDraw.Draw(im)
    rrect(d, 48, 47, 56, 36, 5, rgba(PAL["wood_dark"]))
    rrect(d, 48, 45, 56, 34, 5, rgba(PAL["wood"]))
    rrect(d, 48, 43.5, 52, 29, 3, rgba(PAL["wood_light"]), rgba(PAL["wood_dark"], 150), 0.8)
    for i in range(4):
        line(d, 26 + i * 12, 31, 26 + i * 12, 57, rgba(PAL["wood_dark"], 80), 1.2)
    # Plates and cups
    ellipse(d, 35, 42, 6.5, 6.5, rgba(PAL["cream"]), rgba(PAL["wood_dark"], 160), 1)
    ellipse(d, 35, 42, 3.4, 3.4, rgba(PAL["amber"], 190))
    ellipse(d, 59, 45, 5.5, 5.5, rgba(PAL["cream"]), rgba(PAL["wood_dark"], 160), 1)
    ellipse(d, 47, 39, 2.6, 2.6, rgba(PAL["blue"]), rgba(PAL["char"], 120), 0.8)
    line(d, 26, 32, 68, 32, rgba(255, 240, 210, 65), 1.1)
    return im


def draw_shelf(im):
    soft_shadow(im, 48, 48, 68, 28, 100)
    d = ImageDraw.Draw(im)
    rrect(d, 48, 47, 68, 25, 3, rgba(PAL["wood_dark"]))
    rrect(d, 48, 45, 68, 23, 3, rgba(PAL["wood"]))
    rrect(d, 48, 41, 64, 13, 1.5, rgba(PAL["wood_dark"]), rgba(40, 28, 18, 190), 1)
    for i in range(4):
        x = 23 + i * 16.5
        rrect(d, x + 6, 41, 12, 10, 1, rgba(PAL["wood_light"]) if i % 2 == 0 else rgba(PAL["olive"]))
        line(d, x + 2, 36.5, x + 11, 36.5, rgba(40, 28, 18, 150), 1)
        if i in (1, 3):
            ellipse(d, x + 6, 41, 3.2, 3.2, rgba(PAL["rust"]))
    line(d, 16, 34.5, 80, 34.5, rgba(255, 235, 200, 90), 1)
    return im


def draw_counter(im):
    soft_shadow(im, 48, 49, 62, 34, 100)
    d = ImageDraw.Draw(im)
    rrect(d, 48, 47, 62, 31, 2, rgba(PAL["steel_dark"]))
    rrect(d, 48, 44, 62, 27, 2, rgba(PAL["stucco"]))
    rrect(d, 48, 43, 58, 23, 1.5, rgba(PAL["cream"]), rgba(PAL["steel_dark"], 150), 0.8)
    # sink (left)
    rrect(d, 29, 43, 20, 15, 2, rgba(PAL["steel"]))
    rrect(d, 29, 43, 16, 11, 2, rgba(PAL["steel_dark"]))
    line(d, 29, 37, 29, 34, rgba(PAL["steel"]), 2)
    line(d, 29, 34, 34, 34, rgba(PAL["steel"]), 2)
    # stove (right)
    rrect(d, 64, 43, 22, 18, 1.5, rgba(PAL["steel_dark"]))
    for ox, oy in [(-5, -4), (5, -4), (-5, 4), (5, 4)]:
        ellipse(d, 64 + ox, 43 + oy, 3.6, 3.6, rgba(PAL["char"]), rgba(PAL["steel"], 180), 0.8)
    ellipse(d, 67, 47, 1.4, 1.4, rgba(PAL["rust"]))
    line(d, 20, 32, 77, 32, rgba(255, 242, 214, 110), 1.1)
    return im


def draw_bed(im):
    soft_shadow(im, 48, 48, 44, 68, 100)
    d = ImageDraw.Draw(im)
    rrect(d, 48, 48, 44, 68, 4, rgba(PAL["wood_dark"]))
    rrect(d, 48, 46, 40, 64, 3, rgba(PAL["wood"]))
    rrect(d, 48, 47, 35, 59, 3, rgba(PAL["cream"]))
    # blanket
    rrect(d, 48, 55, 35, 42, 2, rgba(PAL["olive"]))
    rrect(d, 48, 50, 35, 9, 1, rgba(PAL["olive_dark"], 190))
    line(d, 36, 56, 61, 56, rgba(255, 244, 212, 80), 1.2)
    for i in range(3):
        line(d, 33 + i * 11, 61, 33 + i * 11, 73, rgba(PAL["olive_dark"], 80), 1)
    # pillows
    rrect(d, 39, 23, 15, 10, 3, rgba(PAL["stucco"]), rgba(PAL["wood_dark"], 150), 0.8)
    rrect(d, 56, 23, 15, 10, 3, rgba(PAL["stucco"]), rgba(PAL["wood_dark"], 150), 0.8)
    line(d, 33, 18, 64, 18, rgba(255, 244, 214, 100), 1)
    return im


def draw_sofa(im):
    soft_shadow(im, 48, 49, 66, 34, 105)
    d = ImageDraw.Draw(im)
    rrect(d, 48, 47, 66, 33, 5, rgba(PAL["red"]))
    rrect(d, 48, 39, 64, 14, 4, rgba(156, 74, 58))
    rrect(d, 48, 54, 55, 20, 3, rgba(PAL["rust"]))
    rrect(d, 48, 54, 50, 16, 2, rgba(170, 94, 70), rgba(PAL["char"], 90), 1)
    line(d, 35, 47, 35, 62, rgba(70, 26, 22, 180), 1.4)
    line(d, 61, 47, 61, 62, rgba(70, 26, 22, 180), 1.4)
    rrect(d, 18, 48, 8, 28, 3, rgba(PAL["red"]), rgba(PAL["char"], 100), 0.7)
    rrect(d, 78, 48, 8, 28, 3, rgba(PAL["red"]), rgba(PAL["char"], 100), 0.7)
    line(d, 22, 37, 74, 37, rgba(255, 220, 190, 80), 1.1)
    return im


def draw_rug(im):
    d = ImageDraw.Draw(im)
    rrect(d, 48, 49, 62, 42, 2, rgba(PAL["shadow"], 80))
    rrect(d, 48, 47, 62, 42, 2, rgba(PAL["red"]))
    rrect(d, 48, 47, 55, 35, 1, rgba(PAL["red"]), rgba(PAL["amber"]), 2.2)
    rrect(d, 48, 47, 43, 23, 1, rgba(112, 48, 40), rgba(PAL["amber"], 200), 1.2)
    poly(d, [(48, 38), (58, 47), (48, 56), (38, 47)], rgba(PAL["amber"], 220))
    poly(d, [(48, 42), (53, 47), (48, 52), (43, 47)], rgba(PAL["red"]))
    for x in range(24, 73, 8):
        line(d, x, 66, x + 2, 71, rgba(PAL["cream"], 170), 1.2)
        line(d, x, 28, x + 2, 23, rgba(PAL["cream"], 170), 1.2)
    line(d, 21, 35, 75, 35, rgba(255, 235, 190, 70), 1)
    return im


def draw_crates(im):
    soft_shadow(im, 48, 49, 50, 46, 105)
    d = ImageDraw.Draw(im)
    for bx, by, sz, tone in [(36, 36, 28, PAL["wood"]), (61, 38, 24, PAL["wood_dark"]), (39, 62, 27, PAL["wood_light"])]:
        rrect(d, bx, by, sz, sz, 2, rgba(PAL["wood_dark"]))
        rrect(d, bx, by - 1.5, sz - 3, sz - 3, 1, rgba(tone))
        line(d, bx - sz * 0.32, by - sz * 0.37, bx + sz * 0.32, by + sz * 0.17, rgba(PAL["wood_dark"], 200), 2)
        line(d, bx + sz * 0.32, by - sz * 0.37, bx - sz * 0.32, by + sz * 0.17, rgba(PAL["wood_dark"], 200), 2)
        rrect(d, bx, by - 3, sz - 4, 2, 0.5, rgba(255, 235, 200, 70))
    # sack on the right
    ellipse(d, 68, 63, 10, 7, rgba(PAL["stucco"]), rgba(PAL["wood_dark"], 180), 1)
    ellipse(d, 66, 61, 4, 2.4, rgba(255, 244, 214, 80))
    return im


def draw_cabinet(im):
    soft_shadow(im, 48, 49, 52, 34, 100)
    d = ImageDraw.Draw(im)
    rrect(d, 48, 47, 52, 30, 2, rgba(PAL["steel_dark"]))
    rrect(d, 48, 44, 52, 26, 2, rgba(PAL["blue"]))
    rrect(d, 48, 43, 47, 20, 1.5, rgba(102, 124, 126), rgba(PAL["char"], 140), 0.9)
    line(d, 48, 34, 48, 52, rgba(PAL["char"], 180), 1.5)
    ellipse(d, 42, 43, 1.6, 1.6, rgba(PAL["cream"]))
    ellipse(d, 54, 43, 1.6, 1.6, rgba(PAL["cream"]))
    line(d, 24, 32, 72, 32, rgba(230, 244, 240, 80), 1.1)
    rrect(d, 67, 52, 10, 4, 1, rgba(PAL["rust"]))
    return im


def make_interior_kit():
    names = ["table_wood", "shelf_wood", "kitchen_counter", "bed", "sofa", "rug", "crate_stack", "cabinet_metal"]
    funcs = [draw_table, draw_shelf, draw_counter, draw_bed, draw_sofa, draw_rug, draw_crates, draw_cabinet]
    sheet = Image.new("RGBA", (96 * 4 * S, 96 * 2 * S), (0, 0, 0, 0))
    for i, fn in enumerate(funcs):
        im = cell_image()
        fn(im)
        im = grain(im, 7, 11 + i)
        col = i % 4
        row = i // 4
        sheet.alpha_composite(im, (col * 96 * S, row * 96 * S))
    sheet = sheet.resize((96 * 4, 96 * 2), Image.LANCZOS)
    os.makedirs(OUT, exist_ok=True)
    sheet.save(os.path.join(OUT, "interior_kit.png"))
    print("interior_kit.png", sheet.size, names)


def make_ground_cleared():
    W, H = 472, 316
    im = Image.new("RGBA", (W * S, H * S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    rnd = random.Random(4127)
    # Rough jagged slab footprint, slightly inset from the footprint edge.
    pts = []
    margin = 8
    n = 28
    for i in range(n):
        t = i / n
        if t < 0.25:
            x = margin + (W - 2 * margin) * (t / 0.25)
            y = margin + rnd.uniform(-4, 5)
        elif t < 0.5:
            x = W - margin + rnd.uniform(-5, 4)
            y = margin + (H - 2 * margin) * ((t - 0.25) / 0.25)
        elif t < 0.75:
            x = W - margin - (W - 2 * margin) * ((t - 0.5) / 0.25)
            y = H - margin + rnd.uniform(-5, 4)
        else:
            x = margin + rnd.uniform(-4, 5)
            y = H - margin - (H - 2 * margin) * ((t - 0.75) / 0.25)
        pts.append((x, y))
    poly(d, [(x + 6, y + 7) for x, y in pts], (16, 14, 13, 120))
    poly(d, pts, rgba((74, 64, 54)), rgba((30, 26, 23)), 2.4)
    # Inner broken slabs in slightly varied concrete tones.
    d.rounded_rectangle([30 * S, 26 * S, (W * 0.52) * S, (H * 0.5) * S], radius=8 * S, fill=rgba((88, 76, 64), 235))
    d.rounded_rectangle([(W * 0.54) * S, 32 * S, (W - 34) * S, (H * 0.46) * S], radius=10 * S, fill=rgba((74, 64, 55), 235))
    d.rounded_rectangle([40 * S, (H * 0.54) * S, (W * 0.48) * S, (H - 30) * S], radius=9 * S, fill=rgba((68, 58, 49), 235))
    d.rounded_rectangle([(W * 0.52) * S, (H * 0.5) * S, (W - 28) * S, (H - 26) * S], radius=10 * S, fill=rgba((80, 68, 56), 230))
    # Burnt tile patch centre.
    ellipse(d, W / 2, H / 2 + 8, 128, 88, rgba((46, 42, 38), 190))
    ellipse(d, W / 2 - 10, H / 2 + 4, 90, 62, rgba((30, 28, 26), 200))
    ellipse(d, W / 2 - 26, H / 2 - 8, 46, 32, rgba((22, 21, 20), 160))
    # Scorched cracks radiating outward.
    for i in range(18):
        ang = rnd.uniform(0, math.tau)
        r0 = rnd.uniform(20, 70)
        r1 = rnd.uniform(110, 220)
        x0 = W / 2 + math.cos(ang) * r0
        y0 = H / 2 + 8 + math.sin(ang) * r0 * 0.66
        x1 = W / 2 + math.cos(ang + rnd.uniform(-0.2, 0.2)) * r1
        y1 = H / 2 + 8 + math.sin(ang + rnd.uniform(-0.2, 0.2)) * r1 * 0.62
        line(d, x0, y0, x1, y1, rgba((18, 16, 15), 170), rnd.uniform(1.2, 2.8))
    # Wall stubs at the edges (broken low masonry).
    stubs = [(30, 14, 118, 15), (336, 14, 118, 15), (22, 92, 14, 80), (436, 206, 14, 86), (60, H - 24, 96, 15), (300, H - 22, 128, 14)]
    for sx, sy, sw, sh in stubs:
        d.rounded_rectangle([sx * S, sy * S, (sx + sw) * S, (sy + sh) * S], radius=2 * S, fill=rgba((166, 148, 120)), outline=rgba((58, 46, 36)), width=2 * S)
        for k in range(max(1, int(sw / 24))):
            line(d, sx + 8 + k * 24, sy + 1, sx + 12 + k * 24, sy + sh - 1, rgba((92, 76, 58), 150), 1.0)
        # Chipped end
        poly(d, [(sx + sw, sy), (sx + sw + 9, sy + 4), (sx + sw + 2, sy + sh * 0.6), (sx + sw, sy + sh)], rgba((146, 130, 106)))
    # Rubble heaps.
    for hx, hy, hr in [(112, 86, 34), (356, 96, 30), (130, 224, 38), (334, 224, 34), (238, 158, 42), (76, 160, 24), (402, 170, 24)]:
        ellipse(d, hx + 3, hy + 4, hr * 0.95, hr * 0.78, rgba((16, 14, 13), 130))
        ellipse(d, hx, hy, hr, hr * 0.8, rgba((92, 82, 70), 190))
        for k in range(12):
            a = rnd.uniform(0, math.tau)
            rr = rnd.uniform(0.1, 0.85)
            px_ = hx + math.cos(a) * hr * rr
            py_ = hy + math.sin(a) * hr * 0.8 * rr
            sz = rnd.uniform(4, 10)
            col = (168 + rnd.randint(-20, 16), 150 + rnd.randint(-18, 14), 124 + rnd.randint(-16, 12))
            poly(d, [(px_ - sz, py_ + sz * 0.3), (px_ - sz * 0.2, py_ - sz * 0.7), (px_ + sz, py_ - sz * 0.1), (px_ + sz * 0.4, py_ + sz * 0.8)], rgba(col), rgba((34, 28, 24), 190), 0.9)
    # Charred beams and rebar.
    for (x0, y0, x1, y1) in [(150, 70, 262, 148), (296, 88, 214, 190), (108, 218, 242, 176), (332, 232, 396, 160)]:
        line(d, x0 + 2, y0 + 3, x1 + 2, y1 + 3, rgba((10, 9, 8), 150), 7)
        line(d, x0, y0, x1, y1, rgba((52, 36, 24)), 6)
        line(d, x0, y0 - 1, x1, y1 - 1, rgba((96, 68, 42), 200), 2)
        line(d, x0 + 4, y0 + 8, x1 + 4, y1 + 8, rgba((24, 18, 13), 180), 1.4)
    for i in range(10):
        rx = rnd.uniform(110, 370)
        ry = rnd.uniform(70, 250)
        line(d, rx, ry, rx + rnd.uniform(-26, 26), ry + rnd.uniform(-22, 22), rgba((40, 32, 26), 220), 2.0)
        line(d, rx + 1, ry - 1, rx + rnd.uniform(-18, 18), ry + rnd.uniform(-16, 16), rgba((138, 106, 80), 130), 0.8)
    # Ash speckle and small embers.
    for i in range(520):
        x = rnd.uniform(18, W - 18)
        y = rnd.uniform(18, H - 18)
        a = rnd.randint(30, 130)
        col = (26 + rnd.randint(-8, 12), 24 + rnd.randint(-8, 10), 22 + rnd.randint(-8, 10))
        ellipse(d, x, y, rnd.uniform(0.7, 2.4), rnd.uniform(0.6, 1.8), rgba(col, a))
    for i in range(26):
        x = rnd.uniform(120, 352)
        y = rnd.uniform(88, 236)
        ellipse(d, x, y, rnd.uniform(1.0, 2.2), rnd.uniform(1.0, 2.0), rgba((226, 128, 52), rnd.randint(90, 190)))
    im = grain(im, 9, 99)
    im = im.resize((W, H), Image.LANCZOS)
    im.save(os.path.join(OUT, "ground_cleared.png"))
    print("ground_cleared.png", im.size)


if __name__ == "__main__":
    make_interior_kit()
    make_ground_cleared()
