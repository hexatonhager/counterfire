# Unused art kept out of the phone pack

Audit item B2. Branch `freebuff/cf-b2-unused-art`, off cf-next `e7457f1`.

## What these files are

32 PNGs, 239,276 bytes, that no code names and `art/manifest.json` does not list. Almost all are check sheets: one screen drawn at 1080 and 1280, at text scale 1.0 and 1.3, or a chip in each of its states. They are the picture in a doc such as `docs/art-cf-civ-chip-in-bar.md` or `docs/art-cf-squad-picker-rows.md`, so a reader can see what the check found.

## What changed

Nothing is deleted. The Android preset leaves the 32 files out of the pack, by full path in `exclude_filter`. The repo keeps them, the docs keep their pictures, and the APK is 239 KB smaller. The whole folder is not excluded on purpose: `art/cfcivchipbar` and the other folders also hold art the game uses.

## What is not in this job

The art folder still holds 65 more PNGs that no code names, 826 KB, mostly squad marks, chip states and rail contact sheets. Some of them are built at run time from an id and a size, so a text search cannot prove they are unused. They stay, and the new test does not count them.

## Tests

`tests/run_cf_unused_art_tests.gd`, 6 checks: the list holds 32 files, each is on disk, none is named in code or in the manifest, none is in the filter as shipped, and the filter still drops tests and markdown. The list is by hand on purpose, so run-time art can never be swept in.
