extends SceneTree
## Cost of one call each, at 384 a side on the district map, seed 7711.
## Measurement only. Run: godot --headless --path . -s res://tools/cf_call_cost.gd

const SIZE: int = 384
const WARMUP: int = 90
const REPEAT: int = 40

func _initialize() -> void:
	var loadout: Array = CFLoadouts.default_choices(CF.Team.US, "firefight", SIZE)
	var w: SimWorld = SimWorld.new(7711, true, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "firefight", CF.Team.US, "", SIZE, loadout)
	for i in range(WARMUP):
		w.step()
	print("--- district: %d buildings, %d covers, %d soldiers, %d vehicles" % [w.buildings.size(), w.covers.size(), w.soldiers.size(), w.vehicles.size()])

	var men: Array = []
	for s in w.soldiers:
		if s.alive:
			men.append(s)
	print("--- %d alive" % men.size())

	# One call each, over the living men, repeated.
	var t_names: Array = ["_soldier_terrain_slow", "_resolve_soldier_position", "_update_soldier_status", "_update_soldier_combat", "_spot_floor_ok(unit check skip)"]
	var acc: Dictionary = {}
	for n in t_names:
		acc[n] = 0.0

	for rep in range(REPEAT):
		var t0: int = Time.get_ticks_usec()
		for s in men:
			w._soldier_terrain_slow(s.pos)
		acc["_soldier_terrain_slow"] += float(Time.get_ticks_usec() - t0) / 1000.0
		t0 = Time.get_ticks_usec()
		for s in men:
			w._resolve_soldier_position(s.pos + Vector2(1, 0), s)
		acc["_resolve_soldier_position"] += float(Time.get_ticks_usec() - t0) / 1000.0
		t0 = Time.get_ticks_usec()
		for s in men:
			w._update_soldier_status(s, w.step_dt * 2.0)
		acc["_update_soldier_status"] += float(Time.get_ticks_usec() - t0) / 1000.0
		t0 = Time.get_ticks_usec()
		for s in men:
			w._update_soldier_combat(s, w.step_dt * 2.0)
		acc["_update_soldier_combat"] += float(Time.get_ticks_usec() - t0) / 1000.0

	var n: float = float(men.size() * REPEAT)
	for k in t_names:
		print("  %-28s %.3f ms per call, %.1f ms for all living men a tick" % [String(k), float(acc[k]) / n, float(acc[k]) / float(REPEAT)])

	# The building blockers list, called from every movement resolve.
	var b: CFBuilding = w.buildings[0]
	var t1: int = Time.get_ticks_usec()
	for i in range(2000):
		b.movement_blockers(0)
	print("  movement_blockers(0)          %.4f ms per call" % (float(Time.get_ticks_usec() - t1) / 1000.0 / 2000.0))
	# Whole world passes, one call each.
	t1 = Time.get_ticks_usec()
	w._refresh_building_occupancy()
	print("  _refresh_building_occupancy   %.3f ms" % (float(Time.get_ticks_usec() - t1) / 1000.0))
	t1 = Time.get_ticks_usec()
	w._refresh_all_cover_and_stance(w.step_dt * 3.0)
	print("  _refresh_all_cover_and_stance %.3f ms" % (float(Time.get_ticks_usec() - t1) / 1000.0))
	t1 = Time.get_ticks_usec()
	w._update_objectives(w.step_dt)
	print("  _update_objectives            %.3f ms" % (float(Time.get_ticks_usec() - t1) / 1000.0))
	t1 = Time.get_ticks_usec()
	w._check_end()
	print("  _check_end                    %.3f ms" % (float(Time.get_ticks_usec() - t1) / 1000.0))
	t1 = Time.get_ticks_usec()
	w._refresh_spotting()
	print("  _refresh_spotting             %.3f ms" % (float(Time.get_ticks_usec() - t1) / 1000.0))
	t1 = Time.get_ticks_usec()
	w._update_unit_timers(w.step_dt)
	print("  _update_unit_timers           %.3f ms" % (float(Time.get_ticks_usec() - t1) / 1000.0))
	quit()
