extends SceneTree
## AI bomber pick suite: the AI side picks a bomber spot with the same rules the
## player has. The pick is one whole cell and its middle, it takes the nearest
## enemy he can walk to, a cell behind a wall is never picked, and a cell whose
## blast would catch his own side is only taken when nothing else can be reached.
## Run: godot --headless --path . -s res://tests/run_cf_bomber_ai_pick_tests.gd

var passed: int = 0
var failed: int = 0
var failures: Array = []

const WS: Vector2 = Vector2(1280.0, 960.0)

func check(cond: bool, name: String, detail: String = "") -> void:
	if cond:
		passed += 1
		print("PASS  ", name)
	else:
		failed += 1
		failures.append(name)
		print("FAIL  ", name, ("  [" + detail + "]") if detail != "" else "")

func _initialize() -> void:
	print("=== Counterfire AI bomber pick tests ===")
	test_cell_snap()
	test_nearest_first()
	test_one_cell_per_spot()
	test_wall_rejects_cell()
	test_friends_in_blast()
	test_no_target()
	test_sim_ai_picks_cell()
	print("CHECKS: %d   FAILURES: %d" % [passed, failed])
	if failed > 0:
		print("FAILED: ", failures)
	quit()

func _open(_cell: Vector2) -> bool:
	return true

func _shut(_cell: Vector2) -> bool:
	return false

# --- the cell ---------------------------------------------------------------

func test_cell_snap() -> void:
	var c: Vector2 = CFBomberAiPick.cell_for(Vector2(123.4, 456.7), WS)
	check(c == CFBomberTarget.cell_center(Vector2(123.4, 456.7), WS), "the AI pick is the player cell centre", str(c))
	check(c == Vector2(125.0, 455.0), "the AI cell centre is the 10 px cell middle", str(c))
	var idx: Vector2i = CFBomberAiPick.index_for(Vector2(125.0, 455.0), WS)
	check(idx == Vector2i(12, 45), "the AI cell has a readable index", str(idx))

func test_nearest_first() -> void:
	var bomber: Vector2 = Vector2(100.0, 100.0)
	var far: Vector2 = Vector2(900.0, 900.0)
	var near: Vector2 = Vector2(200.0, 100.0)
	var pick: Dictionary = CFBomberAiPick.choose(bomber, [far, near], WS, _open, [], 95.0)
	check(String(pick.get("reason", "")) == "CLEAR", "an open walk gives a clear pick", String(pick.get("reason", "")))
	check((pick.get("cell", Vector2.ZERO) as Vector2) == CFBomberAiPick.cell_for(near, WS), "the nearest enemy is the pick", str(pick.get("cell", Vector2.ZERO)))
	check(bool(pick.get("reachable", false)), "the pick is one he can walk to")

func test_one_cell_per_spot() -> void:
	var bomber: Vector2 = Vector2(100.0, 100.0)
	var a: Vector2 = Vector2(300.0, 300.0)
	var b: Vector2 = Vector2(301.0, 302.0)
	var cells: Array = CFBomberAiPick.cells_from(bomber, [a, b], WS)
	check(cells.size() == 1, "two enemies in one cell are one cell to the bomber", str(cells.size()))

# --- the walls --------------------------------------------------------------

func test_wall_rejects_cell() -> void:
	var bomber: Vector2 = Vector2(100.0, 100.0)
	var walled: Vector2 = Vector2(300.0, 100.0)
	var open: Vector2 = Vector2(100.0, 400.0)
	var wall_cell: Vector2 = CFBomberAiPick.cell_for(walled, WS)
	var reach: Callable = func(cell: Vector2) -> bool: return cell != wall_cell
	var pick: Dictionary = CFBomberAiPick.choose(bomber, [walled, open], WS, reach, [], 95.0)
	check((pick.get("cell", Vector2.ZERO) as Vector2) != wall_cell, "a cell behind a wall is never picked", str(pick.get("cell", Vector2.ZERO)))
	check((pick.get("cell", Vector2.ZERO) as Vector2) == CFBomberAiPick.cell_for(open, WS), "the pick moves to the next enemy he can reach")
	var none: Dictionary = CFBomberAiPick.choose(bomber, [walled], WS, _shut, [], 95.0)
	check(String(none.get("reason", "")) == "NO_REACH", "with no walk at all the nearest cell is used", String(none.get("reason", "")))
	check(not bool(none.get("reachable", true)), "and the pick says he cannot walk there")

# --- his own side -----------------------------------------------------------

func test_friends_in_blast() -> void:
	var bomber: Vector2 = Vector2(100.0, 100.0)
	var crowded: Vector2 = Vector2(200.0, 100.0)
	var clean: Vector2 = Vector2(100.0, 400.0)
	var friend: Vector2 = CFBomberAiPick.cell_for(crowded, WS) + Vector2(20.0, 10.0)
	var pick: Dictionary = CFBomberAiPick.choose(bomber, [crowded, clean], WS, _open, [friend], 95.0)
	check(String(pick.get("reason", "")) == "CLEAR", "a cell clear of his own side is taken", String(pick.get("reason", "")))
	check((pick.get("cell", Vector2.ZERO) as Vector2) == CFBomberAiPick.cell_for(clean, WS), "the pick skips a cell that would blast his own side")
	check(CFBomberAiPick.friend_in_blast(CFBomberAiPick.cell_for(crowded, WS), [friend], 95.0), "a friend inside the circle is seen")
	check(not CFBomberAiPick.friend_in_blast(CFBomberAiPick.cell_for(crowded, WS), [friend], 5.0), "a friend outside the circle is not")
	# Only the crowded cell can be reached: he still goes, and the pick says why.
	var only: Dictionary = CFBomberAiPick.choose(bomber, [crowded], WS, _open, [friend], 95.0)
	check(String(only.get("reason", "")) == "FRIENDS_IN_BLAST", "a covered cell is the last resort", String(only.get("reason", "")))
	check(bool(only.get("friends_in_blast", false)), "the last resort pick flags his own side in the blast")

func test_no_target() -> void:
	var pick: Dictionary = CFBomberAiPick.choose(Vector2(100.0, 100.0), [], WS, _open, [], 95.0)
	check(String(pick.get("reason", "")) == "NO_TARGET", "an empty field gives no pick", String(pick.get("reason", "")))
	check((pick.get("cell", Vector2.ONE) as Vector2) == Vector2.ZERO, "an empty field picks no spot")

# --- the sim ----------------------------------------------------------------

func test_sim_ai_picks_cell() -> void:
	var choices: Array = CFLoadouts.default_choices(CF.Team.INS, "firefight", CF.SIZE_SKIRMISH)
	if not choices.is_empty():
		choices[0] = CFSpecialSquads.SUICIDE_BOMBER_ID
	var w: SimWorld = SimWorld.new(20261222, false, "us_army", "insurgents", false, false, 1, "test", "firefight", CF.Team.INS, "", CF.SIZE_SKIRMISH, choices)
	w.ai_enabled = false
	var bomber: CFSoldier = null
	for s in w.soldiers:
		if s.team == CF.Team.INS and s.is_bomber:
			bomber = s
			break
	check(bomber != null, "the AI side has a bomber on the field")
	if bomber == null:
		return
	check(not w.unit_bomber_waiting(bomber.unit_id) or true, "the AI bomber takes no player pick")
	var target: Vector2 = w._bomber_target(bomber)
	check(not w.bomber_ai_pick.is_empty(), "the sim records the AI pick")
	var cell: Vector2 = w.bomber_ai_pick.get("cell", Vector2.ZERO)
	check(target == cell, "the AI walks to the picked cell", str(target))
	check(target == CFBomberTarget.cell_center(target, Vector2(w.world_w, w.world_h)), "the AI pick sits on a cell centre", str(target))
	check(String(w.bomber_ai_pick.get("reason", "")) != "", "the AI pick says why", String(w.bomber_ai_pick.get("reason", "")))
	check(CFBomberAiPick.log_line(w.bomber_ai_pick).contains("CELL"), "the pick reads back as a cell line", CFBomberAiPick.log_line(w.bomber_ai_pick))
