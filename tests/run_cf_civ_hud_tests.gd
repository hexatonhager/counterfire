extends SceneTree
## Civilian HUD count suite: the chip states, the 4 s lost hold, the zero state,
## the sim fail at the limit, and the chip geometry and art lookup.
## Run: godot --headless --path . -s tests/run_cf_civ_hud_tests.gd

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
	print("=== Counterfire civilian HUD tests ===")
	test_live_state()
	test_lost_state()
	test_lost_holds_four_seconds()
	test_zero_state()
	test_off_state()
	test_count_from_sim()
	test_fail_over_limit()
	test_no_fail_at_or_under_limit()
	test_geometry()
	test_art_by_name()
	test_hud_wiring()
	print("CHECKS: %d   FAILURES: %d" % [passed, failed])
	if failed > 0:
		print("FAILED: ", failures)
	quit()

func _mission_world(mission_id: String = "first_contact") -> SimWorld:
	var w: SimWorld = SimWorld.new(20261219, false, "us_army", "insurgents", false, false, 1, "test", "firefight", CF.Team.US, mission_id, CF.SIZE_SKIRMISH, [])
	w.ai_enabled = false
	return w

# --- one check per state -----------------------------------------------------

func test_live_state() -> void:
	check(CFCivHud.state_for(6, 0, 0.0) == "live", "state: no loss is live")
	check(CFCivHud.label(6, 0) == "CIVILIANS 6", "live label shows the live count", CFCivHud.label(6, 0))
	check(CFCivHud.color_for("live") == CFTheme.COL_TEXT, "live text is the top bar text colour")
	check(CFCivHud.color_for("live") == CFCivHud.COL_LIVE, "live colour is the art set value #e2dccb")
	var t: CFCivHud = CFCivHud.new()
	check(t.update(6, 0, 0.0) == "live" and t.text() == "CIVILIANS 6", "tracker: a fresh battle with 6 civilians reads live")
	check(t.lost_left == 0.0 and not t.is_lost(), "tracker: no hold is running before a death")

func test_lost_state() -> void:
	check(CFCivHud.state_for(6, 1, 4.0) == "lost", "state: a death with hold time left is lost")
	check(CFCivHud.label(6, 1) == "CIVILIANS 5", "lost label shows the live count after the death", CFCivHud.label(6, 1))
	check(CFCivHud.color_for("lost") == CFCivHud.COL_LOST, "lost text is red #c96a5c")
	check(CFCivHud.border_for("lost") == CFCivHud.COL_LOST, "lost edge is full red")
	check(CFCivHud.border_for("live") != CFCivHud.COL_LOST, "live edge is the quiet border")
	check(String(CFCivHud.mark_paths("lost")[0]).ends_with("civilian_lost_32.png"), "lost uses the lost mark by name", str(CFCivHud.mark_paths("lost")))
	var t: CFCivHud = CFCivHud.new()
	t.update(6, 0, 0.016)
	check(t.update(6, 1, 0.016) == "lost", "tracker: a rise in the dead count turns the chip lost", t.state)
	check(t.lost_left > 3.9 and t.lost_left <= 4.0, "tracker: the hold starts at 4 s", str(t.lost_left))
	check(t.text() == "CIVILIANS 5", "tracker: the lost chip shows 5 of 6 alive")

func test_lost_holds_four_seconds() -> void:
	var t: CFCivHud = CFCivHud.new()
	t.update(6, 0, 0.0)
	t.update(6, 1, 0.0)
	var steps: int = 0
	while t.is_lost() and steps < 400:
		t.update(6, 1, 0.05)
		steps += 1
	var held: float = float(steps) * 0.05
	check(held >= 3.9 and held <= 4.05, "lost holds about 4 s after a death", "%.2f s" % held)
	check(t.state == "live", "after the hold the chip returns to live", t.state)
	check(t.text() == "CIVILIANS 5", "the count stays at 5 after the hold")
	# A second death during the hold restarts the hold.
	var t2: CFCivHud = CFCivHud.new()
	t2.update(6, 0, 0.0)
	t2.update(6, 1, 0.0)
	t2.update(6, 1, 2.0)
	check(t2.is_lost() and t2.lost_left > 1.9 and t2.lost_left <= 2.0, "the hold runs down while no one else dies", str(t2.lost_left))
	t2.update(6, 2, 0.0)
	check(t2.is_lost() and t2.lost_left == 4.0, "a second death restarts the 4 s hold", str(t2.lost_left))
	check(t2.text() == "CIVILIANS 4", "the second death drops the count to 4")

func test_zero_state() -> void:
	check(CFCivHud.state_for(6, 6, 0.0) == "zero", "state: no civilians alive is zero")
	check(CFCivHud.state_for(6, 6, 3.0) == "zero", "zero wins over a running lost hold")
	check(CFCivHud.label(6, 6) == "CIVILIANS 0", "zero label shows 0", CFCivHud.label(6, 6))
	check(CFCivHud.color_for("zero") == CFTheme.COL_MUTED, "zero text is the muted colour")
	check(CFCivHud.color_for("zero") == CFCivHud.COL_ZERO, "zero colour is the art set value #948f7e")
	check(CFCivHud.border_for("zero") != CFCivHud.COL_LOST, "zero edge is not red")
	var t: CFCivHud = CFCivHud.new()
	for d in range(1, 7):
		t.update(6, d, 0.1)
	check(t.state == "zero", "tracker: the chip reaches zero when all 6 are dead", t.state)
	check(t.lost_left == 0.0, "tracker: no hold is left at zero", str(t.lost_left))
	check(t.text() == "CIVILIANS 0", "tracker: the zero chip reads CIVILIANS 0")

func test_off_state() -> void:
	check(CFCivHud.state_for(0, 0, 0.0) == "off", "state: a battle with no civilians is off")
	var t: CFCivHud = CFCivHud.new()
	check(t.update(0, 0, 0.1) == "off", "tracker: a custom game with no civilians draws no chip")
	check(t.state == "off" and t.text() == "CIVILIANS 0", "tracker: off state text is harmless")
	check(CFCivHud.mark_paths("off").is_empty(), "off has no mark")

# --- the count comes from the sim -------------------------------------------

func test_count_from_sim() -> void:
	var w: SimWorld = _mission_world()
	var t: CFCivHud = CFCivHud.new()
	check(t.update(w.civilian_total, w.civilian_dead, 0.0) == "live", "sim: first contact with 6 civilians starts live")
	check(t.total == 6 and t.text() == "CIVILIANS 6", "sim: the HUD reads civilian_total 6", t.text())
	w._kill_civilian(w.civilians[0], "shot")
	check(t.update(w.civilian_total, w.civilian_dead, 0.0) == "lost", "sim: one civilian killed turns the chip lost")
	check(t.text() == "CIVILIANS 5", "sim: the chip reads 5 of 6 alive", t.text())
	w._kill_civilian(w.civilians[1], "blast")
	check(t.update(w.civilian_total, w.civilian_dead, 0.0) == "lost", "sim: a second death keeps the lost state")
	check(t.text() == "CIVILIANS 4", "sim: the chip reads 4 of 6 alive", t.text())
	# Counts changing with a fresh battle reset the chip.
	var w2: SimWorld = _mission_world()
	check(t.update(w2.civilian_total, w2.civilian_dead, 0.0) == "live" and t.text() == "CIVILIANS 6", "sim: a new battle resets the chip to live")

# --- the mission fail at the limit ------------------------------------------

func test_fail_over_limit() -> void:
	var w: SimWorld = _mission_world()
	var limit: int = w.civilian_limit
	check(limit == 3 and w.civilian_total == 6, "sim: first contact allows 3 deaths of 6 civilians", "%d / %d" % [limit, w.civilian_total])
	for i in range(limit + 1):
		w._kill_civilian(w.civilians[i], "shot")
	check(w.civilian_dead == limit + 1, "sim: dead count passes the limit", str(w.civilian_dead))
	check(w.result == "", "sim: the fail is decided at the end check, not inside the kill")
	w._check_end()
	check(w.civilian_failed, "sim: losses past the limit fail the mission")
	check(w.result == "ins" and not w.player_won(), "sim: the player loses the failed mission", w.result)
	check(w.result_reason == "TOO MANY CIVILIANS LOST  ·  4 OF 3  ·  MISSION FAILED", "sim: the fail reason is one plain line with the count and the limit", w.result_reason)
	check(w.result_reason.contains("4 OF 3") and w.result_reason.contains("TOO MANY CIVILIANS LOST") and w.result_reason.contains("MISSION FAILED"), "sim: the fail reason names the dead, the limit and the fail", w.result_reason)
	var t: CFCivHud = CFCivHud.new()
	t.update(w.civilian_total, w.civilian_dead, 0.0, w.civilian_limit)
	check(t.state == "lost" or t.state == "live", "hud: on a failed mission the chip shows the live count or the lost state, not zero", t.state)
	check(t.text() == "CIVILIANS LOST 4 OF 3", "hud: the failed mission chip reads the lost count of the limit", t.text())

func test_no_fail_at_or_under_limit() -> void:
	var w: SimWorld = _mission_world()
	var limit: int = w.civilian_limit
	for i in range(limit):
		w._kill_civilian(w.civilians[i], "shot")
	w._check_end()
	check(w.civilian_dead == limit and not w.civilian_failed, "sim: losses at the limit do not fail the mission")
	check(w.result == "", "sim: the battle goes on at the limit", w.result)
	check(w.civilian_total - w.civilian_dead == 3, "sim: 3 civilians are still alive at the limit")
	var t: CFCivHud = CFCivHud.new()
	t.update(w.civilian_total, w.civilian_dead, 0.0, w.civilian_limit)
	check(t.state == "live" and t.text() == "CIVILIANS LOST 3 OF 3", "hud: a battle opened with 3 already dead shows the lost count of the limit", t.state + " / " + t.text())
	# One fewer death is well under the limit.
	var w2: SimWorld = _mission_world()
	w2._kill_civilian(w2.civilians[0], "shot")
	w2._check_end()
	check(w2.result == "" and not w2.civilian_failed, "sim: a single loss under the limit does not fail the mission", w2.result)

# --- geometry from the art doc ----------------------------------------------

func test_geometry() -> void:
	check(CFCivHud.font_scale(Vector2(1280, 720)) == 1.0, "scale: 1280x720 draws at 1.0")
	check(CFCivHud.font_scale(Vector2(1600, 720)) == 1.3, "scale: a phone-wide screen draws at 1.3")
	check(CFCivHud.chip_size(6, 0, 1.0) == Vector2(119, 40), "size: 1.0 chip with one digit is 119x40", str(CFCivHud.chip_size(6, 0, 1.0)))
	check(CFCivHud.chip_size(6, 0, 1.3) == Vector2(146, 42), "size: 1.3 chip with one digit is 146x42", str(CFCivHud.chip_size(6, 0, 1.3)))
	var wide: CFCivHud = CFCivHud.new()
	var size2: Vector2 = CFCivHud.chip_size(12, 0, 1.0)
	check(size2.x == 126.0 and size2.y == 40.0, "size: a two digit count widens the chip by 7 px at 1.0", str(size2))
	var r1280: Rect2 = CFCivHud.chip_rect(Vector2(1280, 720), 6, 0, 1.0)
	check(r1280 == Rect2(953, 5, 119, 40), "1280: chip sits at 953, 5 as the art doc table says", str(r1280))
	check(r1280.end.x + 12.0 == 1084.0, "1280: chip right edge is 12 px left of MAP at 1084")
	check(r1280.position.y >= 0.0 and r1280.end.y <= 50.0, "1280: chip fits in the 50 px top bar")
	var r1080: Rect2 = CFCivHud.chip_rect(Vector2(1080, 720), 6, 0, 1.0)
	check(r1080.end.x + 12.0 == 884.0, "1080: chip right edge is 12 px left of MAP at 884", str(r1080))
	check(r1080.position.x > 566.0, "1080: chip clears the worst case objective line at 566", str(r1080.position.x))
	var rphone: Rect2 = CFCivHud.chip_rect(Vector2(1600, 720), 6, 0, 1.3)
	check(rphone.size == Vector2(146, 42) and rphone.position.y == 22.0, "phone: 42 px chip centres in the 86 px bar", str(rphone))
	check(rphone.end.x + 12.0 == CFCivHud.map_x(Vector2(1600, 720), 1.3), "phone: right edge stays 12 px left of MAP")
	check(wide.alive(6, 2) == 4 and wide.alive(3, 5) == 0, "alive count never goes below zero")
	check(CFCivHud.font_px(1.0) == 15 and CFCivHud.font_px(1.3) == 20, "text size is 15 at 1.0 and 20 at 1.3")

# --- art loaded by name, drawn fallback when absent -------------------------

func test_art_by_name() -> void:
	check(CFCivHud.mark_paths("live")[0] == "res://art/cfcivilhud/civilian_32.png", "live mark looks for the chip set by name")
	check(CFCivHud.mark_paths("live")[1] == "res://art/cfcivilmarker/civilian_32.png", "live mark falls to the marker set by name")
	check(CFCivHud.mark_paths("lost")[0] == "res://art/cfcivilhud/civilian_lost_32.png", "lost mark looks for the lost file by name")
	check(CFCivHud.mark_paths("lost")[1] == "res://art/cfcivilmarker/civilian_lost_32.png", "lost mark falls to the marker set by name")
	check(CFCivHud.mark_paths("zero") == CFCivHud.mark_paths("live"), "zero uses the plain live mark, not the lost one")
	for st in ["live", "lost", "zero"]:
		var any_art: bool = false
		for p in CFCivHud.mark_paths(st):
			if ResourceLoader.exists(String(p)):
				any_art = true
		var loaded: Texture2D = CFCivHud.load_mark(st)
		check((loaded != null) == any_art, "%s: the mark loads when the art is on the branch, else the drawn mark is used" % st)
		if loaded != null:
			check(loaded.get_width() == 32 and loaded.get_height() == 32, "%s: the loaded mark is 32 px" % st)
	check(CFCivHud.load_texture(["res://art/does_not_exist.png"]) == null, "a missing name returns null so the drawn fallback runs")
	# A real PNG at a path that exists loads, so the by-name load works.
	var img: Image = Image.create(8, 8, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.8, 0.2, 0.2, 1.0))
	var tmp_path: String = "user://civhud_probe_32.png"
	var err: int = img.save_png(tmp_path)
	check(err == OK, "a probe PNG saves for the load test")
	var probe: Texture2D = CFCivHud.load_texture(["res://art/does_not_exist.png", tmp_path])
	check(probe != null, "the by-name loader takes the first path that exists")
	# The drawn fallback runs without error on a canvas item.
	var ci: Control = Control.new()
	CFCivHud.draw_mark(ci, Vector2(16, 16), "live", CFCivHud.COL_LIVE)
	CFCivHud.draw_mark(ci, Vector2(16, 16), "lost", CFCivHud.COL_LOST)
	CFCivHud.draw_mark(ci, Vector2(16, 16), "zero", CFCivHud.COL_ZERO)
	check(true, "the drawn mark runs for live, lost and zero")
	ci.free()

# --- the HUD and the fail banner are wired ----------------------------------

func test_hud_wiring() -> void:
	var ui: CFGameUI = CFGameUI.new()
	check(ui.civ_hud != null and ui.civ_hud.state == "off", "the HUD holds a civilian chip tracker that starts off")
	check(CFHudDraw.new().has_method("_draw_civ_chip"), "the HUD draws the civilian chip in the top bar")
	ui.free()
	var src: String = CFUiSource.text()
	check(src.contains("civ_hud.update(int(w.civilian_total), int(w.civilian_dead), delta, int(w.get(\"civilian_limit\")))"), "the HUD reads the count and the limit from the sim every frame")
	check(src.contains("_draw_civ_chip(v, vp, interactive)") or src.contains("_draw_civ_chip(vp, interactive)"), "the top bar calls the civilian chip draw")
	check(src.count("CIVILIANS %d/%d") == 0, "the slim top bar reads the lost line from the rule, not the old text")
	var main_src: String = FileAccess.get_file_as_string("res://main.gd")
	check(main_src.contains("\"civilian_killed\":"), "main handles the civilian_killed event with a plain words banner")
	check(main_src.contains("CIVILIAN KILLED  ·  %d OF %d ALLOWED"), "a death under or at the limit says how many are allowed")
	check(main_src.contains("world.result_reason"), "a death past the limit shows the sim fail reason in plain words")
