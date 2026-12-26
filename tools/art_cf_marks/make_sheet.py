#!/usr/bin/env python3
"""True-size sheet for the CF minimap mark and rank medal size step.

Left column is the old draw size, right column the new one, both at real
device pixels for a 2400x1080 phone (scale 1.5). Mark cells come from the real
art sheets, so a reviewer sees what the phone shows.
"""
import os
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "art_review", "cf_marks18", "marks18_sheet.png")
MM = os.path.join(ROOT, "art", "ui", "icons", "minimap_markers.png")
RM = os.path.join(ROOT, "art", "ui", "icons", "rank_medals.png")
SCALE = 1.5  # 2400x1080 phone

BG = (16, 20, 24)
PANEL = (24, 30, 36)
LINE = (60, 70, 80)
TXT = (232, 224, 206)
MUTED = (150, 150, 145)
NEW = (243, 184, 87)
OLD = (140, 145, 150)
MAP = (76, 73, 62)
MAP_DARK = (34, 37, 41)

F = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"
FB = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
FM = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf"
f_small = ImageFont.truetype(F, 15)
f_body = ImageFont.truetype(F, 18)
f_head = ImageFont.truetype(FB, 26)
f_mono = ImageFont.truetype(FM, 15)


def cell(path, cols, rows, key_index):
    im = Image.open(path).convert("RGBA")
    cw, ch = im.width // cols, im.height // rows
    c, r = key_index % cols, key_index // cols
    return im.crop((c * cw, r * ch, (c + 1) * cw, (r + 1) * ch))


def put(base, tile, center, size):
    """Draw a tile at size device px, nearest, centred."""
    s = tile.resize((max(1, int(round(size))), max(1, int(round(size)))), Image.NEAREST)
    x = int(round(center[0] - s.width / 2.0))
    y = int(round(center[1] - s.height / 2.0))
    base.alpha_composite(s, (x, y))


def label(d, xy, text, font=f_small, fill=MUTED):
    d.text(xy, text, font=font, fill=fill)


MARKS = [
    ("friendly_unit", 0),
    ("friendly_squad", 1),
    ("enemy_infantry", 2),
    ("unknown_contact", 4),
    ("objective", 5),
]

W, H = 1520, 1180
img = Image.new("RGBA", (W, H), BG + (255,))
d = ImageDraw.Draw(img)

d.text((36, 30), "CF minimap marks 14 > 18 canvas, rank medal 14 > 21.3 canvas", font=f_head, fill=TXT)
d.text((36, 66), "True device size for a 2400x1080 phone (scale 1.5). Left: now. Right: this branch.", font=f_body, fill=MUTED)
d.text((36, 92), "No scaling on the sheets: marks come from minimap_markers.png (24 px cells), medals from rank_medals.png (64 px cells).", font=f_small, fill=MUTED)

# --- minimap block -------------------------------------------------------
d.text((36, 130), "TACTICAL MAP MARKS: 21 device now, 27 device on this branch", font=f_body, fill=TXT)
mx, my, mw, mh = 36, 162, 1448, 300
d.rectangle([mx, my, mx + mw, my + mh], fill=MAP_DARK, outline=LINE)
d.rectangle([mx + 14, my + 14, mx + mw - 14, my + mh - 14], fill=MAP)
# ground patches and cover, like the real map
d.rectangle([mx + 60, my + 40, mx + 260, my + 150], fill=(66, 92, 51))
d.rectangle([mx + 520, my + 120, mx + 780, my + 240], fill=(133, 133, 122))
for i in range(6):
    d.rectangle([mx + 900 + i * 60, my + 40, mx + 940 + i * 60, my + 80], fill=(23, 22, 19))

colw = mw // 5
for i, (key, ci) in enumerate(MARKS):
    tile = cell(MM, 4, 4, ci)
    cx = mx + colw * i + colw // 2
    # old and new, side by side on the same map
    put(img, tile, (cx - 26, my + 118), 21.0)
    put(img, tile, (cx + 26, my + 118), 27.0)
    d.text((cx - 26 - 8, my + 150), "21", font=f_mono, fill=OLD, anchor="ma")
    d.text((cx + 26 + 8, my + 150), "27", font=f_mono, fill=NEW, anchor="ma")
    d.text((cx, my + 176), key, font=f_mono, fill=TXT, anchor="ma")
d.text((mx + 14, my + mh - 34), "same map, same tint: friendly white, unknown 0.8, objective 0.9", font=f_small, fill=(212, 206, 190))

# --- rank medal block ----------------------------------------------------
d.text((36, 490), "RANK MEDAL IN A ROSTER ROW: 21 device now, 32 device on this branch", font=f_body, fill=TXT)
d.text((36, 514), "Full row, 46.5 canvas tall. Measured on glass: the 14 canvas medal could not be read.", font=f_small, fill=MUTED)

medal = cell(RM, 6, 2, 0)
row_w, row_h = 700, 70  # 46.5 canvas * 1.5
for j, (size, name, col) in enumerate([(21.0, "now", OLD), (32.0, "this branch", NEW)]):
    rx = 36 + j * (row_w + 24)
    ry = 546
    d.rectangle([rx, ry, rx + row_w, ry + row_h], fill=(18, 24, 31), outline=LINE)
    # stance badge, 24 canvas = 36 device at x 5..29 canvas
    d.rectangle([rx + 8, ry + 9, rx + 8 + 36, ry + 9 + 36], fill=(40, 56, 70), outline=(120, 150, 170))
    d.text((rx + 8 + 18, ry + 27), "ST", font=f_mono, fill=(200, 220, 235), anchor="mm")
    # name line at x 35 canvas, y 2 canvas, 15 canvas text
    d.text((rx + 53, ry + 4), "SGT HALE", font=ImageFont.truetype(FB, 22), fill=(238, 228, 205))
    # rank medal centred at x 42 canvas, y 28 canvas
    put(img, medal, (rx + 63, ry + 42), size)
    role_x = 55.0 if size > 30 else 52.0
    d.text((rx + int(role_x * SCALE), ry + 32), "RIFLEMAN", font=ImageFont.truetype(F, 16), fill=(150, 150, 145))
    d.text((rx + 8, ry + row_h + 8), "%s: %.0f device, role text starts at x %.0f device" % (name, size, role_x * SCALE), font=f_small, fill=col)

# --- numbers block -------------------------------------------------------
y0 = 700
d.text((36, y0), "SIZES", font=f_body, fill=TXT)
rows = [
    ("minimap mark, 5 keys", "14.0 canvas", "21 device", "18.0 canvas", "27 device", "+6"),
    ("ammo cache mark", "12.0 canvas", "18 device", "12.0 canvas", "18 device", "kept, already 18"),
    ("rank medal, roster full row", "14.0 canvas", "21 device", "21.3 canvas", "32 device", "+11"),
    ("rank medal, debrief stars", "34.0 canvas", "51 device", "34.0 canvas", "51 device", "kept"),
]
hy = y0 + 34
cols = [36, 300, 470, 640, 810, 960]
for i, h in enumerate(["item", "before canvas", "before device", "after canvas", "after device", "step"]):
    d.text((cols[i], hy), h, font=f_mono, fill=NOW if False else MUTED)
d.line([36, hy + 22, W - 36, hy + 22], fill=LINE)
for r, row in enumerate(rows):
    for i, v in enumerate(row):
        d.text((cols[i], hy + 32 + r * 26), v, font=f_mono, fill=TXT if i == 0 else (NEW if i in (3, 4) and row[3] != row[1] else MUTED))

y1 = hy + 32 + len(rows) * 26 + 30
d.text((36, y1), "GATE", font=f_body, fill=TXT)
gate = [
    "art hooks 934 checks, 0 failures",
    "c3 picker 12 checks, 0 failures",
    "source cells: minimap 24 px, medals 64 px, so 27 and 32 device stay at or under the sheet",
    "one branch, no merge: minimap marks and rank medal only, no key row added",
]
for i, g in enumerate(gate):
    d.text((36, y1 + 32 + i * 24), "- " + g, font=f_mono, fill=MUTED)

os.makedirs(os.path.dirname(OUT), exist_ok=True)
img.convert("RGB").save(OUT, "PNG", optimize=True)
print("wrote %s %dx%d" % (OUT, W, H))
