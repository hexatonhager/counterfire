"""Civilian and collateral warning art for Counterfire, job art-cf-civwarn.

Two things the mission shows when civilians die, both art only:

1. The brief band, a short strip at the top of the play area. It appears when a
   civilian is lost and stays a few seconds, or sits there in the limit state
   when the mission is one loss away from failing. It carries the lost mark at
   the left, one short line and the count.
2. The failure stamp, a worn red ink stamp the mission presses over the map
   when the civilian limit is passed. It is blank in the middle so the game
   draws its own word on top.

No text is baked into any shipped file.

Writes to art/cfcivwarn/:

    civwarn_band_9slice_640x72.png          24 px border, lost state
    civwarn_band_limit_9slice_640x72.png    24 px border, limit state
    civwarn_stamp_9slice_512x160.png        32 px border, blank stamp
    civwarn_hatch_64x64.png                 seamless diagonal danger hatch
    civwarn_rule_512x8.png                  worn red hairline, tiles in x
    civwarn_mark_lost_128/96/64.png         stamped lost mark
    civwarn_mark_limit_128/96/64.png        stamped limit mark
    civwarn_manifest.json

Previews go to docs/art-previews/cfcivwarn/.

Palette is the HUD set: soot #1a1714, plate #24201c, bone #e2dccb, muted
#948f7e, amber #c9a25a, gold #d8b26a, fail red #a8452f, and the civilian lost
red #c96a5c the HUD chip already uses.

Run from the repo root:
    PYTHONPATH=~/pylibs python3 tools/art_cf_civwarn/gen_civwarn.py
"""
import json
import os
import sys

try:
    from PIL import Image, ImageDraw, ImageFont
except ImportError:
    sys.path.insert(0, os.path.join(os.path.expanduser("~"), "pylibs"))
    from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
ART = os.path.join(ROOT, "art", "cfcivwarn")
PREV = os.path.join(ROOT, "docs", "art-previews", "cfcivwarn")

SOOT = (0x1A, 0x17, 0x14)
PLATE = (0x24, 0x20, 0x1C)
PLATE_HI = (0x2E, 0x29, 0x23)
WELL = (0x1D, 0x1A, 0x17)
BONE = (0xE2, 0xDC, 0xCB)
MUTED = (0x94, 0x8F, 0x7E)
AMBER = (0xC9, 0xA2, 0x5A)
GOLD = (0xD8, 0xB2, 0x6A)
RED = (0xA8, 0x45, 0x2F)
RED_DARK = (0x7A, 0x2E, 0x1F)
RED_LOST = (0xC9, 0x6A, 0x5C)

FONT_BOLD = os.path.join(ROOT, "assets", "fonts", "BarlowCondensed-Bold.ttf")
FONT_REG = os.path.join(ROOT, "assets", "fonts", "BarlowCondensed-Regular.ttf")

# deterministic worn ink: a fixed pseudo random run, so a rebuild is identical
_SEED = [12345]


def rnd() -> int:
    _SEED[0] = (_SEED[0] * 1103515245 + 12345) & 0x7FFFFFFF
    return _SEED[0] >> 8


def rgba(c, a=255):
    return (c[0], c[1], c[2], a)


def ink_wear(img, box, colour, share=0.14, alpha=200):
    """Clear a few single pixels inside box, so the ink reads pressed not solid."""
    d = ImageDraw.Draw(img)
    x0, y0, x1, y1 = box
    area = max(1, (x1 - x0) * (y1 - y0))
    for _ in range(int(area * share)):
        x = x0 + rnd() % max(1, x1 - x0)
        y = y0 + rnd() % max(1, y1 - y0)
        d.point((x, y), fill=rgba(colour, alpha))


def band_sheet(w=640, h=72, edge=24, limit=False):
    """Brief band: soot edge, plate fill, red underbar, worn left cap."""
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, w - 1, h - 1], fill=rgba(SOOT, 244))
    d.rectangle([1, 1, w - 2, h - 2], outline=rgba(BONE, 96), width=1)
    d.rectangle([3, 3, w - 4, h - 4], fill=rgba(PLATE, 232))
    # the lost bar: a hard red strip under the top edge, the same red as the chip
    d.rectangle([3, 3, w - 4, 6], fill=rgba(RED_LOST if limit else RED, 240))
    # left cap: the state colour, with a hard shadow column to its right
    cap = 10
    d.rectangle([3, 7, 3 + cap, h - 4], fill=rgba(RED if limit else RED_LOST, 235))
    d.line([(3 + cap + 1, 4), (3 + cap + 1, h - 5)], fill=rgba(SOOT, 150), width=1)
    if limit:
        # limit state: three amber ticks stacked at the right end, hard, no fade
        for i in range(3):
            x = w - 9 - i * 7
            d.rectangle([x, h // 2 - 8, x + 3, h // 2 + 8], fill=rgba(AMBER, 230))
    # worn ink only inside the border rows, so the slice centre stays flat
    ink_wear(img, (4, 7, w - 4, edge), SOOT, 0.10, 190)
    ink_wear(img, (4, h - edge, w - 4, h - 4), SOOT, 0.10, 190)
    return img


def stamp_sheet(w=512, h=160, edge=32):
    """Blank failure stamp: worn red double rim on clear ground."""
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # outer rim, 4 px, hard
    d.rectangle([0, 0, w - 1, h - 1], outline=rgba(RED, 255), width=4)
    # inner rim, 1 px, set 6 px in
    d.rectangle([6, 6, w - 7, h - 7], outline=rgba(RED_LOST, 235), width=1)
    # corner cuts, so the stamp reads pressed by hand and not drawn
    for cx, cy, sx, sy in ((0, 0, 1, 1), (w - 1, 0, -1, 1), (0, h - 1, 1, -1), (w - 1, h - 1, -1, -1)):
        d.line([(cx, cy + sy * 10), (cx + sx * 10, cy)], fill=(0, 0, 0, 0), width=4)
    # nicks along the rim, single pixels, deterministic
    for _ in range(90):
        side = rnd() % 4
        if side == 0:
            x, y = rnd() % w, rnd() % 4
        elif side == 1:
            x, y = rnd() % w, h - 1 - rnd() % 4
        elif side == 2:
            x, y = rnd() % 4, rnd() % h
        else:
            x, y = w - 1 - rnd() % 4, rnd() % h
        d.point((x, y), fill=(0, 0, 0, 0))
    # worn ink in the middle of each border strip, never in the centre cell
    ink_wear(img, (8, 4, w - 8, edge), SOOT, 0.10, 170)
    ink_wear(img, (8, h - edge, w - 8, h - 8), SOOT, 0.10, 170)
    ink_wear(img, (4, 8, edge, h - 8), SOOT, 0.10, 170)
    ink_wear(img, (w - edge, 8, w - 4, h - 8), SOOT, 0.10, 170)
    return img


def hatch_tile(size=64):
    """Seamless single pixel diagonal danger hatch, sharp, two colours only."""
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for y in range(size):
        for x in range(size):
            if (x + y) % 16 < 4:
                d.point((x, y), fill=rgba(RED, 150))
            elif (x + y) % 16 < 5:
                d.point((x, y), fill=rgba(RED_DARK, 120))
    return img


def rule_sheet(w=512, h=8):
    """Worn red hairline with broken ink, tiles in x with no seam."""
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for x in range(w):
        if x % 37 == 0 or x % 53 == 0:
            continue
        d.point((x, h // 2), fill=rgba(RED_LOST, 210))
        d.point((x, h // 2 - 1), fill=rgba(RED_DARK, 120))
    # both ends carry a solid tick, and both are drawn the same, so the wrap holds
    for x in list(range(0, 5)) + list(range(w - 5, w)):
        for y in range(h):
            d.point((x, y), fill=rgba(RED, 220))
    return img


def mark(size, limit=False):
    """Stamped mark: a pressed ring, a bar across it and the lost cross or ticks."""
    img = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    body = RED if limit else RED_LOST
    c, r = 128, 86
    # ring, 10 px, hard, with four nicks cut out
    d.ellipse([c - r, c - r, c + r, c + r], outline=rgba(body, 255), width=10)
    for a in (20, 105, 200, 290):
        import math
        x = int(c + math.cos(math.radians(a)) * r)
        y = int(c + math.sin(math.radians(a)) * r)
        d.ellipse([x - 7, y - 7, x + 7, y + 7], fill=(0, 0, 0, 0))
    if limit:
        # a full bar across the ring, with a second short bar under it
        d.rectangle([c - r + 14, c - 8, c + r - 14, c + 8], fill=rgba(body, 255))
        d.rectangle([c - 40, c + 22, c + 40, c + 32], fill=rgba(body, 220))
    else:
        # the lost cross, both arms cut through the ring
        d.line([(c - 52, c - 52), (c + 52, c + 52)], fill=rgba(body, 255), width=14)
        d.line([(c + 52, c - 52), (c - 52, c + 52)], fill=rgba(body, 255), width=14)
        d.rectangle([c - 26, c - 6, c + 26, c + 6], fill=rgba(SOOT, 200))
    ink_wear(img, (0, 0, 256, 256), SOOT, 0.06, 200)
    return img.resize((size, size), Image.NEAREST)


def slice_from(sheet, pw, ph, m):
    """Stretch a nine slice by hand for the mock, corners kept, edges repeated."""
    canvas = Image.new("RGBA", (pw, ph), (0, 0, 0, 0))
    canvas.paste(sheet.crop((0, 0, m, m)), (0, 0))
    canvas.paste(sheet.crop((sheet.width - m, 0, sheet.width, m)), (pw - m, 0))
    canvas.paste(sheet.crop((0, sheet.height - m, m, sheet.height)), (0, ph - m))
    canvas.paste(sheet.crop((sheet.width - m, sheet.height - m, sheet.width, sheet.height)), (pw - m, ph - m))
    core_w = max(1, sheet.width - 2 * m)
    core_h = max(1, sheet.height - 2 * m)
    for x in range(m, pw - m, core_w):
        for y in (0, ph - m):
            canvas.paste(sheet.crop((m, 0 if y == 0 else sheet.height - m, sheet.width - m,
                                     m if y == 0 else sheet.height)), (x, y))
    for y in range(m, ph - m, core_h):
        for x in (0, pw - m):
            canvas.paste(sheet.crop((0 if x == 0 else sheet.width - m, m,
                                     m if x == 0 else sheet.width, sheet.height - m)), (x, y))
    for x in range(m, pw - m, core_w):
        for y in range(m, ph - m, core_h):
            canvas.paste(sheet.crop((m, m, sheet.width - m, sheet.height - m)), (x, y))
    return canvas


def preview(files):
    """Warning mock at 1280 by 720 over a sample map, text drawn here only."""
    W, H = 1280, 720
    img = Image.new("RGB", (W, H), (0x2A, 0x2B, 0x26))
    d = ImageDraw.Draw(img)
    # a plain sand ground with a few darker blocks, so the plate has something under it
    for i in range(0, W, 40):
        for j in range(0, H, 40):
            if (i // 40 + j // 40) % 3 == 0:
                d.rectangle([i, j, i + 39, j + 39], fill=(0x33, 0x33, 0x2C))
    d.rectangle([360, 220, 660, 420], fill=(0x3A, 0x37, 0x2E))
    d.rectangle([760, 300, 980, 520], fill=(0x36, 0x36, 0x30))

    band = Image.open(os.path.join(ART, files["band"])).convert("RGBA")
    band = slice_from(band, 620, 72, 24)
    img.paste(band, (48, 96), band)
    band2 = Image.open(os.path.join(ART, files["band_limit"])).convert("RGBA")
    band2 = slice_from(band2, 620, 72, 24)
    img.paste(band2, (48, 196), band2)

    stamp = Image.open(os.path.join(ART, files["stamp"])).convert("RGBA")
    stamp = slice_from(stamp, 660, 170, 32)
    stamp = stamp.rotate(4, resample=Image.NEAREST, expand=False)
    img.paste(stamp, (330, 380), stamp)

    mark = Image.open(os.path.join(ART, files["mark_lost"])).convert("RGBA").resize((52, 52), Image.NEAREST)
    img.paste(mark, (74, 108), mark)
    img.paste(mark, (74, 208), mark)

    fb = ImageFont.truetype(FONT_BOLD, 24)
    fr = ImageFont.truetype(FONT_REG, 18)
    ff = ImageFont.truetype(FONT_BOLD, 54)
    d.text((140, 110), "CIVILIAN LOST", font=fb, fill=(0xC9, 0x6A, 0x5C))
    d.text((140, 138), "4 OF 10 LOST  ·  CIVILIANS ARE NOT A TARGET", font=fr, fill=(0xE2, 0xDC, 0xCB))
    d.text((140, 210), "ONE MORE LOSS FAILS THE MISSION", font=fb, fill=(0xA8, 0x45, 0x2F))
    d.text((140, 238), "9 OF 10 LOST  ·  KEEP THEM CLEAR", font=fr, fill=(0xE2, 0xDC, 0xCB))
    d.text((392, 432), "CIVILIAN LIMIT", font=ff, fill=(0xC9, 0x6A, 0x5C))
    d.text((452, 500), "PASSED", font=ff, fill=(0xC9, 0x6A, 0x5C))
    img.save(os.path.join(PREV, "warning_mock_1280x720.png"), optimize=True)

    # parts sheet
    parts = Image.new("RGB", (1100, 700), (0x0B, 0x0C, 0x0E))
    y = 20
    for key in ("band", "band_limit"):
        im = Image.open(os.path.join(ART, files[key])).convert("RGBA")
        im = slice_from(im, 900, 72, 24)
        parts.paste(im, (30, y), im)
        y += 92
    st = Image.open(os.path.join(ART, files["stamp"])).convert("RGBA")
    st = slice_from(st, 700, 160, 32)
    parts.paste(st, (30, y), st)
    y += 186
    rule = Image.open(os.path.join(ART, files["rule"])).convert("RGBA")
    for i in range(2):
        parts.paste(rule, (30 + i * 512, y), rule)
    y += 30
    hatch = Image.open(os.path.join(ART, files["hatch"])).convert("RGBA")
    tile = Image.new("RGB", (256, 64), (0x24, 0x20, 0x1C))
    for i in range(4):
        tile.paste(hatch, (i * 64, 0), hatch)
    parts.paste(tile, (30, y))
    y += 88
    for i, key in enumerate(("mark_lost", "mark_limit")):
        im = Image.open(os.path.join(ART, files[key])).convert("RGBA")
        parts.paste(im, (30 + i * 320, y), im)
        for j, s in enumerate((96, 64)):
            small = im.resize((s, s), Image.NEAREST)
            parts.paste(small, (30 + i * 320 + 150 + j * 110, y + 16), small)
    parts.save(os.path.join(PREV, "parts_sheet.png"), optimize=True)


def main():
    os.makedirs(ART, exist_ok=True)
    os.makedirs(PREV, exist_ok=True)
    made = {}
    out = {}
    names = {}
    made["band"] = ("civwarn_band_9slice_640x72.png", band_sheet(), 640, 72, 24)
    made["band_limit"] = ("civwarn_band_limit_9slice_640x72.png", band_sheet(limit=True), 640, 72, 24)
    made["stamp"] = ("civwarn_stamp_9slice_512x160.png", stamp_sheet(), 512, 160, 32)
    made["rule"] = ("civwarn_rule_512x8.png", rule_sheet(), 512, 8, None)
    made["hatch"] = ("civwarn_hatch_64x64.png", hatch_tile(), 64, 64, None)
    for key, (fname, im, w, h, m) in made.items():
        im.save(os.path.join(ART, fname), optimize=True)
        names[key] = fname
        out[fname] = (w, h, m)
    for size in (128, 96, 64):
        fname = "civwarn_mark_lost_%d.png" % size
        mark(size).save(os.path.join(ART, fname), optimize=True)
        names["mark_lost"] = fname
        out[fname] = (size, size, None)
        fname = "civwarn_mark_limit_%d.png" % size
        mark(size, limit=True).save(os.path.join(ART, fname), optimize=True)
        names["mark_limit"] = fname
        out[fname] = (size, size, None)

    files = []
    for fname, (w, h, m) in out.items():
        row = dict(path="art/cfcivwarn/" + fname, w=w, h=h,
                   kind="9slice" if m else ("tile" if fname.endswith("_64x64.png") else "sheet"),
                   no_text=True)
        if m:
            row["margin"] = m
        files.append(row)
    manifest = dict(set="cf_civwarn", palette=dict(
        soot="#1a1714", plate="#24201c", bone="#e2dccb", muted="#948f7e",
        amber="#c9a25a", gold="#d8b26a", red="#a8452f", red_lost="#c96a5c",
        objective_green="#8aa37a"),
        no_text=True, layouts=["1280x720", "1080x608"], files=files)
    with open(os.path.join(ART, "civwarn_manifest.json"), "w") as f:
        json.dump(manifest, f, indent=2)
        f.write("\n")

    preview(names)
    for fname in sorted(out):
        print("  %-44s %7d  %dx%d%s" % (fname, os.path.getsize(os.path.join(ART, fname)),
                                        out[fname][0], out[fname][1],
                                        " margin %d" % out[fname][2] if out[fname][2] else ""))
    print("previews: %d" % len([f for f in os.listdir(PREV) if f.endswith(".png")]))


if __name__ == "__main__":
    main()
