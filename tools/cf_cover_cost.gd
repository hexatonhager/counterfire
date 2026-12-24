extends SceneTree
## Cover pass internals at 384 a side, district, seed 7711. Measurement only.
## Run: godot --headless --path . -s res://tools/cf_cover_cost.gd

func _initialize() -> void:
	var loadout: Array = CFLoadouts.default_choices(CF.Team.US, "firefight", 384)
	var w: SimWorld = SimWorld.new(7711, true, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "firefight", CF.Team.US, "", 384, loadout)
	for i in range(90):
		w.step()
	var men: Array = []
	for s in w.soldiers:
		if s.alive:
			men.append(s)
	print("--- cover_spots %d, spot_grid cells %d, alive %d" % [w.cover_spots.size(), w._spot_grid.size(), men.size()])
	var reps: int = 20
	# is_effective alone
	var t: int = Time.get_ticks_usec()
	for r in range(reps):
		for s in men:
			var _e: bool = s.is_effective()
	print("  is_effective               %.4f ms per call" % (float(Time.get_ticks_usec() - t) / 1000.0 / float(reps * men.size())))
	t = Time.get_ticks_usec()
	for r in range(reps):
		for s in men:
			w._refresh_soldier_cover(s)
	var cover_ms: float = float(Time.get_ticks_usec() - t) / 1000.0 / float(reps)
	print("  _refresh_soldier_cover     %.3f ms per pass over all men, %.4f ms per call" % [cover_ms, cover_ms / float(men.size())])
	var m: CFSoldier = men[0]
	t = Time.get_ticks_usec()
	for r in range(2000):
		w._spot_cell(m.pos)
	print("  _spot_cell                 %.4f ms per call" % (float(Time.get_ticks_usec() - t) / 1000.0 / 2000.0))
	t = Time.get_ticks_usec()
	for r in range(20):
		w._refresh_all_cover_and_stance(w.step_dt * 3.0)
	print("  _refresh_all_cover_and_stance %.3f ms" % (float(Time.get_ticks_usec() - t) / 1000.0 / 20.0))
	quit()
