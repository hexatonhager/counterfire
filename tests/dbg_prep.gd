extends SceneTree
func _initialize() -> void:
	for sk in [CF.SIZE_SKIRMISH, CF.SIZE_GRAND]:
		var t0: int = Time.get_ticks_msec()
		var loadout: Array = CFLoadouts.default_choices(CF.Team.US, "firefight", sk)
		var w: SimWorld = SimWorld.new(992, true, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "firefight", CF.Team.US, "", sk, loadout)
		var t1: int = Time.get_ticks_msec()
		var with_leg: int = 0
		var none: int = 0
		for sp in w.cover_spots:
			if sp.has("leg"):
				with_leg += 1
			elif bool(sp.get("leg_none", false)):
				none += 1
		print("size %d: %d spots, %d stored legs, %d none, build %d ms, prep searches %d" % [sk, w.cover_spots.size(), with_leg, none, t1 - t0, w.nav_inf.spot_prep_searches])
	quit(0)
