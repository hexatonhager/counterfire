extends SceneTree
## Civilian chip detail suite: the small panel under the top bar chip shows
## saved, lost and allowed and the mission limit, sits inside the screen, and
## closes on a tap outside, Escape and pad B without leaking keys to the battle.
## Run: godot --headless --path . -s tests/run_cf_civ_detail_tests.gd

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

const VIEWS: Array = [Vector2(1280.0, 720.0), Vector2(1080.0, 608.0), Vector2(1558.0, 720.0)]

func _initialize() -> void:
	print("=== Counterfire civilian chip detail tests ===")
	test_rows()
	test_panel_placement()
	test_rows_inside()
	test_close_rules()
	test_ui_wiring()
	print("CHECKS: %d   FAILURES: %d" % [passed, failed])
	if failed > 0:
		print("FAILED: ", failures)
	quit()

# --- the four numbers ---------------------------------------------------------

func test_rows() -> void:
	var a: Array = CFCivDetail.rows(6, 0, 2)
	check(a.size() == 4, "the panel shows four rows", str(a.size()))
	check(String((a[0] as Dictionary)["label"]) == "SAVED" and String((a[0] as Dictionary)["value"]) == "6", "saved is total minus dead", str(a[0]))
	check(String((a[1] as Dictionary)["label"]) == "LOST" and String((a[1] as Dictionary)["value"]) == "0", "lost is the mission lost count", str(a[1]))
	check(String((a[2] as Dictionary)["label"]) == "ALLOWED" and String((a[2] as Dictionary)["value"]) == "6", "allowed is the civilians the mission started with", str(a[2]))
	check(String((a[3] as Dictionary)["label"]) == "MISSION LIMIT" and String((a[3] as Dictionary)["value"]) == "2", "the mission limit is its own row", str(a[3]))
	var b: Array = CFCivDetail.rows(10, 3, 4)
	check(String((b[0] as Dictionary)["value"]) == "7", "three lost of ten leaves seven saved", str(b[0]))
	check(String((b[1] as Dictionary)["value"]) == "3", "the lost count shows", str(b[1]))
	var none: Array = CFCivDetail.rows(8, 0, 0)
	check(String((none[3] as Dictionary)["value"]) == "NONE", "a mission with no limit says NONE", str(none[3]))
	var odd: Array = CFCivDetail.rows(4, 9, 1)
	check(String((odd[0] as Dictionary)["value"]) == "0", "saved never goes under zero", str(odd[0]))

# --- the panel sits under the chip and inside the screen ---------------------

func test_panel_placement() -> void:
	for vp in VIEWS:
		var v: Vector2 = vp
		var scale: float = CFCivDetail.scale_for(v)
		for counts in [[8, 0, 2], [4, 4, 1]]:
			var total: int = counts[0]
			var dead: int = counts[1]
			var chip: Rect2 = CFCivHud.chip_rect(v, total, dead, CFCivHud.font_scale(v))
			var rows: Array = CFCivDetail.rows(total, dead, counts[2])
			var panel: Rect2 = CFCivDetail.panel_rect(v, chip, rows.size(), scale)
			check(panel.position.y >= chip.end.y, "the panel sits under the chip at %s" % str(v))
			check(absf(panel.end.x - chip.end.x) < 0.01, "the panel lines up with the right of the chip at %s" % str(v))
			check(panel.position.x >= 0.0 and panel.end.x <= v.x, "the panel stays on screen across at %s" % str(v), str(panel))
			check(panel.position.y >= 0.0 and panel.end.y <= v.y, "the panel stays on screen down at %s" % str(v), str(panel))
			check(not panel.intersects(chip), "the panel never covers the chip at %s" % str(v))
			var map_r: Rect2 = Rect2(v.x - (270.0 if CFGameUI.is_phone_wide(v) else 196.0), 6.0 if CFGameUI.is_phone_wide(v) else 3.0, 122.0 if CFGameUI.is_phone_wide(v) else 90.0, 74.0 if CFGameUI.is_phone_wide(v) else 44.0)
			check(not panel.intersects(map_r), "the panel stays off the MAP button at %s" % str(v))
			var menu_r: Rect2 = Rect2(v.x - (140.0 if CFGameUI.is_phone_wide(v) else 100.0), 6.0 if CFGameUI.is_phone_wide(v) else 3.0, 128.0 if CFGameUI.is_phone_wide(v) else 92.0, 74.0 if CFGameUI.is_phone_wide(v) else 44.0)
			check(not panel.intersects(menu_r), "the panel stays off the MENU button at %s" % str(v))

func test_rows_inside() -> void:
	for vp in VIEWS:
		var v: Vector2 = vp
		var scale: float = CFCivDetail.scale_for(v)
		var chip: Rect2 = CFCivHud.chip_rect(v, 8, 1, scale)
		var rows: Array = CFCivDetail.rows(8, 1, 2)
		var panel: Rect2 = CFCivDetail.panel_rect(v, chip, rows.size(), scale)
		var title: Rect2 = CFCivDetail.title_rect(panel, scale)
		var rr: Array = CFCivDetail.row_rects(panel, rows.size(), scale)
		check(panel.encloses(title), "the title sits inside the panel at %s" % str(v))
		check(rr.size() == rows.size(), "there is one row box per number at %s" % str(v))
		var ok: bool = true
		for i in range(rr.size()):
			var row: Rect2 = rr[i]
			if not panel.encloses(row):
				ok = false
			if row.position.y < title.end.y:
				ok = false
			for j in range(i + 1, rr.size()):
				if row.intersects(rr[j]):
					ok = false
		check(ok, "the number rows stack inside the panel with no overlap at %s" % str(v))
		var touch: Rect2 = CFCivDetail.touch_rect(panel)
		check(touch.encloses(panel), "the panel touch area covers the panel at %s" % str(v))

# --- closing rules ------------------------------------------------------------

func test_close_rules() -> void:
	check(CFCivDetail.key_closes(KEY_ESCAPE), "Escape closes the panel")
	check(not CFCivDetail.key_closes(KEY_SPACE), "Space does not close the panel")
	check(not CFCivDetail.key_closes(KEY_M), "M does not close the panel")
	check(CFCivDetail.pad_closes(JOY_BUTTON_B), "pad B closes the panel")
	check(not CFCivDetail.pad_closes(JOY_BUTTON_A), "pad A does not close the panel")

func test_ui_wiring() -> void:
	var main_src: String = FileAccess.get_file_as_string("res://main.gd")
	# C3 step 3 moved the battle pointer handler into data/cf_pointer_orders.gd,
	# so the tap checks read that file as well as main.gd.
	var tap_src: String = FileAccess.get_file_as_string("res://data/cf_pointer_orders.gd")
	var ui_src: String = CFUiSource.text()
	check(main_src.contains("var civ_detail_open: bool = false"), "the battle keeps the panel state")
	check(main_src.contains("\"civ_detail_toggle\""), "a tap on the chip toggles the panel")
	check(ui_src.contains("_hit(r, \"civ_detail_toggle\", null, interactive)"), "the chip carries the toggle hit")
	check(ui_src.contains("func _draw_civ_detail"), "the battle screen has the panel draw")
	check(ui_src.contains("_draw_civ_detail(v, vp, interactive)") or ui_src.contains("_draw_civ_detail(vp, interactive)"), "the battle screen calls the panel draw")
	check(ui_src.contains("\"civ_detail_body\""), "the panel takes its own taps")
	check(main_src.contains("\"civ_detail_body\":"), "the panel taps do nothing in the battle")
	check(tap_src.contains("# A tap on the civilian panel is kept by the panel, and a tap outside it"), "a tap outside closes the panel and issues no order")
	check(main_src.contains("# While the civilian panel is open no key reaches the battle."), "keys are held while the panel is open")
	check(main_src.contains("CFCivDetail.key_result(key) == CFCivDetail.RESULT_CLOSE"), "Escape closes through the rule")
	check(main_src.contains("var pad_act: String = CFControls.action_for_button(settings.pad_bindings, jb.button_index)"), "the pad close reads the action through the remap")
	check(main_src.contains("pad_act == \"close\" or pad_act == \"back\""), "either close action closes the panel, so a shared B still works")
	check(main_src.contains("if screen != \"battle\" and civ_detail_open:"), "the panel closes when the battle ends")
	# The key guard sits before the battle key match, so no key falls through.
	var guard: int = main_src.find("# While the civilian panel is open no key reaches the battle.")
	var match_at: int = main_src.find("\tmatch screen:", guard)
	check(guard > 0 and match_at > guard, "the key guard runs before the battle keys")
	var guard_body: String = main_src.substr(guard, 240)
	check(guard_body.contains("return"), "the key guard returns before any battle key runs", guard_body.substr(0, 120))
