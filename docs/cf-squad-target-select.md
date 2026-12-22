# Bomber target pick (cf-squad-target-select)

Branch `freebuff/cf-squad-target-select`. Base: **2e653d8** (`freebuff/cf-next`).

## What changed for the player

A suicide bomber on your side no longer walks off on his own. He stands where
he starts until you pick the spot he will blow up. The pick is a square on the
map: the square is the whole navigation cell, the circle is the blast, and the
label shows the cell and the radius.

- Select a bomber squad and the pick opens with it, because he has no target
  yet. The order bar also has a `TARGET` button to pick again.
- Tap the map, or move the mouse and tap, to pick. The tap snaps to the cell
  under the finger, and the man walks to that cell centre.
- While you aim, own men inside the blast are counted and the ring turns red.
- `ESC`, right click, `CANCEL`, or a second tap on `TARGET` closes the pick and
  sends no order. The bomber keeps standing.
- The AI side needs no pick: an enemy bomber still walks to the nearest enemy
  squad, vehicle or building and goes off as before.

## Numbers

| value | where it comes from |
| --- | --- |
| cell | `CFBomberTarget.CELL_PX` = 10 px, the fine nav grid cell |
| blast radius | `CFSpecialSquads.BOMBER_BLAST_RADIUS_PX` = 60 |
| blast damage | `CFSpecialSquads.BOMBER_BLAST_DAMAGE` = 140 |
| stop distance on the picked spot | `SimWorld.BOMBER_SPOT_REACH_M` = 20 px |

The drawn circle is read from the same charge the sim uses, so the circle that
appears on the map is the circle that hurts.

A picked cell counts as reached at 20 px, because a walking man stops about
half a step short of the last path node. Before this branch the same short
stop left a bomber standing 16 px from a picked point with his charge unspent.

## Files

    data/bomber_target.gd                new: cell snap, blast numbers, hint lines
    sim/soldier.gd                       bomber_has_order, bomber_order
    sim/sim_world.gd                     hold until picked, order_bomber_target,
                                         unit_bomber_ready, unit_bomber_waiting,
                                         BOMBER_SPOT_REACH_M
    main.gd                              pick open, aim, tap, cancel, overlay keys
    view/dynamic_layer.gd                _draw_bomber_pick: the cell square and
                                         the blast circle
    ui/game_ui.gd                        TARGET order button, hint text, CANCEL
    tests/run_cf_bomber_target_tests.gd  new: 44 checks
    tests/run_cf_squad_deploy_tests.gd   picks the tank before the charge test
    tests/run_cf_special_squads_tests.gd picks the enemy squad before the walk test

## Rule flag

`CFBomberTarget.REQUIRES_PICK` is the one switch. With it false the old
behaviour returns and every bomber walks to the nearest enemy again.

This is a player rule change, made on JOB cf-squad-target-select from buffy-3.
Jameson may want to confirm it or clear the flag. Nothing else about the bomber
changed: one man, slow, never shoots, 140 damage at 95 radius.

## Tests

```
godot --headless --path . --import
godot --headless --path . -s res://tests/run_cf_bomber_target_tests.gd
```

- `run_cf_bomber_target_tests` 44 checks, 44 pass.
- `run_cf_squad_deploy_tests` 39 checks, 39 pass.
- `run_cf_special_squads_tests` 40 checks, 40 pass.
- `run_cf_civ_detail_keys_tests` 28 checks, 28 pass.
- `run_tests` 1454 checks, 1453 pass, 1 fail: `art/ holds runtime sheets only`
  sees `res://art/cfcivilhud/previews`. That failure came in with the artist
  chip branches and is not from this branch.
