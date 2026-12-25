extends SceneTree
func _initialize() -> void:
	var loadout: Array = CFLoadouts.default_choices(CF.Team.US, "firefight", CF.SIZE_SKIRMISH)
	var w: SimWorld = SimWorld.new(992, true, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "firefight", CF.Team.US, "", CF.SIZE_SKIRMISH, loadout)
	for idx in [48, 36, 324]:
		var sp: Dictionary = w.cover_spots[idx]
		var pos: Vector2 = sp["pos"]
		print("spot %d pos %s blocked %s interior %s nearest_free %s" % [idx, str(pos), str(w.nav_inf.is_blocked_point(pos)), str(sp.get("interior")), str(w.nav_inf.nearest_free_world(pos))])
		var c: int = sp["cover_id"]
		if c >= 0:
			print("   cover rect %s kind %s" % [str(w.covers[c]["rect"]), String(w.covers[c]["kind"])])
	quit(0)
