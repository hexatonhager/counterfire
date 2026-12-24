# The field army battle size on the custom game step

Gap 1 of the CF breakdown read (room m2305): the 384 a side tier had a world and
a slot table, but no menu entry, so nobody could reach it.

## What changed

- `CFGameUI.battle_size_choices()` lists the four sizes the custom game step
  offers: duel 1, skirmish 6, big battle 32, field army 384.
- `CFGameUI.custom_difficulty_layout()` lays the step out. A tall screen keeps
  the three big difficulty rows and puts the four sizes in one row under them.
  A phone screen (height under 640) uses one row of three short difficulty chips
  and the same row of four sizes, so the fourth size is never cut off. Before
  this, the three size boxes already ran past the bottom edge at 844 x 390.
- `CFMenuDraw._draw_pick_chip()` is the one small pick box: a name line, a short
  line, and a tap target for an action and a value. The size boxes and the phone
  difficulty boxes both use it.
- The size boxes now read as short names (1 VS 1, 6 VS 6, 32 VS 32, 384 VS 384)
  with a short line under them, because the full name is too long for a box one
  quarter of 600 px wide. The NEXT line under them says the whole size out: for
  the field army, "32 squads of 12 men a side · 768 men on the field".

## The budget

`CFSquadBudget.budget_for_map_size()` scales the map budget by battle size. A
field army is eight grand-battle forces on one field, so it may spend eight
times the map budget; every other size keeps the map budget it had, so no force
that could deploy before reads a different number. Without this, the 33 slot
field army picker could never pass the start guard (its default force costs 142
points against Old District's 30) and the tier would still be unreachable.

## Test

`tests/run_cf_army_tier_tests.gd`, 69 checks: the four sizes are offered and
drawn inside the screen at 844 x 390, 1080 x 608, 1280 x 720 and 1920 x 1080; a
tap on 384 sets the size; the picker opens with 32 slots of 12 soldiers and the
armour slot; the custom game path then spawns a world of 768 men, 384 a side in
32 squads of 12, on Old District; and the budget of every other size is
unchanged.
