# Special squads (Counterfire)

Two squad kinds that differ by rules. No new art and no new gun. Both are picked
in the normal pre-match force screen, for one squad slot, in skirmish and custom
games (including 32 vs 32). Duel keeps its leader-only list.

Both kinds count against the 32-man squad cap per side.

## Special forces

* Squad size: 8 men. Leader, machine gunner, marksman, grenadier and 4 assault
  operators. Only a grand battle has 8 slots in a squad, so a 6-man skirmish
  squad fills 6 men and has no marksman and no grenadier.
* Qualities: every man is elite. Move speed 1.35 times a normal squad, accuracy
  1.45 times the normal aim quality, and 12 more morale at the start.
* Kit: light. One machine gun (M249 for the US, RPK for the insurgents), one
  marksman (M14 or SKS), one grenade role with 2 grenades, and the rest carry
  the light gun (MP5 or AK). No launcher of any kind, and no RPG, ATGM or
  recoilless gun.
* Hidden: an enemy cannot spot a special forces man past 90 m until he fires.
  A shot keeps him visible for 2.5 s. Inside 90 m he is spotted normally.
* Cost: 11 points against 4 for a rifle squad. Nothing spends points yet: the
  loadout slots are fixed, so the price is a table for the day the game buys a
  force. The rule is in `CFSpecialSquads.COST` and `cost_for`.

## Suicide bomber team

* Squad size: 3 men. Each man carries one vest.
* Kit: the vest and a pistol, no other weapon. He never shoots, throws or aims.
  The game has no pistol gun table, so his weapon slot stays empty: the vest is
  his weapon.
* Move speed: 1.2 times a normal squad, so he crosses a street fast.
* Reach: he sets the vest off within 40 px of an enemy man or an enemy vehicle.
  A soldier's body is about 16 px wide, so 40 px is roughly two body widths.
* Blast: 60 px radius, 140 base damage at the centre, weaker to the edge. It
  hurts every man inside the circle, both sides, and damages buildings. It
  leaves a scorch mark on the ground and logs a `bomber_detonation` event.
* No friendly trigger: he never sets off on his own squad, and a civilian near
  him does not set him off. Only an enemy man, an enemy vehicle or a building
  starts the blast.
* Focused fire: he has 100 health and can be killed before he gets there. A
  bomber shot dead never explodes, so a player can stop him at range.

## Counts

* Full rifle set, 32 vs 32: 32 men per side.
* One special forces squad at 8 men: 32 men per side.
* One bomber team at 3 men: 27 men per side.
* Every combination of the four squad slots stays at or under 32.
* A squad never holds more than 12 men, and a side never more than 32.

## Picker card

The picker card reads the real roster: men, roles, launcher and armour.
Special forces read as 8 MEN with LEADER, LMG, MARKSMAN and GRENADE, and no
launcher. The bomber card reads `3 MEN · BOMBER · blows up within 40 px of an
enemy`, so a player knows what the men do before the fight. The deploy line
under the card comes from the same roster line.

## Where the code lives

* `data/special_squads.gd` — `CFSpecialSquads`: sizes, rules, prices, roster
  change, loadout screen entries and cap counting.
* `data/loadouts.gd` — adds both kinds to the squad slot lists, applies the
  roster change, and reads the deploy line from the roster.
* `data/squad_card.gd` — the picker card line, including the bomber rule.
* `sim/soldier.gd` — special flags, move and accuracy factors, bomber state.
* `sim/sim_world.gd` — spawning flags, elite morale, the hidden spot rule,
  bomber walk, reach, contact, blast and the `bomber_detonation` event.
* `tests/run_cf_special_squads_tests.gd` — 72 checks: rosters, roles, prices,
  cap, hidden rule, move and accuracy, bomber reach, blast falloff, no friendly
  trigger, a killed bomber, and the card text.
