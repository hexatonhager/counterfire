# Screen fit proof

Branch `freebuff/cf-screen-fit`, off `freebuff/cf-ring-anchor` b37eea0, so the
fit run is not filled with the ring error that branch fixes. Merge the ring
branch first. No bump.

## What was short

No suite drew a whole screen and asked whether a player could reach its buttons.
The settings sheet was 328 px off a phone screen before `cf-settings-tabs`, and
nothing had caught it. Two smaller ones were still open:

- The missions screen on a 844x390 phone: `valley_ambush`, the fourth mission,
  ended at 396, six px below the screen. The row height was clamped to a 58 px
  floor whatever the room under the title.
- The debrief on a 844x390 phone: BACK and CONTINUE started at 344 and ended at
  392, two px below the screen.

## What changed

`tests/run_cf_screen_fit_tests.gd` draws each screen headless, reads the tap
boxes the UI registers, and counts the ones that end below the screen, past the
right edge or above the top. Screens covered, at 844x390 and at 1280x720: main
menu, missions, custom map, force picker, the four settings tabs, the battle, the
battle with the support panel open, the tactical map, the pause sheet and the
debrief.

Two fits:

- Mission rows size to the room under the title (`34` to `86` px, gap `4` when
  the room is short). A row under 58 px drops its description line and keeps its
  name, its map line and its OPEN or DONE chip.
- The debrief buttons start under the panel but never past
  `screen height - button height - 6`.

## Numbers, before and after, at 844x390

| Screen | Tap boxes off screen, before | After |
| --- | --- | --- |
| missions | 1 (`valley_ambush`, 6 px) | 0 |
| debrief | 2 (BACK, CONTINUE, 2 px) | 0 |
| every other screen | 0 | 0 |

At 1280x720 every screen was 0 before and is 0 after.

## Gate on the head

- `run_cf_screen_fit_tests.gd` 57 checks, 0 failures
- `run_cf_ring_anchor_tests.gd` 15 checks, 0 failures
- `run_cf_settings_tabs_tests.gd` 61 checks, 0 failures
- `run_tests.gd` 1501 checks, 0 failures
- `run_cf_battle_pin_tests.gd` 12 checks, 0 failures, same three fingerprints
  1438840883, 51919902, 287192861 and contact 28.80 s

## Still open

The suite covers the screens a player moves through from the menu. It does not
draw the civilian detail panel, the field guide or the civilian fail sheet, which
are worth adding when someone owns those sheets next.
