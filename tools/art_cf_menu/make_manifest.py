import json, os, struct, zlib, hashlib

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "art", "cfmenu")


def dims(p):
    return struct.unpack(">II", open(p, "rb").read(24)[16:24])


def alpha_set(path):
    data = open(path, "rb").read()
    w, h = dims(path)
    i, idat = 8, b""
    while i < len(data):
        ln = struct.unpack(">I", data[i:i + 4])[0]
        typ = data[i + 4:i + 8]
        if typ == b"IDAT":
            idat += data[i + 8:i + 8 + ln]
        i += 12 + ln
    raw = zlib.decompress(idat)
    stride = w * 4 + 1
    seen = set()
    for y in range(h):
        seen |= set(raw[y * stride + 1:(y + 1) * stride][3::4])
    return sorted(seen)


MAN = {
    "set": "counterfire menu art",
    "version": 1,
    "order_ref": "room msg 823 slot 2",
    "author": "artist",
    "alpha_rule": "0 or 255 only",
    "colors": {
        "amber #e0a030": "the frame accent, the title rule and the rank tick",
        "bone #e8ece6": "the title bar",
        "field #14160f": "the menu plate",
        "black #080a0c": "the base sheet",
        "slate #1b2228 / #2c353a": "plant silhouettes, low contrast on purpose"
    },
    "menu_backgrounds": {
        "files": {"phone": "menu_bg_1080x2400.png", "landscape": "menu_bg_1220x686.png"},
        "mark_space_phone": "top third, 0 to 800 px, no detail; amber hairline at y 804 from x 86 to 346",
        "mark_space_landscape": "left third, 0 to 400 px, no detail; amber rule at x 85, y 68 to 288",
        "detail": "plant silhouettes start at 46% of the height on the phone and at 34% of the width on landscape"
    },
    "mission_cards": {
        "size": "480x270",
        "files": {"normal": "mission_card_480x270.png", "locked": "mission_card_locked_480x270.png"},
        "window": "picture window is transparent, 10 px in from the sides and the top, 62 px up from the bottom",
        "title_strip": "bottom 52 px, opaque, amber rule above it, title bar guide at x 18 to 62% of the width, rank tick at x 436 to 460",
        "locked": "muted rule and title bar, flat dark hatch bars every 30 px inside the window, padlock in the middle"
    },
    "previews": [
        "previews/cards_on_light.png", "previews/cards_on_dark.png",
        "previews/menu_sheet_on_light.png", "previews/menu_sheet_on_dark.png",
        "previews/menu_bg_1080x2400_with_mark.png", "previews/menu_bg_1220x686_with_mark.png",
        "previews/card_filled_480x270.png", "previews/card_locked_filled_480x270.png"
    ],
    "preview_note": "the mark block and the thumbnail behind the card window are flat stand-ins, not game assets",
    "tool": "tools/art_cf_menu/gen_cfmenu.py",
    "files": []
}

for name in sorted(os.listdir(OUT)):
    if not name.endswith(".png"):
        continue
    p = os.path.join(OUT, name)
    w, h = dims(p)
    MAN["files"].append({"path": "art/cfmenu/" + name, "w": w, "h": h,
                         "alpha_values": alpha_set(p),
                         "md5": hashlib.md5(open(p, "rb").read()).hexdigest()})

with open(os.path.join(OUT, "cfmenu_manifest.json"), "w") as f:
    json.dump(MAN, f, indent=2)
    f.write("\n")
print("files", len(MAN["files"]))
for e in MAN["files"]:
    if not set(e["alpha_values"]) <= {0, 255}:
        print("ALPHA WARN", e["path"], e["alpha_values"])
