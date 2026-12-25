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
times the map budget; every other size keeps the map budget it had. Without
this, the 33 slot field army picker could never pass the start guard (its
default force costs 142 points against Old District's 30) and the tier would
still be unreachable.

### One budget, and why it cannot be lower

`CFSquadBudget.battle_budget(map_id, size, mode)` is the only budget any caller
reads now: the picker, the briefing and the simulation. It is the map budget for
the size, but never less than the fixed slots of that size cost with the force
they start with, so a player who never opens a row can always deploy. The floor
lifts the Test map at 32 a side from 24 to 30, because its default force costs
30. `CFMaps.battle_map_id(map_id, size)` is the one map resolver the picker, the
briefing, the start guard and the simulation use: the Test map at 32 a side or
bigger moves to Old District, so the picker, the briefing and the battle all
read 240 at field army.

Grand Citadel at a field army is 48 x 8 = 384 points. The numbers behind it: one
12 man rifle slot costs 4 points, and a US field army has 33 slots: 32 squad
slots plus the armour slot. A rifle squad fits the 32 squad slots, so 32 rifle
squads cost 128. The 33rd slot is the armour slot, with no rifle option, and its
cheapest kind, light armour, costs 7. The default force is 32 rifle squads plus
the armoured column at 14, which is 142. The cheapest force that fills all 33
slots is 103: 32 suicide bomber squads at 3 points and light armour at 7. So 142
is the lowest budget that keeps the fixed slots legal, and 384 pays it with room
for a heavier force.

Before this, `ui/cf_menu_draw.gd` and `sim/sim_world.gd` read the map budget with
no size, so the screen showed `POINTS 142 OF 48` on a field army and every row
read OVER BUDGET, and the AI side of a field army battle was built against 48
points: twelve squads instead of the whole force.

### The row list on a phone

A field army force is 33 rows and the narrowest phone the game supports shows 5
of them. A finger drag, the mouse wheel and the pad all move the window, and the
focused row comes along when a drag would leave it outside. The detail panel and
the bottom buttons never move.

## Test

`tests/run_cf_army_tier_tests.gd`, 69 checks: the four sizes are offered and
drawn inside the screen at 844 x 390, 1080 x 608, 1280 x 720 and 1920 x 1080; a
tap on 384 sets the size; the picker opens with 32 slots of 12 soldiers and the
armour slot; the custom game path then spawns a world of 768 men, 384 a side in
32 squads of 12, on Old District; and every other size keeps its map budget,
except the Test map at 32 a side, where the floor lifts 24 to 30.
