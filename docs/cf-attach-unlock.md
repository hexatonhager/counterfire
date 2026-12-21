# Attachment unlock rules

Branch `freebuff/cf-attach-unlock`, off `freebuff/cf-planpicker` f97f7b3.

## What it does

Eight attachment parts start locked. Each one opens when the player finishes a
named mission. A locked part keeps a padlock mark, a short line saying why it is
locked and what opens it, and it can never be picked or carried into a battle.
Settings has a dev switch that opens every part for testing.

## Rules

| Part | Opens on |
| --- | --- |
| Red dot | mission 1, FIRST CONTACT |
| Heavy stock | mission 1, FIRST CONTACT |
| Suppressor | mission 2, HOLD THE LINE |
| Compensator | mission 2, HOLD THE LINE |
| Bipod | mission 3, TWIN VALLEY PUSH |
| Drum mag | mission 3, TWIN VALLEY PUSH |
| 4x scope | mission 4, VALLEY AMBUSH |
| Underbarrel launcher | mission 4, VALLEY AMBUSH |

`data/attachment_unlocks.gd` (`CFAttachmentUnlocks`) holds the rules. A rule is
`{"mission": <mission id>}`. The reason line reads like this:

- `Locked: finish mission 1, FIRST CONTACT.`
- `Locked: finish mission 3, TWIN VALLEY PUSH.`

The mission number comes from the campaign list order, so a reordered list keeps
the line correct.

## Where it shows

- **Plan screen part list**: a locked part gets a padlock mark, a `· LOCKED`
  tag and its reason line in place of its note. The reason of the last refused
  pick sits at the top of that list.
- **Plan screen row and brief strip**: a padlock mark on any cell that shows a
  locked part.
- **Settings sheet**: new `DEV` section with `SHOW ALL PARTS UNLOCKED`, off by
  default. The sheet layout is `CFGameUI.settings_sheet_layout()`, which the
  tests use, so the extra row is checked to fit 720 and 1080 high screens.

## Picking

- The left and right arrows never land on a locked part. They skip it, move to
  the next open part in that direction and keep the skipped part's reason line.
- `main.plan_step` handles this in `_plan_step_part()`.
- `CFAttachmentUnlocks.sanitize()` is the last guard: on `plan_open`, on
  `plan_start` and on the world copy, a locked pick becomes the slot default, so
  a locked part can never reach a battle, even from an old screen state.

## Save

- `CFGameSettings.unlocked_parts` keeps the open parts, and
  `unlock_all_parts` keeps the dev switch. Both are written to
  `user://counterfire_settings.cfg` in `[attachments] unlocked` and
  `[dev] unlock_all_parts`.
- A mission win calls `mark_mission_done()` then `sync_unlocks()`, so the new
  parts are open at once and saved with the mission.
- `load_from()` also runs `sync_unlocks()`, so an older save that only kept
  finished missions still opens their parts.
- `RESET DEFAULTS` leaves unlock progress and the dev switch alone: they are
  progress and a test switch, not preferences.

## Tests

`tests/run_cf_attach_unlock_tests.gd`: 81 checks, 0 failures.

- every locked part has a rule and every mission opens at least one part;
- the reason lines name the right mission and number;
- each mission opens its parts and nothing else;
- save and reload keep the open parts, and an old save gains them on load;
- the dev switch opens every part, closes them again and survives a reload;
- a locked pick is refused and skipped, and the reason line is set and cleared;
- a locked part never reaches the battle;
- the part list carries the padlock flag, and the dev switch row fits the
  settings sheet at 1220x720, 1080x720 and 1920x1080.

Other suites on this branch: `run_cf_planpicker_tests` 59/0 (the two tests that
pick a locked part now turn the dev switch on first), full `run_tests` 1452/0.

## Not in this job

- No weapon stat changes. Parts still only record what the player carries.
- No rank rule. Every rule is a mission; the rule shape leaves room for another
  kind later.
