extends SceneTree
## Checks the CONTROLLER page of the settings sheet: it opens and closes, one row
## per action draws the button it holds, a row waits for a pad press and binds
## it, the bind is saved with the settings, RESET PAD and RESET DEFAULTS put the
## default layout back, and the page is its own sheet so the audio page still
## reads the same.

var passed: int = 0
var failed: int = 0
var failures: Array = []

func check(ok: bool, what: String, extra: String = "") -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		failures.append(what)
		print("FAIL  ", what, ("  [" + extra + "]") if extra != "" else "")

func _main_ui(m: Node, action: String, data: Variant = null) -> void:
	m._handle_ui({"action": action, "data": data, "rect": Rect2()}, Vector2.ZERO)

func _pad(button: int) -> InputEventJoypadButton:
	var e: InputEventJoypadButton = InputEventJoypadButton.new()
	e.button_index = button
	e.pressed = true
	return e

func _initialize() -> void:
	var m: Node = load("res://main.gd").new()
	get_root().add_child(m)
	m.shot_mode = false
	m._to_menu()
	m.settings.pad_bindings = CFControls.defaults()
	# The settings sheet opens on the audio page.
	_main_ui(m, "settings_open")
	check(m.settings_open and not bool(m.settings_pad_page), "SETTINGS opens on the audio page")
	# The CONTROLLER row opens its own page.
	_main_ui(m, "settings_pad_open")
	check(bool(m.settings_pad_page), "the CONTROLLER row opens the pad page")
	_main_ui(m, "settings_pad_back")
	check(m.settings_open and not bool(m.settings_pad_page), "BACK returns to the audio page")
	_main_ui(m, "settings_pad_open")
	# A row waits, then the next pad press binds it and saves.
	_main_ui(m, "pad_rebind", "confirm")
	check(String(m.pad_awaiting) == "confirm", "a row waits for a button", String(m.pad_awaiting))
	m._unhandled_input(_pad(JOY_BUTTON_X))
	check(String(m.pad_awaiting) == "", "the press ends the wait", String(m.pad_awaiting))
	check(CFControls.button_for(m.settings.pad_bindings, "confirm") == JOY_BUTTON_X, "the press binds the action", CFControls.button_name(CFControls.button_for(m.settings.pad_bindings, "confirm")))
	check(CFLoadoutNav.action_for(_pad(JOY_BUTTON_X), m.settings.pad_bindings) == "confirm", "input follows the new button on the picker path")
	# Escape cancels a wait and keeps the old button.
	_main_ui(m, "pad_rebind", "back")
	var esc: InputEventKey = InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	m._unhandled_input(esc)
	check(String(m.pad_awaiting) == "" and CFControls.button_for(m.settings.pad_bindings, "back") == JOY_BUTTON_B, "Escape cancels the wait")
	# The remap survives a save and reload of the settings file.
	m.settings.save_to()
	var s2: CFGameSettings = CFGameSettings.new()
	s2.load_from(m.settings.save_path)
	check(CFControls.button_for(s2.pad_bindings, "confirm") == JOY_BUTTON_X, "the page saves the remap with the settings")
	# RESET PAD puts the default layout back.
	_main_ui(m, "pad_reset")
	check(m.settings.pad_bindings == CFControls.defaults(), "RESET PAD returns the defaults", str(m.settings.pad_bindings))
	# RESET DEFAULTS also returns the pad layout.
	m.settings.pad_bindings = CFControls.rebind(m.settings.pad_bindings, "up", JOY_BUTTON_Y)
	_main_ui(m, "settings_reset")
	check(m.settings.pad_bindings == CFControls.defaults(), "RESET DEFAULTS also returns the pad layout")
	# Closing settings leaves the page clean.
	_main_ui(m, "settings_pad_open")
	_main_ui(m, "pad_rebind", "up")
	_main_ui(m, "settings_close")
	check(not m.settings_open and not bool(m.settings_pad_page) and String(m.pad_awaiting) == "", "closing settings leaves no page or wait behind")
	# The page itself: one row per action from the controls table, and its buttons.
	var ui_src: String = CFUiSource.text()
	check(ui_src.contains("func _draw_settings_pad("), "the pad page is its own sheet")
	check(ui_src.contains("CFControls.rows(bindings)"), "the page takes its rows from the controls table")
	check(ui_src.contains("\"PRESS A BUTTON\""), "a waiting row says it waits")
	check(ui_src.contains("\"pad_rebind\"") and ui_src.contains("\"pad_reset\""), "the rows and the reset are wired")
	check(ui_src.contains("\"settings_tab\""), "the tab row is how the sheet moves between pages")
	check(ui_src.contains("{\"id\": \"controls\", \"label\": \"CONTROLS\"}"), "the sheet has a CONTROLS tab")
	check(ui_src.contains("{\"id\": \"keys\", \"label\": \"KEYS\"}"), "the sheet has a KEYS tab")
	# The old audio rows are still there.
	check(ui_src.contains("\"toggle_sound\"") and ui_src.contains("\"vol_up\"") and ui_src.contains("\"settings_reset\""), "the audio page keeps its rows")
	# The swap line: a rebind that takes a held button says where the old button
	# went, a rebind onto a free button says nothing, and a key press clears it.
	var defs: Dictionary = CFControls.defaults()
	check(CFControls.swap_note(defs, CFControls.rebind(defs, "confirm", JOY_BUTTON_DPAD_UP), "confirm") == "CONFIRM ON D-PAD UP  \u00b7  MOVE UP TOOK A", "the swap line names the new button and the action that took the old one", CFControls.swap_note(defs, CFControls.rebind(defs, "confirm", JOY_BUTTON_DPAD_UP), "confirm"))
	check(CFControls.swap_note(defs, CFControls.rebind(defs, "confirm", JOY_BUTTON_X), "confirm") == "", "a free button leaves no swap line")
	check(CFControls.swap_note(defs, defs, "confirm") == "", "an unchanged layout leaves no swap line")
	check(CFControls.swap_note(defs, CFControls.rebind(defs, "confirm", JOY_BUTTON_X), "nope") == "", "an action the game does not list leaves no swap line")
	check(CFControls.swap_note(defs, CFControls.rebind(defs, "close", JOY_BUTTON_B), "close") == "", "a swap between two actions on the same button says nothing")
	m.settings.pad_bindings = CFControls.defaults()
	_main_ui(m, "settings_pad_open")
	check(String(m.pad_swap_note) == "", "opening the pad page starts with no swap line", String(m.pad_swap_note))
	_main_ui(m, "pad_rebind", "confirm")
	m._unhandled_input(_pad(JOY_BUTTON_X))
	check(String(m.pad_swap_note) == "", "binding onto a free button leaves no swap line", String(m.pad_swap_note))
	_main_ui(m, "pad_rebind", "confirm")
	m._unhandled_input(_pad(JOY_BUTTON_DPAD_UP))
	check(String(m.pad_swap_note) == "CONFIRM ON D-PAD UP  \u00b7  MOVE UP TOOK X", "the pad press leaves the swap line on the page", String(m.pad_swap_note))
	check(CFControls.button_for(m.settings.pad_bindings, "up") == JOY_BUTTON_X, "the line matches the layout the press made", CFControls.button_name(CFControls.button_for(m.settings.pad_bindings, "up")))
	var any_key: InputEventKey = InputEventKey.new()
	any_key.keycode = KEY_W
	any_key.pressed = true
	m._unhandled_key_input(any_key)
	check(String(m.pad_swap_note) == "", "the next key press clears the swap line", String(m.pad_swap_note))
	_main_ui(m, "pad_rebind", "confirm")
	m._unhandled_input(_pad(JOY_BUTTON_DPAD_DOWN))
	_main_ui(m, "settings_pad_open")
	check(String(m.pad_swap_note) == "", "reopening the pad page clears the swap line", String(m.pad_swap_note))
	_main_ui(m, "pad_reset")
	check(m.settings.pad_bindings == CFControls.defaults(), "RESET PAD still returns the defaults after a swap")
	check(ui_src.contains("pad_swap_note") and ui_src.contains("COL_AMBER"), "the pad page draws the swap line")
	print("CHECKS: %d FAILURES: %d" % [passed, failed])
	if failed > 0:
		print("FAILED: ", failures)
	quit(0 if failed == 0 else 1)
