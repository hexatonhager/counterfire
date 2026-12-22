# The win-side civilian plate hook

Order: room msg 1302, JOB 4 (cf-civ-safe-banner-hook). Branch
`freebuff/cf-civ-safe-banner-hook`, base `8cc7250` (the fail plate and its art
hooks, off 450aed1 with 881fc10 merged).

## What it does

When a mission ends and the mission has civilians and none were lost, the battle
screen draws the win-side plate from the art set `art/cfcivsafebanner`. When that
art is not on the branch the same plate is drawn in code with the same geometry
and the quiet colours. A mission with no civilians draws nothing.

The plate is the partner of the fail plate: same size, same place, same repaint
row. Only the colours and the words change.

## Rules

| case | plate |
| --- | --- |
| mission has no civilians | hidden |
| civilians kept, none lost | shown, all-kept set, title `NO CIVILIANS LOST` |
| civilians lost but under the limit | hidden by the end screen (rule: none lost) |
| civilian limit passed | the fail plate draws instead, never this one |

The end screen also needs a finished mission: it waits for `world.result`.

## Same geometry as the fail plate

The plate is 880x98 at font 1.0 and 880x127 at font 1.3, centred on 30 per cent
of the height, never under the banner strip (y 98) and never off the bottom
edge. The repaint row is the fail plate's measured row, so the live line lands
in the baked band:

| canvas | font | plate | line px | repaint row (plate pixels) |
| --- | --- | --- | --- | --- |
| 1280x720 | 1.0 | 880x98 | 15 | 362, 63, 224 x 11 |
| 1558x720 phone wide | 1.3 | 880x127 | 20 | 329, 82, 297 x 16 |

The code repaints that strip in the safe plate fill `0.05, 0.062, 0.08, 0.965`
before it draws the live line, so no sample number from the art shows through
and no patch shows on the plate.

## Art names, first name wins

| font | state | names tried |
| --- | --- | --- |
| 1.0 | all kept | `safebanner_1280_font100.png`, `_allkept_m48.png`, `_allkept_m32.png` |
| 1.0 | some kept | `safebanner_1280_font100_somekept_m48.png`, `_somekept_m32.png` |
| 1.3 | all kept | `safebanner_1080_font130.png`, `_allkept_m48.png`, `_allkept_m32.png` |
| 1.3 | some kept | `safebanner_1080_font130_somekept_m48.png`, `_somekept_m32.png` |

All under `res://art/cfcivsafebanner/`. The title is baked in the art, so the
all-kept and some-kept files are separate.

## Colours

| element | colour |
| --- | --- |
| plate fill | `0.05, 0.062, 0.08, 0.965` |
| edge | `(150, 161, 115)` green-amber, 2 px |
| title | bone `#f2ebd6` |
| live line | `#8aa37a` |
| mark well | `(14, 16, 12)` |

No red anywhere. The drawn fallback uses these same colours.

## The live line

`safe_line(total, dead)` gives `%d SAVED OF %d ALLOWED`: the saved count is the
civilians the mission started with minus the dead, and ALLOWED is the civilians
the mission started with, which is what the art's sample line reads. The fail
plate keeps its own line, `TOO MANY CIVILIANS DIED  ·  n LOST, LIMIT n`.

## Code

`data/cf_art_hooks.gd`:

- `SAFE_PLATE_ART`, `SAFE_FILL`, `SAFE_EDGE`, `SAFE_LINE`, `SAFE_WELL`,
  `SAFE_TITLE_ALL`, `SAFE_TITLE_SOME`
- `safe_plate_paths(scale, all_kept)`, `safe_state(total, dead)`,
  `safe_visible(total, dead)`, `safe_line(total, dead)`
- `draw_safe_plate(ci, vp, total, dead)` returns `{name, loaded, drew, plate,
  reason, state, line}`, `drew` is `art`, `drawn` or `none`
- `draw_fail_plate` and `draw_safe_plate` share `_draw_plate`, so both plates
  use one geometry and one repaint row
- `hook_report()` lists both plates, so the report has five rows

`ui/game_ui.gd`: `_draw_civ_safe_plate(w, h)` runs after the fail plate on the
battle screen. It waits for a finished mission, skips a failed mission, and
asks `CFArtHooks.safe_visible` before it draws.

## Tests

`tests/run_cf_art_hooks_tests.gd`: 126 checks, 0 failures.

- names: the four sets and their first file
- rules: hidden with no civilians, hidden when one civilian is lost, all-kept and
  some-kept states, live line for 10/0, 10/3 and 6/0
- drawn path: no art on the branch, plate at the fail plate rect, line inside,
  1.3 plate 880x127, repaint row under the banner strip
- art path: a stand-in PNG written at the first name, draws from art, reports the
  name and the loaded flag, then removed again
- no-civilians mission: the hook returns `drew: none` and no rect
- wiring: the battle screen calls the hook and hides it with `safe_visible`

Main suite on this branch: 1454 passed, 0 failed. No APK.
