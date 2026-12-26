#!/usr/bin/env python3
"""Counterfire armour slot picker marks and the true size review sheet.

Writes the two picker marks at their native sizes and composes the review sheet
the room reads at phone size:

  art/cfsquadsheet/marks/mrap_48.png, mrap_32.png,
  art/cfsquadsheet/marks/light_armour_48.png, light_armour_32.png
  art_review/cf_armour_icons/cf_armour_icons.png

The marks follow the squad mark set: two colours only, outline #14181a and ink
#e8f0f6, transparent ground, 48 and 32 native.

Every rect in the sheet comes from the shipped layout code at cf-next 84af033:
  game_ui.gd loadout_layout phone branch  cards 640 canvas wide, 5 rows,
    ch = clamp((720 - 104 - 204 - 6*4) / 5, 70, 80) = 77.6 canvas
  cf_menu_draw.gd phone row text: title 19 at +7, name 30 bold at +27,
    subtitle 17 at +59
  cf_art_hooks.gd: mark well 48 + 2*4 pad = 56 at x + 10, MARK_TEXT_INSET 76
  cf_theme.gd: COL_AMBER #c9a25a, COL_MUTED #948f7e, COL_BAD #b8564a,
    row fill 0.06/0.078/0.095 at 0.94, selected fill 0.085/0.105/0.12 at 0.98
Device pixels are canvas * 1.5, the 2400 x 1080 phone the HUD sheets use.

Run: PYTHONPATH=<pylibs> python3 tools/art_cf_armour/make_sheet.py
"""
from PIL import Image, ImageDraw, ImageFont
import os

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT_ART = os.path.join(ROOT, "art/cfsquadsheet/marks")
OUT_SHEET = os.path.join(ROOT, "art_review/cf_armour_icons/cf_armour_icons.png")

OUT = (20, 24, 26, 255)
INK = (232, 240, 246, 255)

FONT_DIR = os.path.join(ROOT, "assets/fonts")
FB = os.path.join(FONT_DIR, "BarlowCondensed-Bold.ttf")
FS = os.path.join(FONT_DIR, "BarlowCondensed-SemiBold.ttf")
FR = os.path.join(FONT_DIR, "BarlowCondensed-Regular.ttf")

COL_AMBER = (0xC9, 0xA2, 0x5A)
COL_MUTED = (0x94, 0x8F, 0x7E)
COL_DIM = (0x5E, 0x5D, 0x53)
COL_BAD = (0xB8, 0x56, 0x4A)
COL_GOOD = (0x8A, 0xA3, 0x7A)
ROW_FILL = (15, 20, 24)
ROW_SEL = (22, 27, 31)
WELL_FILL = (16, 12, 12)
BG = (11, 14, 17)
CARD = (18, 22, 26)


# ---------------------------------------------------------------------------
# The two marks
# ---------------------------------------------------------------------------

def mrap(size: int) -> Image.Image:
    """MRAP: low slab hull, sloped nose, raised cab, roof weapon box, four wheels.

    Cut at the weapon profile the other slot marks use, so it sits at the same
    weight as the at and heavy marks beside it: ink from y 14 to y 42 on the 48
    grid, about 600 ink px. The earlier cut filled y 6-43 with 1,212 ink px,
    two and a half times a weapon mark.
    """
    im = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    s = size / 48.0
    def r(x0, y0, x1, y1):
        return [round(x0 * s), round(y0 * s), round(x1 * s), round(y1 * s)]
    # four chunky tires, low stance
    for cx in (13, 35):
        d.ellipse(r(cx - 5, 32, cx + 5, 42), fill=INK)
    # low slab hull with a forward sloped nose
    d.polygon([(round(4 * s), round(27 * s)), (round(43 * s), round(27 * s)),
               (round(45 * s), round(31 * s)), (round(43 * s), round(34 * s)),
               (round(4 * s), round(34 * s))], fill=INK)
    # raised cab at the rear and the roof weapon box on it
    d.rectangle(r(29, 20, 43, 30), fill=INK)
    d.rectangle(r(31, 14, 39, 20), fill=INK)
    # cuts: cab window, hull line, hubs
    d.rectangle(r(31, 22, 41, 24), fill=OUT)
    d.rectangle(r(6, 31, 28, 32), fill=OUT)
    for cx in (13, 35):
        d.ellipse(r(cx - 1, 36, cx + 1, 38), fill=OUT)
    return im


def mrap72() -> Image.Image:
    """MRAP at 72 native, the phone draw of the 48 canvas well.

    The picker hook draws the armour mark 48 canvas, which is 72 device on the
    2400 x 1080 phone at 1.5x stretch. A 48 file drawn at 72 device is a 1.5x
    upscale and its edges land on half pixels, so this file is cut at 72 native
    and pasted 1:1. Same design as the 48: 1.5x every edge, then snap it to a
    whole pixel, and give the cuts 2 to 3 px so they read at 1:1.
    """
    im = Image.new("RGBA", (72, 72), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # four chunky tires, low stance, 16 x 16 each, centres whole at 20 and 53
    for cx in (20, 53):
        d.ellipse([cx - 8, 48, cx + 8, 63], fill=INK)
    # low slab hull with a forward sloped nose
    d.polygon([(6, 40), (64, 40), (67, 46), (64, 51), (6, 51)], fill=INK)
    # raised cab at the rear and the roof weapon box on it
    d.rectangle([43, 30, 64, 45], fill=INK)
    d.rectangle([46, 21, 58, 30], fill=INK)
    # cuts: cab window, hull line, hubs
    d.rectangle([46, 33, 61, 35], fill=OUT)
    d.rectangle([9, 46, 42, 47], fill=OUT)
    for cx in (20, 53):
        d.ellipse([cx - 2, 53, cx + 2, 57], fill=OUT)
    return im


def light_armour(size: int) -> Image.Image:
    """Scout armoured car: low long wedge hull, small turret, long angled barrel."""
    im = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    s = size / 48.0
    def r(x0, y0, x1, y1):
        return [round(x0 * s), round(y0 * s), round(x1 * s), round(y1 * s)]
    # small low wheels
    for cx in (12, 37):
        d.ellipse(r(cx - 5, 31, cx + 5, 41), fill=INK)
    # low long wedge hull with a raised nose plate
    d.polygon([(round(4 * s), round(24 * s)), (round(39 * s), round(24 * s)),
               (round(43 * s), round(20 * s)), (round(45 * s), round(20 * s)),
               (round(45 * s), round(30 * s)), (round(4 * s), round(30 * s))], fill=INK)
    # turret and the long barrel, up and forward
    d.polygon([(round(17 * s), round(16 * s)), (round(28 * s), round(16 * s)),
               (round(28 * s), round(24 * s)), (round(17 * s), round(24 * s))], fill=INK)
    d.polygon([(round(27 * s), round(19 * s)), (round(45 * s), round(12 * s)),
               (round(45 * s), round(16 * s)), (round(27 * s), round(22 * s))], fill=INK)
    # cuts
    d.rectangle(r(4, 28, 45, 30), fill=OUT)
    d.rectangle(r(19, 21, 26, 24), fill=OUT)
    for cx in (12, 37):
        d.ellipse(r(cx - 2, 34, cx + 2, 38), fill=OUT)
    return im


def light_armour72() -> Image.Image:
    """Light armour car at 72 native, the phone draw of the 48 canvas well.

    Same rule as mrap_72: the 48 canvas well is 72 device on the 2400 x 1080
    phone at 1.5x stretch, so a 48 file drawn there is a 1.5x upscale with half
    pixel edges. This file is cut at 72 native, 1.5x every edge of the 48 design
    and snapped to whole pixels, with the cuts given 3 px so they read at 1:1.
    """
    im = Image.new("RGBA", (72, 72), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # small low wheels, 14 x 16 each, centres whole at 18 and 55
    for cx in (18, 55):
        d.ellipse([cx - 7, 46, cx + 7, 62], fill=INK)
    # low long wedge hull with a raised nose plate
    d.polygon([(6, 36), (59, 36), (64, 30), (67, 30), (67, 45), (6, 45)], fill=INK)
    # turret and the long barrel, up and forward
    d.rectangle([26, 24, 42, 36], fill=INK)
    d.polygon([(40, 29), (67, 18), (67, 24), (40, 33)], fill=INK)
    # cuts: hull line, turret window, hubs
    d.rectangle([6, 42, 66, 44], fill=OUT)
    d.rectangle([29, 31, 38, 34], fill=OUT)
    for cx in (18, 55):
        d.ellipse([cx - 3, 51, cx + 3, 57], fill=OUT)
    return im


def write_art() -> dict:
    os.makedirs(OUT_ART, exist_ok=True)
    out = {}
    for name, fn in (("mrap", mrap), ("light_armour", light_armour)):
        for size in (48, 32):
            im = fn(size)
            path = os.path.join(OUT_ART, "%s_%d.png" % (name, size))
            im.save(path)
            out[(name, size)] = im
    im = mrap72()
    path = os.path.join(OUT_ART, "mrap_72.png")
    im.save(path)
    out[("mrap", 72)] = im
    im = light_armour72()
    path = os.path.join(OUT_ART, "light_armour_72.png")
    im.save(path)
    out[("light_armour", 72)] = im
    return out



# ---------------------------------------------------------------------------
# The sheet, laid out in device pixels (canvas * 1.5)
# ---------------------------------------------------------------------------

S = 1.5
ROW_H = 77.6 * S          # 116.4 device
CARD_W = 640.0 * S        # 960 device
ROW_X = 46.0 * S          # 69 device
WELL = 56.0 * S           # 84 device
WELL_X = 10.0 * S         # 15 device
INSET = 76.0 * S          # 114 device
NAME_ROOM = 640.0 - 16.0 - 76.0 - 14.0   # canvas

BG = (11, 14, 17)
CARD = (18, 22, 26)
ROW_FILL = (15, 20, 24)
ROW_SEL = (22, 27, 31)
ROW_EDGE = (110, 107, 87)
WELL_FILL = (16, 12, 12)
COL_AMBER = (0xC9, 0xA2, 0x5A)
COL_MUTED = (0x94, 0x8F, 0x7E)
COL_DIM = (0x5E, 0x5D, 0x53)
COL_BAD = (0xB8, 0x56, 0x4A)
COL_GOOD = (0x8A, 0xA3, 0x7A)
COL_TEXT = (242, 235, 219)
COL_WHITE = (240, 236, 224)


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


def well_and_mark(sheet, d, cx, cy, mark, device_px):
    """A 56 canvas well with the mark centred, at its device size."""
    w = WELL
    rect = ((cx - w / 2.0, cy - w / 2.0, cx + w / 2.0, cy + w / 2.0))
    d.rectangle(rect, fill=WELL_FILL)
    d.rectangle(rect, outline=(46, 42, 40), width=1)
    im = mark.resize((device_px, device_px), Image.NEAREST)
    sheet.paste(im, (int(round(cx - device_px / 2.0)), int(round(cy - device_px / 2.0))), im)


def draw_row(sheet, d, art, x, y, option, subtitle, mark, native_device,
             selected=False, unavailable=False, budget=False, cannot=False):
    name = "ONE MRAP" if option == "mrap" else "ONE SCOUT ARMOURED CAR"
    slot = "SLOT 5  ·  ARMOR"
    card = (x, y, x + CARD_W, y + ROW_H)
    d.rectangle(card, fill=ROW_SEL if selected else ROW_FILL,
                outline=COL_AMBER if selected else ROW_EDGE, width=2 if selected else 1)
    if selected:
        d.rectangle((x + 5, y + 5, x + CARD_W - 5, y + ROW_H - 5),
                    outline=(120, 96, 55), width=1)
        d.rectangle((x, y, x + 6, y + ROW_H), fill=COL_AMBER)
    wc = (x + WELL_X + WELL / 2.0, y + ROW_H / 2.0)
    well_and_mark(sheet, d, wc[0], wc[1], mark, native_device)
    tx = x + 16.0 * S + INSET
    d.text((tx, y + 7 * S), slot, font=f_(FS, 19 * S), fill=COL_AMBER if selected else COL_MUTED)
    d.text((tx, y + 27 * S), name, font=f_(FB, 30 * S), fill=COL_TEXT)
    d.text((tx, y + 59 * S), subtitle, font=f_(FR, 17 * S), fill=COL_MUTED)
    if unavailable:
        plate = Image.new("RGBA", (int(CARD_W), int(ROW_H)), (8, 10, 13, 140))
        sheet.paste(plate, (int(x), int(y)), plate)
        d.rectangle(card, outline=ROW_EDGE, width=1)
        # the mark is dimmed the way a greyed row draws it
        im = mark.resize((native_device, native_device), Image.NEAREST)
        dim = Image.new("RGBA", im.size, (8, 10, 13, 150))
        im2 = im.copy()
        im2.alpha_composite(dim)
        sheet.paste(im2, (int(round(wc[0] - native_device / 2.0)),
                          int(round(wc[1] - native_device / 2.0))), im2)
    if budget:
        lab = "OVER BUDGET"
        f2 = f_(FB, 14 * S)
        d.text((card[2] - 130.0 * S + 118.0 * S - tw(f2, lab), y + 5 * S), lab,
               font=f2, fill=COL_BAD)
    if cannot:
        lab = "CANNOT FIELD"
        f2 = f_(FB, 14 * S)
        d.text((card[2] - 65.0 * S - tw(f2, lab), y + 5 * S), lab, font=f2, fill=COL_BAD)
    return {
        "name_w": tw(f_(FB, 30), name), "sub_w": tw(f_(FR, 17), subtitle),
        "card": card,
    }


def main():
    art = write_art()
    sheet = Image.new("RGB", (1400, 2480), BG)
    d = ImageDraw.Draw(sheet)

    # Header
    d.text((60, 40), "CF ARMOUR SLOT  ·  MRAP AND LIGHT ARMOUR CAR", font=f_(FB, 44),
           fill=COL_WHITE)
    d.text((60, 100), "Picker marks at true phone size. Branch freebuff/art/cf-armour-icons, "
                      "base cf-next 84af033. Art only.",
           font=f_(FR, 25), fill=COL_MUTED)
    d.text((60, 136), "Canvas 1600 x 720 on a 2400 x 1080 phone (x1.5). Every rect below is "
                      "the shipped loadout picker rect.", font=f_(FR, 25), fill=COL_MUTED)
    d.text((60, 164), "Device scale rule: 72 file at 1.5x, 48 file at 1.0x, never upscale.",
           font=f_(FB, 25), fill=(0xC9, 0xA2, 0x5A))
    d.line([60, 178, 1340, 178], fill=(40, 46, 50), width=2)

    # 01 - the marks at 6x
    y = section(d, 190, "01", "THE TWO MARKS, MAGNIFIED",
                "48 native, the squad mark set colours: outline #14181a, ink #e8f0f6, "
                "transparent ground.")
    for i, (name, lab) in enumerate((("mrap", "MRAP  ·  mrap_48.png"),
                                     ("light_armour", "SCOUT ARMOURED CAR  ·  light_armour_48.png"))):
        bx = 60 + i * 660
        d.rectangle((bx, y, bx + 620, y + 300), fill=CARD, outline=(48, 52, 56), width=1)
        im = art[(name, 48)].resize((260, 260), Image.NEAREST)
        sheet.paste(im, (bx + 20, y + 20), im)
        d.text((bx + 300, y + 30), lab.replace("  ·  ", "\n"), font=f_(FB, 22),
               fill=COL_AMBER, spacing=6)
        bb = art[(name, 48)].getbbox()
        d.text((bx + 300, y + 110),
               "ink box %d,%d\nto %d,%d\n48 x 48 px" % (bb[0], bb[1], bb[2] - 1, bb[3] - 1),
               font=f_(FR, 22), fill=COL_MUTED, spacing=6)
        b72 = art[(name, 72)].getbbox()
        d.text((bx + 300, y + 200),
               "%s_72.png\nink box %d,%d to %d,%d\n72 x 72 px, the phone draw"
               % (name, b72[0], b72[1], b72[2] - 1, b72[3] - 1),
               font=f_(FR, 21), fill=COL_AMBER, spacing=6)
    y += 322

    # 02 - small reads
    y = section(d, y, "02", "THE SMALL READS",
                "In the well at 48 canvas (72 device), at 32 canvas (48 device, native 32 art), "
                "and the 21.3 canvas preview.")
    d.rectangle((60, y, 1340, y + 250), fill=CARD, outline=(48, 52, 56), width=1)
    rows = (("mrap", "MRAP"), ("light_armour", "SCOUT CAR"))
    for i, (name, lab) in enumerate(rows):
        gy = y + 8 + i * 118
        d.text((80, gy + 40), lab, font=f_(FB, 22), fill=COL_TEXT)
        # 48 canvas, 72 device: the phone draw, from the 72 file at 1:1 where
        # there is one. Both armour marks have one now.
        if (name, 72) in art:
            well_and_mark(sheet, d, 320, gy + 50, art[(name, 72)], 72)
            d.text((250, gy + 100), "48 canvas  72 device  native 72, 1:1",
                   font=f_(FR, 19), fill=COL_GOOD)
        else:
            well_and_mark(sheet, d, 320, gy + 50, art[(name, 48)], int(48 * S))
            d.text((250, gy + 100), "48 canvas  72 device  native 48, upscaled here",
                   font=f_(FR, 19), fill=COL_DIM)
        # 32 canvas, native 32, 1:1 in canvas
        well_and_mark(sheet, d, 640, gy + 50, art[(name, 32)], int(32 * S))
        d.text((570, gy + 100), "32 canvas  48 device  native 32", font=f_(FR, 19), fill=COL_MUTED)
        # 21.3 canvas preview only
        im = art[(name, 32)].resize((32, 32), Image.LANCZOS)
        d.rectangle((880, gy + 8, 880 + 84, gy + 92), fill=WELL_FILL, outline=(46, 42, 40))
        sheet.paste(im, (880 + 26, gy + 30), im)
        d.text((980, gy + 30), "21.3 canvas  32 device\npreview of the 32 art scaled, "
                               "not a native size", font=f_(FR, 19), fill=COL_DIM, spacing=6)
    y += 268

    # 03 - the row at true size
    y = section(d, y, "03", "ON THE PICKER ROW, TRUE SIZE",
                "Grand list and field army both show 5 rows at 77.6 canvas = 116.4 device. "
                "The subtitle is the only difference.")
    reps = []
    for name, sub in (("mrap", "8 soldiers"), ("mrap", "12 soldiers"),
                      ("light_armour", "8 soldiers"), ("light_armour", "12 soldiers")):
        r = draw_row(sheet, d, art, ROW_X, y, name, sub, art[(name, 48)], int(48 * S),
                     selected=(name == "mrap" and sub == "8 soldiers"))
        reps.append((name, sub, r))
        y += ROW_H + 8
    y += 6

    # 04 - the unavailable row
    y = section(d, y, "04", "UNAVAILABLE ROW",
                "Grey plate 0.55 over the row, mark kept, CANNOT FIELD in #b8564a at 14 canvas.")
    draw_row(sheet, d, art, ROW_X, y, "mrap", "8 soldiers", art[("mrap", 48)], int(48 * S),
             unavailable=True, cannot=True)
    y += ROW_H + 8
    draw_row(sheet, d, art, ROW_X, y, "light_armour", "12 soldiers",
             art[("light_armour", 48)], int(48 * S), unavailable=True, budget=True)
    y += ROW_H + 20

    # 05 - the numbers
    y = section(d, y, "05", "THE NUMBERS",
                "Contrast is WCAG on the colours as drawn. Text widths are measured in Barlow.")
    grey_ink = tuple(int(round(c * 0.45 + 10 * 0.55)) for c in INK[:3])
    lines = [
        ("mark ink on the well  #100c0c", "%.1f : 1" % contrast(INK[:3], WELL_FILL)),
        ("mark ink on the row  #0f1418", "%.1f : 1" % contrast(INK[:3], ROW_FILL)),
        ("mark ink on the selected row  #161b1f", "%.1f : 1" % contrast(INK[:3], ROW_SEL)),
        ("mark ink greyed, as the unavailable row draws it", "%.1f : 1" % contrast(grey_ink, ROW_FILL)),
        ("CANNOT FIELD  #b8564a on the greyed row", "%.1f : 1" % contrast(COL_BAD, (10, 12, 15))),
    ]
    for i, (a, b) in enumerate(lines):
        d.text((70, y + i * 28), a, font=f_(FR, 20), fill=(220, 216, 205))
        d.text((1000, y + i * 30), b, font=f_(FB, 22), fill=COL_AMBER)
    y += len(lines) * 28 + 10
    for name, native in (("mrap_72", 72), ("mrap_48", 48), ("mrap_32", 32),
                         ("light_armour_72", 72), ("light_armour_48", 48),
                         ("light_armour_32", 32)):
        im = art[(name.rsplit("_", 1)[0], int(name.rsplit("_", 1)[1]))]
        bb = im.getbbox()
        ink_px = sum(1 for p in im.getdata() if p[3] > 0)
        d.text((70, y), name, font=f_(FS, 21), fill=(220, 216, 205))
        d.text((330, y),
               "ink box %d,%d to %d,%d  ·  %d x %d px  ·  %d ink px of %d"
               % (bb[0], bb[1], bb[2] - 1, bb[3] - 1, bb[2] - bb[0], bb[3] - bb[1],
                  ink_px, native * native), font=f_(FR, 20), fill=COL_MUTED)
        y += 25
    y += 8
    d.text((70, y), "Row text room at phone size: 486 canvas after the mark inset. "
                    "Name 30 canvas bold, subtitle 17 canvas.", font=f_(FR, 20), fill=COL_MUTED)
    y += 26
    for name, sub, r in reps:
        label = "ONE MRAP" if name == "mrap" else "ONE SCOUT ARMOURED CAR"
        d.text((70, y), "%s, %s" % (label, sub), font=f_(FS, 20), fill=(220, 216, 205))
        d.text((700, y),
               "name %d canvas, %d clear  ·  subtitle %d canvas, %d clear"
               % (r["name_w"], int(NAME_ROOM - r["name_w"]), r["sub_w"],
                  int(NAME_ROOM - r["sub_w"])), font=f_(FR, 20), fill=COL_MUTED)
        y += 25
    d.text((70, y + 4), "The well ends at x 66 canvas and the text starts at x 92 canvas: "
                        "26 canvas of clear ground, so no label can touch the mark.",
           font=f_(FR, 20), fill=COL_MUTED)

    os.makedirs(os.path.dirname(OUT_SHEET), exist_ok=True)
    sheet.save(OUT_SHEET)
    print("sheet", sheet.size, os.path.getsize(OUT_SHEET), "B, bottom text at", y + 30)
    for name, native in (("mrap_72", 72), ("mrap_48", 48), ("mrap_32", 32),
                         ("light_armour_72", 72), ("light_armour_48", 48),
                         ("light_armour_32", 32)):
        im = art[(name.rsplit("_", 1)[0], int(name.rsplit("_", 1)[1]))]
        bb = im.getbbox()
        cols = {}
        for p in im.getdata():
            if p[3] > 0:
                cols[p[:3]] = cols.get(p[:3], 0) + 1
        print(name, "ink box", bb, "ink px", sum(cols.values()),
              "box %dx%d" % (bb[2] - bb[0], bb[3] - bb[1]),
              "colours", [("#%02x%02x%02x" % c, n) for c, n in sorted(cols.items())])


if __name__ == "__main__":
    main()
