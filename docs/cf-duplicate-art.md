# Duplicate art: byte-identical files removed

Audit item B3. Branch `freebuff/cf-b3-dup-art`, off cf-next `2733a77`.

## What the audit found

18 art PNGs that shared bytes with another art PNG. The audit named them as
examples; a hash of every PNG under `art/` found 17 groups, 35 files.

## What changed

The file that code loads, or the one the art manifest names, stayed. The other
copy of the same bytes went. Nothing that the game loads was removed.

| Kept | Removed | Why |
| --- | --- | --- |
| `art/cfcivilhud/chip_live_130.png` | `art/cfcivchipbar/civchip_live_1080.png` | code loads the HUD chip; the chipbar file was a check sheet with the same bytes |
| `art/cfcivilhud/chip_live_100.png` | `art/cfcivchipbar/civchip_live_1280.png` | same |
| `art/cfcivilhud/chip_lost_130.png` | `art/cfcivchipbar/civchip_lost_1080.png` | same |
| `art/cfcivilhud/chip_lost_100.png` | `art/cfcivchipbar/civchip_lost_1280.png` | same |
| `art/cfcivilhud/chip_zero_130.png` | `art/cfcivchipbar/civchip_zero_1080.png` | same, and no code or test named the copy |
| `art/cfcivilhud/chip_zero_100.png` | `art/cfcivchipbar/civchip_zero_1280.png` | same |
| `art/cfcivilhud/civilian_32.png` | `art/cfcivfailbanner/marks/civilian_32.png` | code loads the HUD mark |
| `art/cfcivilhud/civilian_32.png` | `art/cfcivsafebanner/marks/civilian_32.png` | same |
| `art/cfcivilhud/civilian_lost_32.png` | `art/cfcivfailbanner/marks/civilian_lost_32.png` | code loads the HUD lost mark |
| `art/cfcivfailbanner/marks/civilian_48.png` | `art/cfcivsafebanner/marks/civilian_48.png` | both are check sheets; one copy is enough |
| `art/cfcivsafebanner/safebanner_1280_font100.png` | `..._allkept_m48.png` | the alias was byte for byte the default plate |
| `art/cfcivsafebanner/safebanner_1080_font130.png` | `..._allkept_m48.png` | same |
| `art/cfsquadsheet/marks/special_forces_48.png` | `art/cfsquadmarks_terrain/special_forces_48.png` | the hook loads the squad sheet mark |
| `art/cfsquadsheet/marks/special_forces_32.png` | `art/cfsquadmarks_terrain/special_forces_32.png` | same, and nothing loads the 32 |
| `art/cfsquadsheet/marks/suicide_bomber_48.png` | `art/cfsquadmarks_terrain/suicide_bomber_48.png` | the hook loads the squad sheet mark |
| `art/cfsquadsheet/marks/suicide_bomber_32.png` | `art/cfsquadmarks_terrain/suicide_bomber_32.png` | same, and nothing loads the 32 |
| `art/cfsquadsheet/marks/suicide_bomber_spent_48.png` | `art/cfsquadmarks_terrain/suicide_bomber_spent_48.png` | same |
| `art/cfsquadsheet/marks/suicide_bomber_spent_32.png` | `art/cfsquadmarks_terrain/suicide_bomber_spent_32.png` | same |

## What else moved with it

- `export_presets.cfg`: the 7 deleted files that were in the B2 exclude list are
  out of the list. The remaining 27 check sheets still are in it.
- `tests/run_cf_unused_art_tests.gd`: the list is 27 files.
- `data/cf_art_hooks.gd`: the safe plate list no longer names the two
  `_allkept_m48` aliases.
- `tools/art_cf_civ_safe_banner/gen_safe.py`: no longer writes the aliases, so a
  rebuild cannot put them back.
- Docs: `docs/cf-unused-art.md`, `docs/art-cf-civ-safe-banner.md` and the
  `art/cfsquadsheet` manifest note carry the new counts and the reasons.

## What stays

The art folder still holds files that look alike but are not the same bytes, and
run-time art built from an id and a size. The new test only compares bytes, so it
never asks for a file that the game builds a path to.

## Tests

`tests/run_cf_dup_art_tests.gd` hashes every PNG under `art/` and fails if two
share their bytes. It also fails if the safe plate hook names an
`_allkept_m48` file, and prints the file count.
