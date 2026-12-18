#!/usr/bin/env python3
"""Process the AI answers for the Counterfire vehicle wave 1 pack.

For every entry in manifest.json that has a matching file in out/ (png, jpg
or webp), this script:
  1. finds the flat #00A0E0 background (or whatever flat colour came back),
  2. keys the background out to alpha and keeps the largest object, which drops
     the corner watermark and any stray specks,
  3. crops to the object, scales it to the size of the old cell's object and
     pastes it into a copy of the old sheet at the same cell anchor,
  4. writes a compare image (old vs new, native and in-game size, dark and light).

It never edits art/ unless you pass --write-variant. Then it writes a new
variant sheet next to the old one (<name>_v2.png) and does not touch the
original or the manifest.

Run from the repo root:
    python3 tools/ai_vehicle_wave1/process.py
    python3 tools/ai_vehicle_wave1/process.py --write-variant
"""
from __future__ import annotations

import argparse
import json
from collections import deque
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent
REPO = HERE.parents[1]

GAME_SCALE = 0.5  # CFArt.ART_SCALE, the world size of a cell in the game
DARK = (32, 32, 32)
LIGHT = (216, 216, 216)


def load_answer(path: Path) -> Image.Image:
    im = Image.open(path).convert("RGBA")
    if im.size != (1024, 1024):
        # The prompts ask for 1024x1024. Accept other sizes but square them off.
        side = max(im.size)
        sq = Image.new("RGBA", (side, side), (0, 0, 0, 0))
        sq.alpha_composite(im, ((side - im.width) // 2, (side - im.height) // 2))
        im = sq
    return im


def estimate_bg(rgb: np.ndarray) -> np.ndarray:
    """Median colour of the outer 8 px border (the flat background)."""
    border = np.concatenate(
        [rgb[:8].reshape(-1, 3), rgb[-8:].reshape(-1, 3), rgb[:, :8].reshape(-1, 3), rgb[:, -8:].reshape(-1, 3)]
    )
    return np.median(border, axis=0)


def largest_component(mask: np.ndarray) -> np.ndarray:
    """Return a boolean mask with only the largest 4-connected foreground blob."""
    h, w = mask.shape
    seen = np.zeros((h, w), dtype=bool)
    best: list[tuple[int, int]] = []
    ys, xs = np.nonzero(mask)
    for y0, x0 in zip(ys.tolist(), xs.tolist()):
        if seen[y0, x0]:
            continue
        q = deque([(y0, x0)])
        seen[y0, x0] = True
        comp: list[tuple[int, int]] = []
        while q:
            y, x = q.popleft()
            comp.append((y, x))
            if y > 0 and mask[y - 1, x] and not seen[y - 1, x]:
                seen[y - 1, x] = True
                q.append((y - 1, x))
            if y + 1 < h and mask[y + 1, x] and not seen[y + 1, x]:
                seen[y + 1, x] = True
                q.append((y + 1, x))
            if x > 0 and mask[y, x - 1] and not seen[y, x - 1]:
                seen[y, x - 1] = True
                q.append((y, x - 1))
            if x + 1 < w and mask[y, x + 1] and not seen[y, x + 1]:
                seen[y, x + 1] = True
                q.append((y, x + 1))
        if len(comp) > len(best):
            best = comp
    out = np.zeros((h, w), dtype=bool)
    if best:
        by, bx = zip(*best)
        out[np.array(by), np.array(bx)] = True
    return out


def key_out(img: Image.Image) -> Image.Image:
    """Key the flat background to alpha, keep the largest object, crop to it."""
    rgba = np.array(img.convert("RGBA"))
    rgb = rgba[..., :3].astype(np.float32)
    bg = estimate_bg(rgb)
    dist = np.sqrt(((rgb - bg) ** 2).sum(axis=-1))
    # Soft alpha from the distance to the flat background colour. Pixels close
    # to the background are transparent, the object interior is opaque, and the
    # blended rim gets a partial alpha instead of a hard blue fringe.
    lo, hi = 25.0, 150.0
    alpha_all = np.clip((dist - lo) / (hi - lo), 0.0, 1.0)
    # Keep only the largest object (drops the corner watermark and stray specks).
    core = largest_component(alpha_all > 0.15)
    keep = grown_mask(core, 4)
    alpha = np.where(keep, alpha_all, 0.0)
    # Despill: edge pixels are a mix of the object and the old background.
    # Remove the background share so no blue fringe survives on the sprite.
    a3 = np.maximum(alpha, 0.04)[..., None]
    rgb_fixed = np.clip((rgb - (1.0 - a3) * bg) / a3, 0.0, 255.0)
    out_rgb = np.where((alpha > 0.0)[..., None], rgb_fixed, 0.0)
    out = np.dstack([out_rgb, (alpha * 255.0)]).round().astype(np.uint8)
    res = Image.fromarray(out, "RGBA")
    bbox = res.getchannel("A").point(lambda a: 255 if a > 8 else 0).getbbox()
    if bbox is None:
        raise ValueError("no object found after keying")
    return res.crop(bbox)


def grown_mask(mask: np.ndarray, steps: int = 3) -> np.ndarray:
    """Dilate a boolean mask by a few pixels (8-connected)."""
    g = mask.copy()
    for _ in range(steps):
        p = np.pad(g, 1)
        g = p[1:-1, 1:-1] | p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:] | p[:-2, :-2] | p[:-2, 2:] | p[2:, :-2] | p[2:, 2:]
    return g


def fit_into(old_cell: Image.Image, new_obj: Image.Image, cell_size: int) -> Image.Image:
    """Place the new object into a transparent cell, matched to the old object box."""
    old = old_cell.getchannel("A").point(lambda a: 255 if a > 8 else 0).getbbox()
    if old is None:
        raise ValueError("old cell is empty")
    ow, oh = old[2] - old[0], old[3] - old[1]
    nw, nh = new_obj.size
    scale = min(ow / nw, oh / nh)
    w, h = max(1, round(nw * scale)), max(1, round(nh * scale))
    obj = new_obj.resize((w, h), Image.LANCZOS)
    # Centre the new object on the old object's centre, so the pivot stays put.
    cx = (old[0] + old[2]) / 2.0
    cy = (old[1] + old[3]) / 2.0
    x = round(cx - w / 2.0)
    y = round(cy - h / 2.0)
    out = Image.new("RGBA", (cell_size, cell_size), (0, 0, 0, 0))
    out.alpha_composite(obj, (x, y))
    return out


def compare_image(old: Image.Image, new: Image.Image, cell_size: int) -> Image.Image:
    """Rows: dark, light. Columns: old native, new native, old at game size, new at game size."""
    small = round(cell_size * GAME_SCALE)
    pad = 12
    w = cell_size * 2 + small * 2 + pad * 5
    h = (cell_size + pad * 2) * 2 + pad
    canvas = Image.new("RGB", (w, h), (128, 128, 128))
    draw = ImageDraw.Draw(canvas)
    for row, bg in enumerate((DARK, LIGHT)):
        y = pad + row * (cell_size + pad * 2)
        draw.rectangle([0, y - pad, w, y + cell_size + pad], fill=bg)
        x = pad
        for img, sz in ((old, cell_size), (new, cell_size), (old, small), (new, small)):
            tile = img if sz == cell_size else img.resize((sz, sz), Image.LANCZOS)
            canvas.paste(tile, (x, y), tile)
            x += sz + pad
    return canvas


def main() -> None:
    ap = argparse.ArgumentParser(description="Process AI answers for the Counterfire vehicle wave 1 pack.")
    ap.add_argument("--manifest", default=str(HERE / "manifest.json"))
    ap.add_argument("--out-dir", default=str(HERE / "out"), help="folder with the AI answers named <id>.png/jpg/webp")
    ap.add_argument("--work-dir", default=str(HERE / "work"), help="folder for processed sheets and compare images")
    ap.add_argument("--write-variant", action="store_true", help="also write <sheet>_v2.png next to the old sheet in art/")
    args = ap.parse_args()

    manifest = json.loads(Path(args.manifest).read_text())
    out_dir = Path(args.out_dir)
    work = Path(args.work_dir)
    work.mkdir(parents=True, exist_ok=True)
    compare_dir = work / "compare"
    compare_dir.mkdir(exist_ok=True)

    sheets: dict[str, Image.Image] = {}
    done = 0
    missing = []
    for entry in manifest["entries"]:
        answer = None
        for ext in (".png", ".jpg", ".jpeg", ".webp"):
            p = out_dir / (entry["id"] + ext)
            if p.exists():
                answer = p
                break
        if answer is None:
            missing.append(entry["id"])
            continue
        src = entry["source"]
        sheet_rel = src["sheet"]
        cell_size = int(src["cell_px"][0])
        col, row = int(src["column"]), int(src["row"])
        if sheet_rel not in sheets:
            sheets[sheet_rel] = Image.open(REPO / sheet_rel).convert("RGBA").copy()
        sheet = sheets[sheet_rel]
        old_cell = sheet.crop((col * cell_size, row * cell_size, (col + 1) * cell_size, (row + 1) * cell_size))
        try:
            cut = key_out(load_answer(answer))
            new_cell = fit_into(old_cell, cut, cell_size)
        except Exception as exc:  # noqa: BLE001
            print(f"{entry['id']}: skipped ({exc})")
            missing.append(entry["id"])
            continue
        sheet.paste(new_cell, (col * cell_size, row * cell_size))
        new_cell.save(work / (entry["id"] + "_cell.png"))
        cmp_img = compare_image(old_cell, new_cell, cell_size)
        cmp_img.save(compare_dir / (entry["id"] + "_compare.png"))
        done += 1

    for sheet_rel, sheet in sheets.items():
        stem = Path(sheet_rel).stem
        out_sheet = work / (stem + "_v2.png")
        sheet.save(out_sheet)
        if args.write_variant:
            variant = (REPO / sheet_rel).with_name(stem + "_v2.png")
            sheet.save(variant)
            print(f"variant sheet: {variant.relative_to(REPO)}")

    print(f"processed {done} of {len(manifest['entries'])} frames")
    if missing:
        print("waiting for: " + ", ".join(missing))
    if done:
        print(f"compare images: {compare_dir}")
        print(f"sheets: {work}")


if __name__ == "__main__":
    main()
