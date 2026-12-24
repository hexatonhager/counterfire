extends SceneTree
## Force picker input suite: the picker works with keys, a pad and the left
## stick, opens on the squad already picked, remembers the choice and backs out
## without losing it. Plus the row fit at 1280, 1080 and phone wide.
## Run: godot --headless --path . -s tests/run_cf_picker_input_tests.gd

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
	print("=== Counterfire force picker input tests ===")
	test_key_mapping()
	test_pad_mapping()
	test_stick_mapping()
	test_wrap()
	test_picker_rows()
	test_keyboard_path()
	test_pad_path()
	test_stick_path()
	test_mouse_path()
	test_touch_drag_path()
	test_wheel_path()
	test_remembered_choice()
	test_back_out()
	test_fit()
	print("CHECKS: %d   FAILURES: %d" % [passed, failed])
	if failed > 0:
		print("FAILED: ", failures)
	quit()

func _key(code: int, pressed: bool = true) -> InputEventKey:
	var e: InputEventKey = InputEventKey.new()
	e.keycode = code
	e.pressed = pressed
	return e

func _pad(button: int, pressed: bool = true) -> InputEventJoypadButton:
	var e: InputEventJoypadButton = InputEventJoypadButton.new()
	e.button_index = button
	e.pressed = pressed
	return e

func _stick(axis: int, value: float) -> InputEventJoypadMotion:
	var e: InputEventJoypadMotion = InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = value
	return e

## A menu main node with the Custom Game force picker open.
func _picker_main() -> Node:
	var m: Node = load("res://main.gd").new()
	m.shot_mode = true
	m._to_menu()
	m.custom_map_id = CFMaps.TEST_ID
	m.custom_mode = "firefight"
	m.custom_side = CF.Team.US
	m.custom_battle_size = CF.SIZE_GRAND
	# The picker opens from the briefing, where START is pressed.
	m.menu_page = "custom_briefing"
	m._open_loadout("custom")
	return m

# --- what each input asks for -----------------------------------------------

func test_key_mapping() -> void:
	check(CFLoadoutNav.action_for(_key(KEY_UP)) == "up", "arrow up moves the focus up")
	check(CFLoadoutNav.action_for(_key(KEY_DOWN)) == "down", "arrow down moves the focus down")
	check(CFLoadoutNav.action_for(_key(KEY_LEFT)) == "left", "arrow left changes the squad")
	check(CFLoadoutNav.action_for(_key(KEY_RIGHT)) == "right", "arrow right changes the squad")
	check(CFLoadoutNav.action_for(_key(KEY_ENTER)) == "confirm", "Enter confirms")
	check(CFLoadoutNav.action_for(_key(KEY_ESCAPE)) == "back", "Escape backs out")
	check(CFLoadoutNav.action_for(_key(KEY_W)) == "up" and CFLoadoutNav.action_for(_key(KEY_S)) == "down", "W and S also move the focus")
	check(CFLoadoutNav.action_for(_key(KEY_A)) == "left" and CFLoadoutNav.action_for(_key(KEY_D)) == "right", "A and D also change the squad")
	check(CFLoadoutNav.action_for(_key(KEY_UP, false)) == "", "a released key does nothing")
	check(CFLoadoutNav.action_for(_key(KEY_Q)) == "", "a key the picker does not use does nothing")

func test_pad_mapping() -> void:
	check(CFLoadoutNav.action_for(_pad(JOY_BUTTON_DPAD_UP)) == "up", "d-pad up moves the focus up")
	check(CFLoadoutNav.action_for(_pad(JOY_BUTTON_DPAD_DOWN)) == "down", "d-pad down moves the focus down")
	check(CFLoadoutNav.action_for(_pad(JOY_BUTTON_DPAD_LEFT)) == "left", "d-pad left changes the squad")
	check(CFLoadoutNav.action_for(_pad(JOY_BUTTON_DPAD_RIGHT)) == "right", "d-pad right changes the squad")
	check(CFLoadoutNav.action_for(_pad(JOY_BUTTON_A)) == "confirm", "pad A confirms")
	check(CFLoadoutNav.action_for(_pad(JOY_BUTTON_B)) == "back", "pad B backs out")
	check(CFLoadoutNav.action_for(_pad(JOY_BUTTON_A, false)) == "", "a released pad button does nothing")

func test_stick_mapping() -> void:
	check(CFLoadoutNav.action_for(_stick(JOY_AXIS_LEFT_Y, -0.9)) == "up", "left stick up moves the focus up")
	check(CFLoadoutNav.action_for(_stick(JOY_AXIS_LEFT_Y, 0.9)) == "down", "left stick down moves the focus down")
	check(CFLoadoutNav.action_for(_stick(JOY_AXIS_LEFT_X, -0.9)) == "left", "left stick left changes the squad")
	check(CFLoadoutNav.action_for(_stick(JOY_AXIS_LEFT_X, 0.9)) == "right", "left stick right changes the squad")
	check(CFLoadoutNav.action_for(_stick(JOY_AXIS_LEFT_Y, 0.2)) == "", "a small stick move is inside the deadzone")
	check(CFLoadoutNav.action_for(_stick(JOY_AXIS_TRIGGER_LEFT, 0.9)) == "", "a stick the picker does not use does nothing")

func test_wrap() -> void:
	check(CFLoadoutNav.step(0, -1, 4) == 3, "focus wraps from the top row to the last row")
	check(CFLoadoutNav.step(3, 1, 4) == 0, "focus wraps from the last row to the top row")
	check(CFLoadoutNav.step(1, 1, 4) == 2, "focus moves down one row")
	check(CFLoadoutNav.step(0, -1, 0) == 0, "no rows means row 0")
	check(CFLoadoutNav.starts_battle(3, 4) and not CFLoadoutNav.starts_battle(2, 4), "confirm on the last row takes the force into battle")
	check(not CFLoadoutNav.starts_battle(0, 0), "confirm with no rows does not start a battle")

# --- the picker on a real menu ----------------------------------------------

func test_picker_rows() -> void:
	var m: Node = _picker_main()
	check(m.menu_page == "custom_loadout", "the custom game opens the force picker")
	check(m.loadout_slots.size() >= 2, "the picker has more than one row", str(m.loadout_slots.size()))
	check(m.loadout_slot_index == 0, "the picker opens on the first row for a new force")
	check(m.loadout_choices.size() == m.loadout_slots.size(), "every row carries the squad already picked")
	for i in range(m.loadout_slots.size()):
		var opts: Array = (m.loadout_slots[i] as Dictionary)["options"]
		var found: bool = false
		for op in opts:
			if String((op as Dictionary)["id"]) == String(m.loadout_choices[i]):
				found = true
		check(found, "row %d shows a squad from its own list" % (i + 1))
	m.free()

# --- one test per input path ------------------------------------------------

func test_keyboard_path() -> void:
	var m: Node = _picker_main()
	var last: int = m.loadout_slots.size() - 1
	check(m._picker_input(_key(KEY_DOWN)) and m.loadout_slot_index == 1, "arrow down moves the picker focus down a row")
	check(m._picker_input(_key(KEY_UP)) and m.loadout_slot_index == 0, "arrow up moves the picker focus up a row")
	check(m._picker_input(_key(KEY_UP)) and m.loadout_slot_index == last, "arrow up from the top row wraps to the last row")
	check(m._picker_input(_key(KEY_DOWN)) and m.loadout_slot_index == 0, "arrow down from the last row wraps to the top row")
	var before: String = String(m.loadout_choices[0])
	check(m._picker_input(_key(KEY_RIGHT)), "arrow right is taken by the picker")
	check(String(m.loadout_choices[0]) != before, "arrow right changes the squad on the focused row", before + " to " + String(m.loadout_choices[0]))
	check(m.loadout_slot_index == 0, "changing the squad keeps the focus on that row")
	var after: String = String(m.loadout_choices[0])
	check(m._picker_input(_key(KEY_LEFT)), "arrow left is taken by the picker")
	check(String(m.loadout_choices[0]) != after, "arrow left changes the squad the other way")
	# Keys are ignored off the picker.
	m.menu_page = "main"
	check(not m._picker_input(_key(KEY_DOWN)), "keys do nothing outside the picker")
	m.free()

func test_pad_path() -> void:
	var m: Node = _picker_main()
	check(m._picker_input(_pad(JOY_BUTTON_DPAD_DOWN)) and m.loadout_slot_index == 1, "d-pad down moves the focus")
	check(m._picker_input(_pad(JOY_BUTTON_DPAD_UP)) and m.loadout_slot_index == 0, "d-pad up moves the focus back")
	var before: String = String(m.loadout_choices[0])
	check(m._picker_input(_pad(JOY_BUTTON_DPAD_RIGHT)) and String(m.loadout_choices[0]) != before, "d-pad right changes the squad")
	# Pad A on the last row takes the force into the battle with no mouse.
	m.loadout_slot_index = m.loadout_slots.size() - 1
	var picks: Array = m.loadout_choices.duplicate()
	check(m._picker_input(_pad(JOY_BUTTON_A)), "pad A on the last row is taken by the picker")
	check(m.screen == "battle", "pad A on the last row starts the battle", String(m.screen))
	check(m.battle_loadout.size() == picks.size(), "the battle takes the squads the picker showed")
	m.free()

func test_stick_path() -> void:
	var m: Node = _picker_main()
	check(m._picker_input(_stick(JOY_AXIS_LEFT_Y, 0.9)) and m.loadout_slot_index == 1, "left stick down moves the focus")
	# Holding the stick gives one step, not a run of them.
	check(not m._picker_input(_stick(JOY_AXIS_LEFT_Y, 0.9)), "a held stick does not repeat the step")
	check(m.loadout_slot_index == 1, "the held stick left the focus where it was")
	check(not m._picker_input(_stick(JOY_AXIS_LEFT_Y, 0.1)), "the stick centring is not a step")
	check(m._picker_input(_stick(JOY_AXIS_LEFT_Y, 0.9)) and m.loadout_slot_index == 2, "the stick steps again after it centres")
	check(not m._picker_input(_stick(JOY_AXIS_LEFT_Y, 0.0)), "a centred stick does nothing")
	m._picker_input(_stick(JOY_AXIS_LEFT_Y, 0.0))
	check(m._picker_input(_stick(JOY_AXIS_LEFT_Y, -0.9)) and m.loadout_slot_index == 1, "left stick up moves the focus back")
	var before: String = String(m.loadout_choices[1])
	m._picker_input(_stick(JOY_AXIS_LEFT_X, 0.0))
	check(m._picker_input(_stick(JOY_AXIS_LEFT_X, 0.9)) and String(m.loadout_choices[1]) != before, "left stick right changes the squad")
	m.free()

func test_mouse_path() -> void:
	var m: Node = _picker_main()
	m.loadout_slot_index = 0
	m._handle_ui({"action": "loadout_slot", "data": 2, "rect": Rect2()}, Vector2.ZERO)
	check(m.loadout_slot_index == 2, "a click on a row moves the focus to that row")
	check(m.loadout_last_index == 2, "a click also remembers the row")
	m._handle_ui({"action": "loadout_step", "data": [2, 1], "rect": Rect2()}, Vector2.ZERO)
	check(m.loadout_slot_index == 2, "the arrows keep the focus on the row")
	# A key step after a click carries on from the clicked row.
	check(m._picker_input(_key(KEY_DOWN)) and m.loadout_slot_index == 3, "the keyboard carries on from the row the mouse picked")
	m.free()

func test_remembered_choice() -> void:
	var m: Node = _picker_main()
	m._handle_ui({"action": "loadout_step", "data": [0, 1], "rect": Rect2()}, Vector2.ZERO)
	var picked: String = String(m.loadout_choices[0])
	m._handle_ui({"action": "loadout_slot", "data": 1, "rect": Rect2()}, Vector2.ZERO)
	check(m.loadout_dirty, "a changed squad marks the force as changed in this session")
	# Back out and open the picker again in the same pre-match session.
	check(m._picker_input(_key(KEY_ESCAPE)), "Escape leaves the picker")
	check(m.menu_page == "custom_briefing", "Escape returns to the briefing that opened the picker", String(m.menu_page))
	m._open_loadout("custom")
	check(m.menu_page == "custom_loadout", "the picker opens again")
	check(String(m.loadout_choices[0]) == picked, "the picker keeps the squad picked before, not the saved one", picked + " vs " + String(m.loadout_choices[0]))
	check(m.loadout_slot_index == 1, "the picker opens on the row that was picked", str(m.loadout_slot_index))
	m._start_custom_game()
	m._to_menu()
	m._open_loadout("custom")
	check(String(m.loadout_choices[0]) != picked or m.loadout_dirty == false, "a new pre-match session starts from the saved force again")
	check(m.loadout_slot_index == 0, "a new pre-match session starts on the first row")
	m.free()

func test_back_out() -> void:
	var m: Node = _picker_main()
	var saved: Array = m.loadout_choices.duplicate()
	m._handle_ui({"action": "loadout_step", "data": [0, 1], "rect": Rect2()}, Vector2.ZERO)
	check(m._picker_input(_pad(JOY_BUTTON_B)), "pad B leaves the picker")
	check(m.menu_page != "custom_loadout", "pad B closes the picker", String(m.menu_page))
	check(m.loadout_choices.size() == saved.size(), "leaving the picker keeps the old choice list")
	check(m.settings != null and not CFLoadouts.is_saved(m.settings, m.loadout_side, m.loadout_mode, m.loadout_size, m.loadout_choices), "leaving the picker does not save the picks")
	m.free()

# --- a finger drag and the wheel scroll the row list -------------------------

## A field army force on a phone: 33 rows, 5 of them on screen. A finger drag
## must reach the rows a tap cannot, and the last row must still be pickable.
func _army_phone_main() -> Node:
	var m: Node = load("res://main.gd").new()
	m.shot_mode = true
	m.screen_size = Vector2(1404.0, 720.0)
	m._to_menu()
	m.custom_map_id = CFMaps.GRAND_ID
	m.custom_mode = "attack"
	m.custom_side = CF.Team.US
	m.custom_battle_size = CF.SIZE_ARMY
	m.menu_page = "custom_briefing"
	m._open_loadout("custom")
	return m

func _touch(index: int, pos: Vector2, pressed: bool) -> InputEventScreenTouch:
	var e: InputEventScreenTouch = InputEventScreenTouch.new()
	e.index = index
	e.position = pos
	e.pressed = pressed
	return e

func _drag_event(index: int, rel: Vector2) -> InputEventScreenDrag:
	var e: InputEventScreenDrag = InputEventScreenDrag.new()
	e.index = index
	e.relative = rel
	return e

func test_touch_drag_path() -> void:
	var m: Node = _army_phone_main()
	check(m.loadout_slots.size() == 33, "the field army picker has 33 rows", str(m.loadout_slots.size()))
	check(m.loadout_scroll_first == 0, "the picker opens on the top of the list")
	check(m._loadout_budget() == 384, "the field army picker pays 384 on Grand Citadel", str(m._loadout_budget()))
	var band: Rect2 = CFGameUI.loadout_list_band(m.screen_size, m.loadout_slots.size())
	var step: float = CFGameUI.loadout_row_step(m.screen_size, m.loadout_slots.size())
	var press_at: Vector2 = Vector2(band.position.x + 30.0, band.position.y + 30.0)
	check(CFPickerInput.drag(m, _touch(0, press_at, true)) == false, "the press that starts a drag is not swallowed")
	var took: bool = CFPickerInput.drag(m, _drag_event(0, Vector2(0.0, -step * 2.0)))
	check(took, "a drag up the glass is taken by the picker")
	check(m.loadout_scroll_first == 2, "two rows of drag move the window down two rows", str(m.loadout_scroll_first))
	check(m.loadout_slot_index == 2, "the focus comes along with the window", str(m.loadout_slot_index))
	# A small drag below a whole row is kept and does not move the list yet.
	CFPickerInput.drag(m, _touch(0, press_at, true))
	var small: bool = CFPickerInput.drag(m, _drag_event(0, Vector2(0.0, -step * 0.4)))
	check(not small and m.loadout_scroll_first == 2, "a drag under a whole row waits", str(m.loadout_scroll_first))
	var small2: bool = CFPickerInput.drag(m, _drag_event(0, Vector2(0.0, -step * 0.7)))
	check(small2 and m.loadout_scroll_first == 3, "the pixels add up to the next row", str(m.loadout_scroll_first))
	# Drag to the end of the force without lifting the finger.
	var guard: int = 0
	while m.loadout_scroll_first < 28 and guard < 60:
		CFPickerInput.drag(m, _drag_event(0, Vector2(0.0, -step)))
		guard += 1
	check(m.loadout_scroll_first == 28, "the drag reaches the last window of 33 rows", str(m.loadout_scroll_first))
	check(m.loadout_slot_index == 28, "the focus ends on the top row of the last window", str(m.loadout_slot_index))
	CFPickerInput.drag(m, _touch(0, press_at, false))
	check(m.loadout_drag_pointer == -1, "lifting the finger ends the drag")
	check(not CFPickerInput.drag(m, _drag_event(0, Vector2(0.0, -step))), "a drag with no finger down is ignored")
	# The start button is lit for the default force at this size, so a player who
	# drags to the end can still deploy.
	check(CFSquadBudget.start_ready(m._loadout_budget(), m.loadout_slots, m.loadout_choices), "the field army default force may deploy")
	m.free()

func test_wheel_path() -> void:
	var m: Node = _army_phone_main()
	var band: Rect2 = CFGameUI.loadout_list_band(m.screen_size, m.loadout_slots.size())
	var over: Vector2 = Vector2(band.position.x + 30.0, band.position.y + 30.0)
	var down: InputEventMouseButton = InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_WHEEL_DOWN
	down.pressed = true
	down.position = over
	check(CFPickerInput.drag(m, down) and m.loadout_scroll_first == 1, "the wheel scrolls the list one row", str(m.loadout_scroll_first))
	var up: InputEventMouseButton = InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_WHEEL_UP
	up.pressed = true
	up.position = over
	check(CFPickerInput.drag(m, up) and m.loadout_scroll_first == 0, "the wheel scrolls the list back", str(m.loadout_scroll_first))
	var away: InputEventMouseButton = InputEventMouseButton.new()
	away.button_index = MOUSE_BUTTON_WHEEL_DOWN
	away.pressed = true
	away.position = Vector2(4.0, 4.0)
	check(not CFPickerInput.drag(m, away), "a wheel turn off the rows leaves the list alone")
	m.free()

# --- fit at three screens ---------------------------------------------------

func test_fit() -> void:
	for vp in [Vector2(1280, 720), Vector2(1080, 608), Vector2(1600, 720)]:
		for slots in [3, 5]:
			var lay: Dictionary = CFGameUI.loadout_layout(vp, slots)
			var ok: bool = true
			var detail: String = ""
			var cards: Array = lay["cards"]
			for i in range(cards.size()):
				var c: Rect2 = cards[i]
				if c.position.x < 0.0 or c.end.x > vp.x or c.position.y < 0.0 or c.end.y > vp.y:
					ok = false
					detail = "card %d %s" % [i, str(c)]
				for j in range(i + 1, cards.size()):
					if c.intersects(cards[j]):
						ok = false
						detail = "cards %d and %d overlap" % [i, j]
			var detail_r: Rect2 = lay["detail"]
			var back: Rect2 = lay["back"]
			var start: Rect2 = lay["start"]
			var save: Rect2 = lay["save"]
			check(ok, "%s with %d rows: every row fits the screen" % [str(vp), slots], detail)
			check(detail_r.position.x > 0.0 and detail_r.end.x <= vp.x and detail_r.end.y <= vp.y, "%s with %d rows: the detail panel fits" % [str(vp), slots], str(detail_r))
			check(not detail_r.intersects(back) and not detail_r.intersects(start), "%s with %d rows: the detail panel clears the bottom buttons" % [str(vp), slots])
			check(not start.intersects(save) and start.end.x <= vp.x and back.position.x >= 0.0, "%s with %d rows: the bottom buttons fit" % [str(vp), slots])
			# The mark well has to fit the tallest row the layout gives.
			var min_h: float = 999.0
			for c in cards:
				min_h = minf(min_h, (c as Rect2).size.y)
			check(min_h >= 48.0 + 2.0 * 4.0 + 6.0, "%s with %d rows: every row is tall enough for the 48 px squad mark" % [str(vp), slots], str(min_h))
	# The picker code draws the lit border on the focused row.
	var src: String = CFUiSource.text()
	check(src.contains("2.0 if selected else 1.0"), "the focused row carries the lit amber border")
	var main_src: String = FileAccess.get_file_as_string("res://main.gd")
	var picker_src: String = FileAccess.get_file_as_string("res://ui/cf_picker_input.gd")
	check(picker_src.contains("CFLoadoutNav.action_for(event, main.settings.pad_bindings"), "the picker takes its actions from the nav table with the remap")
	check(main_src.contains("_picker_input(event)"), "the menu sends keys and pad events to the picker")
