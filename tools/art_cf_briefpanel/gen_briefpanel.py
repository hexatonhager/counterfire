"""Briefing panel frame art for Counterfire, job art-cf-briefpanel.

The briefing screen draws its block on a plain plate today: the map card, the
header line, six objective rows, the points budget row and START. This is the
frame that block sits in, built as a nine slice so one sheet fits both the
1280 x 720 layout and the compact 1080 x 608 one, and any other size later.

Writes:

    art/briefpanel/panel_9slice.png     96 x 96, 16 px border
    art/briefpanel/header_9slice.png    96 x 32, 12 px side border, 8 top, 10 bottom
    art/briefpanel/panel_edge_1280.png  612 x 436, the whole frame at 1280 x 720
    art/briefpanel/panel_edge_1080.png  612 x 364, the whole frame at 1080 x 608

No text. Palette is the HUD set: plate #24201c, soot #1a1714, bone #e2dccb,
muted #948f7e, amber #c9a25a, gold #d8b26a.

Run from the repo root:
    PYTHONPATH=~/pylibs python3 tools/art_cf_briefpanel/gen_briefpanel.py
"""
import os
import random
import subprocess
import sys

try:
    from PIL import Image, ImageDraw
except ImportError:
    sys.path.insert(0, os.path.join(os.path.expanduser("~"), "pylibs"))
    from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
ART = os.path.join(ROOT, "art", "briefpanel")
PREV = os.path.join(ROOT, "docs", "art-previews", "cfbriefpanel")
TMP = os.path.join(HERE, "tmp_briefpanel")

FONT_COND_BOLD = os.path.join(ROOT, "assets", "fonts", "BarlowCondensed-Bold.ttf")
FONT_COND = os.path.join(ROOT, "assets", "fonts", "BarlowCondensed-Regular.ttf")

SOOT = (0x1A, 0x17, 0x14)
PLATE = (0x24, 0x20, 0x1C)
BONE = (0xE2, 0xDC, 0xCB)
MUTED = (0x94, 0x8F, 0x7E)
AMBER = (0xC9, 0xA2, 0x5A)
GOLD = (0xD8, 0xB2, 0x6A)

SEED = 20261223
EDGE = 16


def panel_sheet(w=96, h=96, edge=EDGE):
    """Nine slice: soot edge, 1 px bone rim, flat plate fill, amber corner cut."""
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, w - 1, h - 1], fill=(SOOT[0], SOOT[1], SOOT[2], 236))
    d.rectangle([1, 1, w - 2, h - 2], outline=(BONE[0], BONE[1], BONE[2], 96), width=1)
    d.rectangle([3, 3, w - 4, h - 4], fill=(PLATE[0], PLATE[1], PLATE[2], 214))
    # a faint inner line keeps the rim from reading as a single thick border
    d.rectangle([edge - 2, edge - 2, w - edge + 1, h - edge + 1], outline=(0x2A, 0x26, 0x20, 120), width=1)
    # amber corner cuts, the same slash the garage menus use
    cut = 7
    for cx, cy, sx, sy in ((0, 0, 1, 1), (w - 1, 0, -1, 1), (0, h - 1, 1, -1), (w - 1, h - 1, -1, -1)):
        d.line([(cx, cy + sy * cut), (cx + sx * cut, cy)], fill=(AMBER[0], AMBER[1], AMBER[2], 190), width=2)
    return img


def header_sheet(w=96, h=32, lr=12, top=8, bottom=10):
    """The amber title bar: soot edge at the top, amber fill with a bone hairline."""
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, w - 1, h - 1], fill=(SOOT[0], SOOT[1], SOOT[2], 236))
    d.rectangle([1, 1, w - 2, h - 2], fill=(AMBER[0], AMBER[1], AMBER[2], 236))
    d.rectangle([1, 1, w - 2, h - 2], outline=(GOLD[0], GOLD[1], GOLD[2], 190), width=1)
    d.line([(2, h - 2), (w - 3, h - 2)], fill=(SOOT[0], SOOT[1], SOOT[2], 210), width=2)
    # darker left cap, so the bar reads as cut from a taller plate
    d.rectangle([0, 0, max(1, lr // 2), h - 1], fill=(SOOT[0], SOOT[1], SOOT[2], 110))
    d.rectangle([0, 0, 0, bottom], fill=(SOOT[0], SOOT[1], SOOT[2], 0))
    return img


def full_frame(w, h, rnd):
    """The whole block frame at its real size, for the two supported layouts."""
    img = panel_sheet(96, 96, EDGE).resize((w, h), Image.NEAREST)
    d = ImageDraw.Draw(img)
    # rebuild the border cleanly at the real size, then add the row wells
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, w - 1, h - 1], fill=(SOOT[0], SOOT[1], SOOT[2], 232))
    d.rectangle([1, 1, w - 2, h - 2], outline=(BONE[0], BONE[1], BONE[2], 96), width=1)
    d.rectangle([3, 3, w - 4, h - 4], fill=(PLATE[0], PLATE[1], PLATE[2], 210))
    d.rectangle([EDGE, EDGE, w - EDGE - 1, h - EDGE - 1], outline=(0x2A, 0x26, 0x20, 110), width=1)
    cut = 10
    for cx, cy, sx, sy in ((0, 0, 1, 1), (w - 1, 0, -1, 1), (0, h - 1, 1, -1), (w - 1, h - 1, -1, -1)):
        d.line([(cx, cy + sy * cut), (cx + sx * cut, cy)], fill=(AMBER[0], AMBER[1], AMBER[2], 190), width=2)
    # faint hairlines across the body, one every 24 px, the row rhythm
    y = EDGE + 24
    while y < h - EDGE:
        d.line([(EDGE + 1, y), (w - EDGE - 2, y)], fill=(BONE[0], BONE[1], BONE[2], 12))
        y += 24
    # a few dust specks in the plate, seeded
    for _ in range(w * h // 900):
        x = rnd.randint(EDGE, w - EDGE)
        yy = rnd.randint(EDGE, h - EDGE)
        d.point((x, yy), fill=(BONE[0], BONE[1], BONE[2], 16))
    return img


def previews():
    os.makedirs(PREV, exist_ok=True)
    os.makedirs(TMP, exist_ok=True)
    for w, h in ((612, 436), (612, 364)):
        src = os.path.join(ART, "panel_edge_%d.png" % (1280 if h == 436 else 1080))
        if not os.path.exists(src):
            continue
        img = Image.open(src).convert("RGBA")
        shot = Image.new("RGB", (1280 if h == 436 else 1080, 720 if h == 436 else 608), (0x0B, 0x0C, 0x0E))
        shot.paste(img, (46, 180 if h == 436 else 146), img)
        out = os.path.join(TMP, "prev_%d.png" % h)
        shot.save(out)
        k = 1.0
        tb = [
            "-font", FONT_COND_SEMI if False else FONT_COND_BOLD, "-pointsize", "18", "-fill", "#c9a25a",
            "-annotate", "+50+%d" % (180 if h == 436 else 146) + "-26", "MISSION BRIEF",
        ]
        cmd = ["convert", out] + tb
        rows = ["HOLD THE PAD", "TAKE THE SHED", "ESCORT THE FIXER", "SURVIVE THE NIGHT",
                "KEEP CIVILIANS SAFE", "CIVILIAN LIMIT"]
        y = (180 if h == 436 else 146) + (160 if h == 436 else 120) + 30
        step = 24 if h == 436 else 20
        for r in rows:
            cmd += ["-font", FONT_COND, "-pointsize", "14", "-fill", "#8aa37a",
                    "-annotate", "+78+%d" % y, "\u25a0"]
            cmd += ["-font", FONT_COND_BOLD, "-pointsize", "14", "-fill", "#c9a25a",
                    "-annotate", "+104+%d" % y, r]
            y += step
        cmd += ["-font", FONT_COND_BOLD, "-pointsize", "16", "-fill", "#c9a25a",
                "-annotate", "+80+%d" % (y + 20), "POINTS 800 OF 800"]
        name = "briefpanel_%d.png" % (1280 if h == 436 else 1080)
        cmd += [os.path.join(PREV, name)]
        subprocess.run(cmd, check=True)
        print("preview", os.path.join(PREV, name))


def main():
    os.makedirs(ART, exist_ok=True)
    panel_sheet().save(os.path.join(ART, "panel_9slice.png"), optimize=True)
    header_sheet().save(os.path.join(ART, "header_9slice.png"), optimize=True)
    full_frame(612, 436, random.Random(SEED + 1)).save(os.path.join(ART, "panel_edge_1280.png"), optimize=True)
    full_frame(612, 364, random.Random(SEED + 2)).save(os.path.join(ART, "panel_edge_1080.png"), optimize=True)
    for f in sorted(os.listdir(ART)):
        if f.endswith(".png"):
            print(f, os.path.getsize(os.path.join(ART, f)), "bytes")
    previews()


if __name__ == "__main__":
    main()
