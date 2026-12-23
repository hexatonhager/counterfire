# Counterfire civilian warning wire (cf-civwarn-wire)

Branch `freebuff/cf-civwarn-wire`, off `cf-next` 3e5a177 with the artist's
`freebuff/art-cf-civwarn` 10e69a0 merged. Art only before this branch: the
mission drew no band and no stamp.

## What is wired

`ui/cf_civwarn.gd` (class `CFCivWarn`) draws three pieces from
`art/cfcivwarn/`:

1. **The brief band, lost state.** A strip under the top bar, 24 px from the
   left edge, up to 640 wide and 72 tall. It comes up for four seconds after a
   civilian is lost, with the lost mark, the line and the count. It reads the
   same four second hold the civilian chip in the top bar uses
   (`CFCivHud.lost_left`), so the chip and the band start and end together.
2. **The brief band, limit state.** The same strip in the fail red with three
   amber ticks, held while the mission sits one loss below its limit. While it
   holds, the danger hatch tiles over the play area at low alpha.
3. **The failure stamp.** A 512 by 160 stamp over the play area once the limit
   is passed, turned 4 degrees, with the mission's own word drawn inside it and
   a 40 px inset from the rim. The word comes from `CFCivWarn.stamp_word()`:
   the last word of `CFCivFail.TITLE` unless a mission sets
   `CFCivWarn.word_override`.

No file in the art set carries text. The band line, the counts and the stamp
word are drawn in game code.

The band sits on a clear line at 104 px so it never covers the transient banner
strip at 56 to 98. The stamp is drawn before the fail plate, so the plate lands
on top of it.

## Flags

- `CFCivWarn.use_art` draws both band states. Off draws no band, and the
  existing civilian fail banner is the only alert.
- `CFCivWarn.art_stamp` draws the stamp. Off keeps the plate alone.

Both default to true. A pad run can put the old path back with one line, the
same way `CFEndcard.use_art` works.

## Where it draws

- `CFGameUI._draw`, battle screen: `_draw_civ_warn(w, h)` before the banner.
- `CFGameUI._draw_civ_fail_plate` and `CFGameUI._draw_civ_fail`: the stamp,
  then the existing plate from `CFArtHooks.draw_fail_plate`.

Every piece is behind the existing civilian checks: a mission with no
civilians shows none of this.

## Previews

Headless composites from the real sheets and the real `CFCivWarn` rects:

    docs/art-previews/cfcivwarn/wire_1280x720_lost.png
    docs/art-previews/cfcivwarn/wire_1280x720_limit.png
    docs/art-previews/cfcivwarn/wire_1280x720_stamp.png
    docs/art-previews/cfcivwarn/wire_1080x608_lost.png
    docs/art-previews/cfcivwarn/wire_1080x608_limit.png
    docs/art-previews/cfcivwarn/wire_1080x608_stamp.png

The composites carry no text, so they prove where each piece lands and nothing
more. A pad run is the proof: it shows the band words fitting at both layouts,
the band coming up on a real civilian loss, the limit state holding, and the
stamp word inside its rim.

## Tests

    godot --headless --path . -s tests/run_cf_civwarn_wire_tests.gd

It proves every sheet loads, both states pick the right band and mark, the
state table is right, the band and the stamp stay inside both viewports and
clear the banner strip, the stamp keeps its turn and inset, the word comes from
the game's own fail title, the flags default on, the screen calls the new path,
both previews sets are on the branch, and this doc names both flags.

## Not touched

No sim code, no saving, no save format, no player rules, no version bump, no
APK. The band reads the sim counts and the chip hold, and draws.
