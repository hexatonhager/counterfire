extends SceneTree
## Where the time goes in one sim step. The step order is copied from
## SimWorld.step() and every section is timed on its own, so the biggest cost
## can be named before anything is changed. Profiling tool only.
## Run: godot --headless --path . -s res://tools/cf_step_profile.gd

var acc: Dictionary = {}

func _add(name: String, t0: int) -> void:
	var d: int = Time.get_ticks_usec() - t0
	acc[name] = int(acc.get(name, 0)) + d
	if d > int(acc.get("max_" + name, 0)):
		acc["max_" + name] = d

var cuts: bool = false
var army: bool = false

func _profile_step(w: SimWorld) -> void:
	var half: bool = cuts and army
	var sdt: float = CF.DT * 2.0 if half else CF.DT
	var t: int = Time.get_ticks_usec()
	w.tick += 1
	w.time += CF.DT
	if w.tick % (6 if w.battle_size >= CF.SIZE_GRAND else w.SPOT_CHECK_EVERY) == 0:
		t = Time.get_ticks_usec()
		w._refresh_spotting()
		_add("spotting", t)
	t = Time.get_ticks_usec()
	w._update_spot_timers(CF.DT)
	w._refresh_unit_spot_state(CF.DT)
	_add("spot_timers", t)
	t = Time.get_ticks_usec()
	if w.ai_enabled:
		w._ai_timer += CF.DT
		if w._ai_timer >= float(w.AI_EVERY) * CF.DT:
			w._ai_timer = 0.0
			w._queue_ai()
		w._run_ai_job()
	_add("ai", t)
	t = Time.get_ticks_usec()
	if w.tick % w.STATUS_EVERY == 0:
		w._assign_medics()
		w._check_surrenders()
		w._update_body_alarms()
	_add("status_4hz", t)
	t = Time.get_ticks_usec()
	w._update_unit_timers(CF.DT)
	_add("unit_timers", t)
	t = Time.get_ticks_usec()
	var mov_dt: float = CF.DT * 2.0 if w.battle_size >= CF.SIZE_GRAND else CF.DT
	for s in w.soldiers:
		if s.alive:
			if w.battle_size >= CF.SIZE_GRAND and ((s.id + w.tick) & 1) != 0:
				continue
			w._update_soldier_movement(s, mov_dt)
	for v in w.vehicles:
		w._update_vehicle_movement(v, CF.DT)
	_add("movement", t)
	t = Time.get_ticks_usec()
	w._update_civilians(CF.DT)
	w._update_bombers(CF.DT)
	w._update_buildings(CF.DT)
	_add("civ_bomber_bldg", t)
	t = Time.get_ticks_usec()
	if w.battle_size >= CF.SIZE_GRAND and w.tick % 2 == 1:
		w._cover_skip_dt += CF.DT
	else:
		w._refresh_all_cover_and_stance(CF.DT + w._cover_skip_dt)
		w._cover_skip_dt = 0.0
	_add("cover_stance", t)
	t = Time.get_ticks_usec()
	if w.battle_size < CF.SIZE_GRAND:
		w._refresh_building_occupancy()
	w._update_mines(CF.DT)
	_add("mines_occ", t)
	t = Time.get_ticks_usec()
	for s in w.soldiers:
		if s.alive:
			if half and ((s.id + w.tick) & 1) != 0:
				continue
			w._update_soldier_status(s, sdt)
	w._update_supply_points(CF.DT)
	_add("soldier_status", t)
	t = Time.get_ticks_usec()
	for s in w.soldiers:
		if s.alive:
			if half and ((s.id + w.tick) & 1) != 0:
				continue
			w._update_soldier_combat(s, sdt)
	for v in w.vehicles:
		w._update_vehicle_combat(v, CF.DT)
	_add("combat", t)
	t = Time.get_ticks_usec()
	w._update_projectiles(CF.DT)
	w._update_support_systems(CF.DT)
	_add("projectiles_support", t)
	t = Time.get_ticks_usec()
	w._update_objectives(CF.DT)
	w._update_effects(CF.DT)
	if w.map_id != CFMaps.GRAND_ID or w.tick % 6 == 0 or w.tick <= 2:
		if not half or w.tick % 2 == 0:
			w._refresh_building_occupancy()
	w._check_end()
	_add("objectives_occupancy", t)

func _report(total_ticks: int, ms_total: float) -> void:
	print("--- step sections, %.2f ms per step, %d ticks ---" % [ms_total / float(total_ticks), total_ticks])
	var rows: Array = []
	for k in acc.keys():
		if String(k).begins_with("max_"):
			continue
		rows.append([float(int(acc[k])) / 1000.0 / float(total_ticks), String(k)])
	rows.sort_custom(func(a, b): return float(a[0]) > float(b[0]))
	for r in rows:
		print("  %7.2f ms  %s   (worst tick %.2f ms)" % [float(r[0]), String(r[1]), float(int(acc.get("max_" + String(r[1]), 0))) / 1000.0])

func _initialize() -> void:
	var per_side: int = int(OS.get_environment("CF_MEN_PER_SIDE")) if OS.get_environment("CF_MEN_PER_SIDE") != "" else 384
	var ticks: int = int(OS.get_environment("CF_TICKS")) if OS.get_environment("CF_TICKS") != "" else 120
	var w: SimWorld = SimWorld.new(992, true, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "firefight", CF.Team.US, "", CF.SIZE_GRAND)
	var us_squads: Array = CFWorldScenario.player_squad_ids(w)
	var ins_squads: Array = CFWorldScenario.team_squad_ids(w, CF.Team.INS)
	var entry: Dictionary = CFFactions.roster("insurgents", 1)[0]
	var made: int = 0
	while _men(w, CF.Team.US) < per_side:
		var uid: int = int(us_squads[made % us_squads.size()])
		var p: Vector2 = w.clamp_world(Vector2(80.0 + float(made % 20) * 40.0, 200.0 + float(made / 20) * 30.0), 32.0)
		var s: CFSoldier = w._spawn_soldier(CF.Team.US, uid, entry, p, 0.0)
		(w.units[uid]["member_ids"] as Array).append(s.id)
		made += 1
	var made2: int = 0
	while _men(w, CF.Team.INS) < per_side:
		var uid2: int = int(ins_squads[made2 % ins_squads.size()])
		var p2: Vector2 = w.clamp_world(Vector2(3000.0 + float(made2 % 20) * 40.0, 1200.0 + float(made2 / 20) * 30.0), 32.0)
		var s2: CFSoldier = w._spawn_soldier(CF.Team.INS, uid2, entry, p2, PI)
		(w.units[uid2]["member_ids"] as Array).append(s2.id)
		made2 += 1
	army = OS.get_environment("CF_ARMY") == "1"
	cuts = OS.get_environment("CF_CUTS") == "1"
	if army and OS.get_environment("CF_REALWORLD") == "1":
		var loadout: Array = CFLoadouts.default_choices(CF.Team.US, "firefight", CF.SIZE_ARMY)
		w = SimWorld.new(7711, true, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "firefight", CF.Team.US, "", CF.SIZE_ARMY, loadout)
	if army:
		w.battle_size = CF.SIZE_ARMY
	print("=== step profile, %d men a side, army %s, cuts %s ===" % [per_side, str(army), str(cuts)])
	for i in range(10):
		w.step()
	if OS.get_environment("CF_REAL") == "1":
		acc.clear()
		var r0: int = Time.get_ticks_usec()
		for i in range(ticks):
			w.step()
		var r1: int = Time.get_ticks_usec()
		print("REAL step %.2f ms per step over %d ticks" % [float(r1 - r0) / 1000.0 / float(ticks), ticks])
		return
	acc.clear()
	var t0: int = Time.get_ticks_usec()
	for i in range(ticks):
		_profile_step(w)
	var t1: int = Time.get_ticks_usec()
	_report(ticks, float(t1 - t0) / 1000.0)

func _men(w: SimWorld, team: int) -> int:
	var n: int = 0
	for s in w.soldiers:
		if s != null and s.team == team:
			n += 1
	return n
