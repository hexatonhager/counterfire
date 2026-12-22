# Counterfire: the trademark mark in visible text

Branch `freebuff/cf-title-tm`, off `origin/main` (70e240a). Jameson's rule: the
trademark mark goes in visible text only.

## One place holds the mark

`ui/cf_title_mark.gd` (class `CFTitleMark`) holds it:

- `TM` is the mark, written as an escape `\u2122`, so no source file holds the
  literal symbol;
- `NAME` is the plain game name, for anything that is not visible words;
- `BRAND` is `NAME + TM`, the brand line;
- helpers build each visible place: `brand()`, `pause_line()`,
  `mission_header()`, `report_header()`.

## Where it shows

- Main menu title: `CFTitleMark.brand()`, both the compact and the full title.
  The title is drawn as text, not as art, so it takes the mark directly.
- Pause header: the clock line reads `COUNTERFIRE(TM)  ·  TACTICAL CLOCK  ·  SINGLE
  PLAYER`.
- Mission select header: `COUNTERFIRE(TM)  ·  MISSIONS  /  CHOOSE ONE`.
- Debrief header: `COUNTERFIRE(TM)  ·  AFTER-ACTION REPORT  /  <report head>`.

Each shows the mark exactly once. The small brand labels on the battle HUD are
not in this job and are left as they are.

## Where it never goes

No package name, node name, file name, folder name, project setting, catalogue
or API string carries the mark. The suite walks every file and folder under
`res://` and fails if it finds the symbol anywhere, by name or in the text.

## Tests

`tests/run_cf_title_tm_tests.gd`: 31 checks, 0 failures. It covers the constant,
the four visible places (each with the mark once), the wiring in
`ui/game_ui.gd`, and the walk of the whole project.

The main suite `tests/run_tests.gd` still passes: 1452 passed, 0 failed.
