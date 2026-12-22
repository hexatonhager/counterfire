# Picker rail at 1280x720 and 1080x608

The rail was drawn for the 1558 list. The list also fits 9 rows at 1280x720 and
7 at 1080x608, and the rows are shorter there, so the rail is shorter too. It is
the same 4 px rail with the same amber thumb, aligned to the real row list rect
from `loadout_layout` and `loadout_scroll_track`.

| canvas | rows | card | rail x | track height | thumb (9 or 7 of 12) | gap card to detail | gap rail to detail |
|---|---|---|---|---|---|---|---|
| 1280x720 | 9 | 588.8 x 45.6 | 642 | 458 | 344 | 18 px | 7 px |
| 1080x608 | 7 | 496.8 x 44.3 | 550 | 346 | 202 | 18 px | 7 px |
| 1558x720 | 5 | 640.0 x 77.6 | 693 | 412 | 172 | 18 px | 7 px |

The gap from the card edge to the detail panel is 18 px on all three canvases.
The rail sits 7 px off the card edge, so it keeps 7 px clear of the detail panel
and 11 px of the gap is between the card edge and the rail. The thumb is never
under 24 px tall.

Files:

    art/cfpickerrail1280/rail_1280x720.png
    art/cfpickerrail1280/rail_1080x608.png
    art/cfpickerrail1280/rail_1558x720.png
    art/cfpickerrail1280/contact_rail_three_cases.png
    art/cfpickerrail1280/cfpickerrail1280_manifest.json

Build: `cd tools/art_cf_rails_at_1280 && python3 gen_rails.py`
