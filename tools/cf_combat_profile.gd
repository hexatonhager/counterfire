extends SceneTree
## Split the per-man combat pass at 32 squads x 12 men. Times the whole pass,
## then the two calls inside it that walk other men (target pick and one shot),
## so what is left is aim, reload, burst and backoff. Measurement only.
## Run: CF_MEN_PER_SIDE=384 godot --headless --path . -s res://tools/cf_combat_profile.gd

func _initialize() -> void:
	var per_side: int = int(OS.get_environment("CF_MEN_PER_SIDE")) if OS.get_environment("CF_MEN_PER_SIDE") != "" else 384
	var ticks: int = int(OS.get_environment("CF_TICKS")) if OS.get_environment("CF_TICKS") != "" else 120
	var loadout: Array = CFLoadouts.default_choices(CF.Team.US, "firefight", CF.SIZE_ARMY)
	var w: SimWorld = SimWorld.new(992, true, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "firefight", CF.Team.US, "", CF.SIZE_ARMY, loadout)
	for i in range(10):
		w.step()
	print("=== combat profile, size army, %d men on the field, %d squads a side, %d ticks ===" % [w.soldiers.size(), CFWorldScenario.player_squad_ids(w).size(), ticks])
	print("men per side from loadout: %d" % per_side)
	var combat_us: int = 0
	var t_all: int = Time.get_ticks_usec()
	for i in range(ticks):
		CFWorldSoldierCombat.prof_on = true
		var t0: int = Time.get_ticks_usec()
		for s in w.soldiers:
			if s.alive:
				w._update_soldier_combat(s, w.step_dt)
		for v in w.vehicles:
			w._update_vehicle_combat(v, w.step_dt)
		combat_us += Time.get_ticks_usec() - t0
		CFWorldSoldierCombat.prof_on = false
		w.step()
	var step_ms: float = float(Time.get_ticks_usec() - t_all) / 1000.0 / float(ticks)
	var combat_ms: float = float(combat_us) / 1000.0 / float(ticks)
	var p: Dictionary = CFWorldSoldierCombat.prof
	var pick_us: float = float(p.get("target_pick", 0))
	var fire_us: float = float(p.get("fire_one_shot", 0))
	var pick_n: int = int(p.get("n_target_pick", 0))
	var fire_n: int = int(p.get("n_fire_one_shot", 0))
	var pick_ms: float = pick_us / 1000.0 / float(ticks)
	var fire_ms: float = fire_us / 1000.0 / float(ticks)
	print("step %.2f ms, per-man combat pass %.2f ms a step (%.0f%% of the step)" % [step_ms, combat_ms, 100.0 * combat_ms / maxf(0.001, step_ms)])
	print("  target pick   %.2f ms  %5d calls  %.1f us each" % [pick_ms, pick_n, pick_us / maxf(1.0, float(pick_n))])
	print("  one shot      %.2f ms  %5d calls  %.1f us each" % [fire_ms, fire_n, fire_us / maxf(1.0, float(fire_n))])
	print("  per pick: %d men scanned, %d line of sight calls" % [int(p.get("scanned", 0)) / maxi(1, pick_n), int(p.get("los", 0)) / maxi(1, pick_n)])
	print("  aim and rest  %.2f ms" % maxf(0.0, combat_ms - pick_ms - fire_ms))
	print("  vehicle combat counted in the pass, not split")
	print("ticks %d, seconds of battle %.1f" % [ticks, float(ticks) * w.step_dt])
	quit()
