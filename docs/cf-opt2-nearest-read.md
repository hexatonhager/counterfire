# Option 2: leave the shared route at the point nearest the spot

Read page, 2026-12-25, gameplay-dev. Counterfire, base `freebuff/cf-next`
19b0aec, branch `freebuff/cf-opt2-nearest`. Runner Godot 4.7.2, headless.

## The change

`CFWorldOrders._take_route_to`. The route is now cut at the point closest to the
man's own spot. Before, it was cut at the last point of the route that could see
the spot, which is the route end whenever the end can see it. A point that can
also see the spot is still preferred, but only when it sits within 15 m of the
closest point. Spot choice is untouched, so no spot is re-picked.

## Cost, 32 a side, Old District, seed 992, 1400 ticks, one side on AI

| run | mean tick | mean AI phase | worst AI phase | tick | searches in the run |
|---|---|---|---|---|---|
| 19b0aec | 6.43 ms | 0.468 ms | 82.45 ms | 723 | 91 |
| option 2 | 4.60 ms | 0.474 ms | 64.43 ms | 946 | 743 |

A repeat run of option 2 gave mean tick 3.93 ms, mean AI phase 0.410 ms, worst AI
phase 54.96 ms at tick 946. The box moves about 10 per cent between runs.

The worst tick fell by 18 ms and it is no longer tick 723. The mean tick fell.
The cost is the search count: 91 to 743 over the run. A cut point that cannot see
the spot gate sends the man to the stored last leg, and when that leg cannot be
reached in a straight line he pays his one search. So the searches did not go
away, they moved from one bad tick to many men.

## Gates

Branch, Godot 4.7.2:

- last leg gate 14 checks, 0 failures (3 fallbacks, all end at 0.00 m)
- the new nearest-point check in the last leg gate fails 2 of 14 on 19b0aec
  (25 cuts over the 15 m tolerance, 17 cuts further than the route end)
- main suite 1519 pass, 3 FAIL

The three failures are player behaviour, not pins:

- `a wounded man gets aid from a medic` (aid=0)
- `a suppressed squad surrenders men` (surrendered=0)
- `surrender event logged`

Both scenario tests are fixed-seed, one side AI. With the shorter last leg the men
reach cover in a different order, so at that seed no medic gets to a wounded man
inside the run and no squad breaks. This is the same class of move as the battle
pin rows: the step changes the fight.

## Ruling needed

Under the gate rule a step that cannot keep the main suite green is reverted, so
this branch is held, not proposed for merge. Two ways on:

1. Accept the scenario move and re-pin those two tests, as was done for the medic
   battle at seed 512. Option 2 then goes in with the numbers above.
2. Drop option 2 and take option 1, which scores spots against the shared route.
   It moves the battle rows too, but it attacks the cause: a spot 300 m off the
   route.
