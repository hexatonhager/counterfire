# cf-squad-card-readout: the picker card shows the squad before a pick

Branch `freebuff/cf-squad-card-readout`, based on cf-next d077135.

## What Jameson asked for

Unit selection before custom matches and an in-game picker above the tactical
map, like Firefight. The picker already exists. This job makes the squad card
show what a Firefight player expects before he picks.

## What the card shows

One line under the unit description, read from the roster that option builds:

```
6 MEN · LEADER · LMG · MARKSMAN · MEDIC
```

- **men**, the head count of that squad for this battle size.
- **roles**, in a fixed order: LEADER, LMG, MARKSMAN, GRENADE, RPG, MEDIC,
  ENGINEER, BOMBER. Each role shows once. A plain rifleman is not listed.
- **launcher**, the short name from the weapon table when the squad carries one
  (`RPG-7`, `JAVELIN`, `RECOILLESS`).
- **armour class**, only where the unit has one. The armour slot card reads the
  vehicle fleet and shows `ARMOUR · COMPOSITE · MRAP · STEEL`. An infantry card
  never claims armour it does not have.

## Where it draws

`ui/game_ui.gd`, in the forced-picker detail panel, between the unit
description and the `UNITS:` line, in the amber card type. No new screen, no new
button, no rule change.

## Where the numbers come from

`data/squad_card.gd` (new, class `CFSquadCard`). It reads only tables that
already exist:

- `CFFactions` rosters, for the base squad,
- `CFLoadouts.apply_squad_option`, for the option the player picks,
- `CFWeapons`, for the launcher short name and the role of each weapon,
- `CFVehicles`, for the armour classes,
- `CFSpecialSquads`, through the loadout option call, for the special squads.

`CFSquadCard.base_roster` mirrors `SimWorld._squad_roster`. The suite compares
the two at 6 and 8 men for both sides, so the card cannot drift from the game.

No new gun, no new squad, no change to a player rule.

## Tests

- New suite `tests/run_cf_squad_card_readout_tests.gd`: 166 checks, 0 failures.
  One test per squad type on both sides (rifle, assault, heavy, recon,
  anti-armour, special forces, suicide bomber), the four duel leaders, the
  armour slot, and the card text shape. Each test checks the card men count,
  roles, launcher and text against the roster the option builds.
- Main suite: 1455 passed, 0 failed. One new check says the picker card draws
  the readout.

## The deploy line is read from the roster

`CFLoadouts.squad_roles_text(side, option, men)` builds the `roles` line of
every squad option from the roster the game deploys, not by hand. It counts
the men, names each one by the job he does and the gun he carries, and folds
repeats into `x2` or `x3`.

Why: the base roster puts the specialist (marksman, RPG gunner, sapper) in
slot 7. A 6-man squad has slots 1 to 6, so it carries no specialist. The old
hand-written lines still claimed a Marksman M14 on the US side and an RPG
gunner on the insurgent side. Now the line drops both, and puts them back on
a squad that has 8 men.

Read with `CFSquadCard.role_of`, so the picker line and the squad card above
never disagree.

## Tests

- New suite `tests/run_cf_roster_text_tests.gd`: every squad option of both
  sides at 6 and 8 men. Each check reads the real roster and asks the line to
  match it: head count, marksman only when one deploys, launcher only when one
  deploys. It also pins the two cases buffy-3 named.
