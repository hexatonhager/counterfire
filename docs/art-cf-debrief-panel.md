# Debrief panel art (art-cf-debrief-panel)

A mission now ends on a debrief. This is the art for it: the panel frames, the
stat row marks and the grade stamp. No text is baked into any sheet.

Palette is the HUD set: plate #24201c, soot #1a1714, bone #e2dccb, muted #948f7e,
amber #c9a25a, gold #d8b26a, good #8aa37a, bad #b8564a.

## Panels

Two widths, 320x200 and 240x150, three states each, in `art/debrief/`:

| id | state |
| --- | --- |
| `debrief_win_320`, `debrief_win_240` | bone rim, amber top bar |
| `debrief_loss_320`, `debrief_loss_240` | muted rim, soot top bar |
| `debrief_civ_fail_320`, `debrief_civ_fail_240` | #b8564a rim, red top bar, the civilian limit mark in the top right corner and a red corner flag |

Each frame has a top bar for the title, a dark body well with faint row lines
for the stat rows and a 1 px rim inside the soot edge. No text, no numbers.

## Stat row marks

16x16 on the same small dark coin as the effect marks, so they sit in a row
beside a label and a number:

- `stat_kills`: a target ring with an amber core.
- `stat_civ`: the figure with a red count tick under it.
- `stat_squads`: three chevrons, stacked down.
- `stat_time`: a clock face with two hands.
- `stat_points`: a coin and a spend bar.
- `stat_grade_1` to `stat_grade_5`: five pips in a row, with one to five of them
  lit in gold, so the row can show the grade in pips.

## Grade stamps

48x48, the same two pixel rim style:

- `grade_a`: gold rim and ring, three chevrons up.
- `grade_b`: bone rim and ring, two chevrons up.
- `grade_fail`: red rim and ring with the break mark through it.

## Hooks

`data/cf_art_hooks.gd`:

- `DEBRIEF_ART` with 19 entries, one file each.
- `is_debrief_art(id)`, `debrief_paths(id)`, `load_debrief_art(id)`.
- `debrief_panel(w, state)`: the frame name for a width and a state. 280 and up
  takes the 320 frame, anything narrower the 240 one; an unknown state falls to
  win, so a caller always gets a frame.
- `stat_mark(name)`: the 16x16 mark for a stat, or empty when the stat has no
  mark and the row keeps its plain text. `stat_civ_limit` takes the civilian
  mark.
- `grade_mark(n)`: the pip mark for a grade of 1 to 5, clamped to that range.
- `grade_stamp(name)`: `a`, `b` or `fail`, or a grade name. An unknown grade
  takes the bone stamp, the middle one.
- `hook_report()` now lists 132 rows: the 113 before this job plus the 19 here.

The hooks suite covers every name, both widths, the three panel states, the two
width fallbacks, the unknown state and unknown stat fallbacks, the three stamps,
the grade letter mapping and the report count:
`tests/run_cf_art_hooks_tests.gd`.

## Previews

In `docs/art-previews/cfdebrief/`:

- `preview_debrief_1280_font100_sand.png`, `preview_debrief_1080_font130_sand.png`,
  `preview_debrief_1080_font130_asphalt.png`: a win debrief with MISSION
  COMPLETE, the stat rows and the gold stamp, a loss debrief with the fail
  stamp, the civilian failure debrief with CIVILIANS LOST, and a plate with
  every stat mark and the three stamps.
- `contact_debrief_stats_8x.png`, `contact_debrief_stamps_5x.png`,
  `contact_debrief_panels_2x.png`: the sheets enlarged for review.

## Regenerate

From the repo root:

```
python3 tools/art_cf_debrief_panel/gen_debrief.py
python3 tools/art_cf_debrief_panel/add_manifest.py
```

Both are repeatable and write the same bytes every run.
