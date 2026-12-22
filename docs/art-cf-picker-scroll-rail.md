# Counterfire picker scroll rail

The squad rows scroll one row at a time when a battle holds more squads than the
list can show. The rail sits in the 18 px gap between the rows and the detail
panel, 7 px right of the card edge, from the first visible card's top to the
last one's bottom. Until now it was three plain rects; this is the same rail as
art.

## Numbers

- Rail width 4 px at font 1.0 and at 1.3 (the code draws 4.0 at both).
- Thumb width 4 px, minimum height 24 px, amber #c9a25a with a 1 px #e2c484
  core so it reads as a grip at small height.
- Ground #1a2129 with a 1 px #11161c edge on the right, tiled 4 x 16.
- End caps 8 x 6 at font 1.0 and 10 x 8 at 1.3, cap colour #222a33, so the rail
  ends cleanly instead of a hard cut.
- Thumb height is track height times visible rows over all rows, never under 24.
  In the sheet a list of 12 rows with 9 in view gives a thumb of 456 px on a
  608 px track at font 1.0, and 584 on 778 at 1.3.

## Files

    art/cfpickerscrollrail/rail_ground_4x16_<font>.png        ground tile
    art/cfpickerscrollrail/rail_thumb_4x24_<font>.png         thumb at the minimum
    art/cfpickerscrollrail/rail_thumb_4x48_<font>.png
    art/cfpickerscrollrail/rail_thumb_4x96_<font>.png
    art/cfpickerscrollrail/rail_cap_top_<w>x<h>_<font>.png    end caps
    art/cfpickerscrollrail/rail_cap_bottom_<w>x<h>_<font>.png
    art/cfpickerscrollrail/rail_sheet_<font>.png              the rail beside a scrolled list,
                                                              thumb at the scrolled position and at the top
    art/cfpickerscrollrail/contact_rail.png                   both sheets
    art/cfpickerscrollrail/cfpickerscrollrail_manifest.json   every number above

`<font>` is `font100` and `font130`.

## Build

    cd tools/art_cf_picker_scroll_rail
    python3 gen_rail.py
