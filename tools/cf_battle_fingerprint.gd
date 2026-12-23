extends SceneTree
## Kills and outcome fingerprint for the same battle and the same seed, so a cut
## can prove it changed nothing. Prints one line the room can compare.
## Run: godot --headless --path . -s res://tools/cf_battle_fingerprint.gd

func _fingerprint(w: SimWorld) -> String:
	var h: int = 0
	for s in w.soldiers:
		h = (h * 31 + s.id * 7 + (1 if s.alive else 0) + int(s.pos.x * 10.0) + int(s.pos.y * 10.0)) & 0x7fffffff
	return str(h)

func _run(seed: int, ticks: int, size: int) -> void:
	var loadout: Array = CFLoadouts.default_choices(CF.Team.US, "firefight", size)
	var w: SimWorld = SimWorld.new(seed, true, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "firefight", CF.Team.US, "", size, loadout)
	for i in range(ticks):
		w.step()
	var us_down: int = 0
	var ins_down: int = 0
	for s in w.soldiers:
		if not s.is_effective():
			if s.team == CF.Team.US:
				us_down += 1
			else:
				ins_down += 1
	print("size %d seed %d ticks %d: us down %d, ins down %d, fingerprint %s" % [size, seed, ticks, us_down, ins_down, _fingerprint(w)])

func _initialize() -> void:
	var ticks: int = int(OS.get_environment("CF_TICKS")) if OS.get_environment("CF_TICKS") != "" else 240
	var size: int = CF.SIZE_GRAND if OS.get_environment("CF_SIZE") == "grand" else CF.SIZE_ARMY
	for seed in [7711, 992, 4242]:
		_run(seed, ticks, size)
	quit()
