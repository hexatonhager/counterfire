# art-cf-squad-badges: the two special squad badges in the picker

Branch `freebuff/art/cf-badges`, cut off `freebuff/cf-next` 8daa1db.

## What this does

The accepted 512 px badges from release `art-preview-cf-badges512` (sheet
`cf_squad_badges512.png`, inks `#111111`, `#F4F2EC`, `#FF9E38`, script
`cf_squad_badges512/make_badges.py`) have never been in the CF tree. This branch
puts them in the two places a player sees a special squad before the battle:

1. **The squad card** in the deploy picker. Each row draws its mark at 48 canvas
   px in a 56 well. `CFArtHooks.draw_squad_mark` now tries the badge first, then
   the old squad sheet mark, then the drawn stand-in.
2. **The roster readout.** The line the picker shows under the option
   description (`6 MEN · LEADER · LMG · MARKSMAN · MEDIC`) now carries the badge
   at its left, in the same 56 well, through
   `CFArtHooks.draw_readout_badge`. The readout text moves right by the well plus
   a 10 px gap, so it never prints under the badge. A squad with no badge keeps
   the full width and its line does not move.

## The files

`art/cfsquadbadges/`, one badge per squad, alpha orange `#FF9E38`:

| file | size | note |
| --- | --- | --- |
| `special_forces_48.png` | 3,372 B | 48 px, the 1.0x canvas |
| `special_forces_72.png` | 5,013 B | 72 px, the 1.5x phone canvas |
| `suicide_bomber_48.png` | 2,670 B | 48 px |
| `suicide_bomber_72.png` | 4,002 B | 72 px |

Each file is cut once from the 512 px master by an area-average downscale
(Lanczos), so the two device sizes are the only pixel sizes the engine draws.
Nothing is upscaled: the 512 master is the source, the 48 and 72 are the sizes
the picker draws, and the 32 px rule stays as it was (no 32 px badge is cut,
because no hook names one).

## How each badge maps to its squad

| badge | squad id | option | mark in the badge |
| --- | --- | --- | --- |
| `special_forces` | `special_forces` | the elite special forces squad, both sides | the two stacked chevrons of the 48 px mark, on the angular shield patch |
| `suicide_bomber` | `suicide_bomber` | the vest team that blows up within 40 px of an enemy | the block and fuse of the 48 px mark, on the same shield patch |

The map is the table `CFArtHooks.SQUAD_BADGE_ART`, keyed by the same squad id the
loadout table uses, so the badge follows the squad and not the row.

## The fallbacks

- No badge files on the branch: the row draws the old squad sheet mark, and the
  readout draws no badge and keeps its full width.
- No squad sheet mark either: the row draws the drawn stand-in, and the readout
  keeps its full width.

The art hook report names the two badge hooks, so the audit reads them as
loaded or missing like every other art set.

## What was run (each suite alone, 0 failures)

| suite | checks |
| --- | --- |
| `run_tests` | 1530 |
| `run_cf_squad_card_readout_tests` | 178 |
| `run_cf_roster_text_tests` | 251 |
| `run_cf_squad_icons_tests` | 172 |
| `run_cf_briefing_screen_tests` | 165 |
| `run_cf_briefpanel_tests` | 44 |
| `run_cf_art_hooks_tests` | 1178 |

One row moved: the art hook report count, from 165 to 167, because the report
now names the two badge hooks. No other row moved. No version bump, no APK.
