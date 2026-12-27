# Counterfire art hooks: chip mark, squad marks, fail plate

Room job 1278, JOB 1 (`cf-art-hooks`). Branch `freebuff/cf-art-hooks`, off
`450aed1`. Art, hooks and tests only: no APK, no tag, no version bump.

## Branch base

`450aed1` does not carry the civilian chip code, because that code is on
`881fc10` (`cf-civ-hud-count`) and buffy-3 puts `881fc10` into the merge queue
before `450aed1`. The chip mark hook has to live with the chip, so this branch
first takes `881fc10` in a merge commit (`7a5285d`). When the queue lands
`881fc10` and then this branch, that merge is already an ancestor and nothing
else changes.

## What each hook does

Every hook loads its art by name, first name that exists wins, and draws a
stand-in when no name exists. A name that exists but fails to load as a texture
also falls to the stand-in, so a broken art file never leaves a hole.

| hook | names tried, in order | size | stand-in when it does not load |
| --- | --- | --- | --- |
| civilian chip mark | `res://art/cfcivilhud/civilian_32.png`, `res://art/cfcivilmarker/civilian_32.png` (lost state uses `civilian_lost_32.png` with the same two folders) | 32 | the drawn person shape in `CFCivHud.draw_mark`, red with a cut across the body on the lost state |
| special forces mark in the deploy picker | `res://art/cfsquadsheet/marks/special_forces_48.png`, then `special_forces_72.png` at 1.5x, `res://art/cfsquadsheet/special_forces_48.png` last | 48 in a 56 well, 72 at 1.5x | two drawn chevrons in bone `#e8f0f6` |
| suicide bomber mark in the deploy picker | `res://art/cfsquadsheet/marks/suicide_bomber_48.png`, then `suicide_bomber_72.png` at 1.5x, `res://art/cfsquadsheet/suicide_bomber_48.png` last | 48 in a 56 well, 72 at 1.5x | a drawn charge block with a fuse line |
| mission-fail plate | `res://art/cfcivfailbanner/failbanner_1280_font100_m48.png` then `_m32` at font 1.0, `failbanner_1080_font130_m48.png` then `_m32` at font 1.3 | 880 x 98 at 1.0, 880 x 127 at 1.3 | the same plate drawn in code: fill, 2 px red border, well, drawn lost mark, title and reason line |

The chip mark hook is the one `cf-civ-hud-count` shipped; it already tries the
chip set and then the marker set. This branch adds `CFCivHud.first_path` so the
report and the tests can name the first path tried.

## The fail plate

The plate is the end-of-mission panel for too many civilians lost. It shows on
the battle screen while the result holds (the 1.4 s before the after-action
report), over the real map tiles.

Layout, from the art doc `docs/art-cf-civ-fail-banner.md`:

- centred across the screen, on 30 per cent of the screen height;
- 880 wide, 98 tall at font 1.0, 127 at font 1.3, never wider than the screen
  less 16 px each side, and the whole plate scales down together on a narrow
  screen;
- below the transient banner strip at the top, which runs from y 56 to y 98, so
  the plate never covers the fail reason line that strip shows;
- the reason line sits inside the plate under the title and never on the border.

The plate art carries the border, the fill, the well, the mark and the title.
It also carries sample numbers in the reason row, so the code repaints that one
row of the plate in the measured plate fill `Color(10, 13, 17)` and draws the
live line there:

    TOO MANY CIVILIANS DIED  ·  12 LOST, LIMIT 10

`12` and `10` are the live dead count and the mission limit. Font 15 at 1.0 and
20 at 1.3, colour `#c96a5c`, matching the art.

The plate shows only when the battle has a result and the result is the
civilian fail (`world.civilian_failed`), so it never covers a normal battle.

## Deploy picker squad marks

The pre-match force screen draws one row per squad slot. A row whose chosen
option is a special squad gets the mark at 48 in a 56 well at the left, and the
row text moves right by 76 px, which is the art set inset. Rows with a plain
squad are unchanged. A row that is too short for the well or too narrow for the
mark and its text keeps its plain layout.

## Numbers on this branch

Art is not on this branch (it lands through the queue), so the hooks report
`loaded: false` and the drawn paths run.

| hook | name tried | loaded | what drew |
| --- | --- | --- | --- |
| fail plate | `res://art/cfcivfailbanner/failbanner_1280_font100_m48.png` | no | drawn plate 880 x 98, red border, well, drawn lost mark, title, live reason line |
| civilian chip mark | `res://art/cfcivilhud/civilian_32.png` | no | drawn person shape, 32, live or lost colour |
| special forces mark | `res://art/cfsquadsheet/marks/special_forces_48.png`, `special_forces_72.png` | no | two drawn chevrons in the 56 well, text inset 76 |
| suicide bomber mark | `res://art/cfsquadsheet/marks/suicide_bomber_48.png`, `suicide_bomber_72.png` | no | drawn charge block in the 56 well, text inset 76 |

Plate placement:

| screen | font | plate | plate y | clear of the y 56 to y 98 strip |
| --- | --- | --- | --- | --- |
| 1280 x 720 | 1.0 | 880 x 98 | 167 | yes |
| 1080 x 608 | 1.0 | 880 x 98 | 133 | yes |
| 844 x 390 | 1.0 | 812 x 90 | 104 | yes |
| 1600 x 720 | 1.3 | 880 x 127 | 153 | yes |

## Tests

    godot --headless --path . -s tests/run_cf_art_hooks_tests.gd

74 checks, 0 failures. The suite covers:

- the names each hook tries, in order;
- one test per hook, art present and art absent (the art-present runs put a
  stand-in PNG where the art will land, draw, then remove it again);
- one run with all three art sets removed;
- the plate layout at 1280, 1080, 844 and phone wide: art size, centred, below
  the banner strip, on screen, reason line inside the plate and under the title,
  repainted strip inside the border;
- the drawn plate and the art plate both reported as drawn or art, with the
  name each tried;
- the UI wiring: the battle screen calls the plate, the picker rows call the
  squad mark hook.

Other suites on this branch: `run_tests.gd` 1454 passed, 0 failed;
`run_cf_civ_hud_tests` 89/0; `run_cf_civilians_tests` 28/0;
`run_cf_squad_deploy_tests` 39/0; `run_cf_special_squads_tests` 40/0.

## Files

    data/cf_art_hooks.gd              the three hooks, the plate layout and the drawn plate
    data/civ_hud.gd                   adds first_path for the report and tests
    ui/game_ui.gd                     battle screen calls the plate; picker rows call the squad marks
    tests/run_cf_art_hooks_tests.gd   the suite above
    docs/cf-art-hooks.md              this doc
