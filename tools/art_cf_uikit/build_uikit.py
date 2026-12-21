"""Build the Counterfire UI kit.

Run from the repo root:
    python3 tools/art_cf_uikit/build_uikit.py

Flat, hard-edged control art in the game palette (#0c0e0d ground, panel
#14160f, border #726e5b, amber #c9a25a). Alpha is 0 or 255 only, so the
shapes stay crisp when the game scales them. No text in the art.
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from hardpaint import C  # noqa: E402

ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(ROOT, "art", "uikit")
BG = (12, 14, 13, 255)

FILL = (20, 22, 15, 255)
FILL_HOVER = (35, 37, 30, 255)
FILL_PRESS = (16, 18, 8, 255)
FILL_OFF = (23, 24, 18, 255)
BORDER = (114, 110, 91, 255)
BORDER_DIM = (56, 56, 46, 255)
AMBER = (201, 162, 90, 255)
AMBER_DARK = (119, 96, 47, 255)
DIM = (94, 93, 83, 255)
GROOVE = (10, 11, 9, 255)


def chamfer_mask(c, x0, y0, x1, y1, k):
    return c.m_poly([(x0 + k, y0), (x1 - k, y0), (x1, y0 + k), (x1, y1 - k),
                     (x1 - k, y1), (x0 + k, y1), (x0, y1 - k), (x0, y0 + k)])


def frame(c, x0, y0, x1, y1, k, fill, border, inner=None, t=2):
    outer = chamfer_mask(c, x0, y0, x1, y1, k)
    c.fill(outer, border)
    body = chamfer_mask(c, x0 + t, y0 + t, x1 - t, y1 - t, max(0, k - t))
    c.fill(body, fill)
    if inner:
        c.fill(chamfer_mask(c, x0 + t + 3, y0 + t + 3, x1 - t - 3, y1 - t - 3, max(0, k - t - 2)), inner)
        c.fill(chamfer_mask(c, x0 + t + 4, y0 + t + 4, x1 - t - 4, y1 - t - 4, max(0, k - t - 3)), fill)


# ---------------- elements ----------------

def panel_frame(size=96, slice_px=24):
    c = C(size, size)
    k = int(size * 0.14)
    frame(c, 0, 0, size, size, k, FILL, BORDER, BORDER_DIM)
    # corner ticks in the corner slices only, so a 9-slice stretch stays clean
    for (cx, cy, dx, dy) in ((slice_px // 2, slice_px // 2, 1, 1),
                             (size - slice_px // 2, slice_px // 2, -1, 1),
                             (slice_px // 2, size - slice_px // 2, 1, -1),
                             (size - slice_px // 2, size - slice_px // 2, -1, -1)):
        ax, ay = sorted((cx, cx + dx * 8)), sorted((cy, cy + dy * 2))
        bx, by = sorted((cx, cx + dx * 2)), sorted((cy, cy + dy * 8))
        c.fill(c.m_rect(ax[0], ay[0], ax[1], ay[1]), AMBER)
        c.fill(c.m_rect(bx[0], by[0], bx[1], by[1]), AMBER)
    return c


def button(w=192, h=64, state="normal"):
    c = C(w, h)
    fills = {"normal": FILL, "hover": FILL_HOVER, "pressed": FILL_PRESS, "disabled": FILL_OFF}
    borders = {"normal": BORDER, "hover": AMBER, "pressed": AMBER_DARK, "disabled": BORDER_DIM}
    accents = {"normal": AMBER, "hover": AMBER, "pressed": AMBER, "disabled": (74, 70, 54, 255)}
    k = max(4, h // 6)
    frame(c, 0, 0, w, h, k, fills[state], borders[state])
    if state == "disabled":
        c.fill(chamfer_mask(c, 3, 3, w - 3, h - 3, max(0, k - 3)), (27, 28, 22, 255))
    pad = 4 if state == "pressed" else 0
    # amber edge bar on the left, the state cue the game already uses
    bar_w = max(3, w // 32)
    c.fill(c.m_rect(3, k // 2 + 4 + pad, 3 + bar_w, h - k // 2 - 4 + pad), accents[state])
    # inner top light line and bottom shade line
    if state != "disabled":
        c.fill(c.m_rect(k + 6, 3, w - k - 6, 4), (38, 41, 32, 255))
        c.fill(c.m_rect(k + 6, h - 4, w - k - 6, h - 3), (12, 13, 9, 255))
    return c


def tab(w=128, h=48, state="active"):
    c = C(w, h)
    fills = {"active": FILL, "inactive": FILL_PRESS, "hover": FILL_HOVER}
    borders = {"active": AMBER, "inactive": BORDER_DIM, "hover": BORDER}
    k = max(4, h // 5)
    # tab: chamfered bottom corners, square top edge
    mask = c.m_poly([(0, h), (0, k), (k, 0), (w - k, 0), (w, k), (w, h)])
    c.fill(mask, borders[state])
    inner = c.m_poly([(2, h), (2, k + 1), (k + 1, 2), (w - k - 1, 2), (w - 2, k + 1), (w - 2, h)])
    c.fill(inner, fills[state])
    if state == "active":
        c.fill(c.m_rect(k + 4, 2, w - k - 4, 5), AMBER)
    elif state == "hover":
        c.fill(c.m_rect(k + 4, 2, w - k - 4, 4), DIM)
    return c


def checkbox(size=48, on=False):
    c = C(size, size)
    k = max(3, size // 8)
    frame(c, 1, 1, size - 1, size - 1, k, FILL_OFF if not on else FILL, BORDER if not on else AMBER, t=max(1, size // 24))
    if on:
        t = max(2, size // 12)
        c.fill(c.m_capsule(size * 0.26, size * 0.52, size * 0.44, size * 0.70, t), AMBER)
        c.fill(c.m_capsule(size * 0.44, size * 0.70, size * 0.76, size * 0.30, t), AMBER)
    return c


def slider_track(w=192, h=16):
    c = C(w, h)
    k = h // 2
    c.fill(chamfer_mask(c, 0, 1, w, h - 1, k), BORDER_DIM)
    c.fill(chamfer_mask(c, 2, 3, w - 2, h - 3, max(1, k - 2)), GROOVE)
    # amber filled run up to the middle, so the kit shows both sides of the track
    c.fill(c.m_rect(2, 3, w // 2, h - 3) & chamfer_mask(c, 2, 3, w - 2, h - 3, max(1, k - 2)), AMBER_DARK)
    return c


def slider_knob(size=48):
    c = C(size, size)
    r = size // 2 - 2
    c.fill(c.m_ellipse(size / 2, size / 2, r, r), AMBER_DARK)
    c.fill(c.m_ellipse(size / 2, size / 2, r - 2, r - 2), AMBER)
    c.fill(c.m_ellipse(size / 2 - 1, size / 2 - 1, max(2, r - 8), max(2, r - 8)), FILL)
    c.fill(c.m_ellipse(size / 2 - 1, size / 2 - 1, max(1, r - 12), max(1, r - 12)), AMBER)
    return c


def scrollbar_track(w=16, h=192):
    c = C(w, h)
    r = max(2, w // 5)
    c.fill(c.m_rrect(0, 0, w, h, r), BORDER_DIM)
    c.fill(c.m_rrect(2, 2, w - 2, h - 2, max(1, r - 1)), GROOVE)
    return c


def scrollbar_thumb(w=16, h=64):
    c = C(w, h)
    r = max(2, w // 5)
    c.fill(c.m_rrect(0, 0, w, h, r), AMBER_DARK)
    c.fill(c.m_rrect(2, 2, w - 2, h - 2, max(1, r - 1)), AMBER)
    c.fill(c.m_rect(3, 4, w - 3, max(5, h // 6)), (222, 192, 130, 255))
    # grip ribs
    for y in range(12, h - 10, 10):
        c.fill(c.m_rect(4, y, w - 4, y + 2), AMBER_DARK)
    return c


# ---------------- export ----------------

def paste(dst, src, ox, oy):
    for y in range(src.h):
        for x in range(src.w):
            col = src.px[y][x]
            if col is not None and 0 <= ox + x < dst.w and 0 <= oy + y < dst.h:
                dst.px[oy + y][ox + x] = col


def strip(items, bg, pad=10, gap=12):
    """items: list of rows, each row a list of canvases."""
    w = pad * 2 + max(sum(c.w for c in row) + gap * (len(row) - 1) for row in items)
    h = pad * 2 + sum(max(c.h for c in row) for row in items) + gap * (len(items) - 1)
    sheet = C(w, h, bg)
    y = pad
    for row in items:
        x = pad
        for c in row:
            paste(sheet, c, x, y)
            x += c.w + gap
        y += max(c.h for c in row) + gap
    return sheet


FILES = []


def save(name, canvas):
    canvas.save(os.path.join(OUT, name))
    FILES.append((name, canvas.w, canvas.h))
    return canvas


def main():
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(os.path.join(OUT, "previews"), exist_ok=True)

    panel = save("panel_frame_96x96.png", panel_frame(96, 24))
    buttons = {s: save("button_%s_192x64.png" % s, button(192, 64, s))
               for s in ("normal", "hover", "pressed", "disabled")}
    for s in ("normal", "hover", "pressed", "disabled"):
        save("button_%s_96x32.png" % s, button(96, 32, s))
    tabs = {s: save("tab_%s_128x48.png" % s, tab(128, 48, s))
            for s in ("active", "inactive", "hover")}
    for s in ("active", "inactive", "hover"):
        save("tab_%s_64x24.png" % s, tab(64, 24, s))
    cb_on = save("checkbox_on_48x48.png", checkbox(48, True))
    cb_off = save("checkbox_off_48x48.png", checkbox(48, False))
    save("checkbox_on_96x96.png", checkbox(96, True))
    save("checkbox_off_96x96.png", checkbox(96, False))
    track = save("slider_track_192x16.png", slider_track(192, 16))
    save("slider_track_96x8.png", slider_track(96, 8))
    knob = save("slider_knob_48x48.png", slider_knob(48))
    save("slider_knob_24x24.png", slider_knob(24))
    save("scrollbar_track_16x192.png", scrollbar_track(16, 192))
    save("scrollbar_thumb_16x64.png", scrollbar_thumb(16, 64))

    preview = strip([
        [panel, buttons["normal"], tabs["active"]],
        [buttons["hover"], buttons["pressed"], buttons["disabled"]],
        [tabs["inactive"], tabs["hover"], cb_on, cb_off],
        [track, knob],
        [scrollbar_track(96, 16), scrollbar_thumb(64, 16)],
    ], BG)
    preview.save(os.path.join(OUT, "previews", "uikit_strip_panel.png"))

    with open(os.path.join(OUT, "uikit_manifest.json"), "w") as f:
        json.dump({
            "project": "counterfire",
            "set": "uikit",
            "version": 1,
            "date": "2026-12-21",
            "style": "flat hard-edged controls in the game palette, dark plate with an amber edge cue",
            "alpha": "true alpha, every pixel is 0 or 255, no soft shadow",
            "text": "none in the art, the game draws every label",
            "palette": {"ground": "#0c0e0d", "fill": "#14160f", "fill_hover": "#23251e",
                        "fill_pressed": "#101208", "border": "#726e5b", "border_dim": "#38382e",
                        "amber": "#c9a25a", "amber_dark": "#77602f", "groove": "#0a0b09"},
            "panel": {"file": "panel_frame_96x96.png", "size_px": [96, 96],
                      "nine_slice_margins_px": {"left": 24, "top": 24, "right": 24, "bottom": 24},
                      "centre": "stretch", "notes": "corner ticks sit inside the 24 px corner slices, the edge slices are flat so a stretch stays clean"},
            "files": [{"file": n, "size_px": [w, h]} for (n, w, h) in FILES],
            "states": {"button": ["normal", "hover", "pressed", "disabled"],
                       "tab": ["active", "inactive", "hover"],
                       "checkbox": ["on", "off"]},
            "previews": ["previews/uikit_strip_panel.png"],
        }, f, indent=2)
        f.write("\n")
    print("wrote", len(FILES), "files to", os.path.normpath(OUT))


if __name__ == "__main__":
    main()
