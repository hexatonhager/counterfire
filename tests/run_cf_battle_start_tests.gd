extends SceneTree
## One battle start suite: the picker confirm on the last row and the START
## button can both land in the same frame, and a held key can repeat, but the
## battle starts once and no second scene load runs. The guard clears on a new
## picker open.
## Run: godot --headless --path . -s tests/run_cf_battle_start_tests.gd

var passed: int = 0
var failed: int = 0
var failures: Array = []

func check(cond: bool, name: String, detail: String = "") -> void:
	if cond:
		passed += 1
		print("PASS  ", name)
	else:
		failed += 1
		failures.append(name)
		print("FAIL  ", name, ("  [" + detail + "]") if detail != "" else "")

func _initialize() -> void:
	print("=== Counterfire one battle start tests ===")
	test_guard_unit()
	test_confirm_and_start_same_frame()
	test_start_twice_same_frame()
	test_key_repeat()
	test_guard_clears_on_new_open()
	test_start_after_battle()
	print("CHECKS: %d   FAILURES: %d" % [passed, failed])
	if failed > 0:
		print("FAILED: ", failures)
	quit()

func _key(code: int, pressed: bool = true, echo: bool = false) -> InputEventKey:
	var e: InputEventKey = InputEventKey.new()
	e.keycode = code
	e.pressed = pressed
	e.echo = echo
	return e

## A menu main node with the Custom Game force picker open on the last row.
func _picker_main() -> Node:
	var m: Node = load("res://main.gd").new()
	m.shot_mode = true
	m._to_menu()
	m.custom_map_id = CFMaps.TEST_ID
	m.custom_mode = "firefight"
	m.custom_side = CF.Team.US
	m.custom_battle_size = CF.SIZE_GRAND
	m._open_loadout("custom")
	m.loadout_slot_index = m.loadout_slots.size() - 1
	return m

func _start_button() -> Dictionary:
	return {"action": "custom_start", "data": null, "rect": Rect2()}

# --- the guard on its own ---------------------------------------------------

func test_guard_unit() -> void:
	var g: CFBattleStartGuard = CFBattleStartGuard.new()
	check(g.starts == 0 and not g.is_taken(), "a new guard has taken no start")
	check(g.take(), "the first start request is taken")
	check(not g.take(), "a second start request in the same frame is dropped")
	check(g.starts == 1, "the guard counts one start", str(g.starts))
	g.arm()
	check(not g.is_taken(), "arming the guard clears the old start")
	check(g.take(), "the guard takes the start after it is armed")
	check(g.starts == 2, "the guard counts the second start", str(g.starts))

# --- the same-frame races ---------------------------------------------------

func test_confirm_and_start_same_frame() -> void:
	var m: Node = _picker_main()
	var last: int = m.loadout_slots.size() - 1
	check(m.loadout_slot_index == last, "the picker sits on the last row", str(m.loadout_slot_index))
	# Same frame: the START button first, then the key confirm on the last row.
	m._handle_ui(_start_button(), Vector2.ZERO)
	m._picker_input(_key(KEY_ENTER))
	check(m.screen == "battle", "the battle starts", String(m.screen))
	check(m.battle_start_guard.starts == 1, "START and confirm in one frame start the battle once", str(m.battle_start_guard.starts))
	m.free()

func test_start_twice_same_frame() -> void:
	var m: Node = _picker_main()
	m._handle_ui(_start_button(), Vector2.ZERO)
	m._handle_ui(_start_button(), Vector2.ZERO)
	check(m.battle_start_guard.starts == 1, "two START presses in one frame start the battle once", str(m.battle_start_guard.starts))
	check(m.screen == "battle", "the second START press leaves the battle as it is", String(m.screen))
	m.free()

func test_key_repeat() -> void:
	var m: Node = _picker_main()
	var used: bool = m._picker_input(_key(KEY_ENTER, true, true))
	check(not used, "a repeated key press is ignored by the picker")
	check(m.screen == "menu" and m.battle_start_guard.starts == 0, "a repeated key does not start the battle", String(m.screen))
	m.free()

func test_guard_clears_on_new_open() -> void:
	var m: Node = _picker_main()
	check(m.battle_start_guard.starts == 0, "opening the picker starts with a clear guard")
	m._handle_ui(_start_button(), Vector2.ZERO)
	check(m.battle_start_guard.starts == 1, "the first battle starts", str(m.battle_start_guard.starts))
	# Back to the menu and open the picker again.
	m._to_menu()
	check(not m.battle_start_guard.is_taken(), "a new menu visit clears the guard")
	m._open_loadout("custom")
	check(not m.battle_start_guard.is_taken(), "a new picker open clears the guard")
	m.loadout_slot_index = m.loadout_slots.size() - 1
	m._handle_ui(_start_button(), Vector2.ZERO)
	check(m.battle_start_guard.starts == 2, "the next battle starts after a new picker open", str(m.battle_start_guard.starts))
	m.free()

func test_start_after_battle() -> void:
	var m: Node = _picker_main()
	m._handle_ui(_start_button(), Vector2.ZERO)
	var world_id: int = m.world.get_instance_id() if m.world != null else 0
	m._handle_ui(_start_button(), Vector2.ZERO)
	var world_after: int = m.world.get_instance_id() if m.world != null else 0
	check(m.battle_start_guard.starts == 1, "a late START press does not start again", str(m.battle_start_guard.starts))
	check(world_id != 0 and world_id == world_after, "no second battle world is made", str(world_id) + " to " + str(world_after))
	m.free()
