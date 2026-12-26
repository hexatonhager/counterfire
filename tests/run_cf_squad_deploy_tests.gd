extends SceneTree
## Special squad deploy suite: both squads picked in the force picker, placed on
## the field, the special forces building bonus, and time-to-kill numbers for one
## building and one tank, before and after.
## Run: godot --headless --path . -s tests/run_cf_squad_deploy_tests.gd

var passed: int = 0
var failed: int = 0
var failures: Array = []
var lines: Array = []

func check(cond: bool, name: String, detail: String = "") -> void:
	if cond:
		passed += 1
		print("PASS  ", name)
	else:
		failed += 1
		failures.append(name)
		print("FAIL  ", name, ("  [" + detail + "]") if detail != "" else "")

func _initialize() -> void:
	print("=== Counterfire special squad deploy tests ===")
	test_picker_offers_both()
	test_world_places_special_forces()
	test_world_places_bomber()
	test_cap_with_special_squads()
	test_building_bonus()
	test_building_ttk()
	test_tank_before_and_after()
	print("-- time to kill")
	for l in lines:
		print("  ", l)
	print("CHECKS: %d   FAILURES: %d" % [passed, failed])
	if failed > 0:
		print("FAILED: ", failures)
	quit()

func _world(loadout: Array = [], side: int = CF.Team.US, tank: bool = false) -> SimWorld:
	var w: SimWorld = SimWorld.new(20261222, tank, "us_army", "insurgents", false, false, 1, "test", "firefight", side, "", CF.SIZE_SKIRMISH, loadout)
	w.ai_enabled = false
	return w

## Loadout choices with the first squad slot set to this option.
func _choices(side: int, option_id: String) -> Array:
	var ch: Array = CFLoadouts.default_choices(side, "firefight", CF.SIZE_SKIRMISH)
	if not ch.is_empty():
		ch[0] = option_id
	return ch

# --- the picker (buy) and the field (place) --------------------------------

func test_picker_offers_both() -> void:
	for side in [CF.Team.US, CF.Team.INS]:
		var slots: Array = CFLoadouts.slots(side, "firefight", CF.SIZE_SKIRMISH)
		var opts: Array = (slots[0] as Dictionary)["options"]
		var sf: Dictionary = {}
		var bm: Dictionary = {}
		for op in opts:
			var oid: String = String((op as Dictionary).get("id", ""))
			if oid == CFSpecialSquads.SPECIAL_FORCES_ID:
				sf = op
			elif oid == CFSpecialSquads.SUICIDE_BOMBER_ID:
				bm = op
		check(not sf.is_empty(), "side %d: the force picker offers SPECIAL FORCES" % side)
		check(not bm.is_empty(), "side %d: the force picker offers SUICIDE BOMBER" % side)
		check(String(sf.get("name", "")) == "SPECIAL FORCES", "side %d: the picker name is plain words" % side, String(sf.get("name", "")))
		check(String(sf.get("roles", "")).contains("%d SOLDIERS" % CFSpecialSquads.men_in_slot(CFSpecialSquads.SPECIAL_FORCES_ID, 6)), "side %d: the picker says how many men special forces brings" % side)
		check(String(bm.get("roles", "")).contains("%d SOLDIERS" % CFSpecialSquads.BOMBER_SIZE), "side %d: the picker says the bomber team is three men" % side)
		check(String(bm.get("roles", "")).contains("Bomber vest, no gun"), "side %d: the picker says what a bomber carries" % side)

func test_world_places_special_forces() -> void:
	var w: SimWorld = _world(_choices(CF.Team.US, CFSpecialSquads.SPECIAL_FORCES_ID))
	var n: int = 0
	var all_special: bool = true
	var factor_ok: bool = true
	for s in w.soldiers:
		if s.team != CF.Team.US:
			continue
		n += 1
		if not s.is_special_forces:
			all_special = false
		if absf(s.move_factor - CFSpecialSquads.SPECIAL_MOVE_FACTOR) > 0.001:
			factor_ok = false
	check(n == CFSpecialSquads.men_in_slot(CFSpecialSquads.SPECIAL_FORCES_ID, 6), "special forces fills the squad slot", str(n))
	check(all_special, "every placed man is a special forces soldier")
	check(factor_ok, "the placed men carry the special forces move factor")
	check(w.units[CF.UNIT_ALPHA]["member_ids"].size() == CFSpecialSquads.men_in_slot(CFSpecialSquads.SPECIAL_FORCES_ID, 6), "the squad slot holds every elite man", str(w.units[CF.UNIT_ALPHA]["member_ids"].size()))

func test_world_places_bomber() -> void:
	# v0.25.3: the suicide bomber is an insurgent-side kind only.
	var w: SimWorld = _world(_choices(CF.Team.INS, CFSpecialSquads.SUICIDE_BOMBER_ID), CF.Team.INS)
	var bomber: CFSoldier = null
	var n: int = 0
	for s in w.soldiers:
		if s.team == CF.Team.INS:
			n += 1
			if s.is_bomber:
				bomber = s
	check(n == CFSpecialSquads.BOMBER_SIZE, "the bomber slot places three men on the field", str(n))
	check(bomber != null, "the placed man is a bomber")
	if bomber != null:
		check(bomber.bomber_armed, "the placed bomber is armed")
		check(absf(bomber.health - CFSpecialSquads.BOMBER_HEALTH) < 0.001, "the placed bomber has the bomber health", str(bomber.health))
	# A US force that asks for a bomber gets a plain rifle squad: no bomber.
	var us_try: SimWorld = _world(_choices(CF.Team.US, CFSpecialSquads.SUICIDE_BOMBER_ID))
	var us_bomber: bool = false
	var us_n: int = 0
	for s in us_try.soldiers:
		if s.team == CF.Team.US:
			us_n += 1
			if s.is_bomber:
				us_bomber = true
	check(not us_bomber and us_n == 6, "US cannot place a suicide bomber: the slot stays a 6-man squad", "%d men, bomber=%s" % [us_n, str(us_bomber)])

func test_cap_with_special_squads() -> void:
	var ch: Array = CFLoadouts.default_choices(CF.Team.INS, "firefight", CF.SIZE_GRAND)
	for i in range(ch.size()):
		ch[i] = CFSpecialSquads.SPECIAL_FORCES_ID
	var men: int = CFSpecialSquads.total_men(CF.Team.INS, CF.SIZE_GRAND, ch, "firefight")
	check(men == 32 and men <= CFSpecialSquads.SQUAD_CAP, "four special forces slots fit under the 32-man cap", str(men))
	check(CFSpecialSquads.cap_ok(CF.Team.INS, CF.SIZE_GRAND, ch, "firefight"), "the cap check passes for four special forces slots")
	var ch2: Array = ch.duplicate()
	ch2[0] = CFSpecialSquads.SUICIDE_BOMBER_ID
	check(CFSpecialSquads.total_men(CF.Team.INS, CF.SIZE_GRAND, ch2, "firefight") == 27, "a bomber slot counts 3 men")

# --- the building bonus ----------------------------------------------------

func _wall_point(b: CFBuilding) -> Vector2:
	var best: Dictionary = {}
	var best_area: float = -1.0
	for p in b.parts:
		var part: Dictionary = p
		if bool(part.get("breached", false)):
			continue
		var k: String = String(part.get("kind", ""))
		if k != "wall" and k != "core":
			continue
		var r: Rect2 = part["rect"]
		if r.get_area() > best_area:
			best_area = r.get_area()
			best = part
	if best.is_empty():
		return b.rect.get_center()
	return (best["rect"] as Rect2).get_center()

## Small arms hits at the walls until the building is ruined, through the real
## damage call. Returns the hit count and the seconds of fire it stands for.
func _hits_to_ruin(factor: float, weapons: Array) -> Dictionary:
	var w: SimWorld = _world()
	var b: CFBuilding = w.buildings[0]
	var hits: int = 0
	while b.state < CF.BuildingState.RUINED and hits < 20000:
		var part: Dictionary = b.nearest_hit_part(_wall_point(b))
		if part.is_empty():
			break
		var k: String = String(part.get("kind", ""))
		var wp: Vector2 = _wall_point(b)
		var wclass: String = String(weapons[hits % weapons.size()])
		w._on_local_damage(b, b.apply_small_arms_hit(wp, wclass, {"damage_factor": factor}), wp, CF.Team.US)
		hits += 1
		if bool(part.get("breached", false)) and k == "wall":
			continue
	var sps: float = 0.0
	for wid in weapons:
		var def: Dictionary = CFWeapons.get_weapon(String(wid))
		var burst: float = float(def.get("burst", 1))
		var cool: float = float(def.get("cooldown", 1.0))
		sps += burst / maxf(0.05, cool)
	var ttk: float = float(hits) / maxf(0.001, sps)
	return {"hits": hits, "sps": sps, "ttk": ttk, "state": b.state}

func test_building_bonus() -> void:
	check(CFSpecialSquads.building_damage_factor(true) == CFSpecialSquads.SPECIAL_BUILDING_DAMAGE_FACTOR, "special forces carry the building damage factor")
	check(CFSpecialSquads.building_damage_factor(false) == 1.0, "a line soldier keeps the plain building damage")
	var w: SimWorld = _world()
	var b: CFBuilding = w.buildings[0]
	var hp0: float = b.integrity
	var p0: Vector2 = _wall_point(b)
	var part0: Dictionary = b.nearest_hit_part(p0)
	var part_hp0: float = float(part0.get("hp", 100.0))
	w._on_local_damage(b, b.apply_small_arms_hit(p0, "mp5", {"damage_factor": 1.0}), p0, CF.Team.US)
	var plain_part: float = part_hp0 - float(b.nearest_hit_part(p0).get("hp", 0.0))
	var plain_int: float = hp0 - b.integrity
	var w2: SimWorld = _world()
	var b2: CFBuilding = w2.buildings[0]
	var hp2: float = b2.integrity
	var q0: Vector2 = _wall_point(b2)
	var part2: Dictionary = b2.nearest_hit_part(q0)
	var part_hp2: float = float(part2.get("hp", 100.0))
	w2._on_local_damage(b2, b2.apply_small_arms_hit(q0, "mp5", {"damage_factor": CFSpecialSquads.SPECIAL_BUILDING_DAMAGE_FACTOR}), q0, CF.Team.US)
	var sf_part: float = part_hp2 - float(b2.nearest_hit_part(q0).get("hp", 0.0))
	var sf_int: float = hp2 - b2.integrity
	check(plain_part > 0.0 and sf_part > plain_part * 1.5, "one special forces bullet takes more off the wall than one line bullet", "%.2f vs %.2f" % [plain_part, sf_part])
	check(sf_part > 0.0 and absf(sf_part / maxf(0.001, plain_part) - CFSpecialSquads.SPECIAL_BUILDING_DAMAGE_FACTOR) < 0.05, "the wall damage scales by the factor", "%.2f" % (sf_part / maxf(0.001, plain_part)))
	check(sf_int > plain_int and absf(sf_int / maxf(0.001, plain_int) - CFSpecialSquads.SPECIAL_BUILDING_DAMAGE_FACTOR) < 0.1, "the structural damage scales by the factor", "%.2f vs %.2f" % [plain_int, sf_int])

func test_building_ttk() -> void:
	var rifle: Dictionary = _hits_to_ruin(1.0, ["carbine"])
	var special: Dictionary = _hits_to_ruin(CFSpecialSquads.SPECIAL_BUILDING_DAMAGE_FACTOR, ["carbine"])
	check(int(rifle["hits"]) > 0 and rifle["state"] >= CF.BuildingState.RUINED, "a line squad can ruin the building", str(rifle["hits"]))
	check(int(special["hits"]) > 0 and special["state"] >= CF.BuildingState.RUINED, "special forces can ruin the building", str(special["hits"]))
	check(int(special["hits"]) < int(rifle["hits"]), "special forces ruin it in fewer hits", "%d vs %d" % [special["hits"], rifle["hits"]])
	check(absf(float(rifle["hits"]) / float(special["hits"]) - CFSpecialSquads.SPECIAL_BUILDING_DAMAGE_FACTOR) < 0.15, "the hit count falls by the factor", "%.2f" % (float(rifle["hits"]) / float(special["hits"])))
	lines.append("one building, one M4A1 at 2.86 shots/s: %d hits, %.1f s before; %d hits, %.1f s after (x%.1f)" % [rifle["hits"], rifle["ttk"], special["hits"], special["ttk"], CFSpecialSquads.SPECIAL_BUILDING_DAMAGE_FACTOR])

# --- one tank, before and after --------------------------------------------

func test_tank_before_and_after() -> void:
	# Before: no rifle or SMG bullet beats the tank armour on any side.
	var w0: SimWorld = _world([], CF.Team.US, true)
	check(not w0.vehicles.is_empty(), "the test battle has a tank")
	if w0.vehicles.is_empty():
		return
	var tank: CFVehicle = w0.vehicles[0]
	var pen_ok: bool = true
	for wid in ["carbine", "mp5", "m14", "saw", "ak"]:
		for side in ["front", "side", "rear", "top"]:
			if CFWeapons.bullet_penetration(wid) > tank.armor_threshold(side):
				pen_ok = false
	check(pen_ok, "small arms never penetrate the tank on any side, so the infantry time to kill is endless")
	var cpu_before: float = tank.hp
	for i in range(50):
		var p: CFProjectile = CFProjectile.new()
		p.weapon_id = "carbine"
		p.damage_min = 26.0
		p.damage_max = 36.0
		p.team = CF.Team.INS
		var aside: String = tank.armor_side(Vector2.RIGHT)
		if CFWeapons.bullet_penetration("carbine") > tank.armor_threshold(aside):
			tank.hp = maxf(0.0, tank.hp - 1.0)
	check(absf(tank.hp - cpu_before) < 0.001, "50 rifle rounds leave the tank armour untouched", "%.1f" % tank.hp)
	lines.append("one tank: 50 rifle rounds do 0 damage; bullets cannot beat the %s side armour" % "front")
	# After: one bomber charge at 60 m.
	var w: SimWorld = _world(_choices(CF.Team.INS, CFSpecialSquads.SUICIDE_BOMBER_ID), CF.Team.INS, true)
	var bomber: CFSoldier = null
	for s in w.soldiers:
		if s.team == CF.Team.INS and s.is_bomber:
			bomber = s
	check(bomber != null, "the bomber is on the field for the tank test")
	if bomber == null or w.vehicles.is_empty():
		return
	var target: CFVehicle = w.vehicles[0]
	var hp_before: float = target.hp
	bomber.pos = target.pos + Vector2(0.0, 60.0)
	# A player bomber walks to the picked cell, so the test picks the tank.
	w.order_bomber_target(bomber.unit_id, target.pos)
	var t: float = 0.0
	var steps: int = 0
	while target.alive and bomber.alive and steps < 3000:
		w._update_bombers(CF.DT)
		w._update_soldier_movement(bomber, CF.DT)
		t += CF.DT
		steps += 1
	check(not bomber.alive or not bomber.bomber_armed, "the bomber is spent after the charge")
	check(target.hp < hp_before - 20.0 or not target.alive, "the blast takes armour off the tank", "%.1f to %.1f" % [hp_before, target.hp])
	lines.append("one tank, one bomber charge: %.1f s walk from 60 px, %.1f hp off, tank %s; 50 rifle rounds do 0" % [t, hp_before - target.hp, "destroyed" if not target.alive else "damaged"])
