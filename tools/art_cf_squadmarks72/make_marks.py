#!/usr/bin/env python3
"""Counterfire squad card marks at 72 native for the 1.5x phone.

The deploy picker draws every squad mark from CFArtHooks.draw_squad_mark at
MARK_PX 48 canvas. On the 2400 x 1080 phone the canvas is 1600 x 720, so 48
canvas is 72 device pixels. The 14 slot marks on cf-next carry only a 48 px
file, so the phone stretches 48 to 72 with the project's default linear filter
and the mark reads soft at full size. The MRAP and the light armour already
carry a 72 px file and draw 1:1 there.

This script cuts the same 14 marks at 72 native from the same shapes, so the
phone draws them 1:1 at the 1.5x stretch and the 48 px file still draws at the
1.0x desktop stretch. The shapes are imported from tools/art_cf_slots/
make_sheet.py, so there is one set of shapes and no redraw by hand.

Writes:
  art/cfsquadsheet/slots/<id>_72.png          14 files, 72 x 72
  art_review/cf_squad_marks72/cf_squad_marks72.png

Two colours only, outline #14181a and ink #e8f0f6, transparent ground, the
same as every other squad mark. Device px are canvas x 1.5.

Run: PYTHONPATH=<pylibs> python3 tools/art_cf_squadmarks72/make_marks.py
"""
import importlib.util
import os
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT_ART = os.path.join(ROOT, "art/cfsquadsheet/slots")
OUT_SHEET = os.path.join(ROOT, "art_review/cf_squad_marks72/cf_squad_marks72.png")

SHAPES = os.path.join(ROOT, "tools/art_cf_slots/make_sheet.py")


def _load_shapes():
    spec = importlib.util.spec_from_file_location("cf_slot_shapes", SHAPES)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


SLOT = _load_shapes()

MARKS = [
    ("us_rifle", "US RIFLE", SLOT.us_rifle),
    ("us_assault", "US ASSAULT", SLOT.us_assault),
    ("us_heavy", "US HEAVY", SLOT.us_heavy),
    ("us_recon", "US RECON", SLOT.us_recon),
    ("us_at", "US ANTI-ARMOR", SLOT.us_at),
    ("ins_rifle", "INS RIFLE", SLOT.ins_rifle),
    ("ins_assault", "INS ASSAULT", SLOT.ins_assault),
    ("ins_heavy", "INS MG", SLOT.ins_heavy),
    ("ins_recon", "INS RECON", SLOT.ins_recon),
    ("ins_at", "INS RPG", SLOT.ins_at),
    ("leader_rifle", "DUEL LEADER", SLOT.leader_rifle),
    ("leader_assault", "DUEL ASSAULT", SLOT.leader_assault),
    ("leader_marksman", "DUEL MARKSMAN", SLOT.leader_marksman),
    ("leader_heavy", "DUEL MG", SLOT.leader_heavy),
]

INK = (232, 240, 246)
OUTLINE = (20, 24, 26)
BG = (11, 14, 17)
CARD = (18, 22, 26)
WELL_FILL = (16, 12, 12)
WELL_EDGE = (46, 42, 40)
LIGHT = (232, 230, 224)
COL_AMBER = (0xC9, 0xA2, 0x5A)
COL_MUTED = (0x94, 0x8F, 0x7E)
COL_TEXT = (242, 235, 219)
COL_WHITE = (240, 236, 224)

FONT_DIR = os.path.join(ROOT, "assets/fonts")
FB = os.path.join(FONT_DIR, "BarlowCondensed-Bold.ttf")
FS = os.path.join(FONT_DIR, "BarlowCondensed-SemiBold.ttf")
FR = os.path.join(FONT_DIR, "BarlowCondensed-Regular.ttf")


def f_(path, px):
    return ImageFont.truetype(path, int(round(px)))


def ink_px(im):
    """Ink pixels only: #e8f0f6. The outline is counted apart."""
    return sum(1 for v in im.getdata() if v == (232, 240, 246, 255))


def outline_px(im):
    return sum(1 for v in im.getdata() if v == (20, 24, 26, 255))


def contrast(a, b):
    def lin(c):
        c = c / 255.0
        return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4

    def lum(c):
        return 0.2126 * lin(c[0]) + 0.7152 * lin(c[1]) + 0.0722 * lin(c[2])

    la, lb = lum(a), lum(b)
    hi, lo = max(la, lb), min(la, lb)
    return (hi + 0.05) / (lo + 0.05)


def write_art():
    """The 72 px natives, and a check that the 48 px shapes still match."""
    os.makedirs(OUT_ART, exist_ok=True)
    out = {}
    for name, _lab, fn in MARKS:
        m48 = fn(48)
        on_disk = os.path.join(OUT_ART, "%s_48.png" % name)
        same = Image.open(on_disk).convert("RGBA").tobytes() == m48.tobytes()
        if not same:
            raise SystemExit("shape drift: %s_48.png is not what the shapes draw" % name)
        m72 = fn(72)
        m72.save(os.path.join(OUT_ART, "%s_72.png" % name))
        out[name] = (m48, m72)
    return out


def section(d, y, num, title, sub):
    d.text((60, y), num, font=f_(FB, 26), fill=COL_AMBER)
    d.text((104, y), title, font=f_(FB, 36), fill=COL_WHITE)
    d.text((104, y + 36), sub, font=f_(FR, 24), fill=COL_MUTED)
    d.line([60, y + 72, 1340, y + 72], fill=(40, 46, 50), width=2)
    return y + 88


def paste_mark(sheet, im, cx, cy, size, scale=1):
    im = im.resize((size * scale, size * scale), Image.NEAREST)
    sheet.paste(im, (int(round(cx - size * scale / 2.0)), int(round(cy - size * scale / 2.0))), im)


def well(d, cx, cy, size):
    r = (cx - size / 2.0, cy - size / 2.0, cx + size / 2.0, cy + size / 2.0)
    d.rectangle(r, fill=WELL_FILL)
    d.rectangle(r, outline=WELL_EDGE, width=1)


def main():
    art = write_art()
    W = 1400
    sheet = Image.new("RGB", (W, 4400), BG)
    d = ImageDraw.Draw(sheet)

    d.text((60, 40), "CF SQUAD CARD MARKS  ·  72 NATIVE FOR THE PHONE", font=f_(FB, 44), fill=COL_WHITE)
    d.text((60, 100), "Branch freebuff/art/cf-squad-marks-72, base cf-next b173934. The 14 slot marks "
                      "cut at 72 px so the 1.5x phone draws 1:1.", font=f_(FR, 24), fill=COL_MUTED)
    d.text((60, 132), "Device px = canvas x 1.5. Mark 48 canvas = 72 device in a 56 canvas = 84 device "
                      "well, MARK_PX 48.0 from data/cf_art_hooks.gd.", font=f_(FR, 24), fill=COL_MUTED)
    d.text((60, 164), "RULE  one file per device scale, never upscale: the 72 file draws at 1.5x, "
                      "the 48 file draws at 1.0x.", font=f_(FB, 24), fill=COL_AMBER)
    d.line([60, 206, 1340, 206], fill=(40, 46, 50), width=2)

    # 01 - soft against crisp, magnified 4x
    y = section(d, 218, "01", "WHAT THE PHONE SHOWS NOW, AND WHAT THIS CUTS",
                "Left: 48 px stretched to 72 device with the linear filter. Right: the new 72 px native. Both at 4x.")
    cell_h = 272
    for i, (name, lab, _fn) in enumerate(MARKS):
        m48, m72 = art[name]
        cx = 60 + (i % 2) * 680
        cy = y + (i // 2) * cell_h
        d.rectangle((cx, cy, cx + 640, cy + cell_h - 14), fill=CARD, outline=(48, 52, 56), width=1)
        soft = m48.resize((72, 72), Image.BILINEAR)
        paste_mark(sheet, soft, cx + 150, cy + 118, 72, 3)
        paste_mark(sheet, m72, cx + 490, cy + 118, 72, 3)
        d.text((cx + 96, cy + 216), "48 -> 72 linear", font=f_(FR, 19), fill=COL_MUTED)
        d.text((cx + 446, cy + 216), "72 native", font=f_(FB, 20), fill=COL_AMBER)
        d.text((cx + 16, cy + 240), lab, font=f_(FB, 22), fill=COL_AMBER)
    y += 7 * cell_h + 16

    # 02 - true size on the well and on a light panel
    y = section(d, y, "02", "TRUE SIZE, 72 DEVICE ON THE WELL",
                "Nothing resized. The well is #100c0c, 84 device, the row colour behind it.")
    for i, (name, lab, _fn) in enumerate(MARKS):
        _m48, m72 = art[name]
        cx = 110 + (i % 7) * 185
        cy = y + 56 + (i // 7) * 168
        d.rectangle((cx - 92, cy - 62, cx + 92, cy + 62), fill=(15, 20, 24), outline=(110, 107, 87), width=1)
        well(d, cx, cy, 84)
        paste_mark(sheet, m72, cx, cy, 72)
        d.text((cx - 86, cy + 74), lab, font=f_(FR, 19), fill=COL_MUTED)
    y += 2 * 168 + 10

    y = section(d, y, "03", "THE SAME MARKS ON A LIGHT PANEL",
                "A light panel is not a game ground. This shows the ink is one colour and the outline is a divider.")
    d.rectangle((60, y, 1340, y + 380), fill=LIGHT)
    for i, (name, lab, _fn) in enumerate(MARKS):
        _m48, m72 = art[name]
        cx = 140 + (i % 7) * 175
        cy = y + 70 + (i // 7) * 172
        paste_mark(sheet, m72, cx, cy, 72)
        d.text((cx - 70, cy + 76), lab, font=f_(FR, 19), fill=(70, 66, 60))
    y += 400

    # 04 - the numbers
    y = section(d, y, "04", "THE NUMBERS, PER FILE",
                "Ink #e8f0f6 px and the ink box at both sizes, the divider outline px (#14181a), ink as a share of the cell.")
    heads = ("SLOT", "48  ink / box", "72  ink / box", "48 INK %", "72 INK %", "48 DIV", "72 DIV")
    xs = (58, 320, 610, 900, 1000, 1100, 1220)
    for i, h in enumerate(heads):
        d.text((xs[i], y), h, font=f_(FS, 19), fill=COL_AMBER)
    y += 28
    for i, (name, lab, _fn) in enumerate(MARKS):
        m48, m72 = art[name]
        row_y = y + i * 26
        if i % 2 == 0:
            d.rectangle((52, row_y - 3, 1348, row_y + 21), fill=(16, 20, 24))
        b48, b72 = m48.getbbox(), m72.getbbox()
        d.text((xs[0], row_y), lab, font=f_(FB, 19), fill=COL_TEXT)
        d.text((xs[1], row_y), "%d  %dx%d" % (ink_px(m48), b48[2] - b48[0], b48[3] - b48[1]),
               font=f_(FR, 18), fill=COL_MUTED)
        d.text((xs[2], row_y), "%d  %dx%d" % (ink_px(m72), b72[2] - b72[0], b72[3] - b72[1]),
               font=f_(FR, 18), fill=COL_MUTED)
        d.text((xs[3], row_y), "%.1f" % (100.0 * ink_px(m48) / 2304.0), font=f_(FR, 18), fill=COL_MUTED)
        d.text((xs[4], row_y), "%.1f" % (100.0 * ink_px(m72) / 5184.0), font=f_(FR, 18), fill=COL_MUTED)
        d.text((xs[5], row_y), "%d" % outline_px(m48), font=f_(FR, 18), fill=COL_MUTED)
        d.text((xs[6], row_y), "%d" % outline_px(m72), font=f_(FR, 18), fill=COL_MUTED)
    y += len(MARKS) * 26 + 18

    # 05 - what the hook gets
    y = section(d, y, "05", "WHAT THIS BRANCH DOES TO THE HOOK",
                "One extra path per entry in CFArtHooks.SQUAD_MARK_ART. The 48 file stays first.")
    lines = [
        "Each of the 14 entries gains its _72.png second, like mrap and light_armour already do.",
        "_mark_paths_for_stretch moves the 72 file first only at the 1.5x phone stretch, so the desktop keeps the 48 file.",
        "No 32 set: no hook reads a 32 path for a squad mark and the compact row is 48 canvas tall.",
        "special_forces and suicide_bomber keep their 48 file: they are not this branch's shapes and I did not redraw them.",
    ]
    for i, line in enumerate(lines):
        d.text((60, y + i * 26), line, font=f_(FR, 21), fill=COL_MUTED)
    y += 4 * 26 + 20
    sheet = sheet.crop((0, 0, W, min(y, 4400)))

    os.makedirs(os.path.dirname(OUT_SHEET), exist_ok=True)
    sheet.save(OUT_SHEET)
    print("wrote", OUT_SHEET, os.path.getsize(OUT_SHEET), "bytes", sheet.size)
    for name, _lab, _fn in MARKS:
        m48, m72 = art[name]
        print(name, "ink", ink_px(m48), ink_px(m72), "div", outline_px(m48), outline_px(m72))


if __name__ == "__main__":
    main()
