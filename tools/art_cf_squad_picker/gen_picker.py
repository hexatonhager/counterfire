"""Counterfire in-battle squad picker rows for the two new squads.

Uses the real persistent picker row from ui/game_ui.gd (slim_picker_layout and
_draw_unit_card) at 1280x720 and 1080x608, font 1.0 and 1.3, with the special
forces and suicide bomber marks at 48 from the accepted 49fa617 set.

Prints the row width, the label room left, the tightest line and the contrast
on the real row colour for the name, the men count and the effect line. It
also prints the row width the full set needs, because the real desktop row is
narrow.

Text is set with ImageMagick from the game's own Barlow TTFs.
"""
import json
import os
import subprocess

import pnglib as P

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(ROOT, "art", "cfsquadpicker")
MARKS = os.path.join(ROOT, "art", "cfsquadsheet", "marks")
TMP = os.path.join(HERE, "tmp_picker")
FONT_COND = os.path.join(ROOT, "assets", "fonts", "BarlowCondensed-Regular.ttf")
FONT_COND_BOLD = os.path.join(ROOT, "assets", "fonts", "BarlowCondensed-Bold.ttf")
FONT_COND_SEMI = os.path.join(ROOT, "assets", "fonts", "BarlowCondensed-SemiBold.ttf")

# ui/cf_theme.gd and _draw_unit_card.
ROW_FILL = (11, 17, 22)          # Color(0.045, 0.065, 0.085, 0.92) over the map
ROW_FILL_SEL = (20, 28, 36)      # Color(0.08, 0.11, 0.14, 0.95)
ROW_EDGE = (110, 107, 87)        # COL_BORDER over the dark row
AMBER = (201, 162, 90)
BONE = (242, 235, 214)
MUTED = (148, 143, 126)
WELL = (18, 24, 30)
SCREEN_BACK = (26, 30, 26)

ROWS = [
    {"state": "special_forces", "mark": "special_forces", "name": "SPECIAL FORCES",
     "count": "4 MEN", "effect": "Elite troops, strong vs buildings."},
    {"state": "suicide_bomber", "mark": "suicide_bomber", "name": "SUICIDE BOMBER",
     "count": "1 MAN", "effect": "One-shot charge, armour blast."},
]


def text_png(txt, font, size, color, name):
    path = os.path.join(TMP, name + ".png")
    subprocess.run(["convert", "-background", "none", "-fill", "#%02x%02x%02x" % color,
                    "-font", font, "-pointsize", str(size), "-kerning", "0", "label:" + txt,
                    "PNG32:" + path], check=True)
    return P.read_png(path)


def measure(txt, font, size):
    w, h, px = text_png(txt, font, size, (255, 255, 255), "m_%d_%s" % (size, abs(hash((txt, font))) % 99999))
    return w, h


def ratio(a, b):
    def lum(c):
        def ch(v):
            v = v / 255.0
            return v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4
        return 0.2126 * ch(c[0]) + 0.7152 * ch(c[1]) + 0.0722 * ch(c[2])
    la, lb = lum(a), lum(b)
    hi, lo = max(la, lb), min(la, lb)
    return (hi + 0.05) / (lo + 0.05)


def picker_geom(w, h):
    """Real slim_left_width and slim_picker_layout for count 2."""
    phone = w >= 1400 and h <= 760 and (w / float(h)) >= 1.95
    lw = 220.0 if phone else max(128.0, min(208.0, w * 0.15))
    top = 72.0
    bottom = h - 76.0
    gap = 4.0 if h >= 640.0 else 3.0
    avail = max(44.0 * 2 + gap, bottom - top)
    ch = max(44.0, min(64.0, (avail - gap) / 2.0))
    rows = [(10, int(round(top + i * (ch + gap))), int(round(lw)), int(round(ch))) for i in range(2)]
    return rows, phone


def need_width(S, inset, well, text_gap):
    """Smallest row that holds the full set: name 23 and count 13 on line 1,
    effect 11 on line 2."""
    need = 0
    for row in ROWS:
        nw = measure(row["name"], FONT_COND_BOLD, int(round(23 * S)))[0]
        cw = measure(row["count"], FONT_COND_SEMI, int(round(13 * S)))[0]
        ew = measure(row["effect"], FONT_COND, int(round(11 * S)))[0]
        need = max(need, inset + well + text_gap + max(nw + int(round(6 * S)) + cw, ew) + inset)
    return need


def build(w, h, S, tag, row_w=None, suffix=""):
    rows, phone = picker_geom(w, h)
    if row_w is not None:
        rows = [(r[0], r[1], row_w, r[3]) for r in rows]
    inset = int(round(6 * S))
    well = 54
    text_gap = int(round(8 * S))
    gx0 = 0
    gy0 = rows[0][1] - int(round(30 * S))
    gw = rows[0][2] + 20
    gh = rows[-1][1] + rows[-1][3] + inset - gy0
    sheet = P.new(gw, gh, SCREEN_BACK + (255,))
    hdr_sz = int(round(12 * S))
    hw, hh, hpx = text_png("YOUR FORCE  ·  TAP TO PICK", FONT_COND, hdr_sz, AMBER,
                           "hdr_%d_%d" % (w, int(S * 100)))
    P.over(sheet, gw, gh, hpx, hw, hh, 10 - gx0, int(round(54 * S)) - gy0)
    checks = []
    for i, row in enumerate(ROWS):
        rx, ry, rw, rh = rows[i]
        ox, oy = rx - gx0, ry - gy0
        sel = i == 0
        P.fill_rect(sheet, gw, gh, ox, oy, rw, rh, ROW_EDGE + (255,))
        P.fill_rect(sheet, gw, gh, ox + 1, oy + 1, rw - 2, rh - 2, (ROW_FILL_SEL if sel else ROW_FILL) + (255,))
        if sel:
            P.fill_rect(sheet, gw, gh, ox + 1, oy + 1, 4, rh - 2, AMBER + (255,))
        wx = ox + inset
        wy = oy + (rh - well) // 2
        P.fill_rect(sheet, gw, gh, wx, wy, well, well, WELL + (255,))
        mw, mh, mpx = P.read_png(os.path.join(MARKS, "%s_48.png" % row["mark"]))
        P.over(sheet, gw, gh, mpx, mw, mh, wx + (well - mw) // 2, wy + (well - mh) // 2)
        tx = wx + well + text_gap
        room = ox + rw - inset - tx
        # Men count, right aligned on line 1 at the real 13 size scaled.
        csz = int(round(13 * S))
        cw, chh, cpx = text_png(row["count"], FONT_COND_SEMI, csz, AMBER, "cnt_%s_%d" % (row["state"], csz))
        # Largest name size that still leaves room for the count.
        nsz = 0
        for cand in (23, 22, 21, 20, 19, 18, 17, 16, 15, 14, 13, 12):
            size = int(round(cand * S))
            nw, nh = measure(row["name"], FONT_COND_BOLD, size)
            if nw + int(round(6 * S)) + cw <= room:
                nsz = size
                break
        if nsz == 0:
            nsz = int(round(12 * S))
        nw, nh, npx = text_png(row["name"], FONT_COND_BOLD, nsz, BONE, "name_%s_%d" % (row["state"], nsz))
        # Largest effect size that fits the room.
        esz = 0
        for cand in (12, 11, 10, 9):
            size = int(round(cand * S))
            ew, eh = measure(row["effect"], FONT_COND, size)
            if ew <= room:
                esz = size
                break
        if esz == 0:
            esz = int(round(9 * S))
            ew, eh = measure(row["effect"], FONT_COND, esz)
        ew, eh, epx = text_png(row["effect"], FONT_COND, esz, MUTED, "eff_%s_%d" % (row["state"], esz))
        efit = ew <= room
        top_block = nh + int(round(2 * S)) + eh
        ty = oy + (rh - top_block) // 2
        P.over(sheet, gw, gh, npx, nw, nh, tx, ty)
        P.over(sheet, gw, gh, cpx, cw, chh, ox + rw - inset - cw,
               ty + (nh - chh) // 2)
        # Effect line, cut at the row edge when it is too long.
        if efit:
            P.over(sheet, gw, gh, epx, ew, eh, tx, ty + nh + int(round(2 * S)))
        else:
            P.over(sheet, gw, gh, epx, room, eh, tx, ty + nh + int(round(2 * S)))
            P.fill_rect(sheet, gw, gh, tx + room - 2, ty + nh + int(round(2 * S)) + eh - 2, 2, 2, MUTED + (255,))
        checks.append({
            "tag": tag, "state": row["state"], "row_w": rw, "row_h": rh,
            "mark_px": 48, "mark_box": well, "text_x_inset": tx - ox, "room": room,
            "name": row["name"], "name_px": nsz, "name_w": nw,
            "count": row["count"], "count_px": csz, "count_w": cw,
            "effect": row["effect"], "effect_px": esz, "effect_w": ew,
            "effect_fits": efit, "effect_overflow": max(0, ew - room),
            "row_fill": list(ROW_FILL_SEL if sel else ROW_FILL),
            "selected": sel,
            "name_contrast": round(ratio(BONE, ROW_FILL_SEL if sel else ROW_FILL), 2),
            "count_contrast": round(ratio(AMBER, ROW_FILL_SEL if sel else ROW_FILL), 2),
            "effect_contrast": round(ratio(MUTED, ROW_FILL_SEL if sel else ROW_FILL), 2),
            "full_set_need": inset + well + text_gap + max(
                measure(row["name"], FONT_COND_BOLD, int(round(23 * S)))[0],
                measure(row["effect"], FONT_COND, int(round(11 * S)))[0]) + inset,
        })
    name = "picker_%d_font%d%s.png" % (w, int(round(S * 100)), suffix)
    P.write_png(os.path.join(OUT, name), gw, gh, sheet)
    return name, checks


def main():
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(TMP, exist_ok=True)
    all_checks = []
    made = []
    for w, h in ((1280, 720), (1080, 608)):
        for S in (1.0, 1.3):
            rows, phone = picker_geom(w, h)
            inset = int(round(6 * S))
            text_gap = int(round(8 * S))
            need = need_width(S, inset, 54, text_gap)
            name, checks = build(w, h, S, "%d_%d" % (w, int(S * 100)), row_w=need)
            made.append(name)
            all_checks.extend(checks)
            rn, rc = build(w, h, S, "%d_%d_real" % (w, int(S * 100)),
                           row_w=rows[0][2], suffix="_real")
            made.append(rn)
            all_checks.extend(rc)
    with open(os.path.join(OUT, "cfsquadpicker_manifest.json"), "w") as f:
        json.dump({"base": "e5e8f6f", "marks_from": "49fa617 art/cfsquadsheet/marks", "runs": all_checks}, f, indent=1)
    print("%-12s %-16s %-5s %-5s %-6s %-6s %-6s %-6s %-6s %-6s %-6s" % (
        "tag", "state", "row", "room", "name px", "name w", "count w", "eff px", "eff w", "eff fit", "need"))
    for c in all_checks:
        print("%-12s %-16s %-5d %-5d %-7d %-6d %-7d %-6d %-6d %-7s %-6d" % (
            c["tag"], c["state"], c["row_w"], c["room"], c["name_px"], c["name_w"],
            c["count_w"], c["effect_px"], c["effect_w"], "yes" if c["effect_fits"] else "no", c["full_set_need"]))
    print("contrast: name %.2f, count %.2f, effect %.2f on %s" % (
        all_checks[0]["name_contrast"], all_checks[0]["count_contrast"],
        all_checks[0]["effect_contrast"], all_checks[0]["row_fill"]))
    print("wrote:", ", ".join(made))


if __name__ == "__main__":
    main()
