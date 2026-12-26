#!/usr/bin/env python3
"""Counterfire rank medals at their two real sizes: 21 and 32.

buffy's job at room 3294: the phone roster row draws the rank medal from a 64 px
cell of art/ui/icons/rank_medals.png at size min(21.3, row_h - 10) canvas, so the
phone scales a 64 file down to 21.3 canvas = 32 device. No native art existed at 21
or 32. This makes it: four ranks, each as a real 21x21 file and a real 32x32 file,
each drawn on its own grid, never scaled from the other.

RULE, pick by device scale: the 32 file is exact at 1.5x (21.33 canvas = 32
device) and the 21 file is exact at 1.0x (21 canvas). Never upscale a 21 file to
32 device. The hook picks one; both files stay on the branch.

What is in a file: ink #e8f0f6 on the transparent ground, and outline #14181a only
where it separates two ink shapes (the gap between stacked chevrons). Those are the
two colours of the mark set, so no new colour enters the art.

Ranks made here are the four the roster can draw on a phone row:
  private  (PFC)               one chevron
  corporal (CPL and SPC)       two chevrons
  sergeant (SGT)               three chevrons
  officer  (EMIR)              a star
_rank_key in ui/game_ui.gd also maps SSG to staff_sergeant, but no squad in
data/factions.gd carries that rank, so the staff bar is not drawn.

Run: PYTHONPATH=<pylibs> python3 tools/art_cf_rankmedal/make_sheet.py
"""
from PIL import Image, ImageDraw, ImageFont
import math
import os

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT_ART = os.path.join(ROOT, "art/cfsquadsheet/ranks")
OUT_SHEET = os.path.join(ROOT, "art_review/cf_rank_medals/cf_rank_medals.png")

INK = (232, 240, 246, 255)
LINE = (20, 24, 26, 255)

FONT_DIR = os.path.join(ROOT, "assets/fonts")
FB = os.path.join(FONT_DIR, "BarlowCondensed-Bold.ttf")
FS = os.path.join(FONT_DIR, "BarlowCondensed-SemiBold.ttf")
FR = os.path.join(FONT_DIR, "BarlowCondensed-Regular.ttf")

# The roster row grounds, from ui/cf_roster_draw.gd: even row, odd row, panel.
ROW_A = (18, 24, 31)
ROW_B = (15, 20, 27)
PANEL = (10, 15, 20)

RANKS = ["private", "corporal", "sergeant", "officer"]
SIZES = [21, 32]

# One chevron geometry per grid, shared by all three chevron ranks so the arm
# width, slope and thickness are the same from private to sergeant.
#   hw half width in px, d rows an arm drops, t rows thick, g gap rows between
#   two chevrons at the centre column (the arms are parallel, so the gap is the
#   same at every column).
GEO = {
    21: {"hw": 5, "d": 3, "t": 2, "g": 2},
    32: {"hw": 8, "d": 5, "t": 3, "g": 2},
}
SS = 8  # supersample factor for the star only


def raster_star(n):
    """The officer star on the n grid, cut from an SS-times render at 50%."""
    r = 9.0 if n == 21 else 14.0
    cx = n / 2.0
    cy = n / 2.0 + 0.5 * (r - r * math.cos(math.radians(36)))
    rin = r * 0.42
    pts = []
    for i in range(10):
        rr = r if i % 2 == 0 else rin
        a = math.radians(-90 + i * 36)
        pts.append((cx + rr * math.cos(a), cy + rr * math.sin(a)))
    big = Image.new("L", (n * SS, n * SS), 0)
    ImageDraw.Draw(big).polygon([(x * SS, y * SS) for x, y in pts], fill=255)
    small = big.resize((n, n), Image.BOX)
    out = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    px = out.load()
    for y in range(n):
        for x in range(n):
            if small.getpixel((x, y)) >= 128:
                px[x, y] = INK
    return out


def rank_art(n, rank):
    if rank == "officer":
        return raster_star(n)
    count = {"private": 1, "corporal": 2, "sergeant": 3}[rank]
    geo = GEO[n]
    hw, d, t, g = geo["hw"], geo["d"], geo["t"], geo["g"]
    cx = (n - 1) // 2
    step = d + t + g
    total = d + t + (count - 1) * step
    top = (n - total) // 2
    im = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    px = im.load()
    for i in range(count):
        ay = top + i * step
        for x in range(cx - hw, cx + hw + 1):
            dx = abs(x - cx)
            ytop = ay + int(round(d * dx / float(hw)))
            for y in range(ytop, ytop + t):
                px[x, y] = INK
    # The divider: the gap rows between two chevrons at every column that carries
    # ink, painted in the outline colour of the set. Never a rim.
    for i in range(count - 1):
        for x in range(cx - hw, cx + hw + 1):
            dx = abs(x - cx)
            off = int(round(d * dx / float(hw)))
            y0 = top + i * step + off + t
            y1 = top + (i + 1) * step + off
            for y in range(y0, y1):
                px[x, y] = LINE
    return im


def ink_box(im):
    b = im.getbbox()
    if b is None:
        return "none"
    return "%d,%d-%d,%d" % (b[0], b[1], b[2] - 1, b[3] - 1)


def counts(im):
    ink = out = 0
    for px in im.getdata():
        if px[3] == 0:
            continue
        if px[:3] == INK[:3]:
            ink += 1
        else:
            out += 1
    return ink, out


def lin(c):
    c = c / 255.0
    return c / 12.92 if c <= 0.03928 else ((c + 0.055) / 1.055) ** 2.4


def lum(rgb):
    return 0.2126 * lin(rgb[0]) + 0.7152 * lin(rgb[1]) + 0.0722 * lin(rgb[2])


def cr(a, b):
    la, lb = lum(a), lum(b)
    hi, lo = max(la, lb), min(la, lb)
    return (hi + 0.05) / (lo + 0.05)


def main():
    os.makedirs(OUT_ART, exist_ok=True)
    os.makedirs(os.path.dirname(OUT_SHEET), exist_ok=True)
    report = []
    arts = {}
    for rank in RANKS:
        for n in SIZES:
            im = rank_art(n, rank)
            arts[(rank, n)] = im
            im.save(os.path.join(OUT_ART, "%s_%d.png" % (rank, n)))
            ink, out = counts(im)
            report.append((rank, n, ink_box(im), ink, out))
            print("%-9s %2d  box %-12s ink %3d outline %3d" % (rank, n, ink_box(im), ink, out))

    # ---- the sheet -------------------------------------------------------
    W = 1400
    f_t = ImageFont.truetype(FB, 40)
    f_s = ImageFont.truetype(FS, 26)
    f_r = ImageFont.truetype(FR, 22)
    f_sm = ImageFont.truetype(FR, 19)

    Z = 7
    cell21 = 21 * Z + 24
    cell32 = 32 * Z + 24
    cellph = 140
    row_h = max(cell21, cell32, cellph) + 80
    H = 250 + len(RANKS) * row_h + 80 + 40 + len(report) * 26 + 150
    im = Image.new("RGB", (W, H), (11, 14, 17))
    d = ImageDraw.Draw(im)
    d.text((40, 30), "CF RANK MEDALS: 21 AND 32 NATIVE", font=f_t, fill=(242, 235, 219))
    d.text((40, 84), "Four ranks, each drawn on its own grid. Ink #e8f0f6, outline #14181a only in the gaps between chevrons.",
           font=f_r, fill=(190, 186, 175))
    d.text((40, 112), "Today the phone draws a 64 px cell of art/ui/icons/rank_medals.png at 21.3 canvas = 32 device.",
           font=f_r, fill=(190, 186, 175))
    d.text((40, 140), "Every tile below sits on the roster row ground (18, 24, 31).", font=f_r, fill=(190, 186, 175))
    d.text((40, 168), "RULE, pick by device scale: 32 file at 1.5x (21.33 canvas = 32 device), 21 file at 1.0x (21 canvas).",
           font=f_s, fill=(201, 162, 90))
    d.text((40, 198), "Never upscale: a 21 file at 1.5x is a 1.5x blow up, and that is the rule the hook pass reads here.",
           font=f_r, fill=(190, 186, 175))

    y = 250
    for rank in RANKS:
        d.text((40, y), rank.upper(), font=f_s, fill=(201, 162, 90))
        x = 40
        for n, z, label in ((21, Z, "21 native at %dx" % Z), (32, Z, "32 native at %dx" % Z)):
            art = arts[(rank, n)]
            box = n * z + 24
            d.rectangle([x, y + 40, x + box, y + 40 + box], fill=ROW_A)
            big = art.resize((n * z, n * z), Image.NEAREST)
            im.paste(big, (x + 12, y + 40 + 12), big)
            d.text((x, y + 40 + box + 8), label, font=f_sm, fill=(148, 143, 126))
            x += box + 24
        # Phone size: the 21 file at 21.3 canvas = 32 device, shown 4x (128 px).
        d.rectangle([x, y + 40, x + cellph, y + 40 + cellph], fill=ROW_A)
        big = arts[(rank, 21)].resize((96, 96), Image.NEAREST)
        im.paste(big, (x + 22, y + 40 + 22), big)
        d.text((x, y + 40 + cellph + 8), "21 file at 21.3 canvas", font=f_sm, fill=(148, 143, 126))
        d.text((x, y + 40 + cellph + 30), "= 32 device, 3x shown", font=f_sm, fill=(148, 143, 126))
        y += row_h

    y += 20
    d.text((40, y), "PER FILE", font=f_s, fill=(201, 162, 90))
    y += 44
    d.text((40, y), "rank      size  ink box        ink px  outline px   ink/row A  ink/row B  ink/panel",
           font=f_r, fill=(148, 143, 126))
    y += 30
    for rank, n, box, ink, out in report:
        line = "%-9s %2d    %-13s %6d %11d %11.2f %10.2f %10.2f" % (
            rank, n, box, ink, out, cr(INK[:3], ROW_A), cr(INK[:3], ROW_B), cr(INK[:3], PANEL))
        d.text((40, y), line, font=f_r, fill=(224, 218, 203))
        y += 27

    y += 18
    note = [
        "Ink #e8f0f6 on the roster grounds: row A %.2f, row B %.2f, panel %.2f." % (
            cr(INK[:3], ROW_A), cr(INK[:3], ROW_B), cr(INK[:3], PANEL)),
        "Outline #14181a on the same grounds: row A %.2f, row B %.2f, panel %.2f." % (
            cr(LINE[:3], ROW_A), cr(LINE[:3], ROW_B), cr(LINE[:3], PANEL)),
        "The outline is the divider in the gap between stacked chevrons, never a rim, so it needs no contrast.",
        "The officer star is one shape with no divider to hold: its file is ink only, in the same palette.",
    ]
    for t in note:
        d.text((40, y), t, font=f_r, fill=(190, 186, 175))
        y += 27

    im.save(OUT_SHEET)
    print("sheet", OUT_SHEET, im.size, os.path.getsize(OUT_SHEET), "B")


if __name__ == "__main__":
    main()
