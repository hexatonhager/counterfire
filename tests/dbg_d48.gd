extends SceneTree
func _initialize() -> void:
	var loadout: Array = CFLoadouts.default_choices(CF.Team.US, "firefight", CF.SIZE_SKIRMISH)
	var w: SimWorld = SimWorld.new(992, true, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "firefight", CF.Team.US, "", CF.SIZE_SKIRMISH, loadout)
	w.us_ai_enabled = false
	w.issue_move_order(CF.UNIT_ALPHA, Vector2(640.0, 560.0), 0.0, 1.0)
	for s in w.soldiers:
		if not s.alive or s.unit_id != CF.UNIT_ALPHA or s.assigned_spot != 48:
			continue
		var sp: Dictionary = w.cover_spots[48]
		print("keys ", sp.keys())
		print("stand ", sp.get("stand"), " gate ", sp.get("gate"), " leglen ", (sp["leg"] as PackedVector2Array).size() if sp.has("leg") else -1)
		print("move_target ", s.move_target, " path ", s.path)
		print("clear from path end to target ", w.nav_inf.is_clear_path(s.path[s.path.size()-1], s.move_target))
	quit(0)
