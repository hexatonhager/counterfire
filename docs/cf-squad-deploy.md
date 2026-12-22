# Special squads in the deploy phase (cf-squad-deploy)

Branch `freebuff/cf-squad-deploy`.

Base: **b064e2b** (cf-civilians), because neither cf-special-squads 52c2f48 nor
b064e2b is on Counterfire main 70e240a. The cf-special-squads branch 52c2f48 is
merged on top, so the squad rules are on this branch too. One conflict in
`sim/sim_world.gd` (the per tick update list) was resolved by keeping both
`_update_civilians` and `_update_bombers`.

## Buy them in the force picker

Both squads are entries in the squad slot option list, for both sides, in
skirmish and grand battles:

- `SPECIAL FORCES`: 4 men, faster on foot, higher accuracy, hidden until they
  fire or close in.
- `SUICIDE BOMBER`: 1 man, slow, never shoots, walks to the nearest enemy squad,
  enemy vehicle or building, and detonates on contact.

The picker shows the name, the men count and what the unit does in plain words.
A duel still has its four leader options only, since a 4-man squad cannot fit a
1 vs 1 slot.

## Place them on the field

The chosen option changes the squad roster before the battle is built, so the
men spawn where the squad slot spawns, in the same place a rifle squad would.
Special forces take the whole 4-man slot. The bomber takes the slot as one man.
Both count against the 32-man cap: four special forces slots are 16 men, three
special forces plus one bomber are 13.

## New rules on this branch

1. **Special forces hit buildings harder.** Every small arms hit they land on a
   wall, window or core does `SPECIAL_BUILDING_DAMAGE_FACTOR` = 1.8 times the
   damage of the same round from a line soldier. The factor is passed through
   `CFBuilding.apply_small_arms_hit(hit_pos, weapon_id, {"damage_factor": f})`,
   so it moves both the part hit points and the building integrity.
2. **The bomber targets armour and goes off against a hull.** Before this
   branch he only looked for enemy squads and buildings, so a tank beside him
   was never a target and never took the blast. Now an enemy vehicle is a target
   in `_bomber_target` and a hull is contact in `_bomber_in_contact` (reach plus
   half the hull radius). The blast then hits the top armour through the
   existing `_support_blast` path, the same one shells and mortars use. He is
   spent after it: `bomber_armed` goes false and the blast kills him.

## Numbers that change the fight

Measured by the suite through the real damage calls, not by hand:

| fight | before | after |
| --- | --- | --- |
| one building (AL-SALAM BAKERY), one M4A1 at 2.86 shots/s | 739 hits, 258.6 s to RUINED | 410 hits, 143.5 s to RUINED (x1.8) |
| one tank (M1A2 Warhorse), small arms | 50 rifle rounds, 0 damage; no bullet beats the armour on any side | one bomber charge: 1.1 s walk from 60 px, 120 hp off, tank destroyed |

The building figure is hits on the walls until the state reaches RUINED, then
divided by the weapon's burst rate, so it is the time one man firing every shot
into the same wall needs. A full squad divides it by the number of men.

## Files

    data/special_squads.gd             SPECIAL_BUILDING_DAMAGE_FACTOR, building_damage_factor
    sim/building.gd                    apply_small_arms_hit takes {"damage_factor": f}
    sim/sim_world.gd                   shooter factor on wall hits; bomber targets and
                                       touches vehicles
    tests/run_cf_squad_deploy_tests.gd 39 checks

## Tests

```
godot --headless --path . --import
godot --headless --path . -s res://tests/run_cf_squad_deploy_tests.gd
```

39 checks, 39 pass: both squads offered for both sides with plain words, the
special forces squad placed as 4 men with the move factor, the bomber placed as
one armed man on either side, the men count and cap, the per bullet building
factor on the wall and on the structure, the hit count and time to ruin before
and after, 50 rifle rounds leaving the tank untouched, and one charge taking the
tank out and leaving the bomber spent.

Also green on this branch: `run_cf_special_squads_tests` 40/0,
`run_cf_civilians_tests` 28/0, `run_tests` 1454/0.

## Note for the room

No balance number that Jameson set has changed: the bomber blast still does 140
at 95 radius, the special forces factors are the ones from 52c2f48. The only new
numbers are the 1.8 building factor and the bomber's vehicle target, and the
before and after table above shows what they do.
