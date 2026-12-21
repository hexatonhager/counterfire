"""Build art/cfthumb/cfthumb_manifest.json and check every file.
Alpha must be 0 or 255 only where a file has alpha at all."""
import json, os, subprocess, hashlib
import read_maps

HERE = os.path.dirname(__file__)
ART = os.path.normpath(os.path.join(HERE, "..", "..", "art", "cfthumb"))

MAP_NAMES = {"test": "TEST MAP (MANSOUR STREET)", "district": "OLD DISTRICT (AL-NOOR CLINIC)",
             "valley": "TWIN VALLEY (RIDGE ROAD)", "citadel": "CITADEL QUARTER (OLD SOUQ)",
             "grand": "GRAND CITADEL (FOUR QUARTERS)"}
MARK_SHAPE = {"test": "one small block with a street line through it",
              "district": "two bars with a road gap",
              "valley": "a V between two ridge lines",
              "citadel": "a walled square with a gate gap",
              "grand": "a 2x2 grid, four quarters"}


def sha(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        h.update(f.read())
    return h.hexdigest()


def probe(path):
    out = subprocess.run(["identify", "-format", "%w %h %[channels]", path], capture_output=True, text=True).stdout.split()
    w, h, channels = int(out[0]), int(out[1]), out[2]
    alpha_ok = None
    if "a" in channels:
        txt = subprocess.run(["convert", path, "-alpha", "extract", "-depth", "8", "-unique-colors", "txt:"],
                             capture_output=True, text=True).stdout
        greys = set()
        for line in txt.splitlines():
            if line.startswith("#") or not line.strip():
                continue
            greys.add(line.split("(")[1].split(")")[0].strip().split(",")[0] if "(" in line else line.split()[-1])
        alpha_ok = greys <= {"0", "255"}
        if not alpha_ok:
            print("  ALPHA FAIL", path, sorted(greys)[:8])
    return w, h, channels, alpha_ok


def main():
    data = read_maps.parse()
    files = []
    for name in sorted(os.listdir(ART)):
        if not name.endswith(".png"):
            continue
        w, h, ch, ok = probe(os.path.join(ART, name))
        files.append({"file": name, "w": w, "h": h, "channels": ch, "alpha_only_0_or_255": ok, "sha256": sha(os.path.join(ART, name))})
    marks = []
    for name in sorted(os.listdir(os.path.join(ART, "marks"))):
        p = os.path.join(ART, "marks", name)
        w, h, ch, ok = probe(p)
        mid = name[len("mark_"):-len("_96.png")]
        marks.append({"file": "marks/" + name, "map": mid, "w": w, "h": h, "channels": ch,
                      "alpha_only_0_or_255": ok, "shape": MARK_SHAPE[mid], "sha256": sha(p)})
    maps = []
    for mid, m in data.items():
        maps.append({"id": mid, "name": MAP_NAMES[mid], "w": int(m["w"]), "h": int(m["h"]),
                     "thumbnail": "map_%s_480x270.png" % mid,
                     "read_from_maps_gd": {"roads": len(m["roads"]), "buildings": len(m["buildings"]),
                                           "covers": len(m["covers"]), "objectives": len(m["objectives"])},
                     "mark": "marks/mark_%s_96.png" % mid})
    man = {
        "set": "Counterfire map thumbnails",
        "repo": "hexatonhager/counterfire",
        "branch": "freebuff/art-cf-thumb",
        "base": "main 70e240a",
        "art_only": True,
        "source": "every shape comes from data/maps.gd: the map size, the road rects, the building rects, the cover rects and the objective points. No picture is invented.",
        "grand_note": "Grand Citadel builds its 140 buildings at load from a fixed table plus a seeded jitter. The thumbnail uses the exact block grid, the exact landmark centres and the exact building sizes, and leaves out the few pixels of jitter.",
        "palette": {"bg": "#0c0e0d", "field": "#14160f", "road": "#2c2c26", "building": "#3d3e34",
                    "cover": "#24251d", "frame": "#2b2b28", "hairline": "#1e1f19", "amber": "#e0a030", "bone": "#e8ece6"},
        "thumbnail": {"size": "480x270", "map inset_px": 16,
                      "marks": "amber ring per objective, bone centre dot, bone marks on the US spawn side and amber marks on the insurgent side",
                      "no_text": True},
        "locked_overlay": {"file": "map_locked_480x270.png", "size": "480x270",
                           "how": "45 degree hatch in the frame colour every 10 px, 6 px dark, plus a clear 124x124 window in the bottom right corner with an amber rim, so the corner mark stays readable",
                           "use": "draw it over the thumbnail, then draw the mark in the window"},
        "alpha_rule": "alpha is 0 or 255 only",
        "files": files,
        "marks": marks,
        "maps": maps,
    }
    out = os.path.join(ART, "cfthumb_manifest.json")
    with open(out, "w") as f:
        json.dump(man, f, indent=2)
        f.write("\n")
    print("wrote", out)


if __name__ == "__main__":
    main()
