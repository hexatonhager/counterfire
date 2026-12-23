"""Mission select background art for Counterfire, job art-cf-missselect.

One script, seeded and repeatable. Writes a full screen backdrop for the
mission select screen at three sizes:

    art/missselect/bg_1280.png   1280 x 720
    art/missselect/bg_1920.png   1920 x 1080
    art/missselect/bg_960.png     960 x 540

The backdrop is a cold night landscape seen from a rise: a low amber band on
the horizon, two hill lines, a broken town skyline with a few lit windows, an
antenna mast, near ruined wall and brush, dust in the air, a vignette and a
darker band along the bottom and the left edge so the mission rows and the
panel stack stay readable on top. No text, no logos, no UI.

Palette: soot #1a1714, plate #24201c, slate #16202a, bone #e2dccb, muted
#948f7e, amber #c9a25a, gold #d8b26a.

Run from the repo root: python3 tools/art_cf_missselect/gen_missselect.py
"""
import math
import os
import random
import subprocess
import sys

try:
    from PIL import Image, ImageDraw, ImageFilter
except ImportError:
    sys.path.insert(0, os.path.join(os.path.expanduser("~"), "pylibs"))
    from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
ART = os.path.join(ROOT, "art", "missselect")
PREV = os.path.join(ROOT, "docs", "art-previews", "cfmissselect")
TMP = os.path.join(HERE, "tmp_missselect")

FONT_COND_BOLD = os.path.join(ROOT, "assets", "fonts", "BarlowCondensed-Bold.ttf")
FONT_COND = os.path.join(ROOT, "assets", "fonts", "BarlowCondensed-Regular.ttf")

SOOT = (0x1a, 0x17, 0x14)
SLATE = (0x16, 0x20, 0x2A)
BONE = (0xE2, 0xDC, 0xCB)
MUTED = (0x94, 0x8F, 0x7E)
AMBER = (0xC9, 0xA2, 0x5A)
GOLD = (0xD8, 0xB2, 0x6A)

SIZES = [(1280, 720), (1920, 1080), (960, 540)]
SEED = 20261223


def lerp(a, b, t):
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(3))


def gradient(w, h, stops):
    """Vertical gradient. stops is [(t, colour), ...] with t from 0 top to 1 bottom."""
    img = Image.new("RGB", (w, h))
    d = ImageDraw.Draw(img)
    for y in range(h):
        t = y / max(1, h - 1)
        lo = stops[0]
        hi = stops[-1]
        for i in range(len(stops) - 1):
            if stops[i][0] <= t <= stops[i + 1][0]:
                lo, hi = stops[i], stops[i + 1]
                break
        span = max(1e-6, hi[0] - lo[0])
        k = (t - lo[0]) / span
        d.line([(0, y), (w, y)], fill=lerp(lo[1], hi[1], k))
    return img


def grain(img, rnd, amount=5):
    px = img.load()
    w, h = img.size
    for y in range(h):
        for x in range(0, w, 1):
            r, g, b = px[x, y]
            n = rnd.randint(-amount, amount)
            px[x, y] = (
                max(0, min(255, r + n)),
                max(0, min(255, g + n)),
                max(0, min(255, b + n)),
            )
    return img


def hill(d, w, h, base_y, amp, period, colour, rnd, phase=0.0):
    pts = [(0, h)]
    for x in range(0, w + 8, 8):
        y = base_y + amp * math.sin(x / period + phase) + amp * 0.45 * math.sin(x / (period * 0.37) + phase * 2.1)
        pts.append((x, y))
    pts.append((w, h))
    d.polygon(pts, fill=colour)


def skyline(d, w, h, base_y, colour, rnd, tall=1.0):
    x = -20
    while x < w + 20:
        bw = rnd.randint(int(w * 0.028), int(w * 0.075))
        bh = rnd.randint(int(h * 0.03), int(h * 0.13 * tall))
        top = base_y - bh
        d.rectangle([x, top, x + bw, base_y + 6], fill=colour)
        # broken roofline on some blocks
        if rnd.random() < 0.55:
            cut = rnd.randint(4, max(5, bw // 3))
            d.polygon(
                [(x, top), (x + cut, top + rnd.randint(4, 12)), (x + cut + 2, top), (x + bw, top - rnd.randint(0, 6)), (x + bw, base_y + 6), (x, base_y + 6)],
                fill=colour,
            )
        # a mast or a spire now and then, so the line is not all boxes
        if rnd.random() < 0.14:
            sx = x + bw // 2
            sh = int(bh * rnd.uniform(0.35, 0.7))
            d.polygon([(sx - 4, top), (sx, top - sh), (sx + 4, top)], fill=colour)
            d.line([(sx, top - sh), (sx, top - sh - int(h * 0.02))], fill=colour, width=2)
        x += bw + rnd.randint(int(w * 0.004), int(w * 0.02))


def windows(img, rnd, w, h, base_y, count):
    d = ImageDraw.Draw(img, "RGBA")
    for _ in range(count):
        x = rnd.randint(0, w - 3)
        y = rnd.randint(int(base_y - h * 0.11), int(base_y - 2))
        a = rnd.randint(30, 150)
        col = GOLD if rnd.random() < 0.75 else AMBER
        d.rectangle([x, y, x + rnd.randint(2, 4), y + rnd.randint(2, 3)], fill=(col[0], col[1], col[2], a))
    return img


def mast(d, w, h, x, base_y, height, colour):
    d.line([(x, base_y), (x, base_y - height)], fill=colour, width=max(2, w // 640))
    for i in range(1, 5):
        y = base_y - height + int(height * i / 5.0)
        half = int(w * 0.012 * (1 - i / 6.0))
        d.line([(x - half, y + int(height * 0.06)), (x + half, y + int(height * 0.06))], fill=colour, width=max(1, w // 1280))
        d.line([(x, y), (x - half, y + int(height * 0.06))], fill=colour, width=max(1, w // 1280))
        d.line([(x, y), (x + half, y + int(height * 0.06))], fill=colour, width=max(1, w // 1280))


def ruined_wall(d, w, h, x, base_y, width, height, colour):
    step = max(3, w // 320)
    x0 = x
    while x0 < x + width:
        top = base_y - height + (step * ((x0 // step) % 3))
        d.rectangle([x0, top, x0 + step - 1, base_y], fill=colour)
        x0 += step


def ground(d, w, h, base_y, rnd, k):
    """A road running from the near field to the town, with rubble and ruts."""
    mid = int(w * 0.62)
    left = [(0, h)]
    right = []
    steps = 24
    for i in range(steps + 1):
        t = i / steps
        y = base_y + (h - base_y) * t
        half = int(w * (0.012 + 0.20 * t))
        cx = mid + int(math.sin(t * 1.4) * w * 0.02)
        left.append((cx - half, y))
        right.append((cx + half, y))
    d.polygon(left + right[::-1], fill=(0x11, 0x0F, 0x0D))
    # centre ruts
    for off in (-0.28, 0.0, 0.28):
        pts = []
        for i in range(steps + 1):
            t = i / steps
            y = base_y + (h - base_y) * t
            half = int(w * (0.012 + 0.20 * t))
            cx = mid + int(math.sin(t * 1.4) * w * 0.02)
            pts.append((cx + int(half * off), y))
        d.line(pts, fill=(0x1C, 0x18, 0x14), width=max(1, int(3 * k)))
    # shoulder lines
    for side in (left, right):
        d.line(side[1:], fill=(0x2A, 0x26, 0x20), width=max(1, int(2 * k)))
    # rubble and clods
    for _ in range(int(220 * k)):
        x = rnd.randint(0, w)
        y = rnd.randint(base_y, h - 1)
        s = rnd.randint(2, max(3, int(7 * k)))
        col = rnd.choice([(0x15, 0x12, 0x0F), (0x1E, 0x19, 0x14), (0x26, 0x20, 0x1A)])
        d.polygon([(x, y), (x + s, y - s // 2), (x + s + 2, y + 1)], fill=col)


def build(w, h, seed):
    rnd = random.Random(seed + w)
    k = w / 1280.0
    horizon = int(h * 0.52)
    img = gradient(
        w,
        h,
        [
            (0.0, (0x08, 0x0C, 0x11)),
            (0.30, SLATE),
            (0.50, (0x22, 0x2A, 0x30)),
            (0.53, (0x2E, 0x2A, 0x22)),
            (0.58, (0x14, 0x11, 0x0E)),
            (1.0, (0x08, 0x06, 0x05)),
        ],
    )
    d = ImageDraw.Draw(img, "RGBA")

    # haze band on the horizon
    glow = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    band_h = int(h * 0.09)
    for i in range(band_h):
        a = int(58 * (1 - i / band_h) ** 1.6)
        gd.line([(0, horizon - band_h + i), (w, horizon - band_h + i)], fill=(AMBER[0], AMBER[1], AMBER[2], a))
    glow = glow.filter(ImageFilter.GaussianBlur(radius=max(6, int(14 * k))))
    img = Image.alpha_composite(img.convert("RGBA"), glow).convert("RGB")
    d = ImageDraw.Draw(img, "RGBA")

    # far hills, then the town, then the near hill line
    hill(d, w, h, horizon + int(h * 0.005), int(h * 0.035), w * 0.22, (0x1B, 0x1E, 0x21), rnd, 0.6)
    skyline(d, w, h, horizon + int(h * 0.012), (0x12, 0x14, 0x16), rnd, 0.85)
    windows(img, random.Random(seed + 7), w, h, horizon + int(h * 0.012), int(70 * (w / 1280.0)))
    hill(d, w, h, horizon + int(h * 0.045), int(h * 0.022), w * 0.15, (0x0E, 0x0E, 0x0D), rnd, 2.4)

    # antenna mast on the far right
    mast(d, w, h, int(w * 0.86), horizon + int(h * 0.012), int(h * 0.30), (0x0D, 0x0F, 0x10))

    # ground plane and the road that leads into the town
    d.rectangle([0, horizon + int(h * 0.06), w, h], fill=(0x0B, 0x0A, 0x09))
    d.line(
        [(0, horizon + int(h * 0.075)), (w, horizon + int(h * 0.062))],
        fill=(0x24, 0x20, 0x1C),
        width=max(2, int(3 * k)),
    )
    ground(d, w, h, horizon + int(h * 0.075), random.Random(seed + 31), k)

    # near ruined wall on the left and brush on the right
    ruined_wall(d, w, h, -int(w * 0.02), int(h * 0.92), int(w * 0.20), int(h * 0.16), (0x11, 0x0F, 0x0D))
    ruined_wall(d, w, h, int(w * 0.62), int(h * 0.86), int(w * 0.13), int(h * 0.09), (0x13, 0x11, 0x0E))
    br = random.Random(seed + 11)
    for _ in range(int(160 * k)):
        x = br.randint(0, w)
        y = br.randint(int(h * 0.62), h - 2)
        size = br.randint(2, max(3, int(6 * k)))
        col = br.choice([(0x16, 0x13, 0x10), (0x1F, 0x1A, 0x14), (0x24, 0x20, 0x1C)])
        d.ellipse([x, y, x + size, y + size], fill=col)

    # dust in the air, small bright specks near the horizon
    dr = random.Random(seed + 19)
    for _ in range(int(90 * k)):
        x = dr.randint(0, w)
        y = dr.randint(int(h * 0.34), int(h * 0.62))
        a = dr.randint(16, 44)
        d.point((x, y), fill=(BONE[0], BONE[1], BONE[2], a))

    # readable band: darker bottom and left, plus a vignette
    shade = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    sd = ImageDraw.Draw(shade)
    bottom = int(h * 0.55)
    for i in range(bottom):
        a = int(190 * (i / bottom) ** 1.35)
        sd.line([(0, h - bottom + i), (w, h - bottom + i)], fill=(0x0A, 0x09, 0x08, a))
    left = int(w * 0.30)
    for i in range(left):
        a = int(120 * (1 - i / left) ** 1.5)
        sd.line([(i, 0), (i, h)], fill=(0x0A, 0x09, 0x08, a))
    edge = int(min(w, h) * 0.10)
    for i in range(edge):
        a = int(70 * (1 - i / edge) ** 2)
        sd.rectangle([i, i, w - 1 - i, h - 1 - i], outline=(0, 0, 0, a))
    shade = shade.filter(ImageFilter.GaussianBlur(radius=max(4, int(9 * k))))
    img = Image.alpha_composite(img.convert("RGBA"), shade).convert("RGB")

    img = grain(img, random.Random(seed + 23), 4)
    return img


def previews():
    """Mock mission select screens on the backdrops, 1280 and 960 preview."""
    os.makedirs(PREV, exist_ok=True)
    os.makedirs(TMP, exist_ok=True)
    for w, h in ((1280, 720), (960, 540)):
        src = os.path.join(ART, "bg_%d.png" % w)
        if not os.path.exists(src):
            continue
        img = Image.open(src).convert("RGB")
        k = w / 1280.0
        d = ImageDraw.Draw(img, "RGBA")
        # left panel column
        d.rectangle([int(28 * k), int(28 * k), int(430 * k), int(h - 28 * k)], fill=(0x1A, 0x17, 0x14, 214))
        d.rectangle([int(28 * k), int(28 * k), int(430 * k), int(h - 28 * k)], outline=(0xE2, 0xDC, 0xCB, 120), width=max(1, int(2 * k)))
        d.rectangle([int(28 * k), int(28 * k), int(430 * k), int(74 * k)], fill=(0xC9, 0xA2, 0x5A, 232))
        out = os.path.join(TMP, "prev_%d.png" % w)
        img.save(out)
        # text with ImageMagick, the same fonts the screens use
        cmd = [
            "convert", out,
            "-font", FONT_COND_BOLD, "-pointsize", str(int(28 * k)), "-fill", "#1a1714",
            "-annotate", "+%d+%d" % (int(44 * k), int(63 * k)), "MISSION SELECT",
        ]
        rows = [
            ("HARBOUR WATCH", "TAKE AND HOLD", "OPEN"),
            ("NIGHT TRAIN", "ESCORT THE COLUMN", "OPEN"),
            ("BLACK WATER", "SURVIVE THE NIGHT", "LOCKED"),
            ("RED WIRE", "HOLD THE BRIDGE", "LOCKED"),
        ]
        y = int(110 * k)
        for name, obj, state in rows:
            chip = "#c9a25a" if state == "OPEN" else "#948f7e"
            cmd += [
                "-fill", "#24201c", "-draw", "roundrectangle %d,%d %d,%d 6,6" % (int(44 * k), y, int(414 * k), y + int(88 * k)),
                "-fill", chip, "-draw", "rectangle %d,%d %d,%d" % (int(44 * k), y, int(48 * k), y + int(88 * k)),
                "-font", FONT_COND_BOLD, "-pointsize", str(int(26 * k)), "-fill", "#e2dccb",
                "-annotate", "+%d+%d" % (int(62 * k), y + int(34 * k)), name,
                "-font", FONT_COND, "-pointsize", str(int(20 * k)), "-fill", "#948f7e",
                "-annotate", "+%d+%d" % (int(62 * k), y + int(62 * k)), obj,
                "-pointsize", str(int(18 * k)), "-fill", chip,
                "-annotate", "+%d+%d" % (int(340 * k), y + int(34 * k)), state,
            ]
            y += int(100 * k)
        cmd += [
            "-font", FONT_COND_BOLD, "-pointsize", str(int(22 * k)), "-fill", "#e2dccb",
            "-annotate", "+%d+%d" % (int(46 * k), h - int(46 * k)), "DEPLOY  >",
            os.path.join(PREV, "missselect_%d.png" % w),
        ]
        subprocess.run(cmd, check=True)
        print("preview", os.path.join(PREV, "missselect_%d.png" % w))


def main():
    os.makedirs(ART, exist_ok=True)
    for w, h in SIZES:
        img = build(w, h, SEED)
        path = os.path.join(ART, "bg_%d.png" % w)
        img.save(path, optimize=True)
        print("wrote", path, os.path.getsize(path), "bytes")
    previews()


if __name__ == "__main__":
    main()
