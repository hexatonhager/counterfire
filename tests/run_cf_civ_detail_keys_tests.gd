extends SceneTree
## Civilian panel input suite: with the chip panel open no key, pad button or
## map tap reaches the battle, the chip shows a pressed state, and a tap
## outside, Escape or pad B closes the panel and puts the focus back where it
## was.
## Run: godot --headless --path . -s tests/run_cf_civ_detail_keys_tests.gd

var passed: int = 0
var failed: int = 0
var failures: Array = []
var main: Node = null

func check(cond: bool, name: String, detail: String = "") -> void:
	if cond:
		passed += 1
		print("PASS  ", name)
	else:
		failed += 1
		failures.append(name)
		print("FAIL  ", name, ("  [" + detail + "]") if detail != "" else "")

func _initialize() -> void:
	print("=== Counterfire civilian panel input tests ===")
	main = load("res://main.gd").new()
	# The node goes in the tree and waits for _ready, so the HUD and the
	# viewport exist and real taps and pads can be fed to it.
	get_root().add_child(main)
	await process_frame
	test_pressed_chip()
	test_key_guard()
	test_escape_close()
	test_pad_guard()
	test_pad_close()
	test_tap_inside()
	test_tap_outside()
	test_chip_toggle()
	test_focus_return()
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

func _pad(button: int) -> InputEventJoypadButton:
	var e: InputEventJoypadButton = InputEventJoypadButton.new()
	e.button_index = button
	e.pressed = true
	return e

## A fresh battle on the first contact mission, which has civilians.
func _battle() -> void:
	main._to_menu()
	main._start_mission("first_contact")
	main.world.ai_enabled = false
	main.selected_unit = CF.UNIT_ALPHA

func _panel_rect() -> Rect2:
	var vp: Vector2 = Vector2(1280.0, 720.0)
	var scale: float = CFCivDetail.scale_for(vp)
	var total: int = int(main.world.civilian_total)
	var dead: int = int(main.world.civilian_dead)
	var chip: Rect2 = CFCivHud.chip_rect(vp, total, dead, CFCivHud.font_scale(vp))
	return CFCivDetail.panel_rect(vp, chip, 4, scale)

# --- the chip reads as pressed ----------------------------------------------

func test_pressed_chip() -> void:
	check(CFCivHud.chip_fill(true) != CFCivHud.chip_fill(false), "the pressed chip has its own fill")
	check(CFCivHud.chip_edge("live", true) == CFCivHud.COL_PRESSED_EDGE, "the pressed chip has the amber edge")
	check(CFCivHud.chip_edge("live", false) != CFCivHud.COL_PRESSED_EDGE, "the resting chip keeps its quiet edge")
	check(CFCivHud.chip_edge_w(true) > CFCivHud.chip_edge_w(false), "the pressed edge is thicker")
	_battle()
	main._handle_ui({"action": "civ_detail_toggle", "data": null, "rect": Rect2()}, Vector2.ZERO)
	check(main.civ_detail_open, "the chip opens the panel")
	main._handle_ui({"action": "civ_detail_toggle", "data": null, "rect": Rect2()}, Vector2.ZERO)
	check(not main.civ_detail_open, "the chip closes the panel again")

# --- keys -------------------------------------------------------------------

func test_key_guard() -> void:
	_battle()
	main._civ_detail_open_panel()
	main._unhandled_key_input(_key(KEY_SPACE))
	check(main.screen == "battle", "space does not pause the battle under the panel", String(main.screen))
	main._unhandled_key_input(_key(KEY_2))
	check(main.selected_unit == CF.UNIT_ALPHA, "a squad key does not change the selection under the panel", str(main.selected_unit))
	main._unhandled_key_input(_key(KEY_M))
	check(not main.support_panel_open, "the support panel key does nothing under the panel")
	main._unhandled_key_input(_key(KEY_1))
	check(main.civ_detail_open, "a key that is not Escape leaves the panel open")

func test_escape_close() -> void:
	_battle()
	main._civ_detail_open_panel()
	main._unhandled_key_input(_key(KEY_ESCAPE))
	check(not main.civ_detail_open, "Escape closes the panel")
	# The next key reaches the battle again.
	main._unhandled_key_input(_key(KEY_SPACE))
	check(main.screen == "paused", "space pauses the battle once the panel is closed", String(main.screen))

# --- pad --------------------------------------------------------------------

func test_pad_guard() -> void:
	_battle()
	main._civ_detail_open_panel()
	for b in [JOY_BUTTON_A, JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_START, JOY_BUTTON_DPAD_DOWN]:
		main._unhandled_input(_pad(b))
	check(main.civ_detail_open, "other pad buttons leave the panel open")
	check(main.screen == "battle", "no pad button starts or pauses the battle under the panel", String(main.screen))

func test_pad_close() -> void:
	_battle()
	main._civ_detail_open_panel()
	main._unhandled_input(_pad(JOY_BUTTON_B))
	check(not main.civ_detail_open, "pad B closes the panel")

# --- taps -------------------------------------------------------------------

func test_tap_inside() -> void:
	_battle()
	main._civ_detail_open_panel()
	var panel: Rect2 = _panel_rect()
	var center: Vector2 = CFCivDetail.touch_rect(panel).get_center()
	var before: int = main.world.units.size()
	CFPointerOrders._pointer_down(main, 0, center)
	CFPointerOrders._pointer_up(main, 0, center)
	check(main.civ_detail_open, "a tap on the panel body leaves it open")
	check(main.world.units.size() == before, "a tap on the panel gives no order")
	check(main.selected_unit == CF.UNIT_ALPHA, "a tap on the panel keeps the selection", str(main.selected_unit))

func test_tap_outside() -> void:
	_battle()
	main._civ_detail_open_panel()
	var panel: Rect2 = _panel_rect()
	var far: Vector2 = Vector2(panel.position.x - 60.0, 700.0)
	CFPointerOrders._pointer_down(main, 50, far)
	CFPointerOrders._pointer_up(main, 50, far)
	check(not main.civ_detail_open, "a tap outside the panel closes it")
	check(not main.drag_active, "the closing tap gives no drag order")

func test_chip_toggle() -> void:
	var ui_src: String = CFUiSource.text()
	var main_src: String = FileAccess.get_file_as_string("res://main.gd")
	check(ui_src.contains("_hit(r, \"civ_detail_toggle\", null, interactive)"), "the chip carries the toggle hit")
	check(ui_src.contains("var pressed: bool = bool(game.get(\"civ_detail_open\"))") or ui_src.contains("var pressed: bool = bool(v.game.get(\"civ_detail_open\"))"), "the chip reads the open panel for its pressed state")
	check(main_src.contains("if civ_detail_open:\n\t\t\t\t_civ_detail_close()") or main_src.contains("\t\t\t\tif civ_detail_open:\n\t\t\t\t\t_civ_detail_close()"), "the chip action closes an open panel")
	check(main_src.contains("_civ_detail_open_panel()"), "the chip action opens the panel through one helper")
	check(main_src.contains("_civ_detail_panel_rect()"), "the battle knows the panel rect for its taps")

# --- focus ------------------------------------------------------------------

func test_focus_return() -> void:
	_battle()
	main._civ_detail_open_panel()
	check(main.civ_detail_focus_unit == CF.UNIT_ALPHA, "opening the panel remembers the battle focus", str(main.civ_detail_focus_unit))
	# Something else moves the selection while the panel is open.
	main.selected_unit = CF.UNIT_MORTAR if main.world.units.size() > CF.UNIT_MORTAR else CF.UNIT_ALPHA
	main._civ_detail_close()
	check(main.selected_unit == CF.UNIT_ALPHA, "closing the panel puts the focus back", str(main.selected_unit))
	check(main.civ_detail_focus_unit == -1, "the panel forgets its old focus after it closes", str(main.civ_detail_focus_unit))
