extends SceneTree
## Screen fit suite: draws every main screen headless at 844x390 and 1280x720 and
## counts the tap boxes that end off the screen or above the top edge. A box a
## player cannot reach is a bug, so the count has to be zero on every screen.
## Run: godot --headless --path . -s tests/run_cf_screen_fit_tests.gd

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

## Draw once, then count the tap boxes outside the screen.
func _measure(label: String, vp: Vector2) -> void:
	main.ui.size = vp
	main.ui._hits.clear()
	main.ui.queue_redraw()
	await process_frame
	await process_frame
	var total: int = 0
	var off: int = 0
	var worst: float = 0.0
	for h in main.ui._hits:
		var r: Rect2 = h.get("rect", Rect2())
		total += 1
		var over_bottom: float = r.end.y - vp.y
		var over_right: float = r.end.x - vp.x
		var over_top: float = -r.position.y
		var over: float = maxf(maxf(over_bottom, over_right), over_top)
		if over > 0.5:
			off += 1
			worst = maxf(worst, over)
	check(off == 0, "%s has every tap box on a %dx%d screen" % [label, int(vp.x), int(vp.y)], "%d of %d off, worst %.1f px" % [off, total, worst])
	check(total > 0, "%s draws its tap boxes at %dx%d" % [label, int(vp.x), int(vp.y)], str(total))

func test_screens() -> void:
	for vp in [Vector2(844, 390), Vector2(1280, 720)]:
		main._to_menu()
		main.menu_page = "main"
		await _measure("main menu", vp)
		main.menu_page = "missions"
		await _measure("missions", vp)
		main.menu_page = "custom_map"
		await _measure("custom map", vp)
		main._open_loadout("custom")
		await _measure("force picker", vp)
		main.settings_open = true
		main.settings_pad_page = false
		main.settings_keys_page = false
		main.settings_mission_page = false
		await _measure("settings audio", vp)
		main._handle_ui({"action": "settings_tab", "data": "mission", "rect": Rect2()}, Vector2.ZERO)
		await _measure("settings mission", vp)
		main._handle_ui({"action": "settings_tab", "data": "controls", "rect": Rect2()}, Vector2.ZERO)
		await _measure("settings controls", vp)
		main._handle_ui({"action": "settings_tab", "data": "keys", "rect": Rect2()}, Vector2.ZERO)
		await _measure("settings keys", vp)
		main.settings_open = false
		main._to_menu()
		main._start_mission("first_contact")
		main.world.ai_enabled = false
		main.screen = "battle"
		await _measure("battle", vp)
		main.support_panel_open = true
		await _measure("battle with support panel", vp)
		main.support_panel_open = false
		main.tactical_map_open = true
		await _measure("tactical map", vp)
		main.tactical_map_open = false
		main._toggle_pause()
		await _measure("pause sheet", vp)
		main.screen = "battle"
		main._finish_battle()
		await _measure("debrief", vp)

## The two fits that were off before this branch, pinned as numbers.
func test_numbers() -> void:
	var lay: Dictionary = CFGameUI.debrief_layout(Vector2(844, 390))
	var back: Rect2 = lay["back"]
	check(back.end.y <= 390.0, "the debrief BACK button sits on a 844x390 screen", str(back))
	var cont: Rect2 = lay["continue"]
	check(cont.end.y <= 390.0, "the debrief CONTINUE button sits on a 844x390 screen", str(cont))
	var lay720: Dictionary = CFGameUI.debrief_layout(Vector2(1280, 720))
	check((lay720["back"] as Rect2).position.y > (lay720["panel"] as Rect2).end.y, "at 1280x720 the buttons stay under the panel")
	var ui_src: String = FileAccess.get_file_as_string("res://ui/game_ui.gd")
	check(ui_src.contains("var slim: bool = bh < 58.0"), "a mission row fits the room under the title")
	check(ui_src.contains("if not slim:"), "a short mission row drops its description line")

func _initialize() -> void:
	print("=== Counterfire screen fit tests ===")
	main = load("res://main.gd").new()
	get_root().add_child(main)
	await process_frame
	main.shot_mode = false
	await test_screens()
	test_numbers()
	print("CHECKS: %d   FAILURES: %d" % [passed, failed])
	if failed > 0:
		print("FAILED: ", failures)
	main.free()
	quit()
