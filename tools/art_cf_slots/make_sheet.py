#!/usr/bin/env python3
"""Counterfire deploy picker slot marks and the true size review sheet.

Part 2 of buffy-3's job at room 3276: the picker slots that have no picture get
one. Art only, no code, no version bump.

Writes 14 marks at 48 native and composes the review sheet:

  art/cfsquadsheet/slots/us_rifle_48.png ... leader_heavy_48.png
  art_review/cf_slot_icons/cf_slot_icons.png

The two armour marks (armor_mrap, armor_light) stay where they are, on
freebuff/art/cf-armour-icons at art/cfsquadsheet/marks/mrap_48.png and
light_armour_48.png. This script draws them for the sheet only, so the same
pixels are never in two places.

Every mark follows the squad mark set: two colours only, outline #14181a and ink
#e8f0f6, transparent ground, 48 native. The well behind them is MARK_WELL
#100c0c, 48 + 2 * 4 pad = 56 canvas, from data/cf_art_hooks.gd on cf-next 84af033.

Device pixels are canvas * 1.5, the 2400 x 1080 phone the HUD sheets use.

Run: PYTHONPATH=<pylibs> python3 tools/art_cf_slots/make_sheet.py
"""
from PIL import Image, ImageDraw, ImageFont
import os

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT_ART = os.path.join(ROOT, "art/cfsquadsheet/slots")
OUT_SHEET = os.path.join(ROOT, "art_review/cf_slot_icons/cf_slot_icons.png")

OUT = (20, 24, 26, 255)
INK = (232, 240, 246, 255)

FONT_DIR = os.path.join(ROOT, "assets/fonts")
FB = os.path.join(FONT_DIR, "BarlowCondensed-Bold.ttf")
FS = os.path.join(FONT_DIR, "BarlowCondensed-SemiBold.ttf")
FR = os.path.join(FONT_DIR, "BarlowCondensed-Regular.ttf")

BG = (11, 14, 17)
CARD = (18, 22, 26)
ROW_FILL = (15, 20, 24)
ROW_SEL = (22, 27, 31)
ROW_EDGE = (110, 107, 87)
WELL_FILL = (16, 12, 12)
WELL_EDGE = (46, 42, 40)
COL_AMBER = (0xC9, 0xA2, 0x5A)
COL_MUTED = (0x94, 0x8F, 0x7E)
COL_BAD = (0xB8, 0x56, 0x4A)
COL_DIM = (0x5E, 0x5D, 0x53)
COL_TEXT = (242, 235, 219)
COL_WHITE = (240, 236, 224)
GREY_PLATE = (8, 10, 13)


# ---------------------------------------------------------------------------
# The marks, drawn on a 48 grid and scaled
# ---------------------------------------------------------------------------

def _canvas(size):
    im = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    s = size / 48.0
    d = ImageDraw.Draw(im)

    def r(x0, y0, x1, y1):
        return [round(x0 * s), round(y0 * s), round(x1 * s), round(y1 * s)]

    def p(pts):
        return [(round(x * s), round(y * s)) for x, y in pts]

    return im, d, r, p, s


def us_rifle(size):
    """Rifle squad: full length rifle, straight magazine, carry handle."""
    im, d, r, p, s = _canvas(size)
    d.polygon(p([(3, 26), (9, 24), (9, 31), (3, 33)]), fill=INK)
    d.rectangle(r(9, 25, 33, 30), fill=INK)
    d.rectangle(r(33, 26, 41, 29), fill=INK)
    d.rectangle(r(41, 27, 46, 28), fill=INK)
    d.rectangle(r(28, 22, 31, 25), fill=INK)
    d.rectangle(r(38, 22, 40, 25), fill=INK)
    d.polygon(p([(18, 30), (24, 30), (21, 39), (15, 38)]), fill=INK)
    d.polygon(p([(12, 30), (15, 30), (14, 35), (11, 35)]), fill=INK)
    d.rectangle(r(12, 27, 33, 29), fill=OUT)
    d.rectangle(r(24, 25, 26, 30), fill=OUT)
    return im


def us_assault(size):
    """Assault squad: short carbine and a smoke puff off the muzzle."""
    im, d, r, p, s = _canvas(size)
    d.polygon(p([(2, 26), (7, 25), (7, 31), (2, 32)]), fill=INK)
    d.rectangle(r(7, 26, 24, 31), fill=INK)
    d.rectangle(r(24, 27, 31, 29), fill=INK)
    d.polygon(p([(13, 31), (19, 31), (17, 38), (11, 37)]), fill=INK)
    d.rectangle(r(10, 27, 24, 29), fill=OUT)
    for cx, cy, rad in ((36, 21, 3), (42, 27, 2), (37, 33, 2)):
        d.ellipse(r(cx - rad, cy - rad, cx + rad, cy + rad), fill=INK)
    return im


def us_heavy(size):
    """Heavy weapons squad: machine gun, full ammo box, folded bipod."""
    im, d, r, p, s = _canvas(size)
    d.polygon(p([(2, 23), (6, 22), (6, 31), (2, 31)]), fill=INK)
    d.rectangle(r(6, 24, 32, 30), fill=INK)
    d.rectangle(r(32, 25, 46, 27), fill=INK)
    d.rectangle(r(36, 21, 40, 25), fill=INK)
    d.rectangle(r(10, 31, 22, 38), fill=INK)
    d.rectangle(r(22, 33, 26, 35), fill=INK)
    d.polygon(p([(26, 30), (28, 30), (22, 42), (19, 41)]), fill=INK)
    d.polygon(p([(27, 30), (29, 30), (34, 42), (31, 41)]), fill=INK)
    d.rectangle(r(12, 23, 30, 25), fill=OUT)
    d.rectangle(r(13, 33, 19, 34), fill=OUT)
    return im


def us_recon(size):
    """Recon squad: binoculars, two lenses wide apart."""
    im, d, r, p, s = _canvas(size)
    d.rounded_rectangle(r(9, 18, 20, 40), radius=round(3 * s), fill=INK)
    d.rounded_rectangle(r(28, 18, 39, 40), radius=round(3 * s), fill=INK)
    d.rectangle(r(11, 14, 18, 18), fill=INK)
    d.rectangle(r(30, 14, 37, 18), fill=INK)
    d.rectangle(r(20, 25, 28, 32), fill=INK)
    d.ellipse(r(12, 28, 18, 35), fill=OUT)
    d.ellipse(r(31, 28, 37, 35), fill=OUT)
    d.rectangle(r(11, 15, 18, 16), fill=OUT)
    d.rectangle(r(30, 15, 37, 16), fill=OUT)
    return im


def us_at(size):
    """Anti-armour squad: ATGM in a tube on its bipod, warhead forward."""
    im, d, r, p, s = _canvas(size)
    d.rectangle(r(6, 20, 38, 26), fill=INK)
    d.polygon(p([(38, 16), (46, 22), (38, 29)]), fill=INK)
    d.polygon(p([(2, 21), (6, 18), (6, 28), (2, 27)]), fill=INK)
    d.polygon(p([(16, 26), (19, 26), (13, 42), (9, 41)]), fill=INK)
    d.polygon(p([(19, 26), (22, 26), (27, 42), (23, 41)]), fill=INK)
    d.rectangle(r(10, 22, 38, 24), fill=OUT)
    d.rectangle(r(30, 20, 32, 26), fill=OUT)
    return im


def ins_rifle(size):
    """Rifle cell: AK profile, gas block over the barrel, curved magazine."""
    im, d, r, p, s = _canvas(size)
    d.polygon(p([(3, 26), (9, 24), (9, 32), (3, 33)]), fill=INK)
    d.rectangle(r(9, 26, 30, 31), fill=INK)
    d.rectangle(r(30, 27, 42, 29), fill=INK)
    d.rectangle(r(24, 21, 28, 26), fill=INK)
    d.rectangle(r(34, 22, 36, 26), fill=INK)
    d.polygon(p([(17, 31), (24, 31), (22, 40), (15, 39), (16, 35)]), fill=INK)
    d.polygon(p([(11, 31), (14, 31), (13, 36), (10, 36)]), fill=INK)
    d.rectangle(r(11, 28, 30, 30), fill=OUT)
    d.rectangle(r(20, 26, 22, 31), fill=OUT)
    return im


def ins_assault(size):
    """Assault cell: short AK and a hand grenade."""
    im, d, r, p, s = _canvas(size)
    d.polygon(p([(1, 28), (5, 27), (5, 32), (1, 32)]), fill=INK)
    d.rectangle(r(5, 28, 21, 33), fill=INK)
    d.rectangle(r(21, 29, 28, 31), fill=INK)
    d.polygon(p([(10, 33), (16, 33), (14, 40), (8, 39)]), fill=INK)
    d.rectangle(r(7, 29, 21, 31), fill=OUT)
    d.ellipse(r(30, 22, 44, 36), fill=INK)
    d.rectangle(r(35, 17, 39, 22), fill=INK)
    d.rectangle(r(32, 26, 42, 27), fill=OUT)
    return im


def ins_heavy(size):
    """MG cell: PKM on a tripod with a hanging belt."""
    im, d, r, p, s = _canvas(size)
    d.rectangle(r(8, 24, 32, 30), fill=INK)
    d.rectangle(r(32, 25, 45, 27), fill=INK)
    d.rectangle(r(20, 21, 24, 25), fill=INK)
    d.polygon(p([(14, 30), (20, 30), (19, 39), (13, 38)]), fill=INK)
    d.rectangle(r(24, 30, 26, 34), fill=INK)
    d.rectangle(r(16, 42, 32, 44), fill=INK)
    d.polygon(p([(24, 34), (26, 34), (18, 44), (16, 43)]), fill=INK)
    d.polygon(p([(25, 34), (27, 34), (32, 44), (30, 43)]), fill=INK)
    d.rectangle(r(10, 26, 30, 27), fill=OUT)
    return im


def ins_recon(size):
    """Recon cell: scoped marksman rifle, long barrel."""
    im, d, r, p, s = _canvas(size)
    d.polygon(p([(2, 29), (6, 28), (6, 35), (2, 35)]), fill=INK)
    d.rectangle(r(6, 29, 30, 34), fill=INK)
    d.rectangle(r(30, 30, 45, 32), fill=INK)
    d.rectangle(r(38, 26, 40, 30), fill=INK)
    d.rectangle(r(12, 21, 26, 25), fill=INK)
    d.rectangle(r(12, 25, 14, 29), fill=INK)
    d.rectangle(r(24, 25, 26, 29), fill=INK)
    d.polygon(p([(14, 34), (19, 34), (17, 40), (12, 39)]), fill=INK)
    d.rectangle(r(14, 22, 24, 23), fill=OUT)
    return im


def ins_at(size):
    """RPG cell: launcher tube with the big forward warhead."""
    im, d, r, p, s = _canvas(size)
    d.rectangle(r(4, 27, 31, 33), fill=INK)
    d.polygon(p([(31, 20), (46, 29), (46, 31), (31, 40)]), fill=INK)
    d.polygon(p([(4, 25), (0, 30), (4, 35)]), fill=INK)
    d.polygon(p([(9, 22), (12, 22), (12, 27), (9, 27)]), fill=INK)
    d.polygon(p([(9, 33), (12, 33), (12, 38), (9, 38)]), fill=INK)
    d.rectangle(r(15, 29, 31, 30), fill=OUT)
    return im


def armor_mrap(size):
    """One MRAP, the same pixels as art/cfsquadsheet/marks/mrap_48.png."""
    im, d, r, p, s = _canvas(size)
    for cx in (13, 35):
        d.ellipse(r(cx - 7, 29, cx + 7, 43), fill=INK)
    d.polygon(p([(4, 11), (43, 11), (45, 16), (45, 25), (42, 30), (4, 30)]), fill=INK)
    d.rectangle(r(28, 6, 38, 11), fill=INK)
    d.rectangle(r(31, 14, 45, 21), fill=OUT)
    d.rectangle(r(4, 27, 45, 29), fill=OUT)
    for cx in (13, 35):
        d.ellipse(r(cx - 2, 34, cx + 2, 38), fill=OUT)
    if size >= 48:
        d.rectangle(r(8, 23, 20, 25), fill=OUT)
    return im


def armor_light(size):
    """One scout armoured car, the same pixels as light_armour_48.png."""
    im, d, r, p, s = _canvas(size)
    for cx in (12, 37):
        d.ellipse(r(cx - 5, 31, cx + 5, 41), fill=INK)
    d.polygon(p([(4, 24), (39, 24), (43, 20), (45, 20), (45, 30), (4, 30)]), fill=INK)
    d.polygon(p([(17, 16), (28, 16), (28, 24), (17, 24)]), fill=INK)
    d.polygon(p([(27, 19), (45, 12), (45, 16), (27, 22)]), fill=INK)
    d.rectangle(r(4, 28, 45, 30), fill=OUT)
    d.rectangle(r(19, 21, 26, 24), fill=OUT)
    for cx in (12, 37):
        d.ellipse(r(cx - 2, 34, cx + 2, 38), fill=OUT)
    return im


def _chevron(d, r, p):
    d.polygon(p([(8, 7), (24, 1), (40, 7), (40, 14), (24, 8), (8, 14)]), fill=INK)
    d.polygon(p([(12, 8), (24, 4), (36, 8), (36, 11), (24, 7), (12, 11)]), fill=OUT)


def leader_rifle(size):
    """Duel leader with a carbine: one man, one chevron."""
    im, d, r, p, s = _canvas(size)
    _chevron(d, r, p)
    d.polygon(p([(3, 31), (8, 30), (8, 36), (3, 36)]), fill=INK)
    d.rectangle(r(8, 31, 32, 37), fill=INK)
    d.rectangle(r(32, 33, 41, 35), fill=INK)
    d.polygon(p([(16, 37), (21, 37), (19, 44), (14, 43)]), fill=INK)
    d.rectangle(r(11, 33, 32, 34), fill=OUT)
    return im


def leader_assault(size):
    """Assault leader: short gun and two smoke grenades in hand."""
    im, d, r, p, s = _canvas(size)
    _chevron(d, r, p)
    d.rectangle(r(3, 32, 27, 37), fill=INK)
    d.rectangle(r(27, 33, 34, 35), fill=INK)
    d.polygon(p([(11, 37), (17, 37), (15, 44), (10, 43)]), fill=INK)
    d.rectangle(r(6, 33, 27, 34), fill=OUT)
    for cx, cy, rad in ((39, 30, 3), (42, 38, 2)):
        d.ellipse(r(cx - rad, cy - rad, cx + rad, cy + rad), fill=INK)
    return im


def leader_marksman(size):
    """Marksman leader: scoped rifle, long barrel."""
    im, d, r, p, s = _canvas(size)
    _chevron(d, r, p)
    d.rectangle(r(3, 33, 30, 39), fill=INK)
    d.rectangle(r(30, 35, 45, 37), fill=INK)
    d.rectangle(r(10, 27, 24, 31), fill=INK)
    d.rectangle(r(10, 31, 12, 34), fill=INK)
    d.rectangle(r(22, 31, 24, 34), fill=INK)
    d.rectangle(r(12, 28, 22, 29), fill=OUT)
    d.rectangle(r(6, 35, 30, 36), fill=OUT)
    return im


def leader_heavy(size):
    """MG leader: light machine gun and a belt over the arm."""
    im, d, r, p, s = _canvas(size)
    _chevron(d, r, p)
    d.rectangle(r(4, 31, 30, 37), fill=INK)
    d.rectangle(r(30, 32, 44, 35), fill=INK)
    d.polygon(p([(22, 37), (24, 37), (19, 44), (17, 43)]), fill=INK)
    d.polygon(p([(23, 37), (25, 37), (29, 44), (27, 43)]), fill=INK)
    d.rectangle(r(8, 33, 28, 34), fill=OUT)
    return im


MARKS = [
    ("us_rifle", "US RIFLE", us_rifle),
    ("us_assault", "US ASSAULT", us_assault),
    ("us_heavy", "US HEAVY", us_heavy),
    ("us_recon", "US RECON", us_recon),
    ("us_at", "US ANTI-ARMOR", us_at),
    ("ins_rifle", "INS RIFLE", ins_rifle),
    ("ins_assault", "INS ASSAULT", ins_assault),
    ("ins_heavy", "INS MG", ins_heavy),
    ("ins_recon", "INS RECON", ins_recon),
    ("ins_at", "INS RPG", ins_at),
    ("armor_mrap", "ARMOR MRAP  ·  cf-armour-icons", armor_mrap),
    ("armor_light", "ARMOR LIGHT  ·  cf-armour-icons", armor_light),
    ("leader_rifle", "DUEL LEADER", leader_rifle),
    ("leader_assault", "DUEL ASSAULT", leader_assault),
    ("leader_marksman", "DUEL MARKSMAN", leader_marksman),
    ("leader_heavy", "DUEL MG", leader_heavy),
]

NOT_WRITTEN = ("armor_mrap", "armor_light")


def write_art():
    os.makedirs(OUT_ART, exist_ok=True)
    art = {}
    for name, _lab, fn in MARKS:
        im = fn(48)
        art[name] = im
        if name in NOT_WRITTEN:
            continue
        im.save(os.path.join(OUT_ART, "%s_48.png" % name))
    return art


# ---------------------------------------------------------------------------
# The sheet, in device pixels (canvas * 1.5)
# ---------------------------------------------------------------------------

S = 1.5
ROW_H = 77.6 * S
CARD_W = 640.0 * S
WELL = 56.0 * S
WELL_X = 10.0 * S
INSET = 76.0 * S


def f_(path, px):
    return ImageFont.truetype(path, int(round(px)))


def tw(font, s):
    b = font.getbbox(s)
    return b[2] - b[0]


def contrast(a, b):
    def lin(c):
        c = c / 255.0
        return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4

    def lum(c):
        return 0.2126 * lin(c[0]) + 0.7152 * lin(c[1]) + 0.0722 * lin(c[2])

    la, lb = lum(a), lum(b)
    hi, lo = max(la, lb), min(la, lb)
    return (hi + 0.05) / (lo + 0.05)


def section(d, y, num, title, sub):
    d.text((60, y), num, font=f_(FB, 26), fill=COL_AMBER)
    d.text((104, y), title, font=f_(FB, 36), fill=COL_WHITE)
    d.text((104, y + 36), sub, font=f_(FR, 24), fill=COL_MUTED)
    d.line([60, y + 72, 1340, y + 72], fill=(40, 46, 50), width=2)
    return y + 88


def well_and_mark(sheet, d, cx, cy, mark, device_px, dim=False):
    rect = (cx - WELL / 2.0, cy - WELL / 2.0, cx + WELL / 2.0, cy + WELL / 2.0)
    d.rectangle(rect, fill=WELL_FILL)
    d.rectangle(rect, outline=WELL_EDGE, width=1)
    im = mark.resize((int(device_px), int(device_px)), Image.NEAREST)
    if dim:
        lay = Image.new("RGBA", im.size, (8, 10, 13, 150))
        im = im.copy()
        im.alpha_composite(lay)
    sheet.paste(im, (int(round(cx - device_px / 2.0)), int(round(cy - device_px / 2.0))), im)


def draw_row(sheet, d, x, y, name, slot, subtitle, mark, selected=False,
             greyed=False, over=False):
    card = (x, y, x + CARD_W, y + ROW_H)
    d.rectangle(card, fill=ROW_SEL if selected else ROW_FILL,
                outline=COL_AMBER if selected else ROW_EDGE,
                width=2 if selected else 1)
    if selected:
        d.rectangle((x + 5, y + 5, x + CARD_W - 5, y + ROW_H - 5), outline=(120, 96, 55), width=1)
        d.rectangle((x, y, x + 6, y + ROW_H), fill=COL_AMBER)
    wc = (x + WELL_X + WELL / 2.0, y + ROW_H / 2.0)
    well_and_mark(sheet, d, wc[0], wc[1], mark, 48 * S, dim=greyed)
    tx = x + 16.0 * S + INSET
    d.text((tx, y + 7 * S), slot, font=f_(FS, 19 * S), fill=COL_AMBER if selected else COL_MUTED)
    d.text((tx, y + 27 * S), name, font=f_(FB, 30 * S), fill=COL_TEXT)
    d.text((tx, y + 59 * S), subtitle, font=f_(FR, 17 * S), fill=COL_MUTED)
    if greyed:
        plate = Image.new("RGBA", (int(CARD_W), int(ROW_H)), (8, 10, 13, 140))
        sheet.paste(plate, (int(x), int(y)), plate)
        d.rectangle(card, outline=ROW_EDGE, width=1)
    if over:
        d.text((card[2] - 12.0 * S - tw(f_(FB, 14 * S), "OVER BUDGET"), y + 5 * S),
               "OVER BUDGET", font=f_(FB, 14 * S), fill=COL_BAD)


def main():
    art = write_art()
    sheet = Image.new("RGB", (1400, 2560), BG)
    d = ImageDraw.Draw(sheet)

    d.text((60, 40), "CF DEPLOY PICKER  ·  SLOT MARKS, PART 2", font=f_(FB, 44), fill=COL_WHITE)
    d.text((60, 100), "The 16 picker ids with no picture. Branch freebuff/art/cf-slot-icons, "
                      "base cf-next 84af033. Art only.", font=f_(FR, 25), fill=COL_MUTED)
    d.text((60, 136), "Canvas 1600 x 720 on a 2400 x 1080 phone (x1.5). Mark 48 canvas in a "
                      "56 well, both from cf_art_hooks.gd.", font=f_(FR, 25), fill=COL_MUTED)
    d.line([60, 178, 1340, 178], fill=(40, 46, 50), width=2)

    # 01 - every mark, magnified
    y = section(d, 190, "01", "THE SIXTEEN MARKS, AT 4X",
                "48 native, two colours: outline #14181a, ink #e8f0f6, transparent ground.")
    cell_w, cell_h = 310, 238
    for i, (name, lab, _fn) in enumerate(MARKS):
        cx = 55 + (i % 4) * cell_w
        cy = y + (i // 4) * cell_h
        d.rectangle((cx, cy, cx + cell_w - 16, cy + cell_h - 16), fill=CARD, outline=(48, 52, 56), width=1)
        im = art[name].resize((160, 160), Image.NEAREST)
        sheet.paste(im, (cx + 18, cy + 12), im)
        d.text((cx + 18, cy + 176), lab, font=f_(FB, 20), fill=COL_AMBER)
        bb = art[name].getbbox()
        n = sum(1 for v in art[name].split()[3].getdata() if v > 0)
        d.text((cx + 18, cy + 202),
               "ink %d,%d to %d,%d  ·  %d x %d px  ·  %d px" % (
                   bb[0], bb[1], bb[2] - 1, bb[3] - 1, bb[2] - bb[0], bb[3] - bb[1], n),
               font=f_(FR, 17), fill=COL_MUTED)

    y += 4 * cell_h + 10

    # 02 - true size rows, one per row state
    y = section(d, y, "02", "TRUE SIZE ROWS, EVERY STATE",
                "Row 77.6 canvas = 116.4 device. The mark is the only new thing in the row.")
    rows = [
        ("US RIFLE SQUAD", "SLOT 1  ·  ALPHA SQUAD", "6 soldiers", art["us_rifle"], dict()),
        ("INS MG CELL", "SLOT 2  ·  CELL 2", "8 soldiers", art["ins_heavy"], dict(selected=True)),
        ("INS RPG CELL", "SLOT 3  ·  CELL 3", "8 soldiers", art["ins_at"], dict(over=True)),
        ("ARMOR  ·  ONE MRAP", "SLOT 5  ·  ARMOR", "1 vehicle  ·  MRAP", art["armor_mrap"], dict(greyed=True)),
    ]
    for name, slot, sub, mark, state in rows:
        draw_row(sheet, d, 69, y, name, slot, sub, mark, **state)
        y += ROW_H + 8
    y += 14

    # 03 - the measured table
    y = section(d, y, "03", "MEASURED, AND THE CONTRAST NUMBERS",
                "Ink against the well, the row, the selected row and the greyed row.")
    heads = ("SLOT", "FILE  ·  48 NATIVE", "INK BOX", "INK PX", "WELL", "ROW", "SEL", "GREY")
    xs = (58, 300, 640, 830, 940, 1030, 1120, 1210)
    for i, h in enumerate(heads):
        d.text((xs[i], y), h, font=f_(FS, 20), fill=COL_AMBER)
    y += 30
    sel_bg = tuple(int(v) for v in (0.085 * 255, 0.105 * 255, 0.12 * 255))
    grey_bg = tuple(int(v * 0.45 + g * 0.55) for v, g in ((15, GREY_PLATE[0]), (20, GREY_PLATE[1]),
                                                          (24, GREY_PLATE[2])))
    dim_ink = tuple(int(c * (1 - 150 / 255.0) + g * (150 / 255.0))
                    for c, g in zip(INK[:3], GREY_PLATE))
    for i, (name, lab, _fn) in enumerate(MARKS):
        im = art[name]
        bb = im.getbbox()
        n = sum(1 for v in im.split()[3].getdata() if v > 0)
        row_y = y + i * 25
        if i % 2 == 0:
            d.rectangle((52, row_y - 3, 1348, row_y + 21), fill=(16, 20, 24))
        d.text((xs[0], row_y), lab, font=f_(FB, 19), fill=COL_TEXT)
        fname = "%s_48.png" % name if name not in NOT_WRITTEN else "marks/%s_48.png" % (
            "mrap" if name == "armor_mrap" else "light_armour")
        d.text((xs[1], row_y), "art/cfsquadsheet/slots/" + fname if name not in NOT_WRITTEN else fname,
               font=f_(FR, 17), fill=COL_MUTED)
        d.text((xs[2], row_y), "%d,%d to %d,%d" % (bb[0], bb[1], bb[2] - 1, bb[3] - 1),
               font=f_(FR, 17), fill=COL_MUTED)
        d.text((xs[3], row_y), "%d" % n, font=f_(FR, 17), fill=COL_MUTED)
        for j, bgc in enumerate((WELL_FILL, ROW_FILL, sel_bg, grey_bg)):
            ink = INK[:3] if j < 3 else dim_ink
            d.text((xs[4 + j], row_y), "%.1f" % contrast(ink, bgc), font=f_(FR, 17),
                   fill=COL_MUTED)
    y += len(MARKS) * 25 + 12
    print("last y", y)

    # 04 - what the code needs
    y = section(d, y, "04", "WHAT THE HOOK NEEDS",
                "Art only: the code side is one entry per option id in CFArtHooks.SQUAD_MARK_ART.")
    lines = [
        "SQUAD_MARK_ART is keyed on the option id and both sides share five ids, so the hook needs a side key too.",
        "No _32 variant: no hook reads a 32 path for squad marks, and the compact row is 48 canvas tall.",
        "The two armour marks stay on freebuff/art/cf-armour-icons. This branch does not copy them.",
    ]
    for i, line in enumerate(lines):
        d.text((60, y + i * 24), line, font=f_(FR, 21), fill=COL_MUTED)

    os.makedirs(os.path.dirname(OUT_SHEET), exist_ok=True)
    sheet.save(OUT_SHEET)
    print("wrote", OUT_SHEET, os.path.getsize(OUT_SHEET), "bytes")


COL_GOOD_ = COL_MUTED

if __name__ == "__main__":
    main()
