# Special squads (Counterfire)

Two squad kinds that differ by rules. No new art is needed. Both are picked in the
normal pre-match force screen, for one squad slot, in skirmish and custom games
(including 32 vs 32). Duel keeps its leader-only list.

Both kinds count against the 32-man squad cap per side.

## Special forces

* Squad size: 4 men. Leader, assault operator, marksman, breacher.
* Move speed: 1.35 times a normal squad.
* Accuracy: 1.45 times the normal aim quality.
* Hidden: an enemy cannot spot a special forces man past 90 m until he fires.
  A shot keeps him visible for 2.5 s. Inside 90 m he is spotted normally.
* Weapons: US uses MP5 and M14. Insurgents use AK and SKS. Both carry smoke.

## Suicide bomber

* Squad size: 1 man.
* Move speed: 0.55 times a normal squad.
* No weapon: he never shoots, throws or aims.
* Target: the nearest enemy squad centre. If no enemy squad is alive, the
  nearest standing building.
* Contact: he detonates within 16 m of an enemy soldier, his target, or a
  building.
* Blast: 95 m radius, 140 base damage. It hurts both sides and damages buildings.
* Focused fire: he has 100 health and can be killed before contact. A dead
  bomber does not detonate.

## Counts

* Full rifle set, 32 vs 32: 32 men per side.
* One special forces squad: 28 men per side.
* One bomber squad: 25 men per side.
* Every combination of the four squad slots stays at or under 32.

## Where the code lives

* `data/special_squads.gd` — `CFSpecialSquads`: sizes, rules, roster change,
  loadout screen entries and cap counting.
* `data/loadouts.gd` — adds both kinds to the squad slot lists and applies the
  roster change.
* `sim/soldier.gd` — special flags, move and accuracy factors, bomber state.
* `sim/sim_world.gd` — spawning flags, move and accuracy hooks, the hidden spot
  rule, bomber walk, contact and blast.
* `tests/run_cf_special_squads_tests.gd` — 40 checks.
