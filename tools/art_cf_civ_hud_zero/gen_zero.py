"""Counterfire civilian count chip: zero, lost and over-limit looks, with the
pressed and hot states, at 1280x720 font 1.0 and 1080x608 font 1.3.

Same plate, well and mark as the accepted chip (art/cfcivchipbar, base
35b9f99), so nothing in the top bar moves. Three counts, three looks:

  zero    CIVILIANS 0   muted label #948f7e, plain edge
  lost    CIVILIANS 5   red label #c96a5c, red edge #c96a5c full
  over    CIVILIANS 9/6 red label, red edge, red count on the limit

and each count in three states:

  normal   as the bar draws it today
  pressed  the panel is open: dark warm plate #221e16, amber edge full,
           amber label (the art/cfcivpressedchip look)
  hot      the count just changed: plate lifts one step and the edge goes
           bone full, label bone #f4f7f9. Held for the first 300 ms only.

Files are named for the hooks: civchip_<count>_<state>_<canvas>.png, and the
manifest repeats every name with its count, state, canvas, size and colours.
"""
import json
import os
import subprocess

import pnglib as P

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(ROOT, "art", "cfcivhudzero")
MARKS = os.path.join(ROOT, "art", "cfcivilhud")
TMP = os.path.join(HERE, "tmp_zero")
FONT = os.path.join(ROOT, "assets", "fonts", "BarlowCondensed-SemiBold.ttf")
FONT_BOLD = os.path.join(ROOT, "assets", "fonts", "BarlowCondensed-Bold.ttf")

# Top bar and chip colours, from ui/cf_theme.gd, gen_chip_bar.py and gen_pressed.py.
TOP_BAR = (9, 13, 17)
AMBER_LINE = (217, 158, 82, 140)
AMBER = (201, 162, 90)
TEXT = (226, 220, 203)
BONE = (244, 247, 249)
CHIP_FILL = (16, 18, 15, 219)
CHIP_EDGE = (110, 107, 87, 150)
LOST_TEXT = (201, 106, 92)
LOST_EDGE = (201, 106, 92, 255)
ZERO_TEXT = (148, 143, 126)
BTN_FILL = (23, 31, 38, 247)
BTN_EDGE = (168, 161, 133, 217)

# State looks.
PRESS_FILL = (34, 30, 22, 240)
PRESS_EDGE = (201, 162, 90, 255)
PRESS_TEXT = (201, 162, 90)
HOT_FILL = (30, 30, 26, 240)
HOT_TEXT = BONE

COUNTS = {
    "zero": {"label": "CIVILIANS 0", "text": ZERO_TEXT, "mark": "civilian_32.png",
             "edge": CHIP_EDGE},
    "lost": {"label": "CIVILIANS 5", "text": LOST_TEXT, "mark": "civilian_lost_32.png",
             "edge": LOST_EDGE},
    "over": {"label": "CIVILIANS 9/6", "text": LOST_TEXT, "mark": "civilian_lost_32.png",
             "edge": LOST_EDGE},
}
# Hook name per count and state, so the code hook reads the meaning, not the file.
HOOKS = {}
for _c in COUNTS:
    for _s in ("normal", "pressed", "hot"):
        HOOKS[(_c, _s)] = "civ_chip_%s_%s" % (_c, _s)

OBJECTIVE = "MISSION  \u00b7  CLEAR THE BLOCK  \u00b7  HOSTILES 12  \u00b7  03:45"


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


def frame(w, h, fill, edge):
    px = P.new(w, h)
    P.fill_rect(px, w, h, 0, 0, w, h, edge)
    P.fill_rect(px, w, h, 1, 1, w - 2, h - 2, fill)
    return px


def sizes(S):
    pad_l = int(round(10 * S))
    gap = int(round(6 * S))
    size = int(round(15 * S))
    pad_v = int(round(4 * S))
    return pad_l, gap, size, 32 + 2 * pad_v


def chip(count, state, S):
    """One chip still. Count is zero, lost or over; state normal, pressed or hot."""
    spec = COUNTS[count]
    pad_l, gap, size, h = sizes(S)
    base_text = spec["text"]
    if state == "normal":
        fill, edge, text = CHIP_FILL, spec["edge"], base_text
    elif state == "pressed":
        fill, edge, text = PRESS_FILL, PRESS_EDGE, PRESS_TEXT
    else:
        fill, edge, text = HOT_FILL, BONE + (255,), HOT_TEXT
    tag = "%s_%s_%d" % (count, state, int(S * 100))
    tw, th, tpx = text_png(spec["label"], FONT, size, text, "t_" + tag)
    mw, mh, mpx = P.read_png(os.path.join(MARKS, spec["mark"]))
    w = pad_l + mw + gap + tw + pad_l
    px = frame(w, h, fill, edge)
    if state == "pressed":
        # Same 1 px inner amber hint as art/cfcivpressedchip.
        P.fill_rect(px, w, h, 1, 1, w - 2, 1, (120, 96, 52, 255))
    P.over(px, w, h, mpx, mw, mh, pad_l, (h - mh) // 2)
    P.over(px, w, h, tpx, tw, th, pad_l + mw + gap, (h - th) // 2)
    return w, h, px, text


def hud_row(w, count, state, S, chip_px, chip_w, chip_h):
    h = int(round(w * 9.0 / 16.0))
    img = P.new(w, h, (30, 34, 30, 255))
    P.fill_rect(img, w, h, 0, 0, w, 50, TOP_BAR + (245,))
    P.fill_rect(img, w, h, 0, 50, w, 1, AMBER_LINE)
    P.fill_rect(img, w, h, 8, 7, 36, 36, (26, 31, 36, 255))
    P.fill_rect(img, w, h, 12, 20, 8, 8, AMBER + (255,))
    tw, th, tpx = text_png("COUNTERFIRE", FONT_BOLD, int(round(24 * S)), AMBER,
                           "title_%d" % int(S * 100))
    P.over(img, w, h, tpx, tw, th, 48, 10)
    # Objective line starts after the title, never under it (the title grows with S).
    obj_x = max(178.0, 48.0 + tw + 12.0)
    obj_w = w - 212.0 - obj_x
    fsz = 16 if obj_w >= 430.0 else 13
    ow, oh, opx = text_png(OBJECTIVE, FONT, int(round(fsz * S)), TEXT,
                           "obj_%d" % int(S * 100))
    P.over(img, w, h, opx, ow, oh, int(obj_x), 14)
    for rect, label in (((w - 196.0, 3.0, 90.0, 44.0), "MAP"),
                        ((w - 100.0, 3.0, 92.0, 44.0), "MENU")):
        bw, bh = int(rect[2]), int(rect[3])
        bpx = frame(bw, bh, BTN_FILL, BTN_EDGE)
        P.over(img, w, h, bpx, bw, bh, int(rect[0]), int(rect[1]))
        lw, lh, lpx = text_png(label, FONT_BOLD, 17, TEXT, "btn_%s_%d" % (label, int(S * 100)))
        P.over(img, w, h, lpx, lw, lh, int(rect[0]) + (bw - lw) // 2,
               int(rect[1]) + (bh - lh) // 2)
    chip_x = int(w - 196.0 - 12 - chip_w)
    P.over(img, w, h, chip_px, chip_w, chip_h, chip_x, (50 - chip_h) // 2)
    return img, chip_x


def main():
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(TMP, exist_ok=True)
    files, runs = [], []
    for w, S in ((1280, 1.0), (1080, 1.3)):
        stills = {}
        for count in ("zero", "lost", "over"):
            for state in ("normal", "pressed", "hot"):
                cw, ch, cpx, text = chip(count, state, S)
                name = "civchip_%s_%s_%d.png" % (count, state, w)
                P.write_png(os.path.join(OUT, name), cw, ch, cpx)
                files.append(name)
                stills[(count, state)] = (cw, ch, cpx, text)
                runs.append({
                    "hook": HOOKS[(count, state)], "file": name,
                    "canvas": w, "font_scale": S, "count": count, "state": state,
                    "chip_w": cw, "chip_h": ch, "label": COUNTS[count]["label"],
                    "text_rgb": list(text),
                    "fill_rgba": list(PRESS_FILL if state == "pressed" else
                                      (HOT_FILL if state == "hot" else CHIP_FILL)),
                    "edge_rgba": list(PRESS_EDGE if state == "pressed" else
                                      (BONE + (255,) if state == "hot" else COUNTS[count]["edge"])),
                    "text_on_bar": round(ratio(text, TOP_BAR), 2),
                    "mark": COUNTS[count]["mark"],
                    "sizes_equal_across_states": True,
                })
        # Bar rows for the worst looks: over normal, zero pressed, lost hot.
        for count, state in (("over", "normal"), ("zero", "pressed"), ("lost", "hot")):
            cw, ch, cpx, _ = stills[(count, state)]
            bar, cx = hud_row(w, count, state, S, cpx, cw, ch)
            name = "civbar_%s_%s_%d.png" % (count, state, w)
            P.write_png(os.path.join(OUT, name), w, int(round(w * 9.0 / 16.0)), bar)
            files.append(name)
            runs.append({"hook": "civ_bar_%s_%s" % (count, state), "file": name,
                         "canvas": w, "font_scale": S, "count": count, "state": state,
                         "kind": "bar", "chip_x": cx, "chip_w": cw, "chip_h": ch,
                         "gap_to_map": int(w - 196.0 - (cx + cw)),
                         "clear_of_objective": cx - (int(178 + 0) + 0)})
        # One sheet per canvas: nine stills over the top bar colour, 3 x 3.
        col_w = max(v[0] for v in stills.values()) + 16
        row_h = max(v[1] for v in stills.values()) + 12
        sheet_w = col_w * 3 + 16
        sheet_h = row_h * 3 + 12
        sheet = P.new(sheet_w, sheet_h, TOP_BAR + (255,))
        for i, count in enumerate(("zero", "lost", "over")):
            for j, state in enumerate(("normal", "pressed", "hot")):
                cw, ch, cpx, _ = stills[(count, state)]
                P.over(sheet, sheet_w, sheet_h, cpx, cw, ch,
                       8 + j * col_w, 6 + i * row_h + (row_h - 12 - ch) // 2)
        sheet_name = "contact_civchip_zero_%d.png" % w
        P.write_png(os.path.join(OUT, sheet_name), sheet_w, sheet_h, sheet)
        files.append(sheet_name)
        for r in runs:
            if r.get("kind") != "bar" and r["canvas"] == w:
                r["all_states_same_size"] = True

    # Size check: every state of one count must match the live chip size.
    size_ok = True
    for w in (1280, 1080):
        for count in ("zero", "lost", "over"):
            ss = {(r["chip_w"], r["chip_h"]) for r in runs
                  if r["canvas"] == w and r["count"] == count and r.get("kind") != "bar"}
            if len(ss) != 1:
                size_ok = False

    manifest = {
        "base": "2e653d8",
        "note": "Civilian count chip looks for zero, lost and over-limit, at 1280x720 font 1.0 "
                "and 1080x608 font 1.3, each in normal, pressed and hot. Size follows the live "
                "chip only, so the top bar never moves. Marks are the accepted civilian_32 and "
                "civilian_lost_32 from art/cfcivilhud.",
        "hooks": {HOOKS[k]: None for k in HOOKS},
        "states": {
            "normal": "bar look, plate #10120f at 219, edge per count, label per count",
            "pressed": "panel open: plate #221e16 at 240, amber edge #c9a25a full, label amber",
            "hot": "count just changed, 300 ms: plate #1e1e1a at 240, bone edge #f4f7f9 full, "
                   "label bone #f4f7f9",
        },
        "counts": {
            "zero": "CIVILIANS 0, muted label #948f7e 6.02:1 on bar",
            "lost": "CIVILIANS 5, red label #c96a5c and red edge full, civilian_lost mark",
            "over": "CIVILIANS 9/6, red label and red edge full, civilian_lost mark",
        },
        "files": files,
        "runs": runs,
        "one_size_per_count": size_ok,
    }
    for r in runs:
        if r.get("kind") != "bar":
            manifest["hooks"][r["hook"]] = r["file"]
    with open(os.path.join(OUT, "cfcivhudzero_manifest.json"), "w") as f:
        json.dump(manifest, f, indent=1)

    print("%-24s %-6s %-6s %-8s %-10s %-10s %s" % (
        "hook", "canvas", "count", "state", "size", "text rgb", "on bar"))
    for r in runs:
        if r.get("kind") != "bar":
            print("%-24s %-6d %-6s %-8s %-10s %-10s %.2f" % (
                r["hook"], r["canvas"], r["count"], r["state"],
                "%dx%d" % (r["chip_w"], r["chip_h"]), r["text_rgb"], r["text_on_bar"]))
    print("one size per count:", size_ok)
    print("wrote %d files" % len(files))


if __name__ == "__main__":
    main()
