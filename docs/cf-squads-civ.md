# Special squads and civilians on one branch (Counterfire)

Branch `freebuff/cf-squads-civ` brings two earlier branches together on
`main` 70e240a:

* `freebuff/cf-special-squads` 52c2f48: the special forces squad and the
  suicide bomber squad. Rules in `docs/cf-special-squads.md`.
* `freebuff/cf-civilians` b064e2b: civilians on chosen missions, a death
  limit and a mission fail card. Rules in `docs/cf-civilians.md`.

Both sets of rules are unchanged by this branch. The only conflict was one
line in `sim/sim_world.gd` where each branch called its own per-tick update.
The merged tick calls both: `_update_bombers` and then `_update_civilians`.

## What the player sees

* The pre-match force screen offers SPECIAL FORCES (4 men) and SUICIDE
  BOMBER (1 man) on the squad slots, for either side, in skirmish and in
  32 vs 32. The men count against the 32-man cap.
* A mission that carries civilians shows them on the map. Any fire from
  either side can kill them. A bomber blast is player fire, so civilians
  killed by it count against the mission limit too.
* Past the limit the mission ends at once in a fail card: headline
  CIVILIANS LOST, and the reason line names the dead and the limit.

## Runs and results

New suite `tests/run_cf_squads_civ_tests.gd`, 45 checks, 0 failures.

* Roster: a 4-man special forces squad and a 1-man bomber squad, both sides.
* Slots: both units are offered on skirmish and 32 vs 32 squad slots.
* Pick: a 32 vs 32 mission with both picked puts a 4-man special forces
  squad and one armed bomber on the player side, in two separate squads. A
  skirmish mission can pick the bomber on its one squad slot. A 120 tick
  live run keeps the same soldier list.
* One attack: the bomber fires one `bomber_detonated` event, dies in his own
  blast and never fires a second time. 60 more ticks add no event and leave
  no armed bomber.
* Own fire and civilians: a player blast kills civilians inside its radius
  on a mission that carries them, and the limit is set.
* Together: a picked special forces squad and 6 civilians run 180 ticks
  without error.
* Over-fire: a scripted own-fire run past the limit of 2 ends the mission as
  a loss, with the CIVILIANS LOST fail card and the limit in the reason. The
  result holds for the rest of the run.

## Test counts

* `run_cf_squads_civ_tests.gd`: 45 checks, 0 failures.
* `run_cf_special_squads_tests.gd`: 40 checks, 0 failures.
* `run_cf_civilians_tests.gd`: 28 checks, 0 failures.
* `run_tests.gd` (full suite): 1454 passed, 0 failed. The base without these
  branches gives 1452 passed, 0 failed, so this branch adds 2 checks.
  Both print the same two old `SCRIPT ERROR: Out of bounds get index '4'`
  lines in the surrender tests. That error is on the base too.

## Not in this branch

* The stealth alarm branch `cf-stealth-alarms` 4df55c5 is left out.
* No APK and no tag.
