# Counterfire picker rows at 1558x720

The in-battle deploy picker row is 640.0 wide at 1558x720, 588.8 at 1280 and
496.8 at 1080. This set draws the two new squads in the 1558x720 row at font
1.0 and 1.3, with the 48 mark and the slim mark, so the phone landscape case
matches the rows already accepted for the other canvases.

## Numbers

Row 640x64. Selected row fill #141c24, idle #0b1116, 1 px edge #6e6b57, 4 px
amber pick bar #c9a25a on the selected row.

| case | name | count | effect | text starts x | room |
|---|---|---|---|---|---|
| 1558 font 1.0, mark 48 in a 54 well | 23 | 13 | 11 | 68 | 576 |
| 1558 font 1.0, slim mark 32 in a 38 well | 23 | 13 | 11 | 52 | 592 |
| 1558 font 1.3, mark 48 in a 54 well | 30 | 17 | 14 | 72 | 570 |
| 1558 font 1.3, slim mark 32 in a 38 well | 30 | 17 | 14 | 56 | 586 |

Text may start at the column in "text starts x", measured from the row's left
edge: 68 and 72 with the 48 mark, 52 and 56 with the slim mark. Name and men
count share line 1, the men count is right aligned at row width minus the 6
inset (8 at font 1.3), the effect line sits under the name.

Every line fits with 349 px or more to spare at the worst case, so nothing is
cut at this width.

## Files

    art/cfpickermarks1558/marks1558_1558_font100_m48.png   both rows, font 1.0, mark 48
    art/cfpickermarks1558/marks1558_1558_font100_m32.png   both rows, font 1.0, slim mark
    art/cfpickermarks1558/marks1558_1558_font130_m48.png   both rows, font 1.3, mark 48
    art/cfpickermarks1558/marks1558_1558_font130_m32.png   both rows, font 1.3, slim mark
    art/cfpickermarks1558/contact_1558.png                 all four sheets
    art/cfpickermarks1558/cfpickermarks1558_manifest.json  every width, contrast and start column

## Build

    cd tools/art_cf_picker_row_marks_1558
    python3 gen_1558.py

Marks are the accepted 49fa617 marks from art/cfsquadsheet/marks. Text is set
with ImageMagick from the game's own Barlow Condensed TTFs; pnglib.py is the
small PNG reader and writer used because this environment has no PIL.
