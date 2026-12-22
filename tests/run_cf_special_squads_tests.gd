extends SceneTree
## Special squads suite: special forces and suicide bomber rules.
## Run: godot --headless --path . -s tests/run_cf_special_squads_tests.gd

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
	print("=== Counterfire special squads tests ===")
	test_options_present()
	test_rosters()
	test_cap()
	test_hidden_until_fire_or_close()
	test_special_move_and_accuracy()
	test_bomber_walks_and_detonates()
	test_bomber_stopped_by_fire()
	print("CHECKS: %d   FAILURES: %d" % [passed, failed])
	if failed > 0:
		print("FAILED: ", failures)
	quit()

func _new_world(loadout: Array) -> SimWorld:
	var w: SimWorld = SimWorld.new(20261218, false, "us_army", "insurgents", false, false, 1, "test", "firefight", CF.Team.US, "", CF.SIZE_SKIRMISH, loadout)
	w.ai_enabled = false
	return w

func _first(w: SimWorld, bomber: bool, special: bool) -> CFSoldier:
	for s in w.soldiers:
		if bomber and s.is_bomber:
			return s
		if special and s.is_special_forces:
			return s
	return null

func test_options_present() -> void:
	for size in [CF.SIZE_SKIRMISH, CF.SIZE_GRAND]:
		for side in [CF.Team.US, CF.Team.INS]:
			var slots: Array = CFLoadouts.slots(side, "firefight", size)
			var found: Array = []
			for slot in slots:
				for op in (slot as Dictionary)["options"]:
					var oid: String = String((op as Dictionary)["id"])
					if CFSpecialSquads.is_special(oid) and not found.has(oid):
						found.append(oid)
			check(found.has(CFSpecialSquads.SPECIAL_FORCES_ID) and found.has(CFSpecialSquads.SUICIDE_BOMBER_ID),
				"skirmish and grand slots offer both special squads (side %d size %d)" % [side, size], str(found))
	var duel: Array = CFLoadouts.slots(CF.Team.US, "firefight", CF.SIZE_DUEL)
	var duel_special: bool = false
	for slot in duel:
		for op in (slot as Dictionary)["options"]:
			if CFSpecialSquads.is_special(String((op as Dictionary)["id"])):
				duel_special = true
	check(not duel_special, "duel keeps its leader-only list")

func test_rosters() -> void:
	for side in [CF.Team.US, CF.Team.INS]:
		var fid: String = "us_army" if side == CF.Team.US else "insurgents"
		var sf: Array = CFFactions.roster(fid, 6)
		CFLoadouts.apply_squad_option(sf, CFSpecialSquads.SPECIAL_FORCES_ID, side)
		check(sf.size() == CFSpecialSquads.SPECIAL_FORCES_SIZE, "special forces roster is 4 men", str(sf.size()))
		var all_flagged: bool = true
		for e in sf:
			if not bool((e as Dictionary).get("special_forces", false)):
				all_flagged = false
		check(all_flagged and float((sf[0] as Dictionary)["move_factor"]) > 1.0, "special forces men carry fast move and accuracy flags")
		check(bool((sf[0] as Dictionary)["leader"]) and not bool((sf[1] as Dictionary)["leader"]), "special forces keep one leader")
		var bomber: Array = CFFactions.roster(fid, 8)
		CFLoadouts.apply_squad_option(bomber, CFSpecialSquads.SUICIDE_BOMBER_ID, side)
		check(bomber.size() == 1 and bool((bomber[0] as Dictionary).get("bomber", false)), "bomber roster is one man")
		check(float((bomber[0] as Dictionary)["move_factor"]) < 1.0, "bomber is slow")

func test_cap() -> void:
	check(CFSpecialSquads.SQUAD_CAP == 32, "squad cap is 32")
	var slots: Array = CFLoadouts.slots(CF.Team.US, "firefight", CF.SIZE_GRAND)
	var defaults: Array = CFLoadouts.default_choices(CF.Team.US, "firefight", CF.SIZE_GRAND)
	check(CFSpecialSquads.total_men(CF.Team.US, CF.SIZE_GRAND, defaults) == 32, "a full rifle set is 32 men")
	var special_choices: Array = defaults.duplicate()
	special_choices[0] = CFSpecialSquads.SPECIAL_FORCES_ID
	check(CFSpecialSquads.total_men(CF.Team.US, CF.SIZE_GRAND, special_choices) == 28, "a special forces squad costs 4 men of the 32 cap")
	var bomber_choices: Array = defaults.duplicate()
	bomber_choices[1] = CFSpecialSquads.SUICIDE_BOMBER_ID
	check(CFSpecialSquads.total_men(CF.Team.US, CF.SIZE_GRAND, bomber_choices) == 25, "a bomber costs 1 man of the 32 cap")
	# Every combination of the four tracked squad slots stays at or under the cap.
	var all_ok: bool = true
	var max_men: int = 0
	var ids: Array = []
	for slot in slots:
		var sid: String = String((slot as Dictionary)["id"])
		if sid.begins_with("squad_"):
			var opts: Array = []
			for op in (slot as Dictionary)["options"]:
				opts.append(String((op as Dictionary)["id"]))
			ids.append(opts)
	for side in [CF.Team.US, CF.Team.INS]:
		var side_ok: bool = true
		var combos: Array = _combos(ids, 0, [])
		for c in combos:
			var choices: Array = c
			var men: int = CFSpecialSquads.total_men(side, CF.SIZE_GRAND, choices)
			max_men = maxi(max_men, men)
			if men > CFSpecialSquads.SQUAD_CAP or men <= 0:
				side_ok = false
		all_ok = all_ok and side_ok
	check(all_ok, "every squad choice set stays inside the 32 cap", str(max_men))
	check(CFSpecialSquads.cap_ok(CF.Team.US, CF.SIZE_SKIRMISH, [CFSpecialSquads.SPECIAL_FORCES_ID]), "skirmish special squad fits the cap")

func _combos(options: Array, index: int, prefix: Array) -> Array:
	if index >= options.size():
		return [prefix.duplicate()]
	var out: Array = []
	for oid in (options[index] as Array):
		prefix.append(oid)
		out.append_array(_combos(options, index + 1, prefix))
		prefix.pop_back()
	return out

## Find two open points 200 px apart with clear line of sight on the Test map.
func _open_pair(w: SimWorld, dist: float) -> Array:
	for y in range(120, 620, 40):
		for x in range(120, 1100, 40):
			var a: Vector2 = Vector2(x, y)
			var b: Vector2 = Vector2(x + dist, y)
			if b.x > 1200.0:
				continue
			if w.has_los(a, b, 0, 0):
				return [a, b]
	return []

func test_hidden_until_fire_or_close() -> void:
	var w: SimWorld = _new_world([CFSpecialSquads.SPECIAL_FORCES_ID])
	var sp: CFSoldier = _first(w, false, true)
	var normal: CFSoldier = null
	for s in w.soldiers:
		if s.team == CF.Team.INS and not s.is_bomber:
			normal = s
			break
	check(sp != null and normal != null, "special forces squad spawned")
	if sp == null or normal == null:
		return
	check(sp.move_factor > 1.0 and sp.accuracy_factor > 1.0, "special forces carry move and accuracy rules")
	var pair: Array = _open_pair(w, 200.0)
	check(pair.size() == 2, "found an open 200 px line")
	if pair.size() != 2:
		return
	var a: Vector2 = pair[0]
	var b: Vector2 = pair[1]
	var observer: CFSoldier = normal
	observer.pos = a
	observer.facing = 0.0
	observer.stance = CF.Stance.STAND
	observer.moving = false
	normal = null
	sp.pos = b
	sp.stance = CF.Stance.STAND
	sp.moving = false
	sp.last_shot_time = -99.0
	var dir: Vector2 = (b - a).normalized()
	check(w._can_soldier_spot_target(observer, sp, SimWorld.BASE_SPOT_STAND, dir) == false, "hidden special forces are not spotted at 200 px")
	# A normal squad man at the same point is spotted at the same range.
	var plain: CFSoldier = null
	for s in w.soldiers:
		if s.team == CF.Team.INS and not s.is_special_forces:
			plain = s
			break
	var normal_pos: Vector2 = sp.pos
	sp.pos = Vector2(10, 10)
	plain.pos = normal_pos
	plain.stance = CF.Stance.STAND
	plain.moving = false
	plain.last_shot_time = -99.0
	check(w._can_soldier_spot_target(observer, plain, SimWorld.BASE_SPOT_STAND, dir) == true, "a normal squad man is spotted at 200 px")
	# After he fires, he can be seen again.
	sp.pos = normal_pos
	plain.pos = Vector2(10, 10)
	sp.last_shot_time = w.time
	check(w._can_soldier_spot_target(observer, sp, SimWorld.BASE_SPOT_STAND, dir) == true, "a special forces man who fires is spotted")
	# Within close range he is spotted even without firing.
	sp.last_shot_time = -99.0
	observer.pos = b - Vector2(40.0, 0.0)
	check(w._can_soldier_spot_target(observer, sp, SimWorld.BASE_SPOT_STAND, dir) == true, "a special forces man is spotted inside close range")

func test_special_move_and_accuracy() -> void:
	var w: SimWorld = _new_world([CFSpecialSquads.SPECIAL_FORCES_ID])
	var sp: CFSoldier = _first(w, false, true)
	var normal: CFSoldier = null
	for s in w.soldiers:
		if s.team == CF.Team.INS and not s.is_bomber:
			normal = s
			break
	if sp == null or normal == null:
		check(false, "special movement test setup")
		return
	# Same man, same open lane, two move factors. Only the rule can change the distance.
	var pair: Array = _open_pair(w, 90.0)
	check(pair.size() == 2, "found an open 90 px lane for the walk test")
	if pair.size() != 2:
		return
	var start_a: Vector2 = pair[0]
	var goal: Vector2 = pair[1]
	var walk = func(factor: float) -> float:
		sp.pos = start_a
		sp.move_factor = factor
		sp.path = PackedVector2Array([goal])
		sp.path_index = 0
		sp.moving = true
		sp.move_target = goal
		sp.stance = CF.Stance.STAND
		for i in range(24):
			w._update_soldier_movement(sp, CF.DT)
		return sp.pos.distance_to(start_a)
	var slow_d: float = walk.call(1.0)
	var fast_d: float = walk.call(CFSpecialSquads.SPECIAL_MOVE_FACTOR)
	check(slow_d > 1.0, "a squad man walks in the movement test", str(slow_d))
	check(fast_d > slow_d * 1.15, "special forces walk faster than a normal squad", "%0.1f vs %0.1f" % [fast_d, slow_d])

func test_bomber_walks_and_detonates() -> void:
	var w: SimWorld = _new_world([CFSpecialSquads.SUICIDE_BOMBER_ID])
	var bomber: CFSoldier = _first(w, true, false)
	check(bomber != null, "bomber squad spawned")
	if bomber == null:
		return
	check(bomber.weapon_class() != "lmg", "bomber carries a weapon slot but never fires")
	var enemy: CFSoldier = null
	for s in w.soldiers:
		if s.team == CF.Team.INS:
			enemy = s
			break
	# The player bomber now takes a picked target first (CFBomberTarget).
	w.order_bomber_target(bomber.unit_id, enemy.pos)
	var start: Vector2 = bomber.pos
	for i in range(180):
		w._update_bombers(CF.DT)
		w._update_soldier_movement(bomber, CF.DT)
	check(bomber.pos.distance_to(start) > 10.0, "bomber walks toward the enemy", str(bomber.pos.distance_to(start)))
	var shots_before: int = int(w.stats[bomber.team]["shots"])
	for i in range(60):
		w._update_soldier_combat(bomber, CF.DT)
	check(int(w.stats[bomber.team]["shots"]) == shots_before, "bomber never shoots")
	# Put him on top of the enemy squad and let contact end the walk.
	bomber.pos = enemy.pos + Vector2(10.0, 0.0)
	var health_before: float = 0.0
	for s in w.soldiers:
		if s.team == CF.Team.INS:
			health_before += s.health
	var events_before: int = w.events.size()
	w._update_bombers(CF.DT)
	var blasted: bool = false
	for i in range(events_before, w.events.size()):
		if String((w.events[i] as Dictionary).get("type", "")) == "bomber_detonated":
			blasted = true
	check(blasted, "bomber detonates on contact")
	check(not bomber.alive, "bomber dies in his own blast")
	var health_after: float = 0.0
	for s in w.soldiers:
		if s.team == CF.Team.INS:
			health_after += s.health
	check(health_after < health_before - 10.0, "the blast hurts the enemy squad", "%0.1f -> %0.1f" % [health_before, health_after])

func test_bomber_stopped_by_fire() -> void:
	var w: SimWorld = _new_world([CFSpecialSquads.SUICIDE_BOMBER_ID])
	var bomber: CFSoldier = _first(w, true, false)
	if bomber == null:
		check(false, "bomber spawn for the focused fire test")
		return
	for i in range(8):
		if bomber.alive:
			w.apply_damage_to_soldier(bomber, 26.0, -1, CF.Team.INS, -1, "rifle")
	check(not bomber.alive, "focused rifle fire kills the bomber before contact")
	var events_before: int = w.events.size()
	for i in range(30):
		w._update_bombers(CF.DT)
	var blasted: bool = false
	for i in range(events_before, w.events.size()):
		if String((w.events[i] as Dictionary).get("type", "")) == "bomber_detonated":
			blasted = true
	check(not blasted, "a dead bomber does not detonate")
