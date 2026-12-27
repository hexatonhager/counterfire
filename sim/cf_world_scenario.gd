class_name CFWorldScenario
extends RefCounted
## Scenario construction: one area of sim_world.gd, moved here by
## the C3 sim_world split with no behaviour change.
##
## Every function takes the world as its first argument, so the world keeps its
## own names as one line wrappers and every call site stays the same. The world
## argument is called wd where a function already uses w.
##
## Save and load state are not here and stay in sim_world.gd, untouched.

static func _add_building(w: SimWorld, b_rect: Rect2, house_id: String, name: String, short: String, plan: String = "standard") -> CFBuilding:
	var b: CFBuilding = CFBuilding.new(b_rect, house_id, name, short, plan)
	w.buildings.append(b)
	return b

## The side the AI commands in this battle: the other side from the player.
static func ai_side(w: SimWorld) -> int:
	return CF.Team.INS if w.player_side == CF.Team.US else CF.Team.US

## The AI side works from the same budget as the player. It takes the map's
## default setup when the budget pays for it, and a cheaper force when it does
## not, so its spend never goes over the budget.
static func _ai_budget_choices(w: SimWorld) -> Array:
	var side: int = CF.Team.INS if w.player_side == CF.Team.US else CF.Team.US
	var fac: String = w.faction_for_side(side)
	return CFSquadBudget.ai_choices(CFLoadouts.slots(side, w.mode, w.battle_size, fac), w.squad_budget, CFLoadouts.default_choices(side, w.mode, w.battle_size))

static func _setup(w: SimWorld) -> void:
	if w.map_id == CFMaps.TEST_ID:
		w._setup_test_map()
	else:
		w._setup_large_map()
	w._setup_objectives()
	w._setup_civilians()
	if w.mode == "defense":
		w._ai_defender_deploy()
	w._waves_setup()

static func _setup_test_map(w: SimWorld) -> void:
	w.buildings.clear()
	w.building = CFWorldScenario._add_building(w, CFFirstContact.BUILDING_RECT, "house_01", "AL-SALAM BAKERY", "BAKERY")
	# Extra destructible houses use the other roof-state sheets from the art library.
	CFWorldScenario._add_building(w, Rect2(250.0, 36.0, 178.0, 106.0), "corner_shop", "CORNER SHOP", "SHOP")
	CFWorldScenario._add_building(w, Rect2(966.0, 54.0, 192.0, 112.0), "apartment_block", "APARTMENT 2B", "APARTMENT")
	CFWorldScenario._add_building(w, Rect2(966.0, 224.0, 192.0, 122.0), "clinic", "AL-NOOR CLINIC", "CLINIC")
	for entry in CFFirstContact.cover_layout():
		var c: Dictionary = entry.duplicate()
		c["id"] = w._next_cover_id
		w._next_cover_id += 1
		c["crushed"] = false
		c["dynamic"] = false
		w.covers.append(c)
	w._generate_cover_spots()
	w._rebuild_nav()
	w._snap_pocket_spots()

	# Units are indexed by their id: 0 Alpha, 1 Warhorse, 2 Red Cell, 3 (reserved).
	# Support battles add 4 (US mortar team) and 5 (INS mortar team).
	# Grand battles add 4 more squads: 6/7/8 (US) and 9/10/11 (INS).
	w._make_units()
	if w.battle_size >= CF.SIZE_ARMY:
		w._setup_army_forces(CFMaps.get_map(w.map_id))
	elif w.battle_size >= CF.SIZE_GRAND:
		w._setup_grand_forces(CFMaps.get_map(w.map_id))
	elif w.battle_size == CF.SIZE_DUEL:
		w._setup_duel_forces(CFMaps.get_map(w.map_id))
	else:
		# 6-man US squad.
		var us_roster: Array = CFFirstContact.US_ROSTER if w.us_faction == CFFirstContact.US_FACTION else CFFactions.roster(w.us_faction, 6)
		us_roster = us_roster.duplicate(true)
		if w.player_side == CF.Team.US and w.player_loadout.size() > 0:
			CFLoadouts.apply_squad_option(us_roster, w.player_loadout[0], CF.Team.US, 0)
		if CFWorldScenario.ai_side(w) == CF.Team.US and w.ai_loadout.size() > 0:
			CFLoadouts.apply_squad_option(us_roster, w.ai_loadout[0], CF.Team.US, 0)
		for i in range(us_roster.size()):
			var entry: Dictionary = us_roster[i]
			var up: Vector2 = Vector2(190.0 + float(i % 3) * 24.0, 586.0 + float(i / 3) * 22.0)
			var s: CFSoldier = w._spawn_soldier(CF.Team.US, CF.UNIT_ALPHA, entry, up, 0.0)
			w.units[CF.UNIT_ALPHA]["member_ids"].append(s.id)

		# 6-man insurgent (or militia) squad.
		var ins_roster: Array = CFFirstContact.INS_ROSTER if w.ins_faction == CFFirstContact.INS_FACTION else CFFactions.roster(w.ins_faction, 6)
		ins_roster = ins_roster.duplicate(true)
		if w.player_side == CF.Team.INS and w.player_loadout.size() > 0:
			CFLoadouts.apply_squad_option(ins_roster, w.player_loadout[0], CF.Team.INS, 0)
		if CFWorldScenario.ai_side(w) == CF.Team.INS and w.ai_loadout.size() > 0:
			CFLoadouts.apply_squad_option(ins_roster, w.ai_loadout[0], CF.Team.INS, 0)
		for i in range(ins_roster.size()):
			var entry2: Dictionary = ins_roster[i]
			var rp: Vector2 = Vector2(806.0 + float(i % 3) * 24.0, 360.0 + float(i / 3) * 22.0)
			var s2: CFSoldier = w._spawn_soldier(CF.Team.INS, CF.UNIT_RED_CELL, entry2, rp, PI)
			w.units[CF.UNIT_RED_CELL]["member_ids"].append(s2.id)

		# Optional US main battle tank (combined-arms variant).
		if w.with_tank:
			var v: CFVehicle = w.spawn_vehicle("mbt", CF.Team.US, CF.UNIT_WARHORSE, Vector2(152.0, 372.0), 0.0, "Warhorse")
			w.units[CF.UNIT_WARHORSE]["vehicle_id"] = v.id
			w.units[CF.UNIT_WARHORSE]["order_pos"] = v.pos
			w.units[CF.UNIT_WARHORSE]["order_facing"] = 0.0
			# The enemy side gets a technical with it, so the test map is not one-sided in armour.
			CFWorldScenario.spawn_vehicle(w, "technical_mg", CF.Team.INS, CF.UNIT_RED_CELL, Vector2(962.0, 300.0), PI, "")

		# Team ammo supply points.
		w.supply_points = [
			{"team": CF.Team.US, "pos": CFFirstContact.US_SUPPLY, "pool": CFFirstContact.US_SUPPLY_POOL, "max_pool": CFFirstContact.US_SUPPLY_POOL},
			{"team": CF.Team.INS, "pos": CFFirstContact.INS_SUPPLY, "pool": CFFirstContact.INS_SUPPLY_POOL, "max_pool": CFFirstContact.INS_SUPPLY_POOL}
		]

		# Initial battle positions. Men start in cover where possible.
		w.issue_move_order(CF.UNIT_ALPHA, Vector2(206.0, 592.0), 0.0, 0.92)
		w._snap_unit_to_order(CF.UNIT_ALPHA)
		w.issue_move_order(CF.UNIT_RED_CELL, Vector2(838.0, 390.0), PI, 1.25)
		w._snap_unit_to_order(CF.UNIT_RED_CELL)
		w.units[CF.UNIT_ALPHA]["holding"] = true
		w.units[CF.UNIT_RED_CELL]["holding"] = true

	w._setup_support_state()
	w._setup_mines_state()
	if w.support_enabled:
		w._setup_support_forces()

	w._refresh_all_cover_and_stance(0.0)
	w._refresh_spotting()
	w._refresh_unit_spot_state(0.0)

## Build a Phase 4 larger map from CFMaps. The Test map keeps its own exact setup above.
static func _setup_large_map(w: SimWorld) -> void:
	var _td0: int = Time.get_ticks_usec()
	var md: Dictionary = CFMaps.get_map(w.map_id)
	w.buildings.clear()
	var blds: Array = md.get("buildings", [])
	for i in range(blds.size()):
		var be: Dictionary = blds[i]
		var b: CFBuilding = CFWorldScenario._add_building(w, be["rect"], String(be["house_id"]), String(be["name"]), String(be["short"]), String(be.get("plan", "standard")))
		if i == 0:
			w.building = b
	if w.building == null and w.buildings.size() > 0:
		w.building = w.buildings[0]
	var _td1: int = Time.get_ticks_usec()
	var cover_entries: Array = (md.get("covers", []) as Array)
	if md.has("props"):
		cover_entries = CFMapKit.covers_from_props(md.get("props", []) as Array)
	for entry in cover_entries:
		var c: Dictionary = (entry as Dictionary).duplicate()
		c["id"] = w._next_cover_id
		w._next_cover_id += 1
		c["crushed"] = false
		c["dynamic"] = false
		w.covers.append(c)
	var _td2: int = Time.get_ticks_usec()
	w._generate_cover_spots()
	var _td3: int = Time.get_ticks_usec()
	w._rebuild_nav()
	w._snap_pocket_spots()
	var _td4: int = Time.get_ticks_usec()
	w._make_units()
	if w.battle_size >= CF.SIZE_ARMY:
		w._setup_army_forces(md)
	elif w.battle_size >= CF.SIZE_GRAND:
		w._setup_grand_forces(md)
	elif w.battle_size == CF.SIZE_DUEL:
		w._setup_duel_forces(md)
	else:
		# A skirmish on a big map starts near the middle of the map, one squad a
		# side, so the first contact comes inside 45 s. The map's own spawn
		# points stay for the grand battle and up, where four columns of squads
		# need the room.
		var us_home: Vector2 = w.skirmish_home(CF.Team.US)
		var ins_home: Vector2 = w.skirmish_home(CF.Team.INS)
		if us_home == Vector2.INF:
			us_home = md["us_spawn"]
		if ins_home == Vector2.INF:
			ins_home = md["ins_spawn"]
		var us_roster: Array = CFFirstContact.US_ROSTER if w.us_faction == CFFirstContact.US_FACTION else CFFactions.roster(w.us_faction, 6)
		us_roster = us_roster.duplicate(true)
		if w.player_side == CF.Team.US and w.player_loadout.size() > 0:
			CFLoadouts.apply_squad_option(us_roster, w.player_loadout[0], CF.Team.US, 0)
		if CFWorldScenario.ai_side(w) == CF.Team.US and w.ai_loadout.size() > 0:
			CFLoadouts.apply_squad_option(us_roster, w.ai_loadout[0], CF.Team.US, 0)
		for i in range(us_roster.size()):
			var up: Vector2 = CFWorldScenario._spawn_block_point(w, us_home, i)
			var s: CFSoldier = w._spawn_soldier(CF.Team.US, CF.UNIT_ALPHA, us_roster[i], up, 0.0)
			w.units[CF.UNIT_ALPHA]["member_ids"].append(s.id)
		var ins_roster: Array = CFFirstContact.INS_ROSTER if w.ins_faction == CFFirstContact.INS_FACTION else CFFactions.roster(w.ins_faction, 6)
		ins_roster = ins_roster.duplicate(true)
		if w.player_side == CF.Team.INS and w.player_loadout.size() > 0:
			CFLoadouts.apply_squad_option(ins_roster, w.player_loadout[0], CF.Team.INS, 0)
		if CFWorldScenario.ai_side(w) == CF.Team.INS and w.ai_loadout.size() > 0:
			CFLoadouts.apply_squad_option(ins_roster, w.ai_loadout[0], CF.Team.INS, 0)
		for i in range(ins_roster.size()):
			var rp: Vector2 = CFWorldScenario._spawn_block_point(w, ins_home, i)
			var s2: CFSoldier = w._spawn_soldier(CF.Team.INS, CF.UNIT_RED_CELL, ins_roster[i], rp, PI)
			w.units[CF.UNIT_RED_CELL]["member_ids"].append(s2.id)
		if w.with_tank:
			# The main tank starts with the squad it supports, not back at the map edge.
			var tank_home: Vector2 = w.clamp_world(us_home + Vector2(-70.0, 90.0), 40.0)
			var v: CFVehicle = w.spawn_vehicle("mbt", CF.Team.US, CF.UNIT_WARHORSE, tank_home, 0.0, "Warhorse")
			w.units[CF.UNIT_WARHORSE]["vehicle_id"] = v.id
			w.units[CF.UNIT_WARHORSE]["order_pos"] = v.pos
			w.units[CF.UNIT_WARHORSE]["order_facing"] = 0.0
		w.supply_points = [
			{"team": CF.Team.US, "pos": md["us_supply"], "pool": int(md["us_supply_pool"]), "max_pool": int(md["us_supply_pool"])},
			{"team": CF.Team.INS, "pos": md["ins_supply"], "pool": int(md["ins_supply_pool"]), "max_pool": int(md["ins_supply_pool"])}
		]
		w.issue_move_order(CF.UNIT_ALPHA, us_home, 0.0, 0.92)
		w._snap_unit_to_order(CF.UNIT_ALPHA)
		w.issue_move_order(CF.UNIT_RED_CELL, ins_home, PI, 1.25)
		w._snap_unit_to_order(CF.UNIT_RED_CELL)
		w.units[CF.UNIT_ALPHA]["holding"] = true
		w.units[CF.UNIT_RED_CELL]["holding"] = true
	w._setup_support_state()
	w._setup_mines_state()
	if w.support_enabled:
		w._setup_support_forces()
	w._refresh_all_cover_and_stance(0.0)
	w._refresh_spotting()
	w._refresh_unit_spot_state(0.0)

static func _make_units(w: SimWorld) -> void:
	w.units.clear()
	var n: int = CF.ARMY_UNIT_COUNT if w.battle_size >= CF.SIZE_ARMY else (12 if w.battle_size >= CF.SIZE_GRAND else (6 if w.support_enabled else 4))
	for i in range(n):
		w.units.append(w._new_unit(i))

## A spawn point the nav grid accepts, walking outward in 2 px steps when the
## clamped point falls in a blocker cell. A candidate outside the world margin
## or inside a blocker cell fails, and the next offset on the walk is tried.
const SPAWN_STEP_PX: float = 2.0
const SPAWN_WALK_RINGS: int = 24

static func _spawn_free_point(w: SimWorld, p: Vector2, margin: float) -> Vector2:
	var base: Vector2 = w.clamp_world(p, margin)
	if w.nav_inf == null or not w.nav_inf.is_blocked_point(base):
		return base
	for ring in range(1, SPAWN_WALK_RINGS + 1):
		var r: float = float(ring) * SPAWN_STEP_PX
		var steps: int = ring * 2
		for i in range(steps):
			var t: float = -r + float(i) * SPAWN_STEP_PX
			for off in [Vector2(t, -r), Vector2(r, t), Vector2(-t, r), Vector2(-r, -t)]:
				var q: Vector2 = base + (off as Vector2)
				if q.x < margin or q.y < margin or q.x > w.world_w - margin or q.y > w.world_h - margin:
					continue
				if w.nav_inf.is_blocked_point(q):
					continue
				return q
	return w.clamp_world(w.nav_inf.nearest_free_world(base), margin)

static func _spawn_block_point(w: SimWorld, anchor: Vector2, j: int) -> Vector2:
	var offs: Array[Vector2] = [
		Vector2(-24, -14), Vector2(-8, -14), Vector2(8, -14), Vector2(24, -14),
		Vector2(-24, 14), Vector2(-8, 14), Vector2(8, 14), Vector2(24, 14)
	]
	return CFWorldScenario._spawn_free_point(w, anchor + offs[j % offs.size()], 32.0)

static func _grand_anchor(w: SimWorld, md: Dictionary, team: int, si: int) -> Vector2:
	var key_a: String = "us_spawn_anchors" if team == CF.Team.US else "ins_spawn_anchors"
	var anchors: Array = md.get(key_a, [])
	if si < anchors.size():
		return anchors[si] as Vector2
	var h: float = float(md["height"])
	var x: float = 110.0 if team == CF.Team.US else float(md["width"]) - 110.0
	var base_y: float = float((md["us_spawn"] as Vector2).y) if team == CF.Team.US else float((md["ins_spawn"] as Vector2).y)
	return Vector2(x, clampf(base_y + (float(si) - 1.5) * minf(260.0, h * 0.22), 90.0, h - 90.0))

static func _setup_supply_points_from_map(w: SimWorld, md: Dictionary) -> void:
	w.supply_points = [
		{"team": CF.Team.US, "pos": md["us_supply"], "pool": int(md["us_supply_pool"]), "max_pool": int(md["us_supply_pool"])},
		{"team": CF.Team.INS, "pos": md["ins_supply"], "pool": int(md["ins_supply_pool"]), "max_pool": int(md["ins_supply_pool"])}
	]

static func _spawn_main_tank_at(w: SimWorld, pos: Vector2) -> void:
	if not w.with_tank:
		return
	var v: CFVehicle = w.spawn_vehicle("mbt", CF.Team.US, CF.UNIT_WARHORSE, pos, 0.0, "Warhorse")
	w.units[CF.UNIT_WARHORSE]["vehicle_id"] = v.id
	w.units[CF.UNIT_WARHORSE]["order_pos"] = v.pos
	w.units[CF.UNIT_WARHORSE]["order_facing"] = 0.0

## 1 vs 1 duel: one leader per side, using the map spawn anchor.
static func _setup_duel_forces(w: SimWorld, md: Dictionary) -> void:
	var us_roster: Array = w._squad_roster(w.us_faction, 0, 1, false)
	if w.player_side == CF.Team.US and w.player_loadout.size() > 0:
		CFLoadouts.apply_duel_option(us_roster, w.player_loadout[0], CF.Team.US)
	if CFWorldScenario.ai_side(w) == CF.Team.US and w.ai_loadout.size() > 0:
		CFLoadouts.apply_duel_option(us_roster, w.ai_loadout[0], CF.Team.US)
	var us_pos: Vector2 = md["us_spawn"]
	var s: CFSoldier = w._spawn_soldier(CF.Team.US, CF.UNIT_ALPHA, us_roster[0], us_pos, 0.0)
	w.units[CF.UNIT_ALPHA]["member_ids"].append(s.id)
	var ins_roster: Array = w._squad_roster(w.ins_faction, 0, 1, false)
	if w.player_side == CF.Team.INS and w.player_loadout.size() > 0:
		CFLoadouts.apply_duel_option(ins_roster, w.player_loadout[0], CF.Team.INS)
	if CFWorldScenario.ai_side(w) == CF.Team.INS and w.ai_loadout.size() > 0:
		CFLoadouts.apply_duel_option(ins_roster, w.ai_loadout[0], CF.Team.INS)
	var ins_pos: Vector2 = md["ins_spawn"]
	var s2: CFSoldier = w._spawn_soldier(CF.Team.INS, CF.UNIT_RED_CELL, ins_roster[0], ins_pos, PI)
	w.units[CF.UNIT_RED_CELL]["member_ids"].append(s2.id)
	CFWorldScenario._spawn_main_tank_at(w, us_pos)
	CFWorldScenario._setup_supply_points_from_map(w, md)
	w.issue_move_order(CF.UNIT_ALPHA, us_pos, 0.0, 1.0)
	w._snap_unit_to_order(CF.UNIT_ALPHA)
	w.issue_move_order(CF.UNIT_RED_CELL, ins_pos, PI, 1.0)
	w._snap_unit_to_order(CF.UNIT_RED_CELL)
	w.units[CF.UNIT_ALPHA]["holding"] = true
	w.units[CF.UNIT_RED_CELL]["holding"] = true

static func _roster_role_template(w: SimWorld, base: Array, flag: String) -> Dictionary:
	for b in base:
		var bd: Dictionary = b
		if bool(bd.get(flag, false)):
			return bd
	return base[base.size() - 1] as Dictionary

## Build an 8-man squad roster for grand battles. Every squad has a leader, a
## machine gunner, a medic, an engineer, a specialist and riflemen. In combined
## arms the fourth squad carries the ATGM and recoilless teams instead of two
## riflemen, so each side stays at exactly 32 soldiers.
static func _squad_roster(w: SimWorld, faction_id: String, squad_index: int, count: int, combined_extra: bool = false) -> Array:
	var fac: Dictionary = CFFactions.get_faction(faction_id)
	var base: Array = fac["roster"]
	if count <= 1:
		var one: Dictionary = (base[0] as Dictionary).duplicate(true)
		one["faction"] = faction_id
		one["leader"] = true
		return [one]
	var leader_t: Dictionary = base[0]
	var mg_t: Dictionary = base[mini(1, base.size() - 1)]
	var spec_t: Dictionary = base[mini(2, base.size() - 1)]
	var medic_t: Dictionary = CFWorldScenario._roster_role_template(w, base, "medic")
	var eng_t: Dictionary = CFWorldScenario._roster_role_template(w, base, "engineer")
	var rifle_t: Dictionary = base[base.size() - 1]
	for b in base:
		var bd: Dictionary = b
		if not bool(bd.get("leader", false)) and not bool(bd.get("medic", false)) and not bool(bd.get("engineer", false)) and String(bd.get("role", "")).to_lower().contains("rifle"):
			rifle_t = bd
			break
	var slot_templates: Array = [leader_t, mg_t, medic_t, rifle_t, rifle_t, eng_t, spec_t, rifle_t]
	var out: Array = []
	var seen: Dictionary = {}
	var fac_team: int = CFFactions.team(faction_id)
	for j in range(count):
		var t: Dictionary = slot_templates[j % slot_templates.size()]
		var e: Dictionary = t.duplicate(true)
		e["faction"] = faction_id
		e["leader"] = j == 0
		e["medic"] = j == 2
		e["medkits"] = 3 if j == 2 else 0
		e["engineer"] = j == 5
		if combined_extra and squad_index == 3:
			if CFFactions.is_modern(faction_id):
				if j == 3 or j == 7:
					var slot_k: String = "launcher" if j == 3 else "launcher2"
					var w_k: String = CFFactions.kit_weapon(faction_id, slot_k)
					e = {"name": "%s %s" % [String(e["name"]), "II" if j == 7 else ""], "rank": String(e.get("rank", "")), "role": "Anti-Tank Gunner", "weapon": w_k, "faction": faction_id, "actor": CFFactions.actor_id(faction_id, "at"), "leader": false, "medic": false, "engineer": false}
			elif fac_team == CF.Team.US:
				if j == 3:
					e = {"name": "Mira Chen", "rank": "SPC", "role": "ATGM Gunner", "weapon": "atgm", "faction": faction_id, "actor": "psf_at_gunner", "leader": false, "medic": false, "engineer": false}
				elif j == 7:
					e = {"name": "Dante Brooks", "rank": "PFC", "role": "Recoilless Gunner", "weapon": "recoilless", "faction": faction_id, "actor": "psf_at_gunner", "leader": false, "medic": false, "engineer": false}
			elif j == 3:
				e = {"name": "Bashir Qasim", "rank": "", "role": "Recoilless Gunner", "weapon": "recoilless", "faction": faction_id, "actor": "ins_rpg_leader", "leader": false, "medic": false, "engineer": false}
		var nm: String = String(e["name"])
		if squad_index > 0:
			nm = "%s %d" % [nm, squad_index + 1]
		if seen.has(nm):
			var k: int = 2
			while seen.has("%s %d" % [nm, k]):
				k += 1
			nm = "%s %d" % [nm, k]
		seen[nm] = true
		e["name"] = nm
		out.append(e)
	return out

static func _setup_grand_forces(w: SimWorld, md: Dictionary) -> void:
	var us_pts: Array = md.get("us_spawn_points", [])
	var ins_pts: Array = md.get("ins_spawn_points", [])
	var us_ids: Array[int] = [CF.UNIT_ALPHA, 6, 7, 8]
	var ins_ids: Array[int] = [CF.UNIT_RED_CELL, 9, 10, 11]
	for si in range(4):
		var uid: int = us_ids[si]
		var anchor: Vector2 = CFWorldScenario._grand_anchor(w, md, CF.Team.US, si)
		var roster: Array = CFWorldScenario._squad_roster(w, w.us_faction, si, 8, w.with_tank)
		if w.player_side == CF.Team.US and si < w.player_loadout.size():
			CFLoadouts.apply_squad_option(roster, w.player_loadout[si], CF.Team.US, si)
		if CFWorldScenario.ai_side(w) == CF.Team.US and si < w.ai_loadout.size():
			CFLoadouts.apply_squad_option(roster, w.ai_loadout[si], CF.Team.US, si)
		for j in range(roster.size()):
			var sp: Vector2 = us_pts[si * 8 + j] if us_pts.size() >= si * 8 + j + 1 else CFWorldScenario._spawn_block_point(w, anchor, j)
			var s: CFSoldier = w._spawn_soldier(CF.Team.US, uid, roster[j], sp, 0.0)
			w.units[uid]["member_ids"].append(s.id)
		var uid2: int = ins_ids[si]
		var anchor2: Vector2 = CFWorldScenario._grand_anchor(w, md, CF.Team.INS, si)
		var roster2: Array = CFWorldScenario._squad_roster(w, w.ins_faction, si, 8, w.with_tank)
		if w.player_side == CF.Team.INS and si < w.player_loadout.size():
			CFLoadouts.apply_squad_option(roster2, w.player_loadout[si], CF.Team.INS, si)
		if CFWorldScenario.ai_side(w) == CF.Team.INS and si < w.ai_loadout.size():
			CFLoadouts.apply_squad_option(roster2, w.ai_loadout[si], CF.Team.INS, si)
		for j in range(roster2.size()):
			var sp2: Vector2 = ins_pts[si * 8 + j] if ins_pts.size() >= si * 8 + j + 1 else CFWorldScenario._spawn_block_point(w, anchor2, j)
			var s2: CFSoldier = w._spawn_soldier(CF.Team.INS, uid2, roster2[j], sp2, PI)
			w.units[uid2]["member_ids"].append(s2.id)
	CFWorldScenario._spawn_main_tank_at(w, md["us_spawn"])
	CFWorldScenario._setup_supply_points_from_map(w, md)
	for si in range(4):
		var uid3: int = us_ids[si]
		w.issue_move_order(uid3, CFWorldScenario._grand_anchor(w, md, CF.Team.US, si), 0.0, 0.88)
		w._snap_unit_to_order(uid3)
		w.units[uid3]["holding"] = true
		var uid4: int = ins_ids[si]
		w.issue_move_order(uid4, CFWorldScenario._grand_anchor(w, md, CF.Team.INS, si), PI, 0.88)
		w._snap_unit_to_order(uid4)
		w.units[uid4]["holding"] = true

## Where a field army squad stands. 32 squads go along the friendly edge in
## four columns of eight, each column 70 px further in from the edge.
static func _army_anchor(w: SimWorld, md: Dictionary, team: int, si: int) -> Vector2:
	var h: float = float(md["height"])
	var ww: float = float(md["width"])
	var rows: int = int(ceil(float(CF.SQUADS_ARMY) / 4.0))
	var col: int = si / rows
	var row: int = si % rows
	var y: float = 120.0 + (h - 240.0) * (float(row) / float(maxi(1, rows - 1)))
	var x: float = 90.0 + float(col) * 70.0 if team == CF.Team.US else ww - 90.0 - float(col) * 70.0
	return CFWorldScenario._spawn_free_point(w, Vector2(x, clampf(y, 90.0, h - 90.0)), 32.0)

## Where one man of a field army squad stands around its anchor: three abreast,
## four rows, tight enough to stay one squad on the map.
static func _army_spawn_point(w: SimWorld, anchor: Vector2, j: int) -> Vector2:
	var offs: Vector2 = Vector2((float(j % 3) - 1.0) * 26.0, (float(j / 3) - 1.5) * 22.0)
	return CFWorldScenario._spawn_free_point(w, anchor + offs, 32.0)

## A field army: 32 squads of up to 12 men a side, the vehicles and the supply
## points. Every squad is its own unit, so orders, spotting, morale and the AI
## all work on it exactly as they do on a grand battle squad.
static func _setup_army_forces(w: SimWorld, md: Dictionary) -> void:
	var per_squad: int = CF.SQUAD_MEN_ARMY
	var us_ids: Array[int] = CF.army_squad_ids(CF.Team.US)
	var ins_ids: Array[int] = CF.army_squad_ids(CF.Team.INS)
	for si in range(CF.SQUADS_ARMY):
		var uid: int = us_ids[si]
		var anchor: Vector2 = CFWorldScenario._army_anchor(w, md, CF.Team.US, si)
		var roster: Array = w._squad_roster(w.us_faction, si, per_squad, w.with_tank)
		if w.player_side == CF.Team.US and si < w.player_loadout.size():
			CFLoadouts.apply_squad_option(roster, w.player_loadout[si], CF.Team.US, si)
		if CFWorldScenario.ai_side(w) == CF.Team.US and si < w.ai_loadout.size():
			CFLoadouts.apply_squad_option(roster, w.ai_loadout[si], CF.Team.US, si)
		for j in range(roster.size()):
			var sp: Vector2 = CFWorldScenario._army_spawn_point(w, anchor, j)
			var s: CFSoldier = w._spawn_soldier(CF.Team.US, uid, roster[j], sp, 0.0)
			(w.units[uid]["member_ids"] as Array).append(s.id)
		var uid2: int = ins_ids[si]
		var anchor2: Vector2 = CFWorldScenario._army_anchor(w, md, CF.Team.INS, si)
		var roster2: Array = w._squad_roster(w.ins_faction, si, per_squad, w.with_tank)
		if w.player_side == CF.Team.INS and si < w.player_loadout.size():
			CFLoadouts.apply_squad_option(roster2, w.player_loadout[si], CF.Team.INS, si)
		if CFWorldScenario.ai_side(w) == CF.Team.INS and si < w.ai_loadout.size():
			CFLoadouts.apply_squad_option(roster2, w.ai_loadout[si], CF.Team.INS, si)
		for j2 in range(roster2.size()):
			var sp2: Vector2 = CFWorldScenario._army_spawn_point(w, anchor2, j2)
			var s2: CFSoldier = w._spawn_soldier(CF.Team.INS, uid2, roster2[j2], sp2, PI)
			(w.units[uid2]["member_ids"] as Array).append(s2.id)
	CFWorldScenario._spawn_main_tank_at(w, md["us_spawn"])
	CFWorldScenario._setup_supply_points_from_map(w, md)
	for si2 in range(CF.SQUADS_ARMY):
		var u3: int = us_ids[si2]
		w.issue_move_order(u3, CFWorldScenario._army_anchor(w, md, CF.Team.US, si2), 0.0, 0.88)
		w._snap_unit_to_order(u3)
		w.units[u3]["holding"] = true
		var u4: int = ins_ids[si2]
		w.issue_move_order(u4, CFWorldScenario._army_anchor(w, md, CF.Team.INS, si2), PI, 0.88)
		w._snap_unit_to_order(u4)
		w.units[u4]["holding"] = true

static func _setup_objectives(w: SimWorld) -> void:
	w.objectives.clear()
	w.defender_heat.clear()
	var md: Dictionary = CFMaps.get_map(w.map_id)
	var raw: Array = md.get("objectives", [])
	for i in range(raw.size()):
		var o: Dictionary = raw[i]
		var owner_team: int = -1
		if w.mode == "defense":
			owner_team = w.ai_team()
		elif w.mode == "attack":
			owner_team = w.player_side
		w.objectives.append({
			"id": i, "name": String(o["name"]), "pos": o["pos"], "radius": float(o["radius"]),
			"owner_team": owner_team, "control": 0.0, "contested": false, "capture_time": 5.0
		})
		w.defender_heat.append(0.0)

## Infantry squads of a team that have members in this battle, in unit id order.
static func team_squad_ids(w: SimWorld, team: int) -> Array[int]:
	var out: Array[int] = []
	for uid in range(w.units.size()):
		var u: Dictionary = w.units[uid]
		if int(u["team"]) != team or String(u["kind"]) != "infantry":
			continue
		if (u["member_ids"] as Array).is_empty():
			continue
		out.append(uid)
	return out

static func player_squad_ids(w: SimWorld) -> Array[int]:
	return CFWorldScenario.team_squad_ids(w, w.player_side)

static func player_unit_id(w: SimWorld) -> int:
	return CF.UNIT_ALPHA if w.player_side == CF.Team.US else CF.UNIT_RED_CELL

static func enemy_unit_id(w: SimWorld) -> int:
	return CF.UNIT_RED_CELL if w.player_side == CF.Team.US else CF.UNIT_ALPHA

static func ai_team(w: SimWorld) -> int:
	return 1 - w.player_side

static func player_result(w: SimWorld) -> String:
	return "us" if w.player_side == CF.Team.US else "ins"

static func ai_result(w: SimWorld) -> String:
	return "ins" if w.player_side == CF.Team.US else "us"

static func player_won(w: SimWorld) -> bool:
	return w.result == CFWorldScenario.player_result(w)

static func ai_controls_team(w: SimWorld, team: int) -> bool:
	if team == w.player_side:
		return team == CF.Team.US and w.us_ai_enabled
	return true

static func clamp_world(w: SimWorld, p: Vector2, margin: float = 20.0) -> Vector2:
	return Vector2(clampf(p.x, margin, w.world_w - margin), clampf(p.y, margin, w.world_h - margin))

## Spawn any Phase 3A vehicle. Extra vehicles share a unit id only for hold-fire
## and order flags; the player's tank stays CF.UNIT_WARHORSE.
static func spawn_vehicle(w: SimWorld, kind: String, team: int, unit_id: int, pos: Vector2, facing: float = 0.0, vehicle_name: String = "") -> CFVehicle:
	# Modern factions field their own vehicles in place of the US class on the map.
	var fac: String = w.faction_for_side(team)
	if CFFactions.is_modern(fac):
		kind = CFVehicles.faction_kind(kind, fac)
	var v: CFVehicle = CFVehicle.new()
	v.id = w.vehicles.size()
	v.team = team
	if unit_id < 0 or unit_id >= w.units.size():
		unit_id = CF.UNIT_WARHORSE if team == CF.Team.US else CF.UNIT_RED_CELL
	v.unit_id = unit_id
	v.pos = pos
	v.hull_facing = facing
	v.final_facing = facing
	v.apply_kind(kind)
	if vehicle_name != "":
		v.name = vehicle_name
	elif CFFactions.is_modern(fac):
		v.name = CFVehicles.name_for(kind)
	v.last_seen_us = pos
	v.last_seen_ins = pos
	w.vehicles.append(v)
	if team == CF.Team.US and unit_id == CF.UNIT_WARHORSE and int(w.units[CF.UNIT_WARHORSE].get("vehicle_id", -1)) == -1:
		w.units[CF.UNIT_WARHORSE]["vehicle_id"] = v.id
		w.units[CF.UNIT_WARHORSE]["order_pos"] = pos
		w.units[CF.UNIT_WARHORSE]["order_facing"] = facing
	w._tank_code_tick = -1
	return v

static func vehicle_by_id(w: SimWorld, vid: int) -> CFVehicle:
	if vid < 0 or vid >= w.vehicles.size():
		return null
	return w.vehicles[vid]

## The player's US vehicle fleet, in spawn order. The fleet is read from the
## vehicle list itself, so there is no second copy of it to fall out of date.
## The active vehicle is units[CF.UNIT_WARHORSE]["vehicle_id"].
static func warhorse_vehicle_ids(w: SimWorld) -> Array:
	var out: Array = []
	for v in w.vehicles:
		if v != null and v.team == CF.Team.US and v.unit_id == CF.UNIT_WARHORSE:
			out.append(v.id)
	return out

## Spawn the map's vehicle fleet after the main tank exists. The map data holds
## the whole fleet for each side, so both battle sizes carry the same armour:
## 2 MRAP and 1 light armour a side on the four big maps (buffy, m2329). A side
## fields 4 vehicles, counting the US main tank. Pass per_side = 3 to measure the
## old 6-vehicle cap on a big battle.
## The entries a side may keep after the hard per-side armour limits. The
## kinds the side already has on the map count against the limits first.
static func _allowed_armour(entries: Array, already_kinds: Array) -> Array:
	var counts: Dictionary = {}
	for k0 in already_kinds:
		var k: String = String(k0)
		counts[k] = int(counts.get(k, 0)) + 1
	var out: Array = []
	for e0 in entries:
		var e: Dictionary = e0
		var kind: String = String(e["kind"])
		var lim: int = CFLoadouts.armour_limit_for(kind)
		if lim > 0 and int(counts.get(kind, 0)) >= lim:
			continue
		counts[kind] = int(counts.get(kind, 0)) + 1
		out.append(e)
	return out

## The entries a side keeps, with the MRAP minimum put back when the shelf or
## the cap left the list without one. The map's own list is the source of the
## entry, so an MRAP still stands where the map put it. The armour limit runs
## afterwards and still caps the count at ARMOUR_LIMIT_MRAP.
static func _with_min_mrap(entries: Array, map_entries: Array, already_kinds: Array) -> Array:
	var want: int = CFLoadouts.ARMOUR_MIN_MRAP
	if want <= 0:
		return entries
	var have: int = 0
	for k0 in already_kinds:
		if String(k0) == "mrap":
			have += 1
	for e0 in entries:
		if String((e0 as Dictionary)["kind"]) == "mrap":
			have += 1
	if have >= want:
		return entries
	var out: Array = entries.duplicate()
	for m0 in map_entries:
		var me: Dictionary = m0
		if String(me["kind"]) != "mrap":
			continue
		var dup: bool = false
		for e1 in out:
			if (e1 as Dictionary) == me:
				dup = true
				break
		if dup:
			continue
		out.insert(0, me)
		have += 1
		if have >= want:
			break
	return out

## The map's own entries picked by kind for one shelf plan: the first MRAP and
## scout car entries in map order, no more of each kind than the plan asks for.
## The tank is not in this list, so a shelf never spawns a second one.
static func _entries_for_plan(map_entries: Array, plan: Dictionary) -> Array:
	var out: Array = []
	var counts: Dictionary = {}
	for i in range(1, map_entries.size()):
		var e: Dictionary = map_entries[i]
		var kind: String = String(e["kind"])
		var want: int = int(plan.get(kind, 0))
		if want <= 0 or int(counts.get(kind, 0)) >= want:
			continue
		counts[kind] = int(counts.get(kind, 0)) + 1
		out.append(e)
	return out

static func spawn_map_vehicles(w: SimWorld, per_side: int = 0) -> void:
	if w.vehicles.is_empty() or w.map_id == CFMaps.TEST_ID:
		return
	var cap: int = per_side if per_side > 0 else 4
	var us_cap: int = cap
	if per_side <= 0 and w.player_side == CF.Team.US and w.battle_size >= CF.SIZE_GRAND and w.player_loadout.size() > 4:
		us_cap = CFLoadouts.vehicle_cap_for(w.player_loadout[4], cap)
	var md: Dictionary = CFMaps.get_map(w.map_id)
	# The US main tank is already on the map. It counts as one of the side's
	# vehicles and against the hard per-side armour limits.
	var us_vs: Array = md.get("us_vehicle_spawns", [])
	var us_entries: Array = []
	var plan: Dictionary = {}
	if per_side <= 0 and w.player_side == CF.Team.US and w.battle_size >= CF.SIZE_GRAND and w.player_loadout.size() > 4:
		plan = CFLoadouts.fleet_plan_for(String(w.player_loadout[4]))
	if not plan.is_empty():
		# The slot names one vehicle kind and one only, so the plan spawns one
		# vehicle and never a group.
		us_entries = CFWorldScenario._entries_for_plan(us_vs, plan)
	else:
		for i in range(1, mini(us_cap, us_vs.size())):
			us_entries.append(us_vs[i])
		if us_cap >= 4 and md.has("us_extra_vehicle"):
			us_entries.append(md["us_extra_vehicle"])
	var us_have: Array = []
	if us_vs.size() > 0:
		us_have.append(String((us_vs[0] as Dictionary)["kind"]))
	# A player's armour slot now spawns exactly the one vehicle it names, so a
	# slot that picked the scout car is not padded with an MRAP. A map/AI fleet
	# with no plan keeps the agreed one-MRAP minimum.
	if plan.is_empty():
		us_entries = CFWorldScenario._with_min_mrap(us_entries, us_vs, us_have)
	for e0 in CFWorldScenario._allowed_armour(us_entries, us_have):
		var ue: Dictionary = e0
		CFWorldScenario.spawn_vehicle(w, String(ue["kind"]), CF.Team.US, CF.UNIT_WARHORSE, ue["pos"], float(ue["facing"]), String(ue.get("name", "")))
	var ins_vs: Array = md.get("ins_vehicle_spawns", [])
	var ins_entries: Array = []
	for i in range(mini(cap, ins_vs.size())):
		ins_entries.append(ins_vs[i])
	if cap >= 4 and md.has("ins_extra_vehicle"):
		ins_entries.append(md["ins_extra_vehicle"])
	ins_entries = CFWorldScenario._with_min_mrap(ins_entries, ins_vs, [])
	for e1 in CFWorldScenario._allowed_armour(ins_entries, []):
		var ie: Dictionary = e1
		CFWorldScenario.spawn_vehicle(w, String(ie["kind"]), CF.Team.INS, CF.UNIT_RED_CELL, ie["pos"], float(ie["facing"]), String(ie.get("name", "")))

static func _new_unit(w: SimWorld, id: int) -> Dictionary:
	var us_fac: Dictionary = CFFactions.get_faction(w.us_faction)
	var ins_fac: Dictionary = CFFactions.get_faction(w.ins_faction)
	if w.battle_size >= CF.SIZE_ARMY and id >= CF.ARMY_US_SQUAD_BASE:
		return CFWorldScenario._army_squad_unit(w, id, us_fac, ins_fac)
	match id:
		CF.UNIT_ALPHA:
			var u: Dictionary = w._unit_dict(id, CF.Team.US, "infantry", "Alpha Squad", "ALPHA", String(us_fac["short"]) + "  ·  RIFLE SQUAD")
			u["faction"] = w.us_faction
			return u
		CF.UNIT_WARHORSE:
			return w._unit_dict(id, CF.Team.US, "tank", "Warhorse", "WARHORSE", "Main Battle Tank")
		CF.UNIT_RED_CELL:
			var title: String = "Red Cell" if w.ins_faction == "insurgents" else String(ins_fac["name"])
			var short: String = "RED CELL" if w.ins_faction == "insurgents" else String(ins_fac["short"])
			var u2: Dictionary = w._unit_dict(id, CF.Team.INS, "infantry", title, short, String(ins_fac["short"]) + "  ·  SQUAD")
			u2["faction"] = w.ins_faction
			return u2
		CF.UNIT_HORNET:
			return w._unit_dict(id, CF.Team.INS, "infantry", "Hornet Team", "HORNET", "Assault Squad")
		CF.UNIT_MORTAR:
			var um: Dictionary = w._unit_dict(id, CF.Team.US, "mortar", "Mortar Team", "MORTAR", "81mm  ·  3-MAN CREW")
			um["faction"] = w.us_faction
			return um
		CF.UNIT_MORTAR_INS:
			var ui: Dictionary = w._unit_dict(id, CF.Team.INS, "mortar", "Enemy Mortar Team", "MORTAR", String(ins_fac["short"]) + "  ·  82mm")
			ui["faction"] = w.ins_faction
			return ui
		6:
			return w._grand_squad_unit(id, CF.Team.US, "Bravo Squad", "BRAVO", us_fac)
		7:
			return w._grand_squad_unit(id, CF.Team.US, "Charlie Squad", "CHARLIE", us_fac)
		8:
			return w._grand_squad_unit(id, CF.Team.US, "Delta Squad", "DELTA", us_fac)
		9:
			var t9: String = "Red Cell 2" if w.ins_faction == "insurgents" else String(ins_fac["name"]) + " 2"
			return w._grand_squad_unit(id, CF.Team.INS, t9, "CELL 2", ins_fac)
		10:
			var t10: String = "Red Cell 3" if w.ins_faction == "insurgents" else String(ins_fac["name"]) + " 3"
			return w._grand_squad_unit(id, CF.Team.INS, t10, "CELL 3", ins_fac)
		11:
			var t11: String = "Red Cell 4" if w.ins_faction == "insurgents" else String(ins_fac["name"]) + " 4"
			return w._grand_squad_unit(id, CF.Team.INS, t11, "CELL 4", ins_fac)
	return {}

## One squad of a field army, named by its place on its side.
static func _army_squad_unit(w: SimWorld, id: int, us_fac: Dictionary, ins_fac: Dictionary) -> Dictionary:
	var team: int = CF.Team.US if id < CF.ARMY_INS_SQUAD_BASE else CF.Team.INS
	var i: int = CF.army_squad_index(id)
	if i < 0:
		i = 0
	if team == CF.Team.US:
		var names: Array[String] = ["Alpha Squad", "Bravo Squad", "Charlie Squad", "Delta Squad"]
		var title: String = names[i] if i < names.size() else "Squad %02d" % [i + 1]
		var us_short: String = "SQUAD %02d" % [i + 1] if i >= names.size() else String(names[i]).to_upper().replace(" SQUAD", "")
		return w._grand_squad_unit(id, CF.Team.US, title, us_short, us_fac)
	var ins_title: String = "Red Cell" if i == 0 else "Cell %d" % [i + 1]
	var ins_short: String = "RED CELL" if i == 0 else "CELL %d" % [i + 1]
	if w.ins_faction != "insurgents":
		ins_title = String(ins_fac["name"]) if i == 0 else String(ins_fac["name"]) + " %d" % [i + 1]
		ins_short = String(ins_fac["short"]) if i == 0 else String(ins_fac["short"]) + " %d" % [i + 1]
	return w._grand_squad_unit(id, CF.Team.INS, ins_title, ins_short, ins_fac)

static func _grand_squad_unit(w: SimWorld, id: int, team: int, title: String, short: String, fac: Dictionary) -> Dictionary:
	var u: Dictionary = w._unit_dict(id, team, "infantry", title, short, String(fac["short"]) + "  ·  RIFLE SQUAD")
	u["faction"] = w.us_faction if team == CF.Team.US else w.ins_faction
	return u

static func _unit_dict(w: SimWorld, id: int, team: int, kind: String, name: String, short: String, subtitle: String) -> Dictionary:
	return {
		"id": id, "team": team, "kind": kind, "name": name, "short": short, "subtitle": subtitle,
		"faction": w.us_faction if team == CF.Team.US else w.ins_faction,
		"member_ids": [], "vehicle_id": -1,
		"order_pos": Vector2.ZERO, "order_facing": 0.0, "order_frontage": 1.0, "has_order": false,
		"hold_fire": false, "force_prone": false, "holding": false, "suppress_target": Vector2.INF,
		"pinned": false, "pin_denied": false,
		"suppress_timer": 0.0, "surrendered": false, "resupplying": false, "rally_cd": 0.0,
		"ai_think": 0.0, "ai_mg_cd": 0.0, "ai_last_seen": Vector2.INF, "ai_last_seen_time": -99.0, "ai_order_time": -99.0,
		"ai_progress_tick": 0, "ai_damage_tick": 0, "ai_cell_sig": -1,
		"ai_probe_done": false, "ai_push_timer": 0.0, "ai_fallback": false, "ai_started": false,
		"spotted_us": false, "spotted_ins": false,
		"ever_us": false, "ever_ins": false,
		"last_us": Vector2.ZERO, "last_ins": Vector2.ZERO,
		"lost_us": 99.0, "lost_ins": 99.0,
		"at_switched": false,
		"body_alert_until": -1.0, "body_alert_pos": Vector2.INF, "body_seen_bodies": [],
		"mortar_setup": 0.0, "mortar_cooldown": 0.0, "mortar_ammo_he": 0, "mortar_ammo_smoke": 0,
		"mortar_shots": 0, "mortar_ready": false, "mortar_last_target": Vector2.ZERO
	}

static func _spawn_soldier(wd: SimWorld, team: int, unit_id: int, entry: Dictionary, pos: Vector2, facing: float) -> CFSoldier:
	var s: CFSoldier = CFSoldier.new()
	s.id = wd.soldiers.size()
	s.team = team
	s.unit_id = unit_id
	s.faction = String(entry.get("faction", wd.us_faction if team == CF.Team.US else wd.ins_faction))
	s.actor = String(entry.get("actor", ""))
	if s.actor == "":
		s.actor = wd._actor_for_entry(s)
	s.name = String(entry["name"])
	s.rank = String(entry.get("rank", ""))
	s.role = String(entry["role"])
	s.weapon_id = String(entry["weapon"])
	s.is_leader = bool(entry.get("leader", false))
	s.is_medic = bool(entry.get("medic", false))
	s.medkits_left = int(entry.get("medkits", 3 if s.is_medic else 0))
	var fac: Dictionary = CFFactions.get_faction(s.faction)
	s.base_morale = float(fac["morale_base"])
	s.morale = s.base_morale
	s.pos = pos
	s.facing = facing
	s.death_pos = pos
	s.death_facing = facing
	s.last_seen_us = pos
	s.last_seen_ins = pos
	s.is_bomber = bool(entry.get("bomber", false))
	if CFWeapons.has_weapon(s.weapon_id):
		var w: Dictionary = CFWeapons.get_weapon(s.weapon_id)
		s.mag_size = int(w["mag"])
		s.reserve_max = int(w["reserve"])
		s.ammo_in_mag = s.mag_size
		s.ammo_reserve = s.reserve_max
		s.setup_needed = CFWeapons.setup_time(s.weapon_id)
		s.setup_ready = s.setup_needed <= 0.0
	else:
		# A man with no gun, such as a bomber with only his vest.
		s.mag_size = 0
		s.reserve_max = 0
		s.ammo_in_mag = 0
		s.ammo_reserve = 0
		s.setup_needed = 0.0
		s.setup_ready = true
	if bool(entry.get("elite", false)):
		s.base_morale += CFSpecialSquads.ELITE_MORALE_BONUS
		s.morale = s.base_morale
	s.grenades_left = int(entry.get("grenades", 0))
	s.molotovs_left = int(entry.get("molotovs", 0))
	s.smokes_left = int(entry.get("smokes", 1 if s.is_leader else 0))
	s.is_special_forces = bool(entry.get("special_forces", false))
	s.move_factor = float(entry.get("move_factor", 1.0))
	s.accuracy_factor = float(entry.get("accuracy_factor", 1.0))
	if entry.has("health"):
		s.max_health = float(entry["health"])
		s.health = s.max_health
	if s.is_bomber:
		s.bomber_armed = true
		s.grenades_left = 0
		s.molotovs_left = 0
		s.smokes_left = 0
	s.is_engineer = bool(entry.get("engineer", false)) or s.role.to_lower().contains("engineer")
	if s.is_engineer:
		s.engineer_av_mines_left = int(entry.get("av_mines", CFMines.AV_MINES_PER_ENGINEER))
		s.engineer_ieds_left = int(entry.get("ieds", CFMines.IEDS_PER_ENGINEER))
	wd.soldiers.append(s)
	return s

static func _snap_unit_to_order(w: SimWorld, unit_id: int) -> void:
	var unit: Dictionary = w.units[unit_id]
	if unit["kind"] != "infantry":
		return
	for mid in unit["member_ids"]:
		var s: CFSoldier = w.soldiers[mid]
		if not s.alive:
			continue
		if s.has_move_target:
			s.pos = s.move_target
		s.path = PackedVector2Array()
		s.path_index = 0
		s.moving = false
		s.has_move_target = false
		s.stuck_time = 0.0
		if s.assigned_spot == -1:
			s.facing = float(unit["order_facing"])
