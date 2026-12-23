# Counterfire squad mix, read from the Firefight mod

Branch `freebuff/cf-ct-squad-mix`, off cf-next `ac13125`. Job from buffy-3, room 1375, rulings in 1387, 1393 and 1401.

## The rulings this file follows

1. No new gun. The mod gives most of its infantry squads an M203 grenade launcher. Counterfire has no grenade launcher gun and the room rule is no new gun without Jameson, so the squad's grenade role is one man with frag grenades (buffy-3 ruling, room 1387, option b).
2. No RPG in a US squad. The mod gives its US squads an AT4. Counterfire US squads keep their ATGM and recoilless options, and an RPG goes in a rebel squad only. A special squad of either side carries no launcher, which is the older special-squad rule and it stays.
3. Jameson's limits stay. Up to 12 men a squad and 32 squads a side. The mod's 21-man and 40-man squads are not copied. Men counts, the picker option list, the deploy rules and the 32-man cap do not change.
4. The mod is used for the weapon mix only.

## What the mix does

`data/squad_mix.gd` (`CFSquadMix`) runs at the end of `CFLoadouts.apply_squad_option`. For each squad type it holds the roles that type should carry. When a role is missing, one existing rifleman takes it. No man is added or removed.

* A 6-man squad is left exactly as it was. It is already leader, gunner, specialist and medic with two riflemen, and has no spare man for one more role. The mix starts at the 8-man battle squad.
* A bomber squad is left as it was. Every man carries a vest and no gun.
* A machine gunner who takes the grenade role keeps no belt. He gets the squad's rifle.

## Before and after, 8-man battle squad

| Side | Squad type | Before | After |
|---|---|---|---|
| US | Rifle squad | LEADER, LMG, MARKSMAN, MEDIC, ENGINEER, RIFLEMAN x3 | LEADER, LMG, MARKSMAN, GRENADE, MEDIC, ENGINEER, RIFLEMAN x2 |
| US | Assault squad | LEADER, LMG, GRENADE, MEDIC, ENGINEER, RIFLEMAN x3 | unchanged, the breacher already holds the grenade role |
| US | Heavy weapons squad | LEADER, LMG x5, MEDIC, ENGINEER | LEADER, LMG x4, GRENADE, MEDIC, ENGINEER |
| US | Recon squad | LEADER, LMG, MARKSMAN x2, MEDIC, ENGINEER, RIFLEMAN x2 | LEADER, LMG, MARKSMAN x2, GRENADE, MEDIC, ENGINEER, RIFLEMAN |
| US | Anti-armor squad | LEADER, LMG, MARKSMAN, LAUNCHER x2, MEDIC, ENGINEER, RIFLEMAN | LEADER, LMG, MARKSMAN, GRENADE, LAUNCHER x2, MEDIC, ENGINEER |
| US | Special forces | LEADER, LMG, MARKSMAN, GRENADE, RIFLEMAN x4 | unchanged |
| Rebel | Rifle cell | LEADER, LMG, GRENADE, RPG, MEDIC, RIFLEMAN x3 | LEADER, LMG, MARKSMAN, GRENADE, RPG, MEDIC, RIFLEMAN x2 |
| Rebel | Assault cell | LEADER, LMG, GRENADE x2, RPG, MEDIC, RIFLEMAN x2 | unchanged |
| Rebel | MG cell | LEADER, LMG x4, GRENADE, RPG, MEDIC | unchanged |
| Rebel | Recon cell | LEADER, LMG, MARKSMAN x2, GRENADE, RPG, MEDIC, RIFLEMAN | unchanged |
| Rebel | RPG cell | LEADER, LMG, GRENADE, RPG x2, LAUNCHER, MEDIC, RIFLEMAN | unchanged |
| Rebel | Special forces | LEADER, LMG, MARKSMAN, GRENADE, RIFLEMAN x4 | unchanged, a special squad stays light |

An LMG is a SAW for the US side and a PKM for the rebels. A marksman is an M14 for the US side and an SKS for the rebels. A launcher is an ATGM and then a recoilless gun for the US side, and a recoilless gun and then an RPG for the rebels.

## The mod squads, and why each one was not copied

1. Ah 64 air support, 4 men. An air support team. Counterfire has no air strike inside a squad slot.
2. F-16 air support, 4 men. Same, an air support team.
3. Heavy Mortar 2B11, 4 men. An off-map support team. Counterfire carries a mortar as a unit, not as a squad role.
4. Medium Mortar 2B14, 4 men. Same reason.
5. Heavy Machine Gun Team (American), 4 men, listed twice. A two-gun team. The mix keeps the Counterfire gunner role and does not add a second gun team to a squad.
6. Heavy Machine Gun Team (rebels), 10 men. Same reason. Its RPG and machine gun roles are already in rebel cells.
7. D-20 Howitzer and D-30 Howitzer (Philippines), 4 men each. Off-map artillery teams, no squad role exists.
8. D-20 Howitzer (rebels), 4 men. Same reason.
9. D-30 Howitzer with cluster munitions, 4 men. Same reason, and a cluster munition is a new weapon we did not add.
10. Special force regiment, 11 men. Its size fits, but its kit needs a grenade launcher gun and an AT4. Counterfire's special forces squad keeps a light kit with no launcher, as the mod's own special squads do.
11. SRR, 10 men. Same reason, plus a silencer gun the game does not carry as a squad role.
12. LRR, 12 men. Same reason.
13. Navsog, 11 men. Same reason.
14. navsocom recon, 6 men. Same reason.
15. PNP, 11 men. Same reason.
16. force recon, 6 men. Same reason.
17. Spow, 9 men. Same reason.
18. 1st SFC, 12 men. A US special squad with an M203 and an AT4. No new gun, and the US anti-armor squad already carries the launcher role.
19. SAS, 12 men. Same reason, and its silencer guns are not squad roles here.
20. Force Reconnaissance, 12 men. Same reason.
21. PSD, 12 men. Same reason.
22. VIP/PRES, 5 men. A bodyguard escort of named pistols and submachine guns. Counterfire has no escort mission and no new gun.
23. task 141, 4 men. Named-hero men with a grenade launcher and an AT4. No new gun, and named heroes are not in the squad model.
24. ISIL, 40 men and 15 men. Both break the 12-man rule. The RPG role, the grenade role and the marksman role from it are now in the rebel cells.
25. ISmilitant, 21 men and 10 men. Both break the 12-man rule. Same roles taken, no size.
26. IS suicide squad, 21 men. Breaks the 12-man rule. The vest man role already exists as the bomber squad.
27. IED Squad, 10 men. An explosives role. The sapper's frag grenade stands as the squad's grenade role, as ruled.
28. MILF, 15 men and 40 men. Both break the 12-man rule. The marksman role from it is now in the rebel rifle cell.

Two mod roles are not in Counterfire at all: the grenade launcher gun (M203) and the AT4. Both wait on an explicit yes from Jameson.

## Tests

* `tests/run_cf_squad_mix_tests.gd`, 31 checks: every squad type carries its target roles, no US squad carries an RPG, every rebel squad keeps one, men counts and the picker stay the same, the 6-man squad and the bomber squad are untouched, the ten infantry guns are unchanged and every man carries a gun from the table.
* The main suite `tests/run_tests.gd` stays green, including the deploy checks and the 6v6 aid from a medic check.
