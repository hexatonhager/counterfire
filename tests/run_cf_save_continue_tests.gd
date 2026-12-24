extends SceneTree
## Beta save suite: one record at mission end, a CONTINUE that reads it back, and
## one version guard that refuses a record from another version with a plain line.
## Run: godot --headless --path . -s res://tests/run_cf_save_continue_tests.gd

var passed: int = 0
var failed: int = 0
var failures: Array = []
var main: Node = null

const TEST_PATH: String = "user://cf_save_continue_test.dat"

func check(cond: bool, name: String, detail: String = "") -> void:
	if cond:
		passed += 1
		print("PASS  ", name)
	else:
		failed += 1
		failures.append(name)
		print("FAIL  ", name, ("  [" + detail + "]") if detail != "" else "")

func _initialize() -> void:
	print("=== Counterfire beta save and CONTINUE tests ===")
	_rm(CFSave.PATH)
	_rm(TEST_PATH)
	test_record_round_trip()
	test_version_guard()
	test_damaged_records()
	test_menu_button()
	# The main controller tests share one main, so they run in order here.
	main = load("res://main.gd").new()
	get_root().add_child(main)
	await process_frame
	test_mission_end_writes()
	test_continue_opens_end_card()
	test_refused_record_stays_on_menu()
	_rm(CFSave.PATH)
	_rm(TEST_PATH)
	print("CHECKS: %d   FAILURES: %d" % [passed, failed])
	if failed > 0:
		print("FAILED: ", failures)
	main.free()
	quit()

func _rm(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func _write(path: String, text: String) -> void:
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()

## A mission world that has ended, the same shape a mission end writes.
func _ended_mission_world() -> SimWorld:
	var m: Dictionary = CFMissions.get_mission("first_contact")
	var w: SimWorld = SimWorld.new(4242, false, "us_army", "insurgents", false, false, int(m["difficulty"]), String(m["map"]), String(m["mode"]), int(m["side"]), "first_contact", CF.SIZE_SKIRMISH, [], [])
	w.ai_enabled = false
	for i in range(120):
		w.step()
	w.mission_complete = true
	w.result = "win"
	w.result_reason = "Mission complete."
	w.result_time = float(w.time)
	return w

func test_record_round_trip() -> void:
	var w: SimWorld = _ended_mission_world()
	check(CFSave.save_continue(w, TEST_PATH), "save_continue writes the record")
	check(CFSave.has_continue(TEST_PATH), "has_continue sees the record")
	var rec: Dictionary = CFSave.read(TEST_PATH)
	check(String(rec["status"]) == "ok", "a record this build wrote reads as ok", str(rec["status"]))
	var st: Dictionary = rec["state"]
	check(String(st.get("mission_id", "")) == "first_contact", "the record holds the mission id")
	check(bool(st.get("mission_complete", false)), "the record holds the mission done flag")
	check(int(st.get("save_version", -1)) == SimWorld.SAVE_VERSION, "the record holds this save version")
	check(String(st.get("game_version", "")) == SimWorld.SAVE_GAME_VERSION, "the record holds this game version")
	check(String(CFSave.summary(st)).contains("FIRST CONTACT"), "the menu line names the mission", CFSave.summary(st))
	# The record round trips into a fresh world built the same way.
	var w2: SimWorld = _ended_mission_world()
	check(w2.load_state(st), "the record loads into a fresh world")
	check(String(w2.mission_id) == "first_contact" and bool(w2.mission_complete), "mission id and done flag come back")
	check(String(w2.result) == "win" and String(w2.result_reason) == "Mission complete.", "result and reason come back")
	check(int(w2.tick) == int(w.tick) and is_equal_approx(float(w2.time), float(w.time)), "tick and clock come back", "%d / %.2f" % [int(w2.tick), float(w2.time)])
	check(w2.objectives.size() == w.objectives.size(), "objective rows come back", "%d / %d" % [w2.objectives.size(), w.objectives.size()])
	check(int(w2.civilian_limit) == int(w.civilian_limit), "the civilian limit comes back")
	check(JSON.stringify(w2.stats) == JSON.stringify(w.stats), "the stat block comes back whole")
	var d: Dictionary = CFDebrief.build(w2)
	check(not d.is_empty(), "the restored world builds the end card")
	check(String(d.get("title", "")) == String(CFDebrief.build(w).get("title", "")), "the end card title matches the battle that made it")

func test_version_guard() -> void:
	var w: SimWorld = _ended_mission_world()
	var st: Dictionary = w.save_state()
	var newer: Dictionary = st.duplicate(true)
	newer["save_version"] = SimWorld.SAVE_VERSION + 1
	_write(TEST_PATH, var_to_str(newer))
	var rec: Dictionary = CFSave.read(TEST_PATH)
	check(String(rec["status"]) == "version", "a record from another save version is refused", str(rec["status"]))
	check(String(rec["message"]) == CFSave.MSG_VERSION, "the refusal gives the plain version line", String(rec["message"]))
	check((rec["state"] as Dictionary).is_empty(), "a refused record gives no state to load")
	var older: Dictionary = st.duplicate(true)
	older["save_version"] = 0
	_write(TEST_PATH, var_to_str(older))
	check(String(CFSave.read(TEST_PATH)["status"]) == "version", "a record from an older save version is refused too")
	var other_game: Dictionary = st.duplicate(true)
	other_game["game_version"] = "0.10.0"
	_write(TEST_PATH, var_to_str(other_game))
	var rec2: Dictionary = CFSave.read(TEST_PATH)
	check(String(rec2["status"]) == "version", "a record from another game version is refused", str(rec2["status"]))
	# The guard reads both version fields and nothing else.
	var good: Dictionary = st.duplicate(true)
	check(CFSave.version_ok(good), "the guard passes a record this build wrote")
	check(not CFSave.version_ok({}), "the guard refuses a record with no version fields")
	check(String(CFSave.read("user://no_such_record.dat")["status"]) == "missing", "a missing record reads as missing")
	check(String(CFSave.read("user://no_such_record.dat")["message"]) == CFSave.MSG_MISSING, "the missing line is the plain one")

func test_damaged_records() -> void:
	_write(TEST_PATH, "(this is not a save)")
	check(String(CFSave.read(TEST_PATH)["status"]) == "broken", "junk text is a damaged record")
	_write(TEST_PATH, "Object(RefCounted)")
	check(String(CFSave.read(TEST_PATH)["status"]) == "broken", "a record that names an object is damaged")
	_write(TEST_PATH, var_to_str({"save_version": SimWorld.SAVE_VERSION, "game_version": SimWorld.SAVE_GAME_VERSION, "bad": [1, "two", Callable()]}))
	check(String(CFSave.read(TEST_PATH)["status"]) == "broken", "a record with a non plain value is damaged")
	var big: String = ""
	while big.length() < SimWorld.SAVE_MAX_BYTES + 16:
		big += "0123456789abcdef"
	_write(TEST_PATH, big)
	check(String(CFSave.read(TEST_PATH)["status"]) == "broken", "a record over the size cap is damaged")
	_rm(TEST_PATH)

func test_mission_end_writes() -> void:
	_rm(CFSave.PATH)
	main._to_menu()
	check(not main.continue_available and String(main.continue_sub) == "", "the menu has no CONTINUE before a mission ends")
	main._start_mission("first_contact")
	main.world.ai_enabled = false
	for i in range(60):
		main.world.step()
	main.world.mission_complete = true
	main.world.result = "win"
	main.world.result_reason = "Mission complete."
	main.world.result_time = float(main.world.time)
	main._finish_battle()
	check(FileAccess.file_exists(CFSave.PATH), "a mission end writes the record")
	check(main.screen == "debrief", "the mission ends on the end card", String(main.screen))
	check(main.continue_available, "the menu now offers CONTINUE")
	check(String(main.continue_sub).contains("FIRST CONTACT"), "the CONTINUE line names the mission", String(main.continue_sub))
	var saved_tick: int = int(main.world.tick)
	var saved_result: String = String(main.world.result)
	main._to_menu()
	check(main.continue_available and String(main.continue_sub).contains("FIRST CONTACT"), "the record is still there after a menu visit")
	main._continue_save()
	check(main.screen == "debrief", "CONTINUE opens the end card", String(main.screen))
	check(String(main.world.mission_id) == "first_contact", "CONTINUE restores the mission")
	check(int(main.world.tick) == saved_tick, "CONTINUE restores the tick", "%d / %d" % [int(main.world.tick), saved_tick])
	check(String(main.world.result) == saved_result and bool(main.world.mission_complete), "CONTINUE restores the result")
	var d: Dictionary = CFDebrief.build(main.world)
	check(not d.is_empty() and String(d.get("title", "")).contains("FIRST CONTACT"), "the restored end card reads the mission again")

func test_continue_opens_end_card() -> void:
	# The end card CONTINUE after a restored record still goes to the next
	# mission, so the record leaves the player where the mission left them.
	main._continue_save()
	check(main.screen == "debrief", "a second CONTINUE still opens the end card", String(main.screen))
	main._debrief_continue()
	check(main.screen == "menu", "the end card CONTINUE returns to the menu", String(main.screen))
	check(main.menu_page == "mission_detail" or main.menu_page == "missions", "it opens the next mission or the list", String(main.menu_page))

func test_refused_record_stays_on_menu() -> void:
	var st: Dictionary = _ended_mission_world().save_state()
	st["save_version"] = SimWorld.SAVE_VERSION + 1
	_write(CFSave.PATH, var_to_str(st))
	main._to_menu()
	check(not main.continue_available, "a refused record offers no CONTINUE")
	check(String(main.continue_sub) == CFSave.MSG_VERSION, "the menu says why in plain words", String(main.continue_sub))
	main._continue_save()
	check(main.screen == "menu", "CONTINUE on a refused record stays on the menu", String(main.screen))
	var src: String = FileAccess.get_file_as_string("res://ui/game_ui.gd")
	check(src.contains("\"continue_save\""), "the menu draws a CONTINUE button")
	check(src.contains("game.get(\"continue_sub\")"), "the menu shows the CONTINUE line")
	var msrc: String = FileAccess.get_file_as_string("res://main.gd")
	check(msrc.contains("CFSave.save_continue(world)"), "the mission end writes the record")
	_rm(CFSave.PATH)

func test_menu_button() -> void:
	var phone: Vector2 = Vector2(844, 390)
	var rs5: Array = CFGameUI.main_menu_layout(phone, 146.0, true)
	var rs4: Array = CFGameUI.main_menu_layout(phone, 146.0, false)
	var desk: Array = CFGameUI.main_menu_layout(Vector2(1280, 720), 180.0, true)
	check(rs5.size() == 5, "the phone menu lays out five rows with a record")
	check(rs4.size() == 4, "the phone menu keeps four rows with no record")
	check(desk.size() == 5 and (desk[4] as Rect2).end.y <= 720.0, "a tall screen fits five rows in one column", str(desk[4]))
	var inside: bool = true
	var small: bool = false
	for r in rs5:
		var rr: Rect2 = r
		if rr.end.x > phone.x - 8.0 or rr.end.y > phone.y - 8.0:
			inside = false
		if rr.size.y < 44.0 or rr.size.x < 140.0:
			small = true
	check(inside, "every phone row stays on the screen")
	check(not small, "every phone row keeps a 44 px tap height and a readable width")
	check((rs5[0] as Rect2).position.y <= (rs4[0] as Rect2).position.y + 60.0, "CONTINUE sits at the top of the phone menu")
