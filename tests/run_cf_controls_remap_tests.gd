extends SceneTree
## Checks the controller remap: the action list and the defaults, a rebind of
## every action with input following the new button, a swap when the button is
## already taken, saving and loading with the settings file, and a fresh settings
## file starting on the defaults.

var fails: int = 0
var checks: int = 0

func check(ok: bool, what: String, extra: String = "") -> void:
	checks += 1
	if not ok:
		fails += 1
		print("FAIL: ", what, "  ", extra)

func _pad(button: int, pressed: bool = true) -> InputEventJoypadButton:
	var e: InputEventJoypadButton = InputEventJoypadButton.new()
	e.button_index = button
	e.pressed = pressed
	return e

## A fresh settings file, with no controls section, loads the default layout.
func test_fresh_save_defaults() -> void:
	var path: String = "user://cf_controls_remap_test.cfg"
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var s: CFGameSettings = CFGameSettings.new()
	s.load_from(path)
	check(s.pad_bindings == CFControls.defaults(), "a fresh settings file loads the default pad layout", str(s.pad_bindings))
	check(s.pad_bindings.size() == CFControls.ACTIONS.size(), "every action has a button", str(s.pad_bindings.size()))

## The action list covers every pad action the game uses, with a label and a
## default button each.
func test_action_list() -> void:
	var ids: Array = CFControls.action_ids()
	for want in ["up", "down", "left", "right", "confirm", "back", "close"]:
		check(ids.has(want), "the action list has " + want, str(ids))
	for a in CFControls.ACTIONS:
		var d: Dictionary = a
		check(CFControls.label(String(d["id"])) != "", "the action has a label: " + String(d["id"]))
		check(CFControls.BUTTONS.has(int(d["button"])), "the default button is a listed button: " + String(d["id"]))
	var defs: Dictionary = CFControls.defaults()
	check(CFControls.action_for_button(defs, JOY_BUTTON_DPAD_UP) == "up", "default pad up is move up")
	check(CFControls.action_for_button(defs, JOY_BUTTON_A) == "confirm", "default A is confirm")
	check(CFControls.action_for_button(defs, JOY_BUTTON_B) == "back", "default B is back")

## Rebind every action, one at a time, and prove the new button asks for it on
## the same path the picker and the panel use.
func test_rebind_every_action() -> void:
	var b: Dictionary = CFControls.defaults()
	var spare: Array = [JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_START, JOY_BUTTON_BACK, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_RIGHT_STICK]
	var si: int = 0
	for a in CFControls.ACTIONS:
		var id: String = String((a as Dictionary)["id"])
		var target: int = int(spare[si % spare.size()])
		si += 1
		var nb: Dictionary = CFControls.rebind(b, id, target)
		check(CFControls.button_for(nb, id) == target, "rebind moves " + id + " to the new button", CFControls.button_name(CFControls.button_for(nb, id)))
		check(CFControls.action_for_event(nb, _pad(target)) == id, "input follows the new button for " + id, CFControls.action_for_event(nb, _pad(target)))
		check(CFControls.action_for_event(nb, _pad(target, false)) == "", "a released button asks for nothing: " + id)
		if id != "close":
			check(CFLoadoutNav.action_for(_pad(target), nb) == id, "the picker reads the new button for " + id, CFLoadoutNav.action_for(_pad(target), nb))
		b = nb
	check(CFControls.action_for_button(b, JOY_BUTTON_B) == "", "no action stays behind on an old button")

## A button already taken is swapped, so two actions never share one button
## after a rebind and neither is left with none.
func test_swap() -> void:
	var b: Dictionary = CFControls.defaults()
	var nb: Dictionary = CFControls.rebind(b, "up", JOY_BUTTON_DPAD_DOWN)
	check(CFControls.button_for(nb, "up") == JOY_BUTTON_DPAD_DOWN, "the new button goes to the action")
	check(CFControls.button_for(nb, "down") == JOY_BUTTON_DPAD_UP, "the old button passes to the action that had it")
	check(CFControls.action_for_button(nb, JOY_BUTTON_DPAD_DOWN) == "up", "the shared button now answers for up")
	check(CFControls.action_for_button(nb, JOY_BUTTON_DPAD_UP) == "down", "the given up button answers for down")
	var bad: Dictionary = CFControls.rebind(b, "up", 999)
	check(CFControls.button_for(bad, "up") == JOY_BUTTON_DPAD_UP, "a button the game does not list is refused")

## Every action can cycle to every listed button and back home.
func test_cycle() -> void:
	var b: Dictionary = CFControls.defaults()
	var start: int = CFControls.button_for(b, "confirm")
	var cur: int = start
	for i in range(CFControls.BUTTONS.size()):
		cur = CFControls.next_button(b, "confirm", 1)
		b = CFControls.rebind(b, "confirm", cur)
	var end: int = CFControls.button_for(b, "confirm")
	var back: Dictionary = b
	for i in range(CFControls.BUTTONS.size()):
		back = CFControls.rebind(back, "confirm", CFControls.next_button(back, "confirm", 1))
	check(CFControls.BUTTONS.has(end), "cycling lands on a listed button")
	check(CFControls.button_for(back, "confirm") == end, "a full cycle comes back to the same button")

## Bindings save with the settings file and load again.
func test_save_and_load() -> void:
	var path: String = "user://cf_controls_remap_test.cfg"
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var s: CFGameSettings = CFGameSettings.new()
	s.load_from(path)
	s.pad_bindings = CFControls.rebind(s.pad_bindings, "confirm", JOY_BUTTON_X)
	s.pad_bindings = CFControls.rebind(s.pad_bindings, "back", JOY_BUTTON_Y)
	check(s.save_to(path), "the settings file saves with the remap")
	var s2: CFGameSettings = CFGameSettings.new()
	s2.load_from(path)
	check(s2.pad_bindings == s.pad_bindings, "the remap loads back from the settings file", str(s2.pad_bindings))
	check(CFControls.action_for_button(s2.pad_bindings, JOY_BUTTON_X) == "confirm", "input follows a loaded remap")
	s2.reset_to_defaults()
	check(s2.pad_bindings == CFControls.defaults(), "a reset returns the pad layout to the defaults", str(s2.pad_bindings))

## A broken controls section never takes a button away from its action.
func test_bad_file_values() -> void:
	var c: Dictionary = CFControls.clean({"up": 999, "confirm": "A", "back": [JOY_BUTTON_Y]})
	check(int(c["up"]) == JOY_BUTTON_DPAD_UP, "a bad button value keeps the default")
	check(int(c["confirm"]) == JOY_BUTTON_A, "a string value keeps the default")
	check(int(c["back"]) == JOY_BUTTON_Y, "a one-item list is read as its button")
	check(int(c["close"]) == JOY_BUTTON_B, "a missing action keeps its default")

## The settings rows list every action once, with its current button name.
func test_rows() -> void:
	var b: Dictionary = CFControls.rebind(CFControls.defaults(), "confirm", JOY_BUTTON_X)
	var rs: Array = CFControls.rows(b)
	check(rs.size() == CFControls.ACTIONS.size(), "one row per action")
	var seen: Dictionary = {}
	for r in rs:
		var rd: Dictionary = r
		seen[String(rd["id"])] = true
		check(String(rd["button_name"]) != "", "the row names its button: " + String(rd["id"]))
	check(seen.has("confirm") and seen.has("close"), "the rows cover confirm and close")
	var cr: Dictionary = rs[4]
	check(String(cr["id"]) == "confirm" and String(cr["button_name"]) == "X", "the confirm row shows the new button", String(cr["button_name"]))

func _init() -> void:
	test_fresh_save_defaults()
	test_action_list()
	test_rebind_every_action()
	test_swap()
	test_cycle()
	test_save_and_load()
	test_bad_file_values()
	test_rows()
	print("CHECKS: %d FAILURES: %d" % [checks, fails])
	quit(0 if fails == 0 else 1)
