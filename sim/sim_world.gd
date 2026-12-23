class_name SimWorld
extends RefCounted
## Deterministic fixed-tick simulation for the Counterfire Phase 0 slice.
## Everything that affects the battle lives here. The view only reads this state.

const SPOT_CHECK_EVERY: int = 4
const AI_EVERY: int = 15
const STATUS_EVERY: int = 15
const COVER_SPOT_REACH: float = 110.0
const BASE_SPOT_STAND: float = 550.0
const BASE_SPOT_CROUCH: float = 520.0
const BASE_SPOT_PRONE: float = 450.0
const TANK_SPOT_RANGE: float = 530.0
const SUPPRESS_DECAY: float = 7.5
const AUTO_PRONE_AT: float = 50.0
const MEDIC_SEARCH: float = 250.0
const AID_RANGE: float = 23.0
const AID_TIME: float = 3.2
const MEDIC_STUCK_LIMIT: float = 0.35
const MEDIC_WAIT_DANGER: float = 0.75
const MEDIC_WAIT_RESUME: float = 0.45
const MEDIC_WAIT_MAX: float = 1.0
const MEDIC_BLACKLIST_TIME: float = 4.0
const BLEED_TIME: float = 34.0
const PATCHED_HEALTH: float = 55.0
const SUPPLY_RADIUS: float = 46.0
const RESUPPLY_INTERVAL: float = 0.45
const RESUPPLY_MAG_FRACTION: float = 0.5

var seed_value: int = 20261216
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var tick: int = 0
var time: float = 0.0
var with_tank: bool = true
var us_faction: String = "us_army"
var ins_faction: String = "insurgents"
var us_ai_enabled: bool = false
var supply_points: Array = []
var aid_count: int = 0
var surrender_count: int = 0
var resupply_count: int = 0
var radio_count: int = 0
var wounded_count: int = 0

var building: CFBuilding
var buildings: Array = []
var destruction_test: bool = false
var covers: Array = []
var cover_spots: Array = []
var cover_serial: int = 0
var nav_inf: CFNavGrid
var nav_tank: CFNavGrid

var soldiers: Array = []
var civilians: Array = []
var civilian_dead: int = 0
var civilian_total: int = 0
var civilian_limit: int = 0
var civilian_failed: bool = false
## Civilians lost to each side's fire, counted full for both sides.
var civilian_dead_us: int = 0
var civilian_dead_ins: int = 0
## Recent gunshots and blasts the civilians run from: [{pos, time}], newest last.
var civilian_gunfire: Array = []
var vehicles: Array = []
var units: Array = []
var projectiles: Array = []
var effects: Array = []
var decals: Array = []
var events: Array = []

var stats: Array = []
var result: String = ""
var result_reason: String = ""
var result_time: float = 0.0
var first_contact_time: float = -1.0
var ai_enabled: bool = true
var building_hits: int = 0
var rubble_added: int = 0
var game_over_serial: int = 0

var _next_cover_id: int = 0
var _next_spot_id: int = 0
var _next_proj_id: int = 0
var _effect_counter: int = 0
var _ai_timer: float = 0.0
var _cover_skip_dt: float = 0.0
var _ai_queue: Array = []
var ai_jobs_total: int = 0
var ai_jobs_max_per_tick: int = 0
var _ai_jobs_this_tick: int = 0
var _building_smoke_timer: float = 0.0
var _fire_fx_timer: float = 0.0
var _los_epoch: int = 1
var _los_cache: Dictionary = {}
var _tank_code_tick: int = -1
var _tank_code_val: int = 0
var _move_cache_serial: int = -2
var _move_cache_count: int = -1
var _move_cover_grid: Dictionary = {}
var _cover_near_grid: Dictionary = {}
var _rubble_rects: Array[Rect2] = []
var _fire_epoch: int = 1
var _ins_probe_started: bool = false
var _ins_push_timer: float = 0.0
var _ins_fallback: bool = false
var _at_forward_started: bool = false

# Phase 3B support weapons state.
var support_enabled: bool = false
var difficulty: int = 1
var support_budgets: Array = [{}, {}]
var support_cooldowns: Array = [{}, {}]
var air_allowed: Array = [false, false]
var support_missions: Array = []
var incoming: Array = []
var smoke_clouds: Array = []
var drone_list: Array = []
var aircraft: Dictionary = {"active": false}
var ai_support_calls: Array = [{"arty": 0, "smoke": 0, "mortar": 0, "air": 0}, {"arty": 0, "smoke": 0, "mortar": 0, "air": 0}]
var ai_support_state: Array = [
	{"next_call": 0.0, "next_smoke": 0.0, "next_mortar": 0.0, "wasted": 0, "last_waste": -99.0, "stop_until": 0.0},
	{"next_call": 0.0, "next_smoke": 0.0, "next_mortar": 0.0, "wasted": 0, "last_waste": -99.0, "stop_until": 0.0}
]
var _support_ai_timer: float = 0.0
var _next_support_id: int = 1
var _next_cloud_id: int = 1
var _smoke_epoch: int = 1
var support_shells_fired: int = 0
var support_waste_count: int = 0

## The last cell an AI bomber picked, with why it took it (CFBomberAiPick).
var bomber_ai_pick: Dictionary = {}

# Phase 3C mines, IEDs and engineers state.
var mines: Array = []
var _next_mine_id: int = 1
var _engineer_ai_timer: float = 0.0
var ai_mine_state: Array = [{"next_place": 0.0}, {"next_place": 0.0}]
var ai_mines_placed: Array[int] = [0, 0]

# Phase 4 maps, modes, missions and objectives.
var map_id: String = CFMaps.TEST_ID
var map_name: String = "TEST MAP"
var map_subtitle: String = "MANSOUR STREET"
var world_w: float = CF.WORLD_W
var world_h: float = CF.WORLD_H
var mode: String = "firefight"
var player_side: int = CF.Team.US
var battle_size: int = CF.SIZE_SKIRMISH
## Phase 8: player's pre-match loadout choices. Empty means the normal setup.
var player_loadout: Array = []
## The AI side works from the same squad budget as the player. Its own picks
## come from the map's default setup when the budget pays for it, and never
## cost more than the budget. Empty means the normal setup.
var ai_loadout: Array = []
## Phase 8 attachments: the scope and gear picked per squad, one entry per
## loadout slot. Empty and off entries mean nothing fitted. They cost no budget
## points and change no combat number.
var player_attachments: Array = []
var ai_attachments: Array = []
var squad_budget: int = CFSquadBudget.DEFAULT_BUDGET
var mission_id: String = ""
var mission_name: String = ""
var mission_desc: String = ""
var mission_objective: String = "eliminate"
var defend_time: float = 120.0
var defend_remaining: float = 120.0
var mission_complete: bool = false
var objectives: Array = []
var defender_heat: Array[float] = []
var defender_reinforcements: int = 0
var defender_last_reinforced: int = -1
var defender_reinforce_cd: float = 0.0
var defender_deploy_count: int = 0
var _defender_ai_timer: float = 0.0

func _init(p_seed: int = 20261216, p_with_tank: bool = true, p_us_faction: String = "us_army", p_ins_faction: String = "insurgents", p_destruction_test: bool = false, p_support: bool = false, p_difficulty: int = 1, p_map_id: String = "test", p_mode: String = "firefight", p_player_side: int = 0, p_mission_id: String = "", p_battle_size: int = CF.SIZE_SKIRMISH, p_loadout: Array = [], p_attachments: Array = []) -> void:
	seed_value = p_seed
	rng.seed = p_seed
	battle_size = CF.normalize_battle_size(p_battle_size)
	destruction_test = p_destruction_test
	support_enabled = p_support
	difficulty = clampi(p_difficulty, 0, 2)
	with_tank = p_with_tank or p_destruction_test
	us_faction = p_us_faction if CFFactions.has_faction(p_us_faction) else "us_army"
	ins_faction = p_ins_faction if CFFactions.has_faction(p_ins_faction) else "insurgents"
	map_id = p_map_id if CFMaps.has_map(p_map_id) else CFMaps.TEST_ID
	if battle_size >= CF.SIZE_GRAND and not bool(CFMaps.get_map(map_id).get("big", false)):
		map_id = CFMaps.DISTRICT_ID
	mode = p_mode if p_mode in ["firefight", "attack", "defense"] else "firefight"
	player_side = clampi(p_player_side, 0, 1)
	player_loadout.clear()
	for lv in p_loadout:
		player_loadout.append(String(lv))
	mission_id = p_mission_id if CFMissions.has_mission(p_mission_id) else ""
	# Both sides work from the same point budget, worked out from the map.
	squad_budget = CFSquadBudget.budget_for_map(map_id)
	ai_loadout = _ai_budget_choices()
	# The picks ride along with the force. A slot with no attachments reads off.
	player_attachments = CFSquadAttachments.validate_all(CFLoadouts.slots(player_side, mode, battle_size), player_loadout, p_attachments)
	ai_attachments = CFSquadAttachments.validate_all(CFLoadouts.slots(ai_side(), mode, battle_size), ai_loadout, [])
	var md: Dictionary = CFMaps.get_map(map_id)
	map_name = String(md["name"])
	map_subtitle = String(md["subtitle"])
	world_w = float(md["width"])
	world_h = float(md["height"])
	if mission_id != "":
		var mm: Dictionary = CFMissions.get_mission(mission_id)
		mission_name = String(mm["name"])
		mission_desc = String(mm["desc"])
		mission_objective = String(mm["objective"])
		defend_time = float(mm.get("defend_time", 120.0))
		if defend_time <= 0.0:
			defend_time = 120.0
	else:
		mission_name = ""
		mission_desc = ""
		mission_objective = "eliminate"
		defend_time = 120.0
	defend_remaining = defend_time
	stats = [
		{"shots": 0, "hits": 0, "kills": 0, "casualties": 0, "tank_lost": 0, "wounded": 0, "surrendered": 0, "aid": 0, "resupply": 0, "mines_placed": 0, "mines_triggered": 0, "mines_cleared": 0, "mine_hits": 0},
		{"shots": 0, "hits": 0, "kills": 0, "casualties": 0, "tank_lost": 0, "wounded": 0, "surrendered": 0, "aid": 0, "resupply": 0, "mines_placed": 0, "mines_triggered": 0, "mines_cleared": 0, "mine_hits": 0}
	]
	_setup()

# ---------------------------------------------------------------------------
# Scenario construction
# ---------------------------------------------------------------------------

func _add_building(b_rect: Rect2, house_id: String, name: String, short: String) -> CFBuilding:
	var b: CFBuilding = CFBuilding.new(b_rect, house_id, name, short)
	buildings.append(b)
	return b

## The side the AI commands in this battle: the other side from the player.
func ai_side() -> int:
	return CF.Team.INS if player_side == CF.Team.US else CF.Team.US

## The AI side works from the same budget as the player. It takes the map's
## default setup when the budget pays for it, and a cheaper force when it does
## not, so its spend never goes over the budget.
func _ai_budget_choices() -> Array:
	var side: int = CF.Team.INS if player_side == CF.Team.US else CF.Team.US
	return CFSquadBudget.ai_choices(CFLoadouts.slots(side, mode, battle_size), squad_budget, CFLoadouts.default_choices(side, mode, battle_size))

func _setup() -> void:
	if map_id == CFMaps.TEST_ID:
		_setup_test_map()
	else:
		_setup_large_map()
	_setup_objectives()
	_setup_civilians()
	if mode == "defense":
		_ai_defender_deploy()

func _setup_test_map() -> void:
	buildings.clear()
	building = _add_building(CFFirstContact.BUILDING_RECT, "house_01", "AL-SALAM BAKERY", "BAKERY")
	# Extra destructible houses use the other roof-state sheets from the art library.
	_add_building(Rect2(250.0, 36.0, 178.0, 106.0), "corner_shop", "CORNER SHOP", "SHOP")
	_add_building(Rect2(966.0, 54.0, 192.0, 112.0), "apartment_block", "APARTMENT 2B", "APARTMENT")
	_add_building(Rect2(966.0, 224.0, 192.0, 122.0), "clinic", "AL-NOOR CLINIC", "CLINIC")
	for entry in CFFirstContact.cover_layout():
		var c: Dictionary = entry.duplicate()
		c["id"] = _next_cover_id
		_next_cover_id += 1
		c["crushed"] = false
		c["dynamic"] = false
		covers.append(c)
	_generate_cover_spots()
	_rebuild_nav()

	# Units are indexed by their id: 0 Alpha, 1 Warhorse, 2 Red Cell, 3 (reserved).
	# Support battles add 4 (US mortar team) and 5 (INS mortar team).
	# Grand battles add 4 more squads: 6/7/8 (US) and 9/10/11 (INS).
	_make_units()
	if battle_size >= CF.SIZE_GRAND:
		_setup_grand_forces(CFMaps.get_map(map_id))
	elif battle_size == CF.SIZE_DUEL:
		_setup_duel_forces(CFMaps.get_map(map_id))
	else:
		# 6-man US squad.
		var us_roster: Array = CFFirstContact.US_ROSTER if us_faction == CFFirstContact.US_FACTION else CFFactions.roster(us_faction, 6)
		us_roster = us_roster.duplicate(true)
		if player_side == CF.Team.US and player_loadout.size() > 0:
			CFLoadouts.apply_squad_option(us_roster, player_loadout[0], CF.Team.US, 0)
		if ai_side() == CF.Team.US and ai_loadout.size() > 0:
			CFLoadouts.apply_squad_option(us_roster, ai_loadout[0], CF.Team.US, 0)
		for i in range(us_roster.size()):
			var entry: Dictionary = us_roster[i]
			var up: Vector2 = Vector2(190.0 + float(i % 3) * 24.0, 586.0 + float(i / 3) * 22.0)
			var s: CFSoldier = _spawn_soldier(CF.Team.US, CF.UNIT_ALPHA, entry, up, 0.0)
			units[CF.UNIT_ALPHA]["member_ids"].append(s.id)

		# 6-man insurgent (or militia) squad.
		var ins_roster: Array = CFFirstContact.INS_ROSTER if ins_faction == CFFirstContact.INS_FACTION else CFFactions.roster(ins_faction, 6)
		ins_roster = ins_roster.duplicate(true)
		if player_side == CF.Team.INS and player_loadout.size() > 0:
			CFLoadouts.apply_squad_option(ins_roster, player_loadout[0], CF.Team.INS, 0)
		if ai_side() == CF.Team.INS and ai_loadout.size() > 0:
			CFLoadouts.apply_squad_option(ins_roster, ai_loadout[0], CF.Team.INS, 0)
		for i in range(ins_roster.size()):
			var entry2: Dictionary = ins_roster[i]
			var rp: Vector2 = Vector2(806.0 + float(i % 3) * 24.0, 360.0 + float(i / 3) * 22.0)
			var s2: CFSoldier = _spawn_soldier(CF.Team.INS, CF.UNIT_RED_CELL, entry2, rp, PI)
			units[CF.UNIT_RED_CELL]["member_ids"].append(s2.id)

		# Optional US main battle tank (combined-arms variant).
		if with_tank:
			var v: CFVehicle = spawn_vehicle("mbt", CF.Team.US, CF.UNIT_WARHORSE, Vector2(152.0, 372.0), 0.0, "Warhorse")
			units[CF.UNIT_WARHORSE]["vehicle_id"] = v.id
			units[CF.UNIT_WARHORSE]["order_pos"] = v.pos
			units[CF.UNIT_WARHORSE]["order_facing"] = 0.0

		# Team ammo supply points.
		supply_points = [
			{"team": CF.Team.US, "pos": CFFirstContact.US_SUPPLY, "pool": CFFirstContact.US_SUPPLY_POOL, "max_pool": CFFirstContact.US_SUPPLY_POOL},
			{"team": CF.Team.INS, "pos": CFFirstContact.INS_SUPPLY, "pool": CFFirstContact.INS_SUPPLY_POOL, "max_pool": CFFirstContact.INS_SUPPLY_POOL}
		]

		# Initial battle positions. Men start in cover where possible.
		issue_move_order(CF.UNIT_ALPHA, Vector2(206.0, 592.0), 0.0, 0.92)
		_snap_unit_to_order(CF.UNIT_ALPHA)
		issue_move_order(CF.UNIT_RED_CELL, Vector2(838.0, 390.0), PI, 1.25)
		_snap_unit_to_order(CF.UNIT_RED_CELL)
		units[CF.UNIT_ALPHA]["holding"] = true
		units[CF.UNIT_RED_CELL]["holding"] = true

	_setup_support_state()
	_setup_mines_state()
	if support_enabled:
		_setup_support_forces()

	_refresh_all_cover_and_stance(0.0)
	_refresh_spotting()
	_refresh_unit_spot_state(0.0)

## Build a Phase 4 larger map from CFMaps. The Test map keeps its own exact setup above.
func _setup_large_map() -> void:
	var _td0: int = Time.get_ticks_usec()
	var md: Dictionary = CFMaps.get_map(map_id)
	buildings.clear()
	var blds: Array = md.get("buildings", [])
	for i in range(blds.size()):
		var be: Dictionary = blds[i]
		var b: CFBuilding = _add_building(be["rect"], String(be["house_id"]), String(be["name"]), String(be["short"]))
		if i == 0:
			building = b
	if building == null and buildings.size() > 0:
		building = buildings[0]
	var _td1: int = Time.get_ticks_usec()
	for entry in (md.get("covers", []) as Array):
		var c: Dictionary = (entry as Dictionary).duplicate()
		c["id"] = _next_cover_id
		_next_cover_id += 1
		c["crushed"] = false
		c["dynamic"] = false
		covers.append(c)
	var _td2: int = Time.get_ticks_usec()
	_generate_cover_spots()
	var _td3: int = Time.get_ticks_usec()
	_rebuild_nav()
	var _td4: int = Time.get_ticks_usec()
	_make_units()
	if battle_size >= CF.SIZE_GRAND:
		_setup_grand_forces(md)
	elif battle_size == CF.SIZE_DUEL:
		_setup_duel_forces(md)
	else:
		var us_pts: Array = md.get("us_spawn_points", [])
		var ins_pts: Array = md.get("ins_spawn_points", [])
		var us_roster: Array = CFFirstContact.US_ROSTER if us_faction == CFFirstContact.US_FACTION else CFFactions.roster(us_faction, 6)
		us_roster = us_roster.duplicate(true)
		if player_side == CF.Team.US and player_loadout.size() > 0:
			CFLoadouts.apply_squad_option(us_roster, player_loadout[0], CF.Team.US, 0)
		if ai_side() == CF.Team.US and ai_loadout.size() > 0:
			CFLoadouts.apply_squad_option(us_roster, ai_loadout[0], CF.Team.US, 0)
		for i in range(us_roster.size()):
			var up: Vector2 = us_pts[i % us_pts.size()] if us_pts.size() > 0 else md["us_spawn"]
			var s: CFSoldier = _spawn_soldier(CF.Team.US, CF.UNIT_ALPHA, us_roster[i], up, 0.0)
			units[CF.UNIT_ALPHA]["member_ids"].append(s.id)
		var ins_roster: Array = CFFirstContact.INS_ROSTER if ins_faction == CFFirstContact.INS_FACTION else CFFactions.roster(ins_faction, 6)
		ins_roster = ins_roster.duplicate(true)
		if player_side == CF.Team.INS and player_loadout.size() > 0:
			CFLoadouts.apply_squad_option(ins_roster, player_loadout[0], CF.Team.INS, 0)
		if ai_side() == CF.Team.INS and ai_loadout.size() > 0:
			CFLoadouts.apply_squad_option(ins_roster, ai_loadout[0], CF.Team.INS, 0)
		for i in range(ins_roster.size()):
			var rp: Vector2 = ins_pts[i % ins_pts.size()] if ins_pts.size() > 0 else md["ins_spawn"]
			var s2: CFSoldier = _spawn_soldier(CF.Team.INS, CF.UNIT_RED_CELL, ins_roster[i], rp, PI)
			units[CF.UNIT_RED_CELL]["member_ids"].append(s2.id)
		if with_tank:
			var v: CFVehicle = spawn_vehicle("mbt", CF.Team.US, CF.UNIT_WARHORSE, md["us_spawn"], 0.0, "Warhorse")
			units[CF.UNIT_WARHORSE]["vehicle_id"] = v.id
			units[CF.UNIT_WARHORSE]["order_pos"] = v.pos
			units[CF.UNIT_WARHORSE]["order_facing"] = 0.0
		supply_points = [
			{"team": CF.Team.US, "pos": md["us_supply"], "pool": int(md["us_supply_pool"]), "max_pool": int(md["us_supply_pool"])},
			{"team": CF.Team.INS, "pos": md["ins_supply"], "pool": int(md["ins_supply_pool"]), "max_pool": int(md["ins_supply_pool"])}
		]
		issue_move_order(CF.UNIT_ALPHA, md["us_spawn"], 0.0, 0.92)
		_snap_unit_to_order(CF.UNIT_ALPHA)
		issue_move_order(CF.UNIT_RED_CELL, md["ins_spawn"], PI, 1.25)
		_snap_unit_to_order(CF.UNIT_RED_CELL)
		units[CF.UNIT_ALPHA]["holding"] = true
		units[CF.UNIT_RED_CELL]["holding"] = true
	_setup_support_state()
	_setup_mines_state()
	if support_enabled:
		_setup_support_forces()
	_refresh_all_cover_and_stance(0.0)
	_refresh_spotting()
	_refresh_unit_spot_state(0.0)

func _make_units() -> void:
	units.clear()
	var n: int = 12 if battle_size >= CF.SIZE_GRAND else (6 if support_enabled else 4)
	for i in range(n):
		units.append(_new_unit(i))

func _spawn_block_point(anchor: Vector2, j: int) -> Vector2:
	var offs: Array[Vector2] = [
		Vector2(-24, -14), Vector2(-8, -14), Vector2(8, -14), Vector2(24, -14),
		Vector2(-24, 14), Vector2(-8, 14), Vector2(8, 14), Vector2(24, 14)
	]
	return clamp_world(anchor + offs[j % offs.size()], 32.0)

func _grand_anchor(md: Dictionary, team: int, si: int) -> Vector2:
	var key_a: String = "us_spawn_anchors" if team == CF.Team.US else "ins_spawn_anchors"
	var anchors: Array = md.get(key_a, [])
	if si < anchors.size():
		return anchors[si] as Vector2
	var h: float = float(md["height"])
	var x: float = 110.0 if team == CF.Team.US else float(md["width"]) - 110.0
	var base_y: float = float((md["us_spawn"] as Vector2).y) if team == CF.Team.US else float((md["ins_spawn"] as Vector2).y)
	return Vector2(x, clampf(base_y + (float(si) - 1.5) * minf(260.0, h * 0.22), 90.0, h - 90.0))

func _setup_supply_points_from_map(md: Dictionary) -> void:
	supply_points = [
		{"team": CF.Team.US, "pos": md["us_supply"], "pool": int(md["us_supply_pool"]), "max_pool": int(md["us_supply_pool"])},
		{"team": CF.Team.INS, "pos": md["ins_supply"], "pool": int(md["ins_supply_pool"]), "max_pool": int(md["ins_supply_pool"])}
	]

func _spawn_main_tank_at(pos: Vector2) -> void:
	if not with_tank:
		return
	var v: CFVehicle = spawn_vehicle("mbt", CF.Team.US, CF.UNIT_WARHORSE, pos, 0.0, "Warhorse")
	units[CF.UNIT_WARHORSE]["vehicle_id"] = v.id
	units[CF.UNIT_WARHORSE]["order_pos"] = v.pos
	units[CF.UNIT_WARHORSE]["order_facing"] = 0.0

## 1 vs 1 duel: one leader per side, using the map spawn anchor.
func _setup_duel_forces(md: Dictionary) -> void:
	var us_roster: Array = _squad_roster(us_faction, 0, 1, false)
	if player_side == CF.Team.US and player_loadout.size() > 0:
		CFLoadouts.apply_duel_option(us_roster, player_loadout[0], CF.Team.US)
	if ai_side() == CF.Team.US and ai_loadout.size() > 0:
		CFLoadouts.apply_duel_option(us_roster, ai_loadout[0], CF.Team.US)
	var us_pos: Vector2 = md["us_spawn"]
	var s: CFSoldier = _spawn_soldier(CF.Team.US, CF.UNIT_ALPHA, us_roster[0], us_pos, 0.0)
	units[CF.UNIT_ALPHA]["member_ids"].append(s.id)
	var ins_roster: Array = _squad_roster(ins_faction, 0, 1, false)
	if player_side == CF.Team.INS and player_loadout.size() > 0:
		CFLoadouts.apply_duel_option(ins_roster, player_loadout[0], CF.Team.INS)
	if ai_side() == CF.Team.INS and ai_loadout.size() > 0:
		CFLoadouts.apply_duel_option(ins_roster, ai_loadout[0], CF.Team.INS)
	var ins_pos: Vector2 = md["ins_spawn"]
	var s2: CFSoldier = _spawn_soldier(CF.Team.INS, CF.UNIT_RED_CELL, ins_roster[0], ins_pos, PI)
	units[CF.UNIT_RED_CELL]["member_ids"].append(s2.id)
	_spawn_main_tank_at(us_pos)
	_setup_supply_points_from_map(md)
	issue_move_order(CF.UNIT_ALPHA, us_pos, 0.0, 1.0)
	_snap_unit_to_order(CF.UNIT_ALPHA)
	issue_move_order(CF.UNIT_RED_CELL, ins_pos, PI, 1.0)
	_snap_unit_to_order(CF.UNIT_RED_CELL)
	units[CF.UNIT_ALPHA]["holding"] = true
	units[CF.UNIT_RED_CELL]["holding"] = true

func _roster_role_template(base: Array, flag: String) -> Dictionary:
	for b in base:
		var bd: Dictionary = b
		if bool(bd.get(flag, false)):
			return bd
	return base[base.size() - 1] as Dictionary

## Build an 8-man squad roster for grand battles. Every squad has a leader, a
## machine gunner, a medic, an engineer, a specialist and riflemen. In combined
## arms the fourth squad carries the ATGM and recoilless teams instead of two
## riflemen, so each side stays at exactly 32 soldiers.
func _squad_roster(faction_id: String, squad_index: int, count: int, combined_extra: bool = false) -> Array:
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
	var medic_t: Dictionary = _roster_role_template(base, "medic")
	var eng_t: Dictionary = _roster_role_template(base, "engineer")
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
			if fac_team == CF.Team.US:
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

func _setup_grand_forces(md: Dictionary) -> void:
	var us_pts: Array = md.get("us_spawn_points", [])
	var ins_pts: Array = md.get("ins_spawn_points", [])
	var us_ids: Array[int] = [CF.UNIT_ALPHA, 6, 7, 8]
	var ins_ids: Array[int] = [CF.UNIT_RED_CELL, 9, 10, 11]
	for si in range(4):
		var uid: int = us_ids[si]
		var anchor: Vector2 = _grand_anchor(md, CF.Team.US, si)
		var roster: Array = _squad_roster(us_faction, si, 8, with_tank)
		if player_side == CF.Team.US and si < player_loadout.size():
			CFLoadouts.apply_squad_option(roster, player_loadout[si], CF.Team.US, si)
		if ai_side() == CF.Team.US and si < ai_loadout.size():
			CFLoadouts.apply_squad_option(roster, ai_loadout[si], CF.Team.US, si)
		for j in range(roster.size()):
			var sp: Vector2 = us_pts[si * 8 + j] if us_pts.size() >= si * 8 + j + 1 else _spawn_block_point(anchor, j)
			var s: CFSoldier = _spawn_soldier(CF.Team.US, uid, roster[j], sp, 0.0)
			units[uid]["member_ids"].append(s.id)
		var uid2: int = ins_ids[si]
		var anchor2: Vector2 = _grand_anchor(md, CF.Team.INS, si)
		var roster2: Array = _squad_roster(ins_faction, si, 8, with_tank)
		if player_side == CF.Team.INS and si < player_loadout.size():
			CFLoadouts.apply_squad_option(roster2, player_loadout[si], CF.Team.INS, si)
		if ai_side() == CF.Team.INS and si < ai_loadout.size():
			CFLoadouts.apply_squad_option(roster2, ai_loadout[si], CF.Team.INS, si)
		for j in range(roster2.size()):
			var sp2: Vector2 = ins_pts[si * 8 + j] if ins_pts.size() >= si * 8 + j + 1 else _spawn_block_point(anchor2, j)
			var s2: CFSoldier = _spawn_soldier(CF.Team.INS, uid2, roster2[j], sp2, PI)
			units[uid2]["member_ids"].append(s2.id)
	_spawn_main_tank_at(md["us_spawn"])
	_setup_supply_points_from_map(md)
	for si in range(4):
		var uid3: int = us_ids[si]
		issue_move_order(uid3, _grand_anchor(md, CF.Team.US, si), 0.0, 0.88)
		_snap_unit_to_order(uid3)
		units[uid3]["holding"] = true
		var uid4: int = ins_ids[si]
		issue_move_order(uid4, _grand_anchor(md, CF.Team.INS, si), PI, 0.88)
		_snap_unit_to_order(uid4)
		units[uid4]["holding"] = true

func _setup_objectives() -> void:
	objectives.clear()
	defender_heat.clear()
	var md: Dictionary = CFMaps.get_map(map_id)
	var raw: Array = md.get("objectives", [])
	for i in range(raw.size()):
		var o: Dictionary = raw[i]
		var owner_team: int = -1
		if mode == "defense":
			owner_team = ai_team()
		elif mode == "attack":
			owner_team = player_side
		objectives.append({
			"id": i, "name": String(o["name"]), "pos": o["pos"], "radius": float(o["radius"]),
			"owner_team": owner_team, "control": 0.0, "contested": false, "capture_time": 5.0
		})
		defender_heat.append(0.0)

## Infantry squads of a team that have members in this battle, in unit id order.
func team_squad_ids(team: int) -> Array[int]:
	var out: Array[int] = []
	for uid in range(units.size()):
		var u: Dictionary = units[uid]
		if int(u["team"]) != team or String(u["kind"]) != "infantry":
			continue
		if (u["member_ids"] as Array).is_empty():
			continue
		out.append(uid)
	return out

func player_squad_ids() -> Array[int]:
	return team_squad_ids(player_side)

func player_unit_id() -> int:
	return CF.UNIT_ALPHA if player_side == CF.Team.US else CF.UNIT_RED_CELL

func enemy_unit_id() -> int:
	return CF.UNIT_RED_CELL if player_side == CF.Team.US else CF.UNIT_ALPHA

func ai_team() -> int:
	return 1 - player_side

func player_result() -> String:
	return "us" if player_side == CF.Team.US else "ins"

func ai_result() -> String:
	return "ins" if player_side == CF.Team.US else "us"

func player_won() -> bool:
	return result == player_result()

func ai_controls_team(team: int) -> bool:
	if team == player_side:
		return team == CF.Team.US and us_ai_enabled
	return true

func clamp_world(p: Vector2, margin: float = 20.0) -> Vector2:
	return Vector2(clampf(p.x, margin, world_w - margin), clampf(p.y, margin, world_h - margin))

## Spawn any Phase 3A vehicle. Extra vehicles share a unit id only for hold-fire
## and order flags; the player's tank stays CF.UNIT_WARHORSE.
func spawn_vehicle(kind: String, team: int, unit_id: int, pos: Vector2, facing: float = 0.0, vehicle_name: String = "") -> CFVehicle:
	var v: CFVehicle = CFVehicle.new()
	v.id = vehicles.size()
	v.team = team
	if unit_id < 0 or unit_id >= units.size():
		unit_id = CF.UNIT_WARHORSE if team == CF.Team.US else CF.UNIT_RED_CELL
	v.unit_id = unit_id
	v.pos = pos
	v.hull_facing = facing
	v.final_facing = facing
	v.apply_kind(kind)
	if vehicle_name != "":
		v.name = vehicle_name
	v.last_seen_us = pos
	v.last_seen_ins = pos
	vehicles.append(v)
	if team == CF.Team.US and unit_id == CF.UNIT_WARHORSE and int(units[CF.UNIT_WARHORSE].get("vehicle_id", -1)) == -1:
		units[CF.UNIT_WARHORSE]["vehicle_id"] = v.id
		units[CF.UNIT_WARHORSE]["order_pos"] = pos
		units[CF.UNIT_WARHORSE]["order_facing"] = facing
	_tank_code_tick = -1
	return v

func vehicle_by_id(vid: int) -> CFVehicle:
	if vid < 0 or vid >= vehicles.size():
		return null
	return vehicles[vid]

## The player's US vehicle fleet, in spawn order. The fleet is read from the
## vehicle list itself, so there is no second copy of it to fall out of date.
## The active vehicle is units[CF.UNIT_WARHORSE]["vehicle_id"].
func warhorse_vehicle_ids() -> Array:
	var out: Array = []
	for v in vehicles:
		if v != null and v.team == CF.Team.US and v.unit_id == CF.UNIT_WARHORSE:
			out.append(v.id)
	return out

## Spawn the map's vehicle fleet after the main tank exists. Old battles use
## 3 vehicles per side (6 total). Grand battles default to 4 per side (8 total);
## pass per_side = 3 to measure the old 6-vehicle cap on a big battle.
func spawn_map_vehicles(per_side: int = 0) -> void:
	if vehicles.is_empty() or map_id == CFMaps.TEST_ID:
		return
	var cap: int = per_side if per_side > 0 else (4 if battle_size >= CF.SIZE_GRAND else 3)
	var us_cap: int = cap
	if per_side <= 0 and player_side == CF.Team.US and battle_size >= CF.SIZE_GRAND and player_loadout.size() > 4:
		us_cap = CFLoadouts.vehicle_cap_for(player_loadout[4], cap)
	var md: Dictionary = CFMaps.get_map(map_id)
	var us_vs: Array = md.get("us_vehicle_spawns", [])
	for i in range(1, mini(us_cap, us_vs.size())):
		var ue: Dictionary = us_vs[i]
		spawn_vehicle(String(ue["kind"]), CF.Team.US, CF.UNIT_WARHORSE, ue["pos"], float(ue["facing"]), String(ue.get("name", "")))
	if us_cap >= 4 and md.has("us_extra_vehicle"):
		var xe: Dictionary = md["us_extra_vehicle"]
		spawn_vehicle(String(xe["kind"]), CF.Team.US, CF.UNIT_WARHORSE, xe["pos"], float(xe["facing"]), String(xe.get("name", "")))
	var ins_vs: Array = md.get("ins_vehicle_spawns", [])
	for i in range(mini(cap, ins_vs.size())):
		var ie: Dictionary = ins_vs[i]
		spawn_vehicle(String(ie["kind"]), CF.Team.INS, CF.UNIT_RED_CELL, ie["pos"], float(ie["facing"]), String(ie.get("name", "")))
	if cap >= 4 and md.has("ins_extra_vehicle"):
		var ixe: Dictionary = md["ins_extra_vehicle"]
		spawn_vehicle(String(ixe["kind"]), CF.Team.INS, CF.UNIT_RED_CELL, ixe["pos"], float(ixe["facing"]), String(ixe.get("name", "")))

func _new_unit(id: int) -> Dictionary:
	var us_fac: Dictionary = CFFactions.get_faction(us_faction)
	var ins_fac: Dictionary = CFFactions.get_faction(ins_faction)
	match id:
		CF.UNIT_ALPHA:
			var u: Dictionary = _unit_dict(id, CF.Team.US, "infantry", "Alpha Squad", "ALPHA", String(us_fac["short"]) + "  ·  RIFLE SQUAD")
			u["faction"] = us_faction
			return u
		CF.UNIT_WARHORSE:
			return _unit_dict(id, CF.Team.US, "tank", "Warhorse", "WARHORSE", "Main Battle Tank")
		CF.UNIT_RED_CELL:
			var title: String = "Red Cell" if ins_faction == "insurgents" else String(ins_fac["name"])
			var short: String = "RED CELL" if ins_faction == "insurgents" else String(ins_fac["short"])
			var u2: Dictionary = _unit_dict(id, CF.Team.INS, "infantry", title, short, String(ins_fac["short"]) + "  ·  SQUAD")
			u2["faction"] = ins_faction
			return u2
		CF.UNIT_HORNET:
			return _unit_dict(id, CF.Team.INS, "infantry", "Hornet Team", "HORNET", "Assault Squad")
		CF.UNIT_MORTAR:
			var um: Dictionary = _unit_dict(id, CF.Team.US, "mortar", "Mortar Team", "MORTAR", "81mm  ·  3-MAN CREW")
			um["faction"] = us_faction
			return um
		CF.UNIT_MORTAR_INS:
			var ui: Dictionary = _unit_dict(id, CF.Team.INS, "mortar", "Enemy Mortar Team", "MORTAR", String(ins_fac["short"]) + "  ·  82mm")
			ui["faction"] = ins_faction
			return ui
		6:
			return _grand_squad_unit(id, CF.Team.US, "Bravo Squad", "BRAVO", us_fac)
		7:
			return _grand_squad_unit(id, CF.Team.US, "Charlie Squad", "CHARLIE", us_fac)
		8:
			return _grand_squad_unit(id, CF.Team.US, "Delta Squad", "DELTA", us_fac)
		9:
			var t9: String = "Red Cell 2" if ins_faction == "insurgents" else String(ins_fac["name"]) + " 2"
			return _grand_squad_unit(id, CF.Team.INS, t9, "CELL 2", ins_fac)
		10:
			var t10: String = "Red Cell 3" if ins_faction == "insurgents" else String(ins_fac["name"]) + " 3"
			return _grand_squad_unit(id, CF.Team.INS, t10, "CELL 3", ins_fac)
		11:
			var t11: String = "Red Cell 4" if ins_faction == "insurgents" else String(ins_fac["name"]) + " 4"
			return _grand_squad_unit(id, CF.Team.INS, t11, "CELL 4", ins_fac)
	return {}

func _grand_squad_unit(id: int, team: int, title: String, short: String, fac: Dictionary) -> Dictionary:
	var u: Dictionary = _unit_dict(id, team, "infantry", title, short, String(fac["short"]) + "  ·  RIFLE SQUAD")
	u["faction"] = us_faction if team == CF.Team.US else ins_faction
	return u

func _unit_dict(id: int, team: int, kind: String, name: String, short: String, subtitle: String) -> Dictionary:
	return {
		"id": id, "team": team, "kind": kind, "name": name, "short": short, "subtitle": subtitle,
		"faction": us_faction if team == CF.Team.US else ins_faction,
		"member_ids": [], "vehicle_id": -1,
		"order_pos": Vector2.ZERO, "order_facing": 0.0, "order_frontage": 1.0, "has_order": false,
		"hold_fire": false, "force_prone": false, "holding": false, "suppress_target": Vector2.INF,
		"suppress_timer": 0.0, "surrendered": false, "resupplying": false, "rally_cd": 0.0,
		"ai_think": 0.0, "ai_mg_cd": 0.0, "ai_last_seen": Vector2.INF, "ai_last_seen_time": -99.0, "ai_order_time": -99.0,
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

func _spawn_soldier(team: int, unit_id: int, entry: Dictionary, pos: Vector2, facing: float) -> CFSoldier:
	var s: CFSoldier = CFSoldier.new()
	s.id = soldiers.size()
	s.team = team
	s.unit_id = unit_id
	s.faction = String(entry.get("faction", us_faction if team == CF.Team.US else ins_faction))
	s.actor = String(entry.get("actor", ""))
	if s.actor == "":
		s.actor = _actor_for_entry(s)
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
	soldiers.append(s)
	return s

func _snap_unit_to_order(unit_id: int) -> void:
	var unit: Dictionary = units[unit_id]
	if unit["kind"] != "infantry":
		return
	for mid in unit["member_ids"]:
		var s: CFSoldier = soldiers[mid]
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

# ---------------------------------------------------------------------------
# Cover spots
# ---------------------------------------------------------------------------

func _generate_cover_spots() -> void:
	cover_spots.clear()
	_next_spot_id = 0
	if map_id == CFMaps.GRAND_ID:
		_build_occ_grid()
		_build_spot_valid_grid()
		_ensure_block_index()
		_ensure_move_cache()
	for c in covers:
		_add_spots_for_rect(int(c["id"]), c["rect"], 15.0, 32.0, false)
	# Cover spots around the outer walls of every building, skipping doorways.
	for bi in range(buildings.size()):
		var b: CFBuilding = buildings[bi]
		var r: Rect2 = b.rect
		var off: float = 16.0
		var x0: float = r.position.x + 30.0
		var x1: float = r.end.x - 30.0
		var nx: int = maxi(1, int(round((x1 - x0) / 42.0)))
		for i in range(nx + 1):
			var x: float = lerpf(x0, x1, float(i) / float(maxi(1, nx)))
			if not _near_outer_door(b, Vector2(x, r.position.y - off)):
				_try_add_spot(-1, Vector2(x, r.position.y - off), Vector2(0, -1))
			if not _near_outer_door(b, Vector2(x, r.end.y + off)):
				_try_add_spot(-1, Vector2(x, r.end.y + off), Vector2(0, 1))
		var y0: float = r.position.y + 30.0
		var y1: float = r.end.y - 30.0
		var ny: int = maxi(1, int(round((y1 - y0) / 42.0)))
		for i in range(ny + 1):
			var y: float = lerpf(y0, y1, float(i) / float(maxi(1, ny)))
			if not _near_outer_door(b, Vector2(r.position.x - off, y)):
				_try_add_spot(-1, Vector2(r.position.x - off, y), Vector2(-1, 0))
			if not _near_outer_door(b, Vector2(r.end.x + off, y)):
				_try_add_spot(-1, Vector2(r.end.x + off, y), Vector2(1, 0))
		_generate_interior_spots(b, bi)
	_rebuild_spot_grid()

## Spatial hash of cover spots so per-tick cover checks stay fast on big maps.
const SPOT_GRID_CELL: float = 64.0
var _spot_grid: Dictionary = {}

func _spot_cell(pos: Vector2) -> Vector2i:
	return Vector2i(int(floor(pos.x / SPOT_GRID_CELL)), int(floor(pos.y / SPOT_GRID_CELL)))

func _rebuild_spot_grid() -> void:
	_spot_grid.clear()
	for i in range(cover_spots.size()):
		var sp: Dictionary = cover_spots[i]
		var c: Vector2i = _spot_cell(sp["pos"])
		if not _spot_grid.has(c):
			_spot_grid[c] = []
		(_spot_grid[c] as Array).append(i)

func _near_outer_door(b: CFBuilding, pos: Vector2) -> bool:
	for d in b.doors:
		if bool(d["outer"]) and (d["pos"] as Vector2).distance_to(pos) <= 30.0:
			return true
	return false

func _generate_interior_spots(b: CFBuilding, bi: int) -> void:
	# Window firing positions on both floors: intact windows give good cover,
	# broken windows leave less cover but a clean firing arc.
	for w in b.windows:
		var side: int = int(w["wall_side"])
		var inward: Vector2 = Vector2.ZERO
		match side:
			CFBuilding.WALL_N: inward = Vector2(0, 1)
			CFBuilding.WALL_E: inward = Vector2(-1, 0)
			CFBuilding.WALL_S: inward = Vector2(0, -1)
			CFBuilding.WALL_W: inward = Vector2(1, 0)
		var pos: Vector2 = (w["pos"] as Vector2) + inward * 14.0
		if _interior_spot_clear(b, pos, 0, w["rect"]):
			for fl in range(2):
				_append_interior_spot(-1, pos, inward, bi, int(w["room_a"]), fl, "window", int(w["id"]))
	# Furniture cover spots inside each ground room.
	for o in b.objects:
		if not bool(o["solid"]) or int(o["floor"]) != 0:
			continue
		var r: Rect2 = o["rect"]
		var candidates: Array[Vector2] = [
			Vector2(r.position.x - 11.0, r.position.y + r.size.y * 0.5),
			Vector2(r.end.x + 11.0, r.position.y + r.size.y * 0.5),
			Vector2(r.position.x + r.size.x * 0.5, r.position.y - 12.0),
			Vector2(r.position.x + r.size.x * 0.5, r.end.y + 12.0)
		]
		var added: int = 0
		for cp in candidates:
			if added >= 2:
				break
			if _interior_spot_clear(b, cp, 0, r):
				var out_dir: Vector2 = (cp - (r.position + r.size * 0.5)).normalized()
				_append_interior_spot(int(o["id"]), cp, out_dir, bi, int(o["room"]), 0, "furniture", -1)
				added += 1

func _interior_spot_clear(b: CFBuilding, pos: Vector2, floor: int, ignore_rect: Rect2) -> bool:
	if b.room_at(pos, floor) < 0:
		return false
	for p in b.parts:
		var k: String = String(p["kind"])
		if k in ["wall", "window", "core", "door", "stairs"]:
			if (p["rect"] as Rect2).grow(4.0).has_point(pos):
				return false
	for o in b.objects:
		if not bool(o["solid"]) or int(o["floor"]) != floor:
			continue
		if (o["rect"] as Rect2) == ignore_rect:
			continue
		if (o["rect"] as Rect2).grow(5.0).has_point(pos):
			return false
	return true

func _append_interior_spot(cover_id: int, pos: Vector2, out_dir: Vector2, bi: int, room: int, floor: int, kind: String, window_id: int) -> void:
	cover_spots.append({
		"id": _next_spot_id, "cover_id": cover_id, "pos": pos, "out_dir": out_dir.normalized(),
		"occupant": -1, "interior": true, "building_id": bi, "room": room, "floor": floor,
		"kind": kind, "window_id": window_id
	})
	_next_spot_id += 1

func _add_spots_for_rect(cover_id: int, r: Rect2, offset: float, spacing: float, ignore_building: bool) -> void:
	var h_count: int = maxi(1, int(round(r.size.x / spacing)))
	for i in range(h_count):
		var x: float = r.position.x + (float(i) + 0.5) * r.size.x / float(h_count)
		_try_add_spot(cover_id, Vector2(x, r.position.y - offset), Vector2(0, -1), ignore_building)
		_try_add_spot(cover_id, Vector2(x, r.end.y + offset), Vector2(0, 1), ignore_building)
	var v_count: int = maxi(1, int(round(r.size.y / spacing)))
	for i in range(v_count):
		var y: float = r.position.y + (float(i) + 0.5) * r.size.y / float(v_count)
		_try_add_spot(cover_id, Vector2(r.position.x - offset, y), Vector2(-1, 0), ignore_building)
		_try_add_spot(cover_id, Vector2(r.end.x + offset, y), Vector2(1, 0), ignore_building)

func _try_add_spot(cover_id: int, pos: Vector2, out_dir: Vector2, ignore_building: bool = false) -> void:
	if not _spot_valid(pos, cover_id, ignore_building):
		return
	cover_spots.append({
		"id": _next_spot_id, "cover_id": cover_id, "pos": pos, "out_dir": out_dir.normalized(),
		"occupant": -1, "interior": false, "building_id": -1, "room": -1, "floor": 0,
		"kind": "cover", "window_id": -1
	})
	_next_spot_id += 1

const SPOT_VALID_CELL: float = 128.0
var _sv_covers: Dictionary = {}
var _sv_blds: Dictionary = {}

## Grand Citadel validates about 15000 cover spots against 900 covers and 140
## buildings. A coarse hash keeps each test to the local buckets.
func _build_spot_valid_grid() -> void:
	_sv_covers.clear()
	_sv_blds.clear()
	for ci in range(covers.size()):
		var r: Rect2 = (covers[ci] as Dictionary)["rect"]
		var gr: Rect2 = r.grow(10.0)
		var x0: int = int(floor(gr.position.x / SPOT_VALID_CELL))
		var x1: int = int(floor(gr.end.x / SPOT_VALID_CELL))
		var y0: int = int(floor(gr.position.y / SPOT_VALID_CELL))
		var y1: int = int(floor(gr.end.y / SPOT_VALID_CELL))
		for cy in range(y0, y1 + 1):
			for cx in range(x0, x1 + 1):
				var key: Vector2i = Vector2i(cx, cy)
				if not _sv_covers.has(key):
					_sv_covers[key] = []
				(_sv_covers[key] as Array).append(ci)
	for bi in range(buildings.size()):
		var b: CFBuilding = buildings[bi]
		var gr2: Rect2 = (b.rect as Rect2).grow(6.0)
		var bx0: int = int(floor(gr2.position.x / SPOT_VALID_CELL))
		var bx1: int = int(floor(gr2.end.x / SPOT_VALID_CELL))
		var by0: int = int(floor(gr2.position.y / SPOT_VALID_CELL))
		var by1: int = int(floor(gr2.end.y / SPOT_VALID_CELL))
		for cy in range(by0, by1 + 1):
			for cx in range(bx0, bx1 + 1):
				var key2: Vector2i = Vector2i(cx, cy)
				if not _sv_blds.has(key2):
					_sv_blds[key2] = []
				(_sv_blds[key2] as Array).append(bi)

func _spot_valid(pos: Vector2, ignore_cover_id: int, ignore_building: bool = false) -> bool:
	if pos.x < 14.0 or pos.x > world_w - 14.0 or pos.y < 16.0 or pos.y > world_h - 14.0:
		return false
	if not _sv_covers.is_empty():
		var key: Vector2i = Vector2i(int(floor(pos.x / SPOT_VALID_CELL)), int(floor(pos.y / SPOT_VALID_CELL)))
		if not ignore_building:
			var bb: Variant = _sv_blds.get(key)
			if bb is Array:
				for bi in (bb as Array):
					if ((buildings[int(bi)] as CFBuilding).rect as Rect2).grow(5.0).has_point(pos):
						return false
		var cb: Variant = _sv_covers.get(key)
		if cb is Array:
			for ci in (cb as Array):
				if int(covers[int(ci)]["id"]) == ignore_cover_id:
					continue
				if CFGeo.dist_to_rect(pos, covers[int(ci)]["rect"]) < 6.0:
					return false
		return true
	if not ignore_building:
		for b in buildings:
			if (b.rect as Rect2).grow(5.0).has_point(pos):
				return false
	for c in covers:
		if int(c["id"]) == ignore_cover_id:
			continue
		if CFGeo.dist_to_rect(pos, c["rect"]) < 6.0:
			return false
	return true

func _rebuild_nav(region: Rect2 = Rect2(), update_tank: bool = true) -> void:
	var huge_map: bool = map_id == CFMaps.GRAND_ID
	if huge_map and region.has_area() and nav_inf != null and nav_tank != null and nav_inf.cols >= 600 and nav_inf.blocked.size() == nav_inf.cols * nav_inf.rows:
		nav_inf.update_region(self, region, false)
		if update_tank:
			nav_tank.update_region(self, region, true)
		return
	nav_inf = CFNavGrid.new()
	if huge_map:
		nav_inf.fast_guard = 6000
	nav_inf.build(self, false)
	nav_inf.fast_mode = battle_size >= CF.SIZE_GRAND
	nav_tank = CFNavGrid.new()
	if huge_map:
		nav_tank.fast_guard = 6000
	nav_tank.build(self, true)
	nav_tank.fast_mode = battle_size >= CF.SIZE_GRAND

func _add_rubble_cover(rect: Rect2, inside_ruin: bool, building_id: int = -1) -> void:
	var c: Dictionary = {
		"id": _next_cover_id, "kind": "rubble", "rect": rect, "low": true, "tall": false,
		"blocks_move": false, "tank_crush": true, "crushed": false, "dynamic": true, "building_id": building_id
	}
	_next_cover_id += 1
	covers.append(c)
	_add_spots_for_rect(int(c["id"]), rect, 16.0, 30.0, inside_ruin)
	rubble_added += 1
	cover_serial += 1
	_los_epoch += 1

func _add_rubble_for_breach(b: CFBuilding, breach: Dictionary, state: int) -> void:
	var wall: int = int(breach["wall"])
	var p: Vector2 = breach["pos"]
	var center: Vector2 = p
	var rect: Rect2
	if wall < 0 or bool(breach.get("inner", false)):
		var pr: Rect2 = breach.get("rect", Rect2(p - Vector2(18, 18), Vector2(36, 36)))
		if pr.size.x >= pr.size.y:
			rect = Rect2(pr.position.x - 6.0, pr.position.y + pr.size.y * 0.5 - 15.0, pr.size.x + 12.0, 30.0)
		else:
			rect = Rect2(pr.position.x + pr.size.x * 0.5 - 15.0, pr.position.y - 6.0, 30.0, pr.size.y + 12.0)
	else:
		var normal: Vector2 = Vector2.ZERO
		match wall:
			CFBuilding.WALL_N: normal = Vector2(0, -1)
			CFBuilding.WALL_E: normal = Vector2(1, 0)
			CFBuilding.WALL_S: normal = Vector2(0, 1)
			CFBuilding.WALL_W: normal = Vector2(-1, 0)
		center = p + normal * 24.0
		if wall == CFBuilding.WALL_N or wall == CFBuilding.WALL_S:
			rect = Rect2(center.x - 28.0, center.y - 14.0, 56.0, 28.0)
		else:
			rect = Rect2(center.x - 14.0, center.y - 28.0, 28.0, 56.0)
	_add_rubble_cover(rect, state >= CF.BuildingState.RUINED, buildings.find(b))

func _add_ruin_rubble(b: CFBuilding) -> void:
	var r: Rect2 = b.rect
	var bi: int = buildings.find(b)
	_add_rubble_cover(Rect2(r.position.x + r.size.x * 0.18, r.position.y + r.size.y * 0.28, 54.0, 32.0), true, bi)
	_add_rubble_cover(Rect2(r.position.x + r.size.x * 0.58, r.position.y + r.size.y * 0.48, 58.0, 32.0), true, bi)
	if b.state >= CF.BuildingState.GROUND_CLEARED:
		_add_rubble_cover(Rect2(r.position.x + r.size.x * 0.4, r.position.y + r.size.y * 0.66, 46.0, 26.0), true, bi)

# ---------------------------------------------------------------------------
# Public queries
# ---------------------------------------------------------------------------

func unit_centroid(unit_id: int) -> Vector2:
	var unit: Dictionary = units[unit_id]
	if unit["kind"] == "tank":
		var v: CFVehicle = vehicle_by_id(int(unit.get("vehicle_id", -1)))
		if v != null:
			return v.pos
		var fallback: Vector2 = unit.get("order_pos", Vector2.ZERO)
		return fallback
	var sum: Vector2 = Vector2.ZERO
	var n: int = 0
	for mid in unit["member_ids"]:
		var s: CFSoldier = soldiers[mid]
		if s.alive:
			sum += s.pos
			n += 1
	if n == 0:
		# Use the last known position of the first member.
		for mid in unit["member_ids"]:
			return soldiers[mid].death_pos
		return Vector2.ZERO
	return sum / float(n)

func unit_center_pos(unit_id: int) -> Vector2:
	var unit: Dictionary = units[unit_id]
	if unit["kind"] == "tank":
		var v: CFVehicle = vehicle_by_id(int(unit.get("vehicle_id", -1)))
		if v != null:
			return v.pos
	return unit_centroid(unit_id)

func unit_marker_pos(unit_id: int) -> Vector2:
	var unit: Dictionary = units[unit_id]
	if bool(unit["has_order"]):
		return unit["order_pos"]
	return unit_center_pos(unit_id)

## Alive and not captured. Wounded men still count here until they bleed out or die.
func unit_alive_count(unit_id: int) -> int:
	var unit: Dictionary = units[unit_id]
	if unit["kind"] == "tank":
		# A tank unit whose vehicle is missing or gone counts as no men left.
		var v: CFVehicle = vehicle_by_id(int(unit.get("vehicle_id", -1)))
		return 1 if v != null and v.alive else 0
	var n: int = 0
	for mid in unit["member_ids"]:
		var s: CFSoldier = soldiers[mid]
		if s.alive and not s.surrendered:
			n += 1
	return n

## Men who can still move and fight. This is what victory checks use.
func unit_effective_count(unit_id: int) -> int:
	var unit: Dictionary = units[unit_id]
	if unit["kind"] == "tank":
		# A tank unit whose vehicle is missing or gone counts as no men left.
		var vid := int(unit.get("vehicle_id", -1))
		if vid < 0 or vid >= vehicles.size():
			return 0
		return 1 if vehicles[vid].alive else 0
	var n: int = 0
	for mid in unit["member_ids"]:
		if soldiers[mid].is_effective():
			n += 1
	return n

func unit_total_count(unit_id: int) -> int:
	var unit: Dictionary = units[unit_id]
	if unit["kind"] == "tank":
		return 1
	return unit["member_ids"].size()

func unit_is_alive(unit_id: int) -> bool:
	return unit_effective_count(unit_id) > 0

func unit_is_infantry(unit_id: int) -> bool:
	return units[unit_id]["kind"] == "infantry" or units[unit_id]["kind"] == "mortar"

func is_mortar_unit(unit_id: int) -> bool:
	return unit_id >= 0 and unit_id < units.size() and units[unit_id]["kind"] == "mortar"

func unit_is_spotted_by(team: int, unit_id: int) -> bool:
	var unit: Dictionary = units[unit_id]
	if unit["kind"] == "tank":
		var v: CFVehicle = vehicle_by_id(int(unit.get("vehicle_id", -1)))
		if v == null or not v.alive:
			return false
		return v.spot_timer(team) > 0.001
	for mid in unit["member_ids"]:
		var s: CFSoldier = soldiers[mid]
		if s.is_effective() and s.spot_timer(team) > 0.001:
			return true
	return false

func alive_soldiers(team: int) -> Array:
	var out: Array = []
	for s in soldiers:
		if s.is_effective() and s.team == team:
			out.append(s)
	return out

func alive_enemy_soldiers(team: int) -> Array:
	var out: Array = []
	for s in soldiers:
		if s.is_effective() and s.team != team:
			out.append(s)
	return out

func living_counts() -> Dictionary:
	var us: int = 0
	var ins: int = 0
	for s in soldiers:
		if s.is_effective():
			if s.team == CF.Team.US:
				us += 1
			else:
				ins += 1
	var us_tank: bool = vehicles.size() > 0 and vehicles[0].team == CF.Team.US and vehicles[0].alive
	var us_veh: int = 0
	var ins_veh: int = 0
	for v in vehicles:
		if v.alive:
			if v.team == CF.Team.US:
				us_veh += 1
			else:
				ins_veh += 1
	return {"us_men": us, "ins_men": ins, "us_tank": us_tank, "us_vehicles": us_veh, "ins_vehicles": ins_veh}

## Centroid of men who are still effective. Falls back to any living man.
func unit_effective_centroid(unit_id: int) -> Vector2:
	var unit: Dictionary = units[unit_id]
	if unit["kind"] == "tank":
		var tv: CFVehicle = vehicle_by_id(int(unit.get("vehicle_id", -1)))
		if tv != null:
			return tv.pos
		var fallback: Vector2 = unit.get("order_pos", Vector2.ZERO)
		return fallback
	var sum: Vector2 = Vector2.ZERO
	var n: int = 0
	for mid in unit["member_ids"]:
		var s: CFSoldier = soldiers[mid]
		if s.is_effective():
			sum += s.pos
			n += 1
	if n > 0:
		return sum / float(n)
	return unit_centroid(unit_id)

func unit_leader(unit_id: int) -> CFSoldier:
	var unit: Dictionary = units[unit_id]
	if unit["kind"] != "infantry":
		return null
	for mid in unit["member_ids"]:
		var s: CFSoldier = soldiers[mid]
		if s.is_leader:
			return s
	return null

func unit_leader_effective(unit_id: int) -> bool:
	var l: CFSoldier = unit_leader(unit_id)
	return l != null and l.is_effective()

func unit_morale_avg(unit_id: int) -> float:
	var unit: Dictionary = units[unit_id]
	var total: float = 0.0
	var n: int = 0
	for mid in unit["member_ids"]:
		var s: CFSoldier = soldiers[mid]
		if s.is_effective():
			total += s.morale
			n += 1
	return total / float(maxi(1, n))

func unit_suppress_avg(unit_id: int) -> float:
	var unit: Dictionary = units[unit_id]
	var total: float = 0.0
	var n: int = 0
	for mid in unit["member_ids"]:
		var s: CFSoldier = soldiers[mid]
		if s.is_effective():
			total += s.suppress
			n += 1
	return total / float(maxi(1, n))

func unit_status_text(unit_id: int, viewer_team: int = CF.Team.US) -> String:
	var unit: Dictionary = units[unit_id]
	if unit["kind"] == "mortar":
		if unit_effective_count(unit_id) <= 0:
			return "DESTROYED"
		if float(unit["mortar_setup"]) < CFSupport.MORTAR_SETUP_TIME:
			return "SETTING UP"
		if int(unit["mortar_ammo_he"]) + int(unit["mortar_ammo_smoke"]) <= 0:
			return "NO SHELLS"
		if float(unit["mortar_cooldown"]) > 0.0:
			return "RELOADING"
		return "READY"
	if unit["kind"] == "tank":
		if unit_effective_count(unit_id) <= 0:
			return "DESTROYED"
		var v: CFVehicle = vehicle_by_id(int(unit.get("vehicle_id", -1)))
		if v == null:
			return "DESTROYED"
		if v.manual_fire_active:
			return "FIRING"
		if v.has_move_target and v.speed > 5.0:
			return "MOVING"
		if v.cannon_cooldown > 0.0 and v.auto_target_id != -1:
			return "RELOADING"
		return "HOLDING"
	if not unit_is_alive(unit_id):
		if bool(unit["surrendered"]):
			return "SURRENDERED"
		if unit_alive_count(unit_id) > 0:
			return "ALL WOUNDED"
		return "WIPED OUT"
	if bool(unit["surrendered"]):
		return "SURRENDERED"
	var moving: int = 0
	var cover: int = 0
	var effective: int = 0
	for mid in unit["member_ids"]:
		var s: CFSoldier = soldiers[mid]
		if s.is_effective():
			effective += 1
			if s.moving:
				moving += 1
			if s.in_cover:
				cover += 1
	var trapped_n: int = 0
	var blind_n: int = 0
	for mid in unit["member_ids"]:
		var sc: CFSoldier = soldiers[mid]
		if sc.is_effective():
			if sc.trapped_timer > 0.0:
				trapped_n += 1
			if sc.blind_timer > 0.0:
				blind_n += 1
	if trapped_n > 0:
		return "TRAPPED"
	if unit_suppress_avg(unit_id) >= 55.0 or unit_morale_avg(unit_id) <= 22.0:
		return "PINNED"
	if blind_n >= maxi(1, effective / 2) and moving == 0:
		return "BLINDED"
	if bool(unit["resupplying"]):
		return "RESUPPLYING"
	var engaged: bool = false
	for e in soldiers:
		if e.is_effective() and e.team != unit["team"] and e.spot_timer(unit["team"]) > 0.001:
			var d: float = e.pos.distance_to(unit_centroid(unit_id))
			if d <= 470.0:
				engaged = true
				break
	if engaged and float(unit["suppress_timer"]) > 0.0:
		return "SUPPRESSING"
	if engaged:
		return "ENGAGED"
	if moving > 0:
		return "MOVING"
	if cover > 0 and cover >= effective / 2:
		return "IN COVER"
	return "HOLDING"

# ---------------------------------------------------------------------------
# Fixed-tick step
# ---------------------------------------------------------------------------

func step() -> void:
	if result != "":
		return
	tick += 1
	time += CF.DT
	# 1. Spotting (line of sight and concealment) at 15 Hz (10 Hz for 64-unit battles).
	if tick % (6 if battle_size >= CF.SIZE_GRAND else SPOT_CHECK_EVERY) == 0:
		_refresh_spotting()
	_update_spot_timers(CF.DT)
	_refresh_unit_spot_state(CF.DT)
	# 2. AI decisions at 4 Hz and surrender checks at 4 Hz.
	if ai_enabled:
		_ai_timer += CF.DT
		if _ai_timer >= float(AI_EVERY) * CF.DT:
			_ai_timer = 0.0
			_queue_ai()
		_run_ai_job()
	if tick % STATUS_EVERY == 0:
		_assign_medics()
		_check_surrenders()
		_update_body_alarms()
		if result != "":
			return
	# 3. Unit order timers.
	_update_unit_timers(CF.DT)
	# 4. Movement, stance and cover. Grand battles move half the men each tick
	# with double dt, so 64-unit movement costs half as much per tick.
	var _mov_dt: float = CF.DT * 2.0 if battle_size >= CF.SIZE_GRAND else CF.DT
	for s in soldiers:
		if s.alive:
			if battle_size >= CF.SIZE_GRAND and ((s.id + tick) & 1) != 0:
				continue
			_update_soldier_movement(s, _mov_dt)
	for v in vehicles:
		_update_vehicle_movement(v, CF.DT)
	_update_civilians(CF.DT)
	_update_bombers(CF.DT)
	_update_buildings(CF.DT)
	if battle_size >= CF.SIZE_GRAND and tick % 2 == 1:
		_cover_skip_dt += CF.DT
	else:
		_refresh_all_cover_and_stance(CF.DT + _cover_skip_dt)
		_cover_skip_dt = 0.0
	if battle_size < CF.SIZE_GRAND:
		_refresh_building_occupancy()
	# 4b. Phase 3C mines, IEDs and engineer clearing.
	_update_mines(CF.DT)
	# 5. Medical aid, bleeding, morale, supply points.
	for s in soldiers:
		if s.alive:
			_update_soldier_status(s, CF.DT)
	_update_supply_points(CF.DT)
	# 6. Weapons.
	for s in soldiers:
		if s.alive:
			_update_soldier_combat(s, CF.DT)
	for v in vehicles:
		_update_vehicle_combat(v, CF.DT)
	# 7. Real projectiles.
	_update_projectiles(CF.DT)
	# 7b. Phase 3B support: mortars, artillery, air, drones, smoke clouds.
	_update_support_systems(CF.DT)
	if ai_enabled and support_enabled:
		_support_ai_timer += CF.DT
		if _support_ai_timer >= 0.25:
			_update_support_ai(_support_ai_timer)
			_support_ai_timer = 0.0
	if ai_enabled:
		_engineer_ai_timer += CF.DT
		if _engineer_ai_timer >= 0.25:
			_update_engineer_ai(_engineer_ai_timer)
			_engineer_ai_timer = 0.0
		if mode == "defense":
			_defender_ai_timer += CF.DT
			if _defender_ai_timer >= 0.5:
				_update_defender_ai(_defender_ai_timer)
				_defender_ai_timer = 0.0
	# 8. Objectives, defend timer and cosmetic effects.
	_update_objectives(CF.DT)
	if mode == "attack" and result == "":
		defend_remaining = maxf(0.0, defend_remaining - CF.DT)
	_update_effects(CF.DT)
	if map_id != CFMaps.GRAND_ID or tick % 6 == 0 or tick <= 2:
		_refresh_building_occupancy()
	# 9. Victory check.
	_check_end()

# ---------------------------------------------------------------------------
# Spotting and line of sight
# ---------------------------------------------------------------------------

func _invalidate_los() -> void:
	_los_epoch += 1
	if _los_cache.size() > 3500:
		_los_cache.clear()

func _current_tank_code() -> int:
	if _tank_code_tick == tick:
		return _tank_code_val
	var tc: int = 0
	for vv in vehicles:
		if vv.alive:
			tc += int(vv.pos.x * 0.125) + int(vv.pos.y * 0.125) * 200 + vv.id * 37
	_tank_code_tick = tick
	_tank_code_val = tc
	return tc

func has_los(a: Vector2, b: Vector2, floor_a: int = 0, floor_b: int = 0) -> bool:
	if a.distance_squared_to(b) < 1.0:
		return true
	var tank_code: int = _current_tank_code()
	var ax: int = clampi(int(a.x * 0.5), 0, 4095)
	var ay: int = clampi(int(a.y * 0.5), 0, 4095)
	var bx: int = clampi(int(b.x * 0.5), 0, 4095)
	var by: int = clampi(int(b.y * 0.5), 0, 4095)
	var ord: int = int(a.x * 100000.0 + a.y * 10.0) <= int(b.x * 100000.0 + b.y * 10.0)
	if ord == 0:
		var tx: int = ax
		ax = bx
		bx = tx
		var ty: int = ay
		ay = by
		by = ty
		var tf: int = floor_a
		floor_a = floor_b
		floor_b = tf
	var ka: int = ax | (ay << 12)
	var kb: int = bx | (by << 12) | ((floor_a & 3) << 24) | ((floor_b & 3) << 26)
	var kc: int = (cover_serial & 2047) | ((_fire_epoch & 1023) << 11) | ((_smoke_epoch & 1023) << 21)
	var kd: int = _los_epoch ^ (tank_code * 7919)
	var key: Vector4i = Vector4i(ka, kb, kc, kd)
	if _los_cache.has(key):
		return bool(_los_cache[key])
	var res: bool = _has_los_uncached(a, b, floor_a, floor_b)
	if _los_cache.size() > 4500:
		_los_cache.clear()
	_los_cache[key] = res
	return res

## Spatial index of bullet and sight blockers (intact wall/core parts and tall
## covers). Rebuilt only when a building wall or cover changes, so dense maps
## do not scan every wall for every bullet and sight pair.
const BLOCK_CELL: float = 128.0
var _block_cells: Dictionary = {}
var _block_rects: Array[Rect2] = []
var _block_blds: Array = []
var _block_parts: Array = []
var _block_sig: int = -1
var _block_covers_serial: int = -1
var _block_epoch: int = -1
var _block_seen: PackedInt32Array = PackedInt32Array()
var _block_stamp: int = 0

func _ensure_block_index() -> void:
	var grand_static: bool = battle_size >= CF.SIZE_GRAND
	if grand_static:
		# Grand Citadel keeps one static index of every wall, core and tall cover.
		# Breaches, crushed covers and wrecked states are filtered per query, so
		# combat never pays for a full 4,600-rect rebuild.
		if _block_sig >= 0:
			return
	else:
		var sig: int = 7
		for bi in range(buildings.size()):
			var b: CFBuilding = buildings[bi]
			sig = (sig * 131 + b.wall_serial * 17 + b.state * 3 + int(b.rect.size.x)) & 0x7fffffff
		if sig == _block_sig and cover_serial == _block_covers_serial:
			return
		_block_sig = sig
	_block_covers_serial = cover_serial
	_block_cells.clear()
	_block_rects.clear()
	_block_blds.clear()
	_block_parts.clear()
	for bld in buildings:
		var bb: CFBuilding = bld
		if not grand_static and bb.state >= CF.BuildingState.RUINED:
			continue
		for p in bb.parts:
			var k: String = String(p["kind"])
			if k != "wall" and k != "core":
				continue
			if grand_static or not bool(p["breached"]):
				_add_block_rect(p["rect"], bb, p)
	for c in covers:
		if grand_static:
			if not bool(c["tall"]):
				continue
		else:
			if bool(c["crushed"]) or not bool(c["tall"]):
				continue
		_add_block_rect(c["rect"], null, c)
	if grand_static:
		_block_sig = 1
		_block_seen.resize(_block_rects.size())
		_block_seen.fill(0)
		_block_stamp = 0

func _add_block_rect(r: Rect2, bld: Variant, part: Dictionary) -> void:
	var idx: int = _block_rects.size()
	_block_rects.append(r)
	_block_blds.append(bld)
	_block_parts.append(part)
	var x0: int = int(floor(r.position.x / BLOCK_CELL))
	var x1: int = int(floor((r.end.x - 0.001) / BLOCK_CELL))
	var y0: int = int(floor(r.position.y / BLOCK_CELL))
	var y1: int = int(floor((r.end.y - 0.001) / BLOCK_CELL))
	for cy in range(y0, y1 + 1):
		for cx in range(x0, x1 + 1):
			var key: Vector2i = Vector2i(cx, cy)
			if not _block_cells.has(key):
				_block_cells[key] = []
			(_block_cells[key] as Array).append(idx)

func _collect_block_cell(cell: Vector2i, out: Array[int]) -> void:
	var bucket: Variant = _block_cells.get(cell)
	if not (bucket is Array):
		return
	for idxv in (bucket as Array):
		var idx: int = int(idxv)
		if _block_seen[idx] != _block_stamp:
			_block_seen[idx] = _block_stamp
			out.append(idx)

func _block_candidates(a: Vector2, b: Vector2) -> Array[int]:
	var out: Array[int] = []
	if not (battle_size >= CF.SIZE_GRAND):
		var x0: int = int(floor(minf(a.x, b.x) / BLOCK_CELL))
		var x1: int = int(floor(maxf(a.x, b.x) / BLOCK_CELL))
		var y0: int = int(floor(minf(a.y, b.y) / BLOCK_CELL))
		var y1: int = int(floor(maxf(a.y, b.y) / BLOCK_CELL))
		var cand: Array[int] = []
		for cy in range(y0, y1 + 1):
			for cx in range(x0, x1 + 1):
				var bucket: Variant = _block_cells.get(Vector2i(cx, cy))
				if bucket is Array:
					for idx in (bucket as Array):
						cand.append(int(idx))
		if cand.size() <= 1:
			return cand
		cand.sort()
		var prev: int = -1
		for idx in cand:
			if idx != prev:
				out.append(idx)
				prev = idx
		return out
	# Walk the block cells the segment crosses instead of its whole bounding box.
	_block_stamp += 1
	var d: Vector2 = b - a
	var cx: int = int(floor(a.x / BLOCK_CELL))
	var cy: int = int(floor(a.y / BLOCK_CELL))
	var ex: int = int(floor(b.x / BLOCK_CELL))
	var ey: int = int(floor(b.y / BLOCK_CELL))
	if _block_seen.size() <= _block_rects.size() - 1:
		_block_seen.resize(_block_rects.size())
	_collect_block_cell(Vector2i(cx, cy), out)
	if cx == ex and cy == ey:
		return out
	var sx: int = 0
	var sy: int = 0
	var tmaxx: float = INF
	var tmaxy: float = INF
	var tdelx: float = INF
	var tdely: float = INF
	if d.x > 0.0:
		sx = 1
		tmaxx = (float(cx + 1) * BLOCK_CELL - a.x) / d.x
		tdelx = BLOCK_CELL / d.x
	elif d.x < 0.0:
		sx = -1
		tmaxx = (float(cx) * BLOCK_CELL - a.x) / d.x
		tdelx = -BLOCK_CELL / d.x
	if d.y > 0.0:
		sy = 1
		tmaxy = (float(cy + 1) * BLOCK_CELL - a.y) / d.y
		tdely = BLOCK_CELL / d.y
	elif d.y < 0.0:
		sy = -1
		tmaxy = (float(cy) * BLOCK_CELL - a.y) / d.y
		tdely = -BLOCK_CELL / d.y
	var guard: int = 0
	while (cx != ex or cy != ey) and guard < 512:
		guard += 1
		if tmaxx < tmaxy:
			cx += sx
			tmaxx += tdelx
			_collect_block_cell(Vector2i(cx, cy), out)
		elif tmaxy < tmaxx:
			cy += sy
			tmaxy += tdely
			_collect_block_cell(Vector2i(cx, cy), out)
		else:
			_collect_block_cell(Vector2i(cx + sx, cy), out)
			_collect_block_cell(Vector2i(cx, cy + sy), out)
			cx += sx
			cy += sy
			tmaxx += tdelx
			tmaxy += tdely
			_collect_block_cell(Vector2i(cx, cy), out)
		if absf(cx - ex) > 2 and (cx < mini(int(floor(a.x / BLOCK_CELL)), ex) or cx > maxi(int(floor(a.x / BLOCK_CELL)), ex)):
			break
	return out

func _has_los_uncached(a: Vector2, b: Vector2, floor_a: int = 0, floor_b: int = 0) -> bool:
	# Smoke clouds block sight both ways. They grow quickly and thin at the end.
	for c in smoke_clouds:
		if float(c["life"]) <= 0.15:
			continue
		var grow: float = clampf(float(c["age"]) / 0.55, 0.45, 1.0)
		var thin: float = clampf(float(c["life"]) / 2.5, 0.35, 1.0)
		if CFGeo.seg_point_dist(a, b, c["pos"]) <= float(c["radius"]) * grow * (0.72 + 0.28 * thin):
			return false
	if floor_a != floor_b:
		for bld in buildings:
			if bld.room_at(a, floor_a) >= 0 and bld.room_at(b, floor_b) >= 0:
				return false
	for bld in buildings:
		var bb: CFBuilding = bld
		# Active fire smoke blocks line of sight.
		for f in bb.fires:
			if float(f["life"]) > 0.0 and CFGeo.seg_point_dist(a, b, f["pos"]) <= 50.0:
				return false
	_ensure_block_index()
	for bi in _block_candidates(a, b):
		if _block_blds[bi] != null:
			if battle_size >= CF.SIZE_GRAND:
				var gb_l: CFBuilding = _block_blds[bi]
				if gb_l.state >= CF.BuildingState.RUINED or bool((_block_parts[bi] as Dictionary).get("breached", false)):
					continue
			if CFGeo.seg_rect_intersects(a, b, _block_rects[bi].grow(0.3)):
				return false
		else:
			if battle_size >= CF.SIZE_GRAND:
				var gc_l: Dictionary = _block_parts[bi]
				if bool(gc_l.get("crushed", false)) or not bool(gc_l.get("tall", false)):
					continue
			if CFGeo.seg_rect_intersects(a, b, _block_rects[bi]):
				return false
	for v in vehicles:
		if v.alive and a.distance_to(v.pos) > 34.0 and b.distance_to(v.pos) > 34.0:
			var vr: float = maxf(16.0, v.radius - 2.0)
			if CFGeo.seg_rect_intersects(a, b, Rect2(v.pos - Vector2(vr, vr), Vector2(vr * 2.0, vr * 2.0))):
				return false
	return true

func _refresh_spotting() -> void:
	if battle_size >= CF.SIZE_GRAND:
		_refresh_spotting_grand()
		return
	# Soldiers observe. Wounded, surrendered and dead men take no part.
	for o in soldiers:
		if not o.is_effective():
			continue
		var base: float
		match o.stance:
			CF.Stance.CROUCH: base = BASE_SPOT_CROUCH
			CF.Stance.PRONE: base = BASE_SPOT_PRONE
			_: base = BASE_SPOT_STAND
		if o.moving:
			base *= 0.94
		var fwd: Vector2 = Vector2.from_angle(o.facing)
		if o.blind_timer > 0.0:
			base *= 0.48
		var max_r: float = base * 1.55
		var max_r2: float = max_r * max_r
		var tank_r: float = maxf(135.0, base * 0.95)
		var tank_r2: float = tank_r * tank_r
		for t in soldiers:
			if t.team == o.team:
				continue
			var ddx: float = t.pos.x - o.pos.x
			var ddy: float = t.pos.y - o.pos.y
			if ddx * ddx + ddy * ddy > max_r2:
				continue
			if not t.is_effective():
				continue
			if _can_soldier_spot_target(o, t, base, fwd):
				t.set_spot_timer(o.team, 0.42)
				if o.team == CF.Team.US:
					t.last_seen_us = t.pos
				else:
					t.last_seen_ins = t.pos
				_note_contact(o.team, t.unit_id)
		for v in vehicles:
			if not v.alive or v.team == o.team:
				continue
			var dvx: float = v.pos.x - o.pos.x
			var dvy: float = v.pos.y - o.pos.y
			if dvx * dvx + dvy * dvy > tank_r2:
				continue
			if _can_soldier_spot_tank(o, v, base, fwd):
				v.set_spot_timer(o.team, 0.42)
				if o.team == CF.Team.US:
					v.last_seen_us = v.pos
				else:
					v.last_seen_ins = v.pos
				_note_contact(o.team, v.unit_id)
	# The tank observes with its optics.
	for v in vehicles:
		if not v.alive:
			continue
		var tmax: float = maxf(135.0, TANK_SPOT_RANGE * 1.4 * v.optics_spot_factor())
		var tmax2: float = tmax * tmax
		for t in soldiers:
			if t.team == v.team:
				continue
			var tdx: float = t.pos.x - v.pos.x
			var tdy: float = t.pos.y - v.pos.y
			if tdx * tdx + tdy * tdy > tmax2:
				continue
			if not t.is_effective():
				continue
			if _tank_can_spot_soldier(v, t):
				t.set_spot_timer(v.team, 0.42)
				t.last_seen_us = t.pos
				_note_contact(v.team, t.unit_id)
	# Recon drones spot enemies inside their radius unless smoke or walls block sight.
	for dr in drone_list:
		if not bool(dr["alive"]):
			continue
		var dteam: int = int(dr["team"])
		var dpos: Vector2 = dr["pos"]
		var srad: float = float(dr["spot_radius"])
		for t in soldiers:
			if not t.is_effective() or t.team == dteam:
				continue
			if dpos.distance_to(t.pos) > srad:
				continue
			if has_los(dpos, t.pos, 0, t.floor_level):
				t.set_spot_timer(dteam, 0.42)
				if dteam == CF.Team.US:
					t.last_seen_us = t.pos
				else:
					t.last_seen_ins = t.pos
				_note_contact(dteam, t.unit_id)
		for v in vehicles:
			if not v.alive or v.team == dteam:
				continue
			if dpos.distance_to(v.pos) > srad:
				continue
			if has_los(dpos, v.pos, 0, 0):
				v.set_spot_timer(dteam, 0.42)
				if dteam == CF.Team.US:
					v.last_seen_us = v.pos
				else:
					v.last_seen_ins = v.pos
				_note_contact(dteam, v.unit_id)
	# Vehicle crews also watch for other vehicles.
	for v in vehicles:
		if not v.alive:
			continue
		var vrange: float = 620.0 * v.optics_spot_factor()
		for o in vehicles:
			if not o.alive or o.team == v.team or o.id == v.id:
				continue
			if v.pos.distance_to(o.pos) > vrange:
				continue
			if has_los(v.pos, o.pos, 0, 0):
				o.set_spot_timer(v.team, 0.42)
				if v.team == CF.Team.US:
					o.last_seen_us = o.pos
				else:
					o.last_seen_ins = o.pos
	# Phase 3C: engineers and recon drones spot hidden enemy mines.
	_update_mine_detection()

## Grand-battle spotting: check whole squads first and skip squads that are out
## of range, so 64 observers do not run 4096 pair tests every refresh.
func _refresh_spotting_grand() -> void:
	var entries: Array = []
	for uid in range(units.size()):
		var u: Dictionary = units[uid]
		var mids: Array = u["member_ids"]
		if mids.is_empty():
			continue
		var effs: Array = []
		var sum: Vector2 = Vector2.ZERO
		for mid in mids:
			var ms: CFSoldier = soldiers[int(mid)]
			if ms.is_effective():
				effs.append(ms)
				sum += ms.pos
		if effs.is_empty():
			continue
		var cen: Vector2 = sum / float(effs.size())
		var rad: float = 0.0
		for ms in effs:
			rad = maxf(rad, cen.distance_to((ms as CFSoldier).pos))
		entries.append({"team": int(u["team"]), "cen": cen, "rad": rad, "sols": effs})
	for o in soldiers:
		if not o.is_effective():
			continue
		var base: float
		match o.stance:
			CF.Stance.CROUCH: base = BASE_SPOT_CROUCH
			CF.Stance.PRONE: base = BASE_SPOT_PRONE
			_: base = BASE_SPOT_STAND
		if o.moving:
			base *= 0.94
		var fwd: Vector2 = Vector2.from_angle(o.facing)
		if o.blind_timer > 0.0:
			base *= 0.48
		var max_r: float = base * 1.55
		var max_r2: float = max_r * max_r
		var tank_r: float = maxf(135.0, base * 0.95)
		var tank_r2: float = tank_r * tank_r
		for ent in entries:
			if int(ent["team"]) == o.team:
				continue
			var ec: Vector2 = ent["cen"]
			var reach: float = max_r + float(ent["rad"])
			var edx: float = ec.x - o.pos.x
			var edy: float = ec.y - o.pos.y
			if edx * edx + edy * edy > reach * reach:
				continue
			for tsi in (ent["sols"] as Array):
				var t: CFSoldier = tsi
				var ddx: float = t.pos.x - o.pos.x
				var ddy: float = t.pos.y - o.pos.y
				if ddx * ddx + ddy * ddy > max_r2:
					continue
				if _can_soldier_spot_target(o, t, base, fwd):
					t.set_spot_timer(o.team, 0.42)
					if o.team == CF.Team.US:
						t.last_seen_us = t.pos
					else:
						t.last_seen_ins = t.pos
					_note_contact(o.team, t.unit_id)
		for v in vehicles:
			if not v.alive or v.team == o.team:
				continue
			var dvx: float = v.pos.x - o.pos.x
			var dvy: float = v.pos.y - o.pos.y
			if dvx * dvx + dvy * dvy > tank_r2:
				continue
			if _can_soldier_spot_tank(o, v, base, fwd):
				v.set_spot_timer(o.team, 0.42)
				if o.team == CF.Team.US:
					v.last_seen_us = v.pos
				else:
					v.last_seen_ins = v.pos
				_note_contact(o.team, v.unit_id)
	for v in vehicles:
		if not v.alive:
			continue
		var tmax: float = maxf(135.0, TANK_SPOT_RANGE * 1.4 * v.optics_spot_factor())
		var tmax2: float = tmax * tmax
		for ent in entries:
			if int(ent["team"]) == v.team:
				continue
			var ec2: Vector2 = ent["cen"]
			var reach2: float = tmax + float(ent["rad"])
			var edx2: float = ec2.x - v.pos.x
			var edy2: float = ec2.y - v.pos.y
			if edx2 * edx2 + edy2 * edy2 > reach2 * reach2:
				continue
			for tsi in (ent["sols"] as Array):
				var t: CFSoldier = tsi
				var tdx: float = t.pos.x - v.pos.x
				var tdy: float = t.pos.y - v.pos.y
				if tdx * tdx + tdy * tdy > tmax2:
					continue
				if _tank_can_spot_soldier(v, t):
					t.set_spot_timer(v.team, 0.42)
					t.last_seen_us = t.pos
					_note_contact(v.team, t.unit_id)
	for dr in drone_list:
		if not bool(dr["alive"]):
			continue
		var dteam: int = int(dr["team"])
		var dpos: Vector2 = dr["pos"]
		var srad: float = float(dr["spot_radius"])
		var srad2: float = srad * srad
		for ent in entries:
			if int(ent["team"]) == dteam:
				continue
			var ec3: Vector2 = ent["cen"]
			var reach3: float = srad + float(ent["rad"])
			var edx3: float = ec3.x - dpos.x
			var edy3: float = ec3.y - dpos.y
			if edx3 * edx3 + edy3 * edy3 > reach3 * reach3:
				continue
			for tsi in (ent["sols"] as Array):
				var t: CFSoldier = tsi
				if t.pos.distance_squared_to(dpos) > srad2:
					continue
				if has_los(dpos, t.pos, 0, t.floor_level):
					t.set_spot_timer(dteam, 0.42)
					if dteam == CF.Team.US:
						t.last_seen_us = t.pos
					else:
						t.last_seen_ins = t.pos
					_note_contact(dteam, t.unit_id)
		for v in vehicles:
			if not v.alive or v.team == dteam:
				continue
			if dpos.distance_to(v.pos) > srad:
				continue
			if has_los(dpos, v.pos, 0, 0):
				v.set_spot_timer(dteam, 0.42)
				if dteam == CF.Team.US:
					v.last_seen_us = v.pos
				else:
					v.last_seen_ins = v.pos
				_note_contact(dteam, v.unit_id)
	for v in vehicles:
		if not v.alive:
			continue
		var vrange: float = 620.0 * v.optics_spot_factor()
		var vrange2: float = vrange * vrange
		for o in vehicles:
			if not o.alive or o.team == v.team or o.id == v.id:
				continue
			var vdx: float = v.pos.x - o.pos.x
			var vdy: float = v.pos.y - o.pos.y
			if vdx * vdx + vdy * vdy > vrange2:
				continue
			if has_los(v.pos, o.pos, 0, 0):
				o.set_spot_timer(v.team, 0.42)
				if v.team == CF.Team.US:
					o.last_seen_us = o.pos
				else:
					o.last_seen_ins = o.pos
	_update_mine_detection()

func _note_contact(observer_team: int, enemy_unit_id: int) -> void:
	var key: String = "ever_us" if observer_team == CF.Team.US else "ever_ins"
	if not bool(units[enemy_unit_id][key]):
		units[enemy_unit_id][key] = true
		if first_contact_time < 0.0:
			first_contact_time = time
		_emit_event({"type": "contact", "team": observer_team, "unit": enemy_unit_id, "pos": unit_center_pos(enemy_unit_id)})

func _can_soldier_spot_target(o: CFSoldier, t: CFSoldier, base: float, fwd: Vector2) -> bool:
	var to: Vector2 = t.pos - o.pos
	var dist: float = to.length()
	if dist > base * 1.55:
		return false
	if t.is_special_forces and dist > CFSpecialSquads.SPECIAL_HIDE_RANGE_M and time - t.last_shot_time > CFSpecialSquads.SPECIAL_REVEAL_S:
		return false
	var conceal: float = 1.0
	if t.in_cover:
		conceal *= 0.78
	if t.stance == CF.Stance.CROUCH:
		conceal *= 0.90
	elif t.stance == CF.Stance.PRONE:
		conceal *= 0.68
	if t.moving:
		conceal *= 0.84
	if time - t.last_shot_time < 0.85:
		conceal *= 1.40
	var eff: float = base * conceal
	if dist > 115.0:
		# Observers notice movement behind them less easily.
		if to.normalized().dot(fwd) < -0.25:
			eff *= 0.74
		if dist > eff:
			return false
	if o.blind_timer > 0.0 and dist > 150.0:
		return false
	return has_los(o.pos, t.pos, o.floor_level, t.floor_level)

func _can_soldier_spot_tank(o: CFSoldier, v: CFVehicle, base: float, fwd: Vector2) -> bool:
	var to: Vector2 = v.pos - o.pos
	var dist: float = to.length()
	var eff: float = base * 0.95
	if dist > 135.0:
		if to.normalized().dot(fwd) < -0.25:
			eff *= 0.78
		if dist > eff:
			return false
	return has_los(o.pos, v.pos, o.floor_level, 0)

func _tank_can_spot_soldier(v: CFVehicle, t: CFSoldier) -> bool:
	var dist: float = v.pos.distance_to(t.pos)
	if t.is_special_forces and dist > CFSpecialSquads.SPECIAL_HIDE_RANGE_M and time - t.last_shot_time > CFSpecialSquads.SPECIAL_REVEAL_S:
		return false
	var conceal: float = 1.0
	if t.in_cover:
		conceal *= 0.78
	if t.stance == CF.Stance.CROUCH:
		conceal *= 0.90
	elif t.stance == CF.Stance.PRONE:
		conceal *= 0.68
	if t.moving:
		conceal *= 0.84
	if time - t.last_shot_time < 0.85:
		conceal *= 1.40
	if v.optics_lost() and dist > 110.0:
		return false
	if dist > 135.0 and dist > TANK_SPOT_RANGE * conceal * v.optics_spot_factor():
		return false
	return has_los(v.pos, t.pos, 0, t.floor_level)

func _update_spot_timers(dt: float) -> void:
	for s in soldiers:
		s.spot_us = maxf(0.0, s.spot_us - dt)
		s.spot_ins = maxf(0.0, s.spot_ins - dt)
	for v in vehicles:
		v.spot_us = maxf(0.0, v.spot_us - dt)
		v.spot_ins = maxf(0.0, v.spot_ins - dt)

func _refresh_unit_spot_state(dt: float) -> void:
	for unit_id in range(units.size()):
		var unit: Dictionary = units[unit_id]
		for team in [CF.Team.US, CF.Team.INS]:
			var vis: bool = unit_is_spotted_by(team, unit_id)
			var suffix: String = "us" if team == CF.Team.US else "ins"
			if vis:
				unit["spotted_" + suffix] = true
				if not bool(unit["ever_" + suffix]):
					unit["ever_" + suffix] = true
				unit["last_" + suffix] = unit_center_pos(unit_id)
				unit["lost_" + suffix] = 0.0
			else:
				unit["spotted_" + suffix] = false
				unit["lost_" + suffix] = float(unit["lost_" + suffix]) + dt

# ---------------------------------------------------------------------------
# Orders
# ---------------------------------------------------------------------------

func set_unit_hold_fire(unit_id: int, hold: bool) -> void:
	units[unit_id]["hold_fire"] = hold

func set_unit_prone(unit_id: int, prone: bool) -> void:
	var unit: Dictionary = units[unit_id]
	unit["force_prone"] = prone
	if unit["kind"] != "infantry":
		return
	for mid in unit["member_ids"]:
		var s: CFSoldier = soldiers[mid]
		s.force_prone = prone
		if prone and s.alive:
			s.stance = CF.Stance.PRONE
			s.auto_prone_timer = 0.0

func release_cover_for_unit(unit_id: int) -> void:
	var unit: Dictionary = units[unit_id]
	for mid in unit["member_ids"]:
		var s: CFSoldier = soldiers[mid]
		if s.assigned_spot != -1:
			if s.assigned_spot < cover_spots.size():
				var sp: Dictionary = cover_spots[s.assigned_spot]
				if int(sp["occupant"]) == s.id:
					sp["occupant"] = -1
			s.assigned_spot = -1

func issue_move_order(unit_id: int, target_pos: Vector2, facing: float, frontage: float) -> void:
	if unit_id < 0 or unit_id >= units.size():
		return
	var unit: Dictionary = units[unit_id]
	target_pos = clamp_world(target_pos, 26.0)
	var f: float = clampf(frontage, 0.70, 1.40)
	unit["order_pos"] = target_pos
	unit["order_facing"] = facing
	unit["order_frontage"] = f
	unit["has_order"] = true
	unit["holding"] = false
	unit["resupplying"] = false
	unit["suppress_timer"] = 0.0
	unit["suppress_target"] = Vector2.INF
	_clear_area_fire(unit_id)
	if unit["kind"] == "tank":
		if vehicles.is_empty():
			return
		issue_vehicle_move_order(int(unit["vehicle_id"]), target_pos, facing)
		return
	if unit["kind"] != "infantry" and unit["kind"] != "mortar":
		return
	if unit["kind"] == "mortar":
		unit["mortar_setup"] = 0.0
		unit["mortar_ready"] = false
	release_cover_for_unit(unit_id)
	var living: Array = []
	for mid in unit["member_ids"]:
		var s: CFSoldier = soldiers[mid]
		if s.is_effective():
			living.append(s)
	var n: int = living.size()
	if n == 0:
		return
	# Pick a likely threat direction for cover alignment.
	var threat_pos: Vector2 = target_pos + Vector2.from_angle(facing) * 300.0
	var spotted_pos: Vector2 = _nearest_spotted_enemy_pos(unit["team"], target_pos)
	if spotted_pos != Vector2.INF:
		threat_pos = spotted_pos
	var spacing: float = 27.0 * f
	var perp: Vector2 = Vector2(-sin(facing), cos(facing))
	var slots: Array[Vector2] = []
	for i in range(n):
		var offset: float = (float(i) - float(n - 1) * 0.5) * spacing
		slots.append(target_pos + perp * offset)
	# Candidate cover spots near the formation (the squad stays on its current floor).
	var unit_floor: int = 0
	for mid in unit["member_ids"]:
		var mu: CFSoldier = soldiers[mid]
		if mu.is_effective():
			unit_floor = mu.floor_level
			break
	var available: Array = []
	if battle_size >= CF.SIZE_GRAND and not _spot_grid.is_empty():
		var sc0: Vector2i = _spot_cell(target_pos - Vector2(165.0, 165.0))
		var sc1: Vector2i = _spot_cell(target_pos + Vector2(165.0, 165.0))
		for scy in range(sc0.y, sc1.y + 1):
			for scx in range(sc0.x, sc1.x + 1):
				var sbt: Variant = _spot_grid.get(Vector2i(scx, scy))
				if not (sbt is Array):
					continue
				for si in (sbt as Array):
					var spg: Dictionary = cover_spots[int(si)]
					if int(spg.get("floor", 0)) != unit_floor:
						continue
					if (spg["pos"] as Vector2).distance_to(target_pos) > 165.0:
						continue
					if bool(spg.get("interior", false)) and not nav_inf.is_clear_path(target_pos, spg["pos"]):
						continue
					if not bool(spg.get("interior", false)):
						var cid: int = int(spg["cover_id"])
						if cid >= 0 and bool(covers[cid]["crushed"]):
							continue
					var occ: int = int(spg["occupant"])
					if occ != -1:
						var os: CFSoldier = soldiers[occ]
						if os.is_effective() and os.unit_id != unit_id:
							continue
					available.append(spg)
	else:
		for sp in cover_spots:
			if int(sp.get("floor", 0)) != unit_floor:
				continue
			if (sp["pos"] as Vector2).distance_to(target_pos) > 165.0:
				continue
			if battle_size >= CF.SIZE_GRAND and bool(sp.get("interior", false)) and not nav_inf.is_clear_path(target_pos, sp["pos"]):
				continue
			if not bool(sp.get("interior", false)):
				var cid: int = int(sp["cover_id"])
				if cid >= 0 and bool(covers[cid]["crushed"]):
					continue
			var occ: int = int(sp["occupant"])
			if occ != -1:
				var os: CFSoldier = soldiers[occ]
				if os.is_effective() and os.unit_id != unit_id:
					continue
			available.append(sp)
	# Assign cover greedily, leaders and specialists first, then the rest.
	var priority: Array[int] = []
	for i in range(n):
		if living[i].is_leader:
			priority.append(i)
	for i in range(n):
		if not living[i].is_leader:
			priority.append(i)
	var man_spot: Dictionary = {}
	var used_spots: Dictionary = {}
	for i in priority:
		var slot: Vector2 = slots[i]
		var best_sp: Dictionary = {}
		var best_score: float = 133.0
		for sp in available:
			if used_spots.has(int(sp["id"])):
				continue
			var spos: Vector2 = sp["pos"]
			var d: float = slot.distance_to(spos)
			if d > 98.0:
				continue
			if spos.distance_to(target_pos) > 165.0:
				continue
			var to_threat: Vector2 = (threat_pos - spos)
			var align: float = 0.0
			if to_threat.length() > 1.0:
				align = to_threat.normalized().dot(sp["out_dir"])
			var score: float = d + (align + 1.0) * 19.0
			if score < best_score:
				best_score = score
				best_sp = sp
		if not best_sp.is_empty():
			man_spot[i] = best_sp
			used_spots[int(best_sp["id"])] = true
	# Grand battles share one route per squad order. Small battles keep the
	# per-soldier path search unchanged.
	var shared_path: PackedVector2Array = PackedVector2Array()
	var shared_ok: bool = false
	var cen: Vector2 = Vector2.ZERO
	if battle_size >= CF.SIZE_GRAND:
		for s_l in living:
			cen += (s_l as CFSoldier).pos
		cen /= float(n)
		shared_path = nav_inf.find_path(cen, target_pos)
		shared_ok = shared_path.size() > 0
	var shared_start: Vector2 = shared_path[0] if shared_ok else Vector2.ZERO
	var shared_end: Vector2 = shared_path[shared_path.size() - 1] if shared_ok else Vector2.ZERO
	for i in range(n):
		var s: CFSoldier = living[i]
		if s.engineer_ai_control:
			# AI engineers keep their own clear/place task while the squad moves.
			continue
		if s.clearing_mine_id != -1:
			cancel_clear_mine(s.id, "move_order")
		var dest: Vector2 = slots[i]
		if man_spot.has(i):
			var sp: Dictionary = man_spot[i]
			dest = sp["pos"]
			s.assigned_spot = int(sp["id"])
			sp["occupant"] = s.id
			s.facing = (threat_pos - dest).angle() if dest.distance_to(threat_pos) > 1.0 else facing
		else:
			s.assigned_spot = -1
			if nav_inf.is_blocked_point(dest):
				dest = nav_inf.nearest_free_world(dest)
			s.facing = facing
		s.move_target = dest
		s.has_move_target = true
		s.stuck_time = 0.0
		var start_ok: bool = false
		if shared_ok and (bool(s.assigned_spot == -1) or not bool(cover_spots[int(s.assigned_spot)].get("interior", false)) or nav_inf.is_clear_path(shared_end, dest)):
			var fp: PackedVector2Array = PackedVector2Array()
			start_ok = nav_inf.is_clear_path(s.pos, shared_start)
			if start_ok:
				fp = shared_path.duplicate()
			elif battle_size >= CF.SIZE_GRAND and (nav_inf.is_clear_path(s.pos, cen) or s.pos.distance_to(cen) < 120.0):
				fp.append(cen)
				fp.append_array(shared_path)
				start_ok = true
			if start_ok:
				if fp.size() == 0 or fp[fp.size() - 1].distance_to(dest) > 1.5:
					fp.append(dest)
				s.path = fp
		if not start_ok:
			if battle_size >= CF.SIZE_GRAND:
				# Grand battles use the shared squad route plus a short local step.
				# No per-soldier full-map A* search, so an unreachable cover spot
				# cannot stall the tick.
				var fallback_fp: PackedVector2Array = PackedVector2Array()
				if shared_ok:
					fallback_fp = shared_path.duplicate()
				if fallback_fp.size() == 0 or fallback_fp[fallback_fp.size() - 1].distance_to(dest) > 1.5:
					fallback_fp.append(dest)
				s.path = fallback_fp
			else:
				s.path = nav_inf.find_path(s.pos, dest)
		s.path_index = 0
		s.moving = s.path.size() > 0 and s.pos.distance_to(dest) > 3.0

func _clear_area_fire(unit_id: int) -> void:
	var unit: Dictionary = units[unit_id]
	for mid in unit["member_ids"]:
		var s: CFSoldier = soldiers[mid]
		s.area_fire_active = false
		if s.aim_target_id == -3:
			s.aim_target_id = -1
			s.aim_timer = 0.0
			s.burst_left = 0

## Hold the current ground. Men take nearby cover and face the nearest known threat.
func issue_hold_order(unit_id: int) -> bool:
	if unit_id < 0 or unit_id >= units.size():
		return false
	var unit: Dictionary = units[unit_id]
	if (unit["kind"] != "infantry" and unit["kind"] != "mortar") or not unit_is_alive(unit_id):
		return false
	var pos: Vector2 = unit_effective_centroid(unit_id)
	var facing: float = float(unit["order_facing"])
	var threat: Vector2 = _nearest_spotted_enemy_pos(int(unit["team"]), pos)
	if threat != Vector2.INF and threat.distance_to(pos) > 4.0:
		facing = (threat - pos).angle()
	elif bool(unit["has_order"]) and float(unit["order_facing"]) != 0.0:
		facing = float(unit["order_facing"])
	issue_move_order(unit_id, pos, facing, float(unit["order_frontage"]))
	unit["holding"] = true
	unit["has_order"] = true
	return true

## Suppression order: machine gunners put bursts on an area so the enemy keeps their heads down.
func order_suppress(unit_id: int, target_pos: Vector2) -> bool:
	if unit_id < 0 or unit_id >= units.size():
		return false
	var unit: Dictionary = units[unit_id]
	if unit["kind"] != "infantry" or not unit_is_alive(unit_id):
		return false
	target_pos = clamp_world(target_pos, 10.0)
	var gunners: int = 0
	for mid in unit["member_ids"]:
		var s: CFSoldier = soldiers[mid]
		if not s.is_effective():
			continue
		if s.weapon_class() != "lmg" or s.total_ammo() <= 0:
			continue
		s.area_fire_active = true
		s.area_fire_base = target_pos
		s.area_fire_pos = target_pos
		s.aim_target_id = -3
		s.aim_timer = 0.0
		s.retarget_timer = 0.0
		s.burst_left = 0
		gunners += 1
	if gunners == 0:
		return false
	unit["suppress_target"] = target_pos
	unit["suppress_timer"] = 6.0
	unit["hold_fire"] = false
	unit["holding"] = true
	unit["resupplying"] = false
	# Everyone else keeps fighting normally.
	return true

## Squad leader rallies nearby men: steadier morale and less suppression. Has a cooldown.
func order_rally(unit_id: int) -> bool:
	if unit_id < 0 or unit_id >= units.size():
		return false
	var unit: Dictionary = units[unit_id]
	if unit["kind"] != "infantry" or not unit_is_alive(unit_id):
		return false
	if float(unit["rally_cd"]) > 0.0:
		return false
	var leader: CFSoldier = unit_leader(unit_id)
	if leader == null or not leader.is_effective():
		return false
	var affected: int = 0
	for mid in unit["member_ids"]:
		var s: CFSoldier = soldiers[mid]
		if not s.is_effective():
			continue
		if s.pos.distance_to(leader.pos) <= 260.0:
			s.morale = minf(100.0, s.morale + 24.0)
			s.suppress = maxf(0.0, s.suppress - 26.0)
			if s.suppress < AUTO_PRONE_AT:
				s.auto_prone_timer = minf(s.auto_prone_timer, 0.2)
			affected += 1
	if affected == 0:
		return false
	unit["rally_cd"] = 16.0
	leader.shoot_anim_timer = 0.35
	_emit_event({"type": "rally", "pos": leader.pos, "team": leader.team, "unit": unit_id})
	return true

func supply_point_for_team(team: int) -> Dictionary:
	for sp in supply_points:
		if int(sp["team"]) == team:
			return sp
	return {}

## Send an infantry squad to its team supply point to refill reserve ammunition.
func order_resupply(unit_id: int) -> bool:
	if unit_id < 0 or unit_id >= units.size():
		return false
	var unit: Dictionary = units[unit_id]
	if unit["kind"] != "infantry" or not unit_is_alive(unit_id):
		return false
	var sp: Dictionary = supply_point_for_team(int(unit["team"]))
	if sp.is_empty() or int(sp["pool"]) <= 0:
		return false
	var target: Vector2 = sp["pos"]
	var facing: float = float(unit["order_facing"])
	var threat: Vector2 = _nearest_spotted_enemy_pos(int(unit["team"]), target)
	if threat != Vector2.INF and threat.distance_to(target) > 4.0:
		facing = (threat - target).angle()
	issue_move_order(unit_id, target, facing, 0.90)
	unit["resupplying"] = true
	return true

func _update_unit_timers(dt: float) -> void:
	for unit_id in range(units.size()):
		var unit: Dictionary = units[unit_id]
		if unit["kind"] != "infantry":
			continue
		unit["rally_cd"] = maxf(0.0, float(unit["rally_cd"]) - dt)
		unit["ai_think"] = maxf(0.0, float(unit["ai_think"]) - dt)
		unit["ai_mg_cd"] = maxf(0.0, float(unit["ai_mg_cd"]) - dt)
		if float(unit["suppress_timer"]) > 0.0:
			unit["suppress_timer"] = maxf(0.0, float(unit["suppress_timer"]) - dt)
			if float(unit["suppress_timer"]) <= 0.0:
				_clear_area_fire(unit_id)
				unit["suppress_target"] = Vector2.INF
		if bool(unit["resupplying"]):
			var sp: Dictionary = supply_point_for_team(int(unit["team"]))
			if sp.is_empty() or int(sp["pool"]) <= 0 or not unit_is_alive(unit_id):
				unit["resupplying"] = false
			elif unit_effective_centroid(unit_id).distance_to(sp["pos"]) <= 74.0:
				unit["resupplying"] = false

func issue_fire_order(unit_id: int, target_pos: Vector2) -> bool:
	if unit_id < 0 or unit_id >= units.size():
		return false
	var unit: Dictionary = units[unit_id]
	if unit["kind"] != "tank":
		return false
	var v: CFVehicle = vehicle_by_id(int(unit.get("vehicle_id", -1)))
	if v == null or not v.alive:
		return false
	v.manual_fire_target = clamp_world(target_pos, 8.0)
	v.manual_fire_active = true
	return true

func _nearest_spotted_enemy_pos(team: int, origin: Vector2) -> Vector2:
	var best: Vector2 = Vector2.INF
	var best_d: float = 1.0e20
	for uid in range(units.size()):
		var u: Dictionary = units[uid]
		if int(u["team"]) == team:
			continue
		if not unit_is_spotted_by(team, uid):
			continue
		var p: Vector2 = unit_center_pos(uid)
		var d: float = origin.distance_squared_to(p)
		if d < best_d:
			best_d = d
			best = p
	return best

# ---------------------------------------------------------------------------
# Movement, stance and cover
# ---------------------------------------------------------------------------

# ---------------------------------------------------------------------------
# Special squads: suicide bomber movement and blast
# ---------------------------------------------------------------------------

## A bomber walks to the last path node and stops about half a step short of
## it, so his picked spot counts as reached inside this many px.
const BOMBER_SPOT_REACH_M: float = 40.0

## Walk every live bomber to his target and blow him up on contact.
func _update_bombers(dt: float) -> void:
	for s in soldiers:
		if not s.alive or not s.is_bomber or not s.bomber_armed or not s.is_effective():
			continue
		# A player bomber waits where he started until the player picks the
		# spot he will blow up. No pick, no walk, no order.
		if CFBomberTarget.REQUIRES_PICK and s.team == player_side and not s.bomber_has_order:
			s.moving = false
			s.has_move_target = false
			s.path = PackedVector2Array()
			continue
		# Contact with any enemy squad or building ends the walk.
		if _bomber_in_contact(s):
			_detonate_bomber(s)
			continue
		s.bomber_retarget -= dt
		if s.bomber_retarget <= 0.0 or s.path.is_empty():
			s.bomber_retarget = CFSpecialSquads.BOMBER_RETARGET_S
			var target: Vector2 = _bomber_target(s)
			s.bomber_target = target
			s.move_target = target
			s.has_move_target = true
			s.path = nav_inf.find_path(s.pos, target)
			if s.path.is_empty():
				s.path = PackedVector2Array([target])
			s.path_index = 0
		s.moving = true

## The player picked spot wins over the AI pick.
func _bomber_target(s: CFSoldier) -> Vector2:
	if s.bomber_has_order:
		return s.bomber_order
	return _ai_bomber_target(s)

## Where the AI bomber walks to: an enemy cell, picked with the same rules the
## player has, so the charge goes off on a cell centre and never through a wall.
func _ai_bomber_target(s: CFSoldier) -> Vector2:
	var friends: Array = []
	for t in soldiers:
		if t == s or not t.is_effective() or t.team != s.team:
			continue
		friends.append(t.pos)
	var bomber_pos: Vector2 = s.pos
	var pick: Dictionary = CFBomberAiPick.choose(bomber_pos, _bomber_candidates(s),
		Vector2(world_w, world_h),
		func(cell: Vector2) -> bool: return _bomber_cell_reachable(bomber_pos, cell),
		friends, CFSpecialSquads.BOMBER_BLAST_RADIUS_PX)
	bomber_ai_pick = pick
	return pick.get("cell", Vector2.ZERO)

## True when a walk from the bomber to this cell exists and ends on the cell.
func _bomber_cell_reachable(from: Vector2, cell: Vector2) -> bool:
	var path: PackedVector2Array = nav_inf.find_path(from, cell)
	if path.is_empty():
		return false
	return path[path.size() - 1].distance_to(cell) <= BOMBER_SPOT_REACH_M

## Every enemy point the AI bomber may pick: squad centres, vehicles, buildings.
func _bomber_candidates(s: CFSoldier) -> Array:
	var enemy_team: int = CF.Team.INS if s.team == CF.Team.US else CF.Team.US
	var out: Array = []
	for uid in team_squad_ids(enemy_team):
		out.append(unit_center_pos(int(uid)))
	for v in vehicles:
		if not v.alive or v.team == s.team:
			continue
		out.append(v.pos)
	for b in buildings:
		if b.state >= CF.BuildingState.RUINED:
			continue
		out.append((b.rect as Rect2).get_center())
	return out

## Nearest enemy squad centre or enemy vehicle, else the nearest standing building.
## Kept as the plain distance rule, for reads that do not run a path search.
func _nearest_bomber_target(s: CFSoldier) -> Vector2:
	var enemy_team: int = CF.Team.INS if s.team == CF.Team.US else CF.Team.US
	var best: Vector2 = Vector2.ZERO
	var best_d: float = INF
	# Armour is a target too: a tank beside the bomber is closer than any squad.
	for v in vehicles:
		if not v.alive or v.team == s.team:
			continue
		var dv: float = s.pos.distance_to(v.pos)
		if dv < best_d:
			best_d = dv
			best = v.pos
	for uid in team_squad_ids(enemy_team):
		var cen: Vector2 = unit_center_pos(int(uid))
		var d: float = s.pos.distance_to(cen)
		if d < best_d:
			best_d = d
			best = cen
	if best_d < INF:
		return best
	for b in buildings:
		if b.state >= CF.BuildingState.RUINED:
			continue
		var bc: Vector2 = (b.rect as Rect2).get_center()
		var bd: float = s.pos.distance_to(bc)
		if bd < best_d:
			best_d = bd
			best = bc
	return best

## True when the bomber touches an enemy soldier, an enemy squad centre, or a building.
func _bomber_in_contact(s: CFSoldier) -> bool:
	var reach: float = CFSpecialSquads.BOMBER_REACH_PX
	for t in soldiers:
		if not t.is_effective() or t.team == s.team:
			continue
		if s.pos.distance_to(t.pos) <= reach:
			return true
	# He stops a half step short of the last path node, so a picked cell counts
	# as reached at his body width: the charge goes off on the cell either way.
	var spot_reach: float = maxf(reach, CFSpecialSquads.BOMBER_REACH_PX)
	if s.bomber_target != Vector2.ZERO and s.pos.distance_to(s.bomber_target) <= spot_reach:
		return true
	# A charge goes off against the hull of an enemy vehicle as well.
	for v in vehicles:
		if not v.alive or v.team == s.team:
			continue
		if s.pos.distance_to(v.pos) <= reach + v.radius * 0.6:
			return true
	for b in buildings:
		if b.state >= CF.BuildingState.RUINED:
			continue
		if (b.rect as Rect2).grow(6.0).has_point(s.pos):
			return true
	return false

## True while this squad still has a live, armed bomber to send.
func unit_bomber_ready(unit_id: int) -> bool:
	if unit_id < 0 or unit_id >= units.size():
		return false
	if String(units[unit_id]["kind"]) != "infantry":
		return false
	for mid in units[unit_id]["member_ids"]:
		var s: CFSoldier = soldiers[int(mid)]
		if s != null and s.alive and s.is_bomber and s.bomber_armed:
			return true
	return false

## True while a player bomber has no picked target, so he stands and waits.
## Only the player side takes a pick; the AI side walks on its own.
func unit_bomber_waiting(unit_id: int) -> bool:
	if not CFBomberTarget.REQUIRES_PICK or not unit_bomber_ready(unit_id):
		return false
	if int(units[unit_id]["team"]) != player_side:
		return false
	for mid in units[unit_id]["member_ids"]:
		var s: CFSoldier = soldiers[int(mid)]
		if s != null and s.alive and s.is_bomber and s.bomber_armed and s.bomber_has_order:
			return false
	return true

## The spot a player bomber walks to. The pick is clamped inside the map, and
## the bomber drops the path he had so he turns at once.
func order_bomber_target(unit_id: int, target_pos: Vector2) -> Dictionary:
	if not unit_bomber_ready(unit_id):
		return {"ok": false, "reason": "NO BOMBER IN THIS SQUAD", "pos": Vector2.ZERO}
	var pos: Vector2 = clamp_world(target_pos, 12.0)
	for mid in units[unit_id]["member_ids"]:
		var s: CFSoldier = soldiers[int(mid)]
		if s == null or not s.alive or not s.is_bomber or not s.bomber_armed:
			continue
		s.bomber_order = pos
		s.bomber_has_order = true
		s.bomber_target = pos
		s.bomber_retarget = 0.0
		s.path = PackedVector2Array()
		s.path_index = 0
	return {"ok": true, "reason": "", "pos": pos}

## Heavy blast at the bomber's feet. He dies in it; both sides take damage.
func _detonate_bomber(s: CFSoldier) -> void:
	s.bomber_armed = false
	s.moving = false
	s.has_move_target = false
	s.path = PackedVector2Array()
	var blast_pos: Vector2 = s.pos
	var team: int = s.team
	_support_blast(blast_pos, team, "bomber", CFSpecialSquads.BOMBER_BLAST_RADIUS_PX, CFSpecialSquads.BOMBER_BLAST_DAMAGE)
	if s.alive:
		apply_damage_to_soldier(s, 999.0, -1, -1, -1, "blast")
	_emit_event({"type": "bomber_detonation", "team": team, "pos": blast_pos, "unit": s.unit_id})

func _update_soldier_movement(s: CFSoldier, dt: float) -> void:
	if not s.is_effective():
		s.medic_moving = false
		return
	if s.trapped_timer > 0.0 or s.stun_timer > 0.0:
		s.medic_moving = false
		return
	# A medic peels off to reach a wounded man, then treats him where he lies.
	if s.is_medic:
		if s.aiding_target_id != -1:
			s.medic_moving = false
			return
		if s.medic_patient_id != -1:
			var patient: CFSoldier = soldiers[s.medic_patient_id]
			if patient.alive and patient.downed:
				var dist_p: float = s.pos.distance_to(patient.pos)
				if dist_p <= AID_RANGE:
					s.medic_moving = false
					s.moving = false
					s.burst_left = 0
					s.aim_target_id = -1
					s.area_fire_active = false
					s.aiding_target_id = patient.id
					s.treat_timer = AID_TIME
					s.treat_total = AID_TIME
					s.medic_patient_id = -1
					_medic_reset_motion(s)
					patient.being_aided_by = s.id
					_emit_event({"type": "aid_start", "pos": patient.pos, "team": patient.team, "medic": s.id, "patient": patient.id})
					_emit_event({"type": "radio_ack", "pos": s.pos, "team": s.team})
					return
				# Wait in place when the route is under open fire until smoke or cover clears it.
				if s.medic_waiting:
					s.medic_moving = false
					s.moving = false
					s.medic_wait_elapsed += dt
					if not s.in_cover or s.medic_wait_elapsed >= MEDIC_WAIT_MAX:
						# Do not freeze in the open or wait forever; hold only briefly in cover.
						s.medic_waiting = false
						s.medic_repath_timer = 0.0
						if s.medic_wait_elapsed >= MEDIC_WAIT_MAX:
							s.medic_wait_cooldown = 3.0
						return
					s.medic_wait_timer -= dt
					if s.medic_wait_timer <= 0.0:
						s.medic_wait_timer = 0.5
						if _medic_route_danger(s.team, s.medic_path, patient.pos) < MEDIC_WAIT_RESUME:
							s.medic_waiting = false
							s.medic_repath_timer = 0.0
					return
				s.medic_repath_timer -= dt
				if s.medic_path.is_empty() or s.medic_path_index >= s.medic_path.size() or s.medic_repath_timer <= 0.0 or s.medic_path_target.distance_to(patient.pos) > 12.0:
					s.medic_path = nav_inf.find_path(s.pos, patient.pos)
					if s.medic_path.is_empty():
						s.medic_path = PackedVector2Array([patient.pos])
					s.medic_path_index = 0
					s.medic_path_target = patient.pos
					s.medic_repath_timer = 0.9
					if s.in_cover and s.medic_wait_cooldown <= 0.0 and _medic_route_danger(s.team, s.medic_path, patient.pos) >= MEDIC_WAIT_DANGER:
						s.medic_waiting = true
						s.medic_wait_timer = 0.5
						s.medic_wait_elapsed = 0.0
						s.medic_moving = false
						s.moving = false
						return
				while s.medic_path_index < s.medic_path.size() and s.pos.distance_to(s.medic_path[s.medic_path_index]) < 6.0:
					s.medic_path_index += 1
				if s.medic_path_index >= s.medic_path.size():
					# Path ended outside aid range: re-path or sidestep around the obstacle.
					s.medic_repath_timer = 0.0
					s.stuck_time += dt
					if s.stuck_time >= MEDIC_STUCK_LIMIT:
						s.medic_stuck_total += s.stuck_time
						s.stuck_time = 0.0
						_medic_start_sidestep(s, patient.pos - s.pos, patient)
						if s.medic_stuck_total >= 2.4:
							_medic_blacklist(s, patient)
							return
					s.medic_moving = false
					return
				var wp: Vector2 = s.medic_path[s.medic_path_index]
				var to_p: Vector2 = wp - s.pos
				var dist_wp: float = to_p.length()
				var dir_p: Vector2 = to_p / maxf(dist_wp, 0.001)
				if s.medic_sidestep_timer > 0.0:
					s.medic_sidestep_timer -= dt
					dir_p = s.medic_sidestep_dir
				var mspd: float = 76.0
				if s.patched:
					mspd *= 0.82
				if s.suppress > 50.0:
					mspd *= 0.86
				var mstep: float = minf(dist_wp, mspd * dt)
				var np: Vector2 = _resolve_soldier_position(s.pos + dir_p * mstep, s)
				var moved: float = np.distance_to(s.pos)
				if moved < 0.15:
					s.stuck_time += dt
					if s.stuck_time >= MEDIC_STUCK_LIMIT:
						s.medic_stuck_total += s.stuck_time
						s.stuck_time = 0.0
						_medic_start_sidestep(s, dir_p, patient)
						s.medic_repath_timer = 0.0
						if s.medic_stuck_total >= 2.4:
							_medic_blacklist(s, patient)
							return
				else:
					s.stuck_time = 0.0
					s.medic_stuck_total = maxf(0.0, s.medic_stuck_total - dt * 0.6)
				s.pos = np
				if s.aim_target_id < 0:
					s.facing = lerp_angle(s.facing, dir_p.angle(), minf(1.0, dt * 10.0))
				s.medic_moving = true
				s.walk_phase += dt * 8.5
				s.step_timer -= dt
				if s.step_timer <= 0.0:
					s.step_timer = 0.27
					_add_effect({"type": "step_dust", "pos": s.pos - dir_p * 5.0 + Vector2(0, 4), "vel": Vector2(-dir_p.x * 4.0, -2.0), "life": 0.5, "max_life": 0.5, "radius": 3.5, "seed": _next_seed()})
				return
			if patient.being_aided_by == s.id:
				patient.being_aided_by = -1
			s.medic_patient_id = -1
			_medic_reset_motion(s)
		s.medic_moving = false
	if not s.moving:
		return
	if s.path.is_empty() or s.path_index >= s.path.size():
		s.moving = false
		return
	var spd: float = 84.0
	if s.stance == CF.Stance.PRONE:
		spd = 28.0
	elif s.stance == CF.Stance.CROUCH:
		spd = 52.0
	if s.suppress > 50.0:
		spd *= 0.86
	if s.patched:
		spd *= 0.82
	if s.morale < 24.0 and not unit_leader_effective(s.unit_id):
		spd *= 0.86
	if s.blind_timer > 0.0:
		spd *= 0.78
	spd *= _soldier_terrain_slow(s.pos)
	spd *= s.move_factor
	var wp: Vector2 = s.path[s.path_index]
	var to: Vector2 = wp - s.pos
	var dist: float = to.length()
	if dist < 5.0:
		s.path_index += 1
		if s.path_index >= s.path.size():
			s._arrive()
		return
	var dir: Vector2 = to / dist
	var step_len: float = minf(dist, spd * dt)
	var new_pos: Vector2 = _resolve_soldier_position(s.pos + dir * step_len, s)
	var moved: float = new_pos.distance_to(s.pos)
	if moved < 0.15:
		s.stuck_time += dt
		if s.stuck_time > 1.6:
			s.moving = false
			s.has_move_target = false
			return
	else:
		s.stuck_time = 0.0
	s.pos = new_pos
	if s.stairs_order != -1 and _try_stairs_toggle(s):
		s.moving = false
		s.has_move_target = false
		s.stuck_time = 0.0
		return
	s.walk_phase += dt * (spd / 9.5)
	# Face the direction of travel unless actively aiming at a target.
	if s.aim_target_id == -1:
		s.facing = lerp_angle(s.facing, dir.angle(), minf(1.0, dt * 10.0))
	s.step_timer -= dt
	if s.step_timer <= 0.0:
		s.step_timer = 0.24 if s.stance != CF.Stance.PRONE else 0.45
		_add_effect({"type": "step_dust", "pos": s.pos - dir * 5.0 + Vector2(0, 4), "vel": Vector2(-dir.x * 4.0, -2.0), "life": 0.55, "max_life": 0.55, "radius": 4.0, "seed": _next_seed()})
	if s.pos.distance_to(s.move_target) < 4.0 or s.path_index >= s.path.size():
		s._arrive()

# ---------------------------------------------------------------------------
# Phase 2: buildings, fires, occupants, dust, collapse, stairs and tank ramming
# ---------------------------------------------------------------------------

func _soldier_terrain_slow(pos: Vector2) -> float:
	var f: float = 1.0
	if battle_size >= CF.SIZE_GRAND and not _occ_grid.is_empty():
		var bkt: Variant = _occ_grid.get(Vector2i(int(floor(pos.x / OCC_CELL)), int(floor(pos.y / OCC_CELL))))
		if bkt is Array:
			for bi in (bkt as Array):
				var gb: CFBuilding = buildings[int(bi)]
				if (gb.rect as Rect2).has_point(pos):
					if gb.state >= CF.BuildingState.GROUND_CLEARED:
						f = minf(f, 0.62)
					elif gb.state >= CF.BuildingState.RUINED:
						f = minf(f, 0.72)
					for br in gb.breaches:
						if (br["pos"] as Vector2).distance_to(pos) <= 26.0:
							f = minf(f, 0.80)
	else:
		for b in buildings:
			if (b.rect as Rect2).has_point(pos):
				if b.state >= CF.BuildingState.GROUND_CLEARED:
					f = minf(f, 0.62)
				elif b.state >= CF.BuildingState.RUINED:
					f = minf(f, 0.72)
				for br in b.breaches:
					if (br["pos"] as Vector2).distance_to(pos) <= 26.0:
						f = minf(f, 0.80)
	if battle_size >= CF.SIZE_GRAND:
		_ensure_move_cache()
		var rbkt: Variant = _cover_near_grid.get(_spot_cell(pos))
		if rbkt is Array:
			for c in (rbkt as Array):
				if bool(c["crushed"]) or String(c["kind"]) != "rubble":
					continue
				if (c["rect"] as Rect2).grow(2.0).has_point(pos):
					f = minf(f, 0.72)
		return f
	for c in covers:
		if String(c["kind"]) == "rubble" and not bool(c["crushed"]):
			if (c["rect"] as Rect2).grow(2.0).has_point(pos):
				f = minf(f, 0.72)
	return f

func _try_stairs_toggle(s: CFSoldier) -> bool:
	if s.stairs_order == -1:
		return false
	for b in buildings:
		if b.stairs.is_empty():
			continue
		if s.pos.distance_to(b.stairs["pos"]) <= 34.0:
			var target: int = clampi(s.stairs_order, 0, 1)
			if s.floor_level == target:
				s.stairs_order = -1
				return false
			s.floor_level = target
			s.stairs_order = -1
			s.assigned_spot = -1
			s.in_cover = false
			s.has_move_target = false
			s.moving = false
			s.path = PackedVector2Array()
			s.path_index = 0
			s.stuck_time = 0.0
			_emit_event({"type": "stairs", "pos": s.pos, "soldier": s.id, "floor": target})
			return true
	return false

## Order the squad to the stairs and change floor (ground <-> upper).
func order_stairs(unit_id: int) -> bool:
	if unit_id < 0 or unit_id >= units.size():
		return false
	var unit: Dictionary = units[unit_id]
	if unit["kind"] != "infantry" or not unit_is_alive(unit_id):
		return false
	var host: CFBuilding = null
	var stairs_pos: Vector2 = Vector2.ZERO
	for b in buildings:
		if not b.stairs.is_empty() and b.rect.grow(10.0).has_point(unit_effective_centroid(unit_id)):
			host = b
			stairs_pos = b.stairs["pos"]
			break
	if host == null:
		return false
	var living: Array = []
	for mid in unit["member_ids"]:
		var s: CFSoldier = soldiers[mid]
		if s.is_effective() and s.trapped_timer <= 0.0:
			living.append(s)
	if living.is_empty():
		return false
	var target_floor: int = 0 if living[0].floor_level == 1 else 1
	var any: bool = false
	for i in range(living.size()):
		var s2: CFSoldier = living[i]
		if s2.floor_level == target_floor:
			continue
		any = true
		_release_soldier_cover(s2)
		s2.fleeing_fire = false
		s2.stairs_order = target_floor
		var off: Vector2 = Vector2(float(i % 2) * 6.0 - 3.0, float(i / 2) * 5.0 - 5.0)
		s2.move_target = stairs_pos + off
		s2.path = nav_inf.find_path(s2.pos, s2.move_target)
		if s2.path.size() == 0:
			s2.path = PackedVector2Array([stairs_pos])
		s2.path_index = 0
		s2.has_move_target = true
		s2.moving = true
		s2.stuck_time = 0.0
	if any:
		unit["has_order"] = false
		unit["holding"] = false
		_emit_event({"type": "stairs_order", "pos": stairs_pos, "team": int(unit["team"]), "unit": unit_id, "floor": target_floor})
	return any

func _building_index(b: CFBuilding) -> int:
	return buildings.find(b)

func _building_at_point(pos: Vector2, margin: float = 14.0) -> CFBuilding:
	var best: CFBuilding = null
	var best_d: float = margin
	for b in buildings:
		var d: float = CFGeo.dist_to_rect(pos, (b.rect as Rect2))
		if (b.rect as Rect2).has_point(pos):
			d = -1.0
		if d <= best_d:
			best_d = d
			best = b
	return best

func _soldiers_in_building(b: CFBuilding, only_effective: bool = false) -> Array:
	var out: Array = []
	for s in soldiers:
		if not s.alive or s.surrendered:
			continue
		if only_effective and not s.is_effective():
			continue
		if b.room_at(s.pos, clampi(s.floor_level, 0, 1)) >= 0:
			out.append(s)
	return out

const OCC_CELL: float = 256.0
var _occ_grid: Dictionary = {}
var _occ_sig: PackedInt32Array = PackedInt32Array()

func _build_occ_grid() -> void:
	_occ_grid.clear()
	for bi in range(buildings.size()):
		var r: Rect2 = (buildings[bi] as CFBuilding).rect.grow(60.0)
		var x0: int = int(floor(r.position.x / OCC_CELL))
		var x1: int = int(floor(r.end.x / OCC_CELL))
		var y0: int = int(floor(r.position.y / OCC_CELL))
		var y1: int = int(floor(r.end.y / OCC_CELL))
		for cy in range(y0, y1 + 1):
			for cx in range(x0, x1 + 1):
				var key: Vector2i = Vector2i(cx, cy)
				if not _occ_grid.has(key):
					_occ_grid[key] = []
				(_occ_grid[key] as Array).append(bi)

var _occ_active: Array[int] = []

func _refresh_building_occupancy_grand() -> void:
	var acc: Dictionary = {}
	for s in soldiers:
		if not s.alive:
			continue
		var fl: int = clampi(s.floor_level, 0, 1)
		var bucket: Variant = _occ_grid.get(Vector2i(int(floor(s.pos.x / OCC_CELL)), int(floor(s.pos.y / OCC_CELL))))
		if not (bucket is Array):
			continue
		for bi_v in (bucket as Array):
			var bi: int = int(bi_v)
			var bg: CFBuilding = buildings[bi]
			if not (bg.rect as Rect2).has_point(s.pos):
				continue
			var rig: int = bg.room_at(s.pos, fl)
			if rig < 0:
				continue
			var rec: Variant = acc.get(bi)
			if rec == null:
				rec = [0, 0, {}]
				acc[bi] = rec
			if fl == 0:
				(rec as Array)[0] = int((rec as Array)[0]) + 1
			else:
				(rec as Array)[1] = int((rec as Array)[1]) + 1
			((rec as Array)[2] as Dictionary)[rig] = true
	if not _occ_active.is_empty():
		var keep: Array[int] = []
		for bi_a in _occ_active:
			if acc.has(bi_a):
				keep.append(bi_a)
			else:
				(buildings[bi_a] as CFBuilding).set_occupancy(0, 0, {})
		_occ_active = keep
	for bi_k in acc.keys():
		var bi2: int = int(bi_k)
		if not _occ_active.has(bi2):
			_occ_active.append(bi2)
		var rec2: Array = acc[bi_k]
		(buildings[bi2] as CFBuilding).set_occupancy(int(rec2[0]), int(rec2[1]), rec2[2])

func _refresh_building_occupancy() -> void:
	if map_id == CFMaps.GRAND_ID and not _occ_grid.is_empty():
		_refresh_building_occupancy_grand()
		return
	var nb: int = buildings.size()
	if nb == 0:
		return
	var c0: Array[int] = []
	var c1: Array[int] = []
	var rd: Array = []
	c0.resize(nb)
	c1.resize(nb)
	rd.resize(nb)
	for bi in range(nb):
		c0[bi] = 0
		c1[bi] = 0
		rd[bi] = null
	var grand_fast: bool = map_id == CFMaps.GRAND_ID and not _occ_grid.is_empty()
	for s in soldiers:
		if not s.alive:
			continue
		var fl: int = clampi(s.floor_level, 0, 1)
		if grand_fast:
			var bucket: Variant = _occ_grid.get(Vector2i(int(floor(s.pos.x / OCC_CELL)), int(floor(s.pos.y / OCC_CELL))))
			if not (bucket is Array):
				continue
			for bi in (bucket as Array):
				var bg: CFBuilding = buildings[int(bi)]
				if not (bg.rect as Rect2).has_point(s.pos):
					continue
				var rig: int = bg.room_at(s.pos, fl)
				if rig >= 0:
					if fl == 0:
						c0[int(bi)] += 1
					else:
						c1[int(bi)] += 1
					if rd[int(bi)] == null:
						rd[int(bi)] = {}
					(rd[int(bi)] as Dictionary)[rig] = true
			continue
		for bi in range(nb):
			var b: CFBuilding = buildings[bi]
			if not (b.rect as Rect2).has_point(s.pos):
				continue
			var ri: int = b.room_at(s.pos, fl)
			if ri >= 0:
				if fl == 0:
					c0[bi] += 1
				else:
					c1[bi] += 1
				if rd[bi] == null:
					rd[bi] = {}
				(rd[bi] as Dictionary)[ri] = true
	if grand_fast:
		if _occ_sig.size() != nb:
			_occ_sig.resize(nb)
			_occ_sig.fill(-1)
		for bi in range(nb):
			var rooms: Variant = rd[bi]
			var sig: int = c0[bi] | (c1[bi] << 10)
			if rooms != null:
				var rk: int = 0
				for rkey in (rooms as Dictionary).keys():
					rk |= 1 << (int(rkey) % 24)
				sig |= rk << 20
			if sig == _occ_sig[bi]:
				continue
			_occ_sig[bi] = sig
			(buildings[bi] as CFBuilding).set_occupancy(c0[bi], c1[bi], rooms if rooms != null else {})
		return
	for bi in range(nb):
		(buildings[bi] as CFBuilding).set_occupancy(c0[bi], c1[bi], rd[bi] if rd[bi] != null else {})

func _apply_dust_to_occupants(b: CFBuilding, duration: float = 3.5, hit_pos: Vector2 = Vector2.INF) -> int:
	var n: int = 0
	for s in _soldiers_in_building(b, false):
		s.blind_timer = maxf(s.blind_timer, duration)
		if s.is_effective():
			s.suppress = clampf(s.suppress + 26.0, 0.0, 100.0)
			s.morale = clampf(s.morale - 6.0, 0.0, 100.0)
			s.auto_prone_timer = maxf(s.auto_prone_timer, 2.2)
		n += 1
	if n > 0:
		_emit_event({"type": "dust", "pos": hit_pos if hit_pos != Vector2.INF else b.rect.position + b.rect.size * 0.5, "building": _building_index(b), "occupants": n})
	return n

func _collapse_occupants(b: CFBuilding, hit_pos: Vector2, _res: Dictionary = {}) -> int:
	var hit_room: int = b.room_of_point(hit_pos)
	var n: int = 0
	for s in _soldiers_in_building(b, false):
		if s.downed or s.surrendered:
			continue
		var ri: int = b.room_at(s.pos, clampi(s.floor_level, 0, 0))
		var same: bool = ri >= 0 and (ri % 5) == hit_room
		var walls_block: bool = b.wall_between(hit_pos, s.pos)
		var dmg: float = 10.0 if walls_block else (20.0 if same else 14.0)
		apply_damage_to_soldier(s, dmg, -1, -1, -1, "collapse")
		if not s.alive:
			continue
		n += 1
		s.blind_timer = maxf(s.blind_timer, 3.5)
		s.stun_timer = maxf(s.stun_timer, 2.0)
		if s.downed:
			continue
		s.suppress = clampf(s.suppress + 28.0, 0.0, 100.0)
		s.morale = clampf(s.morale - 8.0, 0.0, 100.0)
		s.auto_prone_timer = 3.0
		var badly: bool = s.health_frac() < 0.5
		var trap_time: float = 9.0 if badly else 2.0
		s.trapped_timer = maxf(s.trapped_timer, trap_time)
		s.trapped_total = s.trapped_timer
		s.trapped_kind = "bad" if badly else "crawl"
		s.moving = false
		s.has_move_target = false
		s.path = PackedVector2Array()
		s.path_index = 0
		s.stairs_order = -1
		s.aim_target_id = -1
		s.burst_left = 0
		_release_soldier_cover(s)
		_emit_event({"type": "trapped", "pos": s.pos, "team": s.team, "soldier": s.id, "kind": s.trapped_kind, "duration": trap_time})
	return n

func _try_spread_fire(b: CFBuilding, f: Dictionary):
	if b.fires.size() >= CFBuilding.FIRE_MAX_NODES:
		return
	var from_room: int = int(f.get("room", -1))
	var cands: Array = []
	for rm in b.rooms:
		if int(rm["floor"]) != 0:
			continue
		if int(rm["id"]) == from_room or b.burned_rooms.has(int(rm["id"])):
			continue
		var rr: Rect2 = rm["rect"]
		var pos: Vector2 = rr.position + rr.size * 0.5
		var too_close: bool = false
		for of in b.fires:
			if (of["pos"] as Vector2).distance_to(pos) < 42.0:
				too_close = true
				break
		for c in covers:
			if String(c["kind"]) == "rubble" and not bool(c["crushed"]) and b.rect.has_point((c["rect"] as Rect2).position):
				if CFGeo.dist_to_rect(pos, c["rect"]) < 26.0:
					too_close = true
					break
		if not too_close:
			cands.append(rm)
	if cands.is_empty():
		return
	var chosen: Dictionary = cands[rng.randi_range(0, cands.size() - 1)]
	var cr: Rect2 = chosen["rect"]
	var p: Vector2 = cr.position + Vector2(rng.randf_range(cr.size.x * 0.26, cr.size.x * 0.74), rng.randf_range(cr.size.y * 0.26, cr.size.y * 0.74))
	var nf: Dictionary = b.ignite_fire(p, 0)
	if not nf.is_empty():
		_fire_epoch += 1
		_invalidate_los()
		_emit_event({"type": "fire_spread", "pos": p, "building": _building_index(b)})

func _building_exits(b: CFBuilding) -> Array:
	var out: Array = []
	for d in b.doors:
		if not bool(d["outer"]):
			continue
		var side: int = int(d["wall_side"])
		var p: Vector2 = d["pos"]
		var nrm: Vector2 = Vector2.ZERO
		match side:
			CFBuilding.WALL_N: nrm = Vector2(0, -1)
			CFBuilding.WALL_E: nrm = Vector2(1, 0)
			CFBuilding.WALL_S: nrm = Vector2(0, 1)
			CFBuilding.WALL_W: nrm = Vector2(-1, 0)
		out.append(p + nrm * 24.0)
	for br in b.breaches:
		if int(br["wall"]) < 0 or bool(br.get("inner", false)):
			continue
		var side2: int = int(br["wall"])
		var nrm2: Vector2 = Vector2.ZERO
		match side2:
			CFBuilding.WALL_N: nrm2 = Vector2(0, -1)
			CFBuilding.WALL_E: nrm2 = Vector2(1, 0)
			CFBuilding.WALL_S: nrm2 = Vector2(0, 1)
			CFBuilding.WALL_W: nrm2 = Vector2(-1, 0)
		out.append((br["pos"] as Vector2) + nrm2 * 26.0)
	return out

func _update_fire_occupants(b: CFBuilding, bi: int, dt: float) -> void:
	if b.fires.is_empty():
		return
	var exits: Array = _building_exits(b)
	for s in _soldiers_in_building(b, false):
		var fl: int = clampi(s.floor_level, 0, 1)
		var ri: int = b.room_at(s.pos, fl)
		if ri < 0:
			continue
		# Fire damage: close or same room burns harder, any room in a burning house smokes.
		var hurt: float = 1.5
		for f in b.fires:
			var d: float = s.pos.distance_to(f["pos"])
			var f_room: int = int(f.get("room", -1))
			if fl == 0 and (d <= 34.0 or f_room == ri):
				hurt = 4.4
				break
		if s.downed:
			hurt = minf(hurt, 2.2)
		s.fire_damage_tick += hurt * dt
		if s.fire_damage_tick >= 1.0:
			var amt: float = s.fire_damage_tick
			s.fire_damage_tick = 0.0
			apply_damage_to_soldier(s, amt, -1, 1 - s.team, -1, "fire")
			if not s.alive:
				continue
		# Panic exit unless pinned, trapped or stunned.
		if not s.is_effective() or s.trapped_timer > 0.0 or s.stun_timer > 0.0:
			continue
		if s.suppress >= 55.0 or s.force_prone or s.surrendered:
			continue
		if s.fleeing_fire and not s.has_move_target:
			# Reached the exit or stopped: if still indoors, issue a new exit next tick.
			s.fleeing_fire = false
		if s.fleeing_fire:
			continue
		_release_soldier_cover(s)
		s.aim_target_id = -1
		s.burst_left = 0
		s.area_fire_active = false
		s.stairs_order = -1
		var dest: Vector2 = Vector2.ZERO
		if fl == 1 and not b.stairs.is_empty():
			dest = b.stairs["pos"]
			s.stairs_order = 0
		else:
			var best_d: float = 1.0e9
			var best_e: Vector2 = Vector2.ZERO
			for e in exits:
				var de: float = s.pos.distance_to(e)
				if de < best_d:
					best_d = de
					best_e = e
			if best_d > 1.0e8:
				var c: Vector2 = b.rect.position + b.rect.size * 0.5
				dest = c + (s.pos - c).normalized() * (maxf(b.rect.size.x, b.rect.size.y) * 0.5 + 26.0)
			else:
				dest = best_e
		s.move_target = dest
		s.path = nav_inf.find_path(s.pos, dest)
		if s.path.size() == 0:
			s.path = PackedVector2Array([dest])
		s.path_index = 0
		s.has_move_target = true
		s.moving = true
		s.fleeing_fire = true
		s.stuck_time = 0.0
		_emit_event({"type": "fire_flee", "pos": s.pos, "team": s.team, "soldier": s.id, "building": bi})

func _on_state_changed(b: CFBuilding, old_state: int, hit_pos: Vector2) -> void:
	var bi: int = _building_index(b)
	if b.state == CF.BuildingState.PARTIALLY_COLLAPSED and old_state < CF.BuildingState.PARTIALLY_COLLAPSED:
		# The second hard hit in the same area tears open another nearby wall segment.
		var extra: Dictionary = {}
		var best_d: float = 42.0
		for p in b.parts:
			if String(p["kind"]) != "wall" or bool(p["breached"]):
				continue
			if bool(p["outer"]):
				continue
			var d: float = CFGeo.dist_to_rect(hit_pos, p["rect"])
			if d < best_d:
				best_d = d
				extra = p
		if not extra.is_empty():
			var br2: Dictionary = b._breach_wall_part(extra, hit_pos)
			if not br2.is_empty():
				b.integrity = maxf(6.0, b.integrity - 2.0)
				_add_rubble_for_breach(b, br2, b.state)
				_emit_event({"type": "breach", "pos": br2["pos"], "building": bi, "inner": true, "secondary": true})
				b._recompute_state()
	if b.state == CF.BuildingState.RUINED and old_state < CF.BuildingState.RUINED:
		_add_ruin_rubble(b)
		_collapse_occupants(b, hit_pos, {})
	_rebuild_nav(b.rect.grow(60.0), false)
	_invalidate_los()
	_emit_event({"type": "building_state", "state": b.state, "old_state": old_state, "pos": hit_pos, "building": bi, "name": b.display_name})

func _finish_ground_cleared(b: CFBuilding, bi: int) -> void:
	var c: Vector2 = b.rect.position + b.rect.size * 0.5
	b.apply_direct_ground_cleared()
	_add_ruin_rubble(b)
	_add_decal({"type": "scorch", "pos": c, "life": 999.0, "radius": 46.0})
	for i in range(10):
		var off: Vector2 = Vector2(rng.randf_range(-b.rect.size.x * 0.3, b.rect.size.x * 0.3), rng.randf_range(-b.rect.size.y * 0.3, b.rect.size.y * 0.3))
		_add_effect({"type": "dust", "pos": c + off, "vel": Vector2(rng.randf_range(-4.0, 4.0), rng.randf_range(-16.0, -4.0)), "life": rng.randf_range(2.2, 3.8), "max_life": 3.8, "radius": rng.randf_range(14.0, 24.0), "seed": _next_seed()})
	_rebuild_nav(b.rect.grow(60.0), false)
	_invalidate_los()
	_emit_event({"type": "ground_cleared", "pos": c, "building": bi, "name": b.display_name})
	_emit_event({"type": "building_state", "state": CF.BuildingState.GROUND_CLEARED, "old_state": CF.BuildingState.RUINED, "pos": c, "building": bi, "name": b.display_name})

func _update_buildings(dt: float) -> void:
	for bi in range(buildings.size()):
		var b: CFBuilding = buildings[bi]
		if b.state == CF.BuildingState.GROUND_CLEARED:
			continue
		if b.fires.is_empty():
			continue
		var drop: float = 0.0
		for f in b.fires:
			f["age"] = float(f["age"]) + dt
			f["life"] = float(f["life"]) - dt
			f["spread_timer"] = float(f["spread_timer"]) - dt
			if float(f["life"]) > 0.0:
				drop += CFBuilding.FIRE_STRUCT_DPS * dt
				if float(f["spread_timer"]) <= 0.0 and b.fires.size() < CFBuilding.FIRE_MAX_NODES:
					f["spread_timer"] = CFBuilding.FIRE_SPREAD_INTERVAL
					_try_spread_fire(b, f)
		var keep: Array = []
		var expired: bool = false
		for f in b.fires:
			if float(f["life"]) > 0.0:
				keep.append(f)
			else:
				expired = true
		if expired:
			b.fires = keep
			b.serial += 1
			_fire_epoch += 1
			_invalidate_los()
		if drop > 0.0 and b.state < CF.BuildingState.RUINED:
			var old_state: int = b.state
			b.integrity = maxf(6.0, b.integrity - drop)
			var hitp: Vector2 = b.fires[0]["pos"] if b.fires.size() > 0 else b.rect.position + b.rect.size * 0.5
			b._recompute_state()
			if b.state != old_state:
				_on_state_changed(b, old_state, hitp)
		elif b.fires.is_empty() and b.state == CF.BuildingState.RUINED:
			_finish_ground_cleared(b, bi)
			continue
		if b.fires.size() > 0:
			_update_fire_occupants(b, bi, dt)

# ---------------------------------------------------------------------------
# Wounds, medics, morale and resupply
# ---------------------------------------------------------------------------

func _medic_reset_motion(s: CFSoldier) -> void:
	s.medic_path = PackedVector2Array()
	s.medic_path_index = 0
	s.medic_path_target = Vector2.ZERO
	s.medic_repath_timer = 0.0
	s.medic_sidestep_timer = 0.0
	s.medic_sidestep_dir = Vector2.ZERO
	s.medic_wait_timer = 0.0
	s.medic_wait_elapsed = 0.0
	s.medic_wait_cooldown = 0.0
	s.medic_waiting = false
	s.medic_stuck_total = 0.0
	s.stuck_time = 0.0
	s.medic_moving = false

func _medic_clear_task(s: CFSoldier) -> void:
	if s.medic_patient_id != -1:
		var p: CFSoldier = soldiers[s.medic_patient_id]
		if p.being_aided_by == s.id and p.aiding_target_id == -1:
			p.being_aided_by = -1
		s.medic_patient_id = -1
	if s.aiding_target_id != -1:
		var p2: CFSoldier = soldiers[s.aiding_target_id]
		if p2.being_aided_by == s.id:
			p2.being_aided_by = -1
		s.aiding_target_id = -1
		s.treat_timer = 0.0
		s.treat_total = 0.0
	_medic_reset_motion(s)

func _medic_blacklist(s: CFSoldier, patient: CFSoldier) -> void:
	s.medic_blacklist_id = patient.id
	s.medic_blacklist_timer = MEDIC_BLACKLIST_TIME
	if patient.being_aided_by == s.id:
		patient.being_aided_by = -1
	s.medic_patient_id = -1
	_medic_reset_motion(s)

func _medic_start_sidestep(s: CFSoldier, dir: Vector2, patient: CFSoldier) -> void:
	if dir.length() < 0.01:
		dir = patient.pos - s.pos
	if dir.length() < 0.01:
		dir = Vector2.RIGHT
	dir = dir.normalized()
	var perp: Vector2 = Vector2(-dir.y, dir.x)
	var best_dir: Vector2 = perp
	var best_score: float = -1.0e9
	for sign_v in [1.0, -1.0]:
		var cand: Vector2 = perp * sign_v
		var probe: Vector2 = _resolve_soldier_position(s.pos + cand * 22.0, s)
		var moved: float = probe.distance_to(s.pos)
		var score: float = moved - probe.distance_to(patient.pos) * 0.05
		if score > best_score:
			best_score = score
			best_dir = cand
	s.medic_sidestep_dir = best_dir
	s.medic_sidestep_timer = 0.32
	s.medic_repath_timer = 0.0

## How much of a medic route is visible to effective enemy shooters (0 safe, 1 exposed).
func _medic_route_danger(team: int, path: PackedVector2Array, target_pos: Vector2) -> float:
	var samples: Array[Vector2] = []
	var n: int = path.size()
	if n == 0:
		samples.append(target_pos)
	else:
		if n <= 4:
			for i in range(n):
				samples.append(path[i])
		else:
			samples.append(path[0])
			samples.append(path[n / 3])
			samples.append(path[(n * 2) / 3])
			samples.append(path[n - 1])
		if samples[samples.size() - 1].distance_to(target_pos) > 4.0:
			samples.append(target_pos)
	var exposed: int = 0
	for p in samples:
		var seen: bool = false
		for e in soldiers:
			if not e.is_effective() or e.team == team:
				continue
			if e.pos.distance_squared_to(p) > 320.0 * 320.0:
				continue
			if has_los(e.pos, p, e.floor_level, 0):
				seen = true
				break
		if not seen:
			for v in vehicles:
				if not v.alive or v.team == team:
					continue
				if v.pos.distance_squared_to(p) > 360.0 * 360.0:
					continue
				if has_los(v.pos, p, 0, 0):
					seen = true
					break
		if seen:
			exposed += 1
	return float(exposed) / float(maxi(1, samples.size()))

func _medic_eval_casualty(s: CFSoldier, o: CFSoldier) -> Dictionary:
	var path: PackedVector2Array = nav_inf.find_path(s.pos, o.pos)
	if path.is_empty():
		path = PackedVector2Array([o.pos])
	var plen: float = 0.0
	var prev: Vector2 = s.pos
	for wp in path:
		plen += prev.distance_to(wp)
		prev = wp
	if plen > MEDIC_SEARCH * 1.5:
		return {}
	if prev.distance_to(o.pos) > AID_RANGE + 8.0 and s.pos.distance_to(o.pos) > AID_RANGE:
		return {}
	var danger: float = _medic_route_danger(s.team, path, o.pos)
	return {"patient": o, "path": path, "len": plen, "danger": danger, "score": plen + danger * 360.0}

func _assign_medics() -> void:
	for s in soldiers:
		if not s.is_medic:
			continue
		if s.medic_blacklist_timer <= 0.0 and s.medic_blacklist_id != -1:
			s.medic_blacklist_id = -1
		if not s.is_effective() or s.medkits_left <= 0:
			if s.medic_patient_id != -1 or s.aiding_target_id != -1:
				_medic_clear_task(s)
			continue
		if s.aiding_target_id != -1:
			var pt: CFSoldier = soldiers[s.aiding_target_id]
			if not pt.alive or not pt.downed:
				if pt.being_aided_by == s.id:
					pt.being_aided_by = -1
				s.aiding_target_id = -1
				s.treat_timer = 0.0
				s.treat_total = 0.0
			else:
				continue
		var cur: CFSoldier = null
		if s.medic_patient_id != -1:
			var cp: CFSoldier = soldiers[s.medic_patient_id]
			if cp.alive and cp.downed and cp.id != s.medic_blacklist_id and (cp.being_aided_by == -1 or cp.being_aided_by == s.id) and s.pos.distance_to(cp.pos) <= MEDIC_SEARCH * 1.5:
				cur = cp
			else:
				if cp.being_aided_by == s.id and cp.aiding_target_id == -1:
					cp.being_aided_by = -1
				s.medic_patient_id = -1
				_medic_reset_motion(s)
		var best: Dictionary = {}
		for o in soldiers:
			if o.team != s.team or not o.alive or not o.downed:
				continue
			if o.id == s.medic_blacklist_id:
				continue
			if o.being_aided_by != -1 and o.being_aided_by != s.id:
				continue
			var ev: Dictionary = _medic_eval_casualty(s, o)
			if ev.is_empty():
				continue
			if best.is_empty() or float(ev["score"]) < float(best["score"]):
				best = ev
		if best.is_empty():
			if cur != null:
				if cur.being_aided_by == s.id:
					cur.being_aided_by = -1
				s.medic_patient_id = -1
				_medic_reset_motion(s)
			continue
		var best_p: CFSoldier = best["patient"]
		if cur != null:
			if best_p.id == cur.id:
				cur.being_aided_by = s.id
				if not s.medic_waiting and s.in_cover and s.medic_wait_cooldown <= 0.0 and float(best["danger"]) >= MEDIC_WAIT_DANGER:
					s.medic_waiting = true
					s.medic_wait_timer = 0.5
					s.medic_wait_elapsed = 0.0
				continue
			var cur_ev: Dictionary = _medic_eval_casualty(s, cur)
			if cur_ev.is_empty() or float(best["score"]) + 35.0 >= float(cur_ev["score"]):
				cur.being_aided_by = s.id
				continue
			if cur.being_aided_by == s.id:
				cur.being_aided_by = -1
			s.medic_patient_id = -1
			_medic_reset_motion(s)
		s.medic_patient_id = best_p.id
		best_p.being_aided_by = s.id
		s.medic_path = best["path"]
		s.medic_path_index = 0
		s.medic_path_target = best_p.pos
		s.medic_repath_timer = 0.9
		s.medic_waiting = s.in_cover and s.medic_wait_cooldown <= 0.0 and float(best["danger"]) >= MEDIC_WAIT_DANGER
		s.medic_wait_timer = 0.5
		s.medic_wait_elapsed = 0.0
		s.medic_sidestep_timer = 0.0
		s.stuck_time = 0.0

func _update_soldier_status(s: CFSoldier, dt: float) -> void:
	if s.medic_wait_cooldown > 0.0:
		s.medic_wait_cooldown = maxf(0.0, s.medic_wait_cooldown - dt)
	if s.medic_blacklist_timer > 0.0:
		s.medic_blacklist_timer = maxf(0.0, s.medic_blacklist_timer - dt)
		if s.medic_blacklist_timer <= 0.0:
			s.medic_blacklist_id = -1
	s.shoot_anim_timer = maxf(0.0, s.shoot_anim_timer - dt)
	s.resupply_timer = maxf(0.0, s.resupply_timer - dt)
	s.blind_timer = maxf(0.0, s.blind_timer - dt)
	s.stun_timer = maxf(0.0, s.stun_timer - dt)
	if s.trapped_timer > 0.0:
		s.trapped_timer -= dt
		if s.trapped_kind == "bad":
			s.health = maxf(0.0, s.health - 1.15 * dt)
			if s.health <= 0.0:
				_kill_soldier(s, -1, 1 - s.team, -1, "collapse")
				return
		if s.trapped_timer <= 0.0:
			s.trapped_timer = 0.0
			s.trapped_kind = ""
			s.wounds += 1
			s.health = maxf(1.0, s.health - 2.0)
			s.stun_timer = minf(s.stun_timer, 0.6)
			s.suppress = maxf(0.0, s.suppress - 12.0)
			_emit_event({"type": "trapped_release", "pos": s.pos, "team": s.team, "soldier": s.id})
	if s.downed:
		s.bleed_timer = maxf(0.0, s.bleed_timer - dt)
		if s.bleed_timer <= 0.0:
			_kill_soldier(s, -1, 1 - s.team, -1, "bleedout")
		return
	if s.trapped_timer > 0.0 or s.stun_timer > 0.0:
		return
	if s.surrendered:
		return
	if s.aiding_target_id != -1:
		var p: CFSoldier = soldiers[s.aiding_target_id]
		if not p.alive or not p.downed or s.medkits_left <= 0:
			s.aiding_target_id = -1
			s.treat_timer = 0.0
		else:
			s.treat_timer -= dt
			if s.treat_timer <= 0.0:
				_finish_aid(s, p)
			return
	s.suppress = maxf(0.0, s.suppress - SUPPRESS_DECAY * dt)
	var fac: Dictionary = CFFactions.get_faction(s.faction)
	var leader_eff: bool = unit_leader_effective(s.unit_id)
	if s.suppress >= 55.0:
		var drain: float = float(fac["morale_drain"]) * (1.0 if leader_eff else 1.3)
		s.morale -= drain * dt
	elif s.suppress < 22.0 and s.morale < s.base_morale:
		var gain: float = 0.45
		if leader_eff:
			gain = 1.1 * float(fac["leader_aura"])
		if s.patched:
			gain *= 0.8
		s.morale = minf(s.base_morale, s.morale + gain * dt)
	var unit: Dictionary = units[s.unit_id]
	if s.suppress > 18.0 and unit_effective_count(s.unit_id) <= 2:
		var enemy_count: int = 0
		for e in soldiers:
			if e.is_effective() and e.team != s.team and e.spot_timer(s.team) > 0.001:
				enemy_count += 1
		if enemy_count >= 3:
			s.morale -= 0.8 * dt
	s.morale = clampf(s.morale, 0.0, 100.0)

func _finish_aid(medic: CFSoldier, p: CFSoldier) -> void:
	p.downed = false
	p.patched = true
	p.health = PATCHED_HEALTH
	p.bleed_timer = 0.0
	p.bleed_total = 0.0
	p.being_aided_by = -1
	p.morale = minf(100.0, p.morale + 26.0)
	p.suppress = maxf(0.0, p.suppress - 40.0)
	p.auto_prone_timer = 0.0
	p.aim_target_id = -1
	p.aim_timer = 0.0
	p.burst_left = 0
	p.stance = CF.Stance.CROUCH
	medic.aiding_target_id = -1
	medic.treat_timer = 0.0
	medic.treat_total = 0.0
	medic.medic_patient_id = -1
	medic.medic_blacklist_id = -1
	medic.medic_blacklist_timer = 0.0
	_medic_reset_motion(medic)
	medic.medkits_left = maxi(0, medic.medkits_left - 1)
	medic.morale = minf(100.0, medic.morale + 6.0)
	medic.aim_target_id = -1
	medic.aim_timer = 0.0
	stats[medic.team]["aid"] += 1
	aid_count += 1
	_emit_event({"type": "aid", "pos": p.pos, "team": p.team, "medic": medic.id, "patient": p.id, "name": p.display_name()})
	_emit_event({"type": "radio_ack", "pos": p.pos, "team": p.team})

func _update_supply_points(_dt: float) -> void:
	for sp in supply_points:
		if int(sp["pool"]) <= 0:
			continue
		var spos: Vector2 = sp["pos"]
		for s in soldiers:
			if not s.is_effective() or s.team != int(sp["team"]):
				continue
			if s.resupply_timer > 0.0:
				continue
			if s.pos.distance_to(spos) > SUPPLY_RADIUS:
				continue
			if not CFWeapons.has_weapon(s.weapon_id):
				continue
			var w: Dictionary = CFWeapons.get_weapon(s.weapon_id)
			if bool(w["rockets"]):
				continue
			if s.ammo_reserve >= s.reserve_max:
				continue
			var need: int = s.reserve_max - s.ammo_reserve
			var take: int = mini(need, maxi(1, int(round(float(s.mag_size) * RESUPPLY_MAG_FRACTION))))
			take = mini(take, int(sp["pool"]))
			if take <= 0:
				break
			s.ammo_reserve += take
			sp["pool"] = int(sp["pool"]) - take
			s.resupply_timer = RESUPPLY_INTERVAL
			stats[s.team]["resupply"] += 1
			resupply_count += 1
			_emit_event({"type": "resupply", "pos": s.pos, "team": s.team, "name": s.display_name(), "rounds": take})

## A body in sight raises the alarm for the squad that sees it. See CFBodyAlarm.
func _update_body_alarms() -> void:
	for s in soldiers:
		if not s.is_effective():
			continue
		var unit: Dictionary = units[s.unit_id]
		if String(unit["kind"]) != "infantry":
			continue
		if not ai_controls_team(int(unit["team"])) and not CFBodyAlarm.ALERT_PLAYER_SQUADS:
			continue
		if CFBodyAlarm.is_alert(time, float(unit["body_alert_until"])):
			continue
		var seen: Array = unit["body_seen_bodies"]
		for b in soldiers:
			if b.alive or b.death_time < 0.0:
				continue
			if b.id in seen:
				continue
			if not CFBodyAlarm.fresh(time - b.death_time):
				continue
			if not CFBodyAlarm.in_sight(s.pos.distance_to(b.death_pos)):
				continue
			if not has_los(s.pos, b.death_pos):
				continue
			_raise_body_alarm(int(unit["id"]), b)
			break

func _raise_body_alarm(unit_id: int, body: CFSoldier) -> void:
	var unit: Dictionary = units[unit_id]
	(unit["body_seen_bodies"] as Array).append(body.id)
	unit["body_alert_until"] = CFBodyAlarm.alert_until(time)
	unit["body_alert_pos"] = body.death_pos
	unit["ai_last_seen"] = body.death_pos
	unit["ai_last_seen_time"] = time
	_emit_event({"type": "body_alert", "pos": body.death_pos, "team": int(unit["team"]), "unit": unit_id, "body": body.id})

func _check_surrenders() -> void:
	var uids: Array[int] = [CF.UNIT_ALPHA, CF.UNIT_RED_CELL, CF.UNIT_HORNET]
	if battle_size >= CF.SIZE_GRAND:
		uids = []
		for uid_i in range(units.size()):
			var uu: Dictionary = units[uid_i]
			if String(uu["kind"]) == "infantry" and not (uu["member_ids"] as Array).is_empty():
				uids.append(uid_i)
	for uid in uids:
		var unit: Dictionary = units[uid]
		if unit["kind"] != "infantry" or bool(unit["surrendered"]):
			continue
		var eff: int = unit_effective_count(uid)
		if eff <= 0:
			continue
		var fac: Dictionary = CFFactions.get_faction(String(unit["faction"]))
		var thr: float = float(fac["surrender_morale"])
		var need_sup: float = float(fac["surrender_suppress"])
		var avg_m: float = unit_morale_avg(uid)
		var avg_s: float = unit_suppress_avg(uid)
		var leader_eff: bool = unit_leader_effective(uid)
		var should: bool = false
		if not leader_eff and avg_m <= thr and avg_s >= need_sup:
			should = true
		elif avg_m <= thr * 0.45:
			should = true
		elif eff == 1 and not leader_eff and avg_m <= thr + 10.0 and avg_s >= need_sup - 8.0:
			should = true
		if should:
			_surrender_unit(uid)
			if result != "":
				return

func _surrender_unit(unit_id: int) -> void:
	var unit: Dictionary = units[unit_id]
	if bool(unit["surrendered"]):
		return
	unit["surrendered"] = true
	unit["holding"] = false
	unit["suppress_timer"] = 0.0
	unit["suppress_target"] = Vector2.INF
	unit["resupplying"] = false
	_clear_area_fire(unit_id)
	var count: int = 0
	var center: Vector2 = Vector2.ZERO
	for mid in unit["member_ids"]:
		var s: CFSoldier = soldiers[mid]
		if not s.is_effective():
			continue
		_release_soldier_cover(s)
		s.surrendered = true
		s.surrendered_at = time
		s.moving = false
		s.has_move_target = false
		s.burst_left = 0
		s.reload_timer = 0.0
		s.area_fire_active = false
		s.aim_target_id = -1
		s.aim_timer = 0.0
		if s.is_medic:
			_medic_clear_task(s)
		s.medic_patient_id = -1
		s.aiding_target_id = -1
		s.treat_timer = 0.0
		if s.being_aided_by != -1:
			var medic: CFSoldier = soldiers[s.being_aided_by]
			if medic.aiding_target_id == s.id:
				medic.aiding_target_id = -1
				medic.treat_timer = 0.0
				medic.treat_total = 0.0
			_medic_reset_motion(medic)
			s.being_aided_by = -1
		s.in_cover = false
		s.suppress = maxf(0.0, s.suppress - 20.0)
		count += 1
		center += s.pos
		stats[s.team]["surrendered"] += 1
		stats[s.team]["casualties"] += 1
	if count > 0:
		center /= float(count)
		surrender_count += count
		_emit_event({"type": "surrender", "pos": center, "team": int(unit["team"]), "unit": unit_id, "count": count})
	# Surrender ends the battle at once, whatever other units or vehicles remain.
	_check_end()

func _release_soldier_cover(s: CFSoldier) -> void:
	if s.assigned_spot >= 0 and s.assigned_spot < cover_spots.size():
		var sp: Dictionary = cover_spots[s.assigned_spot]
		if int(sp["occupant"]) == s.id:
			sp["occupant"] = -1
	s.assigned_spot = -1
	s.in_cover = false

func _ensure_move_cache() -> void:
	var n_cov: int = covers.size()
	if _move_cache_count == n_cov and not _move_cover_grid.is_empty():
		return
	if _move_cover_grid.is_empty() or n_cov < _move_cache_count:
		_move_cover_grid.clear()
		_cover_near_grid.clear()
		_rubble_rects.clear()
		_move_cache_count = 0
	_move_cache_serial = cover_serial
	for i in range(_move_cache_count, n_cov):
		var c: Dictionary = covers[i]
		if bool(c["crushed"]):
			continue
		var r: Rect2 = c["rect"]
		if String(c["kind"]) == "rubble":
			_rubble_rects.append(r.grow(2.0))
		var nr: Rect2 = r.grow(20.0)
		var nx0: int = int(floor(nr.position.x / SPOT_GRID_CELL))
		var nx1: int = int(floor(nr.end.x / SPOT_GRID_CELL))
		var ny0: int = int(floor(nr.position.y / SPOT_GRID_CELL))
		var ny1: int = int(floor(nr.end.y / SPOT_GRID_CELL))
		for gy in range(ny0, ny1 + 1):
			for gx in range(nx0, nx1 + 1):
				var ngc: Vector2i = Vector2i(gx, gy)
				if not _cover_near_grid.has(ngc):
					_cover_near_grid[ngc] = []
				(_cover_near_grid[ngc] as Array).append(c)
		if not bool(c["blocks_move"]):
			continue
		var gr: Rect2 = r.grow(12.0)
		var x0: int = int(floor(gr.position.x / SPOT_GRID_CELL))
		var x1: int = int(floor(gr.end.x / SPOT_GRID_CELL))
		var y0: int = int(floor(gr.position.y / SPOT_GRID_CELL))
		var y1: int = int(floor(gr.end.y / SPOT_GRID_CELL))
		for gy in range(y0, y1 + 1):
			for gx in range(x0, x1 + 1):
				var gc: Vector2i = Vector2i(gx, gy)
				if not _move_cover_grid.has(gc):
					_move_cover_grid[gc] = []
				(_move_cover_grid[gc] as Array).append(c)
	_move_cache_count = n_cov

func _resolve_soldier_position(pos: Vector2, s: CFSoldier) -> Vector2:
	pos = clamp_world(pos, 14.0)
	if battle_size >= CF.SIZE_GRAND:
		_ensure_move_cache()
		for _mi in range(2):
			var bucket: Variant = _move_cover_grid.get(_spot_cell(pos))
			if not (bucket is Array):
				break
			var moved_c: bool = false
			for c in (bucket as Array):
				if bool(c["crushed"]) or not bool(c["blocks_move"]):
					continue
				if CFGeo.rect_circle_overlap(c["rect"], pos, 12.0):
					pos = CFGeo.resolve_circle_rect(pos, 7.0, c["rect"])
					moved_c = true
			if not moved_c:
				break
	else:
		for c in covers:
			if bool(c["crushed"]) or not bool(c["blocks_move"]):
				continue
			if CFGeo.rect_circle_overlap(c["rect"], pos, 12.0):
				pos = CFGeo.resolve_circle_rect(pos, 7.0, c["rect"])
	# Intact walls, windows, the core and large objects block movement. Doors and
	# breaches are open gaps, so men enter there and never cross an intact wall.
	if battle_size >= CF.SIZE_GRAND and not _occ_grid.is_empty():
		for _iter in range(2):
			var bc: Vector2i = Vector2i(int(floor(pos.x / OCC_CELL)), int(floor(pos.y / OCC_CELL)))
			var bkt: Variant = _occ_grid.get(bc)
			if bkt is Array:
				for bi in (bkt as Array):
					var gb: CFBuilding = buildings[int(bi)]
					if (gb.rect as Rect2).grow(14.0).has_point(pos):
						for r in gb.movement_blockers(clampi(s.floor_level, 0, 1)):
							if CFGeo.rect_circle_overlap(r, pos, 7.5):
								pos = CFGeo.resolve_circle_rect(pos, 7.0, r)
	else:
		for _iter in range(2):
			for b in buildings:
				if (b.rect as Rect2).grow(14.0).has_point(pos):
					for r in b.movement_blockers(clampi(s.floor_level, 0, 1)):
						if CFGeo.rect_circle_overlap(r, pos, 7.5):
							pos = CFGeo.resolve_circle_rect(pos, 7.0, r)
	# Do not walk through the tank.
	for v in vehicles:
		if not v.alive:
			continue
		var d: Vector2 = pos - v.pos
		var min_d: float = 14.0 + 7.0
		if d.length_squared() < min_d * min_d:
			var dl: float = d.length()
			if dl < 0.001:
				pos = v.pos + Vector2(min_d, 0)
			else:
				pos = v.pos + d / dl * min_d
	return clamp_world(pos, 14.0)

func _refresh_all_cover_and_stance(dt: float) -> void:
	for s in soldiers:
		if not s.alive:
			continue
		if s.auto_prone_timer > 0.0:
			s.auto_prone_timer = maxf(0.0, s.auto_prone_timer - dt)
		if not s.is_effective():
			continue
		_refresh_soldier_cover(s)
		var desired: int = CF.Stance.STAND
		if s.force_prone or s.auto_prone_timer > 0.0:
			desired = CF.Stance.PRONE
		elif s.in_cover and not s.moving:
			desired = CF.Stance.CROUCH
		s.stance = desired

func _spot_floor_ok(s: CFSoldier, sp: Dictionary) -> bool:
	return int(sp.get("floor", 0)) == s.floor_level

func _spot_usable(sp: Dictionary) -> bool:
	if bool(sp.get("interior", false)):
		return true
	var cid: int = int(sp["cover_id"])
	return cid < 0 or not bool(covers[cid]["crushed"])

func _refresh_soldier_cover(s: CFSoldier) -> void:
	var found: bool = false
	if s.assigned_spot >= 0 and s.assigned_spot < cover_spots.size():
		var sp: Dictionary = cover_spots[s.assigned_spot]
		if int(sp["occupant"]) == s.id and _spot_usable(sp) and _spot_floor_ok(s, sp):
			if s.pos.distance_to(sp["pos"]) <= 20.0:
				found = true
	if not found and not _spot_grid.is_empty():
		# Only check cover spots in the 3x3 cells around the soldier (big-map speed).
		var cc: Vector2i = _spot_cell(s.pos)
		var limit: float = 18.0 * 18.0
		for dy in range(-1, 2):
			if found:
				break
			for dx in range(-1, 2):
				if found:
					break
				var bucket: Variant = _spot_grid.get(Vector2i(cc.x + dx, cc.y + dy))
				if not (bucket is Array):
					continue
				for si in (bucket as Array):
					var sp: Dictionary = cover_spots[int(si)]
					if not _spot_floor_ok(s, sp) or not _spot_usable(sp):
						continue
					if s.pos.distance_squared_to(sp["pos"]) <= limit:
						found = true
						break
	s.in_cover = found

func _nearest_spot_for_soldier(s: CFSoldier) -> Dictionary:
	var best: Dictionary = {}
	var best_d: float = 1.0e9
	for sp in cover_spots:
		if not _spot_floor_ok(s, sp) or not _spot_usable(sp):
			continue
		var d: float = s.pos.distance_squared_to(sp["pos"])
		if d < best_d:
			best_d = d
			best = sp
	return best

## Same result as _nearest_spot_for_soldier for a soldier marked in_cover: a
## usable spot is within 20 px, so only the 3x3 cells around the soldier can
## hold the nearest one. Falls back to the full scan if none is found.
func _nearest_spot_for_covered_soldier(s: CFSoldier) -> Dictionary:
	if _spot_grid.is_empty():
		return _nearest_spot_for_soldier(s)
	var best: Dictionary = {}
	var best_d: float = 1.0e9
	var best_idx: int = 1 << 30
	var cc: Vector2i = _spot_cell(s.pos)
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var bucket: Variant = _spot_grid.get(Vector2i(cc.x + dx, cc.y + dy))
			if not (bucket is Array):
				continue
			for si in (bucket as Array):
				var sp: Dictionary = cover_spots[int(si)]
				if not _spot_floor_ok(s, sp) or not _spot_usable(sp):
					continue
				var d: float = s.pos.distance_squared_to(sp["pos"])
				if d < best_d or (d == best_d and int(si) < best_idx):
					best_d = d
					best = sp
					best_idx = int(si)
	if best.is_empty():
		return _nearest_spot_for_soldier(s)
	return best

func window_cover_factor(w: Dictionary) -> float:
	# Intact glass gives cover; a broken window leaves less cover there.
	return 0.85 if bool(w.get("broken", false)) else 0.55

func _has_cover_between(target_pos: Vector2, threat_pos: Vector2) -> bool:
	if battle_size >= CF.SIZE_GRAND:
		_ensure_move_cache()
		var seen_c: Dictionary = {}
		var seg: Vector2 = threat_pos - target_pos
		var seg_len: float = seg.length()
		var steps: int = maxi(1, int(ceil(seg_len / (SPOT_GRID_CELL * 0.5))))
		for si in range(steps + 1):
			var pt: Vector2 = target_pos + seg * (float(si) / float(steps))
			var cc: Vector2i = _spot_cell(pt)
			if not seen_c.has(cc):
				seen_c[cc] = true
				var bkt: Variant = _cover_near_grid.get(cc)
				if bkt is Array:
					for c in (bkt as Array):
						if bool(c["crushed"]):
							continue
						if CFGeo.seg_rect_intersects(target_pos, threat_pos, (c["rect"] as Rect2).grow(4.0)):
							return true
		var seen_b: Dictionary = {}
		var bsteps: int = maxi(1, int(ceil(seg_len / (OCC_CELL * 0.5))))
		for si in range(bsteps + 1):
			var pt2: Vector2 = target_pos + seg * (float(si) / float(bsteps))
			var bc: Vector2i = Vector2i(int(floor(pt2.x / OCC_CELL)), int(floor(pt2.y / OCC_CELL)))
			if seen_b.has(bc):
				continue
			seen_b[bc] = true
			var bbkt: Variant = _occ_grid.get(bc)
			if bbkt is Array:
				for bi in (bbkt as Array):
					if (buildings[int(bi)] as CFBuilding).wall_between(target_pos, threat_pos, false):
						return true
		return false
	for c in covers:
		if bool(c["crushed"]):
			continue
		if CFGeo.seg_rect_intersects(target_pos, threat_pos, (c["rect"] as Rect2).grow(4.0)):
			return true
	for b in buildings:
		if (b as CFBuilding).wall_between(target_pos, threat_pos, false):
			return true
	return false

## How exposed a soldier is to a shot or blast arriving from threat_pos. Lower is safer.
func get_exposure(s: CFSoldier, threat_pos: Vector2) -> float:
	var f: float = 1.0
	if s.stance == CF.Stance.CROUCH:
		f *= 0.86
	elif s.stance == CF.Stance.PRONE:
		f *= 0.64
	if s.in_cover:
		var sp: Dictionary = _nearest_spot_for_covered_soldier(s)
		if String(sp.get("kind", "")) == "window" and int(sp.get("window_id", -1)) >= 0 and int(sp.get("building_id", -1)) >= 0:
			var w: Dictionary = (buildings[int(sp["building_id"])] as CFBuilding).window_by_id(int(sp["window_id"]))
			f *= window_cover_factor(w)
		elif _has_cover_between(s.pos, threat_pos):
			f *= 0.60
		else:
			f *= 0.84
	return clampf(f, 0.24, 1.0)

func apply_suppression(s: CFSoldier, amount: float) -> void:
	if not s.is_effective():
		return
	s.suppress = clampf(s.suppress + amount, 0.0, 100.0)
	s.morale = clampf(s.morale - amount * 0.08, 0.0, 100.0)
	if s.suppress >= AUTO_PRONE_AT:
		s.auto_prone_timer = maxf(s.auto_prone_timer, 3.0)

func _update_vehicle_movement(v: CFVehicle, dt: float) -> void:
	v.muzzle_timer = maxf(0.0, v.muzzle_timer - dt)
	v.jolt_timer = maxf(0.0, v.jolt_timer - dt)
	v.module_flash_timer = maxf(0.0, v.module_flash_timer - dt)
	v.mine_reroute_cd = maxf(0.0, v.mine_reroute_cd - dt)
	if not v.alive:
		v.speed = 0.0
		v.engine_sound_running = false
		return
	# Ammo rack brew-up and burning damage.
	if v.brewing():
		v.brew_timer -= dt
		if int(tick) % 6 == 0:
			_add_effect({"type": "fire", "pos": v.pos + Vector2(rng.randf_range(-8.0, 8.0), rng.randf_range(-8.0, 8.0)), "vel": Vector2(0, -18.0), "life": 0.45, "max_life": 0.45, "radius": rng.randf_range(7.0, 12.0), "seed": _next_seed()})
		if v.brew_timer <= 0.0:
			brew_up_vehicle(v)
			return
	if v.burning:
		v.hp = maxf(0.0, v.hp - v.burn_dps * dt)
		v.smoke_timer -= dt
		if v.smoke_timer <= 0.0:
			v.smoke_timer = 0.16
			_add_effect({"type": "smoke", "pos": v.pos + Vector2(rng.randf_range(-9.0, 9.0), rng.randf_range(-9.0, 9.0)), "vel": Vector2(rng.randf_range(-5.0, 5.0), -16.0), "life": 1.8, "max_life": 1.8, "radius": rng.randf_range(9.0, 15.0), "seed": _next_seed()})
			_add_effect({"type": "fire", "pos": v.pos + Vector2(rng.randf_range(-6.0, 6.0), rng.randf_range(-6.0, 6.0)), "vel": Vector2(0, -20.0), "life": 0.4, "max_life": 0.4, "radius": rng.randf_range(6.0, 10.0), "seed": _next_seed()})
		if v.hp <= 0.0:
			_destroy_vehicle(v, null, "burned")
			return
	# Destroyed tracks or engine immobilize the hull. Turret can still fight.
	if v.is_immobilized():
		v.speed = move_toward(v.speed, 0.0, v.brake * 2.0 * dt)
		v.pivoting = false
		v.braking_turn = false
		v.steering = 0.0
		v.has_move_target = false
		v.engine_sound_running = false
		_update_vehicle_engine(v, dt, false)
		return
	v.one_track_stopped = v.track_damaged()
	v.crushing_timer = maxf(0.0, v.crushing_timer - dt)
	var moved: bool = false
	if v.has_move_target:
		if not mines.is_empty() and int(tick) % 15 == 0:
			_vehicle_avoid_known_mines(v)
		if v.path.is_empty() or v.path_index >= v.path.size():
			v.has_move_target = false
		else:
			var wp: Vector2 = v.path[v.path_index]
			var to: Vector2 = wp - v.pos
			var dist: float = to.length()
			if dist < 14.0:
				v.path_index += 1
				if v.path_index >= v.path.size():
					v.has_move_target = false
			else:
				var want_ang: float = to.angle()
				var slow_f: float = _tank_terrain_slow(v)
				v.slow_terrain = slow_f < 0.95
				if v.reverse_mode:
					# Slow reverse: rear leads, hull does not spin around.
					var rev_ang: float = wrapf(want_ang + PI, -PI, PI)
					var rdiff: float = CF.angle_diff(rev_ang, v.hull_facing)
					v.hull_facing = wrapf(v.hull_facing + clampf(rdiff, -0.7 * dt, 0.7 * dt), -PI, PI)
					if absf(rdiff) < 0.6:
						var rev_target: float = -v.max_speed * v.reverse_factor * slow_f
						v.speed = move_toward(v.speed, rev_target, v.accel * 0.65 * dt)
					else:
						v.speed = move_toward(v.speed, 0.0, v.brake * dt)
					var rdir: Vector2 = Vector2.from_angle(v.hull_facing)
					if absf(v.speed) > 0.1:
						v.pos = _resolve_tank_position(v.pos + rdir * v.speed * dt, v)
						moved = true
						_vehicle_move_feedback(v, dt, rdir, true)
				else:
					var diff: float = CF.angle_diff(want_ang, v.hull_facing)
					v.steering = clampf(diff, -1.0, 1.0)
					if v.one_track_stopped:
						# One track stopped: pivot the hull in place on the live track.
						v.pivoting = true
						v.braking_turn = false
						v.hull_facing = wrapf(v.hull_facing + clampf(diff, -v.pivot_rate * dt, v.pivot_rate * dt), -PI, PI)
						v.speed = move_toward(v.speed, 0.0, v.brake * dt)
						if int(tick) % 8 == 0:
							_add_decal({"type": "track", "pos": v.pos, "angle": v.hull_facing, "life": 999.0})
					else:
						v.pivoting = false
						v.hull_facing = wrapf(v.hull_facing + clampf(diff, -v.hull_turn_rate * dt, v.hull_turn_rate * dt), -PI, PI)
						v.braking_turn = absf(diff) > 0.6 and v.speed > 16.0
						if absf(diff) < 0.6:
							var target_speed: float = v.max_speed
							if v.crushing_timer > 0.0:
								target_speed *= 0.62
							target_speed *= slow_f
							v.speed = move_toward(v.speed, target_speed, v.accel * dt)
						else:
							v.speed = move_toward(v.speed, 16.0, v.brake * dt)
						var dir: Vector2 = Vector2.from_angle(v.hull_facing)
						if v.speed > 0.1:
							var new_pos: Vector2 = _resolve_tank_position(v.pos + dir * v.speed * dt, v)
							if new_pos.distance_to(v.pos) < 0.05 and v.speed > 10.0:
								v.stuck_time += dt
								if v.stuck_time > 1.5:
									v.has_move_target = false
									v.speed = 0.0
							else:
								v.stuck_time = 0.0
							v.pos = new_pos
							moved = true
						if v.kind == "mbt":
							_crush_covers_under_tank(v)
							_tank_ram_building(v, dt)
						if v.speed > 22.0:
							# Crush enemy infantry caught under the tracks.
							for s in soldiers:
								if s.is_effective() and s.team != v.team and s.pos.distance_to(v.pos) < v.radius * 0.82:
									apply_damage_to_soldier(s, 95.0, -1, v.team, v.unit_id, "tracked", v.id)
						if v.speed > 8.0:
							v.track_timer -= dt
							if v.track_timer <= 0.0:
								v.track_timer = 0.14
								var perp: Vector2 = Vector2(-dir.y, dir.x)
								var half_w: float = v.radius * 0.58
								_add_decal({"type": "track", "pos": v.pos - dir * (v.radius + 2.0) + perp * half_w, "angle": v.hull_facing, "life": 999.0})
								_add_decal({"type": "track", "pos": v.pos - dir * (v.radius + 2.0) - perp * half_w, "angle": v.hull_facing, "life": 999.0})
						if v.speed > 4.0:
							_vehicle_move_feedback(v, dt, dir, false)
					if v.path_index >= v.path.size() or v.pos.distance_to(v.move_target) < 16.0:
						v.has_move_target = false
						v.speed = 0.0
						v.reverse_mode = false
	if not v.has_move_target:
		v.speed = move_toward(v.speed, 0.0, v.brake * dt)
		v.reverse_mode = false
		v.braking_turn = false
		# Turn the hull in place toward the ordered facing.
		var fdiff: float = CF.angle_diff(v.final_facing, v.hull_facing)
		if absf(fdiff) > 0.02:
			var turn_rate: float = v.pivot_rate if v.one_track_stopped else v.hull_turn_rate
			v.hull_facing = wrapf(v.hull_facing + clampf(fdiff, -turn_rate * dt, turn_rate * dt), -PI, PI)
			v.pivoting = absf(v.speed) < 2.0
		else:
			v.pivoting = false
	_update_vehicle_engine(v, dt, moved)

func _vehicle_move_feedback(v: CFVehicle, dt: float, dir: Vector2, reversing: bool) -> void:
	# Exhaust puffs follow engine revs. Rubble and ruined floors shake the hull and kick dust.
	v.exhaust_timer -= dt
	if v.exhaust_timer <= 0.0 and v.rpm > 0.28:
		v.exhaust_timer = 0.16
		var pipe: Vector2 = v.pos - dir * (v.radius + 7.0) - Vector2(0, 6)
		_add_effect({"type": "exhaust", "pos": pipe, "vel": Vector2(-dir.x * 12.0 + rng.randf_range(-4.0, 4.0), -11.0 - dir.y * 8.0), "life": 1.2, "max_life": 1.2, "radius": 5.0 + v.rpm * 2.0, "seed": _next_seed()})
	if v.slow_terrain and absf(v.speed) > 8.0:
		if v.jolt_timer <= 0.0:
			v.jolt_timer = 0.36
			v.jolt_count += 1
			_emit_event({"type": "vehicle_jolt", "vehicle": v.id, "pos": v.pos, "kind": v.kind, "intensity": clampf(absf(v.speed) / 80.0, 0.35, 1.2), "team": v.team})
		v.dust_timer -= dt
		if v.dust_timer <= 0.0:
			v.dust_timer = 0.12
			var perp2: Vector2 = Vector2(-dir.y, dir.x)
			for side in [-1.0, 1.0]:
				_add_effect({"type": "dust", "pos": v.pos - dir * (v.radius - 2.0) + perp2 * (v.radius * 0.55) * side, "vel": Vector2(-dir.x * 18.0 + perp2.x * side * 8.0, -dir.y * 14.0 - 6.0), "life": 1.1, "max_life": 1.1, "radius": 9.0 + rng.randf_range(0.0, 5.0), "seed": _next_seed()})

func _update_vehicle_engine(v: CFVehicle, dt: float, moving: bool) -> void:
	var frac: float = clampf(absf(v.speed) / maxf(1.0, v.max_speed), 0.0, 1.0)
	if v.speed < -1.0 or v.reverse_mode:
		v.gear = -1
	elif v.pivoting:
		v.gear = 1
	elif not moving and absf(v.speed) < 2.0:
		v.gear = 0
	else:
		v.gear = clampi(1 + int(frac * 4.99), 1, 5)
	var target_rpm: float = 0.18
	if moving or v.pivoting:
		var in_gear: float = frac * 5.0 - float(maxi(1, v.gear) - 1)
		if v.gear < 0:
			in_gear = frac * 2.5
		target_rpm = clampf(0.28 + 0.62 * clampf(in_gear, 0.0, 1.0) + (0.22 if v.pivoting else 0.0), 0.2, 1.0)
	v.rpm = lerpf(v.rpm, target_rpm, clampf(dt * 5.0, 0.0, 1.0))
	v.engine_sound_running = moving or v.pivoting or v.rpm > 0.25
	v.engine_event_timer -= dt
	if v.engine_event_timer <= 0.0:
		v.engine_event_timer = 0.22
		_emit_event({"type": "vehicle_engine", "vehicle": v.id, "kind": v.kind, "team": v.team, "gear": v.gear, "rpm": v.rpm, "speed": v.speed, "moving": moving, "x": v.pos.x, "y": v.pos.y})

func _resolve_tank_position(pos: Vector2, v: CFVehicle) -> Vector2:
	pos = clamp_world(pos, 34.0)
	if battle_size >= CF.SIZE_GRAND:
		_ensure_move_cache()
		for _ti in range(2):
			var bkt: Variant = _move_cover_grid.get(_spot_cell(pos))
			if not (bkt is Array):
				break
			var moved_t: bool = false
			for c in (bkt as Array):
				if bool(c["crushed"]) or not bool(c["blocks_move"]):
					continue
				if bool(c["tank_crush"]):
					continue
				if CFGeo.rect_circle_overlap(c["rect"], pos, 26.0):
					pos = CFGeo.resolve_circle_rect(pos, 21.0, c["rect"])
					moved_t = true
			if not moved_t:
				break
	else:
		for c in covers:
			if bool(c["crushed"]) or not bool(c["blocks_move"]):
				continue
			if bool(c["tank_crush"]):
				continue
			if CFGeo.rect_circle_overlap(c["rect"], pos, 26.0):
				pos = CFGeo.resolve_circle_rect(pos, 21.0, c["rect"])
	# Buildings no longer stop the tank: it slows down and rams the wall instead.
	return clamp_world(pos, 34.0)

func _tank_terrain_slow(v: CFVehicle) -> float:
	var f: float = 1.0
	if v.ram_part_id != -1:
		f = minf(f, 0.34)
	if battle_size >= CF.SIZE_GRAND:
		_ensure_move_cache()
		var bkt: Variant = _occ_grid.get(Vector2i(int(floor(v.pos.x / OCC_CELL)), int(floor(v.pos.y / OCC_CELL))))
		if bkt is Array:
			for bi in (bkt as Array):
				var gb: CFBuilding = buildings[int(bi)]
				if (gb.rect as Rect2).grow(-4.0).has_point(v.pos):
					if gb.state == CF.BuildingState.GROUND_CLEARED:
						f = minf(f, 0.42)
					elif gb.state == CF.BuildingState.RUINED:
						f = minf(f, 0.48)
				for br in gb.breaches:
					if (br["pos"] as Vector2).distance_to(v.pos) <= 32.0:
						f = minf(f, 0.62)
		var tbkt: Variant = _cover_near_grid.get(_spot_cell(v.pos))
		if tbkt is Array:
			for c in (tbkt as Array):
				if bool(c["crushed"]) or String(c["kind"]) != "rubble":
					continue
				if CFGeo.rect_circle_overlap((c["rect"] as Rect2).grow(4.0), v.pos, 20.0):
					f = minf(f, 0.56)
	else:
		for b in buildings:
			if (b.rect as Rect2).grow(-4.0).has_point(v.pos):
				if b.state == CF.BuildingState.GROUND_CLEARED:
					f = minf(f, 0.42)
				elif b.state == CF.BuildingState.RUINED:
					f = minf(f, 0.48)
			for br in b.breaches:
				if (br["pos"] as Vector2).distance_to(v.pos) <= 32.0:
					f = minf(f, 0.62)
		for c in covers:
			if bool(c["crushed"]):
				continue
			if String(c["kind"]) == "rubble" and CFGeo.rect_circle_overlap((c["rect"] as Rect2).grow(4.0), v.pos, 20.0):
				f = minf(f, 0.56)
	# Known enemy minefields slow vehicles that drive close to them.
	for m in mines:
		if int(m["team"]) == v.team or not mine_visible_to(m, v.team):
			continue
		var mp: Vector2 = m["pos"]
		if mp.distance_to(v.pos) <= CFMines.MINE_SLOW_RADIUS:
			f = minf(f, CFMines.MINE_SLOW_FACTOR)
		elif v.has_move_target and v.path_index < v.path.size() and mp.distance_to(v.path[v.path_index]) <= CFMines.MINE_SLOW_RADIUS:
			f = minf(f, CFMines.MINE_SLOW_FACTOR)
	return f

## The tank pushes through a wall: slow, then breaches the wall part at its nose.
func _tank_ram_building(v: CFVehicle, dt: float) -> void:
	var dir: Vector2 = Vector2.from_angle(v.hull_facing)
	var probe: Vector2 = v.pos + dir * 20.0
	var hit_b: CFBuilding = null
	var hit_part: Dictionary = {}
	var best_d: float = 1.0e9
	var ram_candidates: Array = []
	if battle_size >= CF.SIZE_GRAND and not _occ_grid.is_empty():
		var rbkt: Variant = _occ_grid.get(Vector2i(int(floor(probe.x / OCC_CELL)), int(floor(probe.y / OCC_CELL))))
		if rbkt is Array:
			for bi in (rbkt as Array):
				ram_candidates.append(buildings[int(bi)])
	else:
		ram_candidates = buildings
	for b in ram_candidates:
		if b.state >= CF.BuildingState.RUINED or b.ground_cleared:
			continue
		if not (b.rect as Rect2).grow(18.0).has_point(probe):
			continue
		for p in b.tank_wall_blockers():
			var pr: Rect2 = p["rect"]
			if not CFGeo.rect_circle_overlap(pr.grow(3.0), probe, 19.0):
				continue
			var d: float = CFGeo.dist_to_rect(probe, pr)
			if d < best_d:
				best_d = d
				hit_b = b
				hit_part = p
	if hit_b == null or hit_part.is_empty():
		v.ram_timer = 0.0
		v.ram_part_id = -1
		return
	var pid: int = int(hit_part["id"])
	if v.ram_part_id != pid:
		v.ram_part_id = pid
		v.ram_timer = 0.0
		v.speed = minf(v.speed, v.max_speed * 0.38)
	v.ram_timer += dt
	if v.ram_timer < 0.32:
		return
	# Ram complete: breach the wall part at the nose and push rubble out.
	var old_state: int = hit_b.state
	var br: Dictionary = hit_b._breach_wall_part(hit_part, probe)
	hit_b.integrity = maxf(6.0, hit_b.integrity - 6.0)
	# Local damage to nearby parts.
	for p in hit_b.parts:
		if String(p["kind"]) == "window" and not bool(p["broken"]) and CFGeo.dist_to_rect(probe, p["rect"]) <= 30.0:
			p["broken"] = true
			p["breached"] = true
			p["hp"] = 0.0
			hit_b.broken_windows += 1
	hit_b._recompute_state()
	if not br.is_empty():
		_add_rubble_for_breach(hit_b, br, hit_b.state)
		_emit_event({"type": "breach", "pos": br["pos"], "building": _building_index(hit_b), "ram": true, "inner": not bool(hit_part["outer"])})
	for i in range(8):
		_add_effect({"type": "dust", "pos": probe + Vector2(rng.randf_range(-26.0, 26.0), rng.randf_range(-20.0, 20.0)), "vel": Vector2(rng.randf_range(-8.0, 8.0), rng.randf_range(-20.0, -4.0)), "life": rng.randf_range(1.8, 3.2), "max_life": 3.2, "radius": rng.randf_range(12.0, 22.0), "seed": _next_seed()})
	for i in range(6):
		var ang: float = rng.randf_range(0.0, TAU)
		_add_effect({"type": "debris", "pos": probe, "vel": Vector2(cos(ang), sin(ang)) * rng.randf_range(30.0, 80.0), "life": rng.randf_range(0.4, 0.9), "max_life": 0.9, "radius": rng.randf_range(3.0, 5.0), "seed": _next_seed()})
	v.speed *= 0.45
	v.crushing_timer = maxf(v.crushing_timer, 1.0)
	v.last_rammed_part = pid
	v.ram_timer = 0.0
	v.ram_part_id = -1
	if hit_b.state != old_state:
		_on_state_changed(hit_b, old_state, probe)
	else:
		_rebuild_nav(hit_b.rect.grow(50.0), false)
		_invalidate_los()
	_emit_event({"type": "crush", "pos": probe})

func _try_crush_cover(v: CFVehicle, probe: Vector2, c: Dictionary) -> bool:
	if bool(c["crushed"]) or not bool(c["tank_crush"]):
		return false
	if not bool(c["blocks_move"]):
		return false
	if not CFGeo.rect_circle_overlap((c["rect"] as Rect2).grow(4.0), probe, 20.0):
		return false
	c["crushed"] = true
	var cid: int = int(c["id"])
	for sp in cover_spots:
		if bool(sp.get("interior", false)):
			continue
		if int(sp["cover_id"]) == cid:
			var occ: int = int(sp["occupant"])
			if occ >= 0:
				var os: CFSoldier = soldiers[occ]
				if os.assigned_spot == int(sp["id"]):
					os.assigned_spot = -1
			sp["occupant"] = -1
	var r: Rect2 = c["rect"]
	var center: Vector2 = r.position + r.size * 0.5
	v.crushing_timer = 1.0
	v.speed *= 0.70
	_add_decal({"type": "crushed", "pos": center, "life": 999.0, "kind": String(c["kind"])})
	for i in range(4):
		_add_effect({"type": "debris", "pos": center + Vector2(rng.randf_range(-12.0, 12.0), rng.randf_range(-10.0, 10.0)), "vel": Vector2(rng.randf_range(-20.0, 20.0), rng.randf_range(-40.0, -10.0)), "life": 0.6, "max_life": 0.6, "radius": 4.0, "seed": _next_seed()})
	_emit_event({"type": "crush", "pos": center})
	return true

func _crush_covers_under_tank(v: CFVehicle) -> void:
	if v.speed < 8.0:
		return
	var dir: Vector2 = Vector2.from_angle(v.hull_facing)
	var probe: Vector2 = v.pos + dir * 12.0
	var changed: bool = false
	var reg: Rect2 = Rect2()
	if battle_size >= CF.SIZE_GRAND:
		_ensure_move_cache()
		var pc: Vector2i = _spot_cell(probe)
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var bkt: Variant = _move_cover_grid.get(Vector2i(pc.x + dx, pc.y + dy))
				if not (bkt is Array):
					continue
				for c in (bkt as Array):
					if _try_crush_cover(v, probe, c):
						changed = true
						var cr: Rect2 = (c["rect"] as Rect2).grow(30.0)
						reg = cr if not reg.has_area() else reg.merge(cr)
	else:
		for c in covers:
			if _try_crush_cover(v, probe, c):
				changed = true
	if changed:
		cover_serial += 1
		_rebuild_nav(reg, false)

# ---------------------------------------------------------------------------
# Soldier combat
# ---------------------------------------------------------------------------

func _start_reload(s: CFSoldier, w: Dictionary) -> void:
	s.reload_total = maxf(0.4, float(w.get("reload_time", 2.0)))
	s.reload_timer = s.reload_total
	s.aim_target_id = -1 if not s.area_fire_active else -3
	s.aim_timer = 0.0
	s.burst_left = 0
	_emit_event({"type": "reload", "pos": s.pos, "team": s.team, "weapon": s.weapon_id, "weapon_class": s.weapon_class(), "duration": s.reload_total})

func _try_close_throw(s: CFSoldier, unit: Dictionary, dt: float) -> void:
	s.throw_cooldown = maxf(0.0, s.throw_cooldown - dt)
	if CFWeapons.is_throwable(s.weapon_id) or not s.has_throwables():
		return
	if not s.in_cover or bool(unit.get("hold_fire", false)):
		return
	if s.throw_cooldown > 0.0:
		return
	var best_v: CFVehicle = null
	var best_d: float = 122.0
	for v in vehicles:
		if not v.alive or v.team == s.team:
			continue
		if not (v.light or v.open_top):
			continue
		if v.spot_timer(s.team) <= 0.001:
			continue
		var d: float = s.pos.distance_to(v.pos)
		if d > best_d:
			continue
		if not has_los(s.pos, v.pos, s.floor_level, 0):
			continue
		best_d = d
		best_v = v
	if best_v == null:
		return
	var use_molotov: bool = s.molotovs_left > 0 and (s.grenades_left <= 0 or best_v.open_top)
	if use_molotov and s.molotovs_left <= 0:
		use_molotov = false
	if not use_molotov and s.grenades_left <= 0:
		use_molotov = true
	var wid: String = "molotov" if use_molotov else "grenade"
	if use_molotov:
		s.molotovs_left -= 1
	else:
		s.grenades_left -= 1
	var w: Dictionary = CFWeapons.get_weapon(wid)
	var to: Vector2 = best_v.pos - s.pos
	var ang: float = to.angle() + deg_to_rad(rng.randf_range(-3.0, 3.0))
	var dir: Vector2 = Vector2.from_angle(ang)
	var proj: CFProjectile = _make_projectile(wid, s.team, s.pos + dir * 10.0, ang, float(w["speed"]), maxf(48.0, to.length() + 22.0), float(w["damage_min"]), float(w["damage_max"]), wid, s.id, s.unit_id, -1, false, 0.0)
	proj.target_pos = best_v.pos
	proj.has_target_pos = true
	s.throw_cooldown = 2.8
	s.throw_target_vehicle_id = best_v.id
	s.shots_fired += 1
	s.last_shot_time = time
	s.shoot_anim_timer = 0.25
	stats[s.team]["shots"] += 1
	_add_effect({"type": "muzzle", "pos": s.pos + dir * 12.0, "vel": Vector2.ZERO, "life": 0.1, "max_life": 0.1, "radius": 6.0, "angle": ang, "seed": _next_seed()})
	_emit_event({"type": "shot", "sound": "rpg", "low": true, "weapon": wid, "weapon_class": "throwable", "pos": s.pos, "team": s.team})

func _update_soldier_combat(s: CFSoldier, dt: float) -> void:
	s.muzzle_timer = maxf(0.0, s.muzzle_timer - dt)
	s.hit_flash = maxf(0.0, s.hit_flash - dt)
	if not s.is_effective():
		s.burst_left = 0
		s.reload_timer = 0.0
		s.area_fire_active = false
		return
	if s.is_bomber:
		# A bomber carries no weapon. He only walks and detonates.
		s.aim_target_id = -1
		s.aim_vehicle_id = -1
		s.burst_left = 0
		s.area_fire_active = false
		return
	s.fire_cooldown = maxf(0.0, s.fire_cooldown - dt)
	s.retarget_timer = maxf(0.0, s.retarget_timer - dt)
	var w: Dictionary = CFWeapons.get_weapon(s.weapon_id)
	var unit: Dictionary = units[s.unit_id]
	if s.reload_timer > 0.0:
		s.reload_timer -= dt
		if s.reload_timer <= 0.0:
			var need: int = s.mag_size - s.ammo_in_mag
			var take: int = mini(need, s.ammo_reserve)
			s.ammo_in_mag += take
			s.ammo_reserve -= take
			s.reload_timer = 0.0
			s.reload_total = 0.0
		return
	if s.aiding_target_id != -1:
		return
	# Moving resets a heavy weapon's setup. Standing still sets it up.
	if s.setup_needed > 0.0:
		if s.moving:
			s.setup_ready = false
			s.setup_timer = 0.0
			s.aim_timer = 0.0
			return
		if not s.setup_ready:
			s.setup_timer += dt
			s.aim_timer = 0.0
			if s.setup_timer < s.setup_needed:
				return
			s.setup_ready = true
			s.setup_timer = 0.0
	# Infantry in cover throw grenades or molotovs at close light vehicles.
	_try_close_throw(s, unit, dt)
	# Machine gunners under a SUPPRESS order fire at the ordered area.
	if s.area_fire_active:
		if float(unit["suppress_timer"]) <= 0.0 or s.weapon_class() != "lmg" or s.total_ammo() <= 0:
			s.area_fire_active = false
			if s.aim_target_id == -3:
				s.aim_target_id = -1
		else:
			if (unit["suppress_target"] as Vector2) != Vector2.INF:
				s.area_fire_base = unit["suppress_target"]
			s.aim_target_id = -3
			if s.burst_left > 0:
				s.burst_timer -= dt
				if s.burst_timer <= 0.0:
					_soldier_fire_one_shot(s, w)
					s.burst_left -= 1
					if s.burst_left > 0:
						s.burst_timer = float(w["burst_gap"])
					else:
						s.fire_cooldown = float(w["cooldown"])
						s.aim_timer = 0.0
				return
			if s.ammo_in_mag <= 0:
				if s.ammo_reserve > 0:
					_start_reload(s, w)
				return
			var jitter_pos: Vector2 = s.area_fire_base + Vector2(rng.randf_range(-16.0, 16.0), rng.randf_range(-16.0, 16.0))
			var ang0: float = (jitter_pos - s.pos).angle()
			s.facing = lerp_angle(s.facing, ang0, minf(1.0, dt * 8.0))
			s.aim_timer += dt
			var need0: float = float(w["aim_time"])
			if s.morale < 30.0:
				need0 *= 1.3
			if s.aim_timer >= need0 and s.fire_cooldown <= 0.0:
				s.aim_timer = 0.0
				s.area_fire_pos = s.area_fire_base + Vector2(rng.randf_range(-24.0, 24.0), rng.randf_range(-24.0, 24.0))
				_soldier_fire_one_shot(s, w)
				s.burst_left = int(w["burst"]) - 1
				if s.burst_left > 0:
					s.burst_timer = float(w["burst_gap"])
				else:
					s.fire_cooldown = float(w["cooldown"])
			return
	# Continue a burst already in progress.
	if s.burst_left > 0:
		s.burst_timer -= dt
		if s.burst_timer <= 0.0:
			if not _soldier_target_still_valid(s):
				s.burst_left = 0
				s.fire_cooldown = float(w["cooldown"])
				s.aim_timer = 0.0
				return
			_soldier_fire_one_shot(s, w)
			s.burst_left -= 1
			if s.burst_left > 0:
				s.burst_timer = float(w["burst_gap"])
			else:
				s.fire_cooldown = float(w["cooldown"])
				s.aim_timer = 0.0
		return
	if s.ammo_in_mag <= 0:
		if s.ammo_reserve > 0 and not bool(w["rockets"]):
			_start_reload(s, w)
		return
	if s.retarget_timer <= 0.0 or (s.aim_target_id == -1 and battle_size < CF.SIZE_GRAND):
		s.retarget_timer = 0.22
		var new_target: int = _pick_soldier_target(s, w)
		if new_target != s.aim_target_id:
			s.aim_target_id = new_target
			s.aim_timer = 0.0
	if s.aim_target_id == -1:
		s.aim_vehicle_id = -1
		s.aim_timer = maxf(0.0, s.aim_timer - dt * 1.5)
		return
	if bool(unit["hold_fire"]):
		s.aim_timer = maxf(0.0, s.aim_timer - dt)
		return
	var tpos: Vector2 = _soldier_target_pos(s)
	if tpos == Vector2.INF:
		s.aim_target_id = -1
		return
	var ang: float = (tpos - s.pos).angle()
	s.facing = lerp_angle(s.facing, ang, minf(1.0, dt * 11.0))
	if s.stance == CF.Stance.PRONE and s.assigned_spot >= 0:
		pass
	if absf(CF.angle_diff(ang, s.facing)) > 0.35 and s.weapon_id != "rpg":
		s.aim_timer = minf(s.aim_timer, float(w["aim_time"]) * 0.4)
	s.aim_timer += dt
	var aim_need: float = float(w["aim_time"])
	if s.morale < 30.0:
		aim_need *= 1.3
	if s.patched:
		aim_need *= 1.15
	if s.aim_timer >= aim_need and s.fire_cooldown <= 0.0:
		s.aim_timer = aim_need
		_soldier_fire_one_shot(s, w)
		s.burst_left = int(w["burst"]) - 1
		if s.burst_left > 0:
			s.burst_timer = float(w["burst_gap"])
		else:
			s.fire_cooldown = float(w["cooldown"])
			s.aim_timer = 0.0

func _pick_soldier_target(s: CFSoldier, w: Dictionary) -> int:
	var wclass: String = String(w["class"])
	var is_at: bool = CFWeapons.is_anti_vehicle(s.weapon_id)
	var is_throw: bool = CFWeapons.is_throwable(s.weapon_id)
	if is_at or is_throw:
		var best_v: int = -1
		var best_d: float = 1.0e20
		for v in vehicles:
			if not v.alive or v.team == s.team:
				continue
			if is_throw and not (v.light or v.open_top):
				continue
			if v.spot_timer(s.team) <= 0.001:
				continue
			var d: float = s.pos.distance_to(v.pos)
			if d > float(w["range"]) or d < 30.0:
				continue
			if not has_los(s.pos, v.pos, s.floor_level, 0):
				continue
			# Hidden, patient gunners wait until the target is in range and visible.
			if d < best_d:
				best_d = d
				best_v = v.id
		if best_v >= 0:
			s.aim_vehicle_id = best_v
			return -2
		if is_throw or s.weapon_id == "atgm":
			return -1
	var best_id: int = -1
	var best_score: float = 1.0e20
	var wrange: float = float(w["range"])
	for e in soldiers:
		if not e.is_effective() or e.team == s.team:
			continue
		if e.spot_timer(s.team) <= 0.001:
			continue
		var dist: float = s.pos.distance_to(e.pos)
		if dist > wrange:
			continue
		if (wclass == "launcher" or wclass == "atgm") and dist < 55.0:
			continue
		if not has_los(s.pos, e.pos, s.floor_level, e.floor_level):
			continue
		var score: float = dist
		if e.aim_target_id == s.id:
			score -= 25.0
		if e.is_leader:
			score -= 28.0
		elif e.is_medic:
			score -= 8.0
		if e.weapon_class() == "lmg":
			score -= 18.0
		if e.moving:
			score += 12.0
		if e.patched:
			score += 16.0
		if wclass == "lmg" or wclass == "launcher":
			var cluster: int = 0
			for o in soldiers:
				if o.is_effective() and o.team == e.team and o.spot_timer(s.team) > 0.001 and o.pos.distance_to(e.pos) <= 70.0:
					cluster += 1
			score -= float(cluster) * 15.0
		if s.weapon_class() == "dmr" and (e.is_leader or e.weapon_class() == "lmg"):
			score -= 22.0
		if score < best_score:
			best_score = score
			best_id = e.id
	return best_id

func _soldier_target_still_valid(s: CFSoldier) -> bool:
	if s.aim_target_id == -3:
		return s.area_fire_active
	if s.aim_target_id == -2:
		if vehicles.is_empty():
			return false
		var tank: CFVehicle = vehicles[clampi(s.aim_vehicle_id, 0, vehicles.size() - 1)]
		if s.aim_vehicle_id < 0 or s.aim_vehicle_id >= vehicles.size():
			tank = vehicles[0]
		if not tank.alive or tank.spot_timer(s.team) <= 0.001:
			return false
		return has_los(s.pos, tank.pos, s.floor_level, 0)
	if s.aim_target_id < 0 or s.aim_target_id >= soldiers.size():
		return false
	var e: CFSoldier = soldiers[s.aim_target_id]
	if not e.is_effective() or e.spot_timer(s.team) <= 0.001:
		return false
	return has_los(s.pos, e.pos, s.floor_level, e.floor_level)

func _soldier_target_pos(s: CFSoldier) -> Vector2:
	if s.aim_target_id == -3:
		return s.area_fire_pos
	if s.aim_target_id == -2:
		if vehicles.is_empty():
			return Vector2.INF
		var av: CFVehicle = vehicles[0]
		if s.aim_vehicle_id >= 0 and s.aim_vehicle_id < vehicles.size():
			av = vehicles[s.aim_vehicle_id]
		if not av.alive:
			return Vector2.INF
		return av.pos
	if s.aim_target_id < 0 or s.aim_target_id >= soldiers.size():
		return Vector2.INF
	var e: CFSoldier = soldiers[s.aim_target_id]
	if not e.is_effective():
		return Vector2.INF
	return e.pos

func _soldier_fire_one_shot(s: CFSoldier, w: Dictionary) -> void:
	if s.ammo_in_mag <= 0:
		s.burst_left = 0
		return
	var tpos: Vector2 = _soldier_target_pos(s)
	if tpos == Vector2.INF:
		s.burst_left = 0
		return
	var to: Vector2 = tpos - s.pos
	var base_ang: float = to.angle()
	s.facing = base_ang
	var spread: float = float(w["spread"])
	if s.moving or s.medic_moving:
		spread += 2.0
	if s.suppress > 30.0:
		spread += 1.6
	if s.morale < 30.0:
		spread += 1.4
	if s.patched:
		spread += 0.8
	if s.stance == CF.Stance.PRONE:
		spread -= 0.5
	elif s.stance == CF.Stance.CROUCH:
		spread -= 0.25
	var at_shot: bool = CFWeapons.is_anti_vehicle(s.weapon_id) or CFWeapons.is_throwable(s.weapon_id)
	if s.weapon_id == "rpg":
		spread += clampf(to.length() / 320.0, 0.0, 0.8)
	elif at_shot:
		var tv_moving: bool = false
		if s.aim_vehicle_id >= 0 and s.aim_vehicle_id < vehicles.size():
			tv_moving = absf(vehicles[s.aim_vehicle_id].speed) > 15.0
		spread += (1.0 - CFWeapons.hit_chance(s.weapon_id, to.length(), s.moving or s.medic_moving, tv_moving)) * 8.0
	else:
		# Range error: small-arms fire gets much less accurate past close quarters.
		spread += clampf((to.length() - 110.0) / 70.0, 0.0, 4.0)
	if s.aim_target_id == -3:
		spread += 1.2
	spread = maxf(0.5, spread)
	var ang: float = base_ang + deg_to_rad(rng.randf_range(-spread, spread))
	# Aim quality: only some shots are well aimed. The rest scatter wide.
	# This keeps close fights from ending in the first few seconds.
	if not at_shot and s.weapon_id != "rpg":
		var acc: float = 0.52
		match String(w["class"]):
			"dmr": acc = 0.85
			"rifle": acc = 0.52
			"smg": acc = 0.48
			"lmg": acc = 0.42
		if s.moving or s.medic_moving:
			acc *= 0.55
		if s.suppress > 25.0:
			acc *= 0.60
		if s.morale < 35.0:
			acc *= 0.75
		if s.patched:
			acc *= 0.80
		if s.stance == CF.Stance.PRONE:
			acc *= 1.15
		elif s.stance == CF.Stance.CROUCH:
			acc *= 1.08
		if to.length() > 240.0:
			acc *= 0.80
		if s.aim_target_id == -3:
			acc *= 0.35
		acc = minf(0.98, acc * s.accuracy_factor)
		if rng.randf() > acc:
			ang += deg_to_rad(rng.randf_range(14.0, 36.0) * (1.0 if rng.randf() < 0.5 else -1.0))
	var dir: Vector2 = Vector2.from_angle(ang)
	s.ammo_in_mag -= 1
	s.shots_fired += 1
	s.last_shot_time = time
	s.muzzle_timer = 0.07
	s.shoot_anim_timer = 0.16
	stats[s.team]["shots"] += 1
	var sound: String = String(w["sound"])
	if at_shot:
		var wkind: String = String(w["kind"])
		var throw_shot: bool = CFWeapons.is_throwable(s.weapon_id)
		var origin_at: Vector2 = s.pos + dir * 12.0
		var proj: CFProjectile = _make_projectile(wkind, s.team, origin_at, ang, float(w["speed"]), float(w["range"]), float(w["damage_min"]), float(w["damage_max"]), s.weapon_id, s.id, s.unit_id, -1, false, 0.0)
		proj.arming_px = CFCtLauncherStats.arming_px(s.weapon_id)
		if wkind == "atgm":
			proj.target_vehicle_id = s.aim_vehicle_id if s.aim_vehicle_id >= 0 else 0
			proj.target_pos = tpos
			proj.has_target_pos = true
			proj.homing = true
			proj.top_attack = true
			proj.fire_and_forget = true
		elif throw_shot:
			proj.target_pos = tpos
			proj.has_target_pos = true
		if throw_shot:
			_add_effect({"type": "muzzle", "pos": origin_at, "vel": Vector2.ZERO, "life": 0.1, "max_life": 0.1, "radius": 6.0, "angle": ang, "seed": _next_seed()})
		else:
			_add_effect({"type": "muzzle", "pos": s.pos + dir * 16.0, "vel": Vector2.ZERO, "life": 0.12, "max_life": 0.12, "radius": 10.0, "angle": ang, "seed": _next_seed()})
			_add_effect({"type": "backblast", "pos": s.pos - dir * 12.0, "vel": Vector2(-dir.x * 35.0, -dir.y * 35.0), "life": 0.5, "max_life": 0.5, "radius": 8.0, "seed": _next_seed()})
		_emit_event({"type": "shot", "sound": sound, "low": throw_shot, "weapon": s.weapon_id, "weapon_class": s.weapon_class(), "pos": s.pos, "team": s.team})
		# Heavy launchers need to set up again before the next shot.
		if s.setup_needed > 0.0:
			s.setup_ready = false
			s.setup_timer = 0.0
		return
	else:
		var origin: Vector2 = s.pos + dir * 11.0
		_make_projectile("bullet", s.team, origin, ang, float(w["speed"]), float(w["range"]), float(w["damage_min"]), float(w["damage_max"]), s.weapon_id, s.id, s.unit_id, -1, false, float(w["suppress"]))
		_add_effect({"type": "muzzle", "pos": origin + dir * 3.0, "vel": Vector2.ZERO, "life": 0.05, "max_life": 0.05, "radius": 7.0, "angle": ang, "seed": _next_seed()})
		_emit_event({"type": "shot", "sound": sound, "weapon": s.weapon_id, "weapon_class": s.weapon_class(), "pos": s.pos, "team": s.team})

func apply_damage_to_soldier(s: CFSoldier, amount: float, attacker_soldier_id: int, attacker_team: int, attacker_unit_id: int, cause: String, attacker_vehicle_id: int = -1) -> bool:
	if not s.alive or s.surrendered:
		return false
	# The damage and armour table scales the hit for this cause and this man.
	# Every cell is 1.0 today, so the numbers stay as they are, and a policy
	# change is a table edit. The 1.0 floor below still holds.
	var dmg: float = maxf(1.0, CFDamageTable.soldier_damage(amount, cause, s))
	if s.downed:
		# A second hit on a wounded man finishes him.
		if attacker_team >= 0 and attacker_team < 2:
			stats[attacker_team]["hits"] += 1
		_kill_soldier(s, attacker_soldier_id, attacker_team, attacker_vehicle_id, cause)
		return true
	s.health -= dmg
	s.wounds += 1
	if mode == "defense" and s.team == ai_team() and not objectives.is_empty():
		var oi: int = _nearest_objective_index(s.pos)
		if oi >= 0 and oi < defender_heat.size():
			defender_heat[oi] += dmg * 0.25
	if s.clearing_mine_id != -1:
		cancel_clear_mine(s.id, "hit")
		if s.engineer_ai_task == "clear":
			_clear_engineer_ai_task(s)
	s.hit_flash = 0.14
	s.suppress = clampf(s.suppress + 10.0, 0.0, 100.0)
	s.morale = clampf(s.morale - 1.6, 0.0, 100.0)
	if s.auto_prone_timer <= 0.0:
		s.auto_prone_timer = 1.6 if s.in_cover else 2.8
	if attacker_team >= 0 and attacker_team < 2:
		stats[attacker_team]["hits"] += 1
	if attacker_soldier_id >= 0 and attacker_soldier_id < soldiers.size():
		soldiers[attacker_soldier_id].shots_hit += 1
	if attacker_vehicle_id >= 0 and attacker_vehicle_id < vehicles.size():
		vehicles[attacker_vehicle_id].fires_hit += 1
	_add_decal({"type": "blood", "pos": s.pos + Vector2(rng.randf_range(-4.0, 4.0), rng.randf_range(-4.0, 4.0)), "life": 999.0, "radius": rng.randf_range(2.5, 4.5)})
	_add_effect({"type": "hit", "pos": s.pos, "vel": Vector2(rng.randf_range(-15.0, 15.0), rng.randf_range(-25.0, -5.0)), "life": 0.28, "max_life": 0.28, "radius": 4.0, "seed": _next_seed()})
	_emit_event({"type": "hit", "pos": s.pos, "team": s.team, "cause": cause})
	if s.health <= 0.0:
		var heavy: bool = cause in ["rpg", "rocket", "shell", "cannon", "tracked", "blast", "bleedout", "explosion", "ied", "mine"]
		if heavy or dmg >= 55.0 or s.patched or s.health <= -35.0:
			_kill_soldier(s, attacker_soldier_id, attacker_team, attacker_vehicle_id, cause)
		else:
			_down_soldier(s, attacker_soldier_id, attacker_team, attacker_vehicle_id, cause)
	return true

func _down_soldier(s: CFSoldier, _attacker_soldier_id: int, _attacker_team: int, _attacker_vehicle_id: int, cause: String) -> void:
	s.downed = true
	s.downed_at = time
	s.health = 0.0
	s.bleed_total = BLEED_TIME
	s.bleed_timer = BLEED_TIME
	s.cause_of_death = cause
	s.moving = false
	s.has_move_target = false
	s.burst_left = 0
	s.reload_timer = 0.0
	s.area_fire_active = false
	s.aim_target_id = -1
	s.auto_prone_timer = 0.0
	if s.clearing_mine_id != -1:
		cancel_clear_mine(s.id, "casualty")
	if s.engineer_ai_task != "":
		_clear_engineer_ai_task(s)
	s.morale = clampf(s.morale - 22.0, 0.0, 100.0)
	_release_soldier_cover(s)
	if s.being_aided_by != -1:
		var helper: CFSoldier = soldiers[s.being_aided_by]
		if helper.aiding_target_id == s.id:
			helper.aiding_target_id = -1
			helper.treat_timer = 0.0
			helper.treat_total = 0.0
			_medic_reset_motion(helper)
		s.being_aided_by = -1
	if s.is_medic:
		_medic_clear_task(s)
	var team: int = s.team
	stats[team]["wounded"] += 1
	wounded_count += 1
	for o in soldiers:
		if o.is_effective() and o.team == team and o.id != s.id:
			if s.is_leader and o.unit_id == s.unit_id:
				o.morale = clampf(o.morale - 16.0, 0.0, 100.0)
			elif o.pos.distance_to(s.pos) <= 170.0:
				o.morale = clampf(o.morale - 5.0, 0.0, 100.0)
	_add_decal({"type": "blood", "pos": s.pos, "life": 999.0, "radius": rng.randf_range(7.0, 10.0)})
	_emit_event({"type": "wounded", "pos": s.pos, "team": team, "unit": s.unit_id, "name": s.display_name()})
	_emit_event({"type": "radio", "pos": s.pos, "team": team, "kind": "man_down"})

func _kill_soldier(s: CFSoldier, attacker_soldier_id: int, attacker_team: int, attacker_vehicle_id: int, cause: String) -> void:
	if not s.alive:
		return
	if s.being_aided_by != -1:
		var helper: CFSoldier = soldiers[s.being_aided_by]
		if helper.aiding_target_id == s.id:
			helper.aiding_target_id = -1
			helper.treat_timer = 0.0
			helper.treat_total = 0.0
			_medic_reset_motion(helper)
	if s.is_medic:
		_medic_clear_task(s)
	if s.clearing_mine_id != -1:
		cancel_clear_mine(s.id, "casualty")
	if s.engineer_ai_task != "":
		_clear_engineer_ai_task(s)
	s.alive = false
	s.health = 0.0
	s.downed = false
	s.being_aided_by = -1
	s.bleed_timer = 0.0
	s.aiding_target_id = -1
	s.treat_timer = 0.0
	s.moving = false
	s.has_move_target = false
	s.burst_left = 0
	s.reload_timer = 0.0
	s.area_fire_active = false
	s.aim_target_id = -1
	s.death_pos = s.pos
	s.death_facing = s.facing
	s.death_time = time
	s.cause_of_death = cause
	if s.team == CF.Team.INS and s.spot_us > 0.001:
		s.discovered_by_us = true
	stats[s.team]["casualties"] += 1
	if attacker_team >= 0 and attacker_team < 2:
		stats[attacker_team]["kills"] += 1
	if attacker_soldier_id >= 0 and attacker_soldier_id < soldiers.size():
		soldiers[attacker_soldier_id].kills += 1
	if attacker_vehicle_id >= 0 and attacker_vehicle_id < vehicles.size():
		vehicles[attacker_vehicle_id].kills += 1
	_release_soldier_cover(s)
	# Other men react to a death beside them.
	for o in soldiers:
		if o.is_effective() and o.team == s.team and o.id != s.id:
			if s.is_leader and o.unit_id == s.unit_id:
				o.morale = clampf(o.morale - 14.0, 0.0, 100.0)
			elif o.pos.distance_to(s.pos) <= 170.0:
				o.morale = clampf(o.morale - 8.0, 0.0, 100.0)
	# If he was treating a wounded man, that man is alone again.
	if s.unit_id >= 0:
		for mid in units[s.unit_id]["member_ids"]:
			var p: CFSoldier = soldiers[mid]
			if p.alive and p.downed and p.being_aided_by == s.id:
				p.being_aided_by = -1
	_add_decal({"type": "blood", "pos": s.pos, "life": 999.0, "radius": rng.randf_range(6.0, 9.0)})
	_emit_event({"type": "death", "pos": s.pos, "team": s.team, "unit": s.unit_id, "name": s.display_name(), "cause": cause})

# ---------------------------------------------------------------------------
# Tank combat
# ---------------------------------------------------------------------------

func _vehicle_hold_fire(v: CFVehicle) -> bool:
	if v.unit_id >= 0 and v.unit_id < units.size():
		return bool(units[v.unit_id].get("hold_fire", false))
	return false

## Main-gun dispersion in degrees. Moving vehicles and lost optics are less accurate.
func vehicle_shot_spread_deg(v: CFVehicle) -> float:
	var spread: float = float(v.main_weapon_def()["spread"])
	if absf(v.speed) > 18.0:
		spread += 2.8
	if v.optics_lost():
		spread += 3.5
	return spread

func _update_vehicle_combat(v: CFVehicle, dt: float) -> void:
	if not v.alive:
		v.hit_flash = maxf(0.0, v.hit_flash - dt)
		return
	if v.main_weapon_id == "cannon":
		_update_tank_combat(v, dt)
	else:
		_update_light_vehicle_combat(v, dt)

func _update_tank_combat(v: CFVehicle, dt: float) -> void:
	v.hit_flash = maxf(0.0, v.hit_flash - dt)
	if not v.alive:
		return
	v.cannon_cooldown = maxf(0.0, v.cannon_cooldown - dt)
	v.coax_cooldown = maxf(0.0, v.coax_cooldown - dt)
	var hold: bool = _vehicle_hold_fire(v)
	var w_cannon: Dictionary = CFWeapons.get_weapon("cannon")
	var w_coax: Dictionary = CFWeapons.get_weapon("coax")
	# Manual fire order takes priority.
	if v.manual_fire_active:
		if v.gun_lost() or v.cannon_ammo <= 0:
			v.manual_fire_active = false
			v.has_aim_target = false
			return
		var aim: Vector2 = v.manual_fire_target
		var ang: float = (aim - v.pos).angle()
		v.turret_facing = wrapf(v.turret_facing + clampf(CF.angle_diff(ang, v.turret_facing), -v.turret_speed * dt, v.turret_speed * dt), -PI, PI)
		v.aim_point = aim
		v.has_aim_target = true
		if absf(CF.angle_diff(ang, v.turret_facing)) < 0.03 and v.cannon_cooldown <= 0.0:
			var dist_to_target: float = v.pos.distance_to(aim)
			var fire_ang: float = v.turret_facing + deg_to_rad(rng.randf_range(-0.35, 0.35))
			_tank_fire_shell(v, fire_ang, dist_to_target + 8.0, w_cannon, true)
			v.manual_fire_active = false
			v.has_aim_target = false
		return
	# Automatic target selection.
	v.target_retarget_timer -= dt
	if v.target_retarget_timer <= 0.0:
		v.target_retarget_timer = 0.20
		v.auto_target_id = _pick_tank_target(v)
		v.coax_target_id = _pick_coax_target(v)
		v.main_target_vehicle_id = _pick_vehicle_main_target(v, w_cannon)
	# Main gun engages enemy armor first, then infantry clusters.
	var want_cannon_ang: float = v.turret_facing
	var has_cannon_target: bool = false
	var cannon_aim_pos: Vector2 = Vector2.ZERO
	if not hold and not v.gun_lost() and v.cannon_ammo > 0:
		if v.main_target_vehicle_id >= 0 and v.main_target_vehicle_id < vehicles.size():
			var tv: CFVehicle = vehicles[v.main_target_vehicle_id]
			if tv.alive and tv.spot_timer(v.team) > 0.001 and v.pos.distance_to(tv.pos) <= float(w_cannon["range"]) and has_los(v.pos, tv.pos, 0, 0):
				cannon_aim_pos = tv.pos
				if not _friendly_near(v.team, cannon_aim_pos, 56.0):
					has_cannon_target = true
					want_cannon_ang = (cannon_aim_pos - v.pos).angle()
		if not has_cannon_target and v.auto_target_id >= 0 and v.auto_target_id < soldiers.size():
			var tgt: CFSoldier = soldiers[v.auto_target_id]
			if tgt.alive:
				cannon_aim_pos = _tank_cluster_aim(v, tgt)
				if not _friendly_near(v.team, cannon_aim_pos, 64.0):
					has_cannon_target = true
					want_cannon_ang = (cannon_aim_pos - v.pos).angle()
	if has_cannon_target:
		v.turret_facing = wrapf(v.turret_facing + clampf(CF.angle_diff(want_cannon_ang, v.turret_facing), -v.turret_speed * dt, v.turret_speed * dt), -PI, PI)
		if absf(CF.angle_diff(want_cannon_ang, v.turret_facing)) < 0.055:
			v.cannon_align_timer += dt
		else:
			v.cannon_align_timer = maxf(0.0, v.cannon_align_timer - dt * 2.0)
		v.aim_point = cannon_aim_pos
		v.has_aim_target = true
		var aim_need_c: float = float(w_cannon["aim_time"])
		if v.speed > 20.0:
			aim_need_c += 0.55
		if v.optics_lost():
			aim_need_c += 1.0
		if v.cannon_align_timer >= aim_need_c and v.cannon_cooldown <= 0.0:
			var dist_c: float = v.pos.distance_to(cannon_aim_pos)
			# Moving vehicles are less accurate; damaged optics add more scatter.
			var spread_c: float = vehicle_shot_spread_deg(v)
			var fire_ang: float = want_cannon_ang + deg_to_rad(rng.randf_range(-spread_c, spread_c))
			_tank_fire_shell(v, fire_ang, dist_c + 58.0, w_cannon, false)
			v.cannon_align_timer = 0.0
	else:
		v.cannon_align_timer = maxf(0.0, v.cannon_align_timer - dt)
		if v.coax_target_id >= 0 and v.coax_target_id < soldiers.size():
			var ct: CFSoldier = soldiers[v.coax_target_id]
			if ct.alive and not hold:
				want_cannon_ang = (ct.pos - v.pos).angle()
				if not v.has_aim_target:
					v.aim_point = ct.pos
				# Turn the turret toward the coax target when no cannon target.
				v.turret_facing = wrapf(v.turret_facing + clampf(CF.angle_diff(want_cannon_ang, v.turret_facing), -v.turret_speed * dt, v.turret_speed * dt), -PI, PI)
	# Coaxial machine gun bursts.
	if v.coax_burst_left > 0:
		v.coax_burst_timer -= dt
		if v.coax_burst_timer <= 0.0:
			var cok: bool = _tank_fire_coax_shot(v, w_coax)
			if cok:
				v.coax_burst_left -= 1
				if v.coax_burst_left > 0:
					v.coax_burst_timer = float(w_coax["burst_gap"])
				else:
					v.coax_cooldown = float(w_coax["cooldown"])
			else:
				v.coax_burst_left = 0
				v.coax_cooldown = float(w_coax["cooldown"])
		return
	if not hold and v.coax_cooldown <= 0.0 and v.coax_target_id >= 0 and v.coax_target_id < soldiers.size():
		var ct2: CFSoldier = soldiers[v.coax_target_id]
		if ct2.alive and ct2.spot_timer(v.team) > 0.001 and v.pos.distance_to(ct2.pos) <= float(w_coax["range"]) and has_los(v.pos, ct2.pos, 0, ct2.floor_level):
			var ang2: float = (ct2.pos - v.pos).angle()
			if absf(CF.angle_diff(ang2, v.turret_facing)) < 0.28:
				if _tank_fire_coax_shot(v, w_coax):
					v.coax_burst_left = int(w_coax["burst"]) - 1
					v.coax_burst_timer = float(w_coax["burst_gap"])
				else:
					v.coax_cooldown = float(w_coax["cooldown"])

func _pick_tank_target(v: CFVehicle) -> int:
	var best_id: int = -1
	var best_score: float = -1.0e20
	var spot_cap: float = 160.0 if v.optics_lost() else 780.0
	for e in soldiers:
		if not e.is_effective() or e.team == v.team:
			continue
		if e.spot_timer(v.team) <= 0.001:
			continue
		var dist: float = v.pos.distance_to(e.pos)
		if dist > spot_cap:
			continue
		if not has_los(v.pos, e.pos, 0, e.floor_level):
			continue
		var cluster: int = 0
		for o in soldiers:
			if o.is_effective() and o.team == e.team and o.spot_timer(v.team) > 0.001 and o.pos.distance_to(e.pos) <= 68.0:
				cluster += 1
		var score: float = float(cluster) * 90.0 - dist * 0.16
		if score > best_score:
			best_score = score
			best_id = e.id
	return best_id

func _pick_coax_target(v: CFVehicle) -> int:
	var best_id: int = -1
	var best_d: float = 1.0e20
	var coax_cap: float = 150.0 if v.optics_lost() else 430.0
	for e in soldiers:
		if not e.is_effective() or e.team == v.team:
			continue
		if e.spot_timer(v.team) <= 0.001:
			continue
		var d: float = v.pos.distance_to(e.pos)
		if d > coax_cap:
			continue
		if not has_los(v.pos, e.pos, 0, e.floor_level):
			continue
		if d < best_d:
			best_d = d
			best_id = e.id
	return best_id

func _tank_cluster_aim(v: CFVehicle, target: CFSoldier) -> Vector2:
	var sum: Vector2 = target.pos
	var n: float = 1.0
	for o in soldiers:
		if o.id == target.id or not o.is_effective() or o.team != target.team:
			continue
		if o.spot_timer(v.team) <= 0.001:
			continue
		if o.pos.distance_to(target.pos) <= 68.0:
			sum += o.pos
			n += 1.0
	return sum / n

func _friendly_near(team: int, pos: Vector2, radius: float) -> bool:
	for s in soldiers:
		if s.alive and s.team == team and s.pos.distance_to(pos) <= radius:
			return true
	return false

func _tank_fire_shell(v: CFVehicle, ang: float, max_range: float, w: Dictionary, manual: bool) -> void:
	if v.cannon_ammo <= 0 or v.gun_lost():
		return
	var dir: Vector2 = Vector2.from_angle(ang)
	var origin: Vector2 = v.pos + dir * 38.0
	v.cannon_ammo -= 1
	v.main_ammo = v.cannon_ammo
	_make_projectile("shell", v.team, origin, ang, float(w["speed"]), max_range, float(w["damage_min"]), float(w["damage_max"]), "cannon", -1, v.unit_id, v.id, manual)
	v.cannon_cooldown = float(w["cooldown"])
	v.cannon_align_timer = 0.0
	v.muzzle_timer = 0.11
	v.fire_serial += 1
	v.fires_fired += 1
	stats[v.team]["shots"] += 1
	_add_effect({"type": "muzzle", "pos": origin + dir * 4.0, "vel": Vector2.ZERO, "life": 0.13, "max_life": 0.13, "radius": 19.0, "angle": ang, "seed": _next_seed()})
	_add_effect({"type": "backblast", "pos": v.pos - dir * 30.0, "vel": Vector2(-dir.x * 28.0, -dir.y * 28.0), "life": 0.45, "max_life": 0.45, "radius": 9.0, "seed": _next_seed()})
	_emit_event({"type": "shot", "sound": "cannon", "pos": v.pos, "team": v.team})

func _tank_fire_coax_shot(v: CFVehicle, w: Dictionary) -> bool:
	if v.coax_ammo <= 0:
		return false
	if v.coax_target_id < 0 or v.coax_target_id >= soldiers.size():
		return false
	var tgt: CFSoldier = soldiers[v.coax_target_id]
	if not tgt.is_effective() or tgt.spot_timer(v.team) <= 0.001 or not has_los(v.pos, tgt.pos, 0, tgt.floor_level):
		return false
	var to: Vector2 = tgt.pos - v.pos
	if to.length() > float(w["range"]):
		return false
	var base_ang: float = to.angle()
	var spread: float = float(w["spread"])
	if v.optics_lost():
		spread += 4.0
	if absf(v.speed) > 18.0:
		spread += 1.2
	if v.speed > 20.0:
		spread += 0.8
	var ang: float = base_ang + deg_to_rad(rng.randf_range(-spread, spread))
	var dir: Vector2 = Vector2.from_angle(base_ang)
	var origin: Vector2 = v.pos + dir * 30.0 + Vector2(-dir.y, dir.x) * 4.0
	v.coax_ammo -= 1
	v.fires_fired += 1
	stats[v.team]["shots"] += 1
	_make_projectile("coax", v.team, origin, ang, float(w["speed"]), float(w["range"]), float(w["damage_min"]), float(w["damage_max"]), "coax", -1, v.unit_id, v.id, false)
	_add_effect({"type": "muzzle", "pos": origin + dir * 3.0, "vel": Vector2.ZERO, "life": 0.05, "max_life": 0.05, "radius": 8.0, "angle": base_ang, "seed": _next_seed()})
	_emit_event({"type": "shot", "sound": "coax", "pos": v.pos, "team": v.team})
	return true

func _pick_vehicle_main_target(v: CFVehicle, w: Dictionary) -> int:
	var best_id: int = -1
	var best_d: float = 1.0e20
	var cap: float = float(w["range"])
	if v.optics_lost():
		cap = minf(cap, 160.0)
	for o in vehicles:
		if not o.alive or o.team == v.team or o.id == v.id:
			continue
		if o.spot_timer(v.team) <= 0.001:
			continue
		var d: float = v.pos.distance_to(o.pos)
		if d > cap:
			continue
		if not has_los(v.pos, o.pos, 0, 0):
			continue
		if d < best_d:
			best_d = d
			best_id = o.id
	return best_id

func _update_light_vehicle_combat(v: CFVehicle, dt: float) -> void:
	v.hit_flash = maxf(0.0, v.hit_flash - dt)
	v.cannon_cooldown = maxf(0.0, v.cannon_cooldown - dt)
	v.coax_cooldown = maxf(0.0, v.coax_cooldown - dt)
	var hold: bool = _vehicle_hold_fire(v)
	var w: Dictionary = v.main_weapon_def()
	var wclass: String = String(w["class"])
	v.target_retarget_timer -= dt
	if v.target_retarget_timer <= 0.0:
		v.target_retarget_timer = 0.20
		v.auto_target_id = _pick_tank_target(v)
		v.main_target_vehicle_id = _pick_vehicle_main_target(v, w)
	# Continue a burst already in progress.
	if v.burst_left > 0:
		v.burst_timer -= dt
		if v.burst_timer <= 0.0:
			if _fire_light_main(v, w):
				v.burst_left -= 1
				if v.burst_left > 0:
					v.burst_timer = float(w["burst_gap"])
				else:
					v.cannon_cooldown = float(w["cooldown"])
					v.cannon_align_timer = 0.0
			else:
				v.burst_left = 0
				v.cannon_cooldown = float(w["cooldown"])
				v.cannon_align_timer = 0.0
		return
	if v.gun_lost() or v.main_ammo <= 0:
		v.has_aim_target = false
		v.cannon_align_timer = maxf(0.0, v.cannon_align_timer - dt)
		return
	# Pick a target: rocket pods prefer armor; guns prefer infantry.
	var target_pos: Vector2 = Vector2.INF
	var target_ok: bool = false
	if v.main_target_vehicle_id >= 0 and v.main_target_vehicle_id < vehicles.size():
		var tv: CFVehicle = vehicles[v.main_target_vehicle_id]
		if tv.alive and tv.spot_timer(v.team) > 0.001 and v.pos.distance_to(tv.pos) <= float(w["range"]) and has_los(v.pos, tv.pos, 0, 0):
			if wclass == "launcher" or v.auto_target_id < 0:
				target_pos = tv.pos
				target_ok = true
	if not target_ok and v.auto_target_id >= 0 and v.auto_target_id < soldiers.size():
		var ts: CFSoldier = soldiers[v.auto_target_id]
		if ts.is_effective() and ts.spot_timer(v.team) > 0.001 and v.pos.distance_to(ts.pos) <= float(w["range"]) and has_los(v.pos, ts.pos, 0, ts.floor_level):
			if wclass == "launcher":
				target_pos = _tank_cluster_aim(v, ts)
				if _friendly_near(v.team, target_pos, 56.0):
					target_pos = Vector2.INF
				else:
					target_ok = true
			else:
				target_pos = ts.pos
				target_ok = true
	if hold or not target_ok:
		v.has_aim_target = false
		v.cannon_align_timer = maxf(0.0, v.cannon_align_timer - dt)
		return
	var want_ang: float = (target_pos - v.pos).angle()
	v.turret_facing = wrapf(v.turret_facing + clampf(CF.angle_diff(want_ang, v.turret_facing), -v.turret_speed * dt, v.turret_speed * dt), -PI, PI)
	v.aim_point = target_pos
	v.has_aim_target = true
	if absf(CF.angle_diff(want_ang, v.turret_facing)) < 0.07:
		v.cannon_align_timer += dt
	else:
		v.cannon_align_timer = maxf(0.0, v.cannon_align_timer - dt * 2.0)
	var aim_need: float = float(w["aim_time"])
	if absf(v.speed) > 18.0:
		aim_need += 0.35
	if v.optics_lost():
		aim_need += 0.9
	if v.cannon_align_timer >= aim_need and v.cannon_cooldown <= 0.0:
		var burst: int = int(w["burst"])
		if _fire_light_main(v, w):
			v.cannon_align_timer = 0.0
			if burst > 1:
				v.burst_left = burst - 1
				v.burst_timer = float(w["burst_gap"])
			else:
				v.cannon_cooldown = float(w["cooldown"])
		else:
			v.cannon_cooldown = float(w["cooldown"])

func _fire_light_main(v: CFVehicle, w: Dictionary) -> bool:
	if v.main_ammo <= 0 or v.gun_lost():
		return false
	var tpos: Vector2 = v.aim_point
	var to: Vector2 = tpos - v.pos
	if to.length() > float(w["range"]) + 20.0:
		return false
	var base_ang: float = to.angle()
	v.turret_facing = base_ang
	var spread: float = vehicle_shot_spread_deg(v)
	if int(w["burst"]) > 1:
		spread += 0.6
	var ang: float = base_ang + deg_to_rad(rng.randf_range(-spread, spread))
	var dir: Vector2 = Vector2.from_angle(ang)
	var origin: Vector2 = v.pos + Vector2.from_angle(base_ang) * (v.radius + 7.0)
	v.main_ammo -= 1
	v.cannon_ammo = v.main_ammo
	v.fires_fired += 1
	stats[v.team]["shots"] += 1
	var wkind: String = String(w["kind"])
	if wkind == "rocket_pod":
		var pod: CFProjectile = _make_projectile("rocket", v.team, origin, ang, float(w["speed"]), float(w["range"]), float(w["damage_min"]), float(w["damage_max"]), "rocket_pod", -1, v.unit_id, v.id, false, float(w["suppress"]))
		pod.arming_px = CFCtLauncherStats.arming_px("rocket_pod")
		_add_effect({"type": "muzzle", "pos": origin + dir * 4.0, "vel": Vector2.ZERO, "life": 0.12, "max_life": 0.12, "radius": 13.0, "angle": ang, "seed": _next_seed()})
		_add_effect({"type": "backblast", "pos": v.pos - Vector2.from_angle(base_ang) * (v.radius + 4.0), "vel": Vector2(-dir.x * 26.0, -dir.y * 26.0), "life": 0.4, "max_life": 0.4, "radius": 7.0, "seed": _next_seed()})
		_emit_event({"type": "shot", "sound": "rpg", "pos": v.pos, "team": v.team, "low": true})
	else:
		_make_projectile("coax", v.team, origin, ang, float(w["speed"]), float(w["range"]), float(w["damage_min"]), float(w["damage_max"]), String(w.get("id", v.main_weapon_id)), -1, v.unit_id, v.id, false, float(w["suppress"]))
		_add_effect({"type": "muzzle", "pos": origin + dir * 3.0, "vel": Vector2.ZERO, "life": 0.05, "max_life": 0.05, "radius": 8.0, "angle": base_ang, "seed": _next_seed()})
		_emit_event({"type": "shot", "sound": String(w["sound"]), "pos": v.pos, "team": v.team})
	return true

## Apply a module damage roll from an explosive hit on a given armor side.
func _apply_vehicle_module_hit(v: CFVehicle, side: String, base_dmg: float, roll: float) -> void:
	if not v.alive:
		return
	var mod: String = ""
	match side:
		"front":
			if roll < 0.35: mod = "engine"
			elif roll < 0.60: mod = "tracks"
			elif roll < 0.80: mod = "gun"
			elif roll < 0.95: mod = "optics"
		"rear":
			if roll < 0.40: mod = "engine"
			elif roll < 0.70: mod = "ammo_rack"
			elif roll < 0.90: mod = "tracks"
			elif roll < 0.95: mod = "optics"
			else: mod = "gun"
		"top":
			if roll < 0.35: mod = "ammo_rack"
			elif roll < 0.60: mod = "gun"
			elif roll < 0.80: mod = "optics"
			elif roll < 0.92: mod = "engine"
			elif roll < 1.02: mod = "tracks"
		_:
			if roll < 0.55: mod = "tracks"
			elif roll < 0.65: mod = "engine"
			elif roll < 0.77: mod = "optics"
			elif roll < 0.85: mod = "gun"
			else: mod = "ammo_rack"
	if mod == "":
		return
	damage_vehicle_module(v, mod, base_dmg * 0.35, side)

## Damage one module directly. Returns true when the module is newly destroyed.
func damage_vehicle_module(v: CFVehicle, mod: String, amount: float, source_side: String = "") -> bool:
	if v == null or not v.alive or not v.mod_hp.has(mod):
		return false
	var before: float = float(v.mod_hp[mod])
	if before <= 0.0:
		return false
	var after: float = maxf(0.0, before - maxf(0.0, amount))
	v.mod_hp[mod] = after
	v.module_flash = mod
	v.module_flash_timer = 1.6
	var was_dead: bool = before <= 0.0
	var now_dead: bool = after <= 0.0
	match mod:
		"tracks":
			if now_dead:
				v.one_track_stopped = false
				v.has_move_target = false
				v.speed = 0.0
				_emit_event({"type": "vehicle_immobilized", "vehicle": v.id, "pos": v.pos, "kind": v.kind, "team": v.team, "reason": "tracks"})
			elif after <= float(v.mod_max["tracks"]) * 0.5:
				v.one_track_stopped = true
		"engine":
			if now_dead:
				v.has_move_target = false
				v.speed = 0.0
				_emit_event({"type": "vehicle_immobilized", "vehicle": v.id, "pos": v.pos, "kind": v.kind, "team": v.team, "reason": "engine"})
		"gun":
			if now_dead:
				v.manual_fire_active = false
				v.cannon_align_timer = 0.0
				v.burst_left = 0
				v.has_aim_target = false
		"optics":
			if now_dead:
				_emit_event({"type": "vehicle_optics_lost", "vehicle": v.id, "pos": v.pos, "kind": v.kind, "team": v.team})
		"ammo_rack":
			if now_dead:
				v.brew_timer = v.brew_time_max
				v.burning = true
				_emit_event({"type": "vehicle_brew", "vehicle": v.id, "pos": v.pos, "kind": v.kind, "team": v.team, "timer": v.brew_timer})
	if not was_dead:
		_emit_event({"type": "vehicle_module", "vehicle": v.id, "pos": v.pos, "kind": v.kind, "team": v.team, "module": mod, "dead": now_dead, "health": after, "max": float(v.mod_max[mod]), "side": source_side})
	return now_dead and not was_dead

func brew_up_vehicle(v: CFVehicle) -> void:
	if v == null or not v.alive:
		return
	v.brew_timer = -1.0
	v.burning = true
	_emit_event({"type": "vehicle_brew_up", "vehicle": v.id, "pos": v.pos, "kind": v.kind, "team": v.team})
	_destroy_vehicle(v, null, "ammo_rack")

func _hit_tank_with_rocket(v: CFVehicle, proj: CFProjectile, hit_pos: Vector2, side_override: String = "") -> void:
	if not v.alive:
		return
	var side: String = side_override
	if side == "":
		if proj.top_attack or proj.kind == "atgm":
			side = "top"
		else:
			side = v.armor_side(proj.dir)
	var base: float = rng.randf_range(proj.damage_min, proj.damage_max)
	# The table reads this cause against the armour class of the vehicle. The
	# directional armour of the hull stays right after it.
	var dmg: float = base * CFDamageTable.vehicle_damage(1.0, proj.kind, v.kind) * v.armor_mult(side)
	# Tank shells overmatch thin vehicle armor.
	if proj.kind == "shell" and v.kind != "mbt":
		dmg *= 1.8
	# A wall between the blast and the hull shields a vehicle inside a building.
	for b in buildings:
		if (b.rect as Rect2).grow(4.0).has_point(v.pos):
			dmg *= clampf(b.blast_factor_at(hit_pos, v.pos, 0), 0.50, 1.0)
			break
	v.last_hit_side = side
	v.hp = maxf(0.0, v.hp - dmg)
	v.hit_flash = 0.16
	stats[proj.team]["hits"] += 1
	v.fires_hit += 1
	if proj.owner_soldier_id >= 0 and proj.owner_soldier_id < soldiers.size():
		soldiers[proj.owner_soldier_id].shots_hit += 1
	_add_decal({"type": "scorch", "pos": hit_pos, "life": 999.0, "radius": 22.0})
	_emit_event({"type": "tank_hit", "pos": hit_pos, "side": side, "team": v.team})
	if v.hp <= 0.0:
		_destroy_vehicle(v, proj, "destroyed")
		return
	if proj.kind in ["rocket", "shell", "atgm"]:
		if proj.module_override != "":
			damage_vehicle_module(v, proj.module_override, base * 0.35, side)
		else:
			_apply_vehicle_module_hit(v, side, base, rng.randf())

## Grenades and molotovs only hurt light or open-top vehicles. Enclosed armor shrugs them off.
func _hit_vehicle_with_throwable(v: CFVehicle, p: CFProjectile, hit_pos: Vector2) -> void:
	if not v.alive:
		return
	if not (v.light or v.open_top):
		_add_effect({"type": "spark", "pos": hit_pos, "vel": Vector2.ZERO, "life": 0.2, "max_life": 0.2, "radius": 3.0, "seed": _next_seed()})
		_emit_event({"type": "vehicle_throw_deflect", "vehicle": v.id, "pos": hit_pos, "kind": v.kind, "team": v.team})
		return
	var dmg: float = 0.0
	if p.kind == "molotov":
		dmg = rng.randf_range(p.damage_min, p.damage_max) * CFDamageTable.vehicle_damage(1.0, p.kind, v.kind) * (1.2 if v.open_top else 1.0)
		v.burning = true
		v.burn_dps = maxf(v.burn_dps, 7.0)
		_add_effect({"type": "fire", "pos": hit_pos, "vel": Vector2(0, -14.0), "life": 0.5, "max_life": 0.5, "radius": 12.0, "seed": _next_seed()})
		_emit_event({"type": "vehicle_fire", "vehicle": v.id, "pos": v.pos, "kind": v.kind, "team": v.team})
	else:
		dmg = rng.randf_range(p.damage_min, p.damage_max) * CFDamageTable.vehicle_damage(1.0, p.kind, v.kind) * (1.2 if v.open_top else 1.0)
	v.last_hit_side = "top"
	v.hp = maxf(0.0, v.hp - dmg)
	v.hit_flash = 0.16
	stats[p.team]["hits"] += 1
	v.fires_hit += 1
	if p.owner_soldier_id >= 0 and p.owner_soldier_id < soldiers.size():
		soldiers[p.owner_soldier_id].shots_hit += 1
	_emit_event({"type": "tank_hit", "pos": hit_pos, "side": "top", "team": v.team, "throwable": true})
	# A close blast can wreck an open-top engine or ammo rack.
	if p.kind == "grenade" and rng.randf() < 0.45:
		damage_vehicle_module(v, "engine" if rng.randf() < 0.5 else "ammo_rack", dmg * 0.5, "top")
	if v.hp <= 0.0:
		_destroy_vehicle(v, p, "throwable")

func _destroy_tank(v: CFVehicle, proj: CFProjectile) -> void:
	_destroy_vehicle(v, proj, "destroyed")

func _destroy_vehicle(v: CFVehicle, proj: CFProjectile, cause: String = "destroyed") -> void:
	if v == null or not v.alive:
		return
	var attacker_team: int = 1 - v.team
	var owner_sid: int = -1
	var owner_vid: int = -1
	if proj != null:
		attacker_team = proj.team
		owner_sid = proj.owner_soldier_id
		owner_vid = proj.owner_vehicle_id
	v.alive = false
	_tank_code_tick = -1
	v.hp = 0.0
	v.speed = 0.0
	v.has_move_target = false
	v.reverse_mode = false
	v.manual_fire_active = false
	v.coax_burst_left = 0
	v.burst_left = 0
	v.pivoting = false
	v.brew_timer = -1.0
	v.burning = false
	v.crew_alive = 0
	v.engine_sound_running = false
	if v.team >= 0 and v.team < stats.size():
		stats[v.team]["tank_lost"] += 1
	if attacker_team >= 0 and attacker_team < stats.size():
		stats[attacker_team]["kills"] += 1
	if owner_sid >= 0 and owner_sid < soldiers.size():
		soldiers[owner_sid].kills += 1
	if owner_vid >= 0 and owner_vid < vehicles.size():
		vehicles[owner_vid].kills += 1
	_add_decal({"type": "scorch", "pos": v.pos, "life": 999.0, "radius": 46.0})
	_spawn_explosion_effects(v.pos, 84.0 if v.kind == "mbt" else 64.0)
	# A wreck stays on the map as hard cover.
	var half: float = v.radius * 0.82
	var wrect: Rect2 = Rect2(v.pos - Vector2(half, half), Vector2(half * 2.0, half * 2.0))
	var wc: Dictionary = {
		"id": _next_cover_id, "kind": "wreck", "rect": wrect, "low": false, "tall": true,
		"blocks_move": true, "tank_crush": false, "crushed": false, "dynamic": true,
		"wreck": true, "vehicle_kind": v.kind, "vehicle_id": v.id, "facing": v.hull_facing
	}
	_next_cover_id += 1
	covers.append(wc)
	if battle_size >= CF.SIZE_GRAND and _block_sig >= 0:
		_add_block_rect(wrect, null, wc)
	_add_spots_for_rect(int(wc["id"]), wrect, 16.0, 30.0, false)
	cover_serial += 1
	_invalidate_los()
	_rebuild_nav(Rect2(v.pos - Vector2(100.0, 100.0), Vector2(200.0, 200.0)))
	_emit_event({"type": "tank_destroyed", "pos": v.pos, "team": v.team, "kind": v.kind, "vehicle": v.id, "cause": cause})
	_emit_event({"type": "vehicle_destroyed", "pos": v.pos, "team": v.team, "kind": v.kind, "vehicle": v.id, "cause": cause})

func _damage_tank(amount: float, attacker_team: int, cause: String) -> void:
	if vehicles.is_empty():
		return
	var v: CFVehicle = vehicles[0]
	if not v.alive:
		return
	v.hp = maxf(0.0, v.hp - amount)
	v.hit_flash = 0.14
	stats[attacker_team]["hits"] += 1
	if v.hp <= 0.0:
		_destroy_vehicle(v, null, cause)

# ---------------------------------------------------------------------------
# Projectiles
# ---------------------------------------------------------------------------

func _make_projectile(kind: String, team: int, pos: Vector2, angle: float, speed: float, max_range: float, dmin: float, dmax: float, weapon_id: String, owner_soldier_id: int, owner_unit_id: int, owner_vehicle_id: int, manual_fire: bool, suppress_power: float = 0.0) -> CFProjectile:
	var p: CFProjectile = CFProjectile.new()
	p.id = _next_proj_id
	_next_proj_id += 1
	p.path_id = p.id
	p.kind = kind
	p.team = team
	p.owner_soldier_id = owner_soldier_id
	p.owner_unit_id = owner_unit_id
	p.owner_vehicle_id = owner_vehicle_id
	p.weapon_id = weapon_id
	p.pos = pos
	p.prev_pos = pos
	p.dir = Vector2.from_angle(angle)
	p.speed = speed
	p.remaining = max_range
	p.total_range = max_range
	p.damage_min = dmin
	p.damage_max = dmax
	p.manual_fire = manual_fire
	p.supp_power = suppress_power
	projectiles.append(p)
	return p

func _update_projectiles(dt: float) -> void:
	var i: int = 0
	while i < projectiles.size():
		var p: CFProjectile = projectiles[i]
		if not p.alive:
			projectiles.remove_at(i)
			continue
		if p.kind == "bullet" or p.kind == "coax":
			_update_bullet(p, dt)
		else:
			_update_explosive(p, dt)
		if p.alive:
			i += 1
		else:
			projectiles.remove_at(i)

func _update_bullet(p: CFProjectile, dt: float) -> void:
	var step_len: float = minf(p.speed * dt, p.remaining)
	if step_len <= 0.0:
		p.alive = false
		return
	var prev: Vector2 = p.pos
	var np: Vector2 = prev + p.dir * step_len
	_check_civilian_bullet_path(prev, np, p.team)
	var best_t: float = 2.0
	var hit_kind: String = ""
	var hit_soldier: CFSoldier = null
	var hit_bld: CFBuilding = null
	var hit_vehicle: CFVehicle = null
	var hit_part: Dictionary = {}
	# Intact walls, the load-bearing core and tall covers stop bullets. Doors,
	# breaches and window openings (glass) are transparent.
	_ensure_block_index()
	for bi in _block_candidates(prev, np):
		if battle_size >= CF.SIZE_GRAND:
			if _block_blds[bi] != null:
				var gb_b: CFBuilding = _block_blds[bi]
				if gb_b.state >= CF.BuildingState.RUINED or bool((_block_parts[bi] as Dictionary).get("breached", false)):
					continue
			else:
				var gc_b: Dictionary = _block_parts[bi]
				if bool(gc_b.get("crushed", false)) or not bool(gc_b.get("tall", false)):
					continue
		var t: float = CFGeo.seg_rect_t(prev, np, _block_rects[bi])
		if t >= 0.0 and t <= 1.0 and t < best_t:
			best_t = t
			var bref: Variant = _block_blds[bi]
			if bref != null:
				hit_kind = "building"
				hit_bld = bref as CFBuilding
				hit_part = _block_parts[bi]
			else:
				hit_kind = "cover"
	# Vehicle hulls stop small arms. Bullets that beat the side armor hurt the hull.
	for v in vehicles:
		if not v.alive or v.team == p.team or v.id == p.owner_vehicle_id:
			continue
		var vr: float = v.radius * 0.96
		var tv: float = CFGeo.seg_rect_t(prev, np, Rect2(v.pos - Vector2(vr, vr), Vector2(vr * 2.0, vr * 2.0)))
		if tv >= 0.0 and tv <= 1.0 and tv < best_t:
			best_t = tv
			hit_kind = "armor"
			hit_vehicle = v
	# Enemy bodies.
	for e in soldiers:
		if not e.is_effective() or e.team == p.team:
			continue
		if e.pos.distance_squared_to(prev) > (step_len + 40.0) * (step_len + 40.0):
			continue
		var te: float = CFGeo.seg_point_t(prev, np, e.pos)
		var cp: Vector2 = prev + (np - prev) * te
		var ray_d2: float = cp.distance_squared_to(e.pos)
		# Exposure is at least 0.24, so the hit radius is at most 6.4 px.
		# Skip the exposure lookup for bullets that cannot hit this man.
		if ray_d2 > 40.96:
			continue
		var hit_radius: float = 6.4 * get_exposure(e, prev)
		if sqrt(ray_d2) <= hit_radius:
			if te < best_t:
				best_t = te
				hit_kind = "soldier"
				hit_soldier = e
	# Near misses suppress enemy soldiers. Heavier weapons suppress more.
	var spow: float = p.supp_power if p.supp_power > 0.0 else 0.9
	for e in soldiers:
		if not e.is_effective() or e.team == p.team:
			continue
		if e == hit_soldier:
			continue
		var dn: float = CFGeo.seg_point_dist(prev, np, e.pos)
		if dn <= 38.0:
			apply_suppression(e, (2.4 if p.kind == "bullet" else 3.2) * spow)
	if hit_kind != "":
		var hp: Vector2 = prev.lerp(np, clampf(best_t, 0.0, 1.0))
		p.pos = hp
		p.alive = false
		match hit_kind:
			"soldier":
				if hit_soldier != null:
					var dmg: float = rng.randf_range(p.damage_min, p.damage_max)
					if p.owner_vehicle_id >= 0:
						# Vehicle MG fire suppresses; hard cover and crouching men soak most of it.
						var expo: float = get_exposure(hit_soldier, prev)
						dmg *= clampf(expo, 0.32, 1.0)
						if hit_soldier.in_cover and hit_soldier.stance == CF.Stance.CROUCH:
							dmg *= 0.35
					apply_damage_to_soldier(hit_soldier, dmg, p.owner_soldier_id, p.team, p.owner_unit_id, p.weapon_id, p.owner_vehicle_id)
					_add_effect({"type": "impact", "pos": hp, "vel": Vector2(-p.dir.x * 14.0, -p.dir.y * 14.0), "life": 0.2, "max_life": 0.2, "radius": 4.0, "seed": _next_seed()})
			"building":
				_add_effect({"type": "impact", "pos": hp, "vel": Vector2(-p.dir.x * 16.0, -p.dir.y * 16.0), "life": 0.22, "max_life": 0.22, "radius": 4.0, "seed": _next_seed()})
				if hit_bld != null and not hit_part.is_empty() and hit_bld.state < CF.BuildingState.RUINED:
					# Special forces shoot a building apart faster than a line squad.
					var bfac: float = 1.0
					if p.owner_soldier_id >= 0 and p.owner_soldier_id < soldiers.size():
						bfac = CFSpecialSquads.building_damage_factor(soldiers[p.owner_soldier_id].is_special_forces)
					var sres: Dictionary = hit_bld.apply_small_arms_hit(hp, p.weapon_id, {"damage_factor": bfac})
					_on_local_damage(hit_bld, sres, hp, p.team)
				if rng.randf() < 0.45:
					_emit_event({"type": "ricochet", "pos": hp, "surface": "wall", "team": p.team})
			"cover":
				_add_effect({"type": "impact", "pos": hp, "vel": Vector2(-p.dir.x * 16.0, -p.dir.y * 16.0), "life": 0.22, "max_life": 0.22, "radius": 4.0, "seed": _next_seed()})
				if rng.randf() < 0.45:
					_emit_event({"type": "ricochet", "pos": hp, "surface": "cover", "team": p.team})
			"armor":
				_add_effect({"type": "spark", "pos": hp, "vel": Vector2(-p.dir.x * 26.0, -p.dir.y * 26.0), "life": 0.22, "max_life": 0.22, "radius": 4.0, "seed": _next_seed()})
				if hit_vehicle != null:
					var aside: String = hit_vehicle.armor_side(p.dir)
					var pen: float = CFWeapons.bullet_penetration(p.weapon_id)
					if pen > hit_vehicle.armor_threshold(aside):
						var bdmg: float = rng.randf_range(p.damage_min, p.damage_max) * CFDamageTable.vehicle_damage(1.0, p.kind, hit_vehicle.kind) * hit_vehicle.armor_mult(aside) * 0.16
						hit_vehicle.hp = maxf(0.0, hit_vehicle.hp - bdmg)
						hit_vehicle.last_hit_side = aside
						hit_vehicle.hit_flash = 0.1
						stats[p.team]["hits"] += 1
						_emit_event({"type": "vehicle_penetrated", "vehicle": hit_vehicle.id, "pos": hp, "side": aside, "damage": bdmg, "team": hit_vehicle.team})
						if hit_vehicle.hp <= 0.0:
							_destroy_vehicle(hit_vehicle, p, "small_arms")
					else:
						_emit_event({"type": "ricochet", "pos": hp, "surface": "armor", "team": p.team})
		return
	p.prev_pos = prev
	p.pos = np
	p.remaining -= step_len
	if p.remaining <= 0.0:
		p.alive = false

func _update_explosive(p: CFProjectile, dt: float) -> void:
	# Smoke grenades lob to the target point and pop into a smoke cloud. They do no harm.
	if p.kind == "smoke_grenade":
		var sstep: float = minf(p.speed * dt, p.remaining)
		p.prev_pos = p.pos
		p.pos += p.dir * sstep
		p.remaining -= sstep
		if p.remaining <= 0.0:
			_detonate(p, p.pos)
		return
	# ATGM is fire-and-forget: it steers toward the locked vehicle and attacks its top.
	if p.kind == "atgm" and p.homing:
		var tv_tgt: CFVehicle = null
		if p.target_vehicle_id >= 0 and p.target_vehicle_id < vehicles.size():
			tv_tgt = vehicles[p.target_vehicle_id]
		var aim_pos: Vector2 = p.target_pos
		if tv_tgt != null and tv_tgt.alive:
			aim_pos = tv_tgt.pos
			p.target_pos = aim_pos
		var want_a: float = (aim_pos - p.pos).angle()
		var cur_a: float = p.dir.angle()
		var turn_max: float = 2.6 * dt
		p.dir = Vector2.from_angle(wrapf(cur_a + clampf(CF.angle_diff(want_a, cur_a), -turn_max, turn_max), -PI, PI))
		if (tv_tgt == null or not tv_tgt.alive) and p.pos.distance_to(aim_pos) <= 18.0:
			_detonate(p, p.pos)
			return
	var step_len: float = minf(p.speed * dt, p.remaining)
	if step_len <= 0.0:
		_detonate(p, p.pos)
		return
	var prev: Vector2 = p.pos
	var np: Vector2 = prev + p.dir * step_len
	var best_t: float = 2.0
	# Intact building footprints stop rockets and shells.
	for bld in buildings:
		if bld.state >= CF.BuildingState.RUINED:
			continue
		var tb: float = CFGeo.seg_rect_t(prev, np, (bld.rect as Rect2).grow(5.0))
		if tb >= 0.0 and tb <= 1.0 and tb < best_t:
			best_t = tb
	# Tall covers stop rockets and shells.
	for c in covers:
		if bool(c["crushed"]) or not bool(c["tall"]):
			continue
		var tc: float = CFGeo.seg_rect_t(prev, np, c["rect"])
		if tc >= 0.0 and tc <= 1.0 and tc < best_t:
			best_t = tc
	# Enemy armor.
	for v in vehicles:
		if not v.alive or v.team == p.team:
			continue
		var tv: float = CFGeo.seg_point_t(prev, np, v.pos)
		var cv: Vector2 = prev + (np - prev) * tv
		if cv.distance_to(v.pos) <= v.radius + 3.0 and tv < best_t:
			best_t = tv
	# Enemy bodies can take a direct hit.
	for e in soldiers:
		if not e.is_effective() or e.team == p.team:
			continue
		if e.pos.distance_squared_to(prev) > (step_len + 30.0) * (step_len + 30.0):
			continue
		var te: float = CFGeo.seg_point_t(prev, np, e.pos)
		var ce: Vector2 = prev + (np - prev) * te
		if ce.distance_to(e.pos) <= 10.0 and te < best_t:
			best_t = te
	if best_t <= 1.0:
		var hp: Vector2 = prev.lerp(np, clampf(best_t, 0.0, 1.0))
		p.pos = hp
		# A rocket that hits inside its arming distance is a dud: no blast, no damage.
		if p.arming_px > 0.0 and p.traveled + best_t * step_len < p.arming_px:
			_dud(p, hp)
			return
		_detonate(p, hp)
		return
	p.prev_pos = prev
	p.pos = np
	p.remaining -= step_len
	p.traveled += step_len
	if p.remaining <= 0.0:
		_detonate(p, np)

func _on_local_damage(b: CFBuilding, res: Dictionary, pos: Vector2, team: int = -1) -> void:
	if not bool(res.get("hit_part", false)):
		return
	if bool(res.get("window_broken", false)):
		b.window_dirty()
		_invalidate_los()
		for i in range(4):
			_add_effect({"type": "spark", "pos": pos + Vector2(rng.randf_range(-5.0, 5.0), rng.randf_range(-5.0, 5.0)), "vel": Vector2(rng.randf_range(-22.0, 22.0), rng.randf_range(-22.0, 22.0)), "life": rng.randf_range(0.2, 0.4), "max_life": 0.4, "radius": 2.2, "seed": _next_seed()})
		_emit_event({"type": "window_break", "pos": pos, "building": _building_index(b), "team": team})
	return
	if bool(res.get("changed", false)):
		_on_state_changed(b, int(res.get("old_state", b.state)), pos)
	elif bool(res.get("breached", false)) and res.get("breach", null) != null:
		var br: Dictionary = res["breach"]
		_add_rubble_for_breach(b, br, b.state)
		for i in range(5):
			_add_effect({"type": "dust", "pos": br["pos"] + Vector2(rng.randf_range(-16.0, 16.0), rng.randf_range(-10.0, 10.0)), "vel": Vector2(rng.randf_range(-8.0, 8.0), rng.randf_range(-14.0, -3.0)), "life": rng.randf_range(1.4, 2.6), "max_life": 2.6, "radius": rng.randf_range(8.0, 14.0), "seed": _next_seed()})
		_apply_dust_to_occupants(b, 2.0, pos)
		_emit_event({"type": "breach", "pos": br["pos"], "building": _building_index(b), "inner": bool(br.get("inner", false)), "small_arms": true})
		_rebuild_nav(Rect2((br["pos"] as Vector2) - Vector2(80.0, 80.0), Vector2(160.0, 160.0)), false)
		_invalidate_los()

## A rocket that has not armed yet: it falls to the ground and does nothing.
func _dud(p: CFProjectile, pos: Vector2) -> void:
	p.alive = false
	p.pos = pos
	_add_effect({"type": "dust", "pos": pos, "vel": Vector2(0.0, -6.0), "life": 0.5, "max_life": 0.5, "radius": 8.0, "seed": _next_seed()})
	_emit_event({"type": "dud", "pos": pos, "team": p.team, "weapon": p.weapon_id})

func _detonate(p: CFProjectile, pos: Vector2) -> void:
	if not p.alive:
		return
	p.alive = false
	p.pos = pos
	if p.kind == "smoke_grenade":
		_spawn_smoke_cloud(pos, CFSupport.SMOKE_GRENADE_RADIUS, CFSupport.SMOKE_GRENADE_LIFE, p.team, "smoke_grenade")
		_add_effect({"type": "smoke", "pos": pos, "vel": Vector2(0.0, -8.0), "life": 2.2, "max_life": 2.2, "radius": 26.0, "seed": _next_seed()})
		_add_effect({"type": "dust", "pos": pos, "vel": Vector2.ZERO, "life": 0.9, "max_life": 0.9, "radius": 20.0, "seed": _next_seed()})
		return
	var is_shell: bool = p.kind == "shell"
	var is_throw: bool = p.kind in ["grenade", "molotov"]
	_kill_civilians_in_blast(pos, 70.0 if is_shell else (46.0 if not is_throw else 34.0), p.team)
	var is_armor_hit: bool = p.kind in ["rocket", "shell", "atgm", "rocket_pod"]
	var radius: float = 70.0 if is_shell else 46.0
	var base_dmg: float = 84.0 if is_shell else 74.0
	if p.kind == "atgm":
		radius = 58.0
		base_dmg = 76.0
	elif p.kind == "rocket_pod":
		radius = 42.0
		base_dmg = 40.0
	elif p.kind == "grenade":
		radius = 42.0
		base_dmg = 48.0
	elif p.kind == "molotov":
		radius = 34.0
		base_dmg = 22.0
	if is_throw:
		_add_effect({"type": "fire", "pos": pos, "vel": Vector2(0, -14.0), "life": 0.5, "max_life": 0.5, "radius": 12.0 if p.kind == "molotov" else 7.0, "seed": _next_seed()})
		_add_effect({"type": "smoke", "pos": pos, "vel": Vector2(0, -10.0), "life": 1.4, "max_life": 1.4, "radius": 10.0, "seed": _next_seed()})
	else:
		_spawn_explosion_effects(pos, radius)
		_add_decal({"type": "crater", "pos": pos, "life": 999.0, "radius": radius * 0.34})
	_emit_event({"type": "explosion", "pos": pos, "radius": radius, "shell": is_shell, "weapon": p.weapon_id, "throwable": is_throw})
	# Armor hit: rockets, shells, ATGMs and thrown weapons against vehicles.
	for v in vehicles:
		if not v.alive or v.team == p.team:
			continue
		if v.pos.distance_to(pos) > maxf(32.0, v.radius + 6.0):
			continue
		if is_throw:
			_hit_vehicle_with_throwable(v, p, pos)
		elif is_armor_hit:
			_hit_tank_with_rocket(v, p, pos, "top" if (p.kind == "atgm" or p.top_attack) else "")
	# Cache each man's pre-blast wall protection so a fresh breach does not erase it.
	var blast_factors: Dictionary = {}
	for s0 in soldiers:
		var bf0: float = 1.0
		for bld0 in buildings:
			if (bld0.rect as Rect2).grow(4.0).has_point(s0.pos):
				bf0 = (bld0 as CFBuilding).blast_factor_at(pos, s0.pos, s0.floor_level)
				break
		blast_factors[s0.id] = bf0
	# Building damage: any intact building near the impact takes a heavy hit.
	var hit_b: CFBuilding = null
	if is_armor_hit:
		hit_b = _building_at_point(pos, 16.0)
		if hit_b != null and hit_b.state < CF.BuildingState.GROUND_CLEARED:
			_damage_building(pos, hit_b, p, {})
		else:
			hit_b = null
	# Blast and fragments against exposed soldiers. Men on the far side of a wall in the
	# hit building take much less harm; men in the hit room take full blast and fragments.
	for s in soldiers:
		if not s.is_effective() or s.team == p.team:
			continue
		var d: float = s.pos.distance_to(pos)
		if d <= radius + 70.0:
			var falloff: float = clampf(1.0 - d / (radius + 70.0), 0.0, 1.0)
			var bf_sup: float = float(blast_factors.get(s.id, 1.0)) if hit_b != null else 1.0
			apply_suppression(s, (58.0 if is_shell else 42.0) * (0.4 + 0.6 * falloff) * (0.5 + 0.5 * bf_sup))
		if d <= radius:
			var raw: float = base_dmg * (1.0 - 0.72 * pow(d / radius, 1.2))
			var exposure: float = get_exposure(s, pos)
			var bf: float = float(blast_factors.get(s.id, 1.0))
			var dmg: float = raw * maxf(0.24, exposure) * bf
			apply_damage_to_soldier(s, dmg, p.owner_soldier_id, p.team, p.owner_unit_id, p.kind, p.owner_vehicle_id)

func _damage_building(hit_pos: Vector2, b: CFBuilding = null, proj: CFProjectile = null, opts: Dictionary = {}) -> Dictionary:
	building_hits += 1
	var hit_b: CFBuilding = b
	if hit_b == null:
		hit_b = _building_at_point(hit_pos, 16.0)
	if hit_b == null:
		return {}
	if hit_b.state == CF.BuildingState.GROUND_CLEARED:
		return {}
	var bi: int = _building_index(hit_b)
	var kind: String = String(opts.get("kind", "rpg" if (proj != null and proj.kind in ["rocket", "atgm", "rocket_pod", "grenade", "molotov"]) else "shell"))
	var sdamage: float = float(opts.get("structural_damage", CFBuilding.HARD_HIT_SHELL if kind in ["shell", "tank", "cannon"] else CFBuilding.HARD_HIT_RPG))
	var old_state: int = hit_b.state
	var res: Dictionary = hit_b.take_heavy_hit(hit_pos, {"kind": kind, "structural_damage": sdamage, "skip_stage": bool(opts.get("skip_stage", false))})
	res["building"] = hit_b
	var new_state: int = hit_b.state
	var bp: Vector2 = hit_pos
	for br0 in res["breaches"]:
		var br: Dictionary = br0
		_add_rubble_for_breach(hit_b, br, new_state)
		_emit_event({"type": "breach", "pos": br["pos"], "building": bi, "inner": bool(br.get("inner", false))})
	if res["breach"] != null:
		bp = (res["breach"] as Dictionary)["pos"]
	# Dust and debris thrown out for several seconds.
	for i in range(12):
		var off: Vector2 = Vector2(rng.randf_range(-55.0, 55.0), rng.randf_range(-30.0, 30.0))
		_add_effect({"type": "dust", "pos": bp + off, "vel": Vector2(rng.randf_range(-9.0, 9.0), rng.randf_range(-16.0, -3.0)), "life": rng.randf_range(2.4, 4.6), "max_life": 4.6, "radius": rng.randf_range(14.0, 26.0), "seed": _next_seed()})
	for i in range(10):
		var ang: float = rng.randf_range(-PI, 0.0)
		_add_effect({"type": "debris", "pos": bp, "vel": Vector2(cos(ang), sin(ang)) * rng.randf_range(30.0, 95.0), "life": rng.randf_range(0.5, 1.1), "max_life": 1.1, "radius": rng.randf_range(3.0, 6.0), "seed": _next_seed()})
	_apply_dust_to_occupants(hit_b, float(opts.get("dust", 3.5)), hit_pos)
	if new_state == CF.BuildingState.PARTIALLY_COLLAPSED and old_state < CF.BuildingState.PARTIALLY_COLLAPSED:
		_collapse_occupants(hit_b, hit_pos, res)
	if new_state != old_state:
		_on_state_changed(hit_b, old_state, hit_pos)
	else:
		_rebuild_nav(Rect2(hit_pos - Vector2(140.0, 140.0), Vector2(280.0, 280.0)), false)
		_invalidate_los()
	# A hit can start a fire inside; it spreads slowly, burns out and can clear the ground.
	if new_state < CF.BuildingState.GROUND_CLEARED:
		var fire_opt = opts.get("force_fire", null)
		var chance: float = 0.55 if new_state >= CF.BuildingState.DAMAGED else 0.28
		var do_fire: bool = bool(fire_opt) if fire_opt != null else rng.randf() < chance
		if do_fire and hit_b.fires.size() < CFBuilding.FIRE_MAX_NODES:
			var fp: Vector2 = Vector2(clampf(hit_pos.x, hit_b.rect.position.x + 14.0, hit_b.rect.end.x - 14.0), clampf(hit_pos.y, hit_b.rect.position.y + 14.0, hit_b.rect.end.y - 14.0))
			var nf: Dictionary = hit_b.ignite_fire(fp, 0)
			if not nf.is_empty():
				_fire_epoch += 1
				_invalidate_los()
				_emit_event({"type": "fire_started", "pos": fp, "building": bi})
	res["fire_count"] = hit_b.fires.size()
	return res

func _spawn_explosion_effects(pos: Vector2, radius: float) -> void:
	_add_effect({"type": "explosion", "pos": pos, "vel": Vector2.ZERO, "life": 0.55, "max_life": 0.55, "radius": radius, "seed": _next_seed()})
	for i in range(9):
		var ang: float = rng.randf_range(0.0, TAU)
		var dist: float = rng.randf_range(radius * 0.15, radius * 0.7)
		var off: Vector2 = Vector2(cos(ang), sin(ang)) * dist
		_add_effect({"type": "smoke", "pos": pos + off * 0.4, "vel": off * 0.35 + Vector2(0, -8.0), "life": rng.randf_range(1.6, 3.2), "max_life": 3.2, "radius": rng.randf_range(12.0, 24.0), "seed": _next_seed()})
	for i in range(8):
		var ang2: float = rng.randf_range(0.0, TAU)
		_add_effect({"type": "debris", "pos": pos, "vel": Vector2(cos(ang2), sin(ang2)) * rng.randf_range(40.0, 110.0), "life": rng.randf_range(0.4, 0.9), "max_life": 0.9, "radius": rng.randf_range(2.5, 5.0), "seed": _next_seed()})
	for i in range(6):
		var ang3: float = rng.randf_range(-PI, 0.0)
		_add_effect({"type": "spark", "pos": pos, "vel": Vector2(cos(ang3), sin(ang3)) * rng.randf_range(50.0, 140.0), "life": rng.randf_range(0.2, 0.45), "max_life": 0.45, "radius": 3.0, "seed": _next_seed()})

# ---------------------------------------------------------------------------
# Effects and decals
# ---------------------------------------------------------------------------

func _next_seed() -> int:
	_effect_counter += 1
	return _effect_counter

func _add_effect(e: Dictionary) -> void:
	if effects.size() >= 260:
		effects.pop_front()
	effects.append(e)

func _add_decal(d: Dictionary) -> void:
	if decals.size() >= 190:
		decals.pop_front()
	decals.append(d)

func _update_effects(dt: float) -> void:
	var i: int = 0
	while i < effects.size():
		var e: Dictionary = effects[i]
		e["life"] = float(e["life"]) - dt
		if float(e["life"]) <= 0.0:
			effects.remove_at(i)
			continue
		e["pos"] = (e["pos"] as Vector2) + (e["vel"] as Vector2) * dt
		i += 1
	# Smoke, fire embers and ruin dust from every building with active damage or fires.
	var any_fire: bool = false
	for b in buildings:
		if (b as CFBuilding).fires.size() > 0:
			any_fire = true
			break
	_building_smoke_timer -= dt
	if _building_smoke_timer <= 0.0:
		if any_fire:
			_building_smoke_timer = 0.20
			var live_fires: Array = []
			for b in buildings:
				for f in (b as CFBuilding).fires:
					live_fires.append(f)
			if live_fires.size() > 0:
				var f: Dictionary = live_fires[rng.randi_range(0, live_fires.size() - 1)]
				var fpos: Vector2 = f["pos"]
				_add_effect({"type": "smoke", "pos": fpos + Vector2(rng.randf_range(-8.0, 8.0), rng.randf_range(-8.0, 4.0)), "vel": Vector2(rng.randf_range(-5.0, 6.0), rng.randf_range(-24.0, -13.0)), "life": rng.randf_range(2.6, 4.0), "max_life": 4.0, "radius": rng.randf_range(15.0, 25.0), "seed": _next_seed()})
				if rng.randf() < 0.7:
					_add_effect({"type": "ember", "pos": fpos + Vector2(rng.randf_range(-10.0, 10.0), rng.randf_range(-8.0, 8.0)), "vel": Vector2(rng.randf_range(-6.0, 6.0), rng.randf_range(-28.0, -10.0)), "life": rng.randf_range(0.6, 1.2), "max_life": 1.2, "radius": 2.6, "seed": _next_seed()})
		else:
			_building_smoke_timer = 0.70
			for b in buildings:
				var bld: CFBuilding = b
				if bld.state <= CF.BuildingState.SCARRED:
					continue
				if bld.state == CF.BuildingState.GROUND_CLEARED:
					continue
				if rng.randf() > (0.85 if bld.state >= CF.BuildingState.PARTIALLY_COLLAPSED else 0.45):
					continue
				var origin: Vector2 = bld.rect.position + Vector2(rng.randf_range(30.0, bld.rect.size.x - 30.0), rng.randf_range(24.0, bld.rect.size.y - 24.0))
				if bld.breaches.size() > 0 and rng.randf() < 0.6:
					origin = bld.breaches[rng.randi_range(0, bld.breaches.size() - 1)]["pos"]
				var dark: bool = bld.state >= CF.BuildingState.PARTIALLY_COLLAPSED
				_add_effect({"type": "smoke" if dark else "dust", "pos": origin, "vel": Vector2(rng.randf_range(-6.0, 9.0), rng.randf_range(-20.0, -9.0)), "life": rng.randf_range(1.8, 3.2), "max_life": 3.2, "radius": rng.randf_range(10.0, 18.0), "seed": _next_seed()})
	# Smoke from the tank.
	for v in vehicles:
		if v.alive and v.hp < v.max_hp * 0.5:
			v.smoke_timer -= dt
			if v.smoke_timer <= 0.0:
				v.smoke_timer = 0.25
				_add_effect({"type": "smoke", "pos": v.pos + Vector2(rng.randf_range(-9.0, 9.0), rng.randf_range(-9.0, 4.0)), "vel": Vector2(rng.randf_range(-4.0, 4.0), -18.0), "life": 2.0, "max_life": 2.0, "radius": rng.randf_range(8.0, 13.0), "seed": _next_seed()})
		elif not v.alive:
			v.smoke_timer -= dt
			if v.smoke_timer <= 0.0:
				v.smoke_timer = 0.22
				_add_effect({"type": "smoke", "pos": v.pos + Vector2(rng.randf_range(-18.0, 18.0), rng.randf_range(-12.0, 10.0)), "vel": Vector2(rng.randf_range(-5.0, 6.0), -22.0), "life": 2.6, "max_life": 2.6, "radius": rng.randf_range(12.0, 21.0), "seed": _next_seed()})
				if rng.randf() < 0.5:
					_add_effect({"type": "ember", "pos": v.pos + Vector2(rng.randf_range(-14.0, 14.0), rng.randf_range(-9.0, 9.0)), "vel": Vector2(rng.randf_range(-5.0, 5.0), -24.0), "life": 0.8, "max_life": 0.8, "radius": 2.6, "seed": _next_seed()})

# ---------------------------------------------------------------------------
# Tactical squad AI (insurgents and militia always; US squad when us_ai_enabled)
# ---------------------------------------------------------------------------

## Queue one AI job per active squad at 4 Hz. Jobs run one per sim tick so the
## decision cost is spread across frames instead of spiking one tick.
func _queue_ai() -> void:
	var uids: Array[int] = [CF.UNIT_ALPHA, CF.UNIT_RED_CELL]
	if battle_size >= CF.SIZE_GRAND:
		uids = []
		for uid_i in range(units.size()):
			var uu: Dictionary = units[uid_i]
			if String(uu["kind"]) == "infantry" and not (uu["member_ids"] as Array).is_empty():
				uids.append(uid_i)
	for uid in uids:
		var unit: Dictionary = units[uid]
		if unit["kind"] != "infantry" or not unit_is_alive(uid):
			continue
		var team: int = int(unit["team"])
		if not ai_controls_team(team):
			continue
		if not _ai_queue.has(uid):
			_ai_queue.append(uid)

func _run_ai_job() -> void:
	_ai_jobs_this_tick = 0
	if _ai_queue.is_empty():
		return
	var uid: int = int(_ai_queue.pop_front())
	var unit: Dictionary = units[uid]
	if unit["kind"] != "infantry" or not unit_is_alive(uid):
		return
	var team: int = int(unit["team"])
	if not ai_controls_team(team):
		return
	_ai_update_unit(uid)
	_ai_jobs_this_tick = 1
	ai_jobs_total += 1
	ai_jobs_max_per_tick = maxi(ai_jobs_max_per_tick, _ai_jobs_this_tick)

## Immediate AI pass (kept for tools/tests; the sim step uses the spread queue).
func _update_ai() -> void:
	_queue_ai()
	while not _ai_queue.is_empty():
		_run_ai_job()

func _actor_for_entry(s: CFSoldier) -> String:
	if s.faction != "us_army" and s.faction != "insurgents":
		return ""
	var role_key: String = "rifleman"
	if s.is_leader:
		role_key = "leader"
	elif s.is_medic:
		role_key = "medic"
	elif s.weapon_id == "rpg":
		role_key = "rpg"
	elif s.weapon_id == "atgm":
		role_key = "atgm"
	elif s.weapon_id == "recoilless":
		role_key = "recoilless"
	elif s.weapon_id in ["saw", "pkm", "rpk"]:
		role_key = "mg"
	elif s.weapon_id in ["m14", "g3", "sks"]:
		role_key = "dmr"
	var actor_id: String = CFArt.actor_for_role(s.faction, role_key)
	if actor_id == "" or not CFArt.has_sheet("soldier", actor_id + ":stand"):
		actor_id = CFArt.actor_for_role(s.faction, "rifleman")
	if actor_id == "" or not CFArt.has_sheet("soldier", actor_id + ":stand"):
		return ""
	return actor_id

func _ai_move(unit_id: int, pos: Vector2, facing: float, frontage: float) -> void:
	issue_move_order(unit_id, pos, facing, frontage)
	units[unit_id]["ai_order_time"] = time

func _ai_update_unit(uid: int) -> void:
	var unit: Dictionary = units[uid]
	if String(unit["kind"]) == "mortar":
		return
	var team: int = int(unit["team"])
	var fac: Dictionary = CFFactions.get_faction(String(unit["faction"]))
	var effs: Array = []
	var ammo_frac: float = 0.0
	for mid in unit["member_ids"]:
		var s: CFSoldier = soldiers[mid]
		if s.is_effective():
			effs.append(s)
			ammo_frac += float(s.total_ammo()) / float(maxi(1, s.full_ammo()))
	var n: int = effs.size()
	if n == 0:
		return
	ammo_frac /= float(n)
	var centroid: Vector2 = unit_effective_centroid(uid)
	var leader_eff: bool = unit_leader_effective(uid)
	var avg_morale: float = unit_morale_avg(uid)
	if avg_morale < 34.0 and leader_eff and float(unit["rally_cd"]) <= 0.0:
		order_rally(uid)
	# Spotted enemies.
	var targets: Array = []
	var enemy_sum: Vector2 = Vector2.ZERO
	for e in soldiers:
		if e.is_effective() and e.team != team and e.spot_timer(team) > 0.001:
			targets.append(e)
			enemy_sum += e.pos
	# Low ammo: go to the team supply point when the enemy is not on top of us.
	if ammo_frac < 0.22 and not bool(unit["resupplying"]) and float(unit["suppress_timer"]) <= 0.0:
		var sp: Dictionary = supply_point_for_team(team)
		if not sp.is_empty() and int(sp["pool"]) > 0 and centroid.distance_to(sp["pos"]) > 70.0:
			var close_enemy: bool = false
			for e in targets:
				if (e as CFSoldier).pos.distance_to(centroid) < 190.0:
					close_enemy = true
					break
			if not close_enemy:
				if order_resupply(uid):
					return
	# Machine gunner available?
	var mg: CFSoldier = null
	for s in effs:
		var ms: CFSoldier = s
		if ms.weapon_class() == "lmg" and ms.total_ammo() > 0:
			mg = ms
			break
	if targets.size() > 0:
		var enemy_c: Vector2 = enemy_sum / float(targets.size())
		unit["ai_last_seen"] = enemy_c
		unit["ai_last_seen_time"] = time
		# Machine gun suppression fire on the enemy cluster.
		if mg != null and float(unit["ai_mg_cd"]) <= 0.0 and float(unit["suppress_timer"]) <= 0.0:
			var md: float = mg.pos.distance_to(enemy_c)
			if md >= 75.0 and md <= 560.0:
				var aim_jitter: Vector2 = enemy_c + Vector2(rng.randf_range(-12.0, 12.0), rng.randf_range(-12.0, 12.0))
				if order_suppress(uid, aim_jitter):
					unit["ai_mg_cd"] = 3.7
		if mode == "defense" and team == ai_team():
			_ai_defender_update(uid, targets)
			return
		if float(unit["ai_think"]) > 0.0:
			return
		unit["ai_think"] = 1.6
		if time - float(unit["ai_order_time"]) < 3.0 and bool(unit["has_order"]):
			return
		var dist_c: float = centroid.distance_to(enemy_c)
		var in_cover_n: int = 0
		for s in effs:
			if (s as CFSoldier).in_cover:
				in_cover_n += 1
		var desired: float = float(fac["desired_range"])
		if avg_morale < 30.0 and dist_c > 130.0:
			# Broken squads stop bounding forward and try to hold what cover they have.
			if not bool(unit["holding"]):
				issue_hold_order(uid)
				unit["ai_order_time"] = time
			return
		if dist_c > desired + 60.0 or (in_cover_n * 2 < n and dist_c > 125.0):
			var adv: Vector2 = _ai_choose_advance_target(uid, enemy_c, centroid)
			if adv != Vector2.INF:
				_ai_move(uid, adv, (enemy_c - adv).angle(), 1.0 if n >= 5 else 0.9)
			elif dist_c > desired + 90.0:
				var step_dir: Vector2 = (enemy_c - centroid).normalized()
				var fallback_pt: Vector2 = clamp_world(centroid + step_dir * minf(140.0, dist_c - desired), 40.0)
				if not nav_inf.is_blocked_point(fallback_pt):
					_ai_move(uid, fallback_pt, step_dir.angle(), 1.0)
				elif battle_size >= CF.SIZE_GRAND:
					_ai_move(uid, clamp_world(nav_inf.nearest_free_world(fallback_pt), 32.0), step_dir.angle(), 1.0)
		elif in_cover_n * 2 < n and dist_c > 95.0:
			unit["ai_think"] = 2.2
			issue_hold_order(uid)
			unit["ai_order_time"] = time
		else:
			var face_ang: float = (enemy_c - centroid).angle()
			if absf(CF.angle_diff(face_ang, float(unit["order_facing"]))) > 0.5 and not bool(unit["holding"]):
				_ai_move(uid, float(unit["order_pos"]) if bool(unit["has_order"]) else centroid, face_ang, float(unit["order_frontage"]))
				unit["holding"] = true
		return
	# A body in sight put the squad on alert: go to the kill spot.
	if CFBodyAlarm.is_alert(time, float(unit["body_alert_until"])):
		if float(unit["ai_think"]) > 0.0:
			return
		unit["ai_think"] = 1.4
		if time - float(unit["ai_order_time"]) < 2.6:
			return
		var bp: Vector2 = unit["body_alert_pos"]
		if centroid.distance_to(bp) <= CFBodyAlarm.ARRIVE_PX:
			_ai_move(uid, bp, (bp - centroid).angle(), float(unit["order_frontage"]))
			return
		var adv_alert: Vector2 = _ai_choose_advance_target(uid, bp, centroid)
		if adv_alert != Vector2.INF:
			_ai_move(uid, adv_alert, (bp - adv_alert).angle(), 1.0)
			return
		var d_alert: Vector2 = (bp - centroid).normalized()
		var step_alert: Vector2 = clamp_world(centroid + d_alert * minf(140.0, centroid.distance_to(bp)), 40.0)
		if nav_inf.is_blocked_point(step_alert):
			step_alert = clamp_world(nav_inf.nearest_free_world(step_alert), 32.0)
		_ai_move(uid, step_alert, d_alert.angle(), 1.0)
		return
	# No spotted enemy. Push toward last known position if contact was recent.
	var since_seen: float = time - float(unit["ai_last_seen_time"])
	if since_seen < 8.0 and (unit["ai_last_seen"] as Vector2) != Vector2.INF:
		if float(unit["ai_think"]) > 0.0:
			return
		unit["ai_think"] = 1.8
		if time - float(unit["ai_order_time"]) < 2.6:
			return
		var last_pos: Vector2 = unit["ai_last_seen"]
		var adv2: Vector2 = _ai_choose_advance_target(uid, last_pos, centroid)
		if adv2 != Vector2.INF:
			_ai_move(uid, adv2, (last_pos - adv2).angle(), 1.0)
		elif centroid.distance_to(last_pos) > 60.0:
			var d2: Vector2 = (last_pos - centroid).normalized()
			var step2: Vector2 = clamp_world(centroid + d2 * 100.0, 40.0)
			if battle_size >= CF.SIZE_GRAND and nav_inf.is_blocked_point(step2):
				step2 = clamp_world(nav_inf.nearest_free_world(step2), 32.0)
			_ai_move(uid, step2, d2.angle(), 1.0)
		return
	if mode == "defense" and team == ai_team():
		_ai_defender_update(uid, targets)
		return
	if mode == "attack" and team == ai_team():
		_ai_attack_advance(uid, centroid)
		return
	if battle_size >= CF.SIZE_GRAND and mode == "firefight":
		_ai_grand_firefight(uid, team, centroid)
		return
	if float(unit["ai_think"]) > 0.0:
		return
	unit["ai_think"] = 2.0
	if time - float(unit["ai_order_time"]) < 2.4:
		return
	if us_ai_enabled:
		# Both sides are under AI control: bound forward to a staging line, then hold in cover.
		# Contact and the fight itself are handled by the spotting branch above.
		var staging: Vector2 = map_us_stage() if team == CF.Team.US else map_ins_stage()
		var on_line: bool = (team == CF.Team.US and centroid.x >= staging.x - 10.0) or (team == CF.Team.INS and centroid.x <= staging.x + 5.0)
		if on_line:
			return
		var goal: Vector2 = _ai_stage_target(uid, staging, centroid)
		if goal == Vector2.INF:
			return
		if centroid.distance_to(goal) > 35.0:
			_ai_move(uid, goal, 0.0 if team == CF.Team.US else PI, 1.0)
		return
	if team != CF.Team.INS:
		return
	# Player game: the cell holds, probes if the player is passive, then pushes by bounds.
	if not bool(unit["ai_probe_done"]) and time >= 14.0 and not bool(units[CF.UNIT_ALPHA]["ever_ins"]):
		unit["ai_probe_done"] = true
		_ai_move(uid, map_ins_probe(), PI, 1.05)
		return
	if not bool(unit["ai_probe_done"]):
		return
	if unit_effective_count(CF.UNIT_ALPHA) <= 2 and not bool(unit["ai_fallback"]):
		unit["ai_fallback"] = true
		_ai_move(uid, map_ins_fallback(), PI, 1.1)
		return
	unit["ai_push_timer"] = float(unit["ai_push_timer"]) + 1.0
	if float(unit["ai_push_timer"]) >= 3.0:
		unit["ai_push_timer"] = 0.0
		var us_c: Vector2 = unit_effective_centroid(CF.UNIT_ALPHA)
		if unit_effective_count(CF.UNIT_ALPHA) <= 0:
			for vv in vehicles:
				if vv.alive and vv.team == CF.Team.US:
					us_c = vv.pos
					break
		var to_us: Vector2 = us_c - centroid
		if to_us.length() > 150.0:
			var dest2: Vector2 = centroid + to_us.normalized() * minf(150.0, to_us.length() - 100.0)
			var goal2: Vector2 = _ai_choose_advance_target(uid, us_c, centroid)
			if goal2 == Vector2.INF:
				goal2 = clamp_world(dest2, 36.0)
			_ai_move(uid, goal2, to_us.angle(), 1.0)

## Pick each grand-battle squad's sector. Squads rotate across the objectives and
## take a small lateral offset so two squads do not stack on the same spot.
func _grand_squad_target(uid: int, team: int, centroid: Vector2) -> Vector2:
	var squads: Array[int] = team_squad_ids(team)
	var sidx: int = squads.find(uid)
	if sidx < 0:
		sidx = 0
	if not objectives.is_empty():
		var oi: int = sidx % objectives.size()
		if objectives.size() > 4 and team == CF.Team.INS:
			oi = (sidx + 4) % objectives.size()
		var o: Dictionary = objectives[oi]
		var base: Vector2 = o["pos"]
		var off_y: float = (float(sidx) - 1.5) * 42.0
		var lane: Vector2 = base + Vector2(0.0, off_y)
		if lane.distance_to(centroid) < 85.0:
			lane = base + Vector2(0.0, 46.0 if sidx % 2 == 0 else -46.0)
		return clamp_world(lane, 55.0)
	var enemy_team: int = 1 - team
	var best: Vector2 = map_ins_hold() if team == CF.Team.US else map_us_hold()
	var best_d: float = 1.0e20
	for e in soldiers:
		if e.is_effective() and e.team == enemy_team:
			var d: float = centroid.distance_to(e.pos)
			if d < best_d:
				best_d = d
				best = e.pos
	return best

## Firefight AI for 32 vs 32: every squad advances toward its assigned sector,
## using cover bounds when possible and a free-world step when the path is blocked.
func _ai_grand_firefight(uid: int, team: int, centroid: Vector2) -> void:
	var unit: Dictionary = units[uid]
	if float(unit["ai_think"]) > 0.0:
		return
	unit["ai_think"] = 1.5
	if time - float(unit["ai_order_time"]) < 2.2 and bool(unit["has_order"]):
		return
	# Finish the current bound before issuing another order.
	if not bool(unit["holding"]):
		var moving_n: int = 0
		for mid in unit["member_ids"]:
			var ms: CFSoldier = soldiers[int(mid)]
			if ms.is_effective() and ms.has_move_target:
				moving_n += 1
		if moving_n > 0 and time - float(unit["ai_order_time"]) < 8.0:
			return
	var target: Vector2 = _grand_squad_target(uid, team, centroid)
	var dist: float = centroid.distance_to(target)
	if dist <= 95.0:
		if not bool(unit["holding"]):
			issue_hold_order(uid)
			unit["ai_order_time"] = time
		return
	var adv: Vector2 = _ai_choose_advance_target(uid, target, centroid)
	if adv != Vector2.INF and centroid.distance_to(adv) >= 55.0:
		_ai_move(uid, adv, (target - adv).angle(), 1.0 if unit_effective_count(uid) >= 5 else 0.9)
		return
	if dist > 80.0:
		var dir: Vector2 = (target - centroid).normalized()
		var step: float = minf(150.0, dist - 60.0)
		var pt: Vector2 = clamp_world(centroid + dir * step, 40.0)
		if nav_inf.is_blocked_point(pt):
			pt = clamp_world(nav_inf.nearest_free_world(pt), 32.0)
		_ai_move(uid, pt, (target - pt).angle(), 1.0 if unit_effective_count(uid) >= 5 else 0.9)

## Pick a cover spot near the enemy that is good for the squad's next bound.
func _ai_choose_advance_target(unit_id: int, enemy_pos: Vector2, centroid: Vector2) -> Vector2:
	if battle_size >= CF.SIZE_GRAND:
		return _ai_choose_advance_target_grand(unit_id, enemy_pos, centroid)
	return _ai_choose_advance_target_small(unit_id, enemy_pos, centroid)

## Grand-battle cover pick: only inspect spots in the 430 px grid box around
## the squad, then apply the same score and cover rules.
func _ai_choose_advance_target_grand(unit_id: int, enemy_pos: Vector2, centroid: Vector2) -> Vector2:
	var fac: Dictionary = CFFactions.get_faction(String(units[unit_id]["faction"]))
	var ideal: float = float(fac["desired_range"])
	var c0: Vector2i = _spot_cell(centroid - Vector2(430.0, 430.0))
	var c1: Vector2i = _spot_cell(centroid + Vector2(430.0, 430.0))
	var cands: Array = []
	for cy in range(c0.y, c1.y + 1):
		for cx in range(c0.x, c1.x + 1):
			var bucket: Variant = _spot_grid.get(Vector2i(cx, cy))
			if not (bucket is Array):
				continue
			for si in (bucket as Array):
				var sp: Dictionary = cover_spots[int(si)]
				if int(sp.get("floor", 0)) != 0:
					continue
				var p: Vector2 = sp["pos"]
				var d_self: float = centroid.distance_to(p)
				if d_self > 430.0 or d_self < 42.0:
					continue
				var d_enemy: float = p.distance_to(enemy_pos)
				if d_enemy < 165.0 or d_enemy > 360.0:
					continue
				if not _spot_usable(sp):
					continue
				var interior: bool = bool(sp.get("interior", false))
				var cid: int = -1 if interior else int(sp["cover_id"])
				var occ: int = int(sp["occupant"])
				if occ != -1:
					var os: CFSoldier = soldiers[occ]
					if os.is_effective() and os.unit_id != unit_id:
						continue
				var to_e: Vector2 = enemy_pos - p
				var align: float = 0.0
				if to_e.length() > 1.0:
					align = to_e.normalized().dot(sp["out_dir"])
				var score: float = absf(d_enemy - ideal) * 0.9 + d_self * 0.45 - align * 30.0
				if cid == -1:
					score += 6.0
				cands.append([score, p, interior])
	# Expensive checks (indoor lane clearance and line of sight) only run for
	# the best few candidates, so one squad order stays cheap on the big map.
	cands.sort_custom(func(a, b): return float(a[0]) < float(b[0]))
	var best: Vector2 = Vector2.INF
	var best_score: float = 1.0e20
	var tested: int = 0
	for cv in cands:
		if tested >= 5:
			break
		var p2: Vector2 = cv[1]
		if bool(cv[2]) and not nav_inf.is_clear_path(centroid, p2):
			continue
		tested += 1
		var score2: float = float(cv[0])
		if has_los(p2, enemy_pos, 0, 0):
			score2 -= 14.0
		if score2 < best_score:
			best_score = score2
			best = p2
	return best

func _ai_choose_advance_target_small(unit_id: int, enemy_pos: Vector2, centroid: Vector2) -> Vector2:
	var best: Vector2 = Vector2.INF
	var best_score: float = 1.0e20
	var fac: Dictionary = CFFactions.get_faction(String(units[unit_id]["faction"]))
	var ideal: float = float(fac["desired_range"])
	for sp in cover_spots:
		if int(sp.get("floor", 0)) != 0:
			continue
		if not _spot_usable(sp):
			continue
		var cid: int = int(sp["cover_id"]) if not bool(sp.get("interior", false)) else -1
		var occ: int = int(sp["occupant"])
		if occ != -1:
			var os: CFSoldier = soldiers[occ]
			if os.is_effective() and os.unit_id != unit_id:
				continue
		var p: Vector2 = sp["pos"]
		var d_enemy: float = p.distance_to(enemy_pos)
		if d_enemy < 165.0 or d_enemy > 360.0:
			continue
		var d_self: float = centroid.distance_to(p)
		if d_self > 430.0 or d_self < 42.0:
			continue
		var to_e: Vector2 = enemy_pos - p
		var align: float = 0.0
		if to_e.length() > 1.0:
			align = to_e.normalized().dot(sp["out_dir"])
		var score: float = absf(d_enemy - ideal) * 0.9 + d_self * 0.45 - align * 30.0
		if has_los(p, enemy_pos, 0, 0):
			score -= 14.0
		if cid == -1:
			score += 6.0
		if score < best_score:
			best_score = score
			best = p
	return best

## Pick the next cover spot on the way to a staging point (no enemy spotted yet).
func _ai_stage_target(unit_id: int, staging: Vector2, centroid: Vector2) -> Vector2:
	var best: Vector2 = Vector2.INF
	var best_score: float = 1.0e20
	var cands: Array = cover_spots
	if battle_size >= CF.SIZE_GRAND and not _spot_grid.is_empty():
		if centroid.distance_to(staging) > 565.0:
			return best
		cands = []
		var sc0: Vector2i = _spot_cell(staging - Vector2(260.0, 260.0))
		var sc1: Vector2i = _spot_cell(staging + Vector2(260.0, 260.0))
		for scy in range(sc0.y, sc1.y + 1):
			for scx in range(sc0.x, sc1.x + 1):
				var sbt: Variant = _spot_grid.get(Vector2i(scx, scy))
				if not (sbt is Array):
					continue
				for si in (sbt as Array):
					cands.append(cover_spots[int(si)])
	for sp in cands:
		if int(sp.get("floor", 0)) != 0:
			continue
		if not _spot_usable(sp):
			continue
		var cid: int = int(sp["cover_id"]) if not bool(sp.get("interior", false)) else -1
		var occ: int = int(sp["occupant"])
		if occ != -1:
			var os: CFSoldier = soldiers[occ]
			if os.is_effective() and os.unit_id != unit_id:
				continue
		var p: Vector2 = sp["pos"]
		var d_self: float = centroid.distance_to(p)
		if d_self < 40.0 or d_self > 300.0:
			continue
		if p.distance_to(staging) > 260.0:
			continue
		var score: float = p.distance_to(staging) + d_self * 0.3
		if cid == -1:
			score += 8.0
		if score < best_score:
			best_score = score
			best = p
	return best

func map_us_stage() -> Vector2:
	match map_id:
		CFMaps.DISTRICT_ID:
			return Vector2(620.0, 540.0)
		CFMaps.VALLEY_ID:
			return Vector2(820.0, 720.0)
		CFMaps.CITADEL_ID:
			return Vector2(1400.0, 1500.0)
		CFMaps.GRAND_ID:
			return Vector2(1400.0, 4080.0)
	return Vector2(430.0, 520.0)

func map_ins_stage() -> Vector2:
	match map_id:
		CFMaps.DISTRICT_ID:
			return Vector2(1300.0, 540.0)
		CFMaps.VALLEY_ID:
			return Vector2(1740.0, 720.0)
		CFMaps.CITADEL_ID:
			return Vector2(2700.0, 1500.0)
		CFMaps.GRAND_ID:
			return Vector2(6790.0, 4080.0)
	return Vector2(760.0, 410.0)

func map_ins_probe() -> Vector2:
	match map_id:
		CFMaps.DISTRICT_ID:
			return Vector2(960.0, 540.0)
		CFMaps.VALLEY_ID:
			return Vector2(1280.0, 720.0)
		CFMaps.CITADEL_ID:
			return Vector2(1800.0, 1500.0)
		CFMaps.GRAND_ID:
			return Vector2(3200.0, 4080.0)
	return Vector2(640.0, 466.0)

func map_ins_fallback() -> Vector2:
	match map_id:
		CFMaps.DISTRICT_ID:
			return Vector2(1500.0, 540.0)
		CFMaps.VALLEY_ID:
			return Vector2(2100.0, 720.0)
		CFMaps.CITADEL_ID:
			return Vector2(3300.0, 1500.0)
		CFMaps.GRAND_ID:
			return Vector2(7000.0, 4080.0)
	return Vector2(884.0, 384.0)

func map_us_hold() -> Vector2:
	match map_id:
		CFMaps.DISTRICT_ID:
			return Vector2(180.0, 540.0)
		CFMaps.VALLEY_ID:
			return Vector2(260.0, 720.0)
		CFMaps.CITADEL_ID:
			return Vector2(200.0, 1500.0)
		CFMaps.GRAND_ID:
			return Vector2(200.0, 4080.0)
	return Vector2(206.0, 592.0)

func map_ins_hold() -> Vector2:
	match map_id:
		CFMaps.DISTRICT_ID:
			return Vector2(1740.0, 540.0)
		CFMaps.VALLEY_ID:
			return Vector2(2300.0, 720.0)
		CFMaps.CITADEL_ID:
			return Vector2(3900.0, 1500.0)
		CFMaps.GRAND_ID:
			return Vector2(7992.0, 4080.0)
	return Vector2(838.0, 390.0)

func _nearest_objective_index(pos: Vector2) -> int:
	var best: int = -1
	var best_d: float = 1.0e20
	for i in range(objectives.size()):
		var d: float = pos.distance_to(objectives[i]["pos"])
		if d < best_d:
			best_d = d
			best = i
	return best

func objectives_owned_by(team: int) -> int:
	var n: int = 0
	for o in objectives:
		if int(o["owner_team"]) == team:
			n += 1
	return n

func all_objectives_owned_by(team: int) -> bool:
	if objectives.is_empty():
		return false
	return objectives_owned_by(team) == objectives.size()

func _defender_pick_spot(from_pos: Vector2, approach: Vector2, used: Dictionary, objective_idx: int = -1) -> Dictionary:
	var best: Dictionary = {}
	var best_score: float = 1.0e20
	var road: Rect2 = Rect2()
	var md: Dictionary = CFMaps.get_map(map_id)
	road = md.get("road_rect", Rect2())
	var grand_fast: bool = battle_size >= CF.SIZE_GRAND and not _spot_grid.is_empty()
	var candidates: Array = cover_spots
	if grand_fast:
		candidates = []
		var seen: Dictionary = {}
		var box_objs: Array[int] = []
		if objective_idx >= 0 and objective_idx < objectives.size():
			box_objs.append(objective_idx)
		else:
			for oi0 in range(objectives.size()):
				box_objs.append(oi0)
		for oi1 in box_objs:
			var op: Vector2 = objectives[oi1]["pos"]
			var cc0: Vector2i = _spot_cell(op - Vector2(250.0, 250.0))
			var cc1: Vector2i = _spot_cell(op + Vector2(250.0, 250.0))
			for cy in range(cc0.y, cc1.y + 1):
				for cx in range(cc0.x, cc1.x + 1):
					var bk: Variant = _spot_grid.get(Vector2i(cx, cy))
					if not (bk is Array):
						continue
					for si_v in (bk as Array):
						var si_i: int = int(si_v)
						if seen.has(si_i):
							continue
						seen[si_i] = true
						candidates.append(cover_spots[si_i])
	for sp in candidates:
		if int(sp.get("floor", 0)) != 0:
			continue
		if not _spot_usable(sp):
			continue
		var sid: int = int(sp["id"])
		if used.has(sid):
			continue
		var occ: int = int(sp["occupant"])
		if occ != -1:
			var os: CFSoldier = soldiers[occ]
			if os.is_effective():
				continue
		var p: Vector2 = sp["pos"]
		var oi: int = _nearest_objective_index(p)
		if oi < 0:
			continue
		if objective_idx >= 0 and oi != objective_idx:
			continue
		var opos: Vector2 = objectives[oi]["pos"]
		var d_obj: float = p.distance_to(opos)
		if d_obj > 250.0:
			continue
		var score: float = absf(d_obj - 95.0) * 0.7 + from_pos.distance_to(p) * 0.15 + p.distance_to(approach) * 0.04
		if (not grand_fast or p.distance_to(approach) <= 1600.0) and has_los(p, approach):
			score -= 35.0
		if road.size.x > 0.0 and road.grow(60.0).has_point(p):
			score -= 12.0
		var overlap: int = 0
		var too_close: bool = false
		for uid_spot in used:
			var usp: Dictionary = cover_spots[int(uid_spot)]
			var d_other: float = p.distance_to(usp["pos"])
			if d_other < 28.0:
				too_close = true
				break
			if d_other <= 175.0:
				overlap += 1
		if too_close:
			continue
		score -= float(mini(3, overlap)) * 8.0
		if score < best_score:
			best_score = score
			best = sp
	return best

## Defense mode: place AI defenders in cover around objectives at the start.
func _ai_defender_deploy() -> void:
	defender_deploy_count = 0
	var team: int = ai_team()
	var approach: Vector2 = map_us_hold() if player_side == CF.Team.US else map_ins_hold()
	var used: Dictionary = {}
	var grand: bool = battle_size >= CF.SIZE_GRAND
	var man_idx: int = 0
	for uid in range(units.size()):
		var unit: Dictionary = units[uid]
		if int(unit["team"]) != team or String(unit["kind"]) != "infantry":
			continue
		var placed: int = 0
		for mid in unit["member_ids"]:
			var s: CFSoldier = soldiers[int(mid)]
			if not s.is_effective():
				continue
			var pref: int = man_idx % maxi(1, objectives.size()) if grand else -1
			var spot: Dictionary = _defender_pick_spot(s.pos, approach, used, pref)
			if spot.is_empty() and grand:
				spot = _defender_pick_spot(s.pos, approach, used, -1)
			if spot.is_empty():
				continue
			_release_soldier_cover(s)
			s.pos = spot["pos"]
			s.assigned_spot = int(spot["id"])
			spot["occupant"] = s.id
			s.in_cover = true
			s.facing = (approach - s.pos).angle()
			s.defender_objective = _nearest_objective_index(s.pos)
			s.defender_reinforcing = false
			s.defender_post = s.pos
			s.moving = false
			s.has_move_target = false
			s.path = PackedVector2Array()
			s.path_index = 0
			used[int(spot["id"])] = true
			defender_deploy_count += 1
			placed += 1
			man_idx += 1
		if placed > 0:
			var c: Vector2 = unit_effective_centroid(uid)
			unit["order_pos"] = c
			unit["order_facing"] = (approach - c).angle()
			unit["has_order"] = true
			unit["holding"] = true
			unit["ai_order_time"] = time

## Defense mode: hold posts and face the nearest threat. Reinforcements are handled by _update_defender_ai.
func _ai_defender_update(uid: int, targets: Array) -> void:
	var unit: Dictionary = units[uid]
	var centroid: Vector2 = unit_effective_centroid(uid)
	var face: float = float(unit["order_facing"])
	if targets.size() > 0:
		var sum: Vector2 = Vector2.ZERO
		for e in targets:
			sum += (e as CFSoldier).pos
		face = (sum / float(targets.size()) - centroid).angle()
	else:
		var approach: Vector2 = map_us_hold() if player_side == CF.Team.US else map_ins_hold()
		face = (approach - centroid).angle()
	unit["holding"] = true
	unit["has_order"] = true
	unit["order_pos"] = centroid
	unit["order_facing"] = face
	unit["ai_order_time"] = time
	unit["ai_think"] = 1.2

## Defense mode: send 1-2 defenders from quieter objectives to a sector under heavy fire.
func _update_defender_ai(dt: float) -> void:
	if mode != "defense" or objectives.is_empty():
		return
	defender_reinforce_cd = maxf(0.0, defender_reinforce_cd - dt)
	for i in range(defender_heat.size()):
		defender_heat[i] = maxf(0.0, defender_heat[i] - dt * 0.6)
	var team: int = ai_team()
	for s in soldiers:
		if s.team == team and s.is_effective() and s.defender_reinforcing:
			if not s.has_move_target or s.pos.distance_to(s.move_target) <= 26.0:
				s.defender_reinforcing = false
				var sp: Dictionary = _nearest_spot_for_soldier(s)
				if not sp.is_empty():
					s.assigned_spot = int(sp["id"])
					sp["occupant"] = s.id
					s.in_cover = true
	var hot: int = -1
	var hot_threat: float = 0.0
	var quiet: int = -1
	var quiet_threat: float = 1.0e20
	for i in range(objectives.size()):
		var o: Dictionary = objectives[i]
		var enemy_n: int = 0
		for s in soldiers:
			if s.is_effective() and s.team == player_side and s.pos.distance_to(o["pos"]) <= float(o["radius"]) * 1.5:
				enemy_n += 1
		var threat: float = defender_heat[i] + float(enemy_n) * 12.0 + (10.0 if enemy_n > 0 else 0.0)
		if int(o["owner_team"]) != team and enemy_n > 0:
			threat += 20.0
		if threat > hot_threat:
			hot_threat = threat
			hot = i
		if threat < quiet_threat:
			quiet_threat = threat
			quiet = i
	if hot < 0 or hot_threat < 18.0 or defender_reinforce_cd > 0.0:
		return
	var hot_o: Dictionary = objectives[hot]
	var hot_def: int = 0
	for s in soldiers:
		if s.is_effective() and s.team == team and s.pos.distance_to(hot_o["pos"]) <= float(hot_o["radius"]) * 1.5:
			hot_def += 1
	if hot_def >= 4 and hot_threat < float(hot_def) * 10.0:
		return
	if quiet == hot:
		for i in range(objectives.size()):
			if i != hot and defender_heat[i] < quiet_threat:
				quiet = i
				quiet_threat = defender_heat[i]
	var quiet_pos: Vector2 = objectives[quiet]["pos"] if quiet >= 0 else hot_o["pos"]
	var cands: Array = []
	for s in soldiers:
		if not s.is_effective() or s.team != team:
			continue
		if s.pos.distance_to(hot_o["pos"]) <= float(hot_o["radius"]) * 1.2:
			continue
		if s.defender_reinforcing:
			continue
		cands.append(s)
	cands.sort_custom(func(a, b): return (a as CFSoldier).pos.distance_to(quiet_pos) < (b as CFSoldier).pos.distance_to(quiet_pos))
	var approach: Vector2 = map_us_hold() if player_side == CF.Team.US else map_ins_hold()
	var used: Dictionary = {}
	var moved: int = 0
	for s in cands:
		if moved >= 2:
			break
		var spot: Dictionary = _defender_pick_spot(hot_o["pos"], approach, used, hot)
		if spot.is_empty():
			continue
		_release_soldier_cover(s)
		s.defender_reinforcing = true
		s.defender_objective = hot
		s.defender_post = spot["pos"]
		s.move_target = spot["pos"]
		s.has_move_target = true
		s.path = nav_inf.find_path(s.pos, spot["pos"])
		s.path_index = 0
		s.stuck_time = 0.0
		s.moving = s.path.size() > 0 and s.pos.distance_to(spot["pos"]) > 4.0
		used[int(spot["id"])] = true
		moved += 1
	if moved > 0:
		defender_reinforcements += moved
		defender_last_reinforced = hot
		defender_reinforce_cd = 4.0
		_emit_event({"type": "defender_reinforce", "objective": hot, "count": moved, "pos": hot_o["pos"]})

## Attack mode: the AI attacker uses the same cover-advance and suppression logic as Firefight.
func _ai_attack_advance(uid: int, centroid: Vector2) -> void:
	var unit: Dictionary = units[uid]
	if float(unit["ai_think"]) > 0.0:
		return
	unit["ai_think"] = 1.8
	if time - float(unit["ai_order_time"]) < 2.4:
		return
	if battle_size >= CF.SIZE_GRAND:
		_ai_attack_advance_grand(uid, centroid)
		return
	var target: Vector2 = map_us_hold() if player_side == CF.Team.US else map_ins_hold()
	var pu: int = player_unit_id()
	if unit_is_alive(pu):
		target = unit_effective_centroid(pu)
	else:
		for o in objectives:
			if int(o["owner_team"]) == player_side:
				target = o["pos"]
				break
	var dist: float = centroid.distance_to(target)
	if dist <= 120.0:
		var face: float = (target - centroid).angle()
		if absf(CF.angle_diff(face, float(unit["order_facing"]))) > 0.4:
			_ai_move(uid, centroid, face, float(unit["order_frontage"]))
		unit["holding"] = true
		return
	var adv: Vector2 = _ai_choose_advance_target(uid, target, centroid)
	if adv != Vector2.INF:
		_ai_move(uid, adv, (target - adv).angle(), 1.0 if unit_effective_count(uid) >= 5 else 0.9)
	else:
		var dir: Vector2 = (target - centroid).normalized()
		var step: float = minf(150.0, dist - 100.0)
		var pt: Vector2 = clamp_world(centroid + dir * step, 40.0)
		if not nav_inf.is_blocked_point(pt):
			_ai_move(uid, pt, dir.angle(), 1.0)

## Grand-battle Attack AI: attackers split across the player's objectives and
## push in bounds. A blocked step uses the nearest free point, so squads never
## sit at spawn.
func _ai_attack_advance_grand(uid: int, centroid: Vector2) -> void:
	var unit: Dictionary = units[uid]
	var team: int = int(unit["team"])
	var target: Vector2 = Vector2.INF
	var objs: Array = []
	for o in objectives:
		if int(o["owner_team"]) == player_side:
			objs.append(o)
	if objs.is_empty():
		objs = objectives
	if not objs.is_empty():
		var squads: Array[int] = team_squad_ids(team)
		var sidx: int = squads.find(uid)
		if sidx < 0:
			sidx = 0
		var o: Dictionary = objs[sidx % objs.size()]
		target = (o["pos"] as Vector2) + Vector2(0.0, (float(sidx) - 1.5) * 42.0)
	else:
		for uidp in player_squad_ids():
			if unit_effective_count(uidp) > 0:
				target = unit_effective_centroid(uidp)
				break
	if target == Vector2.INF:
		target = map_us_hold() if player_side == CF.Team.US else map_ins_hold()
	target = clamp_world(target, 50.0)
	var dist: float = centroid.distance_to(target)
	if dist <= 110.0:
		var face: float = (target - centroid).angle()
		if absf(CF.angle_diff(face, float(unit["order_facing"]))) > 0.4:
			_ai_move(uid, centroid, face, float(unit["order_frontage"]))
		unit["holding"] = true
		return
	var adv: Vector2 = _ai_choose_advance_target(uid, target, centroid)
	if adv != Vector2.INF and centroid.distance_to(adv) >= 50.0:
		_ai_move(uid, adv, (target - adv).angle(), 1.0 if unit_effective_count(uid) >= 5 else 0.9)
		return
	var dir: Vector2 = (target - centroid).normalized()
	var step: float = minf(160.0, dist - 90.0)
	var pt: Vector2 = clamp_world(centroid + dir * step, 40.0)
	if nav_inf.is_blocked_point(pt):
		pt = clamp_world(nav_inf.nearest_free_world(pt), 32.0)
	_ai_move(uid, pt, dir.angle(), 1.0)

## Capture progress for objectives. Player and AI presence both count; contested stops progress.
func _update_objectives(dt: float) -> void:
	if objectives.is_empty():
		return
	for o in objectives:
		var p_n: int = 0
		var a_n: int = 0
		for s in soldiers:
			if not s.is_effective():
				continue
			if s.pos.distance_to(o["pos"]) <= float(o["radius"]):
				if s.team == player_side:
					p_n += 1
				elif s.team == ai_team():
					a_n += 1
		o["contested"] = p_n > 0 and a_n > 0
		if bool(o["contested"]):
			continue
		var owner: int = int(o["owner_team"])
		var ct: float = maxf(0.5, float(o["capture_time"]))
		if p_n > 0 and owner != player_side:
			o["control"] = float(o["control"]) + dt / ct
			if float(o["control"]) >= 1.0:
				o["owner_team"] = player_side
				o["control"] = 0.0
				_emit_event({"type": "objective_captured", "team": player_side, "objective": int(o["id"]), "pos": o["pos"]})
		elif a_n > 0 and owner != ai_team():
			o["control"] = float(o["control"]) - dt / ct
			if float(o["control"]) <= -1.0:
				o["owner_team"] = ai_team()
				o["control"] = 0.0
				_emit_event({"type": "objective_captured", "team": ai_team(), "objective": int(o["id"]), "pos": o["pos"]})
		else:
			var c: float = float(o["control"])
			if c > 0.0:
				o["control"] = maxf(0.0, c - dt * 0.25)
			elif c < 0.0:
				o["control"] = minf(0.0, c + dt * 0.25)

func _ensure_at_gunner() -> void:
	var unit: Dictionary = units[CF.UNIT_HORNET]
	if bool(unit["at_switched"]):
		return
	var living: Array = []
	for mid in unit["member_ids"]:
		var s: CFSoldier = soldiers[mid]
		if s.alive:
			living.append(s)
			if s.weapon_id == "rpg":
				return
	unit["at_switched"] = true
	if living.size() == 0:
		return
	var rockets: int = 0
	for mid in unit["member_ids"]:
		var d: CFSoldier = soldiers[mid]
		if d.weapon_id == "rpg":
			rockets = d.ammo_in_mag
			break
	var heir: CFSoldier = living[0]
	heir.weapon_id = "rpg"
	heir.role = "Rocket Gunner"
	heir.mag_size = 3
	heir.ammo_in_mag = rockets
	heir.ammo_reserve = 0
	heir.aim_target_id = -1
	heir.burst_left = 0
	heir.reload_timer = 0.0
	heir.fire_cooldown = 0.8
	_emit_event({"type": "at_gunner_switch", "pos": heir.pos})

# ---------------------------------------------------------------------------
# Victory, reports and events
# ---------------------------------------------------------------------------

func _set_result(res: String, reason: String) -> void:
	if result != "":
		return
	result = res
	result_reason = reason
	result_time = time
	mission_complete = res == player_result()
	game_over_serial += 1
	_emit_event({"type": "battle_end", "result": result})

# ---------------------------------------------------------------------------
# Civilians
# ---------------------------------------------------------------------------

## Spawn the civilians of this mission from the map's civilian zones: men,
## women and elders in small groups. A spot inside a building or a solid cover
## is skipped, so no civilian starts in a wall.
func _setup_civilians() -> void:
	civilians.clear()
	civilian_dead = 0
	civilian_dead_us = 0
	civilian_dead_ins = 0
	civilian_gunfire.clear()
	civilian_failed = false
	civilian_total = 0
	civilian_limit = CFCivilians.mission_limit(mission_id)
	var count: int = CFCivilians.mission_count(mission_id)
	if count <= 0:
		civilian_limit = 0
		return
	var doors: Array = _civ_doors()
	var blocked: Callable = func(p: Vector2) -> bool: return _civ_point_blocked(p) or CFCivRules.in_doorway(p, doors)
	var spawn: Array = CFCivRules.spawn_list(map_id, count, blocked, func(p: Vector2, pad: float) -> Vector2: return clamp_world(p, pad))
	for i in range(spawn.size()):
		var row: Dictionary = spawn[i]
		var p: Vector2 = row["pos"]
		civilians.append({
			"id": i,
			"pos": p,
			"home": p,
			"alive": true,
			"kind": String(row["kind"]),
			"zone": String(row["zone"]),
			"state": CFCivRules.IDLE,
			"dir": Vector2.from_angle(rng.randf_range(0.0, TAU)),
			"turn_timer": rng.randf_range(CFCivRules.WANDER_MIN_S, CFCivRules.WANDER_MAX_S),
			"cause": "",
		})
	civilian_total = civilians.size()

## True when a spot is inside a building or a solid cover, so a civilian never
## spawns in a wall.
func _civ_point_blocked(p: Vector2) -> bool:
	for b in buildings:
		if (b as CFBuilding).rect.grow(2.0).has_point(p):
			return true
	for c in covers:
		if not bool(c.get("blocks_move", false)):
			continue
		if (c["rect"] as Rect2).grow(2.0).has_point(p):
			return true
	return false

## Every door opening on the map, as {pos} rows, so a civilian keeps clear of it.
func _civ_doors() -> Array:
	var out: Array = []
	for b in buildings:
		for d in (b as CFBuilding).doors:
			out.append({"pos": d["pos"]})
	return out

## A shot or a blast the civilians can see. Kept for a few seconds, then dropped.
func _note_civ_gunfire(pos: Vector2) -> void:
	if civilians.is_empty():
		return
	civilian_gunfire.append({"pos": pos, "time": time})
	while civilian_gunfire.size() > CFCivRules.GUNFIRE_MAX:
		civilian_gunfire.pop_front()
	var keep: Array = []
	for row in civilian_gunfire:
		if time - float(row["time"]) <= CFCivRules.GUNFIRE_MEMORY_S:
			keep.append(row)
	civilian_gunfire = keep

## Civilians act on their own: idle near home, run from gunfire and blasts,
## and stand with hands up when a soldier comes close. No step goes into a
## doorway, so they never block a lane or a door. A bullet path or a blast can
## still kill them.
func _update_civilians(dt: float) -> void:
	if civilians.is_empty():
		return
	var soldier_positions: Array = []
	for s in soldiers:
		var sd: CFSoldier = s
		if sd != null and sd.alive:
			soldier_positions.append(sd.pos)
	var doors: Array = _civ_doors()
	for c in civilians:
		if not bool(c["alive"]):
			continue
		var p: Vector2 = c["pos"]
		var state: String = CFCivRules.state_for(p, civilian_gunfire, time, soldier_positions)
		c["state"] = state
		if state == CFCivRules.HANDS_UP:
			# Hands up: stand still, no walking, no turning.
			continue
		if state == CFCivRules.FLEE:
			var threat: Vector2 = CFCivRules.nearest_threat(p, civilian_gunfire, time)
			var away: Vector2 = CFCivRules.flee_dir(p, threat)
			c["dir"] = away
			var want: Vector2 = clamp_world(p + away * CFCivRules.FLEE_SPEED * dt, 16.0)
			c["pos"] = CFCivRules.safe_step(p, want, doors)
			# A civilian who runs far from home settles where they stop.
			if (c["pos"] as Vector2).distance_to(c["home"]) > CFCivRules.WANDER_RADIUS * 4.0:
				c["home"] = c["pos"]
			c["turn_timer"] = CFCivRules.WANDER_MIN_S
			continue
		# Idle: a slow walk around home.
		c["turn_timer"] = float(c["turn_timer"]) - dt
		if float(c["turn_timer"]) <= 0.0:
			c["turn_timer"] = rng.randf_range(CFCivRules.WANDER_MIN_S, CFCivRules.WANDER_MAX_S)
			c["dir"] = Vector2.from_angle(rng.randf_range(0.0, TAU))
		var np: Vector2 = clamp_world(p + (c["dir"] as Vector2) * CFCivRules.IDLE_SPEED * dt, 16.0)
		if np.distance_to(c["home"]) > CFCivRules.WANDER_RADIUS:
			c["dir"] = ((c["home"] as Vector2) - p).normalized()
			c["turn_timer"] = CFCivRules.WANDER_MIN_S
		else:
			c["pos"] = CFCivRules.safe_step(p, np, doors)

## Any bullet from either side that passes close kills the civilian. The side
## that fired is kept, and each side's kills count full.
func _check_civilian_bullet_path(from: Vector2, to: Vector2, shooter_team: int) -> void:
	for c in civilians:
		if not bool(c["alive"]):
			continue
		if CFCivilians.bullet_passes(c["pos"], from, to):
			_kill_civilian(c, "shot", shooter_team)

## Any heavy blast kills every civilian inside its radius. Indirect fire and
## blasts count exactly like bullets.
func _kill_civilians_in_blast(pos: Vector2, radius: float, team: int = -1) -> void:
	for c in civilians:
		if not bool(c["alive"]):
			continue
		if (c["pos"] as Vector2).distance_to(pos) <= radius:
			_kill_civilian(c, "blast", team)

func _kill_civilian(c: Dictionary, cause: String, team: int = -1) -> void:
	if not bool(c["alive"]):
		return
	c["alive"] = false
	c["cause"] = cause
	c["state"] = "down"
	civilian_dead += 1
	if team == CF.Team.US:
		civilian_dead_us += 1
	elif team == CF.Team.INS:
		civilian_dead_ins += 1
	_add_decal({"type": "blood", "pos": c["pos"], "life": 999.0, "radius": 4.0})
	_add_effect({"type": "hit", "pos": c["pos"], "vel": Vector2(0.0, -14.0), "life": 0.3, "max_life": 0.3, "radius": 4.0, "seed": _next_seed()})
	_emit_event({"type": "civilian_killed", "pos": c["pos"], "id": int(c["id"]), "cause": cause, "team": team, "kind": String(c.get("kind", "")), "dead": civilian_dead, "limit": civilian_limit})

## Civilians past the mission limit fail the mission at once.
func _check_civilian_fail() -> bool:
	if civilian_failed or civilian_limit <= 0:
		return civilian_failed
	if civilian_dead <= civilian_limit:
		return false
	civilian_failed = true
	_set_result(ai_result(), CFCivilians.fail_text(civilian_dead, civilian_limit))
	return true

func _check_end() -> void:
	if has_meta("no_end"):
		return
	if result != "":
		return
	if _check_civilian_fail():
		return
	if battle_size >= CF.SIZE_GRAND:
		_check_end_grand()
		return
	# Surrender ends the match at once, on either side and in every mode.
	# Other friendly units, support teams and vehicles stop with the battle.
	for uid in range(units.size()):
		var su: Dictionary = units[uid]
		if not bool(su.get("surrendered", false)):
			continue
		if int(su["team"]) == CF.Team.US:
			_set_result("ins", "Alpha Squad surrendered - the block could not be cleared")
		elif uid == CF.UNIT_HORNET:
			_set_result("us", "Enemy assault squad surrendered - the block is clear")
		else:
			_set_result("us", "Insurgent cell surrendered - the block is clear")
		return
	# Phase 4 mode and mission conditions.
	if mode == "attack":
		if defend_remaining <= 0.0 and unit_is_alive(player_unit_id()):
			_set_result(player_result(), "Defense held - attackers could not break the position")
			return
		if not objectives.is_empty() and all_objectives_owned_by(ai_team()):
			_set_result(ai_result(), "Defenders lost all objectives")
			return
	elif mode == "defense":
		if not objectives.is_empty() and all_objectives_owned_by(player_side):
			_set_result(player_result(), "All objectives captured - defenders broken")
			return
	var counts: Dictionary = living_counts()
	var ins_total: int = int(counts["ins_men"]) + int(counts.get("ins_vehicles", 0))
	var us_total: int = int(counts["us_men"]) + int(counts.get("us_vehicles", 0))
	if ins_total == 0:
		var ins_captured: int = int(stats[CF.Team.INS]["surrendered"])
		var ins_lost: int = int(stats[CF.Team.INS]["casualties"])
		if ins_captured > 0 and ins_captured >= ins_lost:
			_set_result("us", "Insurgent cell surrendered - the block is clear")
		else:
			_set_result("us", "Insurgent cell killed or captured - the block is clear")
	elif not unit_is_alive(CF.UNIT_ALPHA):
		if bool(units[CF.UNIT_ALPHA]["surrendered"]):
			_set_result("ins", "Alpha Squad surrendered - the block could not be cleared")
		elif unit_alive_count(CF.UNIT_ALPHA) > 0:
			_set_result("ins", "Alpha Squad is down - no one is left to clear the block")
		else:
			_set_result("ins", "Alpha Squad eliminated - the block could not be cleared")
	elif us_total == 0:
		_set_result("ins", "US force wiped out")

func _team_has_effective_infantry(team: int) -> bool:
	for uid in team_squad_ids(team):
		if unit_effective_count(uid) > 0:
			return true
	return false

func _team_surrendered_out(team: int) -> bool:
	var any_surrendered: bool = false
	for uid in team_squad_ids(team):
		if bool(units[uid].get("surrendered", false)):
			any_surrendered = true
		elif unit_effective_count(uid) > 0:
			return false
	return any_surrendered

## Grand-battle victory check. One squad can break while the other squads keep
## fighting; the battle ends when a whole side is out, surrenders or runs out.
func _check_end_grand() -> void:
	if mode == "attack":
		if defend_remaining <= 0.0 and _team_has_effective_infantry(player_side):
			_set_result(player_result(), "Defense held - attackers could not break the position")
			return
		if not objectives.is_empty() and all_objectives_owned_by(ai_team()):
			_set_result(ai_result(), "Defenders lost all objectives")
			return
	elif mode == "defense":
		if not objectives.is_empty() and all_objectives_owned_by(player_side):
			_set_result(player_result(), "All objectives captured - defenders broken")
			return
	if _team_surrendered_out(CF.Team.US):
		_set_result("ins", "US force surrendered - the block could not be cleared")
		return
	if _team_surrendered_out(CF.Team.INS):
		_set_result("us", "Insurgent cells surrendered - the block is clear")
		return
	if not _team_has_effective_infantry(CF.Team.US):
		_set_result("ins", "US force wiped out")
		return
	var counts: Dictionary = living_counts()
	if not _team_has_effective_infantry(CF.Team.INS) and int(counts.get("ins_vehicles", 0)) == 0:
		var ins_captured: int = int(stats[CF.Team.INS]["surrendered"])
		var ins_lost: int = int(stats[CF.Team.INS]["casualties"])
		if ins_captured > 0 and ins_captured >= ins_lost:
			_set_result("us", "Insurgent cells surrendered - the block is clear")
		else:
			_set_result("us", "Insurgent cells killed or captured - the block is clear")

func _emit_event(e: Dictionary) -> void:
	if events.size() >= 300:
		events.pop_front()
	var et: String = String(e.get("type", ""))
	# Gunfire and blasts are what civilians run from.
	if not civilians.is_empty() and e.has("pos") and (et == "shot" or et == "explosion" or et == "bomber_detonation"):
		_note_civ_gunfire(e["pos"] as Vector2)
	if et == "radio" or et == "radio_ack" or et == "contact" or et == "rally" or et == "surrender":
		radio_count += 1
	events.append(e)

func drain_events() -> Array:
	var out: Array = events
	events = []
	return out

func has_us_vehicle_alive() -> bool:
	for v in vehicles:
		if v.alive and v.team == CF.Team.US:
			return true
	return false

func compute_stars() -> int:
	if not player_won():
		return 0
	var p_dead: int = int(stats[player_side]["casualties"])
	var p_veh_alive: bool = false
	for v in vehicles:
		if v.alive and v.team == player_side:
			p_veh_alive = true
			break
	if p_dead <= 1 and (p_veh_alive or not with_tank):
		return 3
	if p_dead <= 4 or p_veh_alive:
		return 2
	return 1

func dispatch_headline() -> String:
	if civilian_failed:
		return "CIVILIANS LOST - %s FAILED" % (mission_name if mission_name != "" else map_name)
	if map_id == CFMaps.TEST_ID and mode == "firefight" and player_side == CF.Team.US:
		if result == "us":
			if with_tank and has_us_vehicle_alive():
				return "MANSOUR STREET CLEARED AS ARMY SQUAD AND TANK BREAK THE CELL"
			var us_dead: int = int(stats[CF.Team.US]["casualties"])
			if us_dead == 0:
				return "CELL BROKEN ON MANSOUR STREET AS ALPHA SQUAD HOLDS THE BLOCK"
			if us_dead <= 2:
				return "CELL BROKEN ON MANSOUR STREET AT A PRICE"
			return "CELL BROKEN ON MANSOUR STREET AT HEAVY COST"
		return "INSURGENT CELL HOLDS MANSOUR STREET"
	var label: String = mission_name if mission_name != "" else map_name
	if player_won():
		return "%s SECURED - %s" % [map_name, "MISSION COMPLETE" if mission_name != "" else label]
	return "%s HELD AGAINST US" % map_name

## The civilian line of a finished mission: CIVILIANS SAFE at no losses, the
## lost count against the limit otherwise, and nothing for a mission with no
## civilians.
func civilian_result_line() -> String:
	if civilian_total <= 0:
		return ""
	return CFCivRules.result_line(civilian_total, civilian_dead, civilian_limit)

func dispatch_line() -> String:
	if civilian_failed:
		return "%d civilians were killed. The mission limit was %d. Indiscriminate fire, heavy weapons and blasts near civilians drove the count up." % [civilian_dead, civilian_limit]
	if map_id == CFMaps.TEST_ID and mode == "firefight" and player_side == CF.Team.US:
		if result == "us":
			if int(stats[CF.Team.INS]["surrendered"]) > 0:
				return "A dawn sweep of the Al-Salam block ended with the cell broken. Suppressed and leaderless, enemy fighters laid down their arms and were taken prisoner."
			return "A dawn sweep of the Al-Salam block ended in a sharp firefight. The squad fought through the cover and broke the cell."
		return "Government troops fell back from the Al-Salam block after the cell held its ground. The street is still contested."
	if player_won():
		if mission_id != "":
			return "%s complete. %s" % [mission_name, mission_desc]
		return "%s battle won on %s." % [CFMaps.mode_name(mode), map_name]
	return "%s battle lost on %s. The fight continues." % [CFMaps.mode_name(mode), map_name]

func accuracy(team: int) -> float:
	var shots: int = int(stats[team]["shots"])
	if shots <= 0:
		return 0.0
	return float(stats[team]["hits"]) / float(shots) * 100.0

func hash_state() -> String:
	var parts: PackedStringArray = PackedStringArray()
	parts.append("t=%d:%d" % [tick, int(round(time * 1000.0))])
	for b in buildings:
		var bl: CFBuilding = b
		parts.append("b=%d:%d:%d:%d:%d:%d" % [bl.state, int(round(bl.integrity * 10.0)), bl.breaches.size(), bl.fires.size(), bl.broken_windows, bl.destroyed_objects])
	for s in soldiers:
		var flags: int = (1 if s.alive else 0) + (2 if s.downed else 0) + (4 if s.surrendered else 0) + (8 if s.patched else 0) + (16 if s.in_cover else 0) + (32 if s.aiding_target_id != -1 else 0) + (64 if s.trapped_timer > 0.0 else 0) + (128 if s.blind_timer > 0.0 else 0) + ((s.floor_level & 1) * 256)
		parts.append("s%d:%d:%d:%d:%d:%d:%d:%d:%d:%d:%d" % [
			s.id, int(round(s.pos.x * 10.0)), int(round(s.pos.y * 10.0)), int(round(s.health)),
			s.ammo_in_mag, s.ammo_reserve, flags, s.stance, int(round(s.morale * 10.0)), int(round(s.suppress * 10.0)), int(round(s.bleed_timer * 10.0))
		])
	for v in vehicles:
		parts.append("v%d:%d:%d:%d:%d:%d:%d:%d:%d:%d:%d:%d:%d" % [
			v.id, int(round(v.pos.x * 10.0)), int(round(v.pos.y * 10.0)), int(round(v.hp)),
			int(round(v.hull_facing * 100.0)), int(round(v.turret_facing * 100.0)),
			v.cannon_ammo, v.coax_ammo, v.main_ammo, int(round(float(v.mod_hp["tracks"]))), int(round(float(v.mod_hp["engine"]))),
			int(round(float(v.mod_hp["ammo_rack"]))), int(round(v.brew_timer * 10.0))
		])
	for uid in range(units.size()):
		var u: Dictionary = units[uid]
		parts.append("u%d:%d:%d:%d:%d:%d" % [uid, 1 if bool(u["holding"]) else 0, 1 if bool(u["hold_fire"]) else 0, 1 if bool(u["surrendered"]) else 0, int(round(float(u["suppress_timer"]) * 10.0)), int(round(float(u["rally_cd"]) * 10.0))])
	for sp in supply_points:
		parts.append("sup%d" % int(sp["pool"]))
	parts.append("p=%d" % projectiles.size())
	for m in mines:
		parts.append("m%d:%d:%s:%d:%d:%d:%d" % [int(m["id"]), int(round((m["pos"] as Vector2).x)), String(m["kind"]), int(m["team"]), 1 if bool(m["spotted_us"]) else 0, 1 if bool(m["spotted_ins"]) else 0, 1 if bool(m["marked_us"]) or bool(m["marked_ins"]) else 0])
	for t in [CF.Team.US, CF.Team.INS]:
		var st: Dictionary = stats[t]
		parts.append("st%d:%d:%d:%d:%d:%d:%d:%d:%d" % [t, st["shots"], st["hits"], st["kills"], st["casualties"], st["tank_lost"], st["wounded"], st["surrendered"], st["aid"]])
	parts.append("r=%s" % result)
	return "|".join(parts)
# ---------------------------------------------------------------------------
# Phase 3B: support weapons (mortar, artillery, smoke, drone, air strike)
# ---------------------------------------------------------------------------

func _setup_support_state() -> void:
	support_budgets = [
		{"arty_he": 0, "arty_smoke": 0, "air": 0, "drone": 0},
		{"arty_he": 0, "arty_smoke": 0, "air": 0, "drone": 0}
	]
	support_cooldowns = [{"arty": 0.0, "air": 0.0}, {"arty": 0.0, "air": 0.0}]
	air_allowed = [false, false]
	if not support_enabled:
		return
	air_allowed[CF.Team.US] = true
	support_budgets[CF.Team.US] = {
		"arty_he": CFSupport.ARTY_US_HE, "arty_smoke": CFSupport.ARTY_US_SMOKE,
		"air": CFSupport.AIR_US_BUDGET, "drone": 1
	}
	support_budgets[CF.Team.INS] = {
		"arty_he": CFSupport.ARTY_INS_HE, "arty_smoke": CFSupport.ARTY_INS_SMOKE,
		"air": 0, "drone": 0
	}

func _setup_support_forces() -> void:
	var md: Dictionary = CFMaps.get_map(map_id)
	# US 3-man mortar team at the west edge.
	var us_mortar: Array = [
		{"name": "Tomas Reyes", "rank": "SGT", "role": "Mortar Gunner", "weapon": "carbine", "leader": true, "faction": "us_army", "actor": "usa_squad_leader"},
		{"name": "Nolan Pike", "rank": "SPC", "role": "Mortar Assistant", "weapon": "carbine", "faction": "us_army", "actor": "usa_rifleman"},
		{"name": "Rafael Ortiz", "rank": "PFC", "role": "Ammo Bearer", "weapon": "carbine", "faction": "us_army", "actor": "usa_rifleman"}
	]
	var us_pos: Array = md.get("us_mortar_pos", [Vector2(48.0, 512.0), Vector2(68.0, 524.0), Vector2(48.0, 534.0)])
	for i in range(us_mortar.size()):
		var upos: Vector2 = us_pos[i % us_pos.size()]
		var s: CFSoldier = _spawn_soldier(CF.Team.US, CF.UNIT_MORTAR, us_mortar[i], upos, 0.0)
		s.ammo_in_mag = s.mag_size
		units[CF.UNIT_MORTAR]["member_ids"].append(s.id)
	units[CF.UNIT_MORTAR]["faction"] = us_faction
	units[CF.UNIT_MORTAR]["mortar_ammo_he"] = CFSupport.MORTAR_US_HE
	units[CF.UNIT_MORTAR]["mortar_ammo_smoke"] = CFSupport.MORTAR_US_SMOKE
	units[CF.UNIT_MORTAR]["mortar_setup"] = 0.0
	var us_m0: Vector2 = us_pos[0]
	units[CF.UNIT_MORTAR]["order_pos"] = Vector2(us_m0.x + 8.0, us_m0.y + 12.0)
	units[CF.UNIT_MORTAR]["holding"] = true

	# Fire support officer with Alpha (binoculars and a marksman rifle).
	var fo_pos: Vector2 = md.get("fo_pos", Vector2(244.0, 634.0))
	var fo: CFSoldier = _spawn_soldier(CF.Team.US, CF.UNIT_ALPHA, {"name": "Nadia Foster", "rank": "LT", "role": "Fire Support Officer", "weapon": "m14", "faction": us_faction, "actor": "usa_team_leader"}, fo_pos, 0.0)
	units[CF.UNIT_ALPHA]["member_ids"].append(fo.id)

	# INS 3-man mortar team at the east edge.
	var ins_mortar: Array = [
		{"name": "Omar Farouk", "rank": "", "role": "Mortar Gunner", "weapon": "ak", "leader": true, "faction": ins_faction, "actor": "ins_rpg_leader"},
		{"name": "Yusuf Karim", "rank": "", "role": "Mortar Assistant", "weapon": "ak", "faction": ins_faction, "actor": "ins_rifleman"},
		{"name": "Samir Haddad", "rank": "", "role": "Ammo Bearer", "weapon": "ak", "faction": ins_faction, "actor": "ins_rifleman"}
	]
	var ins_pos: Array = md.get("ins_mortar_pos", [Vector2(1212.0, 506.0), Vector2(1192.0, 518.0), Vector2(1212.0, 528.0)])
	for i in range(ins_mortar.size()):
		var ipos: Vector2 = ins_pos[i % ins_pos.size()]
		var s2: CFSoldier = _spawn_soldier(CF.Team.INS, CF.UNIT_MORTAR_INS, ins_mortar[i], ipos, PI)
		units[CF.UNIT_MORTAR_INS]["member_ids"].append(s2.id)
	units[CF.UNIT_MORTAR_INS]["faction"] = ins_faction
	units[CF.UNIT_MORTAR_INS]["mortar_ammo_he"] = CFSupport.MORTAR_INS_HE
	units[CF.UNIT_MORTAR_INS]["mortar_ammo_smoke"] = CFSupport.MORTAR_INS_SMOKE
	units[CF.UNIT_MORTAR_INS]["mortar_setup"] = 0.0
	var ins_m0: Vector2 = ins_pos[0]
	units[CF.UNIT_MORTAR_INS]["order_pos"] = Vector2(ins_m0.x - 8.0, ins_m0.y + 10.0)
	units[CF.UNIT_MORTAR_INS]["holding"] = true

	# Hornet assault squad (5 men) so the support battle is a 12 vs 12 fight before the mortar teams.
	var hornet: Array = [
		{"name": "Tariq Nasser", "rank": "", "role": "Assault Leader", "weapon": "ak", "leader": true, "faction": ins_faction, "actor": "ins_rpg_leader"},
		{"name": "Rami Aziz", "rank": "", "role": "Rocket Gunner", "weapon": "rpg", "faction": ins_faction, "actor": "ins_rpg_gunner"},
		{"name": "Faisal Omar", "rank": "", "role": "Rifleman", "weapon": "ak", "faction": ins_faction, "actor": "ins_rifleman"},
		{"name": "Nabil Rahman", "rank": "", "role": "Rifleman", "weapon": "ak", "faction": ins_faction, "actor": "ins_rifleman"},
		{"name": "Karim Saleh", "rank": "", "role": "Rifleman", "weapon": "ak", "faction": ins_faction, "actor": "ins_rifleman"}
	]
	var hornet_base: Vector2 = md.get("hornet_pos", Vector2(872.0, 292.0))
	for i in range(hornet.size()):
		var hp: Vector2 = hornet_base + Vector2(float(i % 3) * 22.0, float(i / 3) * 22.0)
		var s3: CFSoldier = _spawn_soldier(CF.Team.INS, CF.UNIT_HORNET, hornet[i], hp, PI)
		units[CF.UNIT_HORNET]["member_ids"].append(s3.id)
	units[CF.UNIT_HORNET]["holding"] = true
	units[CF.UNIT_HORNET]["has_order"] = true
	units[CF.UNIT_HORNET]["order_pos"] = hornet_base + Vector2(22.0, 12.0)
	units[CF.UNIT_HORNET]["order_facing"] = PI

func mortar_crew_count(unit_id: int) -> int:
	if unit_id < 0 or unit_id >= units.size():
		return 0
	if String(units[unit_id]["kind"]) != "mortar":
		return 0
	var n: int = 0
	for mid in units[unit_id]["member_ids"]:
		var s: CFSoldier = soldiers[int(mid)]
		if s.is_effective():
			n += 1
	return n

func count_in_area(team: int, pos: Vector2, radius: float) -> Dictionary:
	var own_men: int = 0
	var enemy_men: int = 0
	var own_veh: int = 0
	var enemy_veh: int = 0
	for s in soldiers:
		if not s.is_effective():
			continue
		if s.pos.distance_to(pos) <= radius:
			if s.team == team:
				own_men += 1
			else:
				enemy_men += 1
	for v in vehicles:
		if not v.alive:
			continue
		if v.pos.distance_to(pos) <= radius + v.radius * 0.5:
			if v.team == team:
				own_veh += 1
			else:
				enemy_veh += 1
	return {"own_men": own_men, "enemy_men": enemy_men, "own_veh": own_veh, "enemy_veh": enemy_veh, "own": own_men + own_veh, "enemy": enemy_men + enemy_veh}

## Own soldiers and vehicles (both sides are hurt by support shells).
func friendly_in_area(team: int, pos: Vector2, radius: float) -> int:
	return int(count_in_area(team, pos, radius)["own"])

func has_spotter_los(team: int, target: Vector2) -> bool:
	for s in soldiers:
		if not s.is_effective() or s.team != team or s.blind_timer > 0.0:
			continue
		if s.pos.distance_to(target) > 560.0:
			continue
		if String(units[s.unit_id]["kind"]) == "mortar":
			continue
		if has_los(s.pos, target, s.floor_level, 0):
			return true
	for v in vehicles:
		if not v.alive or v.team != team:
			continue
		if v.pos.distance_to(target) > 640.0:
			continue
		if has_los(v.pos, target, 0, 0):
			return true
	for d in drone_list:
		if bool(d["alive"]) and int(d["team"]) == team and (d["pos"] as Vector2).distance_to(target) <= 430.0:
			if has_los(d["pos"], target, 0, 0):
				return true
	return false

func _new_support_mission(mtype: String, kind: String, team: int, target: Vector2, delay: float, n_shots: int, is_ai: bool = false) -> int:
	var mid: int = _next_support_id
	_next_support_id += 1
	support_missions.append({
		"id": mid, "type": mtype, "kind": kind, "team": team, "target": target,
		"call_time": time, "delay": delay, "shots_total": n_shots, "shots_landed": 0,
		"done": false, "ai": is_ai, "hits": 0, "spotted": false, "wasted": false, "impact_pos": []
	})
	return mid

func _append_mission_pos(mid: int, pos: Vector2) -> void:
	for m in support_missions:
		if int(m["id"]) == mid:
			(m["impact_pos"] as Array).append(pos)
			return

func _spawn_incoming(e: Dictionary) -> Dictionary:
	e["id"] = _next_support_id
	_next_support_id += 1
	e["warned"] = false
	incoming.append(e)
	return e

func _spawn_smoke_cloud(pos: Vector2, radius: float, life: float, team: int, kind: String) -> Dictionary:
	var c: Dictionary = {
		"id": _next_cloud_id, "pos": clamp_world(pos, 12.0), "radius": radius,
		"life": life, "max_life": life, "age": 0.0, "team": team, "kind": kind,
		"vel": Vector2(CFSupport.SMOKE_DRIFT, rng.randf_range(-0.8, 0.8)),
		"seed": _next_seed()
	}
	_next_cloud_id += 1
	smoke_clouds.append(c)
	_smoke_epoch += 1
	_emit_event({"type": "smoke_landed", "pos": c["pos"], "radius": radius, "team": team, "kind": kind, "life": life})
	return c

## On-map mortar fire. Returns {ok, reason?, delay, land, mission_id}.
func call_mortar(team: int, unit_id: int, target: Vector2, kind: String) -> Dictionary:
	if unit_id < 0 or unit_id >= units.size() or String(units[unit_id]["kind"]) != "mortar":
		return {"ok": false, "reason": "NO MORTAR TEAM"}
	var unit: Dictionary = units[unit_id]
	if int(unit["team"]) != team:
		return {"ok": false, "reason": "WRONG TEAM"}
	if mortar_crew_count(unit_id) <= 0:
		return {"ok": false, "reason": "NO CREW"}
	if kind != "he" and kind != "smoke":
		return {"ok": false, "reason": "BAD SHELL"}
	var ammo_key: String = "mortar_ammo_he" if kind == "he" else "mortar_ammo_smoke"
	if int(unit[ammo_key]) <= 0:
		return {"ok": false, "reason": "NO SHELLS"}
	if not bool(unit["mortar_ready"]):
		return {"ok": false, "reason": "SETTING UP"}
	if float(unit["mortar_cooldown"]) > 0.0:
		return {"ok": false, "reason": "RELOADING"}
	target = clamp_world(target, 18.0)
	var origin: Vector2 = unit_effective_centroid(unit_id)
	var dist: float = origin.distance_to(target)
	if dist < CFSupport.MORTAR_MIN_RANGE:
		return {"ok": false, "reason": "TOO CLOSE (MIN %d)" % int(CFSupport.MORTAR_MIN_RANGE)}
	if dist > CFSupport.MORTAR_MAX_RANGE:
		return {"ok": false, "reason": "TOO FAR (MAX %d)" % int(CFSupport.MORTAR_MAX_RANGE)}
	unit[ammo_key] = int(unit[ammo_key]) - 1
	unit["mortar_cooldown"] = CFSupport.MORTAR_RELOAD_TIME
	unit["mortar_shots"] = int(unit["mortar_shots"]) + 1
	unit["mortar_last_target"] = target
	var fire_dir: Vector2 = (target - origin).normalized() if dist > 1.0 else Vector2.RIGHT
	var land: Vector2 = target + Vector2(rng.randf_range(-CFSupport.MORTAR_SCATTER, CFSupport.MORTAR_SCATTER), rng.randf_range(-CFSupport.MORTAR_SCATTER, CFSupport.MORTAR_SCATTER)) + fire_dir * rng.randf_range(-4.0, 4.0)
	land = clamp_world(land, 14.0)
	var flight: float = clampf(dist / CFSupport.MORTAR_FLIGHT_SPEED, CFSupport.MORTAR_MIN_FLIGHT, CFSupport.MORTAR_MAX_FLIGHT)
	var mid: int = _new_support_mission("mortar", kind, team, target, flight, 1, false)
	_append_mission_pos(mid, land)
	var is_he: bool = kind == "he"
	_spawn_incoming({
		"source": "mortar", "kind": "mortar_" + kind, "team": team, "unit_id": unit_id,
		"origin": origin, "pos": land, "target": target, "impact_time": time + flight, "flight": flight,
		"radius": CFSupport.MORTAR_HE_RADIUS if is_he else CFSupport.MORTAR_SMOKE_RADIUS,
		"base_damage": CFSupport.MORTAR_HE_DAMAGE if is_he else 0.0,
		"smoke_life": CFSupport.MORTAR_SMOKE_LIFE, "mission_id": mid, "top": true
	})
	support_shells_fired += 1
	# Tube flash for the view.
	_add_effect({"type": "smoke", "pos": origin + fire_dir * 14.0, "vel": fire_dir * 24.0 + Vector2(0.0, -8.0), "life": 0.7, "max_life": 0.7, "radius": 12.0, "seed": _next_seed()})
	_emit_event({"type": "mortar_fired", "team": team, "unit": unit_id, "pos": origin, "target": target, "kind": kind, "flight": flight})
	return {"ok": true, "delay": flight, "flight": flight, "land": land, "mission_id": mid, "reason": ""}

## Off-board artillery mission. Kind is "he" or "smoke".
func request_artillery(team: int, target: Vector2, kind: String) -> Dictionary:
	if team < 0 or team > 1:
		return {"ok": false, "reason": "BAD TEAM"}
	if kind != "he" and kind != "smoke":
		return {"ok": false, "reason": "BAD MISSION"}
	var b: Dictionary = support_budgets[team]
	var bkey: String = "arty_he" if kind == "he" else "arty_smoke"
	if int(b.get(bkey, 0)) <= 0:
		return {"ok": false, "reason": "NO %s MISSIONS LEFT" % kind.to_upper()}
	var cd: float = float(support_cooldowns[team].get("arty", 0.0)) - time
	if cd > 0.0:
		return {"ok": false, "reason": "ARTILLERY COOLDOWN %.1fs" % cd}
	target = clamp_world(target, 18.0)
	var spotted: bool = has_spotter_los(team, target)
	var radius: float = CFSupport.ARTY_HE_RADIUS if kind == "he" else CFSupport.ARTY_SMOKE_RADIUS
	var own: int = friendly_in_area(team, target, radius + 10.0)
	var n_shots: int = CFSupport.ARTY_HE_SHOTS if kind == "he" else CFSupport.ARTY_SMOKE_SHOTS
	b[bkey] = int(b[bkey]) - 1
	support_cooldowns[team]["arty"] = time + CFSupport.ARTY_COOLDOWN
	var mid: int = _new_support_mission("artillery", kind, team, target, CFSupport.ARTY_CALL_DELAY, n_shots, false)
	var ladder: Array = []
	if kind == "he":
		ladder = CFSupport.HE_LADDER_SPOTTED if spotted else CFSupport.HE_LADDER_UNSPOTTED
	else:
		ladder = CFSupport.SMOKE_LADDER_SPOTTED if spotted else CFSupport.SMOKE_LADDER_UNSPOTTED
	for m in support_missions:
		if int(m["id"]) == mid:
			m["spotted"] = spotted
			break
	# One ranging direction for the mission, with a small lateral scatter per shell.
	var dir_ang: float = rng.randf_range(0.0, TAU)
	var rdir: Vector2 = Vector2.from_angle(dir_ang)
	var perp: Vector2 = Vector2(-rdir.y, rdir.x)
	for i in range(n_shots):
		var off: float = float(ladder[i]) if i < ladder.size() else float(ladder[ladder.size() - 1])
		var lat: float = rng.randf_range(-3.5, 3.5) if kind == "he" else rng.randf_range(-4.0, 4.0)
		var pos: Vector2 = clamp_world(target + rdir * off + perp * lat, 10.0)
		var impact_t: float = time + CFSupport.ARTY_CALL_DELAY + float(i) * CFSupport.ARTY_SHOT_INTERVAL
		_append_mission_pos(mid, pos)
		_spawn_incoming({
			"source": "artillery", "kind": "arty_" + kind, "team": team, "unit_id": -1,
			"origin": pos + Vector2(-560.0 - float(i) * 20.0, -420.0 + float(i) * 14.0), "pos": pos,
			"target": target, "impact_time": impact_t, "flight": 1.35, "radius": radius,
			"base_damage": CFSupport.ARTY_HE_DAMAGE if kind == "he" else 0.0,
			"smoke_life": CFSupport.ARTY_SMOKE_LIFE, "mission_id": mid, "top": true
		})
	support_shells_fired += n_shots
	_emit_event({"type": "support_called", "support_type": "artillery", "kind": kind, "team": team, "pos": target, "delay": CFSupport.ARTY_CALL_DELAY, "shots": n_shots, "spotted": spotted, "own_in_area": own, "mission_id": mid, "radius": radius})
	return {"ok": true, "delay": CFSupport.ARTY_CALL_DELAY, "shots": n_shots, "spotted": spotted, "own_in_area": own, "mission_id": mid, "reason": "", "radius": radius}

## One air strike pass. Allowed only when air_allowed[team] is true.
func request_air_strike(team: int, target: Vector2) -> Dictionary:
	if team < 0 or team > 1:
		return {"ok": false, "reason": "BAD TEAM"}
	if not bool(air_allowed[team]):
		return {"ok": false, "reason": "AIR NOT ALLOWED IN THIS MISSION"}
	var b: Dictionary = support_budgets[team]
	if int(b.get("air", 0)) <= 0:
		return {"ok": false, "reason": "NO AIR STRIKE LEFT"}
	var cd: float = float(support_cooldowns[team].get("air", 0.0)) - time
	if cd > 0.0:
		return {"ok": false, "reason": "AIR COOLDOWN %.1fs" % cd}
	target = clamp_world(target, 24.0)
	var own: int = friendly_in_area(team, target, CFSupport.AIR_IMPACT_RADIUS + 16.0)
	b["air"] = int(b["air"]) - 1
	support_cooldowns[team]["air"] = time + CFSupport.AIR_COOLDOWN
	var mid: int = _new_support_mission("air", "he", team, target, CFSupport.AIR_CALL_DELAY, CFSupport.AIR_IMPACTS, false)
	for m in support_missions:
		if int(m["id"]) == mid:
			m["spotted"] = true
			break
	var dir: Vector2 = Vector2.from_angle(0.16) if team == CF.Team.US else Vector2.from_angle(PI - 0.16)
	var perp: Vector2 = Vector2(-dir.y, dir.x)
	var start: Vector2 = target - dir * (CFSupport.AIR_PASS_LENGTH * 0.5)
	var pass_start: float = time + CFSupport.AIR_CALL_DELAY - 0.9
	aircraft = {
		"active": false, "team": team, "start": start, "dir": dir, "pass_start": pass_start,
		"pass_time": CFSupport.AIR_PASS_TIME, "target": target, "id": mid,
		"length": CFSupport.AIR_PASS_LENGTH, "done": false, "pos": start, "alt": 0.0
	}
	for i in range(CFSupport.AIR_IMPACTS):
		var along: float = (float(i) - float(CFSupport.AIR_IMPACTS - 1) * 0.5) * 17.0
		var side: float = rng.randf_range(-9.0, 9.0)
		var pos: Vector2 = clamp_world(target + dir * along + perp * side, 10.0)
		var impact_t: float = time + CFSupport.AIR_CALL_DELAY + 0.22 + float(i) * 0.15
		_append_mission_pos(mid, pos)
		_spawn_incoming({
			"source": "air", "kind": "air", "team": team, "unit_id": -1,
			"origin": start, "pos": pos, "target": target, "impact_time": impact_t, "flight": 0.35,
			"radius": CFSupport.AIR_IMPACT_RADIUS, "base_damage": CFSupport.AIR_IMPACT_DAMAGE,
			"smoke_life": 0.0, "mission_id": mid, "top": true
		})
	support_shells_fired += CFSupport.AIR_IMPACTS
	_emit_event({"type": "support_called", "support_type": "air", "kind": "air", "team": team, "pos": target, "delay": CFSupport.AIR_CALL_DELAY, "shots": CFSupport.AIR_IMPACTS, "spotted": true, "own_in_area": own, "mission_id": mid, "radius": CFSupport.AIR_IMPACT_RADIUS})
	return {"ok": true, "delay": CFSupport.AIR_CALL_DELAY, "shots": CFSupport.AIR_IMPACTS, "own_in_area": own, "mission_id": mid, "reason": "", "radius": CFSupport.AIR_IMPACT_RADIUS}

## Launch a recon drone or move an existing one to a new patrol point.
func request_drone(team: int, target: Vector2) -> Dictionary:
	if team < 0 or team > 1:
		return {"ok": false, "reason": "BAD TEAM"}
	target = clamp_world(target, 24.0)
	for d in drone_list:
		if bool(d["alive"]) and int(d["team"]) == team:
			d["patrol_center"] = target
			d["target"] = target
			_emit_event({"type": "drone_moved", "team": team, "pos": target})
			return {"ok": true, "relocated": true, "reason": ""}
	var b: Dictionary = support_budgets[team]
	if int(b.get("drone", 0)) <= 0:
		return {"ok": false, "reason": "NO DRONE AVAILABLE"}
	b["drone"] = int(b["drone"]) - 1
	var home: Vector2 = Vector2(62.0, 630.0) if team == CF.Team.US else Vector2(1218.0, 630.0)
	var d2: Dictionary = {
		"id": _next_support_id, "team": team, "pos": home, "target": target,
		"patrol_center": target, "patrol_radius": CFSupport.DRONE_PATROL_RADIUS,
		"orbit_angle": rng.randf_range(0.0, TAU), "hp": CFSupport.DRONE_HP, "max_hp": CFSupport.DRONE_HP,
		"alive": true, "speed": CFSupport.DRONE_SPEED, "life": CFSupport.DRONE_LIFE,
		"spot_radius": CFSupport.DRONE_SPOT_RADIUS, "fx_t": 0.0, "damage_flash": 0.0, "moving": true
	}
	_next_support_id += 1
	drone_list.append(d2)
	_emit_event({"type": "drone_launched", "team": team, "pos": target})
	return {"ok": true, "relocated": false, "reason": ""}

## Assault squad smoke grenade. Any effective member with a smoke grenade in range can throw it.
func throw_smoke_grenade(unit_id: int, target: Vector2) -> Dictionary:
	if unit_id < 0 or unit_id >= units.size() or not unit_is_alive(unit_id):
		return {"ok": false, "reason": "NO SQUAD"}
	target = clamp_world(target, 16.0)
	var unit: Dictionary = units[unit_id]
	var thrower: CFSoldier = null
	var best_d: float = 1.0e9
	for mid in unit["member_ids"]:
		var s: CFSoldier = soldiers[int(mid)]
		if not s.is_effective() or s.smokes_left <= 0 or s.smoke_throw_cd > 0.0:
			continue
		var d: float = s.pos.distance_to(target)
		if d > CFSupport.SMOKE_GRENADE_RANGE or d < 14.0:
			continue
		if s.is_leader:
			d -= 20.0
		if d < best_d:
			best_d = d
			thrower = s
	if thrower == null:
		var any_smoke: bool = false
		for mid in unit["member_ids"]:
			var s2: CFSoldier = soldiers[int(mid)]
			if s2.is_effective() and s2.smokes_left > 0:
				any_smoke = true
				break
		return {"ok": false, "reason": "OUT OF RANGE" if any_smoke else "NO SMOKE GRENADES"}
	thrower.smokes_left -= 1
	thrower.smoke_throw_cd = 1.8
	thrower.facing = (target - thrower.pos).angle()
	var dist: float = maxf(16.0, thrower.pos.distance_to(target))
	var p: CFProjectile = _make_projectile("smoke_grenade", int(unit["team"]), thrower.pos, thrower.facing, 150.0, dist, 0.0, 0.0, "smoke_grenade", thrower.id, unit_id, -1, false)
	p.total_range = dist
	_emit_event({"type": "smoke_grenade_thrown", "team": int(unit["team"]), "pos": thrower.pos, "target": target})
	return {"ok": true, "reason": "", "delay": dist / 150.0, "thrower": thrower.id}
# ---------------------------------------------------------------------------
# Support tick: mortar setup, incoming shells, smoke, drones, aircraft
# ---------------------------------------------------------------------------

func _update_support_systems(dt: float) -> void:
	_update_mortar_units(dt)
	_update_incoming(dt)
	_update_smoke_clouds(dt)
	_update_drones(dt)
	_update_aircraft(dt)

func _update_mortar_units(dt: float) -> void:
	for uid in [CF.UNIT_MORTAR, CF.UNIT_MORTAR_INS]:
		if uid >= units.size():
			continue
		var unit: Dictionary = units[uid]
		if String(unit["kind"]) != "mortar" or unit_effective_count(uid) <= 0:
			continue
		unit["mortar_cooldown"] = maxf(0.0, float(unit["mortar_cooldown"]) - dt)
		var crew: int = mortar_crew_count(uid)
		var moving: bool = false
		for mid in unit["member_ids"]:
			var s: CFSoldier = soldiers[int(mid)]
			if s.is_effective() and (s.moving or (s.has_move_target and s.pos.distance_to(s.move_target) > 3.0)):
				moving = true
				break
		if moving:
			unit["mortar_setup"] = 0.0
			unit["mortar_ready"] = false
		else:
			var need: float = CFSupport.MORTAR_SETUP_TIME * (1.0 + 0.35 * float(3 - clampi(crew, 1, 3)))
			unit["mortar_setup"] = minf(need, float(unit["mortar_setup"]) + dt)
			unit["mortar_ready"] = float(unit["mortar_setup"]) >= need

func _update_smoke_clouds(dt: float) -> void:
	var i: int = 0
	while i < smoke_clouds.size():
		var c: Dictionary = smoke_clouds[i]
		c["age"] = float(c["age"]) + dt
		c["life"] = float(c["life"]) - dt
		if float(c["life"]) <= 0.0:
			smoke_clouds.remove_at(i)
			_smoke_epoch += 1
			continue
		c["pos"] = clamp_world((c["pos"] as Vector2) + (c["vel"] as Vector2) * dt, 8.0)
		i += 1
	if not smoke_clouds.is_empty() and tick % 6 == 0:
		_smoke_epoch += 1

func _update_incoming(_dt: float) -> void:
	var i: int = 0
	while i < incoming.size():
		var e: Dictionary = incoming[i]
		var left: float = float(e["impact_time"]) - time
		if left <= 0.0:
			_resolve_incoming(e)
			incoming.remove_at(i)
			continue
		if not bool(e["warned"]) and left <= CFSupport.WARN_LEAD:
			e["warned"] = true
			_emit_event({"type": "incoming_warning", "pos": e["pos"], "kind": e["kind"], "team": int(e["team"]), "time": left})
		i += 1

func _resolve_incoming(e: Dictionary) -> void:
	var kind: String = String(e["kind"])
	var team: int = int(e["team"])
	var pos: Vector2 = e["pos"]
	var radius: float = float(e["radius"])
	var mid: int = int(e.get("mission_id", -1))
	if kind == "mortar_smoke" or kind == "arty_smoke":
		_spawn_smoke_cloud(pos, radius, float(e.get("smoke_life", 11.0)), team, kind)
		_add_effect({"type": "smoke", "pos": pos, "vel": Vector2(0.0, -15.0), "life": 2.6, "max_life": 2.6, "radius": 26.0, "seed": _next_seed()})
		for j in range(6):
			var off: Vector2 = Vector2(rng.randf_range(-radius * 0.6, radius * 0.6), rng.randf_range(-radius * 0.45, radius * 0.45))
			_add_effect({"type": "smoke", "pos": pos + off, "vel": Vector2(rng.randf_range(-6.0, 14.0), rng.randf_range(-18.0, -4.0)), "life": rng.randf_range(1.4, 2.6), "max_life": 2.6, "radius": rng.randf_range(16.0, 28.0), "seed": _next_seed()})
		_add_effect({"type": "dust", "pos": pos, "vel": Vector2.ZERO, "life": 0.8, "max_life": 0.8, "radius": 22.0, "seed": _next_seed()})
		_note_mission_landed(mid, 0, false)
		return
	var hits: int = _support_blast(pos, team, kind, radius, float(e.get("base_damage", 80.0)), mid)
	_emit_event({"type": "explosion", "pos": pos, "radius": radius, "shell": true, "weapon": kind, "throwable": false, "support": true, "team": team})
	_emit_event({"type": "support_impact", "pos": pos, "kind": kind, "team": team, "hits": hits})
	_note_mission_landed(mid, hits, true)

func _note_mission_landed(mid: int, hits: int, damage_mission: bool) -> void:
	if mid < 0:
		return
	for m in support_missions:
		if int(m["id"]) != mid:
			continue
		m["shots_landed"] = int(m["shots_landed"]) + 1
		m["hits"] = int(m["hits"]) + hits
		if int(m["shots_landed"]) >= int(m["shots_total"]) and not bool(m["done"]):
			m["done"] = true
			if bool(m.get("ai", false)) and damage_mission and int(m["hits"]) <= 0:
				m["wasted"] = true
				var tm: int = int(m["team"])
				ai_support_state[tm]["wasted"] = int(ai_support_state[tm]["wasted"]) + 1
				ai_support_state[tm]["last_waste"] = time
				ai_support_state[tm]["stop_until"] = time + 12.0
				support_waste_count += 1
				_emit_event({"type": "support_wasted", "team": tm, "pos": m["target"], "kind": m["kind"]})
		return

## Shell blast. It hurts BOTH teams, pushes buildings down stages and hits vehicles from the top.
func _support_blast(pos: Vector2, team: int, source_kind: String, radius: float, base_damage: float, mission_id: int = -1) -> int:
	stats[team]["shots"] += 1
	_kill_civilians_in_blast(pos, radius, team)
	_spawn_explosion_effects(pos, radius)
	for j in range(8):
		var ang: float = rng.randf_range(0.0, TAU)
		_add_effect({"type": "debris", "pos": pos, "vel": Vector2(cos(ang), sin(ang)) * rng.randf_range(30.0, 110.0), "life": rng.randf_range(0.5, 1.1), "max_life": 1.1, "radius": rng.randf_range(3.0, 6.0), "seed": _next_seed()})
	_add_effect({"type": "dust", "pos": pos, "vel": Vector2(0.0, -12.0), "life": 2.4, "max_life": 2.4, "radius": radius * 0.42, "seed": _next_seed()})
	_add_decal({"type": "crater", "pos": pos, "life": 999.0, "radius": radius * 0.32})
	var affected: int = 0
	# Vehicles: top armor hit, friendly or enemy. Close blast is weaker.
	for v in vehicles:
		if not v.alive:
			continue
		var dv: float = v.pos.distance_to(pos)
		if dv > radius + v.radius * 0.6:
			continue
		var vf: float = clampf(1.0 - 0.55 * pow(dv / (radius + 24.0), 1.2), 0.25, 1.0)
		var proxy: CFProjectile = CFProjectile.new()
		proxy.kind = "shell" if source_kind != "air" else "rocket_pod"
		proxy.team = team
		proxy.owner_soldier_id = -1
		proxy.owner_unit_id = -1
		proxy.weapon_id = "support_" + source_kind
		proxy.top_attack = true
		proxy.dir = Vector2.RIGHT
		proxy.pos = pos
		proxy.damage_min = base_damage * vf
		proxy.damage_max = base_damage * vf
		_hit_tank_with_rocket(v, proxy, pos, "top")
		affected += 1
	# Cache wall protection before the building takes the hit.
	var blast_factors: Dictionary = {}
	for s0 in soldiers:
		if not s0.is_effective():
			continue
		var bf0: float = 1.0
		for bld0 in buildings:
			if (bld0.rect as Rect2).grow(4.0).has_point(s0.pos):
				bf0 = (bld0 as CFBuilding).blast_factor_at(pos, s0.pos, s0.floor_level)
				break
		blast_factors[s0.id] = bf0
	# Buildings take a heavy shell hit: stages drop and walls breach.
	var hit_b: CFBuilding = _building_at_point(pos, 20.0)
	if hit_b != null and hit_b.state < CF.BuildingState.GROUND_CLEARED:
		var bpos: Vector2 = pos
		if not hit_b.rect.has_point(bpos):
			bpos = Vector2(clampf(pos.x, hit_b.rect.position.x + 8.0, hit_b.rect.end.x - 8.0), clampf(pos.y, hit_b.rect.position.y + 8.0, hit_b.rect.end.y - 8.0))
		_damage_building(bpos, hit_b, null, {"kind": "shell", "structural_damage": CFBuilding.HARD_HIT_SHELL})
	# Blast and fragments against every man, both teams.
	for s in soldiers:
		if not s.is_effective():
			continue
		var d: float = s.pos.distance_to(pos)
		if d > radius + 70.0:
			continue
		var falloff_sup: float = clampf(1.0 - d / (radius + 70.0), 0.0, 1.0)
		apply_suppression(s, 55.0 * (0.4 + 0.6 * falloff_sup))
		if d > radius:
			continue
		var raw: float = base_damage * (1.0 - 0.72 * pow(d / radius, 1.2))
		var exposure: float = get_exposure(s, pos)
		var bf: float = float(blast_factors.get(s.id, 1.0))
		var dmg: float = raw * maxf(0.24, exposure) * bf
		if dmg > 0.5:
			apply_damage_to_soldier(s, dmg, -1, team, -1, "shell")
			affected += 1
	return affected

func _update_drones(dt: float) -> void:
	for d in drone_list:
		if not bool(d["alive"]):
			continue
		d["life"] = float(d["life"]) - dt
		if float(d["life"]) <= 0.0:
			d["alive"] = false
			var dtm: int = int(d["team"])
			if dtm >= 0 and dtm <= 1:
				support_budgets[dtm]["drone"] = int(support_budgets[dtm].get("drone", 0)) + 1
			_emit_event({"type": "drone_returned", "team": dtm, "pos": d["pos"]})
			continue
		# Fly to the patrol point, then circle it.
		var ctr: Vector2 = d["patrol_center"]
		var to_c: Vector2 = ctr - d["pos"]
		var dist: float = to_c.length()
		var prad: float = float(d["patrol_radius"])
		d["moving"] = dist > prad + 26.0
		if d["moving"]:
			var step: float = minf(float(d["speed"]) * dt, maxf(0.0, dist - prad))
			d["pos"] = clamp_world((d["pos"] as Vector2) + to_c.normalized() * step, 10.0)
		else:
			d["orbit_angle"] = float(d["orbit_angle"]) + 1.15 * dt
			var ideal: Vector2 = ctr + Vector2(cos(float(d["orbit_angle"])), sin(float(d["orbit_angle"]))) * prad
			d["pos"] = (d["pos"] as Vector2).lerp(ideal, clampf(4.0 * dt, 0.0, 1.0))
		# Enemy ground fire can shoot the drone down. Smoke and walls block the shot.
		var dps: float = 0.0
		var dpos: Vector2 = d["pos"]
		for s in soldiers:
			if not s.is_effective() or s.team == int(d["team"]):
				continue
			if s.unit_id >= 0 and s.unit_id < units.size() and bool(units[s.unit_id]["hold_fire"]):
				continue
			if String(units[s.unit_id]["kind"]) == "mortar":
				continue
			if s.pos.distance_to(dpos) > CFSupport.DRONE_SHOOT_RANGE:
				continue
			var rate: float = 0.0
			match s.weapon_class():
				"lmg": rate = 13.0
				"dmr": rate = 8.5
				"rifle": rate = 6.0
				"smg": rate = 3.5
				_: rate = 0.0
			if rate <= 0.0:
				continue
			if has_los(s.pos, dpos, s.floor_level, 0):
				dps += rate
		for v in vehicles:
			if not v.alive or v.team == int(d["team"]):
				continue
			if v.pos.distance_to(dpos) > CFSupport.DRONE_VEHICLE_RANGE:
				continue
			if has_los(v.pos, dpos, 0, 0):
				dps += 17.0
		d["damage_flash"] = maxf(0.0, float(d["damage_flash"]) - dt)
		d["fx_t"] = float(d["fx_t"]) - dt
		if dps > 0.0:
			d["hp"] = float(d["hp"]) - dps * dt
			if float(d["fx_t"]) <= 0.0:
				d["fx_t"] = 0.45
				d["damage_flash"] = 0.22
				_emit_event({"type": "drone_hit", "pos": dpos, "team": int(d["team"])})
			if float(d["hp"]) <= 0.0:
				d["alive"] = false
				_emit_event({"type": "drone_down", "pos": dpos, "team": int(d["team"])})
				_add_effect({"type": "explosion", "pos": dpos, "vel": Vector2.ZERO, "life": 0.4, "max_life": 0.4, "radius": 20.0, "seed": _next_seed()})
				_add_effect({"type": "smoke", "pos": dpos, "vel": Vector2(0.0, -10.0), "life": 1.4, "max_life": 1.4, "radius": 14.0, "seed": _next_seed()})

func _update_aircraft(_dt: float) -> void:
	if aircraft.is_empty() or not aircraft.has("start") or bool(aircraft.get("done", true)):
		return
	var ps: float = float(aircraft.get("pass_start", 0.0))
	var pt: float = maxf(0.1, float(aircraft.get("pass_time", CFSupport.AIR_PASS_TIME)))
	var prog: float = (time - ps) / pt
	if prog >= 0.0 and prog <= 1.0:
		aircraft["active"] = true
		aircraft["pos"] = (aircraft["start"] as Vector2) + (aircraft["dir"] as Vector2) * float(aircraft["length"]) * prog
	elif prog > 1.0:
		aircraft["active"] = false
		aircraft["done"] = true
# ---------------------------------------------------------------------------
# AI support commander (enemy always; US when AI commands Alpha)
# ---------------------------------------------------------------------------

func _ai_contact_targets(team: int) -> Dictionary:
	var men: Array = []
	var vehs: Array = []
	var sum: Vector2 = Vector2.ZERO
	for e in soldiers:
		if e.is_effective() and e.team != team and e.spot_timer(team) > 0.001:
			men.append(e)
			sum += e.pos
	for v in vehicles:
		if v.alive and v.team != team and v.spot_timer(team) > 0.001:
			vehs.append(v)
			sum += v.pos
	var n: int = men.size() + vehs.size()
	var centroid: Vector2 = sum / float(n) if n > 0 else Vector2.ZERO
	return {"men": men, "vehs": vehs, "centroid": centroid}

func _ai_spotted_in_area(team: int, pos: Vector2, radius: float) -> int:
	var n: int = 0
	for e in soldiers:
		if e.is_effective() and e.team != team and e.spot_timer(team) > 0.001 and e.pos.distance_to(pos) <= radius:
			n += 1
	for v in vehicles:
		if v.alive and v.team != team and v.spot_timer(team) > 0.001 and v.pos.distance_to(pos) <= radius + v.radius * 0.5:
			n += 1
	return n

func _mark_mission_ai(mission_id: int) -> void:
	for m in support_missions:
		if int(m["id"]) == mission_id:
			m["ai"] = true
			return

func _ai_danger_close_ok(team: int, target: Vector2, radius: float) -> bool:
	var own: int = friendly_in_area(team, target, radius + 42.0)
	if own == 0:
		return true
	# Only HARD takes a really close shot: one own man, enemy within 30 px.
	if difficulty == CFSupport.Diff.HARD:
		var c: Dictionary = count_in_area(team, target, 30.0)
		if int(c["own"]) <= 1 and int(c["enemy"]) > 0:
			return true
	return false

func _update_support_ai(_dt: float) -> void:
	for team in [CF.Team.US, CF.Team.INS]:
		if not ai_controls_team(team):
			continue
		_ai_try_mortar_for_team(team)
		_ai_try_arty_for_team(team)
		_ai_try_smoke_for_team(team)
		_ai_try_air_for_team(team)

func _ai_try_arty_for_team(team: int) -> void:
	var st: Dictionary = ai_support_state[team]
	if time < float(st["next_call"]) or time < float(st["stop_until"]):
		return
	if time < float(support_cooldowns[team].get("arty", 0.0)):
		return
	var used: int = int(ai_support_calls[team]["arty"])
	var limit: int = CFSupport.ai_arty_limit(difficulty)
	if used >= limit:
		return
	var b: Dictionary = support_budgets[team]
	if int(b.get("arty_he", 0)) <= 0:
		return
	var tg: Dictionary = _ai_contact_targets(team)
	var men: Array = tg["men"]
	var vehs: Array = tg["vehs"]
	if men.is_empty() and vehs.is_empty():
		return
	var target: Vector2 = clamp_world((tg["centroid"] as Vector2) + Vector2(rng.randf_range(-10.0, 10.0), rng.randf_range(-10.0, 10.0)), 20.0)
	var radius: float = CFSupport.ARTY_HE_RADIUS
	var near: int = _ai_spotted_in_area(team, target, radius + 25.0)
	if near <= 0:
		return
	# Do not waste shells on an empty area, and never shell our own men unless danger close is tiny.
	if not _ai_danger_close_ok(team, target, radius):
		return
	if int(st["wasted"]) > 0 and near < 3:
		return
	# A strong force is needed. The last allowed mission is held in reserve for a decisive target.
	var strong: bool = near >= 2
	if not strong:
		return
	var decisive: bool = near >= 3 or vehs.size() > 0
	if used == limit - 1 and not decisive and time < 36.0:
		return
	var res: Dictionary = request_artillery(team, target, "he")
	if bool(res.get("ok", false)):
		_mark_mission_ai(int(res["mission_id"]))
		ai_support_calls[team]["arty"] = used + 1
		st["next_call"] = time + CFSupport.ai_call_gap(difficulty)

func _ai_retreat_or_open(team: int, uid: int, enemy_c: Vector2) -> Vector2:
	# Returns a smoke target between the unit and the enemy, or Vector2.INF.
	if uid < 0 or uid >= units.size() or not unit_is_alive(uid):
		return Vector2.INF
	if String(units[uid]["kind"]) != "infantry":
		return Vector2.INF
	var unit: Dictionary = units[uid]
	var c: Vector2 = unit_effective_centroid(uid)
	var d: float = c.distance_to(enemy_c)
	if d < 100.0 or d > 580.0:
		return Vector2.INF
	var eff_n: int = 0
	var open_n: int = 0
	for mid in unit["member_ids"]:
		var s: CFSoldier = soldiers[int(mid)]
		if s.is_effective():
			eff_n += 1
			if not s.in_cover:
				open_n += 1
	if eff_n <= 0:
		return Vector2.INF
	var open_frac: float = float(open_n) / float(eff_n)
	var retreating: bool = bool(unit["ai_fallback"]) or unit_morale_avg(uid) < 36.0 or (team == CF.Team.INS and uid == CF.UNIT_RED_CELL and unit_effective_count(uid) <= 3)
	var advancing: bool = bool(unit["has_order"]) and not bool(unit["holding"])
	# Crossing open ground with smoke is a NORMAL/HARD tactic; EASY only smokes to cover a retreat.
	if not (retreating or (difficulty >= CFSupport.Diff.NORMAL and open_frac >= 0.6 and advancing and d >= 120.0)):
		return Vector2.INF
	var dir: Vector2 = (enemy_c - c).normalized()
	return clamp_world(c + dir * minf(110.0, d * 0.45), 20.0)

func _ai_try_smoke_for_team(team: int) -> void:
	var st: Dictionary = ai_support_state[team]
	if time < float(st["next_smoke"]):
		return
	var smoke_used: int = int(ai_support_calls[team]["smoke"])
	if smoke_used >= CFSupport.ai_smoke_limit(difficulty):
		return
	var tg: Dictionary = _ai_contact_targets(team)
	if tg["men"].is_empty() and tg["vehs"].is_empty():
		return
	var enemy_c: Vector2 = tg["centroid"]
	var target: Vector2 = Vector2.INF
	var uids: Array = [CF.UNIT_ALPHA] if team == CF.Team.US else [CF.UNIT_RED_CELL, CF.UNIT_HORNET]
	if battle_size >= CF.SIZE_GRAND:
		uids = []
		for suid in team_squad_ids(team):
			uids.append(suid)
	for uid in uids:
		var cand: Vector2 = _ai_retreat_or_open(team, int(uid), enemy_c)
		if cand != Vector2.INF:
			target = cand
			break
	if target == Vector2.INF:
		return
	for c in smoke_clouds:
		if (c["pos"] as Vector2).distance_to(target) < 58.0:
			return
	var gap: float = 5.5 if difficulty == CFSupport.Diff.HARD else 9.0
	# 1. On-map mortar smoke if it can range the target and is ready.
	var muid: int = CF.UNIT_MORTAR if team == CF.Team.US else CF.UNIT_MORTAR_INS
	if muid < units.size() and mortar_crew_count(muid) > 0:
		var unit: Dictionary = units[muid]
		var md: float = unit_effective_centroid(muid).distance_to(target)
		if int(unit["mortar_ammo_smoke"]) > 0 and float(unit["mortar_cooldown"]) <= 0.0 and bool(unit["mortar_ready"]) and md >= CFSupport.MORTAR_MIN_RANGE + 6.0 and md <= CFSupport.MORTAR_MAX_RANGE - 6.0:
			var r1: Dictionary = call_mortar(team, muid, target, "smoke")
			if bool(r1.get("ok", false)):
				_mark_mission_ai(int(r1["mission_id"]))
				ai_support_calls[team]["smoke"] = smoke_used + 1
				st["next_smoke"] = time + gap
				return
	# 2. Off-board smoke mission.
	if int(support_budgets[team].get("arty_smoke", 0)) > 0 and time >= float(support_cooldowns[team].get("arty", 0.0)):
		var r2: Dictionary = request_artillery(team, target, "smoke")
		if bool(r2.get("ok", false)):
			_mark_mission_ai(int(r2["mission_id"]))
			ai_support_calls[team]["smoke"] = smoke_used + 1
			st["next_smoke"] = time + gap
			return
	# 3. Assault squad smoke grenades, if a squad is close enough.
	for uid2 in uids:
		var r3: Dictionary = throw_smoke_grenade(int(uid2), target)
		if bool(r3.get("ok", false)):
			ai_support_calls[team]["smoke"] = smoke_used + 1
			st["next_smoke"] = time + gap
			return
	st["next_smoke"] = time + 2.0

func _ai_try_mortar_for_team(team: int) -> void:
	var st: Dictionary = ai_support_state[team]
	if time < float(st["next_mortar"]):
		return
	var muid: int = CF.UNIT_MORTAR if team == CF.Team.US else CF.UNIT_MORTAR_INS
	if muid >= units.size() or mortar_crew_count(muid) <= 0:
		return
	var m_used: int = int(ai_support_calls[team]["mortar"])
	if m_used >= CFSupport.ai_mortar_shots(difficulty):
		return
	var unit: Dictionary = units[muid]
	if not bool(unit["mortar_ready"]) or float(unit["mortar_cooldown"]) > 0.0:
		return
	if int(unit["mortar_ammo_he"]) + int(unit["mortar_ammo_smoke"]) <= 0:
		return
	var tg: Dictionary = _ai_contact_targets(team)
	if tg["men"].is_empty() and tg["vehs"].is_empty():
		return
	var target: Vector2 = clamp_world((tg["centroid"] as Vector2) + Vector2(rng.randf_range(-8.0, 8.0), rng.randf_range(-8.0, 8.0)), 20.0)
	if _ai_spotted_in_area(team, target, 70.0) <= 0:
		return
	if friendly_in_area(team, target, 62.0) > 0:
		return
	var origin: Vector2 = unit_effective_centroid(muid)
	var dist: float = origin.distance_to(target)
	if dist < CFSupport.MORTAR_MIN_RANGE + 6.0 or dist > CFSupport.MORTAR_MAX_RANGE - 6.0:
		return
	var kind: String = "he"
	var smoke_used: int = int(ai_support_calls[team]["smoke"])
	if difficulty >= CFSupport.Diff.NORMAL and smoke_used < CFSupport.ai_smoke_limit(difficulty) and int(unit["mortar_ammo_smoke"]) > 0 and m_used % 2 == 1:
		kind = "smoke"
	var res: Dictionary = call_mortar(team, muid, target, kind)
	if bool(res.get("ok", false)):
		_mark_mission_ai(int(res["mission_id"]))
		ai_support_calls[team]["mortar"] = m_used + 1
		if kind == "smoke":
			ai_support_calls[team]["smoke"] = smoke_used + 1
		var gap: float = 11.0 if difficulty == CFSupport.Diff.EASY else (5.0 if difficulty == CFSupport.Diff.HARD else 8.0)
		st["next_mortar"] = time + gap

func _ai_try_air_for_team(team: int) -> void:
	if team != CF.Team.US or difficulty < CFSupport.Diff.NORMAL:
		return
	if not bool(air_allowed[team]):
		return
	var st: Dictionary = ai_support_state[team]
	if time < float(st["next_call"]):
		return
	if int(support_budgets[team].get("air", 0)) <= 0 or int(ai_support_calls[team]["air"]) > 0:
		return
	if time < float(support_cooldowns[team].get("air", 0.0)):
		return
	var tg: Dictionary = _ai_contact_targets(team)
	if tg["men"].is_empty() and tg["vehs"].is_empty():
		return
	var target: Vector2 = tg["centroid"]
	if _ai_spotted_in_area(team, target, 70.0) < 3 and tg["vehs"].is_empty():
		return
	if not _ai_danger_close_ok(team, target, CFSupport.AIR_IMPACT_RADIUS + 16.0):
		return
	var res: Dictionary = request_air_strike(team, target)
	if bool(res.get("ok", false)):
		_mark_mission_ai(int(res["mission_id"]))
		ai_support_calls[team]["air"] = 1
		st["next_call"] = time + CFSupport.ai_call_gap(difficulty)
# ---------------------------------------------------------------------------
# Phase 3C: mines, IEDs and engineers
# ---------------------------------------------------------------------------

func _setup_mines_state() -> void:
	mines.clear()
	_next_mine_id = 1
	ai_mines_placed = [0, 0]
	var delay: float = CFMines.ai_first_place_delay(difficulty)
	ai_mine_state = [{"next_place": delay}, {"next_place": delay}]
	_engineer_ai_timer = 0.0

func _suffix(team: int) -> String:
	return "us" if team == CF.Team.US else "ins"

func mine_visible_to(m: Dictionary, team: int) -> bool:
	if int(m["team"]) == team:
		return true
	return bool(m.get("spotted_" + _suffix(team), false))

func unit_engineer(unit_id: int) -> CFSoldier:
	if unit_id < 0 or unit_id >= units.size():
		return null
	for mid in units[unit_id]["member_ids"]:
		var s: CFSoldier = soldiers[int(mid)]
		if s.is_engineer and s.is_effective():
			return s
	return null

func unit_engineer_count(unit_id: int) -> int:
	if unit_id < 0 or unit_id >= units.size():
		return 0
	var n: int = 0
	for mid in units[unit_id]["member_ids"]:
		var s: CFSoldier = soldiers[int(mid)]
		if s.is_engineer and s.is_effective():
			n += 1
	return n

func unit_engineer_kits(unit_id: int) -> Dictionary:
	var av: int = 0
	var ied: int = 0
	if unit_id >= 0 and unit_id < units.size():
		for mid in units[unit_id]["member_ids"]:
			var s: CFSoldier = soldiers[int(mid)]
			if s.is_engineer and s.is_effective():
				av += s.engineer_av_mines_left
				ied += s.engineer_ieds_left
	return {"av": av, "ied": ied}

func _nearest_engineer(team: int, unit_id: int, pos: Vector2, engineer_id: int = -1) -> CFSoldier:
	if unit_id < 0 or unit_id >= units.size():
		return null
	if engineer_id >= 0 and engineer_id < soldiers.size():
		var cand: CFSoldier = soldiers[engineer_id]
		if cand.is_engineer and cand.is_effective() and cand.team == team and cand.unit_id == unit_id:
			return cand
	var best: CFSoldier = null
	var best_d: float = 1.0e20
	for mid in units[unit_id]["member_ids"]:
		var s: CFSoldier = soldiers[int(mid)]
		if not s.is_engineer or not s.is_effective() or s.team != team:
			continue
		var d: float = s.pos.distance_to(pos)
		if d < best_d:
			best_d = d
			best = s
	return best

func _mine_by_id(mine_id: int) -> Dictionary:
	for m in mines:
		if int(m["id"]) == mine_id:
			return m
	return {}

func _mine_index(mine_id: int) -> int:
	for i in range(mines.size()):
		if int(mines[i]["id"]) == mine_id:
			return i
	return -1

func mine_near(team: int, pos: Vector2, radius: float, own_too: bool = false) -> Dictionary:
	var best: Dictionary = {}
	var best_d: float = 1.0e20
	for m in mines:
		if int(m["team"]) == team and not own_too:
			continue
		if not mine_visible_to(m, team):
			continue
		var d: float = (m["pos"] as Vector2).distance_to(pos)
		if d <= radius and d < best_d:
			best_d = d
			best = m
	return best

## Place an anti-vehicle mine or anti-personnel IED from an engineer's kit.
func place_mine(team: int, unit_id: int, kind: String, pos: Vector2, is_ai: bool = false, engineer_id: int = -1) -> Dictionary:
	if kind != CFMines.KIND_AV and kind != CFMines.KIND_AP:
		return {"ok": false, "reason": "BAD MINE TYPE"}
	if unit_id < 0 or unit_id >= units.size():
		return {"ok": false, "reason": "NO ENGINEER"}
	if int(units[unit_id]["team"]) != team:
		return {"ok": false, "reason": "WRONG TEAM"}
	var eng: CFSoldier = _nearest_engineer(team, unit_id, pos, engineer_id)
	if eng == null:
		return {"ok": false, "reason": "NO ENGINEER"}
	if float(eng.engineer_place_cd) > 0.0:
		return {"ok": false, "reason": "ENGINEER BUSY"}
	if kind == CFMines.KIND_AV and eng.engineer_av_mines_left <= 0:
		return {"ok": false, "reason": "NO AV MINES"}
	if kind == CFMines.KIND_AP and eng.engineer_ieds_left <= 0:
		return {"ok": false, "reason": "NO IEDS"}
	pos = clamp_world(pos, 12.0)
	if pos.distance_to(eng.pos) > CFMines.PLACE_RANGE:
		return {"ok": false, "reason": "TOO FAR"}
	for em in mines:
		if (em["pos"] as Vector2).distance_to(pos) < CFMines.MINE_MIN_SPACING:
			return {"ok": false, "reason": "TOO CLOSE TO MINE"}
	if eng.clearing_mine_id != -1:
		cancel_clear_mine(eng.id, "place")
	var rec: Dictionary = {
		"id": _next_mine_id, "kind": kind, "team": team, "pos": pos,
		"placed_by": eng.id, "unit_id": unit_id, "ai": is_ai,
		"spotted_us": false, "spotted_ins": false, "marked_us": false, "marked_ins": false,
		"clearing_by": -1, "clear_progress": 0.0, "armed": true, "age": 0.0,
		"hazard_us": false, "hazard_ins": false, "on_objective": _mine_on_objective({"pos": pos, "kind": kind}),
	}
	_next_mine_id += 1
	mines.append(rec)
	if kind == CFMines.KIND_AV:
		eng.engineer_av_mines_left -= 1
	else:
		eng.engineer_ieds_left -= 1
	eng.engineer_place_cd = CFMines.PLACE_COOLDOWN
	stats[team]["mines_placed"] += 1
	if is_ai:
		ai_mines_placed[team] = int(ai_mines_placed[team]) + 1
	_emit_event({"type": "mine_placed", "mine": int(rec["id"]), "kind": kind, "team": team, "pos": pos, "ai": is_ai})
	return {"ok": true, "id": int(rec["id"]), "mine": rec, "reason": ""}

func _mine_on_objective(m: Dictionary) -> bool:
	var p: Vector2 = m.get("pos", Vector2.ZERO)
	for b in buildings:
		if (b.rect as Rect2).grow(CFMines.OBJECTIVE_RANGE).has_point(p):
			return true
	return false

func _spot_mine(m: Dictionary, team: int) -> bool:
	if int(m["team"]) == team:
		return false
	var key: String = "spotted_" + _suffix(team)
	if bool(m.get(key, false)):
		return false
	m[key] = true
	_emit_event({"type": "mine_spotted", "mine": int(m["id"]), "kind": String(m["kind"]), "team": team, "pos": m["pos"]})
	if (team == CF.Team.INS and ai_enabled) or (team == CF.Team.US and us_ai_enabled):
		mark_mine(team, int(m["id"]))
	return true

func _update_mine_detection() -> void:
	if mines.is_empty():
		return
	for m in mines:
		if not bool(m.get("armed", true)):
			continue
		var mpos: Vector2 = m["pos"]
		var mt: int = int(m["team"])
		# Engineers detect hidden enemy mines nearby.
		for s in soldiers:
			if not s.is_engineer or not s.is_effective() or s.team == mt or s.floor_level != 0:
				continue
			if bool(m.get("spotted_" + _suffix(s.team), false)):
				continue
			if s.pos.distance_to(mpos) <= CFMines.ENGINEER_DETECT_RADIUS:
				_spot_mine(m, s.team)
		# Recon drones spot mines inside their search radius.
		for d in drone_list:
			if not bool(d["alive"]):
				continue
			var dteam: int = int(d["team"])
			if dteam == mt or bool(m.get("spotted_" + _suffix(dteam), false)):
				continue
			if (d["pos"] as Vector2).distance_to(mpos) <= CFMines.RECON_SPOT_RADIUS and has_los(d["pos"], mpos, 0, 0):
				_spot_mine(m, dteam)

## Mark a spotted mine so the whole team sees the warning marker.
func mark_mine(team: int, mine_id: int) -> Dictionary:
	var m: Dictionary = _mine_by_id(mine_id)
	if m.is_empty():
		return {"ok": false, "reason": "NO MINE"}
	if not mine_visible_to(m, team):
		return {"ok": false, "reason": "NOT SPOTTED"}
	var key: String = "marked_" + _suffix(team)
	if bool(m.get(key, false)):
		return {"ok": true, "id": mine_id, "already": true}
	m[key] = true
	_emit_event({"type": "mine_marked", "mine": mine_id, "kind": String(m["kind"]), "team": team, "pos": m["pos"]})
	return {"ok": true, "id": mine_id, "kind": String(m["kind"]), "pos": m["pos"]}

func mark_nearest_spotted_mine(team: int, pos: Vector2, max_dist: float = 520.0) -> Dictionary:
	var best: Dictionary = {}
	var best_d: float = 1.0e20
	for m in mines:
		if int(m["team"]) == team or not mine_visible_to(m, team):
			continue
		if bool(m.get("marked_" + _suffix(team), false)):
			continue
		var d: float = (m["pos"] as Vector2).distance_to(pos)
		if d <= max_dist and d < best_d:
			best_d = d
			best = m
	if best.is_empty():
		return {"ok": false, "reason": "NO SPOTTED MINE"}
	return mark_mine(team, int(best["id"]))

func nearby_hidden_enemy_mine(team: int, pos: Vector2, radius: float = CFMines.HINT_RADIUS) -> Dictionary:
	var best: Dictionary = {}
	var best_d: float = 1.0e20
	for m in mines:
		if int(m["team"]) == team or mine_visible_to(m, team) or not bool(m.get("armed", true)):
			continue
		var d: float = (m["pos"] as Vector2).distance_to(pos)
		if d <= radius and d < best_d:
			best_d = d
			best = m
	return best

## Hidden enemy mine close to any effective member or vehicle of one unit.
func unit_hidden_mine_hazard(team: int, unit_id: int, radius: float = CFMines.HINT_RADIUS) -> Dictionary:
	if unit_id < 0 or unit_id >= units.size():
		return {}
	for mid in units[unit_id]["member_ids"]:
		var s: CFSoldier = soldiers[int(mid)]
		if not s.alive or s.surrendered:
			continue
		var h: Dictionary = nearby_hidden_enemy_mine(team, s.pos, radius)
		if not h.is_empty():
			return h
	for v in vehicles:
		if v.alive and v.unit_id == unit_id:
			var h2: Dictionary = nearby_hidden_enemy_mine(team, v.pos, radius)
			if not h2.is_empty():
				return h2
	return {}

## Engineer starts a timed clear. The mine does not trigger while it is being cleared.
func order_clear_mine(soldier_id: int, mine_id: int) -> Dictionary:
	if soldier_id < 0 or soldier_id >= soldiers.size():
		return {"ok": false, "reason": "NO ENGINEER"}
	var s: CFSoldier = soldiers[soldier_id]
	if not s.is_engineer or not s.is_effective():
		return {"ok": false, "reason": "NO ENGINEER"}
	var m: Dictionary = _mine_by_id(mine_id)
	if m.is_empty():
		return {"ok": false, "reason": "NO MINE"}
	if int(m["team"]) == s.team:
		return {"ok": false, "reason": "OWN MINE"}
	if s.clearing_mine_id == mine_id:
		return {"ok": true, "soldier": s.id, "mine": mine_id, "already": true}
	if s.floor_level != 0:
		return {"ok": false, "reason": "TOO FAR"}
	if s.pos.distance_to(m["pos"]) > CFMines.ENGINEER_CLEAR_RADIUS:
		return {"ok": false, "reason": "TOO FAR"}
	if s.clearing_mine_id != -1:
		cancel_clear_mine(s.id, "switch")
	var other: int = int(m.get("clearing_by", -1))
	if other != -1 and other != s.id and other >= 0 and other < soldiers.size():
		cancel_clear_mine(other, "switch")
	_spot_mine(m, s.team)
	s.clearing_mine_id = mine_id
	s.clear_timer = 0.0
	s.clear_total = CFMines.CLEAR_TIME
	s.moving = false
	s.has_move_target = false
	s.path = PackedVector2Array()
	s.path_index = 0
	s.aim_target_id = -1
	s.burst_left = 0
	s.area_fire_active = false
	m["clearing_by"] = s.id
	m["clear_progress"] = 0.0
	_emit_event({"type": "mine_clear_start", "mine": mine_id, "soldier": s.id, "team": s.team, "pos": m["pos"], "kind": String(m["kind"])})
	return {"ok": true, "soldier": s.id, "mine": mine_id, "reason": ""}

func cancel_clear_mine(soldier_id: int, reason: String = "move") -> void:
	if soldier_id < 0 or soldier_id >= soldiers.size():
		return
	var s: CFSoldier = soldiers[soldier_id]
	if s.clearing_mine_id == -1:
		return
	var mid: int = s.clearing_mine_id
	s.clearing_mine_id = -1
	s.clear_timer = 0.0
	s.clear_total = 0.0
	var m: Dictionary = _mine_by_id(mid)
	if not m.is_empty():
		if int(m.get("clearing_by", -1)) == soldier_id:
			m["clearing_by"] = -1
			m["clear_progress"] = 0.0
		_emit_event({"type": "mine_clear_interrupted", "mine": mid, "soldier": soldier_id, "team": s.team, "pos": m["pos"], "reason": reason})

func disarm_ied_on_objective(soldier_id: int, mine_id: int) -> Dictionary:
	var m: Dictionary = _mine_by_id(mine_id)
	if m.is_empty():
		return {"ok": false, "reason": "NO MINE"}
	if String(m["kind"]) != CFMines.KIND_AP:
		return {"ok": false, "reason": "NOT AN IED"}
	if not _mine_on_objective(m):
		return {"ok": false, "reason": "NOT ON OBJECTIVE"}
	return order_clear_mine(soldier_id, mine_id)

func _clear_engineer_ai_task(s: CFSoldier) -> void:
	s.engineer_ai_task = ""
	s.engineer_ai_kind = ""
	s.engineer_ai_mine_id = -1
	s.engineer_ai_target = Vector2.ZERO
	s.engineer_ai_control = false

func _update_mine_hazard(m: Dictionary) -> void:
	var mt: int = int(m["team"])
	var mp: Vector2 = m["pos"]
	for team in [CF.Team.US, CF.Team.INS]:
		if team == mt:
			continue
		var suffix: String = _suffix(team)
		var near: bool = false
		if not bool(m.get("spotted_" + suffix, false)):
			for s in soldiers:
				if s.is_effective() and s.team == team and s.floor_level == 0 and s.pos.distance_to(mp) <= CFMines.HINT_RADIUS:
					near = true
					break
			if not near and String(m["kind"]) == CFMines.KIND_AV:
				for v in vehicles:
					if v.alive and v.team == team and v.pos.distance_to(mp) <= CFMines.HINT_RADIUS + v.radius:
						near = true
						break
		var hkey: String = "hazard_" + suffix
		if near and not bool(m.get(hkey, false)):
			m[hkey] = true
			_emit_event({"type": "mine_hazard", "mine": int(m["id"]), "team": team, "pos": mp})
		elif not near:
			m[hkey] = false

func _update_mines(dt: float) -> void:
	for s in soldiers:
		if float(s.engineer_place_cd) > 0.0:
			s.engineer_place_cd = maxf(0.0, s.engineer_place_cd - dt)
	if mines.is_empty():
		return
	# AI engineers start clearing as soon as they are inside clear reach.
	for s in soldiers:
		if s.engineer_ai_task == "clear" and s.is_engineer and s.is_effective() and s.clearing_mine_id == -1:
			var tm: Dictionary = _mine_by_id(s.engineer_ai_mine_id)
			if not tm.is_empty() and int(tm["team"]) != s.team and s.pos.distance_to(tm["pos"]) <= CFMines.ENGINEER_CLEAR_RADIUS:
				s.moving = false
				s.has_move_target = false
				s.path = PackedVector2Array()
				s.path_index = 0
				order_clear_mine(s.id, int(tm["id"]))
	# Clearing progress. Any move, wound or loss of the engineer interrupts the clear.
	for s in soldiers:
		if s.clearing_mine_id == -1:
			continue
		var mid: int = s.clearing_mine_id
		var mi: int = _mine_index(mid)
		if mi < 0 or not s.is_engineer or not s.is_effective() or s.moving or s.floor_level != 0 or s.pos.distance_to(mines[mi]["pos"]) > CFMines.ENGINEER_CLEAR_RADIUS + 4.0:
			cancel_clear_mine(s.id, "interrupted")
			continue
		s.clear_timer += dt
		var m: Dictionary = mines[mi]
		m["clear_progress"] = clampf(s.clear_timer / CFMines.CLEAR_TIME, 0.0, 1.0)
		s.facing = lerp_angle(s.facing, (m["pos"] - s.pos).angle(), minf(1.0, dt * 8.0))
		if s.clear_timer >= CFMines.CLEAR_TIME:
			var mteam: int = int(m["team"])
			var mkind: String = String(m["kind"])
			var mpos: Vector2 = m["pos"]
			mines.remove_at(mi)
			s.clearing_mine_id = -1
			s.clear_timer = 0.0
			s.clear_total = 0.0
			stats[s.team]["mines_cleared"] += 1
			if s.engineer_ai_task == "clear":
				_clear_engineer_ai_task(s)
			_emit_event({"type": "mine_cleared", "mine": mid, "kind": mkind, "team": mteam, "by_team": s.team, "soldier": s.id, "pos": mpos})
	# Hazard warning, then triggers. A mine being cleared is safe and does not fire.
	var i: int = mines.size() - 1
	while i >= 0:
		var m2: Dictionary = mines[i]
		m2["age"] = float(m2["age"]) + dt
		_update_mine_hazard(m2)
		if int(m2.get("clearing_by", -1)) != -1 or not bool(m2.get("armed", true)):
			i -= 1
			continue
		var mt: int = int(m2["team"])
		var mp: Vector2 = m2["pos"]
		var kind: String = String(m2["kind"])
		var trig_v: CFVehicle = null
		var trig_s: CFSoldier = null
		if kind == CFMines.KIND_AV:
			for v in vehicles:
				if not v.alive or v.team == mt:
					continue
				if v.pos.distance_to(mp) <= CFMines.AV_TRIGGER_RADIUS + v.radius * 0.25:
					trig_v = v
					break
		else:
			for s2 in soldiers:
				if not s2.is_effective() or s2.team == mt or s2.floor_level != 0:
					continue
				if s2.clearing_mine_id == int(m2["id"]):
					continue
				if s2.pos.distance_to(mp) <= CFMines.AP_TRIGGER_RADIUS:
					trig_s = s2
					break
		if trig_v == null and trig_s == null:
			i -= 1
			continue
		mines.remove_at(i)
		stats[mt]["mines_triggered"] += 1
		_detonate_mine(m2, trig_v, trig_s)
		i -= 1

func _detonate_mine(m: Dictionary, vehicle: CFVehicle, soldier: CFSoldier) -> void:
	var mt: int = int(m["team"])
	var pos: Vector2 = m["pos"]
	var kind: String = String(m["kind"])
	var mid: int = int(m["id"])
	var victim_team: int = -1
	var radius: float = CFMines.AP_BLAST_RADIUS if kind == CFMines.KIND_AP else CFMines.AV_BLAST_RADIUS
	_spawn_explosion_effects(pos, radius)
	_add_effect({"type": "explosion", "pos": pos, "vel": Vector2.ZERO, "life": 0.42, "max_life": 0.42, "radius": 56.0 if kind == CFMines.KIND_AV else 46.0, "seed": _next_seed()})
	_add_effect({"type": "debris", "pos": pos, "vel": Vector2(rng.randf_range(-40.0, 40.0), rng.randf_range(-80.0, -30.0)), "life": 0.7, "max_life": 0.7, "radius": 5.0, "seed": _next_seed()})
	_add_decal({"type": "crater", "pos": pos, "life": 999.0, "radius": 24.0})
	_add_decal({"type": "scorch", "pos": pos, "life": 999.0, "radius": 42.0})
	if kind == CFMines.KIND_AV:
		if vehicle != null and vehicle.alive:
			victim_team = vehicle.team
			var dmg: float = CFMines.AV_DAMAGE * (1.3 if vehicle.light else 1.0)
			vehicle.last_hit_side = "mine"
			vehicle.hp = maxf(0.0, vehicle.hp - dmg)
			vehicle.hit_flash = 0.22
			stats[mt]["mine_hits"] += 1
			damage_vehicle_module(vehicle, "tracks", CFMines.AV_TRACK_DAMAGE, "mine")
			damage_vehicle_module(vehicle, "engine", CFMines.AV_ENGINE_DAMAGE, "mine")
			if vehicle.hp <= 0.0:
				_destroy_vehicle(vehicle, null, "mine")
		_emit_event({"type": "mine_triggered", "mine": mid, "kind": kind, "team": mt, "pos": pos, "victim": "vehicle", "victim_team": victim_team, "vehicle": vehicle.id if vehicle != null else -1, "hits": 1})
	else:
		if soldier != null:
			victim_team = soldier.team
		var hits: int = 0
		for s in soldiers:
			if not s.is_effective() or s.team == mt:
				continue
			var d: float = s.pos.distance_to(pos)
			if d > CFMines.AP_BLAST_RADIUS + 14.0:
				continue
			var f: float = clampf(1.0 - 0.68 * pow(clampf(d / CFMines.AP_BLAST_RADIUS, 0.0, 1.0), 1.1), 0.22, 1.0)
			apply_suppression(s, 62.0 * f)
			if d <= CFMines.AP_BLAST_RADIUS:
				apply_damage_to_soldier(s, CFMines.AP_BLAST_DAMAGE * f, -1, mt, -1, "ied")
				hits += 1
		if soldier != null and soldier.alive and soldier.team != mt:
			apply_damage_to_soldier(soldier, CFMines.AP_DIRECT_DAMAGE, -1, mt, -1, "ied")
			hits += 1
		stats[mt]["mine_hits"] += hits
		_emit_event({"type": "mine_triggered", "mine": mid, "kind": kind, "team": mt, "pos": pos, "victim": "infantry", "victim_team": victim_team, "hits": hits})
	_emit_event({"type": "explosion", "pos": pos, "radius": radius, "shell": false, "weapon": "ied" if kind == CFMines.KIND_AP else "av_mine", "throwable": false, "support": false, "team": mt})

## Order a vehicle to move. Known enemy mines are routed around.
func issue_vehicle_move_order(vehicle_id: int, target_pos: Vector2, facing: float) -> bool:
	var v: CFVehicle = vehicle_by_id(vehicle_id)
	if v == null or not v.alive:
		return false
	target_pos = clamp_world(target_pos, 26.0)
	v.move_target = target_pos
	v.final_facing = facing
	v.has_move_target = v.pos.distance_to(target_pos) > 6.0 or absf(CF.angle_diff(facing, v.hull_facing)) > 0.06
	v.path = _vehicle_mine_safe_path(v, target_pos)
	v.path_index = 0
	v.stuck_time = 0.0
	return true

func _known_mines_for_team(team: int) -> Array:
	var out: Array = []
	for m in mines:
		if int(m["team"]) != team and bool(m.get("spotted_" + _suffix(team), false)):
			out.append(m)
	return out

func _mine_path_len(path: PackedVector2Array, start: Vector2 = Vector2.INF) -> float:
	var total: float = 0.0
	var prev: Vector2 = start if start != Vector2.INF else (path[0] if path.size() > 0 else Vector2.ZERO)
	for wp in path:
		total += prev.distance_to(wp)
		prev = wp
	return total

func _mine_segment_dist(a: Vector2, b: Vector2, p: Vector2) -> float:
	return CFGeo.seg_point_dist(a, b, p)

func _mine_path_near(path: PackedVector2Array, start: Vector2, point: Vector2, radius: float) -> bool:
	var radius_sq: float = radius * radius
	var prev: Vector2 = start
	if prev.distance_squared_to(point) <= radius_sq:
		return true
	for wp in path:
		if wp.distance_squared_to(point) <= radius_sq:
			return true
		if _mine_segment_dist(prev, wp, point) <= radius:
			return true
		prev = wp
	return false

func _vehicle_mine_safe_path(v: CFVehicle, target: Vector2) -> PackedVector2Array:
	var base: PackedVector2Array = nav_tank.find_path(v.pos, target)
	var known: Array = _known_mines_for_team(v.team)
	if known.is_empty():
		return base
	var avoid_r: float = CFMines.MINE_AVOID_RADIUS + v.radius
	var conflict: bool = false
	for m in known:
		if _mine_path_near(base, v.pos, m["pos"], avoid_r):
			conflict = true
			break
	if not conflict:
		return base
	var cur: Vector2 = v.pos
	var out: PackedVector2Array = PackedVector2Array()
	var guard: int = 0
	while guard < 4:
		guard += 1
		var hit_m: Dictionary = {}
		for m in known:
			if _mine_segment_dist(cur, target, m["pos"]) <= avoid_r:
				hit_m = m
				break
		if hit_m.is_empty():
			break
		var mp: Vector2 = hit_m["pos"]
		var to_t: Vector2 = target - cur
		if to_t.length() < 1.0:
			break
		var dir: Vector2 = to_t.normalized()
		var perp: Vector2 = Vector2(-dir.y, dir.x)
		var off: float = CFMines.MINE_AVOID_RADIUS + v.radius + CFMines.MINE_AVOID_MARGIN
		var ahead: float = CFMines.MINE_AVOID_RADIUS + v.radius + 12.0
		var cands_a: Array[Vector2] = [clamp_world(mp - dir * ahead + perp * off, 30.0), clamp_world(mp - dir * ahead - perp * off, 30.0)]
		var cands_b: Array[Vector2] = [clamp_world(mp + dir * ahead + perp * off, 30.0), clamp_world(mp + dir * ahead - perp * off, 30.0)]
		var best_len: float = 1.0e20
		var best_pts: Array = []
		var best_end: Vector2 = cur
		for side_i in range(2):
			var a: Vector2 = cands_a[side_i]
			var b: Vector2 = cands_b[side_i]
			if nav_tank.is_blocked_point(a) or nav_tank.is_blocked_point(b):
				continue
			var l1: PackedVector2Array = nav_tank.find_path(cur, a)
			var l2: PackedVector2Array = nav_tank.find_path(a, b)
			var l3: PackedVector2Array = nav_tank.find_path(b, target)
			var total: float = _mine_path_len(l1, cur) + _mine_path_len(l2, a) + _mine_path_len(l3, b)
			if total < best_len:
				best_len = total
				best_pts = [l1, l2, l3]
				best_end = b
		if best_pts.is_empty():
			var side: Vector2 = clamp_world(mp + perp * off, 30.0)
			if nav_tank.is_blocked_point(side):
				side = clamp_world(mp - perp * off, 30.0)
			var leg: PackedVector2Array = nav_tank.find_path(cur, side)
			for wp in leg:
				out.append(wp)
			out.append(side)
			cur = side
		else:
			for seg in best_pts:
				for wp in (seg as PackedVector2Array):
					out.append(wp)
			cur = best_end
		known.erase(hit_m)
	for wp in nav_tank.find_path(cur, target):
		out.append(wp)
	if out.is_empty():
		return base
	return out

func _vehicle_avoid_known_mines(v: CFVehicle) -> void:
	if v == null or not v.alive or not v.has_move_target or mines.is_empty():
		return
	if float(v.mine_reroute_cd) > 0.0:
		return
	var known: Array = _known_mines_for_team(v.team)
	if known.is_empty():
		return
	var avoid_r: float = CFMines.MINE_AVOID_RADIUS + v.radius
	var close: bool = false
	for m in known:
		if (m["pos"] as Vector2).distance_to(v.pos) <= 280.0:
			close = true
			break
	if not close:
		return
	var near: bool = false
	var prev: Vector2 = v.pos
	for k in range(v.path_index, v.path.size()):
		var wp: Vector2 = v.path[k]
		for m in known:
			if _mine_segment_dist(prev, wp, m["pos"]) <= avoid_r:
				near = true
				break
		if near:
			break
		prev = wp
	if not near:
		for m in known:
			if _mine_segment_dist(prev, v.move_target, m["pos"]) <= avoid_r:
				near = true
				break
	if not near:
		return
	var new_path: PackedVector2Array = _vehicle_mine_safe_path(v, v.move_target)
	if new_path.size() > 0:
		v.path = new_path
		v.path_index = 0
		v.stuck_time = 0.0
		v.mine_reroute_cd = 0.6
		_emit_event({"type": "vehicle_mine_reroute", "vehicle": v.id, "team": v.team, "pos": v.pos})

func _mine_point_valid(pos: Vector2, allow_inside_building: bool = false) -> bool:
	if pos.x < 24.0 or pos.x > world_w - 24.0 or pos.y < 24.0 or pos.y > world_h - 24.0:
		return false
	if nav_inf != null and nav_inf.is_blocked_point(pos):
		return false
	if map_id == CFMaps.GRAND_ID:
		_ensure_move_cache()
		if not allow_inside_building:
			var mbkt: Variant = _occ_grid.get(Vector2i(int(floor(pos.x / OCC_CELL)), int(floor(pos.y / OCC_CELL))))
			if mbkt is Array:
				for bi in (mbkt as Array):
					if ((buildings[int(bi)] as CFBuilding).rect as Rect2).grow(10.0).has_point(pos):
						return false
		var cbkt: Variant = _cover_near_grid.get(_spot_cell(pos))
		if cbkt is Array:
			for c in (cbkt as Array):
				if bool(c["crushed"]):
					continue
				if CFGeo.dist_to_rect(pos, c["rect"]) < 18.0:
					return false
		return true
	if not allow_inside_building:
		for b in buildings:
			if (b.rect as Rect2).grow(10.0).has_point(pos):
				return false
	for c in covers:
		if bool(c["crushed"]):
			continue
		if CFGeo.dist_to_rect(pos, c["rect"]) < 18.0:
			return false
	return true

## Pick a likely route or objective point within the engineer's placement reach.
## The engineer does not leave the squad to place a mine, so existing battles keep their balance.
func _ai_mine_placement_target(team: int, kind: String, from_pos: Vector2) -> Vector2:
	var best: Vector2 = Vector2.INF
	var best_score: float = 1.0e20
	var is_grand: bool = map_id == CFMaps.GRAND_ID
	if is_grand:
		_ensure_move_cache()
	var ref_y: float = 4080.0 if is_grand else 374.0
	var road_y0: float = 3980.0 if is_grand else 330.0
	var road_y1: float = 4180.0 if is_grand else 420.0
	var ideal_x: float = 430.0 if team == CF.Team.US else 680.0
	if is_grand:
		ideal_x = 3850.0 if team == CF.Team.US else 4450.0
	if difficulty == CFMines.Diff.HARD:
		ideal_x = 560.0 if team == CF.Team.US else 620.0
		if is_grand:
			ideal_x = 3950.0 if team == CF.Team.US else 4330.0
	elif difficulty == CFMines.Diff.EASY:
		ideal_x = clampf(from_pos.x + (60.0 if team == CF.Team.US else -60.0), 300.0, 980.0)
		if is_grand:
			ideal_x = clampf(from_pos.x + (60.0 if team == CF.Team.US else -60.0), world_w * 0.25, world_w * 0.75)
	var enemy_dir: Vector2 = Vector2(1, 0) if team == CF.Team.US else Vector2(-1, 0)
	var max_r: float = CFMines.PLACE_RANGE - 8.0
	var ring: Array[float] = [22.0, 36.0, 50.0, max_r]
	for rad in ring:
		var steps: int = 12 if rad < 40.0 else 16
		for i in range(steps):
			var ang: float = TAU * float(i) / float(steps)
			var p: Vector2 = clamp_world(from_pos + Vector2.from_angle(ang) * rad, 24.0)
			if not _mine_point_valid(p):
				continue
			var too_close: bool = false
			for em in mines:
				if (em["pos"] as Vector2).distance_to(p) < CFMines.MINE_MIN_SPACING + 4.0:
					too_close = true
					break
			if too_close:
				continue
			var on_road: bool = p.y >= road_y0 and p.y <= road_y1
			var near_obj: bool = false
			if is_grand:
				var nbkt: Variant = _occ_grid.get(Vector2i(int(floor(p.x / OCC_CELL)), int(floor(p.y / OCC_CELL))))
				if nbkt is Array:
					for bi in (nbkt as Array):
						if CFGeo.dist_to_rect(p, (buildings[int(bi)] as CFBuilding).rect) <= 44.0:
							near_obj = true
							break
			else:
				for b in buildings:
					if CFGeo.dist_to_rect(p, b.rect) <= 44.0:
						near_obj = true
						break
			var sc: float = p.distance_to(from_pos) * 0.35 + absf(p.x - ideal_x) * 0.18 + absf(p.y - ref_y) * 0.10
			if kind == CFMines.KIND_AV:
				sc -= 70.0 if on_road else 0.0
				sc += 40.0 if near_obj else 0.0
			else:
				sc -= 65.0 if near_obj else 0.0
				sc -= 28.0 if on_road else 0.0
			# Prefer the side toward the enemy so the mine sits on an approach route.
			sc -= (p - from_pos).normalized().dot(enemy_dir) * 18.0
			if sc < best_score:
				best_score = sc
				best = p
		if best != Vector2.INF and best_score < 30.0:
			break
	if best == Vector2.INF:
		return from_pos
	return best

func _ai_engineer_move_to(s: CFSoldier, target: Vector2) -> void:
	if s == null or not s.is_effective() or s.floor_level != 0:
		return
	var dest: Vector2 = target
	if nav_inf.is_blocked_point(dest):
		dest = nav_inf.nearest_free_world(dest)
	_release_soldier_cover(s)
	s.move_target = dest
	s.has_move_target = true
	s.path = nav_inf.find_path(s.pos, dest)
	s.path_index = 0
	s.stuck_time = 0.0
	s.moving = s.path.size() > 0 and s.pos.distance_to(dest) > 4.0
	s.engineer_ai_control = true

func _team_has_vehicle(team: int) -> bool:
	for v in vehicles:
		if v.alive and v.team == team:
			return true
	return false

func _ai_engineer_for_team(team: int) -> CFSoldier:
	for uid in range(units.size()):
		var u: Dictionary = units[uid]
		if int(u["team"]) != team or String(u["kind"]) != "infantry":
			continue
		for mid in u["member_ids"]:
			var s: CFSoldier = soldiers[int(mid)]
			if s.is_engineer and s.is_effective():
				return s
	return null

## AI engineers: clear spotted enemy mines in the squad's way, then place mines on routes/objectives.
func _update_engineer_ai(_dt: float) -> void:
	for team in [CF.Team.US, CF.Team.INS]:
		if not ai_controls_team(team):
			continue
		var eng: CFSoldier = _ai_engineer_for_team(team)
		if eng == null:
			continue
		var suffix: String = _suffix(team)
		if eng.engineer_ai_task == "clear":
			var cm: Dictionary = _mine_by_id(eng.engineer_ai_mine_id)
			if cm.is_empty() or int(cm["team"]) == team or not mine_visible_to(cm, team):
				if eng.clearing_mine_id != -1:
					cancel_clear_mine(eng.id, "target_gone")
				_clear_engineer_ai_task(eng)
		elif eng.engineer_ai_task == "place":
			if eng.engineer_ai_kind == CFMines.KIND_AV and eng.engineer_av_mines_left <= 0:
				_clear_engineer_ai_task(eng)
			elif eng.engineer_ai_kind == CFMines.KIND_AP and eng.engineer_ieds_left <= 0:
				_clear_engineer_ai_task(eng)
		if eng.engineer_ai_task == "" and eng.clearing_mine_id == -1:
			var clear_radius: float = CFMines.ai_clear_radius(difficulty)
			var target_m: Dictionary = {}
			var best_d: float = 1.0e20
			for m in mines:
				if int(m["team"]) == team or not bool(m.get("spotted_" + suffix, false)):
					continue
				var mp: Vector2 = m["pos"]
				var relevant: bool = eng.pos.distance_to(mp) <= clear_radius
				if not relevant:
					for s in soldiers:
						if s.is_effective() and s.team == team and s.pos.distance_to(mp) <= clear_radius * 0.72:
							relevant = true
							break
				if not relevant:
					continue
				var d: float = eng.pos.distance_to(mp)
				if d < best_d:
					best_d = d
					target_m = m
			if not target_m.is_empty():
				eng.engineer_ai_task = "clear"
				eng.engineer_ai_kind = ""
				eng.engineer_ai_mine_id = int(target_m["id"])
				var mpos: Vector2 = target_m["pos"]
				var away: Vector2 = eng.pos - mpos
				if away.length() < 1.0:
					away = Vector2.RIGHT
				var stand: Vector2 = clamp_world(mpos + away.normalized() * (CFMines.ENGINEER_CLEAR_RADIUS - 8.0), 20.0)
				eng.engineer_ai_target = stand
				_ai_engineer_move_to(eng, stand)
			else:
				var st: Dictionary = ai_mine_state[team]
				var limit: int = CFMines.ai_mine_limit(difficulty)
				if time >= float(st.get("next_place", 0.0)) and int(ai_mines_placed[team]) < limit and float(eng.engineer_place_cd) <= 0.0:
					var kind: String = ""
					if _team_has_vehicle(1 - team) and eng.engineer_av_mines_left > 0:
						kind = CFMines.KIND_AV
					elif eng.engineer_ieds_left > 0:
						kind = CFMines.KIND_AP
					elif eng.engineer_av_mines_left > 0:
						kind = CFMines.KIND_AV
					if kind != "":
						var tp: Vector2 = _ai_mine_placement_target(team, kind, eng.pos)
						var pr: Dictionary = place_mine(team, eng.unit_id, kind, tp, true, eng.id)
						if bool(pr.get("ok", false)):
							ai_mine_state[team]["next_place"] = time + CFMines.ai_place_gap(difficulty)
		if eng.engineer_ai_task == "clear":
			var cm2: Dictionary = _mine_by_id(eng.engineer_ai_mine_id)
			if not cm2.is_empty():
				var d2: float = eng.pos.distance_to(cm2["pos"])
				if eng.clearing_mine_id == int(cm2["id"]):
					pass
				elif d2 <= CFMines.ENGINEER_CLEAR_RADIUS:
					eng.moving = false
					eng.has_move_target = false
					eng.path = PackedVector2Array()
					eng.path_index = 0
					var rc: Dictionary = order_clear_mine(eng.id, int(cm2["id"]))
					if not bool(rc.get("ok", false)):
						_clear_engineer_ai_task(eng)
				elif not eng.has_move_target or eng.path.is_empty():
					_ai_engineer_move_to(eng, eng.engineer_ai_target)


# ---------------------------------------------------------------------------
# Phase 3C saves: placed mines stay in saves, old saves without mines load fine
# ---------------------------------------------------------------------------

const SAVE_VERSION: int = 1
const SAVE_GAME_VERSION: String = "0.11.0"

func save_state() -> Dictionary:
	var engs: Array = []
	for s in soldiers:
		if s.is_engineer:
			engs.append({
				"id": s.id, "av": s.engineer_av_mines_left, "ied": s.engineer_ieds_left,
				"alive": s.alive, "downed": s.downed, "surrendered": s.surrendered,
				"pos": s.pos, "health": s.health,
			})
	return {
		"save_version": SAVE_VERSION, "game_version": SAVE_GAME_VERSION,
		"seed": seed_value, "tick": tick, "time": time,
		"difficulty": difficulty, "support_enabled": support_enabled, "with_tank": with_tank,
		"us_faction": us_faction, "ins_faction": ins_faction,
		"ai_enabled": ai_enabled, "us_ai_enabled": us_ai_enabled,
		"map_id": map_id, "map_name": map_name, "map_subtitle": map_subtitle,
		"world_w": world_w, "world_h": world_h,
		"mode": mode, "player_side": player_side, "battle_size": battle_size,
		"player_loadout": player_loadout.duplicate(),
		"player_attachments": player_attachments.duplicate(true),
		"ai_attachments": ai_attachments.duplicate(true),
		"mission_id": mission_id, "mission_name": mission_name, "mission_desc": mission_desc,
		"mission_objective": mission_objective, "defend_time": defend_time, "defend_remaining": defend_remaining,
		"mission_complete": mission_complete, "objectives": objectives.duplicate(true),
		"defender_heat": defender_heat.duplicate(), "defender_reinforcements": defender_reinforcements,
		"defender_last_reinforced": defender_last_reinforced, "defender_deploy_count": defender_deploy_count,
		"result": result, "result_reason": result_reason, "result_time": result_time,
		"mines": mines.duplicate(true), "next_mine_id": _next_mine_id,
		"ai_mines_placed": ai_mines_placed.duplicate(),
		"engineers": engs, "stats": stats.duplicate(true),
	}

## Load a save of any version. Version 0 saves (and saves from before Phase 3C) have no mines.
func load_state(state: Dictionary) -> bool:
	if state == null:
		return false
	seed_value = int(state.get("seed", seed_value))
	rng.seed = seed_value
	tick = int(state.get("tick", tick))
	time = float(state.get("time", time))
	difficulty = clampi(int(state.get("difficulty", difficulty)), 0, 2)
	support_enabled = bool(state.get("support_enabled", support_enabled))
	with_tank = bool(state.get("with_tank", with_tank))
	us_faction = String(state.get("us_faction", us_faction))
	ins_faction = String(state.get("ins_faction", ins_faction))
	ai_enabled = bool(state.get("ai_enabled", ai_enabled))
	us_ai_enabled = bool(state.get("us_ai_enabled", us_ai_enabled))
	map_id = String(state.get("map_id", map_id))
	map_name = String(state.get("map_name", map_name))
	map_subtitle = String(state.get("map_subtitle", map_subtitle))
	world_w = float(state.get("world_w", world_w))
	world_h = float(state.get("world_h", world_h))
	mode = String(state.get("mode", mode))
	if not (mode in ["firefight", "attack", "defense"]):
		mode = "firefight"
	player_side = clampi(int(state.get("player_side", player_side)), 0, 1)
	battle_size = CF.normalize_battle_size(int(state.get("battle_size", CF.SIZE_SKIRMISH)))
	var raw_loadout: Variant = state.get("player_loadout", null)
	if raw_loadout is Array:
		player_loadout.clear()
		for lv in (raw_loadout as Array):
			player_loadout.append(String(lv))
	mission_id = String(state.get("mission_id", mission_id))
	mission_name = String(state.get("mission_name", mission_name))
	mission_desc = String(state.get("mission_desc", mission_desc))
	mission_objective = String(state.get("mission_objective", mission_objective))
	defend_time = float(state.get("defend_time", defend_time))
	defend_remaining = float(state.get("defend_remaining", defend_remaining))
	mission_complete = bool(state.get("mission_complete", mission_complete))
	var raw_objs: Variant = state.get("objectives", null)
	if raw_objs is Array:
		objectives.clear()
		for oi in range((raw_objs as Array).size()):
			var oe: Variant = raw_objs[oi]
			if not (oe is Dictionary):
				continue
			var od: Dictionary = oe
			objectives.append({
				"id": int(od.get("id", oi)), "name": String(od.get("name", "OBJECTIVE")),
				"pos": od.get("pos", Vector2.ZERO), "radius": float(od.get("radius", 160.0)),
				"owner_team": int(od.get("owner_team", -1)), "control": float(od.get("control", 0.0)),
				"contested": bool(od.get("contested", false)), "capture_time": float(od.get("capture_time", 5.0))
			})
	var raw_heat: Variant = state.get("defender_heat", null)
	defender_heat.clear()
	if raw_heat is Array:
		for hv in (raw_heat as Array):
			defender_heat.append(float(hv))
	while defender_heat.size() < objectives.size():
		defender_heat.append(0.0)
	if defender_heat.size() > objectives.size():
		defender_heat.resize(objectives.size())
	defender_reinforcements = int(state.get("defender_reinforcements", defender_reinforcements))
	defender_last_reinforced = int(state.get("defender_last_reinforced", defender_last_reinforced))
	defender_deploy_count = int(state.get("defender_deploy_count", defender_deploy_count))
	result = String(state.get("result", result))
	result_reason = String(state.get("result_reason", result_reason))
	result_time = float(state.get("result_time", result_time))
	# Restore placed mines. Missing or malformed "mines" in old saves becomes an empty mine list.
	mines.clear()
	for s in soldiers:
		s.clearing_mine_id = -1
		s.clear_timer = 0.0
		s.clear_total = 0.0
		s.engineer_place_cd = 0.0
		_clear_engineer_ai_task(s)
	var raw_mines: Variant = state.get("mines", [])
	var max_id: int = 0
	if raw_mines is Array:
		for entry in (raw_mines as Array):
			if not (entry is Dictionary):
				continue
			var e: Dictionary = entry
			var kind: String = String(e.get("kind", CFMines.KIND_AV))
			if kind != CFMines.KIND_AV and kind != CFMines.KIND_AP:
				kind = CFMines.KIND_AV
			var mid: int = int(e.get("id", max_id + 1))
			var pos: Vector2 = e.get("pos", Vector2.ZERO)
			var team: int = clampi(int(e.get("team", CF.Team.INS)), 0, 1)
			var rec: Dictionary = {
				"id": mid, "kind": kind, "team": team, "pos": pos,
				"placed_by": int(e.get("placed_by", -1)), "unit_id": int(e.get("unit_id", -1)),
				"ai": bool(e.get("ai", false)),
				"spotted_us": bool(e.get("spotted_us", false)), "spotted_ins": bool(e.get("spotted_ins", false)),
				"marked_us": bool(e.get("marked_us", false)), "marked_ins": bool(e.get("marked_ins", false)),
				"clearing_by": -1, "clear_progress": 0.0, "armed": bool(e.get("armed", true)),
				"age": float(e.get("age", 0.0)), "hazard_us": false, "hazard_ins": false,
				"on_objective": _mine_on_objective({"pos": pos, "kind": kind}),
			}
			mines.append(rec)
			max_id = maxi(max_id, mid)
	_next_mine_id = maxi(int(state.get("next_mine_id", max_id + 1)), max_id + 1)
	var amp: Variant = state.get("ai_mines_placed", null)
	if amp is Array and (amp as Array).size() >= 2:
		ai_mines_placed = [int(amp[0]), int(amp[1])]
	var raw_engs: Variant = state.get("engineers", [])
	if raw_engs is Array:
		for ee in (raw_engs as Array):
			if not (ee is Dictionary):
				continue
			var ed: Dictionary = ee
			var sid: int = int(ed.get("id", -1))
			if sid >= 0 and sid < soldiers.size() and soldiers[sid].is_engineer:
				var es: CFSoldier = soldiers[sid]
				es.engineer_av_mines_left = int(ed.get("av", es.engineer_av_mines_left))
				es.engineer_ieds_left = int(ed.get("ied", es.engineer_ieds_left))
	# Merge saved stats while keeping any new counters that old saves do not have.
	var raw_stats: Variant = state.get("stats", null)
	if raw_stats is Array:
		for ti in range(mini(2, (raw_stats as Array).size())):
			if raw_stats[ti] is Dictionary:
				for k in (raw_stats[ti] as Dictionary).keys():
					if stats[ti].has(k):
						stats[ti][k] = (raw_stats[ti] as Dictionary)[k]
	return true

func save_game(path: String) -> bool:
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(var_to_str(save_state()))
	f.close()
	return true

## Largest save file the game will read. A real save is well under this.
const SAVE_MAX_BYTES: int = 2 * 1024 * 1024

func load_game(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return false
	if f.get_length() > SAVE_MAX_BYTES:
		f.close()
		return false
	var text: String = f.get_as_text()
	f.close()
	# str_to_var can build objects from text, so refuse the tags that do that
	# before the text is parsed at all.
	if text.contains("Object(") or text.contains("Resource(") or text.contains("ExtResource"):
		return false
	var parsed: Variant = str_to_var(text)
	if not (parsed is Dictionary):
		return false
	if not is_plain_save_data(parsed):
		return false
	return load_state(parsed as Dictionary)

## True when a parsed save holds only plain data: numbers, strings, booleans,
## null, and arrays and string keyed dictionaries of those. A hand edited file
## that names an object or a resource is refused instead of loaded.
static func is_plain_save_data(value: Variant) -> bool:
	if value == null or value is String or value is bool:
		return true
	if value is int or value is float:
		return true
	# The save holds soldier and mine positions, so these value types stay.
	if value is Vector2 or value is Vector2i or value is Color:
		return true
	if value is Array:
		for item in (value as Array):
			if not is_plain_save_data(item):
				return false
		return true
	if value is Dictionary:
		for k in (value as Dictionary).keys():
			if not (k is String or k is int or k is float or k is bool):
				return false
			if not is_plain_save_data((value as Dictionary)[k]):
				return false
		return true
	return false
