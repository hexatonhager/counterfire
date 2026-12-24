# Every mission plays 600 ticks and saves

Branch freebuff/cf-mission-smoke, off cf-next 3a81c9f. One new test file and this
note. No game code, no bump.

## Why

The beta is four missions, and nothing ran all four through main's real start
path for a long battle. A mission that builds a broken world, or a save that
loses half the battle, would show up only on a phone.

## What the suite does

tests/run_cf_mission_smoke_tests.gd, 73 checks.

For each mission in CFMissions.all(): start it with main._start_mission(), then
600 ticks with the AI on, then write a save and read it into a fresh world.

Per mission it checks:

- the battle screen opens and the world builds
- the world carries its own mission id, not the last one
- there is at least one objective
- both sides field men
- the tick moves, and the battle keeps men on the field after the run
- no side gains men
- the save keeps the tick, the objectives, every man of both sides, the mission
  id, the mission result and the battle size

## What it shows on 3a81c9f

All four missions run their 600 ticks and none finishes inside them, which is
expected: 600 ticks is 10 seconds of battle.

| mission | ticks | complete after the run |
| --- | --- | --- |
| first_contact | 600 | no |
| hold_the_line | 600 | no |
| valley_push | 600 | no |
| valley_ambush | 600 | no |

Save and load round trip clean on all four.

## Gate

- mission smoke 73/0
- main suite 1501/0
