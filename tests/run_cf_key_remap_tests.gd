extends SceneTree
## Keyboard remap suite: the desktop keys are a table like the pad buttons, the
## settings page binds one key per row and saves them, a key the player moves
## acts on its own action only, and the battle never takes a key the fixed
## screens need. Escape, Enter, the digits and zoom stay out of the key list.
## Run: godot --headless --path . -s tests/run_cf_key_remap_tests.gd

var passed: int = 0
var failed: int = 0
var failures: Array = []
var main: Node = null

func check(cond: bool, name: String, detail: String = "") -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		failures.append(name)
		print("FAIL  ", name, ("  [" + detail + "]") if detail != "" else "")

func _key(code: int) -> InputEventKey:
	var e: InputEventKey = InputEventKey.new()
	e.keycode = code
	e.pressed = true
	return e

func _battle() -> void:
	main._to_menu()
	main._start_mission("first_contact")
	main.world.ai_enabled = false

func _initialize() -> void:
	print("=== Counterfire keyboard remap tests ===")
	main = load("res://main.gd").new()
	get_root().add_child(main)
	await process_frame
	main.shot_mode = false
	test_table()
	test_clean()
	test_lookup()
	test_rebind()
	test_rows()
	test_settings_file()
	test_page()
	test_battle_keys()
	print("CHECKS: %d   FAILURES: %d" % [passed, failed])
	if failed > 0:
		print("FAILED: ", failures)
	main.free()
	quit()

## The table: twelve battle actions, each with a label and a default key.
func test_table() -> void:
	check(CFControls.key_ids().size() == 12, "the keyboard table has twelve actions", str(CFControls.key_ids().size()))
	var d: Dictionary = CFControls.key_defaults()
	check(CFControls.key_for(d, "pause") == KEY_SPACE, "pause starts on the space bar")
	check(CFControls.key_for(d, "suppress") == KEY_S, "suppress starts on S")
	check(CFControls.key_for(d, "rally") == KEY_R, "rally starts on R")
	check(CFControls.key_for(d, "resupply") == KEY_A, "resupply starts on A")
	check(CFControls.key_for(d, "hold") == KEY_O, "hold starts on O")
	check(CFControls.key_label("hold_fire") == "HOLD FIRE", "an action has a screen label", CFControls.key_label("hold_fire"))
	check(CFControls.key_name(KEY_SPACE) == "SPACE", "the space bar reads SPACE", CFControls.key_name(KEY_SPACE))
	check(CFControls.key_name(KEY_S) == "S", "a letter reads its own letter", CFControls.key_name(KEY_S))
	# The fixed screens keep their keys, so no rebind can lock the player out.
	check(not CFControls.KEYS.has(KEY_ESCAPE), "Escape is not a key a player can take")
	check(not CFControls.KEYS.has(KEY_ENTER), "Enter is not a key a player can take")
	check(not CFControls.KEYS.has(KEY_1), "the unit digits are not keys a player can take")

## A settings file that is old, bad or partial still gives every action a key.
func test_clean() -> void:
	check(CFControls.clean_keys(null) == CFControls.key_defaults(), "a missing layout loads the defaults")
	check(CFControls.clean_keys("nonsense") == CFControls.key_defaults(), "a bad layout loads the defaults")
	var bad: Dictionary = CFControls.key_defaults()
	bad["suppress"] = KEY_ESCAPE
	bad["rally"] = 99999
	check(CFControls.key_for(CFControls.clean_keys(bad), "suppress") == KEY_S, "a key the game does not list keeps the default")
	check(CFControls.key_for(CFControls.clean_keys(bad), "rally") == KEY_R, "a key out of range keeps the default")
	var part: Dictionary = {"suppress": KEY_K}
	var clean: Dictionary = CFControls.clean_keys(part)
	check(CFControls.key_for(clean, "suppress") == KEY_K, "a key the file names is taken")
	check(CFControls.key_for(clean, "rally") == KEY_R, "an action the file leaves out keeps its default")
	check(clean.size() == CFControls.KEY_ACTIONS.size(), "every action has a key after a clean", str(clean.size()))

## A key press asks for the action that holds the key.
func test_lookup() -> void:
	var d: Dictionary = CFControls.key_defaults()
	check(CFControls.key_action_for(d, KEY_SPACE) == "pause", "space asks for pause")
	check(CFControls.key_action_for(d, KEY_S) == "suppress", "S asks for suppress")
	check(CFControls.key_action_for(d, KEY_ESCAPE) == "", "an unbound key asks for nothing")

## Putting an action on a taken key gives the other action the key that was
## given up, so no two actions share a key and none is left without one.
func test_rebind() -> void:
	var d: Dictionary = CFControls.key_defaults()
	var nb: Dictionary = CFControls.key_rebind(d, "rally", KEY_S)
	check(CFControls.key_for(nb, "rally") == KEY_S, "the action takes the new key")
	check(CFControls.key_for(nb, "suppress") == KEY_R, "the action that held the key gets the one given up")
	var seen: Dictionary = {}
	var clash: bool = false
	for id in CFControls.key_ids():
		var k: int = CFControls.key_for(nb, String(id))
		if seen.has(k):
			clash = true
		seen[k] = true
	check(not clash, "no two actions share a key after a rebind")
	check(nb.size() == d.size(), "a rebind keeps the layout whole")
	var same: Dictionary = CFControls.key_rebind(d, "rally", KEY_ESCAPE)
	check(same == d, "a key the game does not list changes nothing")
	var unknown: Dictionary = CFControls.key_rebind(d, "not_an_action", KEY_K)
	check(unknown == d, "an unknown action changes nothing")

## One row per action for the settings page.
func test_rows() -> void:
	var rows: Array = CFControls.key_rows(CFControls.key_defaults())
	check(rows.size() == CFControls.KEY_ACTIONS.size(), "the page draws one row per action", str(rows.size()))
	var first: Dictionary = rows[0]
	check(String(first["id"]) == "pause" and String(first["key_name"]) == "SPACE", "the first row is pause on SPACE", str(first))

## The layout saves with the settings and loads back; a reset returns it.
func test_settings_file() -> void:
	var s: CFGameSettings = CFGameSettings.new()
	s.load_from("user://cf_key_remap_test.cfg")
	check(s.key_bindings == CFControls.key_defaults(), "a fresh settings file loads the default keys")
	s.key_bindings = CFControls.key_rebind(s.key_bindings, "suppress", KEY_K)
	var path: String = "user://cf_key_remap_saved.cfg"
	s.save_to(path)
	var s2: CFGameSettings = CFGameSettings.new()
	s2.load_from(path)
	check(CFControls.key_for(s2.key_bindings, "suppress") == KEY_K, "the remap loads back from the settings file", str(s2.key_bindings))
	s2.reset_to_defaults()
	check(s2.key_bindings == CFControls.key_defaults(), "a reset returns the default keys")

## The KEYBOARD page opens from the pad page, a row waits, a key binds it, and
## the wait is dropped when the sheet closes.
func test_page() -> void:
	main._to_menu()
	main.settings_open = true
	main.settings_pad_page = true
	main.settings_keys_page = false
	main.key_awaiting = ""
	main.settings.key_bindings = CFControls.key_defaults()
	main._handle_ui({"action": "settings_keys_open", "data": null, "rect": Rect2()}, Vector2.ZERO)
	check(bool(main.settings_keys_page), "the KEYBOARD row opens the key page")
	main._handle_ui({"action": "key_rebind", "data": "suppress", "rect": Rect2()}, Vector2.ZERO)
	check(String(main.key_awaiting) == "suppress", "a key row waits for a key", String(main.key_awaiting))
	main._unhandled_key_input(_key(KEY_K))
	check(String(main.key_awaiting) == "", "the press ends the wait", String(main.key_awaiting))
	check(CFControls.key_for(main.settings.key_bindings, "suppress") == KEY_K, "the press binds the action", CFControls.key_name(CFControls.key_for(main.settings.key_bindings, "suppress")))
	# Escape cancels a wait and keeps the old key.
	main._handle_ui({"action": "key_rebind", "data": "rally", "rect": Rect2()}, Vector2.ZERO)
	main._unhandled_key_input(_key(KEY_ESCAPE))
	check(String(main.key_awaiting) == "" and CFControls.key_for(main.settings.key_bindings, "rally") == KEY_R, "Escape cancels the wait and keeps the key")
	main._handle_ui({"action": "key_reset", "data": null, "rect": Rect2()}, Vector2.ZERO)
	check(main.settings.key_bindings == CFControls.key_defaults(), "RESET KEYS returns the defaults")
	main._handle_ui({"action": "settings_keys_back", "data": null, "rect": Rect2()}, Vector2.ZERO)
	check(bool(main.settings_pad_page) and not bool(main.settings_keys_page), "BACK returns to the pad page")
	main._handle_ui({"action": "settings_keys_open", "data": null, "rect": Rect2()}, Vector2.ZERO)
	main._handle_ui({"action": "key_rebind", "data": "hold", "rect": Rect2()}, Vector2.ZERO)
	main._handle_ui({"action": "settings_close", "data": null, "rect": Rect2()}, Vector2.ZERO)
	check(not main.settings_open and not bool(main.settings_keys_page) and String(main.key_awaiting) == "", "closing settings leaves no page or wait behind")
	# The page itself and the hint line read the layout.
	var ui_src: String = FileAccess.get_file_as_string("res://ui/game_ui.gd")
	check(ui_src.contains("func _draw_settings_keys("), "the key page is its own sheet")
	check(ui_src.contains("CFControls.key_rows(bindings)"), "the key page takes its rows from the keyboard table")
	check(ui_src.contains("\"PRESS A KEY\""), "a waiting key row says it waits")
	check(ui_src.contains("\"key_rebind\"") and ui_src.contains("\"key_reset\""), "the key rows and the reset are wired")
	check(ui_src.contains("func _desktop_hint("), "the pause hint is read from the layout")
	var main_src: String = FileAccess.get_file_as_string("res://main.gd")
	check(main_src.contains("CFControls.key_action_for("), "the battle reads the keyboard table")
	check(main_src.contains("func _run_key_action("), "every key action runs through one call")

## A key the player moves acts on its own action, and the key it left does
## nothing in the battle.
func test_battle_keys() -> void:
	_battle()
	check(main.screen == "battle", "the test starts in a battle", String(main.screen))
	main.settings.key_bindings = CFControls.key_defaults()
	main._unhandled_key_input(_key(KEY_SPACE))
	check(main.screen == "paused", "space pauses on the default layout", String(main.screen))
	main._unhandled_key_input(_key(KEY_SPACE))
	check(main.screen == "battle", "space resumes on the default layout", String(main.screen))
	main.settings.key_bindings = CFControls.key_rebind(main.settings.key_bindings, "pause", KEY_Y)
	main._unhandled_key_input(_key(KEY_SPACE))
	check(main.screen == "battle", "the old key does nothing once pause moves", String(main.screen))
	main._unhandled_key_input(_key(KEY_Y))
	check(main.screen == "paused", "the new key pauses", String(main.screen))
	main._unhandled_key_input(_key(KEY_Y))
	check(main.screen == "battle", "the new key resumes", String(main.screen))
	# A remapped battle action still reaches its own function.
	main.settings.key_bindings = CFControls.key_rebind(main.settings.key_bindings, "prone", KEY_J)
	var uid: int = int(main.selected_unit)
	if uid < 0:
		uid = main.world.player_unit_id()
	main.selected_unit = uid
	main.selected_building = false
	main.selected_building_index = -1
	var before: bool = bool(main.world.units[uid]["force_prone"])
	main._unhandled_key_input(_key(KEY_J))
	check(bool(main.world.units[uid]["force_prone"]) != before, "a moved battle key runs its action", str(main.world.units[uid]["force_prone"]))
	main.settings.key_bindings = CFControls.key_defaults()
