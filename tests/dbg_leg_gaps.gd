extends SceneTree
## Debug: where a man's path ends against his own spot, per man.

func _initialize() -> void:
	for size_key in [CF.SIZE_SKIRMISH, CF.SIZE_GRAND]:
		var loadout: Array = CFLoadouts.default_choices(CF.Team.US, "firefight", size_key)
		var w: SimWorld = SimWorld.new(992, true, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "firefight", CF.Team.US, "", size_key, loadout)
		w.us_ai_enabled = false
		w.issue_move_order(CF.UNIT_ALPHA, Vector2(640.0, 560.0), 0.0, 1.0)
		var gaps: Array = []
		for s in w.soldiers:
			if not s.alive or not s.has_move_target or s.path.size() == 0 or s.unit_id != CF.UNIT_ALPHA:
				continue
			var end_pt: Vector2 = s.path[s.path.size() - 1]
			var inter: bool = s.assigned_spot >= 0 and bool(w.cover_spots[s.assigned_spot].get("interior", false))
			gaps.append("spot %d interior %s spot_blocked %s gap %.2f path_pts %d" % [s.assigned_spot, str(inter), str(w.nav_inf.is_blocked_point(s.move_target)), end_pt.distance_to(s.move_target), s.path.size()])
		print("size %d: %d men" % [size_key, gaps.size()])
		for g in gaps:
			print("  " + String(g))
	quit(0)
