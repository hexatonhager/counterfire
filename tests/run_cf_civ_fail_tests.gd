extends SceneTree
## Civilian fail end panel suite: the over-limit fail shows the lost count, the
## limit and the reason on the fail plate art, says it once, holds on the map and
## goes to the menu, and never shows the after-action report or the stars.
## Run: godot --headless --path . -s res://tests/run_cf_civ_fail_tests.gd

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
	print("=== Counterfire civilian fail panel tests ===")
	test_sim_fail()
	test_lines()
	test_art_on_branch()
	test_hook_draws_art()
	main = load("res://main.gd").new()
	get_root().add_child(main)
	await process_frame
	test_no_report_screen()
	test_banner_once()
	test_leave_to_menu()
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
	main.civ_fail_banner_shown = false
	main.civ_fail_banner_count = 0

func test_sim_fail() -> void:
	main = load("res://main.gd").new()
	get_root().add_child(main)
	await process_frame
	_battle_failed()
	check(bool(main.world.civilian_failed), "sim: losses past the limit fail the mission")
	check(int(main.world.civilian_dead) == 4 and int(main.world.civilian_limit) == 3, "sim: four lost against a limit of three", "%d / %d" % [int(main.world.civilian_dead), int(main.world.civilian_limit)])
	check(CFCivFail.is_fail(main.world), "the panel reads this world as a civilian fail")
	check(String(main.world.result) != "" and not main.world.player_won(), "the player lost the mission")

func test_lines() -> void:
	var line: String = CFCivFail.count_line(3, 2)
	check(line.contains("3 LOST OF 2"), "the plate line carries the lost count and the limit", line)
	check(CFCivFail.banner_text(3, 2).contains("3 LOST OF 2"), "the banner carries the count and the limit", CFCivFail.banner_text(3, 2))
	check(CFCivFail.banner_text(3, 2).contains(CFCivFail.REASON), "the banner carries the reason")
	check(CFCivFail.reason_line().contains("NOT A TARGET"), "the panel carries the reason in plain words")
	check(CFCivFail.count_line(0, 0) == "TOO MANY CIVILIANS LOST  ·  0 LOST OF 0", "zero counts still read cleanly", CFCivFail.count_line(0, 0))

func test_art_on_branch() -> void:
	for scale in [1.0, 1.3]:
		var paths: Array = CFArtHooks.FAIL_PLATE_ART[scale]
		var tex: Texture2D = CFArtHooks.load_texture(paths)
		check(tex != null, "the fail plate art loads at scale %0.1f" % scale, String(CFArtHooks.first_path(paths)))
		if tex != null:
			check(tex.get_size() == Vector2(CFArtHooks.PLATE_SIZE[scale]), "the art is the plate size the hook expects", str(tex.get_size()))
	check(CFArtHooks.load_texture(["res://art/cfcivfailbanner/marks/civilian_lost_48.png"]) != null, "the civilian lost mark ships on the branch")

func test_hook_draws_art() -> void:
	var ci: CanvasItem = ColorRect.new()
	get_root().add_child(ci)
	var out: Dictionary = CFArtHooks.draw_fail_plate(ci, Vector2(1280.0, 720.0), 3, 2)
	check(bool(out.get("loaded", false)), "the plate draws from its art, not the stand-in", String(out.get("name", "")))
	check(String(out.get("drew", "")) == "art", "the fail plate reports art", String(out.get("drew", "")))
	var plate: Rect2 = out.get("plate", Rect2())
	check(plate.size == Vector2(880.0, 98.0), "the plate is 880 x 98 at 1280", str(plate.size))
	var plate2: Dictionary = CFArtHooks.draw_fail_plate(ci, Vector2(1080.0, 608.0), 3, 2)
	check(bool(plate2.get("loaded", false)), "the 1080 canvas draws from the 1.3 art too")
	check(String(CFArtHooks.reason_line(3, 2)).contains("LIMIT 2"), "the repainted line is the live one, never the baked sample")
	ci.queue_free()

func test_no_report_screen() -> void:
	_battle_failed()
	main._finish_battle()
	check(main.screen == "civ_fail", "the fail ends on the fail panel, not the report", String(main.screen))
	check(main.screen != "report", "there is no after-action report for this fail")
	var src: String = CFUiSource.text()
	check(src.contains("_draw_civ_fail(v, w, h)") or src.contains("_draw_civ_fail(self, w, h)") or src.contains("_draw_civ_fail(w, h)"), "the fail panel has its own draw path")
	check(not src.contains("func _draw_civ_fail(w: float, h: float) -> void:\n\tdraw_rect(Rect2(0, 0, w, h), Color(0.02, 0.03, 0.045, 0.62))\n\tCFTheme.draw_star"), "the fail panel draws no stars")
	# The report source still exists for wins; the fail path simply never uses it.
	check(src.contains("func _draw_report"), "the report stays for missions the player wins")

func test_banner_once() -> void:
	_battle_failed()
	main._process(0.02)
	check(main.civ_fail_banner_count == 1, "the fail banner shows once", str(main.civ_fail_banner_count))
	check(main.banner_text.contains("OF 3") and main.banner_text.contains("TOO MANY CIVILIANS LOST"), "the banner names the count and the limit", main.banner_text)
	main._process(0.02)
	main._process(0.02)
	check(main.civ_fail_banner_count == 1, "a second and third frame show it no more", str(main.civ_fail_banner_count))
	# A new battle arms it again.
	main._start_mission("first_contact")
	check(not main.civ_fail_banner_shown and main.civ_fail_banner_count == 0, "a new battle arms the banner again")

func test_leave_to_menu() -> void:
	_battle_failed()
	main._finish_battle()
	check(main.screen == "civ_fail", "the panel holds on the map")
	main._unhandled_key_input(_key(KEY_ESCAPE))
	check(main.screen == "menu", "Escape leaves the fail panel for the menu", String(main.screen))
	_battle_failed()
	main._finish_battle()
	main._unhandled_key_input(_key(KEY_ENTER))
	check(main.screen == "menu", "Enter leaves the fail panel for the menu", String(main.screen))
	_battle_failed()
	main._finish_battle()
	CFPointerOrders._pointer_down(main, 1, Vector2(640.0, 360.0))
	check(main.screen == "menu", "a tap leaves the fail panel for the menu", String(main.screen))
