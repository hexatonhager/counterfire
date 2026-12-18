#!/usr/bin/env python3
"""Generate Phase 3B support-weapon sprites in the Counterfire top-down style.

Output: art/generated/phase3b_support.png (768x128, 6 cells of 128x128).
Keys in order: mortar_tube, recon_drone, attack_jet, smoke_cloud,
shell_marker, smoke_grenade.
Requires Pillow (PYTHONPATH=/tmp/cf_pylibs in this workspace).
"""
from PIL import Image, ImageDraw, ImageFilter
import random

random.seed(41)
S = 128
sheet = Image.new('RGBA', (S * 6, S), (0, 0, 0, 0))


def grain(im, amount=9):
    px = im.load()
    w, h = im.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a > 0:
                n = random.randint(-amount, amount)
                px[x, y] = (max(0, min(255, r + n)), max(0, min(255, g + n)), max(0, min(255, b + n)), a)
    return im


def with_shadow(im, blur=3, off=(3, 4), alpha=110):
    sh = Image.new('RGBA', im.size, (0, 0, 0, 0))
    sh.paste((0, 0, 0, alpha), off, im.split()[3])
    return Image.alpha_composite(sh.filter(ImageFilter.GaussianBlur(blur)), im)


def mortar_tube(d):
    # Baseplate: heavy round plate with a traverse ring.
    d.ellipse((34, 78, 96, 114), fill='#3c4034', outline='#1f221b')
    d.ellipse((42, 84, 88, 108), fill='#4c5141', outline='#2a2d24')
    d.arc((46, 87, 84, 105), 200, 350, fill='#6a7057', width=2)
    # Bipod legs and traverse screw.
    d.line([(62, 70), (40, 46)], fill='#33372c', width=5)
    d.line([(62, 70), (92, 52)], fill='#33372c', width=5)
    d.line([(62, 70), (66, 94)], fill='#2a2d24', width=7)
    d.ellipse((36, 42, 46, 52), fill='#22251d', outline='#55594a')
    d.ellipse((88, 48, 98, 58), fill='#22251d', outline='#55594a')
    # Tube: olive steel with highlight and dark muzzle.
    d.line([(60, 96), (82, 28)], fill='#23261f', width=15)
    d.line([(60, 96), (82, 28)], fill='#5a604b', width=11)
    d.line([(62, 94), (83, 31)], fill='#7c8367', width=3)
    d.ellipse((74, 20, 92, 36), fill='#262920', outline='#6a7057')
    d.ellipse((78, 23, 88, 33), fill='#11130f')
    # Sight bracket and camo band.
    d.rectangle((67, 52, 77, 62), fill='#8b6d3d', outline='#41331e')
    d.line([(70, 46), (72, 40)], fill='#2a2d24', width=2)
    d.rectangle((68, 74, 80, 82), fill='#4a533d')
    # Two ready shells on the ground.
    for sx, sy in [(98, 92), (106, 104)]:
        d.ellipse((sx - 5, sy - 9, sx + 5, sy + 7), fill='#6f7357', outline='#2b2e24')
        d.polygon([(sx - 5, sy - 9), (sx, sy - 17), (sx + 5, sy - 9)], fill='#9a8a5c', outline='#443a22')


def recon_drone(d):
    # Four rotor arms with spinning disc blur.
    for cx, cy in [(34, 34), (94, 34), (34, 94), (94, 94)]:
        d.line([(64, 64), (cx, cy)], fill='#2c312c', width=6)
        d.ellipse((cx - 22, cy - 22, cx + 22, cy + 22), fill=(170, 176, 168, 58), outline=(120, 128, 118, 130))
        d.arc((cx - 22, cy - 22, cx + 22, cy + 22), 20, 160, fill=(210, 214, 206, 150), width=2)
        d.arc((cx - 22, cy - 22, cx + 22, cy + 22), 200, 340, fill=(210, 214, 206, 150), width=2)
        d.ellipse((cx - 5, cy - 5, cx + 5, cy + 5), fill='#1b1e1b')
    # Central body, battery pack and sensor ball.
    d.polygon([(50, 48), (78, 48), (86, 64), (78, 84), (50, 84), (42, 64)], fill='#3d4639', outline='#1b1f18')
    d.polygon([(54, 52), (74, 52), (80, 64), (54, 64)], fill='#56624d')
    d.rectangle((54, 70, 74, 78), fill='#2b3129', outline='#151813')
    d.ellipse((54, 54, 74, 74), fill='#1d2220', outline='#6c7565')
    d.ellipse((59, 59, 69, 69), fill='#7fb6c8', outline='#223036')
    d.ellipse((61, 60, 65, 64), fill='#d9f2f8')
    d.line([(76, 56), (90, 44)], fill='#22251f', width=2)
    d.ellipse((87, 40, 93, 46), fill='#c9a04e')
    # Small amber nav lights on two arms.
    d.ellipse((31, 64, 37, 70), fill='#e6a85a')
    d.ellipse((91, 64, 97, 70), fill='#e6a85a')


def attack_jet(d):
    # Top-down fast jet, nose pointing up.
    body = '#6d776f'
    hi = '#8d978e'
    lo = '#3a423d'
    # Swept wings.
    d.polygon([(64, 44), (18, 86), (18, 102), (52, 90), (64, 86)], fill=body, outline=lo)
    d.polygon([(64, 44), (110, 86), (110, 102), (76, 90), (64, 86)], fill=body, outline=lo)
    d.line([(64, 46), (22, 88)], fill=hi, width=2)
    d.line([(64, 46), (106, 88)], fill=hi, width=2)
    # Tail planes.
    d.polygon([(64, 92), (40, 110), (40, 120), (60, 110)], fill=body, outline=lo)
    d.polygon([(64, 92), (88, 110), (88, 120), (68, 110)], fill=body, outline=lo)
    # Fuselage.
    d.polygon([(64, 8), (74, 42), (76, 82), (72, 112), (56, 112), (52, 82), (54, 42)], fill=body, outline=lo)
    d.line([(64, 10), (64, 110)], fill=hi, width=3)
    d.polygon([(64, 8), (70, 34), (58, 34)], fill='#8f9a92')
    # Canopy.
    d.ellipse((57, 34, 71, 58), fill='#263b44', outline='#18242a')
    d.ellipse((60, 37, 68, 50), fill='#7fb0c4')
    d.line([(60, 43), (68, 43)], fill='#d7edf3', width=2)
    # Engines and exhausts.
    for ex in (55, 73):
        d.rectangle((ex - 5, 96, ex + 5, 118), fill='#2c322e', outline='#171b18')
        d.ellipse((ex - 4, 112, ex + 4, 122), fill='#d98a3c')
        d.ellipse((ex - 2, 114, ex + 2, 120), fill='#f4d27c')
    # Under-wing rocket pods and missiles.
    for sx in (31, 97):
        d.rectangle((sx - 6, 78, sx + 6, 98), fill='#3b443d', outline='#1b211d')
        for k in range(3):
            d.ellipse((sx - 5 + k * 4, 88, sx - 1 + k * 4, 96), fill='#9b5a3c')
    for sx in (24, 104):
        d.line([(sx, 88), (sx, 110)], fill='#c9c3ad', width=3)
        d.polygon([(sx, 110), (sx - 3, 103), (sx + 3, 103)], fill='#d9d2ba')
    # Wing roundels.
    for sx in (44, 84):
        d.ellipse((sx - 8, 76, sx + 8, 90), fill='#d8d2be', outline='#3a423d')
        d.ellipse((sx - 4, 80, sx + 4, 87), fill='#c95a44')


def smoke_cloud(d):
    # Soft layered billows; the view tint and fades it.
    blobs = [(64, 66, 46, 38, 235), (40, 72, 30, 26, 220), (88, 70, 32, 28, 220), (54, 46, 30, 24, 215), (78, 48, 28, 24, 210), (64, 84, 34, 22, 200), (30, 58, 20, 16, 170), (98, 56, 20, 16, 170)]
    for cx, cy, rx, ry, al in blobs:
        d.ellipse((cx - rx, cy - ry, cx + rx, cy + ry), fill=(196, 194, 186, al))
    for cx, cy, rx, ry in [(56, 58, 22, 16), (78, 62, 18, 14), (64, 42, 18, 12)]:
        d.ellipse((cx - rx, cy - ry, cx + rx, cy + ry), fill=(228, 226, 218, 170))
    for cx, cy, rx, ry in [(50, 82, 20, 12), (80, 84, 18, 11)]:
        d.ellipse((cx - rx, cy - ry, cx + rx, cy + ry), fill=(124, 122, 116, 120))


def shell_marker(d):
    # Falling-shell warning diamond with a white shell silhouette.
    d.polygon([(64, 10), (114, 64), (64, 118), (14, 64)], fill=(178, 52, 38, 225), outline=(255, 214, 170, 255))
    d.line([(64, 10), (114, 64), (64, 118), (14, 64), (64, 10)], fill=(255, 226, 190, 255), width=4)
    # Shell body pointing down.
    d.polygon([(64, 34), (77, 58), (77, 88), (64, 100), (51, 88), (51, 58)], fill='#f1ead8', outline='#39201b')
    d.line([(64, 38), (64, 98)], fill='#c9bfa8', width=2)
    d.line([(58, 52), (70, 52)], fill='#b23c2c', width=4)
    d.line([(56, 70), (72, 70)], fill='#b23c2c', width=4)
    # Impact ticks.
    for a, b in [((28, 32), (36, 40)), ((100, 32), (92, 40)), ((24, 96), (34, 88)), ((104, 96), (94, 88))]:
        d.line([a, b], fill=(255, 222, 176, 235), width=3)


def smoke_grenade(d):
    # Canister at an angle with a pale smoke wisp.
    d.line([(72, 64), (82, 86)], fill='#3d4437', width=14)
    d.line([(72, 64), (82, 86)], fill='#59634b', width=10)
    d.line([(74, 66), (82, 84)], fill='#7d896a', width=3)
    d.ellipse((64, 52, 82, 68), fill='#2e342a', outline='#171b15')
    d.rectangle((73, 70, 86, 80), fill='#d8d3c0', outline='#4a4b3f')
    d.rectangle((76, 78, 87, 82), fill='#58b0b8')
    d.line([(70, 54), (60, 48)], fill='#a9a48f', width=3)
    d.arc((56, 50, 76, 66), 180, 330, fill='#c9c6b8', width=2)
    for cx, cy, r, al in [(44, 42, 10, 120), (32, 34, 8, 90), (24, 26, 6, 65)]:
        d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=(200, 202, 196, al))


builders = [mortar_tube, recon_drone, attack_jet, smoke_cloud, shell_marker, smoke_grenade]
for idx, fn in enumerate(builders):
    cell = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    fn(ImageDraw.Draw(cell))
    if idx != 3:
        cell = with_shadow(cell)
    cell = grain(cell, 6 if idx == 3 else 9)
    if idx == 3:
        cell = cell.filter(ImageFilter.GaussianBlur(3.0))
    sheet.paste(cell, (idx * S, 0))

import os
out = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'art', 'generated', 'phase3b_support.png')
sheet.save(out)
print('wrote', out, sheet.size)
