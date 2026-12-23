extends SceneTree
## Scale probe: how long one sim step costs at the sizes we ship, so the field
## army scale can be judged against a phone budget before it is built.
## Run: godot --headless --path . -s res://tools/cf_scale_probe.gd

func _time_size(size: int, ticks: int) -> void:
	var t0: int = Time.get_ticks_usec()
	var w: SimWorld = SimWorld.new(991, true, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "firefight", CF.Team.US, "", size)
	var t1: int = Time.get_ticks_usec()
	var men: int = 0
	for s in w.soldiers:
		men += 1
	for i in range(ticks):
		w.step()
	var t2: int = Time.get_ticks_usec()
	var build_ms: float = float(t1 - t0) / 1000.0
	var step_ms: float = float(t2 - t1) / 1000.0 / float(ticks)
	print("SIZE %d  men %d  build %.0f ms  step %.2f ms  (60 fps budget 16.7 ms)" % [size, men, build_ms, step_ms])

## A stand-in for the field army size: a grand world with extra men pushed into
## its squads until each side holds as many men as the field army would. The
## cost of a step is what is being measured, so the men only need to stand,
## see, shoot and move like any other man.
func _time_men(target_per_side: int, ticks: int) -> void:
	var w: SimWorld = SimWorld.new(992, true, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "firefight", CF.Team.US, "", CF.SIZE_GRAND)
	var us_squads: Array = CFWorldScenario.player_squad_ids(w)
	var ins_squads: Array = CFWorldScenario.team_squad_ids(w, CF.Team.INS)
	var entry: Dictionary = CFFactions.roster("insurgents", 1)[0]
	var made: int = 0
	var idx: int = 0
	while _men(w, CF.Team.US) < target_per_side:
		var uid: int = int(us_squads[idx % us_squads.size()])
		var p: Vector2 = w.clamp_world(Vector2(80.0 + float(made % 20) * 40.0, 200.0 + float(made / 20) * 30.0), 32.0)
		var s: CFSoldier = w._spawn_soldier(CF.Team.US, uid, entry, p, 0.0)
		(w.units[uid]["member_ids"] as Array).append(s.id)
		made += 1
		idx += 1
	var made2: int = 0
	while _men(w, CF.Team.INS) < target_per_side:
		var uid2: int = int(ins_squads[made2 % ins_squads.size()])
		var p2: Vector2 = w.clamp_world(Vector2(3000.0 + float(made2 % 20) * 40.0, 1200.0 + float(made2 / 20) * 30.0), 32.0)
		var s2: CFSoldier = w._spawn_soldier(CF.Team.INS, uid2, entry, p2, PI)
		(w.units[uid2]["member_ids"] as Array).append(s2.id)
		made2 += 1
	var total: int = _men(w, CF.Team.US) + _men(w, CF.Team.INS)
	var t1: int = Time.get_ticks_usec()
	for i in range(ticks):
		w.step()
	var t2: int = Time.get_ticks_usec()
	print("MEN %d  (%d a side)  step %.2f ms  (60 fps budget 16.7 ms)" % [total, target_per_side, float(t2 - t1) / 1000.0 / float(ticks)])

func _men(w: SimWorld, team: int) -> int:
	var n: int = 0
	for s in w.soldiers:
		if s != null and s.team == team:
			n += 1
	return n

func _initialize() -> void:
	print("=== Counterfire scale probe ===")
	_time_size(CF.SIZE_SKIRMISH, 300)
	_time_size(CF.SIZE_GRAND, 300)
	_time_men(128, 200)
	_time_men(384, 200)
