extends SceneTree
## Skirmish opening suite (gap 3): the 6 vs 6 opening on a big map.
##
## What this proves: a skirmish on any of the four big maps is fought around
## the middle of the map, one squad a side, and reaches first contact inside
## 45 s. It also proves the grand size still starts on the map's own spawn
## points and keeps its own staging lines, and that the Test map now has an
## enemy vehicle.
##
## Run: godot --headless --path . -s res://tests/run_cf_skirmish_opening_tests.gd

const BIG_MAPS: Array = ["district", "valley", "citadel", "grand"]
const CONTACT_LIMIT: float = 45.0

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

func _world(size: int, map_id: String) -> SimWorld:
	var loadout: Array = CFLoadouts.default_choices(CF.Team.US, "firefight", size)
	var w: SimWorld = SimWorld.new(4101, true, "us_army", "insurgents", false, false, 1, map_id, "firefight", CF.Team.US, "", size, loadout)
	w.us_ai_enabled = true
	return w

func _map_mid(map_id: String) -> Vector2:
	var md: Dictionary = CFMaps.get_map(map_id)
	return ((md["us_spawn"] as Vector2) + (md["ins_spawn"] as Vector2)) * 0.5

func _initialize() -> void:
	print("=== Counterfire skirmish opening tests ===")

	# The lane itself, on each big map.
	for map_id in BIG_MAPS:
		var w: SimWorld = _world(6, map_id)
		var us: Vector2 = w.skirmish_home(CF.Team.US)
		var ins: Vector2 = w.skirmish_home(CF.Team.INS)
		var mid: Vector2 = _map_mid(map_id)
		check(us != Vector2.INF and ins != Vector2.INF, map_id + ": a 6 vs 6 has a skirmish start")
		check(absf(us.distance_to(ins) - 1100.0) <= 80.0, map_id + ": the two squads start 1100 px apart", str(us.distance_to(ins)))
		check(us.distance_to(mid) <= 650.0 and ins.distance_to(mid) <= 650.0, map_id + ": both squads start near the middle of the map", str(us.distance_to(mid)) + " / " + str(ins.distance_to(mid)))
		check(us.distance_to(ins) > 550.0, map_id + ": the opening is unseen at t0", str(us.distance_to(ins)))
		check(w.map_us_stage().x < w.map_ins_stage().x, map_id + ": the US staging point is on the US side of the enemy's")
		var us_spotted: int = 0
		for s in w.soldiers:
			if s.is_effective() and s.spot_timer(CF.Team.INS) > 0.001:
				us_spotted += 1
		check(us_spotted == 0, map_id + ": no US man is spotted by the enemy at t0", str(us_spotted))

	# The fight itself: first shot inside 45 s on every big map at 6.
	for map_id in BIG_MAPS:
		var w: SimWorld = _world(6, map_id)
		var ticks: int = int(CONTACT_LIMIT / CF.DT)
		var first_shot: float = -1.0
		for i in range(ticks):
			w.step()
			if first_shot < 0.0 and (int(w.stats[0]["shots"]) + int(w.stats[1]["shots"])) > 0:
				first_shot = w.time
		check(w.first_contact_time >= 0.0 and w.first_contact_time < CONTACT_LIMIT, map_id + ": 6 vs 6 reaches first contact inside 45 s", str(w.first_contact_time))
		check(first_shot >= 0.0 and first_shot < CONTACT_LIMIT, map_id + ": 6 vs 6 fires the first shot inside 45 s", str(first_shot))
		var closed: float = 0.0
		closed = w.unit_effective_centroid(CF.UNIT_ALPHA).distance_to(w.unit_effective_centroid(CF.UNIT_RED_CELL))
		check(closed < 1100.0, map_id + ": 6 vs 6 closes the gap", str(closed))

	# The grand size keeps the map's own spawn points and staging lines.
	for map_id in BIG_MAPS:
		var w32: SimWorld = _world(CF.SIZE_GRAND, map_id)
		var md: Dictionary = CFMaps.get_map(map_id)
		check(w32.skirmish_home(CF.Team.US) == Vector2.INF, map_id + ": no skirmish lane at the grand size")
		var us_c: Vector2 = w32.unit_effective_centroid(CF.UNIT_ALPHA)
		var ins_c: Vector2 = w32.unit_effective_centroid(CF.UNIT_RED_CELL)
		var mid32: Vector2 = _map_mid(map_id)
		check(us_c.distance_to(mid32) > 800.0, map_id + ": the grand US squads still start back on their own edge", str(us_c.distance_to(mid32)))
		check(ins_c.distance_to(mid32) > 800.0, map_id + ": the grand enemy squads still start back on their own edge", str(ins_c.distance_to(mid32)))
	check(_world(CF.SIZE_GRAND, CFMaps.DISTRICT_ID).map_us_stage() == Vector2(620.0, 540.0), "district keeps its own US staging point at the grand size")
	check(_world(CF.SIZE_GRAND, CFMaps.GRAND_ID).map_ins_stage() == Vector2(6790.0, 4080.0), "grand keeps its own enemy staging point at the grand size")

	# The Test map: no skirmish lane, and the enemy now has a vehicle.
	var wt: SimWorld = _world(6, CFMaps.TEST_ID)
	check(wt.skirmish_home(CF.Team.US) == Vector2.INF, "the Test map has no skirmish lane")
	var ins_vehicles: int = 0
	var us_vehicles: int = 0
	for v in wt.vehicles:
		if v.team == CF.Team.INS:
			ins_vehicles += 1
		else:
			us_vehicles += 1
	check(ins_vehicles == 1, "the Test map gives the enemy one vehicle", str(ins_vehicles))
	check(us_vehicles == 1, "the Test map still gives the US its main tank", str(us_vehicles))
	var ins_kind: String = ""
	for v in wt.vehicles:
		if v.team == CF.Team.INS:
			ins_kind = String(v.kind)
	check(ins_kind == "technical_mg", "the enemy Test map vehicle is a technical", ins_kind)

	print("=== skirmish opening: %d passed, %d failed ===" % [passed, failed])
	if failed > 0:
		print("FAILURES: ", ", ".join(failures))
	quit(1 if failed > 0 else 0)
