# cf-ct-launcher-speed: Counter Terror rocket speeds

Branch `freebuff/cf-ct-launcher-speed`, based on cf-next 7121e2d.

## What changed

- `data/ct_launcher_stats.gd` (new, class `CFCtLauncherStats`): the 20 launchers
  from the mod with their rocket speed in m/s, whether they guide, and whether
  they attack from the top. `Cornet` (900 m/s, guided, top attack) keeps its own
  entry beside `Kornet` (300 m/s, guided).
- `data/weapons.gd`: `rpg` rocket speed 430 -> 330 (RPG-7), `atgm` speed 260 ->
  100 (Javelin). A new `arming_m: 6.0` on `rpg`, `recoilless`, `atgm` and
  `rocket_pod`. Range, damage, reload and setup are unchanged.
- `sim/projectile.gd`: a rocket carries its arming distance (`arming_px`).
- `sim/sim_world.gd`: an infantry rocket, the Javelin and a vehicle rocket pod
  take the arming distance at launch. A rocket that hits before it has flown
  that far is a dud: it drops, logs a `dud` event and does no damage.
- `tests/run_cf_ct_launcher_speed_tests.gd` (new, 24 checks): the speed table,
  the game speeds, guidance style, the arming rule, a short shot that is a dud,
  and a long shot that damages a tank.

## Rocket speeds (m/s)

| Launcher | Speed | Guidance |
|---|---|---|
| RPG-7 | 330 | unguided |
| RPG-18 | 115 | unguided |
| RPG-26 | 144 | unguided |
| RPG-27 | 120 | unguided |
| RPG-28 | 250 | unguided |
| RPG-29 | 280 | unguided |
| RPG-30 | 120 | unguided |
| RPG-32 | 140 | unguided |
| AT4 | 290 | unguided |
| M3 MAAWS | 255 | unguided |
| Panzerfaust 3 | 115 | unguided |
| NLAW | 200 | guided, top attack |
| Javelin | 100 | guided, top attack |
| TOW | 300 | guided |
| Kornet | 300 | guided |
| Konkurs | 208 | guided |
| Fagot | 186 | guided |
| MILAN | 200 | guided |
| Stugna-P | 300 | guided |
| Cornet | 900 | guided, top attack |

In the game today only two launchers match the mod: RPG-7 (`rpg`) and Javelin
(`atgm`). The other 18 sit on the table only. Counterfire gets no new guns.

`recoilless` (SPG-9), `rocket_pod` and the tank gun are not in the mod list, so
they keep their old speeds. They still get the arming rule.

## Arming distance

6 m, the same for every launcher. Counterfire's original map is 8 px to the
metre, so 6 m is 48 px. buffy-3 set this on 2026-12-22: 10 m was too long. The
old AI rule that a launcher does not fire under 55 px (about 7 m) is unchanged,
so 48 px stays under it and no AI shot is ever a dud.

Guidance style in the sim: unguided rockets (`rpg`, `rocket_pod`) fly straight
as before. The Javelin guides and attacks from the top as before. No other
guided launcher is in the game yet.

## Suites

- `run_tests.gd`: 1454 passed, 0 failed.
- `run_cf_ct_launcher_speed_tests.gd`: 25 passed, 0 failed.
