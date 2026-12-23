# Counterfire end of mission card (art-cf-endcard)

The end of mission screen opens when a campaign mission or a custom game ends.
It reads the mission name, the side, the result word, the reason line, the
objectives and the four stats. This set gives that screen a card to sit on: a
nine slice panel that fits both supported layouts, a result band in amber for a
win and in red for a loss, a rule, a reason well, a pay row, two buttons and a
shield mark for each result.

It is art only. No game code is changed here: the screen still draws its own
text and its vector buttons, and the wiring is a separate job for gameplay-dev.

## Files in art/cfendcard/

| File | Size | Border | What it is |
| --- | --- | --- | --- |
| endcard_panel_9slice_384x384.png | 384x384 | 40 px | main card: soot edge, bone rim, plate fill, amber corner cuts |
| endcard_band_win_9slice_640x96.png | 640x96 | 28 px | win result band, amber fill, gold hairline, dark left cap |
| endcard_band_fail_9slice_640x96.png | 640x96 | 28 px | fail result band, red fill, bone hairline, dark left cap |
| endcard_rule_512x8.png | 512x8 | none | bone hairline with an amber tick at each end, tiles in x |
| endcard_reason_9slice_512x112.png | 512x112 | 20 px | inset well for the reason line, muted left bar |
| endcard_pay_9slice_448x64.png | 448x64 | 14 px | raised pay row with an amber tick at the left |
| endcard_button_9slice_256x72.png | 256x72 | 16 px | primary button, amber outline |
| endcard_button_hover_9slice_256x72.png | 256x72 | 16 px | primary button on hover, gold outline |
| endcard_button_secondary_9slice_256x72.png | 256x72 | 16 px | secondary button, muted outline |
| endcard_button_secondary_hover_9slice_256x72.png | 256x72 | 16 px | secondary button on hover, bone outline |
| endcard_badge_win_128.png, _96, _64 | 128, 96, 64 | none | win shield mark, chevron and bar |
| endcard_badge_fail_128.png, _96, _64 | 128, 96, 64 | none | fail shield mark, broken bar and a crack |
| endcard_manifest.json | | | the set manifest: sizes, borders, palette |

No text is baked into any file, so the no text rule holds for the whole set. The result word, the mission name, the reason
and the pay number go on top in game code.

## Palette

The HUD set: soot #1a1714, plate #24201c, bone #e2dccb, muted #948f7e, amber
#c9a25a, gold #d8b26a. The fail red is #a8452f and the objective green #8aa37a,
so the card sits beside the existing HUD without a new colour.

## How the card is meant to be used

- Panel: 9-slice with a 40 px border. The inside of the border is one flat
  colour, so it stretches to any card size with no seam.
- Bands: 9-slice with a 28 px border. Put the result word left, the shield mark
  right, inside the border. Win band for SUCCESS, fail band for FAILED.
- Rule: stretch or tile in x under the band.
- Reason well: 9-slice, 20 px border, the reason line sits inside with a 24 px
  left inset to clear the muted bar.
- Pay row: 9-slice, 14 px border, the PAY label and number sit inside with a
  16 px left inset to clear the amber tick.
- Buttons: 9-slice, 16 px border, at least 64 px tall so the touch target holds.
  Primary is CONTINUE, secondary is BACK.
- Shield marks: 64 px for the band, 96 or 128 when the card is shown on its own.

## Previews

    docs/art-previews/cfendcard/debrief_mock_1280x720.png   a full win card with sample text
    docs/art-previews/cfendcard/parts_sheet.png             every part on one plate

The text in the preview is drawn by the generator for the mock only and is not
in any shipped file.

## Rebuild

    PYTHONPATH=~/pylibs python3 tools/art_cf_endcard/gen_endcard.py
    python3 tools/art_cf_endcard/add_manifest.py

The generator writes the 16 files, the set manifest and both previews. The
second command adds the 16 rows to art/manifest.json under ui_runtime and
updates the summary counts.

## Tests

    godot --headless --path . -s tests/run_cf_endcard_tests.gd

The suite proves each file loads at its size, every 9-slice has one flat colour
inside its border, the outer edge is soot, the win band is amber and the fail
band is red, the rule touches both edges and carries its ticks at the ends, the
shield marks are solid in the middle with a clear corner, the art manifest lists
all 16 rows and this doc.

## Wiring left for game code

- Draw the panel instead of the plain plate in the debrief screen.
- Pick the win or fail band and the matching shield mark from
  CFDebrief.panel_state().
- Put the reason line in the well and the pay row beside the stats.
- Swap the two vector buttons for the button sheets, with the hover sheets on
  focus and hover.
- Nothing here changes the 1280x720 layout or the 1080x608 compact one until the
  code calls it.
