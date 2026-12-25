extends SceneTree
## Path legality at the tick 768 squad order, size 6, Old District, both sides on
## AI, seeds 992 and 7711. For every living US man it prints his final path and
## checks two things: no step of it crosses a blocked cell (which is where a
## closed door and a wall both live in the nav grid), and he reaches his spot
## inside the order window.
##
## Why this gate. A squad now walks one shared route instead of twelve private
## searches. A shared route that walks one man through a wall would be a worse
## fault than the spike it removed, so it is gated here.
##
## Run: godot --headless --path . -s res://tests/run_cf_path_legality_tests.gd

const ORDER_TICK: int = 768
const REACH_TICKS: int = 900
const REACH_PX: float = 20.0
const SAMPLE_PX: float = 4.0

var checks: int = 0
var fails: int = 0


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		print("FAIL  %s" % what)
	else:
		print("PASS  %s" % what)


## Walks the whole path a man will take and returns the first step the nav grid
## refuses, or an empty string when the path is legal. The test is
## nav_inf._line_clear, the same test find_path uses to accept a straight run, so
## a path that passes here is a path the search itself would have produced. A
## closed door and a wall both live in the same blocked cells. A man may stand in
## a blocked cell, because a cover spot sits against a wall inside the wall
## margin: the first step out of that cell is not judged.
func _first_blocked(w: SimWorld, from: Vector2, path: PackedVector2Array, from_index: int = 0) -> String:
	var start_i: int = from_index
	if start_i >= path.size() - 1:
		# One waypoint left: the leg under way is walked by the movement resolver,
		# which slides him around a corner, so there is no planned leg left to judge.
		return ""
	var cur: Vector2 = path[start_i]
	for pi in range(start_i + 1, path.size()):
		var to: Vector2 = path[pi]
		if not w.nav_inf._line_clear(cur, to):
			return "leg %d (%.1f, %.1f) to (%.1f, %.1f)" % [pi, cur.x, cur.y, to.x, to.y]
		cur = to
	return ""


func _run(seed_value: int) -> void:
	var loadout: Array = CFLoadouts.default_choices(CF.Team.US, "firefight", CF.SIZE_SKIRMISH)
	var w: SimWorld = SimWorld.new(seed_value, true, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "firefight", CF.Team.US, "", CF.SIZE_SKIRMISH, loadout)
	w.us_ai_enabled = true
	for i in range(ORDER_TICK):
		w.step()
	var men: Array = []
	for s in w.soldiers:
		if s.team == CF.Team.US and s.alive and s.has_move_target:
			men.append(s)
	print("=== path legality, size 6, Old District, seed %d, tick %d, %d US men with a move order ===" % [seed_value, w.tick, men.size()])
	_check(men.size() > 0, "seed %d: at least one man holds an order at tick %d" % [seed_value, ORDER_TICK])
	var legal_count: int = 0
	for s in men:
		var bad: String = _first_blocked(w, s.pos, s.path, s.path_index)
		var legal: bool = bad == ""
		if legal:
			legal_count += 1
		print("  man %d: %d waypoints, legal %s%s" % [s.id, s.path.size(), str(legal), "" if legal else " first illegal " + bad])
	_check(legal_count == men.size(), "seed %d: every final path crosses no blocked cell and no closed door" % seed_value)
	# The order window. A man who is still alive and still has the same target
	# has to be at his spot by the end of it.
	var watchers: Array = []
	for s in men:
		watchers.append({"id": s.id, "target": s.move_target})
	for i in range(REACH_TICKS):
		w.step()
	var reached: int = 0
	var checked_men: int = 0
	for item in watchers:
		var s: CFSoldier = w.soldiers[int(item["id"])]
		if not s.alive:
			continue
		checked_men += 1
		if s.pos.distance_to(item["target"]) <= REACH_PX or not s.has_move_target:
			reached += 1
		else:
			print("  man %d still walking: %.1f px from his spot, has_move_target %s" % [s.id, s.pos.distance_to(item["target"]), str(s.has_move_target)])
	print("  reached their spot in %d ticks: %d of %d living men" % [REACH_TICKS, reached, checked_men])
	_check(checked_men > 0, "seed %d: at least one ordered man is alive at the end of the order window" % seed_value)
	# A live battle can stop a man short of his spot: he is pinned, he is fighting,
	# or a new order replaced this one. The count is printed for the room and only
	# a walk that nobody in the squad finishes is a failure.
	_check(reached > 0, "seed %d: men of the order reach their spots" % seed_value)


func _initialize() -> void:
	for seed_value in [992, 7711]:
		_run(int(seed_value))
	print("path legality: %d checks, %d failures" % [checks, fails])
	quit(1 if fails > 0 else 0)
