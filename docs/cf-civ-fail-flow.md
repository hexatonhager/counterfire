# Civilian fail end panel (cf-civ-fail-flow)

Branch `freebuff/cf-civ-fail-flow`. Base: **2e653d8** (`freebuff/cf-next`).

## What changed for the player

A mission that fails because too many civilians died now ends on the fail
panel, not on the after-action report. The panel is the fail plate art from
`art/cfcivfailbanner` (artist branch bddd7a0), and it shows:

- the title `MISSION FAILED`, baked into the plate art
- the lost count and the limit: `TOO MANY CIVILIANS DIED  ·  3 LOST, LIMIT 2`
- the reason under the plate: `THE MISSION LIMIT FOR CIVILIANS WAS PASSED.
  CIVILIANS ARE NOT A TARGET.`
- one way out: `ENTER OR ESC RETURNS TO THE MAIN MENU`

The fail says so once. One banner carries the reason with the count and the
limit, and no second frame adds another. The panel holds over the map until
the player presses Enter, Space or Escape, or taps the screen.

There is no after-action report for this fail: no stars, no stats, no reward.
The report screen stays for every other ending.

## The art

The four plate sheets from bddd7a0 are on this branch, at 1280 with font 1.0
and at 1080 with font 1.3, each with the mark at 48 and at 32, plus the
civilian lost marks. The previews and the generator stay on the art branch:
`art/` holds runtime sheets only.

`CFArtHooks.draw_fail_plate` loads the sheet by name and repaints the one baked
reason row, so the live count and limit land where the sample numbers sat.
When the sheet is missing the drawn stand-in draws the same plate.

Two old checks in `run_cf_art_hooks_tests` used to write a stand-in PNG over the
plate name and then delete it. That deleted the real art once the art was on the
branch, so the suite now asks for a missing name instead and never touches the
shipped files.

## Files

    data/civ_fail.gd                     new: reason, count line, banner line, hint
    main.gd                              fail banner once, _finish_civ_fail, keys and taps
    ui/game_ui.gd                        _draw_civ_fail: plate, reason, hint
    art/cfcivfailbanner/                 the four plate sheets and the lost marks
    tests/run_cf_civ_fail_tests.gd       new: 32 checks
    tests/run_cf_art_hooks_tests.gd      probe no longer writes or deletes plate art
    docs/cf-civ-fail-flow.md             this file

## Tests

```
godot --headless --path . --import
godot --headless --path . -s res://tests/run_cf_civ_fail_tests.gd
```

- `run_cf_civ_fail_tests` 32 checks, 32 pass.
- `run_cf_art_hooks_tests` 124 checks, 123 pass, 1 fail: `no chip mark art: the
  drawn mark runs`, because the chip mark art now ships. That failure came in
  with the artist chip branches and is not from this branch.
- `run_cf_civ_hud_tests` 92/0, `run_cf_civ_detail_tests` 82/0,
  `run_cf_civ_detail_keys_tests` 28/0, `run_cf_civilians_tests` 28/0.
- `run_tests` 1454 checks, 1453 pass, 1 fail: `art/ holds runtime sheets only`
  sees `res://art/cfcivilhud/previews`. That failure came in with the artist
  chip branches and is not from this branch.
