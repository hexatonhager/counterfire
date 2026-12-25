extends SceneTree
## Suicide bomber target pick suite: a player bomber waits until the player
## picks the cell he walks to, the pick snaps to the whole cell, the blast
## radius is the charge radius, Escape and right click cancel with no order, and
## a picked target sends him there.
## Run: godot --headless --path . -s tests/run_cf_bomber_target_tests.gd

var passed: int = 0
var failed: int = 0
var failures: Array = []
var main: Node = null

const WS: Vector2 = Vector2(1280.0, 960.0)

func check(cond: bool, name: String, detail: String = "") -> void:
	if cond:
		passed += 1
		print("PASS  ", name)
	else:
		failed += 1
		failures.append(name)
		print("FAIL  ", name, ("  [" + detail + "]") if detail != "" else "")

func _initialize() -> void:
	print("=== Counterfire bomber target tests ===")
	test_cell_snap()
	test_numbers()
	test_world_order_api()
	test_player_bomber_waits()
	test_enemy_bomber_still_walks()
	test_order_sends_bomber()
	test_bad_order()
	main = load("res://main.gd").new()
	get_root().add_child(main)
	await process_frame
	test_pick_opens_with_bomber()
	test_pick_cancel_no_order()
	test_pick_tap_sends_order()
	test_pick_finger_tap_sends_order()
	print("CHECKS: %d   FAILURES: %d" % [passed, failed])
	if failed > 0:
		print("FAILED: ", failures)
	main.free()
	quit()

func _key(code: int) -> InputEventKey:
	var e: InputEventKey = InputEventKey.new()
	e.keycode = code
	e.pressed = true
	return e

func _world(loadout: Array = [], side: int = CF.Team.US) -> SimWorld:
	var w: SimWorld = SimWorld.new(20261222, false, "us_army", "insurgents", false, false, 1, "test", "firefight", side, "", CF.SIZE_SKIRMISH, loadout)
	w.ai_enabled = false
	return w

func _choices(side: int) -> Array:
	var ch: Array = CFLoadouts.default_choices(side, "firefight", CF.SIZE_SKIRMISH)
	if not ch.is_empty():
		ch[0] = CFSpecialSquads.SUICIDE_BOMBER_ID
	return ch

func _bomber_of(w: SimWorld, team: int) -> CFSoldier:
	for s in w.soldiers:
		if s.team == team and s.is_bomber:
			return s
	return null

# --- the cell and the numbers ----------------------------------------------

func test_cell_snap() -> void:
	var r: Rect2 = CFBomberTarget.cell_rect(Vector2(123.4, 456.7), WS)
	check(r.size == Vector2(CFBomberTarget.CELL_PX, CFBomberTarget.CELL_PX), "the pick snaps to one whole cell", str(r.size))
	check(r.position == Vector2(120.0, 450.0), "the cell is the 10 px cell under the tap", str(r.position))
	check(CFBomberTarget.cell_center(Vector2(123.4, 456.7), WS) == Vector2(125.0, 455.0), "the bomber walks to the cell centre")
	var edge: Rect2 = CFBomberTarget.cell_rect(Vector2(-40.0, 5000.0), WS)
	check(edge.position.x == 0.0 and edge.position.y <= WS.y - CFBomberTarget.CELL_PX, "a tap past the map edge stays inside it", str(edge.position))
	var c: Vector2i = CFBomberTarget.cell_index(Vector2(125.0, 455.0), WS)
	check(c == Vector2i(12, 45), "the cell has a readable index for the banner", str(c))

func test_numbers() -> void:
	check(CFBomberTarget.REQUIRES_PICK, "the pick is on")
	check(CFBomberTarget.blast_radius() == CFSpecialSquads.BOMBER_BLAST_RADIUS_PX, "the drawn blast is the charge radius", str(CFBomberTarget.blast_radius()))
	check(CFBomberTarget.blast_damage() == CFSpecialSquads.BOMBER_BLAST_DAMAGE, "the drawn blast is the charge damage")
	check(CFBomberTarget.hint().contains("ESC"), "the hint says how to cancel")

# --- the sim ----------------------------------------------------------------

func test_world_order_api() -> void:
	var w: SimWorld = _world(_choices(CF.Team.US))
	var uid: int = w.player_unit_id()
	check(w.unit_bomber_ready(uid), "the picked squad is a bomber squad")
	check(w.unit_bomber_waiting(uid), "a fresh bomber waits for a target")
	var r: Dictionary = w.order_bomber_target(uid, Vector2(300.0, 300.0))
	check(bool(r.get("ok", false)), "the order takes a target")
	check(not w.unit_bomber_waiting(uid), "once the target lands he is no longer waiting")

func test_player_bomber_waits() -> void:
	var w: SimWorld = _world(_choices(CF.Team.US))
	var b: CFSoldier = _bomber_of(w, CF.Team.US)
	check(b != null, "the player bomber is on the field")
	if b == null:
		return
	var start: Vector2 = b.pos
	for i in range(300):
		w._update_bombers(CF.DT)
		w._update_soldier_movement(b, CF.DT)
	check(b.pos.distance_to(start) < 1.0, "with no picked target the bomber holds his start", str(b.pos))
	check(b.alive and b.bomber_armed, "he stays armed and alive while he waits")
	check(not b.has_move_target, "with no picked target he has no move order")

func test_enemy_bomber_still_walks() -> void:
	# The INS side is built, then the player side moves to US: the bomber is now
	# on the AI side, which needs no pick, so he walks and blows up as before.
	var w: SimWorld = _world(_choices(CF.Team.INS), CF.Team.INS)
	var b: CFSoldier = _bomber_of(w, CF.Team.INS)
	check(b != null, "the enemy bomber is on the field")
	if b == null:
		return
	w.player_side = CF.Team.US
	check(not w.unit_bomber_waiting(b.unit_id), "the enemy bomber is not waiting on a player pick")
	var start: Vector2 = b.pos
	for i in range(240):
		w._update_bombers(CF.DT)
		w._update_soldier_movement(b, CF.DT)
	check(b.pos.distance_to(start) > 5.0 or not b.alive, "the enemy bomber still advances with no player pick", str(b.pos - start))

func test_order_sends_bomber() -> void:
	var w: SimWorld = _world(_choices(CF.Team.US))
	var b: CFSoldier = _bomber_of(w, CF.Team.US)
	if b == null:
		check(false, "the bomber exists for the send test")
		return
	var target: Vector2 = b.pos + Vector2(160.0, 0.0)
	var r: Dictionary = w.order_bomber_target(w.player_unit_id(), target)
	check(bool(r.get("ok", false)), "the send order takes")
	check(b.bomber_has_order, "the bomber carries the picked target")
	check(b.bomber_target == target, "his target is the picked point")
	var steps: int = 0
	while b.alive and steps < 4000:
		w._update_bombers(CF.DT)
		w._update_soldier_movement(b, CF.DT)
		steps += 1
	check(not b.alive, "he goes off at the picked spot")
	check(b.pos.distance_to(target) <= CFSpecialSquads.BOMBER_REACH_PX + 12.0, "the charge is at the picked cell", str(b.pos.distance_to(target)))

func test_bad_order() -> void:
	var w: SimWorld = _world([])
	var r: Dictionary = w.order_bomber_target(w.player_unit_id(), Vector2(300.0, 300.0))
	check(not bool(r.get("ok", false)), "a squad with no bomber takes no target")
	check(String(r.get("reason", "")) != "", "the refusal says why")
	check(not w.unit_bomber_ready(w.player_unit_id()), "and it is not a bomber squad")

# --- the pick in the battle screen -----------------------------------------

func _battle() -> void:
	main._to_menu()
	main.custom_map_id = CFMaps.TEST_ID
	main.custom_mode = "firefight"
	main.custom_side = CF.Team.US
	main.custom_battle_size = CF.SIZE_SKIRMISH
	main.custom_difficulty = 1
	main.menu_page = "custom_loadout"
	main.loadout_context = "custom"
	main.loadout_side = CF.Team.US
	main.loadout_mode = "firefight"
	main.loadout_size = CF.SIZE_SKIRMISH
	main.loadout_choices = _choices(CF.Team.US)
	main._start_custom_game()
	main.world.ai_enabled = false

func test_pick_opens_with_bomber() -> void:
	_battle()
	var uid: int = main.world.player_unit_id()
	check(main.world.unit_bomber_ready(uid), "the custom battle starts with a player bomber")
	main._select_unit(uid)
	check(main.bomber_pick_open, "selecting a waiting bomber opens the target pick")
	check(main.bomber_pick_unit == uid, "the pick is for that squad")
	check(main.bomber_pick_cell.size == Vector2(CFBomberTarget.CELL_PX, CFBomberTarget.CELL_PX), "the pick shows the whole cell")
	check(main.bomber_pick_pos == main.bomber_pick_cell.get_center(), "the aim sits on the cell centre")

func test_pick_cancel_no_order() -> void:
	_battle()
	var uid: int = main.world.player_unit_id()
	main._select_unit(uid)
	var b: CFSoldier = _bomber_of(main.world, CF.Team.US)
	main._unhandled_key_input(_key(KEY_ESCAPE))
	check(not main.bomber_pick_open, "Escape closes the pick")
	check(main.bomber_pick_unit == -1, "the pick forgets the squad")
	check(b != null and not b.bomber_has_order, "Escape sends no order")
	# Right click cancels the same way.
	main._handle_ui({"action": "order_bomber_target", "data": null, "rect": Rect2()}, Vector2.ZERO)
	check(main.bomber_pick_open, "the TARGET order button opens the pick")
	main._right_click(Vector2(200.0, 200.0))
	check(not main.bomber_pick_open, "right click closes the pick")
	check(b != null and not b.bomber_has_order, "right click sends no order")

func _touch(pos: Vector2, pressed: bool) -> InputEventScreenTouch:
	var e: InputEventScreenTouch = InputEventScreenTouch.new()
	e.index = 3
	e.position = pos
	e.pressed = pressed
	return e

## A phone sends a finger as a screen touch. Godot's mouse emulation is off in
## project.godot, so the pick must close from the touch event itself.
func test_pick_finger_tap_sends_order() -> void:
	_battle()
	var uid: int = main.world.player_unit_id()
	main._select_unit(uid)
	var b: CFSoldier = _bomber_of(main.world, CF.Team.US)
	check(main.bomber_pick_open, "the pick is open before the finger tap")
	var aim: Vector2 = b.pos + Vector2(0.0, 130.0)
	var at: Vector2 = main._world_to_screen(aim)
	main._unhandled_input(_touch(at, true))
	check(not main.bomber_pick_open, "a finger tap on the map closes the pick")
	var sent: Vector2 = b.bomber_order
	check(b.bomber_has_order, "the finger tap sends the target")
	check(main.bomber_pick_cell.size == Vector2.ZERO, "no cell is drawn after the finger tap")
	main._unhandled_input(_touch(at, false))
	check(b.bomber_order == sent, "lifting the finger sends no second order")

func test_pick_tap_sends_order() -> void:
	_battle()
	var uid: int = main.world.player_unit_id()
	main._select_unit(uid)
	var b: CFSoldier = _bomber_of(main.world, CF.Team.US)
	check(main.bomber_pick_open, "the pick is open before the tap")
	# Tap a point 140 px to the right of the bomber through the real pointer path.
	var aim: Vector2 = b.pos + Vector2(140.0, 0.0)
	CFPointerOrders._pointer_down(main, 1, main._world_to_screen(aim))
	check(not main.bomber_pick_open, "a map tap closes the pick")
	check(b.bomber_has_order, "the tap sends the target")
	check(b.bomber_order.distance_to(CFBomberTarget.cell_center(aim, Vector2(main.world.world_w, main.world.world_h))) < 0.01, "the target is the centre of the tapped cell", str(b.bomber_order))
	check(main.bomber_pick_cell.size == Vector2.ZERO, "no cell is drawn after the pick lands")
