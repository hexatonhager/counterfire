# Counterfire civilian and collateral warning art (art-cf-civwarn)

Two things the mission shows when civilians die, both art only:

1. **The brief band.** A short strip at the top of the play area, shown for a
   few seconds each time a civilian is lost, and again in a limit state when
   the mission is one loss away from failing. It carries a lost mark at the
   left, one short line and the count.
2. **The failure stamp.** A worn red ink stamp the mission presses over the map
   when the civilian limit is passed. The middle is clear, so the game draws
   its own word there.

No game code is changed here: the mission still draws its own text and places
these pieces when the wiring job calls them.

## Files in art/cfcivwarn/

| File | Size | Border | What it is |
| --- | --- | --- | --- |
| civwarn_band_9slice_640x72.png | 640x72 | 24 px | lost brief band: plate ground, red lost bar under the top edge, red left cap, worn ink |
| civwarn_band_limit_9slice_640x72.png | 640x72 | 24 px | limit brief band: fail red bar, red left cap, three amber limit ticks at the right |
| civwarn_stamp_9slice_512x160.png | 512x160 | 32 px | blank failure stamp: worn red double rim, corner cuts, clear centre |
| civwarn_hatch_64x64.png | 64x64 | none | danger hatch: single pixel diagonal red stripes, seamless on both axes |
| civwarn_rule_512x8.png | 512x8 | none | worn red hairline, broken ink, tiles in x |
| civwarn_mark_lost_128.png, _96, _64 | 128, 96, 64 | none | stamped lost mark: pressed ring with nicks and a cross |
| civwarn_mark_limit_128.png, _96, _64 | 128, 96, 64 | none | stamped limit mark: pressed ring and a full bar |
| civwarn_manifest.json | | | the set manifest: sizes, borders, palette |

No text is baked into any file. The warning line, the count, the limit and the
stamped word go on top in game code.

## Palette

The HUD set: soot #1a1714, plate #24201c, bone #e2dccb, muted #948f7e, amber
#c9a25a, gold #d8b26a and the fail red #a8452f. The lost red is #c96a5c, the
same red the civilian chip in the HUD already uses in its lost state, so the
band and the chip read as one alert.

## How the pieces are meant to be used

- **Brief band.** 9-slice with a 24 px border, at least 72 px tall. Mark at 32
  in the band at 1280 font 1.0 and at 40 in the band at 1080 font 1.3, then the
  line and the count in the band. The centre of the border is one flat colour,
  so the band can be wider than 640 with no seam.
- **Stamp.** 9-slice with a 32 px border, 512 by 160 or taller. The centre cell
  is clear, so the word is drawn inside with at least a 40 px inset from the
  rim. Turn the stamp 3 to 5 degrees when the mission places it, the way a hand
  press lands off square. Keep the turn small enough that the corners stay on
  the plate.
- **Hatch.** Tile at 64 px over the play area only while the limit state is
  live, at low alpha, or use it as a strip under the band. It is seamless in
  both axes, so no seam shows on a wide or tall fill.
- **Rule.** Stretch or tile in x under the band, 8 px tall.
- **Marks.** 32 in the band, 64 in a HUD row, 96 or 128 when the stamp is shown
  on its own.

## Fit at both layouts

| canvas | band | band height | mark | stamp |
| --- | --- | --- | --- | --- |
| 1280x720 | up to 640 wide | 72 | 32 | 512x160 |
| 1080x608, font 1.3 | up to 640 wide | 72 | 40 | 512x160 |

The band sits inside the play area under the top bar, 24 px from the left edge,
and clears the civilian chip in the top bar which is the same alert at a
smaller size.

## Previews

    docs/art-previews/cfcivwarn/warning_mock_1280x720.png   both bands and the stamp over a sample map
    docs/art-previews/cfcivwarn/parts_sheet.png             every part on one plate

The text in the mock is drawn by the generator for the mock only and is not
baked into any shipped file.

## Rebuild

    PYTHONPATH=~/pylibs python3 tools/art_cf_civwarn/gen_civwarn.py
    python3 tools/art_cf_civwarn/add_manifest.py

The generator writes the eleven files, the set manifest and both previews. The
second script adds the sheets to the project manifest as `ui_runtime`.

## Tests

    godot --headless --path . -s tests/run_cf_civwarn_tests.gd

The suite proves every file loads at its size, every slice has a flat border
centre and ink on its edges, the rule ends match so it tiles, the hatch wraps on
both axes, the two bands are different states and only the limit band carries
amber, the stamp centre is clear, the marks read as rings in red ink, and both
manifests plus this doc list the same files.

## Wiring still to do in game code

- Load the band and pick the state from the sim: a lost event, or the limit
  state when the dead count is one below the mission limit.
- Place the band under the top bar, hold it four seconds on a lost event, and
  keep it while the limit state holds.
- Place the stamp over the play area on the fail, turn it, and draw the word
  inside it.
- Keep every piece behind the existing civilian checks, so a mission with no
  civilians shows none of this.
