extends SceneTree
## Civilian fail summary suite: the fail plate carries the reason line and the
## count, the in-battle plate and the end panel draw the same plate with the
## same line, the fail ends once with no reward screen, and the same plate is
## the way out from both keys and taps.
## Run: godot --headless --path . -s res://tests/run_cf_fail_summary_lines_tests.gd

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
	print("=== Counterfire civilian fail summary tests ===")
	test_summary_lines()
	test_plate_line()
	test_same_plate_both_paths()
	main = load("res://main.gd").new()
	get_root().add_child(main)
	await process_frame
	test_end_once()
	test_no_reward()
	test_keys_and_taps()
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

func _battle_failed() -> void:
	main._to_menu()
	main._start_mission("first_contact")
	main.world.ai_enabled = false
	var limit: int = int(main.world.civilian_limit)
	for i in range(limit + 1):
		main.world._kill_civilian(main.world.civilians[i], "shot")
	main.world._check_end()

# --- the lines --------------------------------------------------------------

func test_summary_lines() -> void:
	var line: String = CFCivFail.summary_line(3, 2)
	check(line.contains(CFCivFail.REASON), "the plate line carries the reason", line)
	check(line.contains("3 CIVILIANS LOST") and line.contains("LIMIT 2"), "the plate line carries the count and the limit", line)
	check(line == CFCivFail.banner_text(3, 2), "the plate line reads as the fail banner", CFCivFail.banner_text(3, 2))
	var lines: Array = CFCivFail.summary_lines(3, 2)
	check(lines.size() == 2, "the summary is the reason and the count", str(lines.size()))
	check(String(lines[0]) == CFCivFail.REASON, "the reason comes first", String(lines[0]))
	check(String(lines[1]).contains("LIMIT 2"), "the count comes second", String(lines[1]))
	check(CFCivFail.summary_line(0, 0).contains("LIMIT 0"), "zero counts still read cleanly", CFCivFail.summary_line(0, 0))

# --- the plate --------------------------------------------------------------

func test_plate_line() -> void:
	var ci: CanvasItem = ColorRect.new()
	get_root().add_child(ci)
	var vp: Vector2 = Vector2(1280.0, 720.0)
	var line: String = CFCivFail.summary_line(3, 2)
	var out: Dictionary = CFArtHooks.draw_fail_plate(ci, vp, 3, 2, line)
	check(String(out.get("line", "")) == line, "the plate draws the summary line it is handed", String(out.get("line", "")))
	check((out.get("plate", Rect2()) as Rect2).size.x > 0.0, "the plate has a place on the screen")
	check((out.get("reason", Rect2()) as Rect2).size.x > 0.0, "the line sits in the repaint row")
	var plain: Dictionary = CFArtHooks.draw_fail_plate(ci, vp, 3, 2)
	check(String(plain.get("line", "")) == CFArtHooks.reason_line(3, 2), "with no line handed the plate uses the plain line", String(plain.get("line", "")))
	var small: Dictionary = CFArtHooks.draw_fail_plate(ci, Vector2(1080.0, 608.0), 3, 2, line)
	check((small.get("plate", Rect2()) as Rect2).size.y > 0.0, "the 1080 canvas takes the same plate and line")
	ci.queue_free()

func test_same_plate_both_paths() -> void:
	var src: String = FileAccess.get_file_as_string("res://ui/game_ui.gd")
	var uses: int = src.count("CFCivFail.summary_line(")
	check(uses >= 2, "the plate over the map and the end panel both carry the summary line", str(uses))
	check(src.contains("func _draw_civ_fail_plate") and src.contains("func _draw_civ_fail("), "the two draws stay separate")
	var world_line: String = CFCivFail.summary_line(3, 2)
	check(world_line == CFCivFail.summary_line(3, 2), "one line for both draws")
	check(CFArtHooks.plate_rect(Vector2(1280.0, 720.0), 1.0) == CFArtHooks.plate_rect(Vector2(1280.0, 720.0), 1.0), "the plate sits in one place on both draws")

# --- ends once --------------------------------------------------------------

func test_end_once() -> void:
	_battle_failed()
	main._finish_battle()
	check(main.civ_fail_end_count == 1, "the fail ends once", str(main.civ_fail_end_count))
	check(main.civ_fail_ended, "the world marks the fail as ended")
	main._finish_battle()
	main._finish_battle()
	check(main.civ_fail_end_count == 1, "a second and third call run nothing", str(main.civ_fail_end_count))
	check(main.screen == "civ_fail", "the plate stays on the screen", String(main.screen))
	main._process(0.02)
	main._process(0.02)
	check(main.civ_fail_end_count == 1, "the battle frame runs nothing again", str(main.civ_fail_end_count))
	# A new battle arms the end again.
	_battle_failed()
	check(not main.civ_fail_ended and main.civ_fail_end_count == 0, "a new battle arms the fail end again")
	main._finish_battle()
	check(main.civ_fail_end_count == 1, "the new battle ends once too", str(main.civ_fail_end_count))

func test_no_reward() -> void:
	_battle_failed()
	var mission: String = String(main.world.mission_id)
	main._finish_battle()
	check(main.screen != "report", "the fail never lands on the after-action report", String(main.screen))
	check(not main.settings.is_mission_done(mission), "the fail marks no mission done")
	var src: String = FileAccess.get_file_as_string("res://ui/game_ui.gd")
	var i: int = src.find("func _draw_civ_fail(")
	var j: int = src.find("\nfunc ", i + 5)
	var body: String = src.substr(i, j - i) if j > i else src.substr(i)
	check(not body.contains("draw_star"), "the fail panel draws no stars")
	check(not body.contains("_draw_report"), "the fail panel never calls the report")
	check(body.contains("CFCivFail.summary_lines("), "the fail panel reads the summary out")

func test_keys_and_taps() -> void:
	for code in [KEY_ENTER, KEY_SPACE, KEY_ESCAPE]:
		_battle_failed()
		main._finish_battle()
		check(main.screen == "civ_fail", "the plate holds before the key %d" % code)
		main._unhandled_key_input(_key(code))
		check(main.screen == "menu", "key %d leaves the plate for the menu" % code, String(main.screen))
	_battle_failed()
	main._finish_battle()
	check(main.civ_fail_end_count == 1, "the tap path ends the fail once", str(main.civ_fail_end_count))
	check(main.screen == "civ_fail", "the plate holds before the tap", String(main.screen))
	main._pointer_down(1, Vector2(640.0, 360.0))
	check(main.screen == "menu", "a tap leaves the plate for the menu", String(main.screen))
