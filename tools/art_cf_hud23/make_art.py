#!/usr/bin/env python3
"""Artist job 23: the revive ring and the WAVE order button art for Counterfire.

Writes:
  art/ui/icons/order_icons.png   (a ninth cell "wave" appended, plate style copied)
  art/cfrevive/revive_ring_fill_32.png / _64.png
  art/cfrevive/revive_ring_track_32.png / _64.png
  art/cfrevive/revive_medic_32.png / _64.png
  art/cfrevive/cfrevive_manifest.json

Rules kept: a 32 grid master, and the 64 file is that master stepped 2x2 with no
resampling. Nothing outside the grid is drawn, no file is scaled at load.
"""
import json
import os
import sys

sys.path.insert(0, '/mnt/archil/buffy/home/pylibs')
from PIL import Image, ImageDraw

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))

CREAM = (219, 230, 214, 255)      # 0.86, 0.90, 0.84
CREAM_WARM = (220, 214, 194, 255)  # sheet cream
AMBER = (210, 160, 63, 255)
TRACK = (115, 122, 115, 255)      # 0.45, 0.48, 0.45
DARK = (20, 24, 26, 255)
KEYLINE = (16, 19, 20, 230)       # one dark px outside the fill, for pale ground

SS = 8  # supersample for smooth arcs, never for the 2x step


def ring(path, grid, radius, width, colour, keyline=0.0):
    n = grid * SS
    im = Image.new('RGBA', (n, n), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    c = n / 2.0
    r = radius * SS
    w = width * SS
    if keyline > 0.0:
        # A dark edge on both sides of the band, so the ring holds on pale ground.
        ko = r + w / 2 + keyline * SS
        ki = r - w / 2 - keyline * SS
        d.ellipse([c - ko, c - ko, c + ko, c + ko], fill=KEYLINE)
        d.ellipse([c - ki, c - ki, c + ki, c + ki], fill=(0, 0, 0, 0))
        d.ellipse([c - r + w / 2, c - r + w / 2, c + r - w / 2, c + r - w / 2], fill=(0, 0, 0, 0))
    d.ellipse([c - r - w / 2, c - r - w / 2, c + r + w / 2, c + r + w / 2], fill=colour)
    d.ellipse([c - r + w / 2, c - r + w / 2, c + r - w / 2, c + r - w / 2], fill=(0, 0, 0, 0))
    im.resize((grid, grid), Image.LANCZOS).save(path)
    return im


def medic(path, grid):
    # A cross on a small dark tile, so it holds on dark ground and on pale concrete.
    n = grid * SS
    im = Image.new('RGBA', (n, n), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    s = n / 32.0
    d.rounded_rectangle([5 * s, 5 * s, 26 * s, 26 * s], radius=3 * s, fill=DARK)
    arm, long_ = 4.5 * s, 14 * s
    cx = cy = 16 * s
    d.rectangle([cx - arm / 2, cy - long_ / 2, cx + arm / 2, cy + long_ / 2], fill=CREAM)
    d.rectangle([cx - long_ / 2, cy - arm / 2, cx + long_ / 2, cy + arm / 2], fill=CREAM)
    out = im.resize((grid, grid), Image.LANCZOS)
    out.save(path)
    return out


def step2x(src_path, dst_path):
    im = Image.open(src_path).convert('RGBA')
    w, h = im.size
    im.resize((w * 2, h * 2), Image.NEAREST).save(dst_path)


def wave_cell(sheet):
    """Copy the plate of cell 1 (hold), clear its shield, draw the wave mark."""
    cell = sheet.crop((64, 0, 128, 64)).convert('RGBA')
    px = cell.load()
    # Clear the interior rows with that row's own inner colour, so the plate
    # gradient stays exactly as the other cells have it.
    for y in range(7, 54):
        inner = px[7, y]
        for x in range(7, 57):
            px[x, y] = inner
    d = ImageDraw.Draw(cell)
    # Three men held behind, then one thick arrow sending them in.
    for x in (12, 21, 30):
        d.rectangle([x, 22, x + 5, 43], fill=CREAM_WARM)
    d.rectangle([40, 28, 49, 37], fill=CREAM_WARM)
    d.polygon([(49, 20), (58, 32), (49, 45)], fill=CREAM_WARM)
    # One amber underline tick, the way the plate already carries a colour bar.
    d.rectangle([40, 47, 58, 49], fill=AMBER)
    return cell


def contrast(a, b):
    def lum(c):
        v = []
        for ch in c[:3]:
            s = ch / 255.0
            v.append(s / 12.92 if s <= 0.04045 else ((s + 0.055) / 1.055) ** 2.4)
        return 0.2126 * v[0] + 0.7152 * v[1] + 0.0722 * v[2]
    la, lb = lum(a), lum(b)
    hi, lo = max(la, lb), min(la, lb)
    return (hi + 0.05) / (lo + 0.05)


def main():
    rev = os.path.join(ROOT, 'art', 'cfrevive')
    os.makedirs(rev, exist_ok=True)
    os.makedirs(os.path.join(ROOT, 'art', 'ui', 'icons'), exist_ok=True)

    # Ring masters: 32 grid. Radius 12.5 canvas, fill 4.0, track 2.0.
    ring(os.path.join(rev, 'revive_ring_fill_32.png'), 32, 12.0, 4.0, CREAM, keyline=1.0)
    ring(os.path.join(rev, 'revive_ring_track_32.png'), 32, 12.0, 2.0, TRACK, keyline=1.0)
    medic(os.path.join(rev, 'revive_medic_32.png'), 32)
    for base in ('revive_ring_fill', 'revive_ring_track', 'revive_medic'):
        step2x(os.path.join(rev, base + '_32.png'), os.path.join(rev, base + '_64.png'))

    sheet_path = os.path.join(ROOT, 'art', 'ui', 'icons', 'order_icons.png')
    sheet = Image.open(sheet_path).convert('RGBA')
    # Idempotent: always rebuild from the first eight cells only.
    sheet = sheet.crop((0, 0, 512, 64))
    wave = wave_cell(sheet)
    out = Image.new('RGBA', (sheet.size[0] + 64, 64), (0, 0, 0, 0))
    out.paste(sheet, (0, 0))
    out.paste(wave, (sheet.size[0], 0))
    out.save(sheet_path)

    man = {
        'set': 'cfrevive',
        'job': 'artist job 23, revive ring over a downed man',
        'grid': 32,
        'sizes': [32, 64],
        'rule': 'the 32 master is drawn at 32 canvas px; the 64 file is that master stepped 2x2, never a resample',
        'device_px': 'a 1280x720 canvas on a 1080 wide landscape phone is scale 0.84375, so 32 canvas = 27 device px',
        'ring': {
            'centre': 'the man, y - 34 canvas px',
            'radius_canvas': 12.0,
            'outer_diameter_canvas': 28.0,
            'fill_width_canvas': 4.0,
            'track_width_canvas': 2.0,
            'keyline_canvas': 1.0,
            'keyline_colour': '#101314',
            'outer_diameter_with_keyline_canvas': 32.0,
            'fill_colour': '#dbe6d6',
            'track_colour': '#737a73',
            'fill_arc_start': 'top, clockwise, the same order the medic works in',
            'cap': 'flat ends, no round cap, the arc stays crisp on the small grid',
            'outer_diameter_device_px': 23.6,
            'outer_diameter_with_keyline_device_px': 27.0,
            'fill_width_device_px': 3.4,
            'track_width_device_px': 1.7,
        },
        'medic_mark': {
            'drawn_at_canvas_px': 14,
            'file': 'revive_medic_32.png, the cross is 13 of the 32 grid so it lands 5 device px',
            'place': 'top of the ring, centre x, its bottom on the ring outer edge at the 12 o\'clock point',
            'tile': 'dark #14181a, so the mark holds on pale concrete as well as on asphalt',
        },
        'contrast': {
            'fill_on_asphalt_#34342f': round(contrast(CREAM, (52, 52, 47)), 2),
            'fill_on_concrete_#968f7c': round(contrast(CREAM, (150, 143, 124)), 2),
            'keyline_on_concrete_#968f7c': round(contrast((16, 19, 20), (150, 143, 124)), 2),
            'track_on_asphalt_#34342f': round(contrast(TRACK, (52, 52, 47)), 2),
            'track_on_concrete_#968f7c': round(contrast(TRACK, (150, 143, 124)), 2),
        },
    }
    with open(os.path.join(rev, 'cfrevive_manifest.json'), 'w') as f:
        json.dump(man, f, indent=2)
        f.write('\n')

    print('ring', man['ring']['outer_diameter_device_px'], 'device px, contrast', man['contrast'])
    print('sheet now', out.size)


if __name__ == '__main__':
    main()
