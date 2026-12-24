# Screen fit: the field guide, the civilian detail panel and the civilian fail sheet

Branch freebuff/cf-fit-sheets, on cf-next fd1b1ac. No gameplay change, no bump.
The diff is the screen fit suite and this note.

## What was missing

The screen fit suite drew 13 sheets at 844x390 and 1280x720 and counted the tap
boxes that end off the screen. Three sheets a phone can open were never drawn:

- the field guide, opened from MENU
- the civilian detail panel, opened from the civilian chip
- the civilian fail end sheet, shown when too many civilians are lost

## Numbers before

- suite: 57 checks, 0 failures. 13 sheets drawn, three sheets not drawn at all.
- field guide panel at 844x390: (224.5, 56.0) 325.0 x 258.0. At 1280x720:
  (338.7, 120.0) 538.6 x 460.0. Both inside the screen, never measured.
- civilian panel at 844x390: (336.0, 53.0) 300.0 x 162.0, under a chip at
  (454.0, 5.0) 182.0 x 40.0. At 1280x720: (772.0, 53.0) 300.0 x 162.0.
- civilian fail plate at 844x390: (16.0, 104.0) 812.0 x 90.4. At 1280x720:
  (200.0, 167.0) 880.0 x 98.0. Both inside the screen, never measured.
- the fail end sheet draws no tap box. A tap anywhere on it goes back to the
  menu, and nothing held that.

## What the suite does now

- opens the field guide from MENU and draws it, then closes it from its own
  button and checks the flag.
- opens the civilian panel from the chip and draws it, then taps outside it and
  checks that the panel closed.
- shows the civilian fail end sheet and checks three things: it draws no tap
  box on purpose, its plate keeps a side margin and stays clear of the bottom
  edge, and the live fail line sits inside the plate.
- taps the fail sheet and checks the game lands on the menu.
- pins the panel and plate rects for both screen sizes, so a later style pass
  that grows a sheet off the screen fails here first.

## Numbers after

- suite: 93 checks, 0 failures. All 16 sheets drawn at both screen sizes.
- tap boxes off the screen on every sheet: 0, at both sizes, as before.
- fail end sheet: 0 tap boxes, and a tap on it lands on the menu.
