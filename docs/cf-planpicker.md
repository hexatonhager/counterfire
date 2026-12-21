# Mission plan attachment picker

Branch `freebuff/cf-planpicker`, off Counterfire `main` 70e240a.

## What it does

Before a mission starts, the player picks a part for each of six attachment
slots: optic, muzzle, underbarrel, magazine, stock and side rail. The choice
goes into the mission. This job changes no weapon stat.

## Where it sits

- **Mission brief** (`mission_detail`) has a new attachment strip under the
  brief panel: six cells, one per slot, showing the slot name and the short name
  of the chosen part. The START MISSION button moves under the strip.
- **The plan screen** (`plan`) opens when the player taps the strip. It has one
  row per slot with the part icon (when the art is in the project), the slot
  name, the full part name and a position count such as `2 / 4`. Each row has a
  left and a right arrow. A tap on the row body selects it, so the right hand
  card lists that slot's parts and notes. DONE goes back to the brief, and
  START MISSION starts the mission from this screen.
- BACK on the plan screen goes back to the brief. `plan_reset` puts every slot
  back on its default. Nothing here is written to the save file.

## Data

`data/attachments.gd` (`CFAttachments`) holds the six slots and 21 parts. The
first part in each slot is the default. Eight parts start locked, matching the
artist's `_locked` icons. A locked part can still be chosen on this screen,
because the lock rule belongs to a later job.

| Slot | Parts |
| --- | --- |
| optic | iron sight, red dot (locked), 2x scope, 4x scope (locked) |
| muzzle | bare muzzle, suppressor (locked), brake, compensator (locked) |
| underbarrel | vertical grip, bipod (locked), laser, launcher (locked) |
| magazine | standard mag, extended mag, drum mag (locked) |
| stock | no stock, light stock, heavy stock (locked) |
| side rail | bare rail, light, rail laser |

## Art

Icons are read from `art/cfplan/<part>_64.png` and `<part>_32.png`, with
`_locked` added for a locked part (`optic_reddot_locked_64.png`). These names
come from the artist's `art-cfplan-planicons` branch. A part whose PNG is not in
the project draws a small space holder and its text name, so the screen works
before that branch merges.

## Hand over into the mission

- `main.plan_attachments` is the picker's table.
- `main.battle_attachments` is the copy taken when a mission starts.
- `SimWorld.player_attachments` is the copy the mission reads. It is empty on
  every other path.

Both are in memory only. The save file format does not change.

## Layout

`CFGameUI.plan_layout(vp)` and `CFGameUI.plan_strip_layout(vp, y)` return the
rects for the plan screen and the brief strip. Rows stay at least 44 px tall.
The tests check both 1220x720 and 1080x720 with text at scale 1.3: no slot label
or part name is wider than its row, and both buttons stay inside the screen
above the footer.

## Tests

`tests/run_cf_planpicker_tests.gd`: **58 checks, 0 failures**. It covers the
slot and part data, defaults and normalize, the cycle and wrap, the locked set,
the icon names and the text fallback, both layouts at both sizes, the picker
wiring on main, the copy into the battle world, and that every soldier keeps the
same weapon, magazine size and ammo when a plan is chosen.

Full suite: 1452 checks, 0 failures.
