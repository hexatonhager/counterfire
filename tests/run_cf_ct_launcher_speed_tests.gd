extends SceneTree
## Counter Terror launcher suite: rocket speed comes from the mod table, one
## arming distance (6 m) for every launcher, guided rockets turn toward the target and
## unguided ones fly straight. A rocket that hits inside the arming distance does
## nothing at all.
## Run: godot --headless --path . -s res://tests/run_cf_ct_launcher_speed_tests.gd

var passed: int = 0
var failed: int = 0
var failures: Array = []

func check(cond: bool, name: String, detail: String = "") -> void:
	if cond:
		passed += 1
		print("PASS  ", name)
	else:
		failed += 1
		failures.append(name)
		print("FAIL  ", name, ("  [" + detail + "]") if detail != "" else "")

func _initialize() -> void:
	print("=== Counterfire Counter Terror launcher speed tests ===")
	test_table()
	test_game_speeds()
	test_guidance_style()
	test_arming_rule()
	test_sim_short_shot_is_a_dud()
	test_sim_long_shot_goes_off()
	print("CHECKS: %d   FAILURES: %d" % [passed, failed])
	if failed > 0:
		print("FAILED: ", failures)
	quit()

func test_table() -> void:
	var expect: Dictionary = {
		"RPG-7": 330.0, "RPG-18": 115.0, "RPG-26": 144.0, "RPG-27": 120.0,
		"RPG-28": 250.0, "RPG-29": 280.0, "RPG-30": 120.0, "RPG-32": 140.0,
		"AT4": 290.0, "M3 MAAWS": 255.0, "Panzerfaust 3": 115.0, "NLAW": 200.0,
		"Javelin": 100.0, "TOW": 300.0, "Kornet": 300.0, "Konkurs": 208.0,
		"Fagot": 186.0, "MILAN": 200.0, "Stugna-P": 300.0, "Cornet": 900.0,
	}
	var ok: bool = true
	var wrong: String = ""
	for n in expect:
		if not CFCtLauncherStats.has_mod(String(n)):
			ok = false
			wrong = String(n)
			continue
		if absf(CFCtLauncherStats.speed(String(n)) - float(expect[n])) > 0.1:
			ok = false
			wrong = String(n)
	check(ok, "every launcher speed matches the mod data", wrong)
	check(CFCtLauncherStats.DATA.size() == 20, "twenty launchers on the table", str(CFCtLauncherStats.DATA.size()))

func test_game_speeds() -> void:
	check(absf(float(CFWeapons.get_weapon("rpg")["speed"]) - 330.0) < 0.1, "RPG-7 rocket flies at the mod speed of 330", str(CFWeapons.get_weapon("rpg")["speed"]))
	check(absf(float(CFWeapons.get_weapon("atgm")["speed"]) - 100.0) < 0.1, "Javelin flies at the mod speed of 100", str(CFWeapons.get_weapon("atgm")["speed"]))
	check(float(CFWeapons.get_weapon("rpg")["range"]) == 640.0, "RPG-7 range kept", str(CFWeapons.get_weapon("rpg")["range"]))
	check(float(CFWeapons.get_weapon("rpg")["damage_max"]) == 80.0, "RPG-7 damage kept", str(CFWeapons.get_weapon("rpg")["damage_max"]))

func test_guidance_style() -> void:
	check(not CFCtLauncherStats.is_guided("RPG-7") and not CFCtLauncherStats.is_guided("AT4") and not CFCtLauncherStats.is_guided("Panzerfaust 3"), "unguided rockets fly straight")
	var guided_ok: bool = true
	for n in ["TOW", "Kornet", "Konkurs", "Fagot", "MILAN", "Javelin", "Stugna-P"]:
		if not CFCtLauncherStats.is_guided(String(n)):
			guided_ok = false
	check(guided_ok, "the wire and infrared launchers guide")
	check(CFCtLauncherStats.is_top_attack("Cornet") and CFCtLauncherStats.is_top_attack("Javelin"), "Cornet and Javelin attack from the top")
	check(CFWeapons.is_top_attack("atgm") and CFWeapons.is_fire_and_forget("atgm"), "the game tracks the Javelin as a top attack round")

func test_arming_rule() -> void:
	check(absf(CFCtLauncherStats.MIN_ARM_M - 6.0) < 0.001, "the arming distance is 6 m", str(CFCtLauncherStats.MIN_ARM_M))
	check(absf(CFCtLauncherStats.MIN_ARM_PX - 48.0) < 0.001, "6 m is 48 px at 8 px to the metre", str(CFCtLauncherStats.MIN_ARM_PX))
	check(not CFCtLauncherStats.armed(0.0) and not CFCtLauncherStats.armed(47.0), "a rocket inside 6 m has not armed")
	check(CFCtLauncherStats.armed(48.0) and CFCtLauncherStats.armed(200.0), "a rocket past 6 m has armed")
	check(CFCtLauncherStats.arming_px("rpg") == 48.0 and CFCtLauncherStats.arming_px("atgm") == 48.0, "the RPG and the Javelin share the arming distance")
	check(CFCtLauncherStats.arming_px("carbine") == 0.0, "a rifle has no arming distance")
	check(float(CFWeapons.get_weapon("rpg").get("arming_m", 0.0)) == 6.0, "the RPG data carries the arming distance")
	check(CFCtLauncherStats.MIN_ARM_PX < 55.0, "the arming distance stays under the AI 55 px firing rule")

func _world_with_tank() -> SimWorld:
	var w: SimWorld = SimWorld.new(97531, true)
	w.ai_enabled = false
	w.set_unit_hold_fire(CF.UNIT_ALPHA, true)
	w.set_unit_hold_fire(CF.UNIT_RED_CELL, true)
	if not w.vehicles.is_empty():
		w.set_unit_hold_fire(CF.UNIT_WARHORSE, true)
	return w

func test_sim_short_shot_is_a_dud() -> void:
	var w: SimWorld = _world_with_tank()
	var tank: CFVehicle = w.vehicles[0]
	var hp0: float = tank.hp
	var start: Vector2 = tank.pos - Vector2(30.0, 0.0)
	var p: CFProjectile = w._make_projectile("rocket", 1 - tank.team, start, 0.0, 330.0, 640.0, 65.0, 80.0, "rpg", -1, -1, -1, false, 0.0)
	p.arming_px = CFCtLauncherStats.arming_px("rpg")
	check(p.arming_px == 48.0, "the sim rocket carries the arming distance", str(p.arming_px))
	var duds: int = 0
	for i in range(60):
		w.step()
		for e in w.drain_events():
			if String(e["type"]) == "dud":
				duds += 1
	check(duds >= 1, "a rocket fired inside 6 m is a dud", str(duds))
	check(not p.alive, "the dud rocket leaves the field", str(p.alive))
	check(absf(tank.hp - hp0) < 0.01, "the tank takes no damage from the dud", "%.2f -> %.2f" % [hp0, tank.hp])

func test_sim_long_shot_goes_off() -> void:
	var w: SimWorld = _world_with_tank()
	var tank: CFVehicle = w.vehicles[0]
	var hp0: float = tank.hp
	var start: Vector2 = tank.pos - Vector2(260.0, 0.0)
	var p: CFProjectile = w._make_projectile("rocket", 1 - tank.team, start, 0.0, 330.0, 640.0, 65.0, 80.0, "rpg", -1, -1, -1, false, 0.0)
	p.arming_px = CFCtLauncherStats.arming_px("rpg")
	var duds: int = 0
	for i in range(150):
		w.step()
		for e in w.drain_events():
			if String(e["type"]) == "dud":
				duds += 1
	check(duds == 0, "a rocket past 6 m is not a dud", str(duds))
	check(not p.alive, "the rocket went off", str(p.alive))
	check(tank.hp < hp0, "the tank takes damage from a rocket past the arming distance", "%.2f -> %.2f" % [hp0, tank.hp])
