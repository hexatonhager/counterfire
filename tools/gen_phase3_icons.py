#!/usr/bin/env python3
"""Generate Phase 3A anti-vehicle and vehicle weapon icons in the library UI style.

Output: art/ui/icons/weapon_icons_av.png (448x88, 4x2 cells of 112x44).
Keys: recoilless, atgm, grenade, molotov, vehicle_mg, autocannon, rocket_pod, hmg.
Requires Pillow (PYTHONPATH=/tmp/cf_pylibs in this workspace).
"""
from PIL import Image, ImageDraw, ImageFilter
import random

random.seed(31)
W, H = 112, 44
sheet = Image.new('RGBA', (W * 4, H * 2), (0, 0, 0, 0))


def metal(d, pts, base, hi, lo):
    d.polygon(pts, fill=base)
    d.line(pts + [pts[0]], fill=lo, width=1)


def icon(idx, fn):
    im = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    fn(ImageDraw.Draw(im))
    sh = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    sh.paste((0, 0, 0, 110), (2, 3), im.split()[3])
    out = Image.alpha_composite(sh.filter(ImageFilter.GaussianBlur(2)), im)
    px = out.load()
    for y in range(H):
        for x in range(W):
            r, g, b, a = px[x, y]
            if a > 0:
                n = random.randint(-8, 8)
                px[x, y] = (max(0, min(255, r + n)), max(0, min(255, g + n)), max(0, min(255, b + n)), a)
    sheet.paste(out, ((idx % 4) * W, (idx // 4) * H))


def recoilless(d):
    d.line([(54, 38), (46, 28)], fill='#3a3d34', width=3)
    d.line([(54, 38), (62, 28)], fill='#3a3d34', width=3)
    d.line([(54, 38), (54, 26)], fill='#2f322b', width=2)
    metal(d, [(14, 20), (92, 15), (94, 21), (16, 26)], '#6f7357', '#8a8e6c', '#3d4032')
    d.ellipse((11, 19, 19, 27), fill='#2b2e26', outline='#55594a')
    d.ellipse((88, 14, 98, 23), fill='#2b2e26', outline='#55594a')
    d.line([(30, 19), (30, 25)], fill='#4b4e3d', width=2)
    d.line([(70, 16), (70, 22)], fill='#4b4e3d', width=2)
    metal(d, [(46, 23), (66, 21), (66, 28), (46, 31)], '#8b6d3d', '#a18450', '#4c3a21')


def atgm(d):
    metal(d, [(20, 11), (96, 13), (96, 28), (20, 30)], '#5c6840', '#7a8856', '#2e3522')
    d.rectangle((20, 11, 96, 28), outline='#272d1d')
    d.ellipse((92, 12, 101, 29), fill='#39412a', outline='#1f2418')
    d.rectangle((16, 12, 24, 29), fill='#495234', outline='#23281a')
    d.polygon([(6, 19), (20, 12), (20, 28)], fill='#8b7a4a')
    d.line([(6, 19), (20, 13)], fill='#b3a06c')
    d.rectangle((48, 29, 60, 38), fill='#3a3f2c', outline='#1e2116')
    d.rectangle((62, 8, 76, 13), fill='#2a2e22', outline='#171a12')
    d.rectangle((54, 31, 57, 36), fill='#7c8360')


def grenade(d):
    d.ellipse((38, 12, 70, 38), fill='#4d5940', outline='#22281c')
    for x0, y0, x1, y1 in [(44, 18, 48, 34), (52, 15, 52, 36), (60, 16, 64, 35), (42, 26, 66, 26)]:
        d.line([(x0, y0), (x1, y1)], fill='#2e3526', width=2)
    d.rectangle((50, 8, 58, 14), fill='#5b5f52', outline='#23251e')
    d.arc((55, 4, 76, 20), 200, 350, fill='#9aa08c', width=3)
    d.ellipse((48, 6, 60, 14), fill='#8d9280', outline='#2c2e27')


def molotov(d):
    metal(d, [(46, 16), (62, 16), (64, 38), (44, 38)], '#7a8c4a', '#9eb268', '#39421f')
    d.rectangle((50, 6, 58, 16), fill='#6b7b42', outline='#343b20')
    d.rectangle((49, 4, 59, 8), fill='#4a4f3c', outline='#24261d')
    d.line([(54, 6), (64, 2), (70, 8), (66, 13)], fill='#c9bf9f', width=2)
    d.ellipse((64, 1, 73, 9), fill='#d8822e')
    d.ellipse((66, 3, 71, 7), fill='#f1c24a')
    d.rectangle((48, 24, 58, 33), fill='#c7bb95')
    d.line([(51, 26), (51, 31)], fill='#7b3a2a', width=1)
    d.line([(55, 26), (55, 31)], fill='#7b3a2a', width=1)


def vehicle_mg(d):
    metal(d, [(18, 17), (90, 18), (90, 24), (18, 23)], '#3a3d38', '#5b5f57', '#1c1e1b')
    d.rectangle((14, 16, 22, 26), fill='#2b2e2a', outline='#141614')
    d.rectangle((88, 18, 100, 23), fill='#262925', outline='#111311')
    d.rectangle((34, 23, 40, 35), fill='#2a2c28', outline='#141513')
    d.rectangle((24, 25, 48, 37), fill='#4a4c3a', outline='#1e1f18')
    d.line([(52, 12), (84, 12)], fill='#50544c', width=2)
    d.rectangle((46, 24, 64, 30), fill='#5a5d42', outline='#26281d')


def autocannon(d):
    metal(d, [(8, 17), (86, 14), (86, 23), (8, 25)], '#34383a', '#5d6466', '#191b1c')
    d.rectangle((2, 18, 12, 24), fill='#24282a', outline='#101213')
    d.rectangle((52, 17, 62, 24), fill='#4f5557')
    d.rectangle((70, 15, 78, 24), fill='#4a5052')
    d.rectangle((26, 25, 58, 38), fill='#4a5038', outline='#20241a')
    d.rectangle((60, 8, 82, 15), fill='#2e3229', outline='#14160f')


def rocket_pod(d):
    d.rectangle((22, 10, 78, 34), fill='#4d5539', outline='#23281a')
    for row in range(2):
        for c in range(4):
            x = 28 + c * 12
            y = 14 + row * 11
            d.ellipse((x, y, x + 8, y + 8), fill='#22261b', outline='#747b5c')
            d.ellipse((x + 2, y + 2, x + 6, y + 6), fill='#8f6d3e')
    d.rectangle((82, 15, 98, 29), fill='#3a3f2c', outline='#1c1f15')
    d.polygon([(98, 17), (108, 22), (98, 27)], fill='#a58148')
    d.line([(98, 17), (108, 22)], fill='#d0a96a')
    d.rectangle((26, 34, 54, 40), fill='#353a2a', outline='#1a1c14')


def hmg(d):
    metal(d, [(28, 17), (98, 18), (98, 25), (28, 24)], '#30332f', '#5a5f58', '#151715')
    d.rectangle((8, 16, 32, 26), fill='#3b3e39', outline='#171917')
    d.rectangle((94, 18, 108, 24), fill='#232623', outline='#0e100e')
    for x in (52, 64, 76):
        d.rectangle((x, 15, x + 3, 26), fill='#474b45')
    d.line([(40, 27), (30, 40)], fill='#262925', width=3)
    d.line([(54, 27), (64, 40)], fill='#262925', width=3)
    d.line([(44, 38), (60, 38)], fill='#262925', width=3)
    d.rectangle((44, 26, 58, 33), fill='#5e6244', outline='#25281b')


if __name__ == '__main__':
    for i, fn in enumerate([recoilless, atgm, grenade, molotov, vehicle_mg, autocannon, rocket_pod, hmg]):
        icon(i, fn)
    out = 'art/ui/icons/weapon_icons_av.png'
    sheet.save(out)
    print('saved', out, sheet.size)
