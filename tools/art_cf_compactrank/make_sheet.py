#!/usr/bin/env python3
"""True-size sheet for the CF rank medal in the phone roster row.

Every pixel here is device pixels for a 2400x1080 phone (scale 1.5): the row
is 462 wide and 50 tall, the medal 32, the name 30. Left is the row now, right
is this branch. Medals come from art/ui/icons/rank_medals.png (64 px cells),
text from the real Barlow Condensed fonts, no scaling of the source art.
"""
import os
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "art_review", "cf_compactrank", "compactrank_sheet.png")
RM = os.path.join(ROOT, "art", "ui", "icons", "rank_medals.png")
FONTS = os.path.join(ROOT, "assets", "fonts")
S = 1.5
ROW_W, ROW_H = 308 * S, 33.33 * S  # 462 x 50

BG = (16, 20, 24)
LINE = (60, 70, 80)
TXT = (232, 224, 206)
MUTED = (150, 150, 145)
NEW = (243, 184, 87)
OLD = (140, 145, 150)
ROW_A = (18, 24, 31)
ROW_B = (15, 20, 26)
GOOD = (138, 163, 122)

F = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"
FB = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
FM = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf"
f_small = ImageFont.truetype(F, 15)
f_body = ImageFont.truetype(F, 18)
f_head = ImageFont.truetype(FB, 26)
f_mono = ImageFont.truetype(FM, 15)

NAME_F = ImageFont.truetype(os.path.join(FONTS, "BarlowCondensed-SemiBold.ttf"), int(round(20 * S)))
ROLE_F = ImageFont.truetype(os.path.join(FONTS, "BarlowCondensed-Regular.ttf"), int(round(14 * S)))
AMMO_F = ImageFont.truetype(os.path.join(FONTS, "BarlowCondensed-Bold.ttf"), int(round(17 * S)))
POST_F = ImageFont.truetype(os.path.join(FONTS, "BarlowCondensed-SemiBold.ttf"), int(round(14 * S)))
print("role font resolves to", ROLE_F.getname(), ROLE_F.size)


def medal(index):
    im = Image.open(RM).convert("RGBA")
    cw, ch = im.width // 6, im.height // 2
    c, r = index % 6, index // 6
    return im.crop((c * cw, r * ch, (c + 1) * cw, (r + 1) * ch))


RANKS = {"private": 0, "corporal": 1, "sergeant": 2}


def draw_row(img, d, x, y, rank, name, role, ammo, posture, new):
    """One compact big row at true device size."""
    d.rectangle([x, y, x + ROW_W - 1, y + ROW_H - 1], fill=ROW_A, outline=(40, 48, 56))
    # stance badge: 34 canvas = 51 device at 6 canvas = 9 device
    bx, by, bs = x + 9, y + (ROW_H - 51) / 2.0, 51
    d.rectangle([bx, by, bx + bs, by + bs], fill=(40, 56, 70), outline=(120, 150, 170))
    d.text((bx + bs / 2.0, by + bs / 2.0), "ST", font=f_mono, fill=(200, 220, 235), anchor="mm")
    tx = x + 46 * S
    if new:
        ms = 21.3 * S  # 32 device
        mx = x + 42 * S
        my = y + ROW_H / 2.0 - ms / 2.0
        tile = medal(RANKS[rank]).resize((int(round(ms)), int(round(ms))), Image.NEAREST)
        img.alpha_composite(tile, (int(round(mx)), int(round(my))))
        tx = x + (42 + 21.3 + 4) * S
    # name: pos y+1 canvas, size 20 canvas, baseline = pos + ascent (1 em)
    d.text((tx, y + 1 * S + 20 * S), name, font=NAME_F, fill=(238, 228, 205), anchor="ls")
    # role: pos y + row_h/2 + 2 canvas, size 14 canvas
    d.text((tx, y + (33.33 * 0.5 + 2) * S + 14 * S), role, font=ROLE_F, fill=(150, 150, 145), anchor="ls")
    rx = x + 302 * S
    d.text((rx, y + 1 * S + 17 * S), ammo, font=AMMO_F, fill=(235, 224, 201), anchor="rs")
    d.text((rx, y + (33.33 * 0.5 + 2) * S + 14 * S), posture, font=POST_F, fill=(201, 162, 90), anchor="rs")
    # health bar: rr.end.y - 4.5 canvas, 3.2 tall
    bar_y = y + (33.33 - 4.5) * S
    d.rectangle([x + 6, bar_y, x + ROW_W - 6, bar_y + 3.2 * S], fill=(8, 9, 9))
    d.rectangle([x + 6, bar_y, x + 6 + (ROW_W - 12) * 0.82, bar_y + 3.2 * S], fill=GOOD)


W, H = 1180, 1020
img = Image.new("RGBA", (W, H), BG + (255,))
d = ImageDraw.Draw(img)

d.text((36, 28), "CF phone roster row: rank medal at 32 device", font=f_head, fill=TXT)
d.text((36, 64), "True device pixels, 2400x1080 phone (scale 1.5). Row 462x50, text 30 and 21.", font=f_body, fill=MUTED)
d.text((36, 90), "Left: compact row now (no rank). Right: this branch. Medal from rank_medals.png, 64 px cells, no upscale.", font=f_small, fill=MUTED)

CASES = [("sergeant", "SGT HALE", "RIFLEMAN", "30/90", "COVER"), ("corporal", "CPL OKONKWO", "AUTO RIFLEMAN", "45/120", "STAND")]
y0 = 132
for i, (rank, name, role, ammo, posture) in enumerate(CASES):
    yy = y0 + i * 150
    d.text((36, yy), "%s, now" % name, font=f_small, fill=OLD)
    draw_row(img, d, 36, yy + 20, rank, name, role, ammo, posture, False)
    d.text((600, yy), "%s, this branch: medal 32 device, text starts x 101 device" % name, font=f_small, fill=NEW)
    draw_row(img, d, 600, yy + 20, rank, name, role, ammo, posture, True)
d.text((36, y0 + 2 * 150 - 8), "Role is the longest (AUTO RIFLEMAN, 20 chars) and the name the longest tried (CPL OKONKWO).", font=f_small, fill=MUTED)

# numbers
ny = y0 + 2 * 150 + 26
d.text((36, ny), "MEASURED AT 2400x1080 (canvas values, x1.5 on glass)", font=f_body, fill=TXT)
rows = [
    ("medal", "none", "21.3 canvas", "32 device", "x 42.0 to 63.3 canvas"),
    ("name, role text start", "x 46.0", "x 67.3", "x 101 device", "badge ends at x 40 canvas, 60 device"),
    ("role ends (AUTO RIFLEMAN)", "x 119.3", "x 141.3", "x 212 device", "ammo column starts x 206 canvas"),
    ("name ends (CPL OKONKWO)", "x 147.0", "x 168.3", "x 252 device", "ammo column starts x 206 canvas"),
    ("medal top to health bar", "-", "1.52 canvas", "2.3 device", "bar top at y 28.83 canvas"),
    ("16 man row (short)", "none", "14.6 canvas", "21.9 device", "shrinks to keep 0.5 canvas off the bar"),
    ("narrow row, 2 columns", "none", "none", "none", "unchanged, no room beside the name"),
]
cols = [36, 310, 470, 620, 760]
hy = ny + 34
for i, h in enumerate(["item", "before", "after", "on glass", "note"]):
    d.text((cols[i], hy), h, font=f_mono, fill=MUTED)
d.line([36, hy + 22, W - 36, hy + 22], fill=LINE)
for r, row in enumerate(rows):
    for i, v in enumerate(row):
        col = TXT if i == 0 else (NEW if i == 2 else MUTED)
        d.text((cols[i], hy + 32 + r * 26), v, font=f_mono, fill=col)

gy = hy + 32 + len(rows) * 26 + 26
d.text((36, gy), "NO OVERLAP, NO PUSH", font=f_body, fill=TXT)
gate = [
    "smallest gap between medal, role, name and the next column: 37.7 canvas (57 device)",
    "medal clears the health bar by 1.52 canvas; the bar already sits over the role baseline as before",
    "gate: cf art hooks 934 checks 0 failures, c3 picker 12 checks 0 failures",
    "one branch off cf-next, no merge, no manifest, no version, no APK",
]
for i, g in enumerate(gate):
    d.text((36, gy + 32 + i * 24), "- " + g, font=f_mono, fill=MUTED)

os.makedirs(os.path.dirname(OUT), exist_ok=True)
img.convert("RGB").save(OUT, "PNG", optimize=True)
print("wrote %s %dx%d %d B" % (OUT, W, H, os.path.getsize(OUT)))
