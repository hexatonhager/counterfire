# Unused art kept out of the phone pack

Audit item B2. Branch `freebuff/cf-b2-unused-art`, off cf-next `e7457f1`.

## What these files are

27 PNGs, 233,203 bytes, that no code names and `art/manifest.json` does not list. Almost all are check sheets: one screen drawn at 1080 and 1280, at text scale 1.0 and 1.3, or a chip in each of its states. They are the picture in a doc such as `docs/art-cf-civ-chip-in-bar.md` or `docs/art-cf-squad-picker-rows.md`, so a reader can see what the check found.

## What changed

Nothing is deleted here. The Android preset leaves the 27 files out of the pack, by full path in `exclude_filter`. The repo keeps them, the docs keep their pictures, and the APK is 233 KB smaller. The whole folder is not excluded on purpose: `art/cfcivchipbar` and the other folders also hold art the game uses.

## Files dropped from this list

Five of the original 32 check sheets were deleted later as byte-for-byte copies (audit item B3, `docs/cf-duplicate-art.md`). They left this list and the exclude filter:

| Dropped | Kept copy | Reason |
| --- | --- | --- |
| `art/cfcivchipbar/civchip_live_1080.png` | `art/cfcivilhud/chip_live_130.png` | same bytes; code loads the HUD chip |
| `art/cfcivchipbar/civchip_live_1280.png` | `art/cfcivilhud/chip_live_100.png` | same bytes |
| `art/cfcivchipbar/civchip_lost_1080.png` | `art/cfcivilhud/chip_lost_130.png` | same bytes |
| `art/cfcivchipbar/civchip_lost_1280.png` | `art/cfcivilhud/chip_lost_100.png` | same bytes |
| `art/cfcivsafebanner/marks/civilian_48.png` | `art/cfcivfailbanner/marks/civilian_48.png` | same bytes; one check-sheet mark is enough |

## What is not in this job

The art folder still holds 65 more PNGs that no code names, 826 KB, mostly squad marks, chip states and rail contact sheets. Some of them are built at run time from an id and a size, so a text search cannot prove they are unused. They stay, and the new test does not count them.

## Tests

`tests/run_cf_unused_art_tests.gd`, 6 checks: the list holds 27 files, each is on disk, none is named in code or in the manifest, none is in the filter as shipped, and the filter still drops tests and markdown. The list is by hand on purpose, so run-time art can never be swept in.
