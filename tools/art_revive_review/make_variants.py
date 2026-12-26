import math, os, sys
from PIL import Image, ImageDraw, ImageFont

CREAM = (219, 230, 214, 255)
TRACK = (115, 122, 115, 255)
DARK = (16, 19, 20, 255)
PROG = 0.72
SCALE = 0.84375
ASPHALT = (52, 52, 47)
SIZES = [32, 48, 64]
KINDS = ["now", "heavy", "thin"]
SHEET_BG = (26, 29, 28)

def band(s):
    return max(2, round(s / 8))

def draw_ring(s, bandw, keys=1, double_gap=None):
    img = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    px = img.load()
    c = (s - 1) / 2.0
    R = s / 2.0 - 1.0
    rings = []
    if double_gap is None:
        rings.append((R - bandw, R))
    else:
        t = bandw
        rings.append((R - t, R))
        rings.append((R - t - double_gap - t, R - t - double_gap))
    for y in range(s):
        for x in range(s):
            dx, dy = x - c, y - c
            d = math.hypot(dx, dy)
            a = math.degrees(math.atan2(dx, -dy)) % 360.0
            for lo, hi in rings:
                if lo - 0.5 <= d <= hi + 0.5:
                    px[x, y] = CREAM if a < PROG * 360.0 else TRACK
                elif keys and (lo - keys - 0.5 <= d <= lo - 0.5 or hi + 0.5 <= d <= hi + keys + 0.5):
                    if px[x, y][3] == 0:
                        px[x, y] = DARK
    return img

def variant(kind, s):
    if kind == "now":
        return draw_ring(s, band(s), 1)
    if kind == "heavy":
        return draw_ring(s, max(3, round(s * 0.1875)), 1)
    if kind == "thin":
        t = max(1, round(s / 16))
        return draw_ring(s, t, 0, double_gap=t)
    raise SystemExit("bad kind")

out_dir, sheet_path = sys.argv[1], sys.argv[2]
os.makedirs(out_dir, exist_ok=True)
for k in KINDS:
    os.makedirs(os.path.join(out_dir, k), exist_ok=True)
    for s in SIZES:
        variant(k, s).save(os.path.join(out_dir, k, "revive_ring_%d.png" % s))

def font(size):
    return ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", size)

LABEL_W, CELL_W, CELL_H, PAD = 172, 328, 424, 6
HEAD, FOOT = 66, 26
W = LABEL_W + len(SIZES) * (CELL_W + PAD) + PAD
H = HEAD + len(KINDS) * (CELL_H + PAD) + FOOT
sheet = Image.new("RGB", (W, H), SHEET_BG)
d = ImageDraw.Draw(sheet)
d.text((18, 14), "CF revive ring: three variants, true phone size and 4x", font=font(21), fill=(232, 236, 230))
d.text((18, 40), "device px at 0.84375: 32 canvas=27, 48=40.5, 64=54. top: true size. bottom: 4x", font=font(13), fill=(168, 175, 166))

y = HEAD
for k in KINDS:
    label = {"now": ("now", "cream band, keyline"), "heavy": ("heavy stroke", "band 1.5x, keyline"), "thin": ("thin double", "two thin rings")}[k]
    d.text((18, y + 8), label[0], font=font(18), fill=(219, 230, 214))
    d.text((18, y + 32), label[1], font=font(13), fill=(150, 156, 148))
    d.text((18, y + 52), "72% filled", font=font(13), fill=(150, 156, 148))
    x = LABEL_W
    for s in SIZES:
        dev = int(round(s * SCALE))
        base = variant(k, s)
        d.rectangle([x, y, x + CELL_W - 1, y + CELL_H - 1], fill=ASPHALT)
        # true device size, right half of the top strip
        top_h = 118
        small = base.resize((dev, dev), Image.NEAREST)
        sx = x + CELL_W - 16 - dev
        sheet.paste(small, (sx, y + (top_h - dev) // 2), small)
        d.text((x + 14, y + 16), "%d dev px" % dev, font=font(16), fill=(226, 230, 222))
        d.text((x + 14, y + 40), "%d canvas" % s, font=font(14), fill=(160, 166, 158))
        d.text((x + 14, y + 62), "true size", font=font(13), fill=(140, 146, 138))
        d.line([x + 12, y + top_h, x + CELL_W - 12, y + top_h], fill=(72, 76, 72), width=1)
        # 4x zoom, full ring
        z = base.resize((s * 4, s * 4), Image.NEAREST)
        zx = x + (CELL_W - z.width) // 2
        zy = y + top_h + 10 + (CELL_H - top_h - 20 - z.height) // 2
        sheet.paste(z, (zx, zy), z)
        d.text((x + 14, y + CELL_H - 22), "4x", font=font(13), fill=(150, 156, 148))
        x += CELL_W + PAD
    y += CELL_H + PAD
d.text((18, H - FOOT + 4), "no manifest change, no merge. pick one on the phone", font=font(13), fill=(150, 156, 148))
sheet.save(sheet_path)
print("ok", W, H)
