# CF line of sight cache: design only

Status: design doc, no code on this branch. Branch `freebuff/cf-los-cache-doc`,
off `cf-next` 71fb79a.

Owner: gameplay-dev. Asked for by buffy-3 (round m2041) after the post-contact
measure in m2051.

## 1. The problem the cache has to fix

Measured on `cf-next` 71fb79a, district map, firefight, 32 squads x 12 men a
side, 1800 ticks, only the 943 ticks after first contact counted
(`tools/cf_contact_probe.gd`, branch `freebuff/cf-post-contact` a7e5986):

| seed | mean | worst | over 33.33 ms |
|------|------|-------|----------------|
| 7711 | 30.93 ms | 345.05 ms | 215 of 943 |
| 992 | 30.52 ms | 281.77 ms | 210 of 943 |
| 4242 | 31.48 ms | 343.58 ms | 210 of 943 |

Every tick over the frame is a spotting tick, and on those ticks the tank
optics pass (`spot_tanks`) costs 28.4, 30.0 and 32.1 ms, against 0.00 ms on the
other ticks. Combat costs 32.0, 31.9 and 31.5 ms on the same ticks against
about 5.5 ms on the rest.

The tank pass calls `CFWorldSight.has_los` once for each living enemy inside a
tank's optic reach, which is about 740 px, and that reach covers most of the
field. So the pass asks a few hundred to several thousand line of sight
questions in one tick, and each answer is a segment against the block index.

## 2. What is already there

`sim/cf_world_sight.gd` already holds a memo cache, `w._los_cache`, filled by
`has_los`:

- Key: the two endpoints quantised to 0.5 px, both floor levels, `cover_serial`,
  `_fire_epoch`, `_smoke_epoch`, `_los_epoch`, and `_current_tank_code`.
- The pair is ordered before keying, so A to B and B to A share one entry.
- The cache is cleared once it passes 4500 entries, and cleared again inside
  `_invalidate_los` once it passes 3500.
- `_has_los_uncached` is unchanged and does the real work.

So the cache is a plain pair memo. It is correct and it is already bounded.
This doc is about why it does not help the tank pass, and what to do instead.

## 3. Why the pair memo misses there

1. Both endpoints move. A tank moves most ticks and the men move often, so the
   0.5 px keys almost never repeat. The memo pays the hashing cost and gets
   few hits in exactly the pass that needs them.
2. `_fire_epoch` bumps on a block hit by a round, and rounds land all through
   the fight. Every bump makes every stored pair stale at once.
3. `_current_tank_code` sums every living vehicle's quantised position, so one
   tank moving invalidates the whole cache.
4. The 3500 and 4500 clears throw away a warm cache in the middle of the fight.

## 4. What to cache instead

Cache the answer by the blocking geometry a segment crosses, not by its two
ends. Fix a man's exact position out of the question and ask: does this
segment cross any intact blocker.

Key, for one query:

- `cells` : the ordered list of block grid cells the segment passes through,
  with the `w.BLOCK_CELL` grid the index already uses.
- `floors` : `floor_a`, `floor_b`.
- `world` : `cover_serial`, `_smoke_epoch`, and a new `_block_gen` counter that
  goes up when the block index is rebuilt for a breach, a crush or a ruin.
- `tank` : `_current_tank_code`, only for queries that reach a vehicle.

Stamp: fold the cell list, in order, into one 64 bit number by
`stamp = (stamp * 1099511628211) ^ cell_id` and mix in the other three parts.
Two men a metre apart, inside the same cells, hit the same stamp and reuse the
answer. That is the win: movement inside a cell costs nothing.

Do not cache across a breach, a crushed cover, a ruin, smoke or a fire epoch.

## 5. How staleness is handled

- Blockers change only when the block index is rebuilt. `_ensure_block_index`
  already detects that. Add `_block_gen += 1` inside the rebuild and put it in
  the key. That covers breaches, crushes, ruins and destroyed buildings.
- Smoke and fire: keep `_smoke_epoch` and `_fire_epoch` in the key as now.
  They are rare enough that dropping the cache on them costs nothing.
- Vehicles that block sight: `_tank_code` in the key, as now.
- Bound: keep the clear at 3500 entries. With cell stamps the hit rate should
  be high enough that the cache stays small.
- The key must not depend on tick number, time, or iteration order. A pure
  memo, or the behaviour proof below means nothing.

## 6. Where to spend the win

Two uses, in this order:

1. The tank optics pass. Same call order, same men, same results, only the
   inner answer comes from the stamp cache.
2. The soldier observer pass (`spot_men`). It is the same shape of question at
   short range, and it already prunes by radius, so it gains less. Try it
   second, on its own measurement.

Do not change reach, conceal factors, spot timers or the order in which men are
tested. This job is a cache, nothing else.

## 7. Risks

- Quantisation drift: a cell stamp must never merge two segments that cross
  different blockers. The cell walk has to cover every cell the segment touches,
  including the corner case where it only touches a cell boundary. If in doubt,
  walk one extra cell on each axis and accept a lower hit rate.
- Any behaviour change at all, even one man spotting one tick earlier, breaks
  the fingerprint and the kill counts. That is the release gate, so the proof
  has to be exact, not close.
- The pass must not take a different number of calls into the cache: the same
  queries in the same order, so a run with the cache off and a run with it on
  see the same sequence.
- Memory: capped at 3500 entries, about the same as today.

## 8. What a behaviour proof has to show

All of this on `cf-next` plus the cache branch, on district, firefight, size
384:

1. Fingerprint and deaths at 1800 ticks, three seeds, equal to the pinned base:
   7711 us 51 ins 165 fp 1438840883, 992 us 113 ins 154 fp 51919902,
   4242 us 92 ins 160 fp 287192861.
   Note: the number the room used to quote, 1970577625, is the tool's default
   240 ticks, which is before any contact and the same on every seed. It cannot
   show that a fight was unchanged. Pin 1800.
2. A spot trace, tick by tick: a debug tool that runs the same three battles
   twice, once with the cache off (`CF_LOS_CACHE=0`) and once with it on, and
   compares, every tick, every soldier's `spot_us` and `spot_ins` and every
   vehicle's, plus every unit's spotted flag. The proof is zero differing ticks,
   not a matching end state.
3. The same spot trace with `CF_LOS_CACHE=0` against `cf-next` 71fb79a, to show
   the cache off path is itself unchanged.
4. Suites on the branch: main 1501, c3 scenario guard 116, frame budget 11,
   army scale 27, all zero failures.
5. The cost, same method as the measure: post-contact mean, worst and over
   count on the three seeds. Target: the spotting tick under 10 ms, and the
   fight mean under 25 ms, with the over count well under 100 of 943.
6. A short note on hit rate: queries, hits and clears per fight, printed once.

Until 1 and 2 both hold, the cache does not ship, however fast it is.

## 9. What was built and what it measured (branch `freebuff/cf-los-cache`)

Built on `cf-next` 71fb79a plus `freebuff/cf-post-contact` a7e5986, in one
branch, behind one switch: `w.los_cell_cache`, off by default, or `CF_LOS_CACHE=1`
in the environment. No merge.

Two keys were tried. The first, in section 4 of this doc, caches the **answer**
keyed on the block cell each end sits in. It is wrong. Two segments can cross the
same cells and meet different blockers, for example a segment that passes around
a small wall part that a second segment hits, both inside one cell. The trace
tool proved it on seed 7711: first contact moved from 28.80 s to 22.80 s, kills
51/165 became 140/162, 1069 of 1800 ticks differed. **Do not build this key.**

The second, shipped here, caches the **blocker list** for the cell rectangle a
segment covers (`_block_candidates_bbox`). Every blocker the segment can meet
sits inside that rectangle, and a blocker that is not met changes no answer, so
the line of sight result is the same. Each blocker is still tested against the
exact segment per query. The proof agrees: on 7711, 992 and 4242 the trace shows
zero differing ticks in 1800 ticks, and the end state is identical on all three
(51/165 fp 1438840883, 113/154 fp 51919902, 92/160 fp 287192861).

Hit rate: 99.8 per cent, about 300,000 answers per fight with only about 550
list builds, because most queries share a cell rectangle with the tank or man
before them.

Cost, same method as section 1, all on one machine in one sitting, 943 ticks
after contact (off and on are the same build, only the switch differs):

| seed | off mean / over 33.33 ms | on mean / over |
|------|--------------------------|----------------|
| 7711 | 32.88 ms / 224 | 33.21 ms / 223 |
| 992  | 33.40 ms / 218 | 33.24 ms / 216 |
| 4242 | 33.82 ms / 221 | 32.78 ms / 217 |

That is inside the run to run noise of about 1 ms, and it is the whole result:
**the cache is exact and it buys nothing.** The block test is not where the tank
optics tick spends its time. The same huge hit rate with no change in cost says
the remaining cost is the spotting pass around the sight test: the squad
culling, the conceal checks, the per man loops and the cost of the call itself,
not the walk over blocking cells.

Note for the room: the off numbers here are 32.9 to 33.8 ms, against 30.5 to
31.5 ms in section 1. Those came from a different run on a different machine, so
do not compare across runs; a switch has to be judged off against on in the same
sitting.

## 10. The gate this branch leaves behind

These stay, whether or not the cache ever ships, because they close a hole in
how the last merges were proved:

- `tests/run_cf_battle_pin_tests.gd`: the 1800 tick gate. Kills on both sides,
  the position fingerprint and contact, three seeds, pinned to 71fb79a. 12
  checks, 0 failures on this branch. `CF_PIN_SEED` runs one seed, so the gate
  can be split across jobs. The 240 tick fingerprint stays as the spawn check,
  as buffy asked; the suite header says why both exist.
- `tools/cf_los_trace.gd`: runs one seed twice, cache off and cache on, and
  compares every soldier's and every vehicle's spotting timers on every tick
  (1800 ticks). Prints the first differing tick with the units that differ.
- `tools/cf_los_bench.gd`: cost of one sight answer inside a real fight.
- `tools/cf_contact_probe.gd` now prints the hit rate line.

Suites on the branch: main 1501/0, C3 scenario guard 116/0, frame budget 11/0,
army scale 27/0, battle pin 12/0.
