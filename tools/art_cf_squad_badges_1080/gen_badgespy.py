"""Counterfire deploy picker rows with the two special squads, at 1080x608 and
1558x720, under the game's own measure rule.

Job: re-check the special forces and suicide bomber marks and the picker row
sheets at 1080x608, plus a 1558x720 pass, with the same 4 px rule as the rail
art (a 4 px amber pick bar on the selected row).

Every number is computed the way ui/game_ui.gd loadout_row_measure does it:

  text_x   = card.x + 14 + mark_inset
  text_w   = card.w - 28 - mark_inset
  title_px = max(10, round(14 * S))       shrink to fit title_room, floor 10
  name_px  = max(12, round((20 if card.h >= 60 else 16) * S))   floor 12
  effect_px= max(8,  round(11 * S))       floor 8
  count_px = max(8,  round(11 * S))       floor 8
  title_room = text_w - count_w - 10
  avail    = card.h - 8, gaps 4 and 3, then 2 and 1, then drop the effect
             size, then the name size, down to their floors

Rows come from loadout_layout: 496.8 x 44.3 at 1080x608 (7 rows) and
640.0 x 64 at 1558x720 (5 rows). Marks are the accepted 49fa617 squad marks.
"""
import json
import os
import subprocess

import pnglib as P

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(ROOT, "art", "cfsquadbadges1080")
MARKS = os.path.join(ROOT, "art", "cfsquadsheet", "marks")
TMP = os.path.join(HERE, "tmp_1080")
FONT = os.path.join(ROOT, "assets", "fonts", "BarlowCondensed-Regular.ttf")
FONT_SEMI = os.path.join(ROOT, "assets", "fonts", "BarlowCondensed-SemiBold.ttf")
FONT_BOLD = os.path.join(ROOT, "assets", "fonts", "BarlowCondensed-Bold.ttf")

ROW_FILL = (11, 17, 22)
ROW_FILL_SEL = (20, 28, 36)
ROW_EDGE = (110, 107, 87)
AMBER = (201, 162, 90)
BONE = (242, 235, 214)
MUTED = (148, 143, 126)
WELL = (18, 24, 30)
SCREEN_BACK = (26, 30, 26)
SHEET_BACK = (8, 10, 12)
CAPTION = (148, 143, 126)

PAD = 14.0
COUNT_GAP = 10.0
FLOOR_TITLE, FLOOR_NAME, FLOOR_EFFECT, FLOOR_COUNT = 10, 12, 8, 8
PICK_BAR = 4

ROWS = [
    {"state": "special_forces", "mark": "special_forces", "name": "SPECIAL FORCES",
     "option": "BREACHER TEAM", "count": "4 MEN", "effect": "Elite troops, strong vs buildings."},
    {"state": "suicide_bomber", "mark": "suicide_bomber", "name": "SUICIDE BOMBER",
     "option": "SATCHEL", "count": "1 MAN", "effect": "One-shot charge, armour blast."},
]

# canvas, card w, card h, font scale, rows in list
CASES = [
    {"tag": "1080x608_font130_m48", "canvas": "1080x608", "w": 1080, "h": 608,
     "card_w": 496.8, "card_h": 44.3, "S": 1.3, "mark": 48, "well": 54, "list_rows": 7},
    {"tag": "1080x608_font130_m32", "canvas": "1080x608", "w": 1080, "h": 608,
     "card_w": 496.8, "card_h": 44.3, "S": 1.3, "mark": 32, "well": 38, "list_rows": 7},
    {"tag": "1080x608_font130_row53_m32", "canvas": "1080x608 (row 53)", "w": 1080, "h": 608,
     "card_w": 496.8, "card_h": 53.0, "S": 1.3, "mark": 32, "well": 38, "list_rows": 7},
    {"tag": "1558x720_font100_m48", "canvas": "1558x720", "w": 1558, "h": 720,
     "card_w": 640.0, "card_h": 64.0, "S": 1.0, "mark": 48, "well": 54, "list_rows": 5},
    {"tag": "1558x720_font100_m32", "canvas": "1558x720", "w": 1558, "h": 720,
     "card_w": 640.0, "card_h": 64.0, "S": 1.0, "mark": 32, "well": 38, "list_rows": 5},
]


def text_png(txt, font, size, color, name):
    path = os.path.join(TMP, name + ".png")
    subprocess.run(["convert", "-background", "none", "-fill", "#%02x%02x%02x" % color,
                    "-font", font, "-pointsize", str(size), "-kerning", "0",
                    "label:" + txt, "PNG32:" + path], check=True)
    return P.read_png(path)


def ratio(a, b):
    def lum(c):
        def ch(v):
            v = v / 255.0
            return v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4
        return 0.2126 * ch(c[0]) + 0.7152 * ch(c[1]) + 0.0722 * ch(c[2])
    la, lb = lum(a), lum(b)
    hi, lo = max(la, lb), min(la, lb)
    return (hi + 0.05) / (lo + 0.05)


def measure(case, row):
    """The game's loadout_row_measure, with label widths as the text metric."""
    S, card_w, card_h = case["S"], case["card_w"], case["card_h"]
    inset = case["well"]
    text_w = max(60.0, card_w - PAD * 2.0 - inset)
    title_px0 = max(FLOOR_TITLE, int(round(14.0 * S)))
    name_px0 = max(FLOOR_NAME, int(round((20.0 if card_h >= 60.0 else 16.0) * S)))
    effect_px0 = max(FLOOR_EFFECT, int(round(11.0 * S)))
    count_px0 = max(FLOOR_COUNT, int(round(11.0 * S)))
    tag = "%s_%s" % (case["tag"], row["state"])

    # Godot's font.get_height is about 1.1 of the point size for these TTFs;
    # label PNGs are only used for widths, never for heights.
    def hgt(px):
        return int(round(px * 1.1))

    def w_of(txt, font, px, key):
        w, _, px_data = text_png(txt, font, px, BONE, "%s_%s" % (tag, key))
        return w, hgt(px), px_data

    count_px = count_px0
    cw, chh, _ = w_of(row["count"], FONT_SEMI, count_px, "count")
    while count_px > FLOOR_COUNT and cw > text_w * 0.45:
        count_px -= 1
        cw, chh, _ = w_of(row["count"], FONT_SEMI, count_px, "count")
    title_room = max(60.0, text_w - cw - COUNT_GAP)
    title_px = title_px0
    tw, th, _ = w_of(row["name"], FONT_SEMI, title_px, "title")
    while title_px > FLOOR_TITLE and tw > title_room:
        title_px -= 1
        tw, th, _ = w_of(row["name"], FONT_SEMI, title_px, "title")
    name_px = name_px0
    nw, nh, _ = w_of(row["option"], FONT_BOLD, name_px, "name")
    while name_px > FLOOR_NAME and nw > text_w:
        name_px -= 1
        nw, nh, _ = w_of(row["option"], FONT_BOLD, name_px, "name")
    effect_px = effect_px0
    ew, eh, _ = w_of(row["effect"], FONT, effect_px, "effect")
    while effect_px > FLOOR_EFFECT and ew > text_w:
        effect_px -= 1
        ew, eh, _ = w_of(row["effect"], FONT, effect_px, "effect")
    gap1, gap2 = 4.0, 3.0
    line1 = max(th, chh)
    total = line1 + gap1 + nh + gap2 + eh
    avail = card_h - 8.0
    if total > avail:
        gap1, gap2 = 2.0, 1.0
        total = line1 + gap1 + nh + gap2 + eh
    while total > avail:
        if effect_px > FLOOR_EFFECT:
            effect_px -= 1
        elif name_px > FLOOR_NAME:
            name_px -= 1
        else:
            break
        ew, eh, _ = w_of(row["effect"], FONT, effect_px, "effect")
        nw, nh, _ = w_of(row["option"], FONT_BOLD, name_px, "name")
        total = line1 + gap1 + nh + gap2 + eh
    return {
        "text_x": PAD + inset, "text_w": round(text_w, 1), "title_room": round(title_room, 1),
        "title_px": title_px, "title_w": tw, "name_px": name_px, "name_w": nw,
        "effect_px": effect_px, "effect_w": ew, "count_px": count_px, "count_w": cw,
        "line1": line1, "gaps": [gap1, gap2], "block_h": total, "avail": round(avail, 1),
        "title_left": round(title_room - tw, 1), "effect_left": round(text_w - ew, 1),
        "name_left": round(text_w - nw, 1), "count_left": round(text_w * 0.45 - cw, 1),
        "title_cut": tw > title_room + 0.5, "effect_cut": ew > text_w + 0.5,
        "name_cut": nw > text_w + 0.5,
        "height_left": round(avail - total, 1),
        "row_h_needed": round(total + 8.0, 1),
        "height_model": "1.1 x point size, as font.get_height",
        "images": {"title": th, "name": nh, "effect": eh, "count": chh},
    }


def build(case):
    tag = case["tag"]
    m = {}
    for row in ROWS:
        m[row["state"]] = measure(case, row)
    lead = ROWS[0]
    mm = m[lead["state"]]
    card_w, card_h, S, well = case["card_w"], case["card_h"], case["S"], case["well"]
    gw = 60 + int(round(card_w))
    cap_h = 46
    gh = cap_h + int(round(card_h)) * 2 + 18
    sheet = P.new(gw, gh, SCREEN_BACK + (255,))
    cap = "%s  row %.1f x %.1f  font %.1f  mark %d (well %d)  text x %d  room %d" % (
        case["canvas"], card_w, card_h, S, case["mark"], well, mm["text_x"], int(mm["text_w"]))
    cw_, ch_, cpx_ = text_png(cap, FONT_SEMI, 15, CAPTION, "cap_" + tag)
    P.over(sheet, gw, gh, cpx_, cw_, ch_, 8, 12)
    cards = []
    for i, row in enumerate(ROWS):
        r = m[row["state"]]
        ox = 8
        oy = cap_h + i * (int(round(card_h)) + 8)
        rw, rh = int(round(card_w)), int(round(card_h))
        P.fill_rect(sheet, gw, gh, ox, oy, rw, rh, ROW_EDGE + (255,))
        sel = i == 0
        P.fill_rect(sheet, gw, gh, ox + 1, oy + 1, rw - 2, rh - 2,
                    (ROW_FILL_SEL if sel else ROW_FILL) + (255,))
        if sel:
            # The 4 px amber pick bar, same rule as the rail art.
            P.fill_rect(sheet, gw, gh, ox + 1, oy + 1, PICK_BAR, rh - 2, AMBER + (255,))
        wx = ox + int(round(PAD + (well - case["mark"]) / 2.0) - 0)
        wy = oy + (rh - well) // 2
        P.fill_rect(sheet, gw, gh, wx, wy, well, well, WELL + (255,))
        mw, mh, mpx = P.read_png(os.path.join(MARKS, "%s_%d.png" % (row["mark"], case["mark"])))
        P.over(sheet, gw, gh, mpx, mw, mh, wx + (well - mw) // 2, wy + (well - mh) // 2)
        nw, nh, npx = text_png(row["name"], FONT_SEMI, r["title_px"], BONE, "d_%s_%s" % (tag, row["state"]))
        ow, oh, opx = text_png(row["option"], FONT_BOLD, r["name_px"], BONE, "o_%s_%s" % (tag, row["state"]))
        ew, eh, epx = text_png(row["effect"], FONT, r["effect_px"], MUTED, "e_%s_%s" % (tag, row["state"]))
        cw2, ch2, cpx2 = text_png(row["count"], FONT_SEMI, r["count_px"], AMBER, "c_%s_%s" % (tag, row["state"]))
        top = oy + max(4.0, (rh - r["block_h"]) * 0.5)
        tx = ox + int(r["text_x"])
        P.over(sheet, gw, gh, npx, nw, nh, tx, int(top + (r["line1"] - nh) / 2.0))
        P.over(sheet, gw, gh, cpx2, cw2, ch2, ox + rw - int(round(PAD)) - cw2,
               int(top + (r["line1"] - ch2) / 2.0))
        P.over(sheet, gw, gh, opx, ow, oh, tx, int(top + r["line1"] + r["gaps"][0]))
        P.over(sheet, gw, gh, epx, ew, eh, tx,
               int(top + r["line1"] + r["gaps"][0] + oh + r["gaps"][1]))
        cards.append({"state": row["state"], "card_x": ox, "card_y": oy, "mark_x": wx,
                      "mark_px": case["mark"], "well": well, "pick_bar_px": PICK_BAR})
    name = "rows_%s.png" % tag
    P.write_png(os.path.join(OUT, name), gw, gh, sheet)
    runs = []
    for row in ROWS:
        r = dict(m[row["state"]])
        r.pop("images")
        r.update({"tag": tag, "canvas": case["canvas"], "font_scale": S,
                  "card_w": card_w, "card_h": card_h, "mark_px": case["mark"],
                  "mark_box": well, "pick_bar_px": PICK_BAR, "list_rows": case["list_rows"],
                  "state": row["state"],
                  "name_contrast": round(ratio(BONE, ROW_FILL_SEL), 2),
                  "count_contrast": round(ratio(AMBER, ROW_FILL_SEL), 2),
                  "effect_contrast": round(ratio(MUTED, ROW_FILL_SEL), 2)})
        runs.append(r)
    return name, gw, gh, runs


def main():
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(TMP, exist_ok=True)
    sheets, runs = [], []
    for case in CASES:
        name, gw, gh, r = build(case)
        sheets.append((name, gw, gh))
        runs.extend(r)
    gap = 12
    cw_ = max(s[1] for s in sheets) + 2 * gap
    ch_ = sum(s[2] for s in sheets) + gap * (len(sheets) + 1)
    contact = P.new(cw_, ch_, SHEET_BACK + (255,))
    y = gap
    for name, sw, sh in sheets:
        _, _, spx = P.read_png(os.path.join(OUT, name))
        P.over(contact, cw_, ch_, spx, sw, sh, (cw_ - sw) // 2, y)
        y += sh + gap
    P.write_png(os.path.join(OUT, "contact_squad_badges_1080_1558.png"), cw_, ch_, contact)
    bad = [r for r in runs if r["title_cut"] or r["name_cut"] or r["effect_cut"]]
    squeezed = [r for r in runs if r["height_left"] < 0]
    with open(os.path.join(OUT, "cfsquadbadges1080_manifest.json"), "w") as f:
        json.dump({
            "base": "2e653d8",
            "marks_from": "49fa617 art/cfsquadsheet/marks (copies; delete when 49fa617 lands)",
            "rule": "4 px amber pick bar on the selected row, same as art/cfpickerrail1280; "
                    "1 px edge #6e6b57; mark well left of the text, 54 for the 48 mark and "
                    "38 for the slim 32 mark",
            "measure": "ui/game_ui.gd loadout_row_measure; label widths as the text metric",
            "sheets": [s[0] for s in sheets],
            "contact": "contact_squad_badges_1080_1558.png (%dx%d)" % (cw_, ch_),
            "runs": runs,
            "verdict": "all lines fit" if not bad else "%d lines cut" % len(bad),
        }, f, indent=1)
    for r in runs:
        print("%-22s %-16s px t%-3d n%-3d e%-3d c%-3d  room %5.1f  left t%6.1f n%6.1f e%6.1f  block %5.1f of %5.1f  cut %s" % (
            r["tag"], r["state"], r["title_px"], r["name_px"], r["effect_px"], r["count_px"],
            r["text_w"], r["title_left"], r["name_left"], r["effect_left"],
            r["block_h"], r["avail"], r["title_cut"] or r["name_cut"] or r["effect_cut"]))
    print("squeezed (block taller than row):", len(squeezed))
    print("wrote:", ", ".join(s[0] for s in sheets), "contact_squad_badges_1080_1558.png")


if __name__ == "__main__":
    main()
