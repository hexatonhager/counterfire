"""Counterfire picker rail at 1280x720 and 1080x608 (and 1558x720 for company).

The rail was drawn for the 1558 list. The scrolling list also fits 9 rows at
1280x720 and 7 at 1080x608, where the gap to the detail panel is the same 18 px
but the rows are shorter, so the rail is shorter too. This puts the same 4 px
rail and amber thumb on the real row list rect for all three cases and prints
the px gap at each canvas.

Every number here is computed from ui/game_ui.gd (loadout_layout and
loadout_scroll_track): cards x 46, gap to detail 18, rail 7 px off the card
edge, rail 4 px wide, thumb 4 px wide and never under 24 px tall.
"""
import json
import os
import subprocess

import pnglib as P

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(ROOT, "art", "cfpickerrail1280")
TMP = os.path.join(HERE, "tmp_rails")
FONT_SEMI = os.path.join(ROOT, "assets", "fonts", "BarlowCondensed-SemiBold.ttf")
FONT_BOLD = os.path.join(ROOT, "assets", "fonts", "BarlowCondensed-Bold.ttf")

TRACK = (26, 33, 41, 217)
TRACK_EDGE = (17, 22, 28, 230)
THUMB = (201, 162, 90, 255)
THUMB_CORE = (226, 196, 132, 255)
CAP = (34, 42, 51, 255)
CARD = (15, 20, 24, 255)
CARD_SEL = (22, 28, 33, 255)
CARD_EDGE = (110, 107, 87, 255)
AMBER = (201, 162, 90)
BONE = (242, 235, 214)
MUTED = (148, 143, 126)
DETAIL = (11, 16, 20, 246)
SHEET_BACK = (8, 10, 12)

RAIL_W = 4
THUMB_MIN = 24
GAP_CARDS_DETAIL = 18.0
RAIL_OFF_CARDS = 7.0

# canvas, card x, card w, card top, card bottom, rows, gap, font scale
CASES = [
    {"tag": "1280x720", "w": 1280, "h": 720, "x": 46.0, "card_w": 588.8, "top": 190.0,
     "bottom": 648.0, "rows": 9, "gap": 6.0, "S": 1.0},
    {"tag": "1080x608", "w": 1080, "h": 608, "x": 46.0, "card_w": 496.8, "top": 190.0,
     "bottom": 536.0, "rows": 7, "gap": 6.0, "S": 1.3},
    {"tag": "1558x720", "w": 1558, "h": 720, "x": 46.0, "card_w": 640.0, "top": 204.0,
     "bottom": 616.0, "rows": 5, "gap": 6.0, "S": 1.0},
]


def text_png(txt, font, size, color, name):
    path = os.path.join(TMP, name + ".png")
    subprocess.run(["convert", "-background", "none", "-fill", "#%02x%02x%02x" % color,
                    "-font", font, "-pointsize", str(size), "-kerning", "0", "label:" + txt,
                    "PNG32:" + path], check=True)
    return P.read_png(path)


def fill(px, w, h, x, y, rw, rh, col):
    P.fill_rect(px, w, h, int(round(x)), int(round(y)), int(round(rw)), int(round(rh)), col)


def build(case):
    w, h = case["w"], case["h"]
    x, card_w, top, bottom = case["x"], case["card_w"], case["top"], case["bottom"]
    rows, gap, S = case["rows"], case["gap"], case["S"]
    ch = (bottom - top - gap * (rows - 1)) / rows
    img = P.new(w, h, (26, 30, 26, 255))
    # Faint map field, so the list and the rail read against something.
    for gx in range(0, w, 48):
        fill(img, w, h, gx, 0, 1, h, (30, 35, 30, 255))
    for gy in range(0, h, 48):
        fill(img, w, h, 0, gy, w, 1, (30, 35, 30, 255))
    # Detail panel stand-in, so the gap the rail sits in is visible.
    detail_x = x + card_w + GAP_CARDS_DETAIL
    fill(img, w, h, detail_x, top, w - 46 - detail_x, bottom - top, DETAIL)
    fill(img, w, h, detail_x, top, w - 46 - detail_x, 1, (110, 107, 87, 200))
    # Rows.
    for i in range(rows):
        y = top + i * (ch + gap)
        sel = i == 1
        fill(img, w, h, x, y, card_w, ch, CARD_EDGE)
        fill(img, w, h, x + 1, y + 1, card_w - 2, ch - 2, CARD_SEL if sel else CARD)
        if sel:
            fill(img, w, h, x + 1, y + 1, 4, ch - 2, AMBER + (255,))
        t2, h2, p2 = text_png("SLOT %d  \u00b7  SQUAD ROW" % (i + 1), FONT_BOLD,
                              max(12, int(round(20 * S))), BONE, "t_%s_%d" % (case["tag"], i))
        P.over(img, w, h, p2, t2, h2, int(round(x + 16)), int(round(y + ch * 0.5 - h2 * 0.5)))
    # Rail: 7 px off the card edge, in the 18 px gap.
    rail_x = x + card_w + RAIL_OFF_CARDS
    track_h = bottom - top
    for yy in range(0, int(round(track_h)), 16):
        fill(img, w, h, rail_x, top + yy, RAIL_W, min(16, track_h - yy), TRACK)
        fill(img, w, h, rail_x + RAIL_W - 1, top + yy, 1, min(16, track_h - yy), TRACK_EDGE)
    # Caps at both ends.
    fill(img, w, h, rail_x - 2, top - 4, 8, 6, CAP)
    fill(img, w, h, rail_x - 2, bottom - 2, 8, 6, CAP)
    # Thumb: 4 of 12 slots at the scrolled position (rows 5 to 12 shown).
    vis, total, first = rows, 12, 4
    thumb_h = max(THUMB_MIN, int(round(track_h * vis / float(total))))
    for f in (first,):
        ty = top + (track_h - thumb_h) * float(f) / float(max(1, total - vis))
        fill(img, w, h, rail_x, ty, RAIL_W, thumb_h, THUMB)
        fill(img, w, h, rail_x, ty, 1, thumb_h, THUMB_CORE)
    # Caption.
    cap = "%s  rows %d  card %.1f x %.1f  rail x %d  track %d  thumb %d  gap card->detail %d  rail->detail %d" % (
        case["tag"], rows, card_w, ch, int(round(rail_x)), int(round(track_h)), thumb_h,
        int(GAP_CARDS_DETAIL), int(round(detail_x - (rail_x + RAIL_W))))
    cw_, ch_, cpx_ = text_png(cap, FONT_SEMI, 22 if w > 1200 else 18, MUTED, "cap_%s" % case["tag"])
    P.over(img, w, h, cpx_, cw_, ch_, 46, 10)
    name = "rail_%s.png" % case["tag"]
    P.write_png(os.path.join(OUT, name), w, h, img)
    return name, {
        "canvas": case["tag"], "rows": rows, "card_w": round(card_w, 1), "card_h": round(ch, 2),
        "rail_x": int(round(rail_x)), "rail_w": RAIL_W, "track_y": int(top), "track_h": int(round(track_h)),
        "thumb_h_4_of_12": thumb_h, "thumb_min_h": THUMB_MIN,
        "gap_card_to_detail": int(GAP_CARDS_DETAIL),
        "gap_rail_to_detail": int(round(detail_x - (rail_x + RAIL_W))),
        "rail_offset_from_card": int(RAIL_OFF_CARDS),
    }


def contact(sheets):
    gap = 10
    w = max(s[1] for s in sheets) + 2 * gap
    h = sum(s[2] for s in sheets) + gap * (len(sheets) + 1)
    img = P.new(w, h, SHEET_BACK + (255,))
    y = gap
    for name, sw, sh, _ in sheets:
        _, _, spx = P.read_png(os.path.join(OUT, name))
        P.over(img, w, h, spx, sw, sh, (w - sw) // 2, y)
        y += sh + gap
    P.write_png(os.path.join(OUT, "contact_rail_three_cases.png"), w, h, img)
    return w, h


def main():
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(TMP, exist_ok=True)
    sheets, runs = [], []
    for case in CASES:
        name, run = build(case)
        sheets.append((name, case["w"], case["h"], run))
        runs.append(run)
    cw_, ch_ = contact(sheets)
    with open(os.path.join(OUT, "cfpickerrail1280_manifest.json"), "w") as f:
        json.dump({
            "base": "35b9f99",
            "note": "The same 4 px rail and amber thumb on the real row list rect at all three canvases. Geometry read from loadout_layout and loadout_scroll_track. The gap from the card edge to the detail panel is 18 px at all three; the rail sits 7 px off the card edge, so 11 px clear of the detail panel.",
            "rail_w": RAIL_W, "thumb_min_h": THUMB_MIN,
            "contact": "contact_rail_three_cases.png (%dx%d)" % (cw_, ch_),
            "runs": runs, "files": [s[0] for s in sheets] + ["contact_rail_three_cases.png"],
        }, f, indent=1)
    for r in runs:
        print("%-10s rows %d  card %.1fx%.1f  rail x %d w %d  track %d  thumb %d  gap card->detail %d  rail->detail %d" % (
            r["canvas"], r["rows"], r["card_w"], r["card_h"], r["rail_x"], r["rail_w"],
            r["track_h"], r["thumb_h_4_of_12"], r["gap_card_to_detail"], r["gap_rail_to_detail"]))
    print("wrote:", ", ".join(s[0] for s in sheets), "contact_rail_three_cases.png")


if __name__ == "__main__":
    main()
