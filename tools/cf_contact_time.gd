extends SceneTree
## First contact and first shot on one map at one size, both sides on AI.
## Contact is the first tick where an opposite pair is within 400 px.
## Run: godot --headless --path . -s res://tools/cf_contact_time.gd -- [size] [map] [seed]

const RANGE_SQ: float = 400.0 * 400.0

func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var size: int = int(a[0]) if a.size() > 0 else CF.SIZE_GRAND
	var map_id: String = String(a[1]) if a.size() > 1 else CFMaps.GRAND_ID
	var seed_v: int = int(a[2]) if a.size() > 2 else 4101
	var loadout: Array = CFLoadouts.default_choices(CF.Team.US, "firefight", size)
	var w: SimWorld = SimWorld.new(seed_v, true, "us_army", "insurgents", false, false, 1, map_id, "firefight", CF.Team.US, "", size, loadout)
	w.us_ai_enabled = true
	var ticks: int = int(60.0 / w.step_dt)
	var contact: float = -1.0
	var shot: float = -1.0
	for i in range(ticks):
		w.step()
		if contact < 0.0:
			var us: Array = []
			var ins: Array = []
			for s in w.soldiers:
				if s.alive:
					(us if s.team == CF.Team.US else ins).append(s)
			for u in us:
				for e in ins:
					if (u as CFSoldier).pos.distance_squared_to((e as CFSoldier).pos) <= RANGE_SQ:
						contact = w.time
						break
				if contact >= 0.0:
					break
		if shot < 0.0:
			var us_st: Dictionary = w.stats[CF.Team.US]
			var ins_st: Dictionary = w.stats[CF.Team.INS]
			if int(us_st["shots"]) + int(ins_st["shots"]) > 0:
				shot = w.time
		if contact >= 0.0 and shot >= 0.0:
			break
	print("map %s size %d seed %d: first contact %s, first shot %s, result %s at %.2f s" % [map_id, size, seed_v, ("%.2f s" % contact) if contact >= 0 else "none in 60 s", ("%.2f s" % shot) if shot >= 0 else "none", w.result, w.time])
	quit()
