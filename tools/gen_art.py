#!/usr/bin/env python3
"""Generate original placeholder ground and overlay art for Counterfire.
Pure Python (no PIL/numpy). Run from the project root: python3 tools/gen_art.py
Outputs: art/generated/ground_base.png, vignette.png, grain.png
The generated files are referenced by art/manifest.json and can be replaced by hand-painted versions.
"""
import math
import os
import random
import struct
import zlib

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
OUT = os.path.join(ROOT, "art", "generated")
OVERSCAN = 64
GW, GH = 1280 + OVERSCAN * 2, 720 + OVERSCAN * 2


def write_png(path, w, h, pixels, channels):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    stride = w * channels
    raw = bytearray()
    for y in range(h):
        raw.append(0)
        raw.extend(pixels[y * stride:(y + 1) * stride])

    def chunk(tag, data):
        c = struct.pack(">I", len(data)) + tag + data
        return c + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    png = bytearray(b"\x89PNG\r\n\x1a\n")
    png += chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2 if channels == 3 else 6, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(bytes(raw), 6))
    png += chunk(b"IEND", b"")
    with open(path, "wb") as f:
        f.write(png)
    print("wrote", os.path.relpath(path, ROOT), w, "x", h)


def clamp(v, lo=0.0, hi=255.0):
    return lo if v < lo else (hi if v > hi else v)


def make_ground():
    w, h = GW, GH
    buf = bytearray(w * h * 3)
    rng = random.Random(4107)
    # Large tonal fields (world coordinates, in image space everything is shifted by OVERSCAN).
    ox, oy = OVERSCAN, OVERSCAN
    for iy in range(h):
        wy = iy - oy
        for ix in range(w):
            wx = ix - ox
            # Organic sand/soil mottling (cheap trig noise, no dependencies).
            m = (math.sin(wx * 0.023 + math.sin(wy * 0.017) * 2.0)
                 + math.sin(wy * 0.031 + math.sin(wx * 0.011) * 1.6) * 0.75
                 + math.sin((wx + wy) * 0.061) * 0.35
                 + math.sin((wx * 0.7 - wy) * 0.13) * 0.16)
            g = rng.uniform(-5.0, 5.0)
            r, gr, b = 100.0 + m * 7.0, 92.0 + m * 6.5, 76.0 + m * 5.5
            # Darker damp earth in the south-east and far corners, paler dust in the north-west.
            if wy > 470 and wx > 700:
                r, gr, b = r * 0.93, gr * 0.92, b * 0.90
            if wy < 300 and wx < 380:
                r, gr, b = r * 1.06, gr * 1.04, b * 1.0
            # Bakery lot paving.
            if 428 <= wx < 746 and 88 <= wy < 292:
                r, gr, b = 108.0 + m * 3.5, 100.0 + m * 3.5, 86.0 + m * 3.0
                if (wx - 428) % 64 < 2 or (wy - 88) % 52 < 2:
                    r, gr, b = r * 0.78, gr * 0.78, b * 0.78
            # West staging yard tiles.
            elif 20 <= wx < 392 and 476 <= wy < 692:
                r, gr, b = 88.0 + m * 3.0, 85.0 + m * 3.0, 73.0 + m * 3.0
                if (wx - 20) % 62 < 2 or (wy - 476) % 52 < 2:
                    r, gr, b = r * 0.76, gr * 0.76, b * 0.76
            # East market paving.
            elif 818 <= wx < 1068 and 430 <= wy < 660:
                r, gr, b = 94.0 + m * 3.5, 89.0 + m * 3.5, 79.0 + m * 3.0
                if (wx - 818) % 50 < 2 or (wy - 430) % 46 < 2:
                    r, gr, b = r * 0.8, gr * 0.8, b * 0.8
            # Sidewalks.
            if 292 <= wy < 310 or 438 <= wy < 456:
                r, gr, b = 104.0 + m * 3.0, 98.0 + m * 3.0, 88.0 + m * 2.8
                if wx % 64 < 2:
                    r, gr, b = r * 0.72, gr * 0.72, b * 0.72
                if wy in (292, 309, 438, 455):
                    r, gr, b = r * 0.62, gr * 0.62, b * 0.62
            # Road (asphalt) band.
            if 310 <= wy < 438:
                base = 55.0 + m * 4.5 + g * 0.6
                # Tyre lanes slightly darker and polished.
                if 338 <= wy <= 356 or 392 <= wy <= 410:
                    base -= 3.5
                r, gr, b = base + 1.0, base + 2.0, base + 5.0
                # Worn centre dashes.
                if 370 <= wy < 378:
                    dash = (wx + 390) % 66
                    if dash < 36:
                        wear = 0.55 + 0.35 * math.sin(wx * 0.21 + wy)
                        r = r + (154 - r) * wear * 0.62
                        gr = gr + (132 - gr) * wear * 0.62
                        b = b + (78 - b) * wear * 0.62
                # Crosswalk near the bakery corner.
                if 416 <= wx < 462:
                    k = int((wy - 318) // 16)
                    if 0 <= k < 7 and (wy - 318) % 16 < 9:
                        wear = 0.5 + 0.25 * math.sin(wx * 0.33 + k * 1.7)
                        r = r + (182 - r) * wear * 0.6
                        gr = gr + (174 - gr) * wear * 0.6
                        b = b + (150 - b) * wear * 0.6
                # Worn edge lines.
                if wy in (316, 317, 431, 432):
                    r = r + (160 - r) * 0.38
                    gr = gr + (148 - gr) * 0.38
                    b = b + (104 - b) * 0.38
                # Fine asphalt aggregate speckle.
                if rng.random() < 0.12:
                    base2 = rng.uniform(-9.0, 10.0)
                    r += base2
                    gr += base2
                    b += base2
            buf[(iy * w + ix) * 3] = int(clamp(r, 12, 238))
            buf[(iy * w + ix) * 3 + 1] = int(clamp(gr, 12, 238))
            buf[(iy * w + ix) * 3 + 2] = int(clamp(b, 12, 238))

    def blend(ix, iy, r, g, b, a):
        if ix < 0 or iy < 0 or ix >= w or iy >= h:
            return
        k = (iy * w + ix) * 3
        buf[k] = int(clamp(buf[k] + (r - buf[k]) * a))
        buf[k + 1] = int(clamp(buf[k + 1] + (g - buf[k + 1]) * a))
        buf[k + 2] = int(clamp(buf[k + 2] + (b - buf[k + 2]) * a))

    def wx(ix):
        return ix - ox

    def wy(iy):
        return iy - oy

    def blob(cx, cy, rx, ry, col, alpha):
        cx_i, cy_i = cx + ox, cy + oy
        for iy in range(max(0, int(cy_i - ry)), min(h, int(cy_i + ry) + 1)):
            for ix in range(max(0, int(cx_i - rx)), min(w, int(cx_i + rx) + 1)):
                dx = (ix - cx_i) / max(rx, 0.01)
                dy = (iy - cy_i) / max(ry, 0.01)
                d = dx * dx + dy * dy
                if d < 1.0:
                    blend(ix, iy, col[0], col[1], col[2], alpha * (1.0 - d) ** 0.7)

    def line(x0, y0, x1, y1, col, alpha, width=1.0):
        steps = int(max(abs(x1 - x0), abs(y1 - y0)) * 1.5) + 2
        for s in range(steps + 1):
            t = s / steps
            px = x0 + (x1 - x0) * t
            py = y0 + (y1 - y0) * t
            rad = max(1, int(width))
            for oy_ in range(-rad, rad + 1):
                for ox_ in range(-rad, rad + 1):
                    if ox_ * ox_ + oy_ * oy_ <= width * width:
                        blend(int(px + ox_) + ox, int(py + oy_) + oy, col[0], col[1], col[2], alpha * (1.0 - 0.25 * math.hypot(ox_, oy_) / max(width, 0.5)))

    # ---- Ground wear: stains, tar patches, sand drifts, cracks, debris ----
    # Damp / oil stains on the road.
    for _ in range(26):
        cx = rng.uniform(-20, 1300)
        cy = rng.uniform(300, 452)
        rx = rng.uniform(14, 52)
        ry = rng.uniform(7, 22)
        col = (24, 25, 27) if rng.random() < 0.7 else (68, 62, 50)
        blob(cx, cy, rx, ry, col, rng.uniform(0.12, 0.30))
    # Tar repair strips on asphalt.
    for _ in range(7):
        x0 = rng.uniform(40, 1200)
        y0 = rng.uniform(320, 425)
        x1 = x0 + rng.uniform(30, 120)
        y1 = y0 + rng.uniform(-10, 10)
        line(x0, y0, x1, y1, (30, 31, 34), 0.38, 2.2)
    # Potholes and broken patches.
    for (px, py, pr) in [(934, 408, 12), (602, 333, 8), (300, 352, 9), (1130, 372, 11), (742, 422, 7)]:
        blob(px, py, pr * 1.5, pr, (20, 20, 22), 0.62)
        blob(px - 1, py - 1, pr * 0.8, pr * 0.55, (58, 56, 52), 0.55)
        blob(px + 2, py + 2, pr * 0.45, pr * 0.35, (12, 12, 13), 0.65)
    # Cracks radiating on the road and paving.
    crack_seeds = [(690, 322), (734, 372), (188, 356), (930, 334), (1100, 420), (352, 342), (832, 410), (520, 344), (255, 562), (690, 652), (900, 540)]
    for (cx, cy) in crack_seeds:
        x, y = cx, cy
        ang = rng.uniform(0, math.tau)
        for _ in range(rng.randint(4, 8)):
            nx = x + math.cos(ang) * rng.uniform(8, 22)
            ny = y + math.sin(ang) * rng.uniform(8, 22)
            line(x, y, nx, ny, (18, 18, 19), 0.50, 1.0)
            if rng.random() < 0.4:
                line(nx, ny, nx + rng.uniform(-12, 12), ny + rng.uniform(-12, 12), (18, 18, 19), 0.35, 0.8)
            x, y = nx, ny
            ang += rng.uniform(-0.7, 0.7)
    # Sand drifts against curbs and in corners.
    for _ in range(34):
        cx = rng.uniform(0, 1280)
        if rng.random() < 0.5:
            cy = rng.choice([296, 303, 442, 450, 462, 470]) + rng.uniform(-4, 4)
        else:
            cy = rng.uniform(470, 712)
        blob(cx, cy, rng.uniform(26, 78), rng.uniform(5, 14), (147, 130, 100), rng.uniform(0.10, 0.24))
    # Dirt / rubble spills outside the road.
    for _ in range(70):
        cx = rng.uniform(0, 1280)
        cy = rng.uniform(0, 720)
        if 310 < cy < 438 or (428 < cx < 746 and 88 < cy < 292):
            continue
        blob(cx, cy, rng.uniform(10, 34), rng.uniform(6, 18), (72, 65, 54) if rng.random() < 0.6 else (118, 106, 86), rng.uniform(0.08, 0.20))
    # Scattered stones, paper and debris.
    for _ in range(520):
        cx = rng.uniform(0, 1280)
        cy = rng.uniform(0, 720)
        if 292 < cy < 456 and rng.random() < 0.55:
            continue
        col = rng.choice([(38, 34, 29), (124, 112, 92), (70, 62, 52), (96, 86, 70)])
        blob(cx, cy, rng.uniform(0.8, 2.6), rng.uniform(0.7, 2.0), col, rng.uniform(0.35, 0.75))
    # Faint dark grime toward world edges (vignette adds the rest).
    for iy in range(h):
        for ix in range(w):
            wy_ = wy(iy)
            wx_ = wx(ix)
            ex = min(ix, w - 1 - ix) / 110.0
            ey = min(iy, h - 1 - iy) / 110.0
            e = min(1.0, max(0.0, min(ex, ey)))
            if e < 1.0:
                k = (iy * w + ix) * 3
                f = 0.72 + 0.28 * e
                buf[k] = int(buf[k] * f)
                buf[k + 1] = int(buf[k + 1] * f)
                buf[k + 2] = int(buf[k + 2] * f)
    # Folio markings: utility covers on the road.
    for (ux, uy) in [(478, 394), (826, 350)]:
        blob(ux, uy, 12, 12, (22, 23, 25), 0.85)
        blob(ux, uy, 9.5, 9.5, (48, 51, 54), 0.9)
        blob(ux, uy, 5.5, 5.5, (28, 30, 32), 0.75)
    write_png(os.path.join(OUT, "ground_base.png"), w, h, buf, 3)


def make_vignette():
    w, h = 512, 288
    buf = bytearray(w * h * 4)
    for y in range(h):
        for x in range(w):
            nx = (x - w * 0.5) / (w * 0.5)
            ny = (y - h * 0.5) / (h * 0.5)
            d = math.sqrt(nx * nx * 0.92 + ny * ny * 0.98)
            a = max(0.0, (d - 0.46) / 0.62)
            a = min(1.0, a) ** 1.55 * 0.80
            # Darker corners and top/bottom edges.
            edge = max(0.0, abs(ny) - 0.72) / 0.28 * 0.25
            a = min(0.9, a + edge)
            k = (y * w + x) * 4
            buf[k] = 8
            buf[k + 1] = 7
            buf[k + 2] = 6
            buf[k + 3] = int(a * 255)
    write_png(os.path.join(OUT, "vignette.png"), w, h, buf, 4)


def make_grain():
    w, h = 256, 256
    rng = random.Random(9911)
    buf = bytearray(w * h * 4)
    for y in range(h):
        for x in range(w):
            k = (y * w + x) * 4
            v = rng.randint(0, 255)
            light = v > 127
            buf[k] = 205 if light else 38
            buf[k + 1] = 196 if light else 36
            buf[k + 2] = 174 if light else 34
            buf[k + 3] = rng.randint(8, 30)
    write_png(os.path.join(OUT, "grain.png"), w, h, buf, 4)


if __name__ == "__main__":
    make_ground()
    make_vignette()
    make_grain()
