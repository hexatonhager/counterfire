# Wounded and aid art

Art for the wounded-and-aid part of a Counterfire fight: a man down, the crawl
back to cover, the buddy who comes for him, the marker that says "this one is
still alive", and the marks the ground keeps after the fight.

Job: room 1383 `art-cf-wounded-aid`. Branch `freebuff/art-cf-wounded-aid`, off
cf-next.

## What is in the set

All sheets are strips: frame `n` starts at column `n`, one row. Sizes are art
pixels. The rig is the soldier cell used by the actors: 96x96, ground point at
the feet.

| Sheet | File | Cell | Frames | fps | Anchor | Reads as |
|---|---|---|---|---|---|---|
| Downed | `art/wounded/wounded_downed.png` | 96x96 | 2 | 1.5 loop | (48, 72) | He lies on his side, knees bent, one arm out. The chest and head lift one pixel on frame 2: slow breathing, readable at phone size. |
| Crawl | `art/wounded/wounded_crawl.png` | 96x96 | 4 | 6 loop | (48, 72) | On his belly, facing east, pulling with one arm, the other tucked under the chest. The trailing shin is bandaged and the legs leave a faded smear behind. |
| Buddy aid | `art/wounded/wounded_buddy_aid.png` | 192x96 | 4 | 4, no loop | (144, 72) | Both men in one cell: the helper kneels at the left, the wounded man lies at the right, head east. Frame 1 he reaches, frame 2 he presses the pad on, frame 3 he wraps the chest, frame 4 he pulls back with the knot tied. |
| Aid marker | `art/wounded/aid_marker.png` | 24x24 | 2 | 2 loop | (12, 22) | A small amber plate with a bone cross and a stem under it, 1 px bob. Hard edge, dithered rim, no glow, so it sits above a man without hiding the fight around him. |
| Blood decal, small | `art/wounded/blood_decal_small.png` | 24x16 | 1 | - | centre | Faded pool, 3 satellite blots, a few droplets. |
| Blood decal, medium | `art/wounded/blood_decal_medium.png` | 40x24 | 1 | - | centre | Same build, wider, more spatter. |
| Blood decal, large | `art/wounded/blood_decal_large.png` | 64x40 | 1 | - | centre | The big one, for where a man stayed down a while. |

The decals are drawn at about 40 per cent alpha in the faded blood tone, so a
mark stays on the ground after the fight without shouting over the terrain.

## Where each is used

- **Downed**: a soldier in the downed state who is not crawling yet. 2 frames at
  1.5 fps is a breath every 1.3 s. Draw under the aid marker, over the decal.
- **Crawl**: a downed soldier who moves. 4 frames at 6 fps matches the actor
  crawl speed (the prone actor sheets read crawl at 8 fps; this is the slower
  wounded drag, so use it only for a man who is hit).
- **Buddy aid**: one draw call for both men while an aid action runs. Do not
  draw the helper and the wounded man as two actors on top of it. The wounded
  man's ground point in the cell is (144, 72); the helper stands 96 art px to
  his left, which is `CFArtHooks.AID_PAIR_SPREAD`.
- **Aid marker**: above the wounded man while he can still be saved. Place it
  with `CFArtHooks.aid_marker_rect(ground, zoom)`: the tip lands 30 art px above
  his ground point and the plate sits over that, centred.
- **Blood decal**: on the ground layer, under the actors. Pick one with
  `CFArtHooks.blood_decal_for("small" | "medium" | "large")`. Small for a man
  hit once and moved, medium for a man who went down, large for a long aid or a
  fatality. Draw it once, keep it for the rest of the match.

## Hooks

`data/cf_art_hooks.gd`:

- `WOUNDED_AID_ART` names every sheet, `WOUNDED_AID_CELL` its cell size.
- `is_wounded_aid(id)`, `wounded_aid_paths(id)`, `load_wounded_aid(id)`.
- `blood_decal_for(size_name)` maps a size word to a decal. An unknown word gives
  the small decal.
- `AID_MARKER_LIFT` (30 art px) and `aid_marker_rect(ground, zoom)` place the
  marker; `AID_PAIR_SPREAD` (96 art px) is the gap between the two men in the
  pair sheet.
- The sheets also have manifest entries in `art/manifest.json`, so
  `CFArt.fx_frame(id, frame)` reads them like any other effect sheet.

`load_wounded_aid` returns null when the sheets are not on the branch. The view
falls back to the actor sheets' own `wounded_idle` and `wounded_crawl` frames,
which already exist on every prone soldier sheet.

## Palette

Sampled from `art/sprites/actors/us_army/usa_rifleman` and the game UI, so a
soldier in this set reads as the same army as the actor sprites:

- uniform `#7a7158`, lit `#948a6c`, shade `#5b5340`
- helmet `#8a8168`, lit `#a2997e`, rim `#1a1714`
- boots `#2a241d`, skin `#9c7e62`
- bandage `#e2dccb`, shade `#b9b3a2`
- blood `#7d2a26`, dark `#5a2220`, faded ground mark `#59342f`
- marker amber `#c9a25a`, shade `#9a7b44`

Outlines are the soot `#1a1714`, one to two pixels. No gradients: rims are
dithered, colour is flat.

## Rebuild

```
python3 tools/art_cf_wounded_aid/gen_wounded.py
```

It writes the seven sheets, the two contact previews in
`docs/art-previews/cfwoundedaid/`, and nothing else. It is seeded, so the same
sheet comes out every run.

## Previews

- `docs/art-previews/cfwoundedaid/contact_wounded_aid.png` (3x, on asphalt)
- `docs/art-previews/cfwoundedaid/contact_wounded_aid_6x.png` (6x, for pixel
  review)

## Tests

`tests/run_cf_art_hooks_tests.gd`, `test_wounded_aid_hooks`: the seven hooks
exist, name their sheet and load it; frame counts and cell sizes read from the
manifest; the fourth crawl frame starts at column 3; the pair cell is 192 wide
with the wounded man's anchor; decal size mapping; the marker rect keeps its
lift and centring at zoom 1 and 3. The hook report is now 19 rows.

Run on this branch: art hooks **218 checks, 0 failures**; main suite **1454
passed, 0 failed**.
