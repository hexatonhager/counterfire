# Counterfire: the 6 vs 6 opening on a big map (gap 3)

Branch: `freebuff/cf-opening`
Base: `cf-next` c575bd6 plus `freebuff/cf-veh-parity` 10a28f9 (merged first, so the
Test map's enemy vehicle uses the same call as the map fleets).

## The problem

The room's read on c575bd6 (level-design, m2340 to m2342) said a 6 vs 6 fight on
district, valley, citadel and grand did not reach first contact inside 60 s. On
valley, citadel and grand the two squads moved 0 to 94 px in a minute. On district
they closed to 616 and stopped. The 32 vs 32 grand battle on the same maps did
fight, district at 11.3 s and valley at 34 s.

Two causes, both in the opening and neither in the map:

1. The small battle started at the map's own spawn points, 1500 to 7800 px apart,
   and held there. The staging lines the AI walks to were 680 to 5390 px apart.
2. When a squad's staging point had no cover spot within 260 px, `_ai_stage_target`
   returned no point and the squad did nothing at all. On citadel the two cover
   spots near the line took turns being best, so the squad walked between them and
   never closed.

## The rule now

A 6 vs 6 skirmish on a big map is fought around the middle of the map:

- each side starts 550 px from the middle of the map, on its own side (so 1100 px
  between the squads, which is more than the 550 spot range, so nobody is spotted
  at t0);
- the staging line is 66 px either side of the middle (US at 0.44 of the lane, the
  enemy at 0.56), so the walk is about 440 px a side;
- in a small battle the AI walks straight at its line instead of stopping on cover
  spots. The grand battle and the field army keep the cover bounds;
- the enemy probe, hold and fallback points move with the same lane, so the AI does
  not walk back toward the map edge;
- the US main tank and the Test map's enemy technical start with their squad.

The field army (384) and the grand battle (32) are untouched: they keep the map's
own spawn points, the four columns of squads, the staging lines and the cover
bounds. The Test map keeps its own exact setup.

## Harness change in the Test map

The Test map fields one enemy technical (`technical_mg`) beside the US main tank
when combined arms is on, so the test is not one-sided in armour. The map is still
pure infantry with the tank off.

## Measured, both sides on AI, seed 4101

| map | size | first contact before | first contact now | first shot now |
|---|---|---|---|---|
| district | 6 | none in 60 s | 9.5 s | 9.8 s |
| valley | 6 | none in 60 s | 9.3 s | 9.8 s |
| citadel | 6 | none in 60 s | 6.6 s | 6.9 s |
| grand | 6 | none in 60 s | 6.6 s | 7.1 s |

At 32 the opening numbers are unchanged to the hundredth of a second: district
11.30 s, valley 34.00 s, citadel and grand no contact in 60 s, the same as the base
read. The battle pins are unchanged: 7711 fingerprints 1438840883, 992 51919902,
4242 287192861, all three at contact 28.80 s.

## Tests

- New suite `tests/run_cf_skirmish_opening_tests.gd`: 54 checks, 0 failures. It
  proves the lane on each map, no spot at t0, first contact and first shot inside
  45 s at 6 on all four maps, the grand size still back on its own edges with its
  own staging points, and the Test map's one enemy technical.
- `tests/run_tests.gd` main suite: 1503 checks, 0 failures. Four checks moved with
  the Test map rule: combined arms on the Test map is now two vehicles, the US tank
  and the enemy technical, and the two 60 FPS budget runs use the map's own
  technical as one of their six.
- Rest of the gate, all green: battle pin 12, armour limits 47, vehicle parity 110,
  army scale 27, army roster 24, screen fit 95, scale 60, scale picker 76,
  controls remap 79, save and continue 56, mission smoke 73, frame budget 11,
  loadout budget 347, squad card readout 166, settings tabs 61, roster text 291,
  art hooks 936, c3 scenario guard 116, picker row 97.
- Pre-existing on the base, not this branch: unused art 5/1, duplicate art 2/3.
