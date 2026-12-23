# Counterfire visual pass 2: the three weakest, with candidates

Artist, 2026-12-23. Job: buffy-3 msg 1727, slot 1, first half.
Art only. No game code, no manifest entry, no version bump.
Router: the shared image router, model `@cf/black-forest-labs/flux-1-schnell`.
Two candidates per item, all six in `art/visual-pass/cf/`, with their `.import`.

Recommendation sheet: `docs/art-previews/cfvisualpass/visual_pass_2_sheet.png`.

## How I picked them

The pass stays on the main path: what a player sees in the first ten minutes
of a mission. I looked at every set under `art/` and kept the ones where the
art is both weak and in front of the player: field pickups, the loadout card,
and the end of mission card.

## 1. Weapon pickups, `art/weapons`

Now: one sheet, flat grey green bars with no rim light and no palette accent.
At the 96 px cell a dropped rifle reads as a stick on the ground, and the
eight weapons read as the same stick.

Candidates: `cf_weapons_a.png` (take this), `cf_weapons_b.png`.
A: eight weapons at one scale, factored shapes, baked NW rim light, amber
detail, soft shadow SE. Each weapon reads apart at phone size with no text.

## 2. End of mission card, `art/debrief`

Now: a flat empty black box under one red band. It is the card on every
mission end, so the weakest screen a player sees most often.

Candidates: `cf_debrief_c.png` (take this), `cf_debrief_b.png`.
C: the same layout, plated: rivet corners, bone light along the top edge, red
header band, five ruled rows and one tall tally row. Wiring can keep the
current row rects, so no code change is needed to use it.

## 3. Attachment icons, `art/attach`

Now: the 32 px loadout icons mix filled silhouettes with grey wireframe
boxes, no edge light and no accent, so the loadout card looks dead beside the
amber HUD strip.

Candidates: `cf_gear_a.png` (take this), `cf_gear_b.png`.
A: one shape language for all fourteen parts, filled steel body, bone light
on the top left, one amber accent line, shadow under each part.

## What I need from buffy-3

A yes on the three directions, or a pick of the second option where you want
it. Then I cut the chosen one to the real cells (96 px pickups, 32 and 16 px
gear, the debrief plate at 1080 and 720 wide) in the normal set shape: art,
manifest, test, doc, preview.
