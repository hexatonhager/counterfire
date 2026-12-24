extends SceneTree
## Size cost: what one step of the battle simulation costs at 1, 6, 32 and 384
## squads a side, on the same map and the same seed, with the top cost centres
## named by the phase of SimWorld.step() they come from. Measurement only.
## Run: godot --headless --path . -s res://tools/cf_size_cost.gd

const SIZES: Array = [1, 6, 32, 384]
const WARMUP: int = 6
const TICKS: int = 240
const FRAME_30: float = 1000.0 / 30.0

# The phase name in SimWorld.sp_mark to the call or system it covers, so a cost
# centre can be named in the room without reading the source.
const PHASE_CALL: Dictionary = {
	"spotting": "CFWorldSight.refresh_spotting",
	"spot_men": "CFWorldSight spotting, one walk over every soldier",
	"spot_tanks": "CFWorldSight spotting, vehicles",
	"spot_drones": "CFWorldSight spotting, drones",
	"spot_vehcrew": "CFWorldSight spotting, vehicle crews",
	"spot_mines": "CFWorldSight spotting, mines",
	"spot_entries": "CFWorldSight spotting, building entries",
	"spot_timers": "SimWorld._update_spot_timers + _refresh_unit_spot_state",
	"ai": "SimWorld._queue_ai + _run_ai_job (AI decisions at 4 Hz)",
	"assign_medics": "SimWorld._assign_medics",
	"check_surrenders": "SimWorld._check_surrenders",
	"body_alarms": "SimWorld._update_body_alarms",
	"status_4hz": "SimWorld status block (4 Hz tasks)",
	"movement": "SimWorld._update_soldier_movement + vehicles + civilians + bombers + buildings",
	"cover_stance": "SimWorld._refresh_all_cover_and_stance (+ _refresh_building_occupancy)",
	"soldier_status": "SimWorld per-man medical, morale and supply pass",
	"combat": "CFWorldShots combat pass (fire, hits, wounds)",
	"projectiles_support": "CFWorldShots projectiles + support",
	"objectives_end": "SimWorld objectives and end check",
}

func _world(size: int) -> SimWorld:
	var loadout: Array = CFLoadouts.default_choices(CF.Team.US, "firefight", size)
	return SimWorld.new(7711, true, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "firefight", CF.Team.US, "", size, loadout)

func _measure(size: int) -> void:
	var w: SimWorld = _world(size)
	var men: int = w.soldiers.size()
	var squads: int = w.player_squad_ids().size()
	for i in range(WARMUP):
		w.step()
	SimWorld.step_prof = {}
	SimWorld.step_prof_on = true
	var total_ms: float = 0.0
	var worst_ms: float = 0.0
	var worst_tick: int = -1
	var over: int = 0
	var over_16: int = 0
	for i in range(TICKS):
		SimWorld._sp_t0 = Time.get_ticks_usec()
		var t0: int = Time.get_ticks_usec()
		w.step()
		var ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
		total_ms += ms
		if ms > FRAME_30:
			over += 1
		if ms > 16.667:
			over_16 += 1
		if ms > worst_ms:
			worst_ms = ms
			worst_tick = SimWorld.step_prof_tick
	SimWorld.step_prof_on = false
	var mean_ms: float = total_ms / float(TICKS)
	print("")
	print("=== size %d: %d squads a side, %d men, step %.4f s, %d ticks ===" % [size, squads, men, w.step_dt, TICKS])
	print("--- total %.1f ms over %d ticks, mean %.2f ms, worst %.2f ms at tick %d, %d over 33.3 ms, %d over 16.7 ms" % [total_ms, TICKS, mean_ms, worst_ms, worst_tick, over, over_16])
	var rows: Array = []
	for k in SimWorld.step_prof.keys():
		var r: Array = SimWorld.step_prof[k]
		var worst: float = float(int(r[1])) / 1000.0
		var total: float = float(int(r[0])) / 1000.0
		rows.append([total / float(TICKS), String(k), worst, int(r[2]), total])
	rows.sort_custom(func(a, b): return float(a[0]) > float(b[0]))
	var rank: int = 0
	for r in rows:
		rank += 1
		var pct: float = 100.0 * float(r[4]) / total_ms if total_ms > 0.0 else 0.0
		print("  %d. %-20s mean %.2f ms  worst %.2f ms  tick %d  %.0f%% of the step" % [rank, String(r[1]), float(r[0]), float(r[2]), int(r[3]), pct])
		if rank <= 4:
			print("       call: %s" % String(PHASE_CALL.get(String(r[1]), "unnamed phase")))
	print("--- end size %d ---" % size)

func _initialize() -> void:
	for size in SIZES:
		_measure(int(size))
	quit()
