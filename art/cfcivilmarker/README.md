# art/cfcivilmarker

The Counterfire civilian marker: one person, live and lost, at 48, 32 and 16.

    civilian_48.png   civilian_32.png   civilian_16.png
    civilian_lost_48.png   civilian_lost_32.png   civilian_lost_16.png

Two inks per file. Live is a light body #f4f7f9 with a dark keyline #14181a, so
the keyline holds it on sand (8.22:1) and the body holds it on asphalt (9.78:1).
Lost turns the pair round: a dark red body #7a1a13 with the light keyline, holds
sand at 4.87:1 and asphalt at 9.78:1, and cuts the head clear of the body.

No circle, diamond, ring or cross is used, so it never reads as friendly, enemy,
objective or casualty.

    previews/contact-sheet_1to1_sand.png      1:1 on sand, plus a 6x zoom
    previews/contact-sheet_1to1_asphalt.png   1:1 on asphalt
    previews/map-row_1to1.png                 over the real terrain tiles

Build with `python3 tools/art_cf_civil_marker/gen_civil.py`. Details in
docs/art-cf-civil-marker.md.
