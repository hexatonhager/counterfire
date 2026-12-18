extends SceneTree
## Native simulation benchmark for Phase 3A (no rendering).
## Run: godot --headless --path . -s tools/bench_sim.gd
## Scenario 1: 6v6 + tank destruction-test AI battle (seed 505) to its result.
## Scenario 2: Phase 3A combined-arms battle with six vehicles and AT teams (600 ticks).
## Scenario 3: Phase 3B fire support battle, 12 vs 12 and 6 vehicles, with mortar,
##             artillery, smoke and drone calls (600 ticks). AI off (budget target)
##             and AI on (both commanders stress).

func _initialize() -> void:
	_bench_phase2()
	_bench_phase3()
	_bench_phase3b()
	_bench_phase5()
	quit(0)

func _bench_phase2() -> void:
	var w: SimWorld = SimWorld.new(505, true)
	w.us_ai_enabled = true
	var b: CFBuilding = w.buildings[0]
	var tick_us: Array[int] = []
	var force_at: Dictionary = {60: [Vector2(553.7, 122.0), true], 240: [Vector2(620.0, 122.0), false], 420: [Vector2(680.0, 122.0), false]}
	while tick_us.size() < 60 * 150 and w.result == "":
		var tk: int = tick_us.size()
		if force_at.has(tk) and b.state < CF.BuildingState.GROUND_CLEARED:
			var fd: Array = force_at[tk]
			w._damage_building(fd[0], b, null, {"kind": "shell", "force_fire": bool(fd[1])})
		var t0: int = Time.get_ticks_usec()
		w.step()
		tick_us.append(Time.get_ticks_usec() - t0)
		w.drain_events()
	var n: int = tick_us.size()
	var sorted: Array[int] = tick_us.duplicate()
	sorted.sort()
	var sum_us: int = 0
	var max_us: int = 0
	for u in tick_us:
		sum_us += u
		max_us = maxi(max_us, u)
	var avg_us: float = float(sum_us) / float(maxi(n, 1))
	var p50: int = sorted[mini(n - 1, int(n * 0.50))]
	var p95: int = sorted[mini(n - 1, int(n * 0.95))]
	var p99: int = sorted[mini(n - 1, int(n * 0.99))]
	var result: Dictionary = {
		"engine": Engine.get_version_info().get("string", "4.8"),
		"scenario": "6v6 + tank AI destruction-test battle, seed 505, 3 shell hits, fire",
		"ticks": n, "battle_time_s": snappedf(w.time, 0.01), "result": w.result, "reason": w.result_reason,
		"avg_tick_ms": snappedf(avg_us / 1000.0, 0.001),
		"p50_tick_ms": snappedf(p50 / 1000.0, 0.001),
		"p95_tick_ms": snappedf(p95 / 1000.0, 0.001),
		"p99_tick_ms": snappedf(p99 / 1000.0, 0.001),
		"max_tick_ms": snappedf(max_us / 1000.0, 0.001),
		"budget_ms_at_60hz": 16.667,
		"headroom_x_at_avg": snappedf(16.667 / maxf(avg_us / 1000.0, 0.0001), 1),
		"avg_ms_per_4hz_ai_tick": snappedf(avg_us * 15.0 / 1000.0, 0.001),
		"hits": w.stats[0]["hits"] + w.stats[1]["hits"],
		"shots": w.stats[0]["shots"] + w.stats[1]["shots"],
		"building_hits": w.building_hits,
		"breaches": b.breaches.size(),
		"fires_started": b.fire_starts,
		"building_state": CF.building_state_name(b.state),
	}
	print("SIM_BENCH_JSON ", JSON.stringify(result))

func _bench_phase3() -> void:
	var w: SimWorld = SimWorld.new(303, true)
	w.ai_enabled = false
	w.set_meta("no_end", true)
	w.spawn_vehicle("mrap", CF.Team.US, CF.UNIT_WARHORSE, Vector2(270.0, 392.0), 0.0)
	w.spawn_vehicle("apc", CF.Team.US, CF.UNIT_WARHORSE, Vector2(300.0, 446.0), 0.0)
	w.spawn_vehicle("technical_mg", CF.Team.INS, CF.UNIT_RED_CELL, Vector2(620.0, 392.0), PI)
	w.spawn_vehicle("technical_rocket", CF.Team.INS, CF.UNIT_RED_CELL, Vector2(650.0, 446.0), PI)
	w.spawn_vehicle("armored_car", CF.Team.INS, CF.UNIT_RED_CELL, Vector2(690.0, 360.0), PI)
	var at_s: CFSoldier = w._spawn_soldier(CF.Team.US, CF.UNIT_ALPHA, {"name": "ATGM", "role": "atgm", "weapon": "atgm", "faction": "us_army", "actor": "psf_at_gunner"}, Vector2(360.0, 560.0), 0.0)
	w.units[CF.UNIT_ALPHA]["member_ids"].append(at_s.id)
	var rec_s: CFSoldier = w._spawn_soldier(CF.Team.INS, CF.UNIT_RED_CELL, {"name": "Rec", "role": "recoilless", "weapon": "recoilless", "faction": "insurgents", "actor": "ins_rpg_leader"}, Vector2(600.0, 560.0), PI)
	w.units[CF.UNIT_RED_CELL]["member_ids"].append(rec_s.id)
	w._refresh_all_cover_and_stance(0.0)
	var tick_us: Array[int] = []
	var veh_shots0: int = 0
	for v in w.vehicles:
		veh_shots0 += v.fires_fired
	while tick_us.size() < 600:
		var t0: int = Time.get_ticks_usec()
		w.step()
		tick_us.append(Time.get_ticks_usec() - t0)
		w.drain_events()
	var n: int = tick_us.size()
	var sorted: Array[int] = tick_us.duplicate()
	sorted.sort()
	var sum_us: int = 0
	var max_us: int = 0
	for u in tick_us:
		sum_us += u
		max_us = maxi(max_us, u)
	var avg_us: float = float(sum_us) / float(maxi(n, 1))
	var p95: int = sorted[mini(n - 1, int(n * 0.95))]
	var p99: int = sorted[mini(n - 1, int(n * 0.99))]
	var veh_shots: int = 0
	var veh_hits: int = 0
	for v in w.vehicles:
		veh_shots += v.fires_fired
		veh_hits += v.fires_hit
	var result: Dictionary = {
		"engine": Engine.get_version_info().get("string", "4.8"),
		"scenario": "Phase 3A combined arms: 6 vehicles + squads + ATGM/recoilless teams, seed 303, 600 ticks",
		"ticks": n, "battle_time_s": snappedf(w.time, 0.01),
		"avg_tick_ms": snappedf(avg_us / 1000.0, 0.001),
		"p95_tick_ms": snappedf(p95 / 1000.0, 0.001),
		"p99_tick_ms": snappedf(p99 / 1000.0, 0.001),
		"max_tick_ms": snappedf(max_us / 1000.0, 0.001),
		"budget_ms_at_60hz": 16.667,
		"headroom_x_at_avg": snappedf(16.667 / maxf(avg_us / 1000.0, 0.0001), 1),
		"vehicles": w.vehicles.size(), "veh_shots": veh_shots, "veh_hits": veh_hits,
		"projectiles": w.projectiles.size(), "effects": w.effects.size(),
	}
	print("SIM_BENCH_PHASE3_JSON ", JSON.stringify(result))


func _make_phase3b_world(seed_v: int, ai_on: bool) -> SimWorld:
	var w: SimWorld = SimWorld.new(seed_v, true, "us_army", "insurgents", false, true, CFSupport.Diff.NORMAL)
	w.set_meta("no_end", true)
	w.ai_enabled = ai_on
	w.us_ai_enabled = ai_on
	for mid in w.units[CF.UNIT_MORTAR_INS]["member_ids"]:
		var s: CFSoldier = w.soldiers[int(mid)]
		s.alive = false
		s.health = 0.0
	var extra: Array = [
		[CF.Team.US, CF.UNIT_ALPHA, {"name": "Mira Chen", "rank": "SPC", "role": "ATGM Gunner", "weapon": "atgm", "faction": "us_army", "actor": "psf_at_gunner"}, Vector2(306.0, 652.0), -0.4],
		[CF.Team.US, CF.UNIT_ALPHA, {"name": "Dante Brooks", "rank": "PFC", "role": "Recoilless Gunner", "weapon": "recoilless", "faction": "us_army", "actor": "psf_at_gunner"}, Vector2(280.0, 684.0), -0.2],
		[CF.Team.INS, CF.UNIT_RED_CELL, {"name": "Bashir Qasim", "rank": "", "role": "Recoilless Gunner", "weapon": "recoilless", "faction": "insurgents", "actor": "ins_rpg_leader"}, Vector2(896.0, 370.0), PI]
	]
	for e in extra:
		var ns: CFSoldier = w._spawn_soldier(int(e[0]), int(e[1]), e[2], e[3], float(e[4]))
		w.units[int(e[1])]["member_ids"].append(ns.id)
		if int(e[0]) == CF.Team.US:
			ns.smokes_left = 0
	var tank: CFVehicle = w.vehicles[0]
	var mrap: CFVehicle = w.spawn_vehicle("mrap", CF.Team.US, CF.UNIT_WARHORSE, Vector2(240.0, 398.0), -0.08, "Cougar")
	var apc: CFVehicle = w.spawn_vehicle("apc", CF.Team.US, CF.UNIT_WARHORSE, Vector2(212.0, 474.0), -0.15, "Mule")
	w.units[CF.UNIT_WARHORSE]["vehicle_ids"] = [tank.id, mrap.id, apc.id]
	w.spawn_vehicle("technical_mg", CF.Team.INS, CF.UNIT_RED_CELL, Vector2(1092.0, 392.0), PI)
	w.spawn_vehicle("technical_rocket", CF.Team.INS, CF.UNIT_RED_CELL, Vector2(1148.0, 470.0), PI)
	w.spawn_vehicle("armored_car", CF.Team.INS, CF.UNIT_RED_CELL, Vector2(1070.0, 646.0), -2.95)
	return w

func _bench_phase3b_run(seed_v: int, ai_on: bool) -> Dictionary:
	var w: SimWorld = _make_phase3b_world(seed_v, ai_on)
	var tick_us: Array[int] = []
	for i in range(600):
		if i == 130:
			w.call_mortar(CF.Team.US, CF.UNIT_MORTAR, Vector2(420.0, 480.0), "he")
		if i == 150:
			w.request_artillery(CF.Team.US, Vector2(650.0, 430.0), "smoke")
		if i == 160:
			w.request_artillery(CF.Team.INS, Vector2(560.0, 450.0), "he")
		if i == 170:
			w.request_drone(CF.Team.US, Vector2(820.0, 410.0))
		if i == 500:
			w.call_mortar(CF.Team.US, CF.UNIT_MORTAR, Vector2(400.0, 500.0), "smoke")
		var t0: int = Time.get_ticks_usec()
		w.step()
		tick_us.append(Time.get_ticks_usec() - t0)
		w.drain_events()
	var n: int = tick_us.size()
	var sorted: Array[int] = tick_us.duplicate()
	sorted.sort()
	var sum_us: int = 0
	var max_us: int = 0
	for u in tick_us:
		sum_us += u
		max_us = maxi(max_us, u)
	var avg_us: float = float(sum_us) / float(maxi(n, 1))
	var p95: int = sorted[mini(n - 1, int(n * 0.95))]
	var p99: int = sorted[mini(n - 1, int(n * 0.99))]
	var veh_shots: int = 0
	for v in w.vehicles:
		veh_shots += v.fires_fired
	return {
		"ticks": n, "ai_commanded": ai_on,
		"us_effective": w.unit_effective_count(CF.UNIT_ALPHA) + w.mortar_crew_count(CF.UNIT_MORTAR),
		"ins_effective": w.unit_effective_count(CF.UNIT_RED_CELL) + w.unit_effective_count(CF.UNIT_HORNET),
		"vehicles": w.vehicles.size(),
		"avg_tick_ms": snappedf(avg_us / 1000.0, 0.001),
		"p95_tick_ms": snappedf(float(p95) / 1000.0, 0.001),
		"p99_tick_ms": snappedf(float(p99) / 1000.0, 0.001),
		"max_tick_ms": snappedf(float(max_us) / 1000.0, 0.001),
		"budget_16_667ms": avg_us / 1000.0 <= 16.667 and float(p95) / 1000.0 <= 16.0,
		"support_missions": w.support_missions.size(),
		"smoke_clouds": w.smoke_clouds.size(),
		"support_shells_fired": w.support_shells_fired,
		"veh_fired": veh_shots,
		"hits_total": w.stats[0]["hits"] + w.stats[1]["hits"]
	}

func _bench_phase3b() -> void:
	var budget: Dictionary = _bench_phase3b_run(360, false)
	var stress: Dictionary = _bench_phase3b_run(360, true)
	var result: Dictionary = {
		"engine": Engine.get_version_info().get("string", "4.8"),
		"scenario": "Phase 3B Fire Support Battle: 12 vs 12 + 6 vehicles, mortar/artillery/smoke/drone, 600 ticks (AI off budget target; AI on both-commander stress)",
		"ai_off_budget": budget,
		"ai_on_stress": stress
	}
	print("SIM_BENCH_PHASE3B_JSON ", JSON.stringify(result))

## Phase 5: 32 vs 32 on both big maps, all three modes, AI on for both sides.
## Each map and mode runs with 6 vehicles (old cap, per_side = 3) and 8 vehicles
## (raised cap, per_side = 4). Warmup ticks are dropped before timing.
func _bench_phase5_run(seed_v: int, map_id: String, bmode: String, per_side: int, ticks: int = 300) -> Dictionary:
	var w: SimWorld = SimWorld.new(seed_v, true, "us_army", "insurgents", false, false, 1, map_id, bmode, CF.Team.US, "", CF.SIZE_GRAND)
	w.ai_enabled = true
	w.us_ai_enabled = true
	w.set_meta("no_end", true)
	w.spawn_map_vehicles(per_side)
	for i in range(20):
		w.step()
		w.drain_events()
	var tick_us: Array[int] = []
	for i in range(ticks):
		var t0: int = Time.get_ticks_usec()
		w.step()
		tick_us.append(Time.get_ticks_usec() - t0)
		w.drain_events()
	var n: int = tick_us.size()
	var sorted: Array[int] = tick_us.duplicate()
	sorted.sort()
	var sum_us: int = 0
	var max_us: int = 0
	for u in tick_us:
		sum_us += u
		max_us = maxi(max_us, u)
	var avg_us: float = float(sum_us) / float(maxi(n, 1))
	var p95: int = sorted[mini(n - 1, int(n * 0.95))]
	var p99: int = sorted[mini(n - 1, int(n * 0.99))]
	var men: int = 0
	for s in w.soldiers:
		if s.is_effective():
			men += 1
	return {
		"unit_seed": seed_v, "map": map_id, "mode": bmode, "battle_size": "32 vs 32",
		"ticks": n, "ai_both_sides": true,
		"vehicles_per_side": per_side, "vehicles": w.vehicles.size(),
		"effective_men_at_end": men,
		"avg_tick_ms": snappedf(avg_us / 1000.0, 0.001),
		"p50_tick_ms": snappedf(float(sorted[mini(n - 1, int(n * 0.50))]) / 1000.0, 0.001),
		"p95_tick_ms": snappedf(float(p95) / 1000.0, 0.001),
		"p99_tick_ms": snappedf(float(p99) / 1000.0, 0.001),
		"max_tick_ms": snappedf(float(max_us) / 1000.0, 0.001),
		"budget_16_667ms": avg_us / 1000.0 <= 16.667 and float(p95) / 1000.0 <= 16.0,
		"avg_and_worst_under_16_667ms": avg_us / 1000.0 < 16.667 and float(max_us) / 1000.0 < 16.667,
		"kills_total": int(w.stats[0]["kills"]) + int(w.stats[1]["kills"]),
		"surrendered_total": int(w.stats[0]["surrendered"]) + int(w.stats[1]["surrendered"]),
		"shots_total": int(w.stats[0]["shots"]) + int(w.stats[1]["shots"]),
	}

func _bench_phase5() -> void:
	var runs: Array = []
	var seed_v: int = 750
	for map_id in [CFMaps.DISTRICT_ID, CFMaps.VALLEY_ID, CFMaps.CITADEL_ID, CFMaps.GRAND_ID]:
		for bmode in ["firefight", "attack", "defense"]:
			for per_side in [3, 4]:
				seed_v += 1
				var r: Dictionary = _bench_phase5_run(seed_v, map_id, bmode, per_side)
				r["scenario"] = "%s %s, 32 vs 32, AI on, %d vehicles" % [map_id, bmode, int(r["vehicles"])]
				r["engine"] = Engine.get_version_info().get("string", "4.8")
				runs.append(r)
				print("SIM_BENCH_PHASE5_JSON ", JSON.stringify(r))
	print("SIM_BENCH_PHASE5_ALL_JSON ", JSON.stringify({"engine": Engine.get_version_info().get("string", "4.8"), "phase": "5", "runs": runs}))
