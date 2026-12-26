#!/usr/bin/env python3
"""True phone size sheet: the CF battle HUD at 2400x1080 with the two art
changes in place, the 27 device px minimap marks and the 32 device px rank
medal in the phone roster row, so Jameson can see them in one picture.

Every panel here is device pixels for a 2400x1080 phone (scale 1.5, logical
1600x720, phone_wide). The panels are cut at their real rects and sizes from
the code:
  ui/game_ui.gd        unit_card_layout(1600x720, 3) -> cards (190x66 canvas),
                       minimap (10, 268, 190, 108) canvas
  ui/game_ui.gd        slim_roster_rect(1600x720) -> (1270, 96, 320, 500) canvas
  ui/cf_hud_draw.gd    roster row_h = clamp((500 - 72 - 10) / 12, 22, 52.5)
  ui/cf_roster_draw.gd compact row: rank_s = min(21.3, row_h - 10), medal at
                       rank_x 42, big row (col_w 308 >= 280), name tx 67.3
  ui/cf_battle_draw.gd _draw_minimap: marks 18 canvas = 27 device, ammo 12
Text, squad names and statuses are sample values. This is a drawing of the
HUD at the real sizes, not a screenshot.
"""
import os
from PIL import Image, ImageDraw, ImageFont

ROOT = "/mnt/archil/buffy/work/wt_hudsheet"
OUT = os.path.join(ROOT, "art_review", "cf_hudsheet", "cf_hudsheet.png")
ART = os.path.join(ROOT, "art", "ui")
FONTS = os.path.join(ROOT, "assets", "fonts")

S = 1.5
ICONS = os.path.join(ART, "icons")

# Palette from ui/cf_theme.gd
COL_BORDER = (110, 107, 87, 115)
COL_AMBER = (201, 162, 90, 255)
COL_AMBER_DARK = (119, 96, 47, 255)
COL_MUTED = (148, 143, 126, 255)
COL_DIM = (94, 93, 83, 255)
COL_US = (126, 157, 166, 255)
COL_GOOD = (138, 163, 122, 255)
COL_WARN = (201, 162, 90, 255)
COL_BAD = (184, 86, 74, 255)

F_REG = os.path.join(FONTS, "BarlowCondensed-Regular.ttf")
F_SEMI = os.path.join(FONTS, "BarlowCondensed-SemiBold.ttf")
F_BOLD = os.path.join(FONTS, "BarlowCondensed-Bold.ttf")
F_DEJ = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"
F_DEJB = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
F_MONO = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf"

BG = (16, 20, 24)
TXT = (232, 224, 206)
NOTE = (165, 162, 150)


def font(path, canvas_px):
    return ImageFont.truetype(path, int(round(canvas_px * S)))


def fill_a(img, box, rgba):
    """Alpha-composite a flat rectangle onto img."""
    x0, y0, x1, y1 = [int(round(v)) for v in box]
    if x1 <= x0 or y1 <= y0:
        return
    ov = Image.new("RGBA", (x1 - x0, y1 - y0), rgba)
    img.alpha_composite(ov, (x0, y0))


def border(img, box, rgba, w_canvas):
    w = int(round(w_canvas * S))
    x0, y0, x1, y1 = [int(round(v)) for v in box]
    for i in range(max(1, w)):
        ov = Image.new("RGBA", (x1 - x0, 1), rgba)
        img.alpha_composite(ov, (x0, y0 + i))
        img.alpha_composite(ov, (x0, y1 - 1 - i))
        ov2 = Image.new("RGBA", (1, y1 - y0), rgba)
        img.alpha_composite(ov2, (x0 + i, y0))
        img.alpha_composite(ov2, (x1 - 1 - i, y0))


_TILES = {}


def tile(sheet, cols, cell_w, cell_h, index, alpha=1.0):
    key = (sheet, cols, cell_w, cell_h, index, alpha)
    if key in _TILES:
        return _TILES[key]
    im = Image.open(os.path.join(ICONS, sheet)).convert("RGBA")
    c, r = index % cols, index // cols
    t = im.crop((c * cell_w, r * cell_h, (c + 1) * cell_w, (r + 1) * cell_h))
    if alpha < 1.0:
        t.putalpha(t.getchannel("A").point(lambda v: int(v * alpha)))
    _TILES[key] = t
    return t


def icon(img, sheet, cols, cell_w, cell_h, index, cx, cy, size_canvas, alpha=1.0):
    """Draw one sheet cell centred on canvas point (cx, cy), edge size_canvas."""
    t = tile(sheet, cols, cell_w, cell_h, index, alpha)
    size = size_canvas * S
    # _icon scales by max(cell) so a square cell lands at size x size device px.
    tw = max(1, int(round(size)))
    th = max(1, int(round(size)))
    t = t.resize((tw, th), Image.LANCZOS)
    img.alpha_composite(t, (int(round(cx * S - tw / 2.0)), int(round(cy * S - th / 2.0))))


def text(img, x, y, s, path, size_canvas, rgba, anchor="la"):
    d = ImageDraw.Draw(img)
    d.text((x * S, y * S), s, font=font(path, size_canvas), fill=rgba, anchor=anchor)


def text_right(img, x_right, y, s, path, size_canvas, rgba):
    d = ImageDraw.Draw(img)
    d.text((x_right * S, y * S), s, font=font(path, size_canvas), fill=rgba, anchor="ra")


MM_KEYS = ["friendly_unit", "friendly_squad", "enemy_infantry", "enemy_vehicle",
           "unknown_contact", "objective", "hostage_vip", "ied", "ammo_cache"]
MM_INDEX = {"friendly_squad": 1, "enemy_infantry": 2, "unknown_contact": 4,
            "objective": 5, "ammo_cache": 8}

# OLD DISTRICT 1920x1080, the same map and spots as art_review/cf_marks18.
WW, WH = 1920.0, 1080.0
PATCHES = [
    ((0.52, 0.52, 0.48, 0.42), (720, 180, 380, 260)),
    ((0.52, 0.52, 0.48, 0.42), (1500, 180, 340, 240)),
    ((0.42, 0.39, 0.32, 0.35), (40, 700, 360, 340)),
    ((0.60, 0.55, 0.42, 0.35), (1520, 700, 360, 340)),
    ((0.42, 0.39, 0.32, 0.35), (680, 720, 260, 220)),
]
MARKS = [
    ("objective", 1400.0, 540.0, 0.9),
    ("friendly_squad", 960.0, 540.0, 0.95),
    ("friendly_squad", 930.0, 512.0, 0.95),
    ("friendly_squad", 990.0, 566.0, 0.95),
    ("friendly_squad", 1210.0, 470.0, 0.95),
    ("friendly_squad", 1018.0, 505.0, 0.95),
    ("friendly_squad", 900.0, 570.0, 0.95),
    ("enemy_infantry", 1200.0, 640.0, 1.0),
    ("enemy_infantry", 1265.0, 612.0, 1.0),
    ("unknown_contact", 1490.0, 430.0, 0.8),
    ("ammo_cache", 1150.0, 500.0, 0.85),
]

# ---------------------------------------------------------------- left column
LC = (0.0, 40.0, 220.0, 406.0)  # canvas crop of the HUD, left column
LW, LH = int((LC[2] - LC[0]) * S), int((LC[3] - LC[1]) * S)


def build_left():
    img = Image.new("RGBA", (LW, LH), (46, 45, 40, 255))
    # A hint of the battlefield behind the panels: ground and a road.
    d = ImageDraw.Draw(img)
    d.rectangle([0, 400, LW, 470], fill=(38, 41, 45, 255))
    d.rectangle([0, 150, 120, 174], fill=(34, 37, 41, 255))
    d.rectangle([240, 330, LW, 352], fill=(34, 37, 41, 255))

    def P(cx, cy):
        return ((cx - LC[0]), (cy - LC[1]))

    cards = [("ALPHA", "ENGAGED  11/12", 0), ("BRAVO", "MOVING  10/12", 1), ("CHARLIE", "IN COVER  12/12", 2)]
    text(img, *P(10, 88), "YOUR FORCE  ·  TAP TO PICK", F_SEMI, 17, COL_AMBER)
    for i, (nm, sub, sel) in enumerate(cards):
        cx, cy, cw, ch = 10.0, 52.0 + i * 72.0, 190.0, 66.0
        x, y = P(cx, cy)
        fill_a(img, (x * S, y * S, (x + cw) * S, (y + ch) * S),
               (20, 28, 36, 242) if sel == 0 else (12, 17, 22, 235))
        border(img, (x * S, y * S, (x + cw) * S, (y + ch) * S),
               COL_AMBER if sel == 0 else COL_BORDER, 1.0)
        if sel == 0:
            fill_a(img, (x * S, y * S, (x + 3) * S, (y + ch) * S), COL_AMBER)
        icx, icy = P(cx + 6 + 17, cy + 33)
        icon(img, "unit_icons.png", 5, 64, 64, 0, icx, icy, 34, 0.95)
        tx = cx + 12 + 34
        text(img, *P(tx, cy + 2), nm, F_BOLD, 16, (242, 235, 214))
        text(img, *P(tx, cy + 19), sub, F_SEMI, 10, COL_MUTED)

    # minimap panel (10, 268, 190, 108) canvas, same draw code as _draw_minimap
    mx, my, mw, mh = 10.0, 288.0, 190.0, 108.0
    x, y = P(mx, my)
    fill_a(img, (x * S, y * S, (x + mw) * S, (y + mh) * S), (9, 14, 18, 240))
    border(img, (x * S, y * S, (x + mw) * S, (y + mh) * S), COL_BORDER, 1.0)
    fill_a(img, (x * S, y * S, (x + 3) * S, (y + mh) * S), COL_AMBER_DARK)
    pad = 5.0
    mrx, mry, mrw, mrh = mx + pad, my + pad, mw - pad * 2, mh - pad * 2
    sc = min(mrw / WW, mrh / WH)
    offx = mrx + (mrw - WW * sc) / 2.0
    offy = mry + (mrh - WH * sc) / 2.0
    ox, oy = P(offx, offy)
    fill_a(img, (ox * S, oy * S, (ox + WW * sc) * S, (oy + WH * sc) * S), (76, 73, 62, 255))
    ov = Image.new("RGBA", img.size, (0, 0, 0, 0))
    od = ImageDraw.Draw(ov)
    for col, (px, py, pw, ph) in PATCHES:
        c = tuple(int(v * 255) for v in col[:3]) + (int(col[3] * 255),)
        od.rectangle([(ox + px * sc) * S, (oy + py * sc) * S,
                      (ox + (px + pw) * sc) * S, (oy + (py + ph) * sc) * S], fill=c)
    od.rectangle([ox * S, (oy + 480 * sc) * S, (ox + WW * sc) * S, (oy + 600 * sc) * S],
                 fill=(34, 37, 41, 255))
    img.alpha_composite(ov)
    for key, wx, wy, a in MARKS:
        size = 18.0 if key != "ammo_cache" else 12.0
        cx = offx + wx * sc
        cy = offy + wy * sc
        cxp, cyp = P(cx, cy)
        if key == "ammo_cache":
            icon(img, "minimap_markers.png", 4, 24, 24, MM_INDEX[key], cxp, cyp, size, a)
        else:
            icon(img, "minimap_markers.png", 4, 24, 24, MM_INDEX[key], cxp, cyp, size, a)
    return img


# ---------------------------------------------------------------- phone roster
RR = (1270.0, 96.0, 320.0, 500.0)  # slim_roster_rect at 1600x720, phone_wide
RW, RH = int(RR[2] * S), int(RR[3] * S)

MEN = [
    ("REYES", "TEAM LEAD", "sergeant", "27/120", "COVER", 0.91, "crouch"),
    ("DIAZ", "MEDIC · 2 KITS", "corporal", "30/150", "STAND", 0.84, "stand"),
    ("KOWALSKI", "RIFLEMAN", "private", "19/110", "COVER", 0.72, "crouch"),
    ("BRENNAN", "RIFLEMAN", "private", "22/110", "PRONE", 0.55, "prone"),
    ("OKAFOR", "SAW GUNNER", "staff_sergeant", "60/200", "STAND", 0.97, "stand"),
    ("LINDQVIST", "RIFLEMAN", "private", "24/110", "COVER", 0.66, "crouch"),
    ("HAYES", "GRENADIER", "corporal", "17/90", "STAND", 0.48, "stand"),
    ("MERCER", "ENG · AV2 IED1", "corporal", "21/100", "COVER", 0.88, "crouch"),
    ("TANAKA", "MARKSMAN", "sergeant", "5/40", "PRONE", 0.61, "prone"),
    ("VOSS", "RIFLEMAN", "private", "26/110", "COVER", 0.35, "crouch"),
    ("PRICE", "RIFLEMAN", "warrant", "18/110", "STAND", 0.79, "stand"),
    ("ADEYEMI", "RIFLEMAN", "officer", "23/110", "COVER", 0.93, "crouch"),
]
RANKS = {"private": 0, "corporal": 1, "sergeant": 2, "staff_sergeant": 3, "warrant": 4, "officer": 5}
STANCE = {"stand": 0, "crouch": 1, "prone": 2}


def build_roster():
    img = Image.new("RGBA", (RW, RH), (0, 0, 0, 0))
    rx, ry = 0.0, 0.0
    rw, rh = RR[2], RR[3]
    # Panel: fill, border, accent bar at top.
    fill_a(img, (0, 0, RW, RH), (10, 15, 20, 237))
    border(img, (0, 0, RW, RH), COL_BORDER, 1.0)
    fill_a(img, (0, 0, RW, int(round(3 * S))), COL_US)

    def P(cx, cy):
        return ((cx - rx), (cy - ry))

    x, y = P(rx + 16, ry + 10)
    text(img, x, y, "ALPHA", F_BOLD, 34, (242, 235, 214))
    x, y = P(rx + 16, ry + 52)
    text(img, x, y, "US ARMY · EFF 11/12 · MORALE 78%", F_SEMI, 16, COL_MUTED)
    emb = Image.open(os.path.join(ART, "emblems", "emblem_us_army.png")).convert("RGBA")
    emb = emb.resize((int(round(52 * S)), int(round(52 * S))), Image.LANCZOS)
    ex, ey = P(rx + rw - 66, ry + 8)
    img.alpha_composite(emb, (int(round(ex * S)), int(round(ey * S))))

    head_h = 72.0
    row_y = ry + head_h
    n_men = 12
    row_h = min(max((rh - head_h - 10.0) / n_men, 22.0), 52.5)
    col_w = rw - 12.0
    for idx, (nm, role, rank, ammo, posture, hp, stance) in enumerate(MEN):
        rr_x = rx + 6
        rr_y = row_y + idx * row_h
        rr_h = row_h - 1.5
        a = P(rr_x, rr_y)
        fill_a(img, (a[0] * S, a[1] * S, (a[0] + col_w) * S, (a[1] + rr_h) * S),
               (18, 24, 31, 204) if idx % 2 == 0 else (15, 20, 27, 184))
        big = col_w >= 280.0
        stance_col = COL_US if stance == "crouch" else (COL_AMBER if stance == "prone" else COL_MUTED)
        badge_s = min(34.0 if big else 20.0, rr_h - 4.0)
        bx = rr_x + (6 if big else 4)
        by = rr_y + (rr_h - badge_s) * 0.5
        b = P(bx, by)
        fill_a(img, (b[0] * S, b[1] * S, (b[0] + badge_s) * S, (b[1] + badge_s) * S),
               (stance_col[0], stance_col[1], stance_col[2], 36))
        border(img, (b[0] * S, b[1] * S, (b[0] + badge_s) * S, (b[1] + badge_s) * S),
               (stance_col[0], stance_col[1], stance_col[2], 166), 1.0)
        icon(img, "stance_icons.png", 3, 56, 56, STANCE[stance],
             bx + badge_s * 0.5, by + badge_s * 0.5, badge_s - 2.0, 0.95)
        tx = rr_x + (46.0 if big else 28.0)
        rank_s = min(21.3, rr_h - 10.0)
        rank_x = rr_x + (42.0 if big else 26.0)
        # The change under review: the 21.3 canvas = 32 device medal in the phone row.
        icon(img, "rank_medals.png", 6, 64, 64, RANKS[rank],
             rank_x + rank_s * 0.5, rr_y + rr_h * 0.5, rank_s, 0.9)
        tx = rank_x + rank_s + 4.0
        p = P(tx, rr_y + 1.0)
        text(img, p[0], p[1], nm, F_SEMI, 20, (237, 227, 204))
        p = P(tx, rr_y + rr_h * 0.5 + 2.0)
        text(img, p[0], p[1], role, F_REG, 14, COL_MUTED)
        rx_r = rr_x + col_w - 6.0
        p = P(rx_r, rr_y + 1.0)
        text_right(img, p[0], p[1], ammo, F_BOLD, 17, (235, 224, 201))
        p = P(rx_r, rr_y + rr_h * 0.5 + 2.0)
        pcol = COL_AMBER if posture == "PRONE" else (COL_US if posture == "COVER" else COL_MUTED)
        text_right(img, p[0], p[1], posture, F_SEMI, 14, pcol)
        # health bar: (rr.x + 4, rr.end.y - 4.5, rr.size.x - 8, 3.2)
        bar_x = rr_x + 4.0
        bar_y = rr_y + rr_h - 4.5
        bar_w = col_w - 8.0
        gf = P(bar_x, bar_y)
        fill_a(img, (gf[0] * S, gf[1] * S, (gf[0] + bar_w) * S, (gf[1] + 3.2) * S), (12, 15, 18, 240))
        hc = COL_GOOD if hp > 0.55 else (COL_WARN if hp > 0.28 else COL_BAD)
        fill_a(img, (gf[0] * S, gf[1] * S, (gf[0] + bar_w * hp) * S, (gf[1] + 3.2) * S), hc)
    return img


# --------------------------------------------------------------------- compose
left = build_left()
roster = build_roster()

W, H = 1400, 2400
img = Image.new("RGBA", (W, H), BG + (255,))
d = ImageDraw.Draw(img)

f_head = ImageFont.truetype(F_DEJB, 30)
f_sub = ImageFont.truetype(F_DEJ, 19)
f_small = ImageFont.truetype(F_DEJ, 15)
f_mono = ImageFont.truetype(F_MONO, 15)
f_cap = ImageFont.truetype(F_DEJB, 21)

d.text((48, 22), "Counterfire battle HUD at true phone size: both art changes in place", font=f_head, fill=TXT)
d.text((48, 64), "2400x1080 phone, canvas scale 1.5, logical 1600x720. Every panel is device pixels, 1:1, never resized.", font=f_sub, fill=NOTE)
d.text((48, 92), "Minimap marks 18 canvas = 27 device (minimap_markers.png). Rank medal 21.3 canvas = 32 device (rank_medals.png).", font=f_sub, fill=NOTE)
d.text((48, 120), "Rects and sizes from ui/cf_hud_draw.gd, ui/game_ui.gd and ui/cf_roster_draw.gd. Text and statuses are sample values; a drawing, not a screenshot.", font=f_small, fill=(130, 128, 118))

# --- row A: left column and roster, both 1:1
AX, AY = 48, 178
d.text((AX, AY - 30), "LEFT COLUMN, 1:1", font=f_cap, fill=TXT)
img.alpha_composite(left, (AX, AY))
d.rectangle([AX, AY, AX + left.width - 1, AY + left.height - 1], outline=(52, 60, 68))

BX = AX + left.width + 82
d.text((BX, AY - 30), "PHONE ROSTER, 1:1  (320 x 500 canvas = 480 x 750 device)", font=f_cap, fill=TXT)
img.alpha_composite(roster, (BX, AY))
d.rectangle([BX, AY, BX + roster.width - 1, AY + roster.height - 1], outline=(52, 60, 68))

NX = BX + roster.width + 42
ny = AY
d.text((NX, ny), "LEFT", font=f_cap, fill=COL_AMBER)
notes_l = [
    "3 squad cards, 285x99 device,",
    "at canvas y 52, 124, 196.",
    "minimap (10, 288, 190, 108) canvas",
    "= 285x162 device, under them.",
    "",
    "each mark 18 canvas = 27 device:",
    "the 24 px cell drawn at 1.5x,",
    "whole pixels, no blur.",
    "",
    "one 27 device mark on this panel",
    "covers 198 m of OLD DISTRICT.",
    "",
    "ammo cache stays 12 canvas =",
    "18 device, a 0.75x shrink.",
]
for i, s in enumerate(notes_l):
    d.text((NX, ny + 32 + i * 22), s, font=f_small, fill=NOTE)

ny2 = ny + 360
d.text((NX, ny2), "ROSTER", font=f_cap, fill=COL_AMBER)
notes_r = [
    "12 men, one column,",
    "row 462x50 device.",
    "",
    "medal 32 device px, centre",
    "at x 52.6, name starts 67.3.",
    "",
    "six chevrons down the column:",
    "private, corporal, sergeant,",
    "staff sergeant, warrant, officer.",
    "",
    "an inactive man draws at 0.35.",
    "",
    "the shipped row is tight: name",
    "20 and role 14 in a 34.8 canvas",
    "row, over the health bar. that is",
    "the code today, not a change here.",
]
for i, s in enumerate(notes_r):
    d.text((NX, ny2 + 32 + i * 22), s, font=f_small, fill=NOTE)

# --- zoom row
ZY = AY + roster.height + 56
d.text((AX, ZY), "ZOOM 2x, FOR THE EYE ONLY. NOT TRUE SIZE.", font=f_cap, fill=(243, 184, 87))
rz = roster.crop((0, 0, roster.width, int(round((72.0 + 3 * 34.83) * S))))
rz = rz.resize((rz.width * 2, rz.height * 2), Image.NEAREST)
d.text((AX, ZY + 34), "phone roster head and 3 rows, 2x nearest, so you can read the chevrons and the stance chips", font=f_small, fill=NOTE)
img.alpha_composite(rz, (AX, ZY + 58))

mm_x_in_crop = int(round((10.0 - LC[0]) * S))
mm_y_in_crop = int(round((288.0 - LC[1]) * S))
mm = left.crop((mm_x_in_crop, mm_y_in_crop, mm_x_in_crop + int(round(190 * S)), mm_y_in_crop + int(round(108 * S))))
mmz = mm.resize((mm.width * 2, mm.height * 2), Image.NEAREST)
MMZ_Y = ZY + 58 + rz.height + 46
d.text((AX, MMZ_Y - 30), "minimap, 2x nearest, the same panel as above", font=f_small, fill=NOTE)
img.alpha_composite(mmz, (AX, MMZ_Y))

# medal callout: 6x from the roster panel, row 0
med_cx = int(round((42.0 + 21.3 * 0.5) * S))
med_cy = int(round((72.0 + 33.33 * 0.5) * S))
med = roster.crop((med_cx - 18, med_cy - 18, med_cx + 18, med_cy + 18))
medz = med.resize((med.width * 6, med.height * 6), Image.NEAREST)
MX = AX + mmz.width + 70
d.text((MX, MMZ_Y - 30), "one row's medal chip at 6x", font=f_small, fill=NOTE)
img.alpha_composite(medz, (MX, MMZ_Y))
d.text((MX + medz.width + 30, MMZ_Y + 6), "the medal is the 64 px cell", font=f_small, fill=NOTE)
d.text((MX + medz.width + 30, MMZ_Y + 28), "drawn at 21.3 canvas = 32 device,", font=f_small, fill=NOTE)
d.text((MX + medz.width + 30, MMZ_Y + 50), "0.5x, tint 0.9 when active.", font=f_small, fill=NOTE)

# --- numbers
NY = MMZ_Y + mmz.height + 40
d.text((AX, NY), "THE TWO CHANGES, IN NUMBERS", font=f_cap, fill=TXT)
rows = [
    ("minimap mark", "18 canvas", "27 device", "24 px cell at 1.5x", "198 m on district"),
    ("ammo cache mark", "12 canvas", "18 device", "24 px cell at 0.75x", "88 m on district"),
    ("rank medal, roster row", "21.3 canvas", "32 device", "64 px cell at 0.5x, over a 50 device row"),
    ("rank medal, desktop row", "21.3 canvas", "21.3 device", "64 px cell at 0.33x, unchanged"),
]
cols = [AX, AX + 290, AX + 450, AX + 590, AX + 900]
for i, h in enumerate(["item", "canvas px", "device px", "from the master", "note"]):
    d.text((cols[i], NY + 36), h, font=f_mono, fill=NOTE)
d.line([AX, NY + 58, W - 48, NY + 58], fill=(60, 70, 80))
for r, row in enumerate(rows):
    for i, v in enumerate(row):
        d.text((cols[i], NY + 68 + r * 24), v, font=f_mono, fill=TXT if i == 0 else NOTE)

CY = NY + 68 + len(rows) * 24 + 26
d.text((AX, CY), "WHAT TO CHECK ON THE PHONE", font=f_cap, fill=TXT)
checks = [
    "the minimap marks (squads, enemies, unknown, objective, ammo cache) read at arm's length on the 285x162 panel",
    "the rank chevron chip beside each name is readable and clears the name: name starts at 67.3 canvas",
    "the medal clears the health bar: row 34.83 canvas, chip 21.3, bottom edge 3.5 canvas above the bar line",
    "all six chevrons read apart: private one stripe up to officer at the bottom of the column",
    "no layout, hit box or desktop roster change: the same art drawn at a bigger size",
]
for i, c in enumerate(checks):
    d.text((AX, CY + 34 + i * 24), "- " + c, font=f_small, fill=NOTE)

os.makedirs(os.path.dirname(OUT), exist_ok=True)
img.convert("RGB").save(OUT, "PNG", optimize=True)
print("wrote %s %dx%d %d B" % (OUT, W, H, os.path.getsize(OUT)))
