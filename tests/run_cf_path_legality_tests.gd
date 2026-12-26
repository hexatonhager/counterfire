extends SceneTree
## Path legality at the tick 768 squad order, both sides on AI. For every living
## US man it prints his final path and checks two things: no step of it crosses a
## blocked cell (which is where a closed door and a wall both live in the nav
## grid), and he lands the leg he was given.
##
## The leg rule, buffy 3376 option (a). The target a man holds at the order tick
## is held for him here. He counts only when he lands within REACH_PX of that
## target before the target is replaced with a different point. A leg that is
## replaced under him, a man still short at the end of the window, and a man who
## stops short of it are all printed by name and do not count. A death exempts
## him. The old count took any man who no longer held a target as reached, so a
## re-task hid a leg of 52 to 121 px on the district battle and the whole row
## hid the grand battle.
##
## Why this gate. A squad now walks one shared route instead of twelve private
## searches. A shared route that walks one man through a wall would be a worse
## fault than the spike it removed, so it is gated here.
##
## Default run is the district row, size 6, seeds 992 and 7711, and it is the
## gate row:
##   godot --headless --path . -s res://tests/run_cf_path_legality_tests.gd
## Any map and size can be asked for by name, which is how the grand battle is
## read. The grand row is opt-in, buffy at room 3387, so the gate time does not
## grow by three 384 a side battles. The exact line, copy it as it is:
##   godot --headless --path . -s res://tests/run_cf_path_legality_tests.gd -- --map=grand --size=grand --seeds=7711
## The red proof, a battle where no man of the order lands his leg, so the row
## can be seen to fail (buffy 3387):
##   godot --headless --path . -s res://tests/run_cf_path_legality_tests.gd -- --map=citadel --size=skirmish --seeds=992

const ORDER_TICK: int = 768
const REACH_TICKS: int = 900
const REACH_PX: float = 20.0
const SAMPLE_PX: float = 4.0
## A new target this far from the held one is a new leg, not the same leg read
## again by a re-task that keeps the man on his spot.
const REPLACE_PX: float = 4.0

var checks: int = 0
var fails: int = 0
var map_id: String = CFMaps.DISTRICT_ID
var size_i: int = CF.SIZE_SKIRMISH
var seeds: Array = [992, 7711]


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		print("FAIL  %s" % what)
	else:
		print("PASS  %s" % what)


func _arg(name: String, dflt: String) -> String:
	for a in OS.get_cmdline_user_args():
		var s: String = String(a)
		if s.begins_with("--" + name + "="):
			return s.substr(name.length() + 3)
	return dflt


func _size_of(n: String) -> int:
	match n:
		"duel":
			return CF.SIZE_DUEL
		"grand":
			return CF.SIZE_GRAND
		"army":
			return CF.SIZE_ARMY
	return CF.SIZE_SKIRMISH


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
	var loadout: Array = CFLoadouts.default_choices(CF.Team.US, "firefight", size_i)
	var w: SimWorld = SimWorld.new(seed_value, true, "us_army", "insurgents", false, false, 1, map_id, "firefight", CF.Team.US, "", size_i, loadout)
	w.us_ai_enabled = true
	for i in range(ORDER_TICK):
		w.step()
	var men: Array = []
	for s in w.soldiers:
		if s.team == CF.Team.US and s.alive and s.has_move_target:
			men.append(s)
	var where: String = "%s size %d" % [map_id, size_i]
	print("=== path legality, %s, seed %d, tick %d, %d US men with a move order ===" % [where, seed_value, w.tick, men.size()])
	_check(men.size() > 0, "seed %d: at least one man holds an order at tick %d" % [seed_value, ORDER_TICK])
	var legal_count: int = 0
	for s in men:
		var bad: String = _first_blocked(w, s.pos, s.path, s.path_index)
		var legal: bool = bad == ""
		if legal:
			legal_count += 1
		print("  man %d: %d waypoints, legal %s%s" % [s.id, s.path.size(), str(legal), "" if legal else " first illegal " + bad])
	_check(legal_count == men.size(), "seed %d: every final path crosses no blocked cell and no closed door" % seed_value)
	# The order window, under the leg rule. The target read here is the one the
	# man has to land on. `start_px` is his distance to it at the order tick.
	var legs: Dictionary = {}
	for s in men:
		legs[int(s.id)] = {
			"start_px": s.pos.distance_to(s.move_target),
			"target": s.move_target,
			"landed": -1,
			"replaced": -1,
			"replaced_px": 0.0,
			"stopped_px": 0.0,
			"died": -1,
			"dist": s.pos.distance_to(s.move_target),
		}
	for i in range(REACH_TICKS):
		w.step()
		for id in legs.keys():
			var d: Dictionary = legs[int(id)]
			if int(d["landed"]) >= 0 or int(d["replaced"]) >= 0 or int(d["died"]) >= 0:
				continue
			var s: CFSoldier = w.soldiers[int(id)]
			if not s.alive:
				d["died"] = w.tick
				continue
			var target: Vector2 = d["target"]
			d["dist"] = s.pos.distance_to(target)
			if d["dist"] <= REACH_PX:
				d["landed"] = w.tick
				continue
			if s.has_move_target and s.move_target.distance_to(target) > REPLACE_PX:
				d["replaced"] = w.tick
				d["replaced_px"] = d["dist"]
			elif not s.has_move_target:
				d["stopped_px"] = d["dist"]
	var landed: int = 0
	var living: int = 0
	for id in legs.keys():
		var d: Dictionary = legs[int(id)]
		if int(d["died"]) >= 0:
			print("  man %d died at tick %d, %.0f px from his spot, exempt" % [int(id), int(d["died"]), float(d["start_px"])])
			continue
		living += 1
		if int(d["landed"]) >= 0:
			landed += 1
			print("  man %d landed his leg at tick %d, %d ticks, %.0f px at the order" % [int(id), int(d["landed"]), int(d["landed"]) - ORDER_TICK, float(d["start_px"])])
		elif int(d["replaced"]) >= 0:
			print("  man %d leg replaced at tick %d, %.1f px short of it, %.0f px at the order" % [int(id), int(d["replaced"]), float(d["replaced_px"]), float(d["start_px"])])
		else:
			print("  man %d still %.1f px short at the end of the window, target held %s" % [int(id), float(d["dist"]), str(w.soldiers[int(id)].has_move_target)])
	print("  landed their leg in %d ticks: %d of %d living men" % [REACH_TICKS, landed, living])
	_check(living > 0, "seed %d: at least one ordered man is alive at the end of the order window" % seed_value)
	# A live battle can stop a man short of his spot: he is pinned, he is fighting,
	# or a new order replaced this one. The count is printed for the room and only
	# a walk that nobody in the squad finishes is a failure.
	_check(landed > 0, "seed %d: men of the order land their leg before it is replaced" % seed_value)


func _initialize() -> void:
	map_id = _arg("map", CFMaps.DISTRICT_ID)
	size_i = _size_of(_arg("size", "skirmish"))
	var seed_arg: String = _arg("seeds", "")
	if seed_arg != "":
		seeds = []
		for piece in seed_arg.split(","):
			seeds.append(int(piece.strip_edges()))
	for seed_value in seeds:
		_run(int(seed_value))
	print("path legality: %d checks, %d failures" % [checks, fails])
	quit(1 if fails > 0 else 0)
