extends SceneTree
## Battle fingerprint at every battle size, so a performance change can prove it
## moved no count. Same map, same seed, same 240 ticks for all four sizes.
## Run: godot --headless --path . -s res://tools/cf_size_fingerprint.gd

const SIZES: Array = [1, 6, 32, 384]
const TICKS: int = 900

func _fingerprint(size: int) -> void:
	var loadout: Array = CFLoadouts.default_choices(CF.Team.US, "firefight", size)
	var w: SimWorld = SimWorld.new(7711, true, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "firefight", CF.Team.US, "", size, loadout)
	for i in range(6):
		w.step()
	for i in range(TICKS):
		w.step()
	var px: int = 0
	var py: int = 0
	var alive: int = 0
	for s in w.soldiers:
		if s.alive:
			alive += 1
			px += int(round(s.pos.x * 100.0))
			py += int(round(s.pos.y * 100.0))
	var us: Dictionary = w.stats[CF.Team.US]
	var ins: Dictionary = w.stats[CF.Team.INS]
	var bstates: String = ""
	for b in w.buildings:
		bstates += str(int(b.state))
	print("FP size=%d alive=%d px=%d py=%d shots=%d/%d hits=%d/%d dead=%d/%d covers=%d bstates=%s result=%s t=%.2f" % [
		size, alive, px, py,
		int(us["shots"]), int(ins["shots"]), int(us["hits"]), int(ins["hits"]),
		int(us.get("dead", 0)), int(ins.get("dead", 0)), int(w.cover_serial), bstates, w.result, w.time])

func _initialize() -> void:
	for size in SIZES:
		_fingerprint(int(size))
	quit()
