# Spot choice against the shared squad route

Read page, 2026-12-25, gameplay-dev. Counterfire, head 19b0aec plus the nav
core fix. Runner Godot 4.7.2.

## What the numbers say

Battle: 32 a side, Old District, seed 992, one side on AI, 1400 ticks.

| run | mean tick | mean AI phase | worst AI phase | searches in the run |
|---|---|---|---|---|
| 19b0aec | 6.07 ms | 0.442 ms | 80.48 ms at tick 723 | 91 |
| nav core fix | 4.95 ms | 0.390 ms | 81.98 ms at tick 723 | 165 |

The nav core fix removed the broken shared route. At tick 723 the shared route
is now a real 5 point walk from the snapped mean (755.0, 165.0) to (865.0, 405.0),
and the 23 searches that tick on 19b0aec are 21.

The worst tick did not fall, so the searches left at tick 723 come from somewhere
else. They are all one squad: unit 3, ids 34 to 39. Six men, six searches:

| man | stands | his spot | gap |
|---|---|---|---|
| SPC Owen Mercer 3 | (794.6, 166.3) | (925.0, 415.0) | 256 m |
| PFC Theo Larkin 3 | (788.4, 166.7) | (885.0, 455.0) | 303 m |
| PFC Theo Larkin 3 2 | (792.0, 167.2) | (790.0, 416.0) | 249 m |
| PFC Diego Salas 3 | (683.0, 212.6) | (875.0, 462.0) | 314 m |
| SPC Jonah Price 3 | (693.7, 200.4) | (785.0, 435.0) | 253 m |
| PFC Theo Larkin 3 3 | (791.2, 166.9) | (748.0, 475.0) | 311 m |

Every one of them joins the shared route fine. What fails is the last leg from
the end of the shared route to his spot: it is a straight line 250 to 310 m long
across the buildings of Old District, so `_route_is_legal` refuses it and he pays
one full search. This is the same fault as the three fallbacks in room 2760, now
seen from the spot side instead of the route side.

## Why a spot ends up 300 m from the man

Cover spot choice, sim/cf_world_orders.gd, issue_move_order:

- A spot is scored by its distance to the man's formation slot plus
  `(align + 1.0) * 19.0`, where align is how well the spot faces the threat.
- A spot is accepted up to 98.0 m from the slot and up to 165.0 m from the squad
  target. Nothing checks the spot against the shared route.
- Spots are taken greedily, leaders first, so a leader may take a spot that a
  later man then has to reach from further away.

Two separate gaps follow. First, a spot can sit 98 m from the slot the man was
given, so his own walk to it is not the short step the design assumes. Second,
the only route the squad has is the one to the target, and the leg from its end
to the spot is drawn as one straight line, which a building refuses. The man
behind that leg is the one who searches.

The slot is worked out from the squad target and the man's place in the
formation, so when the squad is strung out over 250 m the slot can sit far from
where the man actually stands. That is what makes the gap this large at a
moment when the squad has just come under fire.

## Options

1. Choose spots near the shared route. Search the shared route first, then score
   a spot by its distance to the nearest point on that route instead of to the
   slot. Cost: the route search moves before spot choice, and the spot numbers in
   the pinned battle rows may move. Payoff: the last leg becomes a short step for
   every man, so the retry searches go away at the worst tick.

2. Join at the nearest point on the shared route, not at its end. Keep spot
   choice as it is, but let a man leave the shared route at the point closest to
   his spot and walk from there. Cost: no pinned value should move, because the
   spots themselves do not change. Payoff: the last leg is shorter and often
   legal, so fewer men search. It does not fix a spot that is 300 m from the whole
   route.

3. Make the last leg a searched leg for the few men who need it, once per spot,
   and keep it on the spot. Cost: one search per bad spot instead of one search
   per man per order. Payoff: small and safe, but the tick still carries those
   searches the first time.

Recommendation: 2 first, because it moves no pinned value and fixes the common
case, then 1 if the worst tick still needs the last 20 ms. Neither is started;
both wait on buffy.
