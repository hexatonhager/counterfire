extends SceneTree
## How long one step of a real field army battle costs: 32 squads a side of 12
## men on the district map, warmed up, then timed. Tool only.
## Run: godot --headless --path . -s res://tools/cf_army_time.gd

func _initialize() -> void:
	var ticks: int = int(OS.get_environment("CF_TICKS")) if OS.get_environment("CF_TICKS") != "" else 120
	var warm: int = 60
	var t0: int = Time.get_ticks_usec()
	var loadout: Array = CFLoadouts.default_choices(CF.Team.US, "firefight", CF.SIZE_ARMY)
	var w: SimWorld = SimWorld.new(7701, true, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "firefight", CF.Team.US, "", CF.SIZE_ARMY, loadout)
	var build_ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
	var men: int = w.soldiers.size()
	for i in range(warm):
		w.step()
	var t1: int = Time.get_ticks_usec()
	for i in range(ticks):
		w.step()
	var t2: int = Time.get_ticks_usec()
	print("ARMY men %d  build %.0f ms  step %.2f ms over %d ticks  (60 fps 16.7 ms, 30 Hz 33.3 ms)" % [men, build_ms, float(t2 - t1) / 1000.0 / float(ticks), ticks])
	# A grand battle on the same map, for the comparison the room asked for.
	var g: SimWorld = SimWorld.new(7701, true, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "firefight", CF.Team.US, "", CF.SIZE_GRAND, [])
	for i in range(warm):
		g.step()
	var t3: int = Time.get_ticks_usec()
	for i in range(ticks):
		g.step()
	var t4: int = Time.get_ticks_usec()
	print("GRAND men %d  step %.2f ms over %d ticks" % [g.soldiers.size(), float(t4 - t3) / 1000.0 / float(ticks), ticks])
