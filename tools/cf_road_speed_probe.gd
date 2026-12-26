extends SceneTree
## Road speed probe. One 32 a side Old District world, seed 7711, AI off.
## It times one US squad over the same 240 px lane twice: once along the main
## road at y 540, once across open dirt at y 120, and stops at the 200 px
## finish mark before the men spread onto their final cover spots.
## Road speed is off by default. Set CF_ROAD_SPEED_PROOF=1 to opt Old District
## in for this one process, which is how the switch-on proof table was made.
## Run: godot --headless --path . -s res://tools/cf_road_speed_probe.gd

const SEED: int = 7711
const RUN_PX: float = 240.0
const START_X: float = 760.0
## Stop at 200 px, before the men spread onto their final cover spots.
const FINISH_X: float = START_X + 200.0
const ROAD_Y: float = 540.0
const DIRT_Y: float = 120.0
const MAX_TICKS: int = 900

func _squad_time(y: float) -> Dictionary:
	var loadout: Array = CFLoadouts.default_choices(CF.Team.US, "firefight", CF.SIZE_GRAND)
	var w: SimWorld = SimWorld.new(SEED, true, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "firefight", CF.Team.US, "", CF.SIZE_GRAND, loadout)
	w.ai_enabled = false
	w.us_ai_enabled = false
	w.set_meta("no_end", true)
	var start: Vector2 = Vector2(START_X, y)
	var target: Vector2 = Vector2(START_X + RUN_PX, y)
	var unit: Dictionary = w.units[CF.UNIT_ALPHA]
	var members: Array = unit["member_ids"]
	var spots: Array = [Vector2(-24, -14), Vector2(-8, -14), Vector2(8, -14), Vector2(24, -14), Vector2(-24, 14), Vector2(-8, 14), Vector2(8, 14), Vector2(24, 14)]
	for i in range(members.size()):
		var s: CFSoldier = w.soldiers[int(members[i])]
		s.pos = start + (spots[i % spots.size()] as Vector2)
		s.floor_level = 0
		s.stairs_order = -1
	w.issue_move_order(CF.UNIT_ALPHA, target, 0.0, 1.0)
	var ticks: int = 0
	while ticks < MAX_TICKS:
		w.step()
		w.drain_events()
		ticks += 1
		var c: Vector2 = w.unit_effective_centroid(CF.UNIT_ALPHA)
		if c.x >= FINISH_X:
			break
	var centroid: Vector2 = w.unit_effective_centroid(CF.UNIT_ALPHA)
	print("LANE y=%.0f end=%s alive=%d" % [y, str(centroid.round()), w.unit_effective_count(CF.UNIT_ALPHA)])
	return {"ticks": ticks, "seconds": float(ticks) * w.step_dt, "centroid": centroid, "alive": w.unit_effective_count(CF.UNIT_ALPHA)}

func _initialize() -> void:
	var proof_on: bool = OS.get_environment("CF_ROAD_SPEED_PROOF") == "1"
	var md: Dictionary = CFMaps.get_map(CFMaps.DISTRICT_ID)
	if proof_on:
		md["road_speed"] = true
	var road: Dictionary = _squad_time(ROAD_Y)
	var dirt: Dictionary = _squad_time(DIRT_Y)
	md["road_speed"] = false
	var road_s: float = float(road["seconds"])
	var dirt_s: float = float(dirt["seconds"])
	print("ROAD_SPEED switch=%s seed=%d size=32 run_px=%.0f road=%.3f s dirt=%.3f s ratio=%.4f ticks=%d/%d" % ["on" if proof_on else "off", SEED, RUN_PX, road_s, dirt_s, road_s / maxf(0.001, dirt_s), int(road["ticks"]), int(dirt["ticks"])])
	quit(0)
