# Civilian count in the mission HUD (cf-civ-hud-count)

Branch `freebuff/cf-squad-deploy` is the other job. This one is
`freebuff/cf-civ-hud-count`.

Base: **b064e2b** (the cf-civilians branch), because neither `cf-special-squads`
52c2f48 nor `cf-civilians` b064e2b is on Counterfire main 70e240a. The art sets
`art/cfcivilmarker` (68adeb7) and `art/cfcivilhud` (e5e8f6f) are also not on this
branch, so the chip loads them by name and draws a stand-in mark when neither is
there.

## What the player sees

A chip in the top bar of the mission HUD, right of the objective line and 12 px
left of the MAP button. It shows the mark at 32 and one string, `CIVILIANS 6`,
where 6 is the live count from the sim (`civilian_total` minus
`civilian_dead`). It only appears in a battle that has civilians.

| state | when | mark | text | text colour | edge |
| --- | --- | --- | --- | --- | --- |
| live | some civilians alive, no death in the last 4 s | civilian_32 | `CIVILIANS n` | `#e2dccb` | quiet border |
| lost | a civilian died less than 4 s ago | civilian_lost_32 | `CIVILIANS n` | `#c96a5c` | full red |
| zero | no civilians left alive | civilian_32 | `CIVILIANS 0` | `#948f7e` | quiet border |
| off | the battle has no civilians | none drawn | none drawn | none | none |

The lost state runs on its own 4 s timer inside the chip, so the count has to
fall for it to start, and a second death restarts the 4 s. At zero the hold is
dropped and the chip stays in place, muted, so the player sees the rule reached.
A new battle (the count rising back to the mission total, or the dead count
falling) resets the chip.

Size and placement are the numbers in `docs/art-cf-civil-hud.md`: 119x40 at
font scale 1.0, 146x42 at 1.3, right edge 12 px left of MAP, centred in the 50 px
bar (86 px on a phone-wide screen). The chip is as wide as the count needs: each
digit past the first adds 7 px at 1.0 and 9 px at 1.3.

## The mission fail

The sim already ruled this on b064e2b: civilians past `civilian_limit` fail the
mission, and `result_reason` is one plain line,
`Civilians lost: 3 dead, limit 2 - mission failed`. Two things are new here:

- a civilian death now shows a banner: `CIVILIAN KILLED  ·  1 OF 2 ALLOWED`
  under or at the limit, and the sim's fail reason in capitals past it.
- the top bar no longer appends `CIVILIANS x/y` to the objective text; the chip
  carries it. The unused `_draw_hud_legacy` still keeps the old line.

## Files

    data/civ_hud.gd                    CFCivHud: states, hold, size, art by name
    ui/game_ui.gd                      civ_hud member, per frame sync, _draw_civ_chip
    main.gd                            civilian_killed banner in plain words
    tests/run_cf_civ_hud_tests.gd      89 checks

## Tests

```
godot --headless --path . --import
godot --headless --path . -s res://tests/run_cf_civ_hud_tests.gd
```

89 checks, 89 pass. One per chip state, the 4 s hold (3.9 s to 4.05 s measured,
and a second death restarting it), the zero and off states, the count read from
the sim as civilians die, a loss past the limit failing the mission with the
plain reason, a loss at the limit and one under the limit not failing it, the
chip geometry at 1280, 1080 and phone-wide, the art lookup by name with the
drawn fallback, and the HUD and main.gd wiring.

Also green on this branch: `run_cf_civilians_tests` 28/0, `run_tests` 1452/0.

## Note for the room

The chip stills in e5e8f6f have the count baked into the image, so the HUD draws
the plate and the count itself and takes only the mark from art. When 68adeb7 or
e5e8f6f is merged, the chip picks the mark up with no code change.
