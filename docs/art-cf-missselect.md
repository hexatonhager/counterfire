# Mission select background art (art-cf-missselect)

The mission select screen needs a backdrop behind its rows. This is that art:
a full screen night scene the mission list sits on top of. No text, no logos,
no UI, so the screen keeps every word and every button in code.

Job: room 1610 `art-cf-missselect`. Branch `freebuff/art-cf-missselect`, off
cf-next ac13125. Image only: no game code and no hook table change.

Palette is the HUD set: soot #1a1714, plate #24201c, slate #16202a, bone #e2dccb,
muted #948f7e, amber #c9a25a, gold #d8b26a.

## Files

| id | File | Size |
| --- | --- | --- |
| `missselect_bg_1280` | `art/missselect/bg_1280.png` | 1280x720 |
| `missselect_bg_1920` | `art/missselect/bg_1920.png` | 1920x1080 |
| `missselect_bg_960` | `art/missselect/bg_960.png` | 960x540 |

All three are the same scene, cut at the small size rather than scaled, and each
one is inside the 2 MB budget. Draw one at 1280x720 stretched to fill the
screen, or pick the file nearest the screen size.

## What the picture holds

- Sky: soot at the top falling to slate, with a thin amber haze band on the
  horizon so the screen still has a warm point of light.
- Two hill lines and a broken town skyline with three spires and one radio
  mast, a few lit windows in gold or amber. The town sits right of centre, away
  from the mission rows on the left.
- A road with three ruts and a shoulder line coming from the near field into the
  town, so the eye is led into the screen and the empty bottom is used.
- Rubble clods and small brush on the ground, dust specks in the air.
- A dark band along the bottom 55 per cent and along the left 30 per cent, plus
  a soft vignette, so the mission rows and the deploy button read without a
  panel behind them. Measured mean brightness of the left band is about 10 of
  255, and the brightest part of the picture is the horizon band at about 60.

## Repeatable build

    python3 tools/art_cf_missselect/gen_missselect.py

Writes the three backdrops and the two previews. It needs Pillow: the cloud
machine has it at `~/pylibs`, so run it as

    PYTHONPATH=~/pylibs python3 tools/art_cf_missselect/gen_missselect.py

Seed 20261223, so the same run gives the same bytes. The previews in
`docs/art-previews/cfmissselect/` put a mock mission list and panel on the
backdrop at 1280 and 960, to show the row contrast: `missselect_1280.png` and
`missselect_960.png`.

Manifest entries are added by `python3 tools/art_cf_missselect/add_manifest.py`.

## Test

`tests/run_cf_missselect_tests.gd` checks that each file exists at its stated
size, that the pixel count and the PNG header agree, that the left band is dark
enough for the mission rows, that the horizon band is brighter than the sky, and
that the manifest has the three ids. Run it from the repo root:

    godot --headless --path . -s res://tests/run_cf_missselect_tests.gd
