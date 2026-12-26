#!/usr/bin/env python3
"""Artist job 23 preview: the WAVE button in the CF order bar and the revive
ring, both at true size on a 1080 wide landscape phone (canvas scale 0.84375,
the CF base view is 1280x720 with canvas_items)."""
import os
import sys

sys.path.insert(0, '/mnt/archil/buffy/home/pylibs')
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
FONTS = os.path.join(ROOT, 'assets', 'fonts')
FB = os.path.join(FONTS, 'BarlowCondensed-Bold.ttf')
FS = os.path.join(FONTS, 'BarlowCondensed-SemiBold.ttf')

S = 1080.0 / 1280.0  # canvas px to device px


def f(path, size):
    return ImageFont.truetype(path, max(6, int(round(size * S))))


def clipped(img, box, pos, text, font, fill):
    """Draw text into a box and crop it, the way CFTheme.text clips with a width."""
    tw = int(ImageDraw.Draw(img).textlength(text, font=font)) + 4
    tmp = Image.new('RGBA', (max(tw, 4), box[3] * 2), (0, 0, 0, 0))
    ImageDraw.Draw(tmp).text((0, 0), text, font=font, fill=fill)
    crop = tmp.crop((0, 0, max(4, box[2]), tmp.size[1]))
    img.alpha_composite(crop, (int(pos[0]), int(pos[1])))


def draw_order_bar(img, x, y):
    """One CF slim order bar row, drawn the way cf_hud_draw.gd draws it."""
    d = ImageDraw.Draw(img)
    bh, bw, gap = 44.0 * S, 86.0 * S, 6.0 * S
    items = [("HOLD", "IN PLACE", False), ("SUPPRESS", "MG FIRE 6s", False),
             ("RALLY", "READY", False), ("RESUPPLY", "AMMO POINT", False),
             ("MORE", "ORDERS", False), ("WAVE", "8 READY", True)]
    pad = 8.0 * S
    panel_w = len(items) * bw + (len(items) - 1) * gap + 2 * pad
    panel_h = bh + 2 * pad
    d.rectangle([x, y, x + panel_w, y + panel_h], fill=(8, 11, 10, 242))
    d.rectangle([x, y, x + panel_w, y + panel_h], outline=(110, 107, 87, 130), width=1)
    sheet = Image.open(os.path.join(ROOT, 'art', 'ui', 'icons', 'order_icons.png')).convert('RGBA')
    keys = ["move", "hold", "fire_at_will", "hold_fire", "assault", "fall_back", "grenade", "reload", "wave"]
    icons = ["hold", "fire_at_will", "assault", "reload", None, "wave"]
    fl, fsl = f(FB, 15), f(FS, 10)
    for i, (label, sub, emph) in enumerate(items):
        bx = x + pad + i * (bw + gap)
        by = y + pad
        d.rectangle([bx, by, bx + bw, by + bh], fill=(20, 26, 23, 247))
        d.rectangle([bx, by, bx + bw, by + bh], outline=(168, 161, 133, 166) if not emph else (184, 145, 79, 179), width=1)
        icon = icons[i]
        if icon:
            cell = sheet.crop((keys.index(icon) * 64, 0, keys.index(icon) * 64 + 64, 64))
            side = int(round(24 * S))
            cell = cell.resize((side, side), Image.LANCZOS)
            img.alpha_composite(cell, (int(round(bx + 17 * S - side / 2)), int(round(by + bh / 2 - side / 2))))
            tx = bx + 32 * S
            col = (232, 225, 204) if not emph else (232, 199, 128)
            box = (0, 0, int(bw - 32 * S - 4 * S), int(bh))
            clipped(img, box, (tx, by + 3 * S), label, fl, col)
            clipped(img, box, (tx, by + 22 * S), sub, fsl,
                    (148, 143, 126) if not emph else (199, 173, 120))
        else:
            d.text((bx + bw / 2, by + 3 * S), label, font=fl, fill=(232, 225, 204), anchor="ma")
            d.text((bx + bw / 2, by + 22 * S), sub, font=fsl, fill=(148, 143, 126), anchor="ma")


def ring_view(size, frac, ground):
    """Composite the ring + medic mark the way the world layer would draw it."""
    ss = 8
    big = size * ss
    im = Image.new('RGBA', (big, big), ground)
    fill = Image.open(os.path.join(ROOT, 'art', 'cfrevive', 'revive_ring_fill_64.png')).convert('RGBA')
    track = Image.open(os.path.join(ROOT, 'art', 'cfrevive', 'revive_ring_track_64.png')).convert('RGBA')
    medic = Image.open(os.path.join(ROOT, 'art', 'cfrevive', 'revive_medic_64.png')).convert('RGBA')
    ring_px = int(round(32.0 * S * ss))   # the 64 master covers 32 canvas px
    ring_px = int(round(ring_px * 31.0 / 32.0))  # the ring itself is 31 canvas across
    fill_b = fill.resize((ring_px, ring_px), Image.LANCZOS)
    track_b = track.resize((ring_px, ring_px), Image.LANCZOS)
    med_px = int(round(12.0 * S * ss))
    med_b = medic.resize((med_px, med_px), Image.LANCZOS)
    off = ((big - ring_px) // 2, (big - ring_px) // 2)
    im.alpha_composite(track_b, off)
    if frac > 0.0:
        arc = fill_b.copy()
        mask = Image.new('L', (ring_px, ring_px), 0)
        md = ImageDraw.Draw(mask)
        md.pieslice([0, 0, ring_px - 1, ring_px - 1], -90, -90 + 360 * frac, fill=255)
        a = arc.split()[3].point(lambda v: v)
        arc.putalpha(Image.composite(a, Image.new('L', a.size, 0), mask))
        im.alpha_composite(arc, off)
    im.alpha_composite(med_b, ((big - med_px) // 2, int(round((big - ring_px) / 2 - med_px * 0.75))))
    return im.resize((size, size), Image.LANCZOS)


def main():
    W, H = 1080, 900
    img = Image.new('RGBA', (W, H), (22, 24, 22, 255))
    d = ImageDraw.Draw(img)
    t = ImageFont.truetype(FB, 30)
    ts = ImageFont.truetype(FS, 22)
    d.text((28, 18), "ARTIST JOB 23  ·  CF HUD ART  ·  TRUE SIZE ON A 1080 WIDE PHONE", font=t, fill=(226, 220, 203))
    d.text((28, 56), "everything below is drawn at the phone's own pixels, canvas scale 0.84375", font=ts, fill=(150, 145, 128))

    # 1. WAVE button in the order bar.
    d.text((28, 100), "1  ORDER BAR  ·  the WAVE button as the bar draws it", font=t, fill=(201, 162, 90))
    bar = Image.new('RGBA', (W, 90), (0, 0, 0, 0))
    draw_order_bar(bar, 20, 8)
    img.alpha_composite(bar, (20, 130))
    d.text((28, 224), "the WAVE plate is the sheet's ninth cell, same plate and weight as the others; the sub line is the count the code draws",
           font=ts, fill=(150, 145, 128))

    # 2. Revive ring at true size on two grounds.
    d.text((28, 268), "2  REVIVE RING  ·  fill 25, 60 and 100 percent, dark ground and pale concrete", font=t, fill=(201, 162, 90))
    asphalt = (52, 52, 47, 255)
    concrete = (150, 143, 124, 255)
    x = 40
    for ground, label in ((asphalt, "asphalt"), (concrete, "concrete")):
        for frac in (0.25, 0.6, 1.0):
            tile = ring_view(64, frac, ground)
            img.alpha_composite(tile, (x, 314))
            d.text((x + 32, 386), "%d%%" % int(frac * 100), font=ts, fill=(150, 145, 128), anchor="ma")
            x += 84
        d.text((x - 228, 404), label, font=ts, fill=(150, 145, 128))
        x += 40

    # 3. Zoom of the ring and the wave mark, nearest neighbour so no cheats.
    d.text((28, 440), "3  ZOOM  4x of the ring at 60 percent and of the WAVE mark", font=t, fill=(201, 162, 90))
    z = ring_view(64, 0.6, asphalt).resize((256, 256), Image.NEAREST)
    img.alpha_composite(z, (40, 486))
    sheet = Image.open(os.path.join(ROOT, 'art', 'ui', 'icons', 'order_icons.png')).convert('RGBA')
    keys = ["move", "hold", "fire_at_will", "hold_fire", "assault", "fall_back", "grenade", "reload", "wave"]
    for i, key in enumerate(("assault", "wave")):
        cell = sheet.crop((keys.index(key) * 64, 0, keys.index(key) * 64 + 64, 64)).resize((192, 192), Image.LANCZOS)
        bg = Image.new('RGBA', (192, 192), (20, 26, 23, 255))
        bg.alpha_composite(cell)
        img.alpha_composite(bg, (300 + i * 220, 500))
        d.text((300 + i * 220 + 96, 700), key.upper(), font=ts, fill=(150, 145, 128), anchor="ma")
    d.text((40, 726), "assault keeps its chevrons; wave is three men held then one thick arrow, so the two never read alike",
           font=ts, fill=(150, 145, 128))

    out = os.path.join(ROOT, 'tmp', 'job23', 'cf_hud_job23.png')
    os.makedirs(os.path.dirname(out), exist_ok=True)
    img.convert('RGB').save(out)
    print(out, img.size)


if __name__ == '__main__':
    main()
