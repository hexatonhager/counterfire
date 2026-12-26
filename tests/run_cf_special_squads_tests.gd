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
	test_cost()
	test_bomber_reach()
	test_blast_falloff()
	test_no_friendly_detonation()
	test_card_text()
	test_elite_morale()
	print("CHECKS: %d   FAILURES: %d" % [passed, failed])
	if failed > 0:
		print("FAILED: ", failures)
	quit()

func _new_world(loadout: Array, side: int = CF.Team.US) -> SimWorld:
	var w: SimWorld = SimWorld.new(20261218, false, "us_army", "insurgents", false, false, 1, "test", "firefight", side, "", CF.SIZE_SKIRMISH, loadout)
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
	# v0.25.3 faction rule: special forces only on the US side, suicide bombers
	# only on the insurgent side. A forbidden kind leaves the roster plain.
	for side in [CF.Team.US, CF.Team.INS]:
		var fid: String = "us_army" if side == CF.Team.US else "insurgents"
		var can_sf: bool = side == CF.Team.US
		var can_bomber: bool = side == CF.Team.INS
		var sf: Array = CFFactions.roster(fid, 8)
		CFLoadouts.apply_squad_option(sf, CFSpecialSquads.SPECIAL_FORCES_ID, side)
		if can_sf:
			check(sf.size() == CFSpecialSquads.SPECIAL_FORCES_SIZE, "special forces roster is 8 men", str(sf.size()))
			var all_flagged: bool = true
			var all_elite: bool = true
			for e in sf:
				if not bool((e as Dictionary).get("special_forces", false)):
					all_flagged = false
				if not bool((e as Dictionary).get("elite", false)):
					all_elite = false
			check(all_flagged and float((sf[0] as Dictionary)["move_factor"]) > 1.0, "special forces men carry fast move and accuracy flags")
			check(all_elite, "every special forces man is elite")
			check(bool((sf[0] as Dictionary)["leader"]) and not bool((sf[1] as Dictionary)["leader"]), "special forces keep one leader")
			# One machine gun, one marksman, one grenade role, and no launcher.
			var mg: int = 0
			var marks: int = 0
			var nade: int = 0
			var launcher: int = 0
			for e in sf:
				var w: String = String((e as Dictionary).get("weapon", ""))
				if w in ["saw", "rpk", "pkm", "hmg"]:
					mg += 1
				if w in ["m14", "sks"]:
					marks += 1
				if int((e as Dictionary).get("grenades", 0)) > 0:
					nade += 1
				if w in ["rpg", "atgm", "recoilless"]:
					launcher += 1
			check(mg == 1 and marks == 1 and nade == 1 and launcher == 0, "special forces carry one machine gun, one marksman, one grenade role and no launcher", "mg=%d marks=%d nade=%d launcher=%d" % [mg, marks, nade, launcher])
			# A small slot fills only the men it holds.
			var sf6: Array = CFFactions.roster(fid, 6)
			CFLoadouts.apply_squad_option(sf6, CFSpecialSquads.SPECIAL_FORCES_ID, side)
			check(sf6.size() == 6, "a 6-man slot fills 6 elite men, not 8", str(sf6.size()))
		else:
			var sf_plain: bool = true
			for e in sf:
				if bool((e as Dictionary).get("special_forces", false)):
					sf_plain = false
			check(sf_plain and sf.size() == 8, "INS cannot field special forces: the roster stays a plain cell", str(sf.size()))
		var bomber: Array = CFFactions.roster(fid, 8)
		CFLoadouts.apply_squad_option(bomber, CFSpecialSquads.SUICIDE_BOMBER_ID, side)
		if can_bomber:
			check(bomber.size() == CFSpecialSquads.BOMBER_SIZE, "bomber roster is three men", str(bomber.size()))
			var all_bombers: bool = true
			for e in bomber:
				if not bool((e as Dictionary).get("bomber", false)) or String((e as Dictionary).get("weapon", "")) != "":
					all_bombers = false
			check(all_bombers, "every bomber man carries the vest and no gun")
			check(float((bomber[0] as Dictionary)["move_factor"]) > 1.0, "bomber is fast on foot")
		else:
			var b_plain: bool = true
			for e in bomber:
				if bool((e as Dictionary).get("bomber", false)):
					b_plain = false
			check(b_plain and bomber.size() == 8, "US cannot field a suicide bomber: the roster stays a plain squad", str(bomber.size()))

func test_cap() -> void:
	check(CFSpecialSquads.SQUAD_CAP == 32, "squad cap is 32")
	var slots: Array = CFLoadouts.slots(CF.Team.US, "firefight", CF.SIZE_GRAND)
	var defaults: Array = CFLoadouts.default_choices(CF.Team.US, "firefight", CF.SIZE_GRAND)
	check(CFSpecialSquads.total_men(CF.Team.US, CF.SIZE_GRAND, defaults) == 32, "a full rifle set is 32 men")
	var special_choices: Array = defaults.duplicate()
	special_choices[0] = CFSpecialSquads.SPECIAL_FORCES_ID
	check(CFSpecialSquads.total_men(CF.Team.US, CF.SIZE_GRAND, special_choices) == 32, "a special forces squad is 8 men, so a full set stays at 32")
	var bomber_choices: Array = CFLoadouts.default_choices(CF.Team.INS, "firefight", CF.SIZE_GRAND)
	bomber_choices[1] = CFSpecialSquads.SUICIDE_BOMBER_ID
	check(CFSpecialSquads.total_men(CF.Team.INS, CF.SIZE_GRAND, bomber_choices) == 27, "a bomber team of 3 men leaves 27 men of a full set")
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
	var w: SimWorld = _new_world([CFSpecialSquads.SUICIDE_BOMBER_ID], CF.Team.INS)
	var bomber: CFSoldier = _first(w, true, false)
	check(bomber != null, "bomber squad spawned")
	if bomber == null:
		return
	check(bomber.weapon_id == "" and bomber.mag_size == 0, "bomber carries no gun, only the vest")
	var enemy: CFSoldier = null
	for s in w.soldiers:
		if s.team != bomber.team:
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
		if s.team != bomber.team:
			health_before += s.health
	var events_before: int = w.events.size()
	w._update_bombers(CF.DT)
	var blasted: bool = false
	for i in range(events_before, w.events.size()):
		if String((w.events[i] as Dictionary).get("type", "")) == "bomber_detonation":
			blasted = true
	check(blasted, "bomber detonates on contact")
	check(not bomber.alive, "bomber dies in his own blast")
	var health_after: float = 0.0
	for s in w.soldiers:
		if s.team != bomber.team:
			health_after += s.health
	check(health_after < health_before - 10.0, "the blast hurts the enemy squad", "%0.1f -> %0.1f" % [health_before, health_after])

func test_bomber_stopped_by_fire() -> void:
	var w: SimWorld = _new_world([CFSpecialSquads.SUICIDE_BOMBER_ID], CF.Team.INS)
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
		if String((w.events[i] as Dictionary).get("type", "")) == "bomber_detonation":
			blasted = true
	check(not blasted, "a dead bomber does not detonate")

## Each squad kind has a price, and special forces cost more than a rifle squad.
func test_cost() -> void:
	var rifle: int = CFSpecialSquads.cost_for("rifle")
	check(rifle > 0, "a rifle squad has a price", str(rifle))
	check(CFSpecialSquads.cost_for(CFSpecialSquads.SPECIAL_FORCES_ID) > rifle,
		"special forces cost more than a rifle squad",
		"%d vs %d" % [CFSpecialSquads.cost_for(CFSpecialSquads.SPECIAL_FORCES_ID), rifle])
	check(CFSpecialSquads.costs_more_than_rifle(CFSpecialSquads.SPECIAL_FORCES_ID), "the special forces price rule reads from the table")
	check(CFSpecialSquads.cost_for(CFSpecialSquads.SUICIDE_BOMBER_ID) > 0, "a bomber team has a price")
	for size in [CF.SIZE_SKIRMISH, CF.SIZE_GRAND]:
		for side in [CF.Team.US, CF.Team.INS]:
			var unpriced: Array = []
			for slot in CFLoadouts.slots(side, "firefight", size):
				for op in (slot as Dictionary)["options"]:
					var oid: String = String((op as Dictionary).get("id", ""))
					if CFSpecialSquads.cost_for(oid) <= 0:
						unpriced.append(oid)
			check(unpriced.is_empty(), "every squad option of side %d size %d has a price" % [side, size], str(unpriced))

## A bomber sets the vest off inside 40 px of an enemy man and not outside it.
func test_bomber_reach() -> void:
	check(CFSpecialSquads.BOMBER_REACH_PX == 40.0, "the bomber reach is 40 px", str(CFSpecialSquads.BOMBER_REACH_PX))
	var w: SimWorld = _new_world([CFSpecialSquads.SUICIDE_BOMBER_ID], CF.Team.INS)
	var bomber: CFSoldier = _first(w, true, false)
	if bomber == null:
		check(false, "bomber reach test setup")
		return
	var enemy: CFSoldier = null
	for s in w.soldiers:
		if s.team != bomber.team:
			enemy = s
			break
	if enemy == null:
		check(false, "bomber reach test enemy")
		return
	# Every other man is kept far away, so only this pair can touch.
	for s in w.soldiers:
		if s != bomber and s != enemy:
			s.pos = Vector2(20.0, 20.0 + 6.0 * s.id)
	bomber.pos = Vector2(600.0, 400.0)
	bomber.bomber_target = Vector2.ZERO
	enemy.pos = bomber.pos + Vector2(60.0, 0.0)
	check(not w._bomber_in_contact(bomber), "a bomber 60 px from an enemy does not blow up")
	enemy.pos = bomber.pos + Vector2(38.0, 0.0)
	check(w._bomber_in_contact(bomber), "a bomber 38 px from an enemy blows up")

## The blast is strongest at the centre and weaker at the edge.
func test_blast_falloff() -> void:
	var w: SimWorld = _new_world([CFSpecialSquads.SUICIDE_BOMBER_ID], CF.Team.INS)
	var near: CFSoldier = null
	var far: CFSoldier = null
	var enemies: Array = []
	for s in w.soldiers:
		if s.team == CF.Team.US:
			enemies.append(s)
	if enemies.size() < 2:
		check(false, "blast falloff test setup")
		return
	near = enemies[0]
	far = enemies[1]
	var centre: Vector2 = Vector2(600.0, 400.0)
	for s in w.soldiers:
		s.pos = Vector2(20.0, 20.0 + 6.0 * s.id)
	near.pos = centre + Vector2(4.0, 0.0)
	far.pos = centre + Vector2(54.0, 0.0)
	var near_before: float = near.health
	var far_before: float = far.health
	w._support_blast(centre, CF.Team.INS, "bomber", CFSpecialSquads.BOMBER_BLAST_RADIUS_PX, CFSpecialSquads.BOMBER_BLAST_DAMAGE)
	var near_hit: float = near_before - near.health
	var far_hit: float = far_before - far.health
	check(CFSpecialSquads.BOMBER_BLAST_RADIUS_PX == 60.0, "the blast radius is 60 px", str(CFSpecialSquads.BOMBER_BLAST_RADIUS_PX))
	check(near_hit > 0.0 and far_hit > 0.0, "the blast hurts men near the centre and at the edge", "%0.1f / %0.1f" % [near_hit, far_hit])
	check(near_hit > far_hit, "the blast is weaker at the edge", "%0.1f vs %0.1f" % [near_hit, far_hit])

## Standing beside his own squad does not set a bomber off.
func test_no_friendly_detonation() -> void:
	var w: SimWorld = _new_world([CFSpecialSquads.SUICIDE_BOMBER_ID], CF.Team.INS)
	var bombers: Array = []
	for s in w.soldiers:
		if s.is_bomber:
			bombers.append(s)
	check(bombers.size() == CFSpecialSquads.BOMBER_SIZE, "three bomber men spawn", str(bombers.size()))
	if bombers.is_empty():
		return
	# Own team packed together, every enemy far away.
	for s in w.soldiers:
		if s.is_bomber or s.team == CF.Team.INS:
			s.pos = Vector2(600.0, 400.0) + Vector2(0.0, 8.0 * s.id)
		else:
			s.pos = Vector2(120.0, 620.0)
	var b: CFSoldier = bombers[0]
	b.bomber_target = Vector2.ZERO
	b.bomber_has_order = false
	var before: int = w.events.size()
	w._update_bombers(CF.DT)
	var blasted: bool = false
	for i in range(before, w.events.size()):
		if String((w.events[i] as Dictionary).get("type", "")) == "bomber_detonation":
			blasted = true
	check(not blasted, "a bomber beside his own squad does not detonate")
	check(b.alive, "the bomber lives while only his own men are near")

## The picker card shows both special squads with the real men and the rule.
func test_card_text() -> void:
	var sf: String = CFSquadCard.card_line(CF.Team.US, CFSpecialSquads.SPECIAL_FORCES_ID, 8)
	check(sf.begins_with("8 MEN"), "the special forces card says eight men", sf)
	check(sf.contains("LMG") and sf.contains("MARKSMAN") and sf.contains("GRENADE"), "the special forces card shows its roles", sf)
	check(not sf.contains("JAVELIN") and not sf.contains("RECOILLESS"), "the special forces card shows no launcher", sf)
	var bm: String = CFSquadCard.card_line(CF.Team.INS, CFSpecialSquads.SUICIDE_BOMBER_ID, 8)
	check(bm.begins_with("3 MEN"), "the bomber card says three men", bm)
	check(bm.contains("BOMBER"), "the bomber card names the bomber", bm)
	check(bm.contains("blows up within 40 px"), "the bomber card says what he does in one line", bm)

## Elite men hold their nerve better than a rifle squad man.
func test_elite_morale() -> void:
	var w: SimWorld = _new_world([CFSpecialSquads.SPECIAL_FORCES_ID])
	var sp: CFSoldier = _first(w, false, true)
	var plain: CFSoldier = null
	for s in w.soldiers:
		if s.team == CF.Team.INS and not s.is_bomber:
			plain = s
			break
	if sp == null or plain == null:
		check(false, "elite morale test setup")
		return
	check(sp.base_morale > plain.base_morale, "elite men start with more morale than the enemy squad", "%0.1f vs %0.1f" % [sp.base_morale, plain.base_morale])
