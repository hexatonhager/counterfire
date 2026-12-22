# Counterfire gear spec: scopes and attachments, with the numbers

Branch `freebuff/cf-gear-spec`, base `f7ad638`. Docs only. No code on this
branch.

This is the spec that level-design and the artist read. It says what each pick
does to the sim and what numbers it moves, so a map or a mark can be made
against it. The code and the screen are described in `docs/cf-plan-gear.md`.

## Pick list

Three scopes and three attachments. One scope slot and one attachment slot for
each of the player's squads that has men in it: one slot in a skirmish or a
duel, four in a grand battle. The enemy gets no gear.

| Scope | Pick order | Sim effect |
| --- | --- | --- |
| IRON SIGHT | default | none |
| RED DOT | 2nd | none |
| 4X SCOPE | 3rd | spotting range of every man in the squad times 1.25 |

| Attachment | Pick order | Sim effect |
| --- | --- | --- |
| NONE | default | none |
| SUPPRESSOR | 2nd | his shots do not enter the alarm rule |
| EXTENDED MAG | 3rd | magazine and reserve times 1.5 |

The red dot is a look and a feel, not a number. Do not plan a map, a test or a
mark around a red dot range change: there is none.

## Units

All distances below are sim units. The maps are laid out in the same units: the
test map is 1280 by 720, the district 1920 by 1080, the citadel 4096 by 3072.
An M4A1 fires 510 units. Where a rule comes from the alarm code it is written in
metres, and that code counts 8 units to the metre.

## Scope numbers: spotting

A man spots with a base range that depends on his stance:

| Stance | Base |
| --- | --- |
| Standing | 550 |
| Crouching | 520 |
| Prone | 450 |

Moving takes 0.94 of the base. A blinded man (flash) takes 0.48.

The far edge of his sight is `base * 1.55`. That is the outer bound. The 4x
scope multiplies the base by 1.25, so it multiplies the far edge by the same
1.25.

Far edge of sight, before the target's own concealment:

| Stance | Iron or red dot | 4x scope | Gain of the 4x |
| --- | --- | --- | --- |
| Standing | 852.5 | 1065.6 | +213.1 |
| Crouching | 806.0 | 1007.5 | +201.5 |
| Prone | 697.5 | 871.9 | +174.4 |
| Standing, moving | 801.4 | 1001.7 | +200.3 |
| Crouching, moving | 757.6 | 947.1 | +189.4 |
| Prone, moving | 655.6 | 819.6 | +163.9 |
| Standing, blinded | 409.2 | 511.5 | +102.3 |
| Crouching, blinded | 386.9 | 483.6 | +96.7 |
| Prone, blinded | 334.8 | 418.5 | +83.6 |

A vehicle is easier: `base * 0.95`. Standing, 522.5 on iron and 653.1 on the
4x. Prone, 427.5 on iron and 534.4 on the 4x.

### What the target does to that range

The far edge is the first test only. The real test uses the base times the
target's concealment:

| Target | Factor |
| --- | --- |
| In cover | 0.78 |
| Crouching | 0.90 |
| Prone | 0.68 |
| Moving | 0.84 |
| Fired within the last 0.85 s | 1.40 |

Those multiply. A prone man in cover who is not moving is seen at
`base * 0.53`, which is 291.5 for a standing observer on iron and 364.4 on the
4x. A prone man in cover who just fired is seen at `base * 0.74`, 408.6 and
510.7.

Two more rules on top:

- Past 115 units, a target behind the observer (dot product below -0.25) gets
  0.74 of that range.
- Past 150 units, a blinded observer spots nothing.
- Line of sight is checked last. A wall stops a man on iron and on the 4x the
  same way. The scope does not see through cover.

### What this means on a map

- The 4x only pays where a sightline is longer than the iron far edge. On open
  ground that is 852 units standing, so a lane has to run past 852 for a 4x man
  to gain anything. Under 852 the pick is wasted.
- The gain is small next to concealment. Taking 25 percent of sight is worth
  less than one prone target in cover (0.53) or one man who has not fired
  (0.68). Do not tune a map to make the 4x matter: tune the lanes.
- Since a shot lifts the target to 1.40 for 0.85 s, the 4x pays most in the
  second after the enemy opens fire at long range. Long lanes with cover at the
  far end are where it shows.
- Special forces hide at 90 units and longer until they fire. A 4x does not
  break that rule.

## Attachment numbers: extended mag

The magazine and the reserve are both multiplied by 1.5 and rounded to the
nearest round. The man starts with both full.

| Weapon | Magazine | Reserve |
| --- | --- | --- |
| M4A1 Carbine | 30 to 45 | 150 to 225 |
| M249 SAW | 80 to 120 | 160 to 240 |
| M14 EBR | 20 to 30 | 100 to 150 |
| MP5A3 | 30 to 45 | 150 to 225 |
| AKM | 30 to 45 | 150 to 225 |
| RPK | 45 to 68 | 180 to 270 |
| PKM | 100 to 150 | 200 to 300 |
| SKS | 10 to 15 | 70 to 105 |
| G3A3 | 20 to 30 | 100 to 150 |
| RPG-7 | 3 to 4 | 0 |

Reload time, rate of fire, damage and spread do not change. A weapon with no
rounds set by the game keeps what it has. Only the player's men get the mag.

## Attachment numbers: suppressor

The suppressor removes one thing: the shot no longer notes a place of gunfire
for the alarm rule.

What the alarm rule does with a noted shot, unchanged for a bare weapon:

| Rule | Value |
| --- | --- |
| A body within this distance of noted gunfire is found | 12 m, 96 units |
| A living enemy within this distance of a body notices it | 8 m, 64 units |
| The enemy stands over the body this long, then calls the alarm | 3 s |
| A noted shot position is remembered this long | 12 s |

So a silenced man can drop an enemy and no body near his fire is found, and no
alarm comes from that kill. The body is still a body: an enemy who walks within
8 m of it still finds it and still calls the alarm.

Three limits the artist and the map must respect:

- Rockets and launchers are still loud. An RPG-7, an SPG-9 or a Javelin notes
  gunfire even in the hands of a silenced man.
- The suppressor changes no damage, no range, no spread and no rate of fire.
- It changes no sound file and no muzzle flash. If the art shows a suppressor on
  the weapon it is the fitting's own mark, not a new flash.

The alarm itself is unchanged: one alarm per team, cleared when the squad that
called it is wiped.

## What the artist needs

The screen shows one row per squad, with two picks. These are the words that
appear, and they must be readable at 32 on a 720 wide screen:

- Scopes: `IRON SIGHT`, `RED DOT`, `4X SCOPE`
- Attachments: `NONE`, `SUPPRESSOR`, `EXTENDED MAG`

A mark for each of the six, at 32, 48 and 96, follows the CQ mark language:
flat shapes, strong silhouette, nearest filter. The six marks sit in one row
beside a squad name, so each must read on its own without a label.

## How to check a change against this spec

- `tests/run_cf_plan_gear_tests.gd` holds the numbers above: the option lists,
  the 4x spotting at 620 units where iron does not, the extended mag on the
  carbine, the suppressor against the alarm rule with a bare shot control and a
  rocket, and the player side only.
- Any change to a spot base, a concealment factor or an alarm distance lands in
  this doc and in that test in the same commit.
