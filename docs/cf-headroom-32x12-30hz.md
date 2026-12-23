# Counterfire: 32 x 12 a side at 30 Hz, frame headroom

Measured 2026-12-23 by gameplay-dev for buffy-3.

Branch: freebuff/cf-headroom-doc, off freebuff/cf-spotting 3d66aed,
which sits on cf-next 5ddb742 (grid cut 2a4a2be and spike 0afca01 in).
Scenario: 32 squads a side, 12 men a squad (CF.SIZE_ARMY), seed 7711,
district map, firefight mode, 30 Hz step (step_dt 1/30 s), headless,
CPU only, no rendering.

Tool: tools/cf_headroom_probe.gd. One run per row, 6 warmup steps,
then the tick count in the row, timing each step.

## The headline

The 240 step frame budget battle never reaches contact. The armies need
28.8 s (864 ticks) to meet on district. So the "0 of 240 ticks over the
frame" result is a march, not a fight. Once men start going down, the
frame goes well over budget.

| ticks | fight time | mean ms | worst ms | over 33.33 ms | downs US / INS |
|-------|-----------|---------|----------|---------------|----------------|
| 240   | 8 s       | 10.13   | 25.58    | 0 of 240      | 0 / 0 |
| 600   | 20 s      | 10.36   | 27.63    | 0 of 600      | 0 / 0 |
| 900   | 30 s      | 12.17   | 58.01    | 16 of 900     | 0 / 0 |
| 1200  | 40 s      | 18.22   | 379.24   | 133 of 1200   | 1 / 24 |
| 1800  | 60 s      | 43.67   | 1195.35  | 650 of 1800   | 50 / 165 |

Same 1800 tick run on cf-next 5ddb742 without the spotting cut:
mean 45.36 ms, worst 1226.96 ms, 676 of 1800 over, 50 / 165 down.
The spotting cut takes about 1.7 ms off the mean in a real fight and
changes no kill.

Valley and citadel, 240 and 900 ticks, seeds 7711, 4242, 17, 903: no
contact at all, mean 9.1 to 12.3 ms, worst 23.8 to 35.3 ms. Only
district puts the two armies in reach.

## What costs the frame in a real fight

Per pass, worst tick of the 1800 tick run (mean over the whole run):

| pass | worst ms | mean ms |
|------|----------|---------|
| assign_medics | 1124.20 | 8.56 |
| spotting | 146.35 | 3.82 |
| projectiles_support | 120.04 | 15.55 |
| combat | 103.09 | 6.67 |
| ai | 8.74 | 0.53 |
| cover_stance | 6.66 | 1.82 |

1. assign_medics is the biggest single spike, by far. It runs for each
   medic over every soldier, and each casualty it scores runs a path
   find (CFWorldWounds._medic_eval_casualty). When a burst of men goes
   down at once, every medic re-scores every one of them in the same
   tick: 1.1 s in one step.
2. Spotting is the biggest cost at the moment of contact, 146 ms. All
   squads are suddenly inside every observer's reach, so the cheap
   squad skip stops skipping and the pass runs its full man tests.
3. projectiles_support has the highest mean of any pass, 15.55 ms,
   because it runs every tick while the fight lasts.

## Verdict for the phone

Shipping 32 x 12 a side at 30 Hz on a phone is not safe as the code
stands. A headless run, with no rendering at all, spends 36 percent of
its ticks over one 30 Hz frame in a 60 s fight, and single ticks reach
1.2 s. A phone has less CPU than this machine and also has to draw.

What has to come before that call would be safe:
1. Bound the medic work: score casualties once per medic assignment
   burst, cache the path, and cap how many medics re-score per tick.
2. Give spotting a per-tick budget when contact starts, so the first
   contact tick cannot run the full pass.
3. Re-run this probe after those two, and only then set a phone
   default.

Until then 32 x 12 stays a desktop or tablet setting, and the phone
should keep the smaller sizes that do hold the frame.
