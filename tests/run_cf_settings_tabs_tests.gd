extends SceneTree
## Settings sheet tabs suite: the sheet is three tabs, AUDIO, MISSION and
## CONTROLS, plus the KEYBOARD tab inside CONTROLS, and every one of them fits
## the panel at 844x390 and at 1280x720, so no row and no button lands off a
## phone screen. The tab row opens each page and the footer holds RESET and
## CLOSE on every page.
## Run: godot --headless --path . -s tests/run_cf_settings_tabs_tests.gd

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

## Every page's rows fit the content box and keep a tappable height.
func _page_fits(viewport: Vector2, page: String, count: int, ideal: float, min_h: float) -> void:
	var f: Dictionary = CFGameUI.settings_frame(viewport)
	var area: Rect2 = f["content"]
	var g: Dictionary = CFGameUI.settings_grid(count, area, ideal, min_h, 6.0)
	var row_h: float = float(g["row_h"])
	var per_col: int = int(g["per_col"])
	var used: float = float(per_col) * row_h + 6.0 * float(per_col - 1)
	check(used <= area.size.y + 0.01, "%s rows fit the content box at %dx%d" % [page, int(viewport.x), int(viewport.y)], "used %.1f of %.1f" % [used, area.size.y])
	check(row_h >= min_h - 0.01, "%s rows stay tappable at %dx%d" % [page, int(viewport.x), int(viewport.y)], "row %.1f under %.1f" % [row_h, min_h])

func test_fits() -> void:
	for vp in [Vector2(844, 390), Vector2(1280, 720)]:
		var f: Dictionary = CFGameUI.settings_frame(vp)
		var r: Rect2 = f["panel"]
		var area: Rect2 = f["content"]
		var foot_y: float = float(f["foot_y"])
		check(r.position.y >= 0.0 and r.end.y <= vp.y + 0.01, "the panel sits on a %dx%d screen" % [int(vp.x), int(vp.y)], str(r))
		check(foot_y + CFGameUI.SETTINGS_FOOT_H <= r.end.y + 0.01, "the footer stays inside the panel at %dx%d" % [int(vp.x), int(vp.y)], "%.1f" % [foot_y + CFGameUI.SETTINGS_FOOT_H])
		check(area.end.y <= foot_y - 10.0, "the content box ends above the footer at %dx%d" % [int(vp.x), int(vp.y)])
		check(area.size.y >= 40.0, "the content box has room at %dx%d" % [int(vp.x), int(vp.y)], "%.1f" % area.size.y)
		# The three tabs sit inside the panel and are tall enough to tap.
		var tabs: Array = CFGameUI.settings_tab_area(vp)
		check(tabs.size() == 4, "the sheet has four tabs at %dx%d" % [int(vp.x), int(vp.y)])
		for t in tabs:
			var tr: Rect2 = (t as Dictionary)["rect"]
			check(tr.position.x >= r.position.x and tr.end.x <= r.end.x + 0.01, "tab %s stays inside the panel at %dx%d" % [String((t as Dictionary)["id"]), int(vp.x), int(vp.y)])
			check(tr.size.y >= 40.0, "tab %s is 40 px tall at %dx%d" % [String((t as Dictionary)["id"]), int(vp.x), int(vp.y)])
		# The four tabs of the sheet, by the rows each one draws.
		_page_fits(vp, "audio", 3, 66.0, 42.0)
		_page_fits(vp, "mission", CFGameUI.SETTINGS_MISSION_ROWS.size(), 62.0, 46.0)
		_page_fits(vp, "controls", CFControls.rows(CFControls.defaults()).size(), 46.0, 40.0)
		_page_fits(vp, "keys", CFControls.key_rows(CFControls.key_defaults()).size(), 42.0, 34.0)

func test_behaviour() -> void:
	main._to_menu()
	main.settings_open = true
	main.settings_pad_page = false
	main.settings_keys_page = false
	main.settings_mission_page = false
	check(String(main.settings_page()) == "audio", "the sheet opens on AUDIO", String(main.settings_page()))
	main._handle_ui({"action": "settings_tab", "data": "mission", "rect": Rect2()}, Vector2.ZERO)
	check(String(main.settings_page()) == "mission", "the MISSION tab opens the mission page", String(main.settings_page()))
	main._handle_ui({"action": "settings_tab", "data": "controls", "rect": Rect2()}, Vector2.ZERO)
	check(String(main.settings_page()) == "controls", "the CONTROLS tab opens the pad page", String(main.settings_page()))
	main._handle_ui({"action": "settings_tab", "data": "keys", "rect": Rect2()}, Vector2.ZERO)
	check(String(main.settings_page()) == "keys", "the KEYS tab opens the key page", String(main.settings_page()))
	main._handle_ui({"action": "settings_tab", "data": "controls", "rect": Rect2()}, Vector2.ZERO)
	check(String(main.settings_page()) == "controls", "the CONTROLS tab returns to the pad page", String(main.settings_page()))
	main._handle_ui({"action": "settings_tab", "data": "audio", "rect": Rect2()}, Vector2.ZERO)
	check(String(main.settings_page()) == "audio", "the AUDIO tab returns to the audio page", String(main.settings_page()))
	# The old row actions still work for anything that names them.
	main._handle_ui({"action": "settings_keys_open", "data": null, "rect": Rect2()}, Vector2.ZERO)
	check(String(main.settings_page()) == "keys", "the old KEYBOARD row action still opens the key page", String(main.settings_page()))
	main._handle_ui({"action": "settings_keys_back", "data": null, "rect": Rect2()}, Vector2.ZERO)
	check(String(main.settings_page()) == "controls", "the old BACK action still returns to the pad page", String(main.settings_page()))
	main._handle_ui({"action": "settings_pad_back", "data": null, "rect": Rect2()}, Vector2.ZERO)
	check(String(main.settings_page()) == "audio", "the old BACK action still returns to the audio page", String(main.settings_page()))
	# A wait in progress is dropped when a tab is tapped.
	main._handle_ui({"action": "settings_tab", "data": "controls", "rect": Rect2()}, Vector2.ZERO)
	main._handle_ui({"action": "pad_rebind", "data": "confirm", "rect": Rect2()}, Vector2.ZERO)
	main._handle_ui({"action": "settings_tab", "data": "mission", "rect": Rect2()}, Vector2.ZERO)
	check(String(main.pad_awaiting) == "", "a tab tap drops a pad wait", String(main.pad_awaiting))
	main._handle_ui({"action": "settings_close", "data": null, "rect": Rect2()}, Vector2.ZERO)
	check(not main.settings_open and not bool(main.settings_mission_page) and not bool(main.settings_pad_page), "closing the sheet leaves no tab behind")

func test_source() -> void:
	var ui_src: String = FileAccess.get_file_as_string("res://ui/game_ui.gd")
	check(ui_src.contains("func settings_frame("), "the sheet layout is one function a test can measure")
	check(ui_src.contains("func settings_grid("), "row fitting is one function a test can measure")
	check(ui_src.contains("\"settings_tab\""), "the tab row is wired")
	check(ui_src.contains("func _draw_settings_mission("), "the mission tab is its own sheet")
	check(ui_src.contains("SETTINGS_MISSION_ROWS"), "the mission rows come from a table")
	check(not ui_src.contains("Mission options are saved and apply to the next battle.\\n\t\ty += 22.0\n\t# Controller page"), "the old one column sheet is gone")
	var main_src: String = FileAccess.get_file_as_string("res://main.gd")
	check(main_src.contains("func settings_page() -> String"), "one place says which tab is up")
	check(main_src.contains("\"settings_tab\":"), "the tab action sets the page")

func _initialize() -> void:
	print("=== Counterfire settings tabs tests ===")
	main = load("res://main.gd").new()
	get_root().add_child(main)
	await process_frame
	main.shot_mode = false
	test_fits()
	test_behaviour()
	test_source()
	print("CHECKS: %d   FAILURES: %d" % [passed, failed])
	if failed > 0:
		print("FAILED: ", failures)
	main.free()
	quit()
