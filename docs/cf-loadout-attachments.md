# Scopes and gear on the picker

A squad can carry a scope and one barrel or gear item. Both are picked in the
pre-match force screen, before the mission starts, one squad at a time. They cost
no budget points.

## The set of each squad kind

| Squad kind | Scope slot | Barrel or gear slot |
| --- | --- | --- |
| Rifle squad, assault squad, anti-armor squad, RPG cell | off, iron, ACOG | off, sling, laser |
| Special forces | off, ACOG, thermal | off, suppressor, bipod |
| Heavy weapons squad | off, reflex sight | off, rail mount |
| Recon squad, recon cell | off, thermal | off |
| Suicide bomber team | none | off |

A duel leader and every armour slot carry no attachments.

Each set is fixed, so a squad never carries something its roster cannot use.
`off` is the default on every slot: a squad with nothing picked carries nothing.

## What each choice does

The numbers are plain picker words. They are shown on the panel and in the doc,
and no man, gun or vehicle changes when the battle starts.

| Choice | Range | Accuracy | Spotting |
| --- | --- | --- | --- |
| Iron sights | +4 m | 0 | 0 |
| ACOG scope | +12 m | +2 % | +3 % |
| Thermal scope | +8 m | 0 | +14 % |
| Reflex sight | +2 m | +6 % | 0 |
| Sling | 0 | +2 % | 0 |
| Laser | 0 | +6 % | +2 % |
| Suppressor | +2 m | +4 % | 0 |
| Bipod | 0 | +10 % | 0 |
| Rail mount | 0 | +8 % | 0 |

The off entry reads `nothing fitted`.

## The picker

- A picker row shows the fitted scope and gear after the squad name, in short
  words: `ACOG  LASER`. A squad with nothing fitted shows no words.
- A tap on a row selects it. A second tap on the row already selected opens its
  attachment panel. The detail panel also names the picks and says how to open
  them.
- The panel lists one label per slot, every choice of that slot and the plain
  effect line of each, as `range + 12 m  ·  accuracy + 2 %  ·  spotting + 3 %`.
  The fitted choice is lit in amber. A tap on a choice fits it at once.
- The `BACK` word closes the panel and returns to the picker. A tap outside the
  panel, the pad's back button or the menu back button close it too. With the
  panel open the pad's left and right change the first slot and confirm keeps the
  picks.
- The panel is small and centred. It never covers the head line or the bottom
  button row. On a short canvas the choice rows shrink to their floor of 17 px
  before the panel is allowed to spill, which keeps it inside a five row picker.

## The budget and the battle

Attachments cost nothing. `CFSquadBudget.spend_with_attachments` gives the same
total as `CFSquadBudget.spend`, so the points line, the grey out and the START
guard read exactly as before. `CFSquadAttachments.cost_points` is 0.

The picks are carried with the force into the battle. `SimWorld.player_attachments`
holds one entry per loadout row and `SimWorld.ai_attachments` holds the AI side's
entries, which are all off for now. `SimWorld.squad_budget` is unchanged.

A row that changes squad kind keeps only the entries its new set still offers, so
a rifle scope is never left on a squad that cannot fit it. A choice the set does
not offer reads as the off entry, never as an error.

## Code map

- `data/squad_attachments.gd`: `CFSquadAttachments`. The sets, the names and
  short words, the effect numbers, the off default, reading and stepping a
  choice, the row words, the panel rows and the plain effect line.
- `data/squad_budget.gd`: `spend_with_attachments`, attachments cost no points.
- `main.gd`: `loadout_attachments`, the panel open and close, the choice set and
  step, the reset to the off entry, and the picks handed to the battle.
- `ui/game_ui.gd`: the short words on the row, the detail line, and
  `attach_panel_layout` with the panel drawing.
- `sim/sim_world.gd`: `player_attachments` and `ai_attachments`.

## Tests

`tests/run_cf_loadout_attachments_tests.gd` checks the set of each squad kind,
that every choice has a name and an effect, the off default, a choice saved and
restored, a row that changes kind, the effect numbers in the effect line, the row
words, the step and the wrap, that the budget and the AI spend are unchanged, and
the panel reading at a nine, a seven and a five row picker. It runs 560 checks.

## The last force of a map

`data/loadout_recall.gd` holds `CFLoadoutRecall`. It keeps the force a player
last fought on each map: the squad of every row and the attachments, kept in the
save file under `[loadouts] maps`. The spend is never stored. It is worked out
from the picks again, so the line always matches the budget in play.

- The force is kept when the player starts a battle, custom or skirmish, for the
  map that was fought.
- The picker opens on that force when the map comes up again.
- The force key (side, mode and battle size) rides along. A map fought as Attack
  does not fill the Defense picker, and a smaller battle size keeps its own force.
  A saved loadout for that side, mode and size wins over the map force.
- The detail panel shows `LAST FORCE FOR THIS MAP  ·  n POINTS` with a tappable
  `CLEAR`. `CLEAR` throws the map force away, and the picker goes back to the
  default force of that side, mode and size. The word is plain, not a mark.
- An old save with no `maps` entry opens on the default force and never crashes.
  A broken entry is read row by row, and a kind or a set the picker does not
  offer falls back to the default.

The recall test is `tests/run_cf_loadout_recall_tests.gd` and runs 68 checks:
save, restore on the same map, one force per map, the force key, the clear word,
and an old save with no map force.
