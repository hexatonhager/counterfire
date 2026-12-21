# Counterfire loadout memory

Branch `freebuff/cf-loadout-memory`, off `freebuff/cf-attach-unlock` 03a437a.

## What it does

The mission plan screen now opens on the attachment set the player last took
into that mission type. Change a part, start the mission, and the next visit to
that mission's plan shows the same set.

A mission type is the mission id: `first_contact`, `hold_the_line`,
`valley_push`, `valley_ambush`. A custom game has no mission id and uses the key
`custom`. Two mission types keep two separate sets.

## Files

- `data/loadout_memory.gd`, class `CFLoadoutMemory`:
  - `key_for(mission_id)` gives the storage key. An empty id is `custom`.
  - `has_saved(settings, mission_id)` says whether that mission type has a set.
  - `recall(settings, mission_id)` is what the plan screen opens on. Nothing
    saved gives the plain defaults.
  - `remember(settings, mission_id, choice)` sanitizes the set, stores it and
    writes the settings file.
  - `forget(settings, mission_id)` drops one set and writes the file.
- `data/game_settings.gd`: new `plan_memory` dictionary, keyed by mission id.
  It is saved in the settings file under `[plan_memory] by_mission`, so a pick
  survives an app restart. `reset_loadouts()` clears it with the force loadouts.
  `save_to()` also gained a `save_path` field so a test can write a temporary
  file; the game writes the normal `user://counterfire_settings.cfg`.
- `main.gd`:
  - `mission_select` fills `plan_attachments` from `recall()`, so the brief's
    part strip also shows the remembered set.
  - `plan_open` fills `plan_attachments` from `recall()` for the selected
    mission.
  - `_start_mission()` calls `remember()` with the mission id it starts, so the
    set is stored at the moment the player commits to it.
  - The player still changes a part with `plan_step` exactly as before, and
    `plan_reset` still puts the screen back on the defaults for this visit.

## Fallbacks

- A mission type with nothing saved opens on the defaults.
- A saved id this build does not know, a part that is not in its slot, or a
  locked part, falls back to the slot default. The sanitize step from
  `CFAttachmentUnlocks` does this, so a set saved by an older build with a part
  that was since removed loads clean instead of breaking the screen.
- A stored value of the wrong shape (not a dictionary) is ignored and the
  mission type opens on the defaults.
- A locked part is never stored, even if a save file names one.

## What does not change

- No weapon stat, hit chance, damage or ammo value moves. The memory only
  records which parts the player carries, the same way the plan picker already
  did.
- Locked parts and the unlock rules from `freebuff/cf-attach-unlock` work as
  before. The dev switch still opens every part.

## Tests

`tests/run_cf_loadout_memory_tests.gd`, 43 checks, 0 failures.
Run: `godot --headless --path . -s tests/run_cf_loadout_memory_tests.gd`

Covers: first open with nothing saved, save and reopen, a save from an older
build with an unknown attachment id, two mission types kept apart, a locked
part never stored, the reset clearing the memory, the plan screen opening on
the saved set, the start saving the pick, and no weapon data reading the
memory.

Other suites on this head: planpicker 59/0, attach unlock 81/0, full 1452/0.
