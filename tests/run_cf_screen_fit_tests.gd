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

## The three sheets a phone can open that the first pass never drew: the field
## guide, the civilian detail panel and the civilian fail end sheet. The guide
## and the panel draw tap boxes, so their boxes have to stay on the screen. The
## fail sheet draws no box on purpose: the whole sheet is the way out, so the
## suite holds that instead, a tap on it lands on the menu.
func test_extra_sheets() -> void:
	for vp in [Vector2(844, 390), Vector2(1280, 720)]:
		main._to_menu()
		main._start_mission("first_contact")
		main.world.ai_enabled = false
		main.screen = "battle"
		await process_frame
		main._handle_ui({"action": "field_guide", "data": null, "rect": Rect2()}, Vector2.ZERO)
		check(main.field_guide_open, "the field guide opens at %dx%d" % [int(vp.x), int(vp.y)])
		await _measure("field guide", vp)
		main._handle_ui({"action": "guide_close", "data": null, "rect": Rect2()}, Vector2.ZERO)
		check(not main.field_guide_open, "the field guide closes from its own button at %dx%d" % [int(vp.x), int(vp.y)])
		main.ui.civ_hud.state = CFCivHud.STATE_LIVE
		main._handle_ui({"action": "civ_detail_toggle", "data": null, "rect": Rect2()}, Vector2.ZERO)
		check(main.civ_detail_open, "the civilian detail panel opens from the chip at %dx%d" % [int(vp.x), int(vp.y)])
		await _measure("civilian detail panel", vp)
		CFPointerOrders._pointer_down(main, 0, vp * 0.5)
		check(not main.civ_detail_open, "a tap outside the civilian panel closes it at %dx%d" % [int(vp.x), int(vp.y)])
		# The fail end sheet: no tap box by design, any tap leaves for the menu.
		main._finish_civ_fail()
		await process_frame
		check(main.screen == "civ_fail", "the civilian fail end sheet shows at %dx%d" % [int(vp.x), int(vp.y)])
		main.ui.size = vp
		main.ui._hits.clear()
		main.ui.queue_redraw()
		await process_frame
		await process_frame
		check(main.ui._hits.is_empty(), "the civilian fail sheet draws no tap box, the whole sheet is the way out", "%d boxes at %dx%d" % [main.ui._hits.size(), int(vp.x), int(vp.y)])
		CFPointerOrders._pointer_down(main, 0, vp * 0.5)
		await process_frame
		check(main.screen == "menu", "a tap on the civilian fail sheet goes back to the menu", main.screen)
		main._to_menu()

## The sheet rects as they stand now, pinned so a later style pass has to keep
## them. A sheet that grows off the screen fails here first.
func test_sheet_numbers() -> void:
	for vp in [Vector2(844, 390), Vector2(1280, 720)]:
		var guide: Rect2 = CFGameUI.field_guide_layout(vp)
		check(guide.position.x >= 0.0 and guide.position.y >= 0.0 and guide.end.x <= vp.x and guide.end.y <= vp.y, "the field guide panel sits on a %dx%d screen" % [int(vp.x), int(vp.y)], str(guide))
		var chip: Rect2 = CFCivHud.chip_rect_limited(vp, 6, 1, 3, CFCivHud.font_scale(vp))
		var rows: int = CFCivDetail.rows(6, 1, 3).size()
		var panel: Rect2 = CFCivDetail.panel_rect(vp, chip, rows, CFCivDetail.scale_for(vp))
		check(panel.position.y >= chip.end.y - 0.5, "the civilian panel sits under the chip at %dx%d" % [int(vp.x), int(vp.y)], str(panel))
		check(panel.position.x >= 0.0 and panel.end.x <= vp.x and panel.end.y <= vp.y, "the civilian panel sits on a %dx%d screen" % [int(vp.x), int(vp.y)], str(panel))
		var scale: float = CFArtHooks.scale_for(vp)
		var plate: Rect2 = CFArtHooks.plate_rect(vp, scale)
		check(plate.position.x >= 0.0 and plate.end.x <= vp.x, "the civilian fail plate keeps a side margin at %dx%d" % [int(vp.x), int(vp.y)], str(plate))
		check(plate.end.y <= vp.y, "the civilian fail plate keeps clear of the bottom edge at %dx%d" % [int(vp.x), int(vp.y)], str(plate))
		var reason: Rect2 = CFArtHooks.reason_rect(vp, scale)
		check(plate.encloses(reason), "the live fail line stays inside the plate at %dx%d" % [int(vp.x), int(vp.y)], str(reason))
		check(CFCivFail.summary_lines(9, 8).size() > 0, "the fail sheet has a summary to draw")

## The two fits that were off before this branch, pinned as numbers.
func test_numbers() -> void:
	var lay: Dictionary = CFGameUI.debrief_layout(Vector2(844, 390))
	var back: Rect2 = lay["back"]
	check(back.end.y <= 390.0, "the debrief BACK button sits on a 844x390 screen", str(back))
	var cont: Rect2 = lay["continue"]
	check(cont.end.y <= 390.0, "the debrief CONTINUE button sits on a 844x390 screen", str(cont))
	var lay720: Dictionary = CFGameUI.debrief_layout(Vector2(1280, 720))
	check((lay720["back"] as Rect2).position.y > (lay720["panel"] as Rect2).end.y, "at 1280x720 the buttons stay under the panel")
	var ui_src: String = CFUiSource.text()
	check(ui_src.contains("var slim: bool = bh < 58.0"), "a mission row fits the room under the title")
	check(ui_src.contains("if not slim:"), "a short mission row drops its description line")

## A draw that hits a script error still returns, so before this guard a red
## draw could leave every fit box where it was and the suite looked green. The
## engine writes a script error to stderr and the script API has no counter for
## it, so the suite draws every screen once more in a child process of itself
## and counts what that child printed. Any script error fails the suite.
const PROBE_ARG: String = "fit-probe"

func _count_script_errors(text: String) -> int:
	var n: int = 0
	for line in text.split("\n"):
		if line.contains("SCRIPT ERROR"):
			n += 1
	return n

func test_no_script_errors() -> void:
	var out: Array = []
	var args: PackedStringArray = PackedStringArray([
		"--headless", "--path", ProjectSettings.globalize_path("res://"),
		"-s", "res://tests/run_cf_screen_fit_tests.gd", "--", PROBE_ARG,
	])
	var code: int = OS.execute(OS.get_executable_path(), args, out, true)
	var text: String = ""
	for chunk in out:
		text += String(chunk)
	var errors: int = _count_script_errors(text)
	check(errors == 0, "drawing every screen prints no script error", str(errors))
	check(code == 0, "the drawing pass ends clean", str(code))

## The child pass: draw every screen and stop. It checks nothing, so the only
## thing it adds is what the engine prints while it draws.
func _probe() -> void:
	main = load("res://main.gd").new()
	get_root().add_child(main)
	await process_frame
	main.shot_mode = false
	await test_screens()
	await test_extra_sheets()
	main.free()
	quit(0)

func _initialize() -> void:
	if OS.get_cmdline_user_args().has(PROBE_ARG):
		await _probe()
		return
	print("=== Counterfire screen fit tests ===")
	main = load("res://main.gd").new()
	get_root().add_child(main)
	await process_frame
	main.shot_mode = false
	await test_screens()
	await test_extra_sheets()
	test_numbers()
	test_sheet_numbers()
	test_no_script_errors()
	print("CHECKS: %d   FAILURES: %d" % [passed, failed])
	if failed > 0:
		print("FAILED: ", failures)
	main.free()
	quit(0 if failed == 0 else 1)
