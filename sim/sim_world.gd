class_name SimWorld
extends RefCounted

## Step spike measurement. Off by default, so a normal step pays only one bool
## test. tools/cf_step_spike.gd turns it on to find which part of a step goes
## over the frame and on which tick.
static var step_prof_on: bool = false
static var step_prof: Dictionary = {}
static var step_prof_tick: int = -1
static var _sp_t0: int = 0
## Temporary sub-profile of the AI job: name -> [total usec, worst usec].
static var ai_sub: Dictionary = {}
static func ai_sub_add(name: String, usec: int) -> void:
	var r: Array = ai_sub.get(name, [0, 0])
	r[0] = int(r[0]) + usec
	if usec > int(r[1]):
		r[1] = usec
	ai_sub[name] = r

static func sp_mark(name: String) -> void:
	var now: int = Time.get_ticks_usec()
	var d: int = now - _sp_t0
	_sp_t0 = now
	var row: Array = step_prof.get(name, [0, 0, -1])
	row[0] = int(row[0]) + d
	if d > int(row[1]):
		row[1] = d
		row[2] = step_prof_tick
	step_prof[name] = row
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
## Revive needs the medic standing on the man, not in his neighbourhood.
const REVIVE_RANGE: float = 2.5
const REVIVE_TIME: float = 3.0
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
## A battle with no damage from either side for this many ticks is over, but
## only while no man on either side is able to fight.
const NO_DAMAGE_END_TICKS: int = 1200
## AI drops a move target that gives no damage and no cell change for this long.
const AI_STUCK_WAIT_TICKS: int = 300
## How close a known live enemy has to be for a held squad to take the ground
## again. The longest faction desired range is 240 px, so 300 px is inside the
## reach the squad can still fight from without walking away from its ground.
const HELD_RETASK_RADIUS: float = 300.0
## Ticks a grand-battle squad may go without contact before it sweeps the
## ground again instead of standing on it. Ten seconds of battle time.
const SWEEP_NO_CONTACT_TICKS: int = 600

var seed_value: int = 20261216
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var step_dt: float = CF.DT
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
## Last tick any side dealt or took damage. Used by the no-damage end rule.
## -1 means no side has hit anything yet.
var last_damage_tick: int = -1
## First tick since the last fighter was able to fight. -1 means at least one
## man on either side can still fight, so the quiet clock is paused.
var no_fighters_since_tick: int = -1

var building: CFBuilding
var buildings: Array = []
var destruction_test: bool = false
var covers: Array = []
var cover_spots: Array = []
var hills: Array = []
var ridge_barriers: Array = []
var river_nav_inf: Array = []
var river_nav_tank: Array = []
var ford_rects: Array = []
var crossings: Array = []
## Stored last legs per standing point, so a rebuilt spot keeps its leg.
var _spot_leg_cache: Dictionary = {}
var _spots_prepared: bool = false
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
## At the field army size one squad order carries a route search over the whole
## map, 7 ms at its worst. An AI order is queued here and run on the next tick,
## one a tick, while the squad keeps walking the path it already has. The route
## itself is the same route the order would have taken.
var _pending_ai_orders: Array = []
## Men still waiting for a route after a squad order phase hit its search cap.
## Filled and served by CFWorldOrders, one list per world, worst first.
var _pending_man_orders: Array = []
var _building_smoke_timer: float = 0.0
var _fire_fx_timer: float = 0.0
var _los_epoch: int = 1
var _los_cache: Dictionary = {}
## Shipped ceiling is 4,500 entries, and the invalidate path clears at 3,500.
## CF_LOS_CACHE_MAX raises or lowers both by the same 1,000, so a proof run can
## hold 60,000 answers and show the cache gives the same answers either way.
var _los_cache_max: int = 4500
var _los_cache_max_checked: bool = false
var _tank_code_tick: int = -1
var _tank_code_val: int = 0
var _veh_pos_tick: int = -1
var _veh_pos: Array = []
var _los_verify: bool = false
var _los_verify_checked: bool = false
var _los_bad: int = 0
var _move_cache_serial: int = -2
var _move_cache_count: int = -1
var _move_cover_grid: Dictionary = {}
var _cover_near_grid: Dictionary = {}
var _rubble_rects: Array[Rect2] = []
var _fire_epoch: int = 1
## Positions of the burning fires, rebuilt once a tick and whenever a fire is lit.
## The sight pass used to walk every building and every fire list for every line
## of sight in the tick; most buildings hold no fire at all.
var _fire_pts: Array[Vector2] = []
var _fire_pts_tick: int = -1
var _fire_pts_epoch: int = -1
## Per-phase unit caches for the movement and status passes. A man's speed and
## morale read his squad's leader and size, and the status pass reads how many
## spotted enemies are in sight; those answers are per squad, not per man.
var phase_leader_eff: PackedByteArray = PackedByteArray()
var phase_unit_eff: PackedInt32Array = PackedInt32Array()
var phase_enemy_spotted: Array[int] = [0, 0]
var phase_status_tick: int = -1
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
## Roads that give a speed bonus on this map. Empty while the opt-in is off by
## default. The final balance pass turns it on with "road_speed": true after the
## maps are re-pinned.
var road_rects: Array[Rect2] = []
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
## Reinforcement waves (buffy, 3120): the reserve each side holds off the map,
## its starting field strength, the men each side has landed and the timed wave.
var wave_reserve: Dictionary = {}
var wave_initial: Dictionary = {}
var wave_landed: Dictionary = {}
var wave_timed: bool = false
var wave_timed_at: float = 0.0
var wave_timed_done: bool = false
var defender_reinforcements: int = 0
var defender_last_reinforced: int = -1
var defender_reinforce_cd: float = 0.0
var defender_deploy_count: int = 0
var _defender_ai_timer: float = 0.0

func _init(p_seed: int = 20261216, p_with_tank: bool = true, p_us_faction: String = "us_army", p_ins_faction: String = "insurgents", p_destruction_test: bool = false, p_support: bool = false, p_difficulty: int = 1, p_map_id: String = "test", p_mode: String = "firefight", p_player_side: int = 0, p_mission_id: String = "", p_battle_size: int = CF.SIZE_SKIRMISH, p_loadout: Array = [], p_attachments: Array = []) -> void:
	seed_value = p_seed
	rng.seed = p_seed
	battle_size = CF.normalize_battle_size(p_battle_size)
	step_dt = CF.DT * 2.0 if battle_size >= CF.SIZE_ARMY else CF.DT
	destruction_test = p_destruction_test
	support_enabled = p_support
	difficulty = clampi(p_difficulty, 0, 2)
	with_tank = p_with_tank or p_destruction_test
	us_faction = p_us_faction if CFFactions.has_faction(p_us_faction) else "us_army"
	ins_faction = p_ins_faction if CFFactions.has_faction(p_ins_faction) else "insurgents"
	map_id = CFMaps.battle_map_id(p_map_id, battle_size)
	mode = p_mode if p_mode in ["firefight", "attack", "defense"] else "firefight"
	player_side = clampi(p_player_side, 0, 1)
	player_loadout.clear()
	for lv in p_loadout:
		player_loadout.append(String(lv))
	mission_id = p_mission_id if CFMissions.has_mission(p_mission_id) else ""
	# Both sides work from the same point budget, worked out from the map and the
	# battle size, the same number the picker shows.
	squad_budget = CFSquadBudget.battle_budget(map_id, battle_size, mode)
	ai_loadout = _ai_budget_choices()
	# The picks ride along with the force. A slot with no attachments reads off.
	player_attachments = CFSquadAttachments.validate_all(CFLoadouts.slots(player_side, mode, battle_size, faction_for_side(player_side)), player_loadout, p_attachments)
	ai_attachments = CFSquadAttachments.validate_all(CFLoadouts.slots(ai_side(), mode, battle_size, faction_for_side(ai_side())), ai_loadout, [])
	var md: Dictionary = CFMaps.get_map(map_id)
	hills = (md.get("hills", []) as Array).duplicate(true)
	ridge_barriers = (md.get("ridge_barriers", []) as Array).duplicate(true)
	river_nav_inf = (md.get("river_nav_inf", []) as Array).duplicate(true)
	river_nav_tank = (md.get("river_nav_tank", []) as Array).duplicate(true)
	ford_rects = (md.get("ford_rects", []) as Array).duplicate(true)
	crossings = (md.get("crossings", []) as Array).duplicate(true)
	map_name = String(md["name"])
	map_subtitle = String(md["subtitle"])
	world_w = float(md["width"])
	world_h = float(md["height"])
	road_rects.clear()
	if CFMapKit.road_speed_enabled(md):
		for rr in CFMapKit.road_rects(md):
			road_rects.append(rr as Rect2)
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
# Scenario construction (body in sim/cf_world_scenario.gd, class CFWorldScenario)
# ---------------------------------------------------------------------------


func _add_building(b_rect: Rect2, house_id: String, name: String, short: String, plan: String = "standard") -> CFBuilding:
	return CFWorldScenario._add_building(self, b_rect, house_id, name, short, plan)

func ai_side() -> int:
	return CFWorldScenario.ai_side(self)

## The faction id a side fields: the picked conventional faction on team 0,
## insurgents on team 1.
func faction_for_side(side: int) -> String:
	if side == CF.Team.INS:
		return ins_faction
	return us_faction

func _ai_budget_choices() -> Array:
	return CFWorldScenario._ai_budget_choices(self)

func _waves_setup() -> void:
	CFWorldWaves.setup(self)

func _waves_update(dt: float) -> void:
	CFWorldWaves.update(self, dt)

## How many of the player's men wait off the map as a wave reserve.
func wave_player_held() -> int:
	return CFWorldWaves.player_held(self)

## Send the player's wave reserve in now. Returns how many men entered.
func wave_player_send() -> int:
	return CFWorldWaves.player_send(self)

## True when this battle carries a wave reserve on either side.
func wave_active() -> bool:
	return not wave_reserve.is_empty()

func _setup() -> void:
	CFWorldScenario._setup(self)

func _setup_test_map() -> void:
	CFWorldScenario._setup_test_map(self)

func _setup_large_map() -> void:
	CFWorldScenario._setup_large_map(self)

func _make_units() -> void:
	CFWorldScenario._make_units(self)

func _spawn_block_point(anchor: Vector2, j: int) -> Vector2:
	return CFWorldScenario._spawn_block_point(self, anchor, j)

func _grand_anchor(md: Dictionary, team: int, si: int) -> Vector2:
	return CFWorldScenario._grand_anchor(self, md, team, si)

func _setup_supply_points_from_map(md: Dictionary) -> void:
	CFWorldScenario._setup_supply_points_from_map(self, md)

func _spawn_main_tank_at(pos: Vector2) -> void:
	CFWorldScenario._spawn_main_tank_at(self, pos)

func _setup_duel_forces(md: Dictionary) -> void:
	CFWorldScenario._setup_duel_forces(self, md)

func _roster_role_template(base: Array, flag: String) -> Dictionary:
	return CFWorldScenario._roster_role_template(self, base, flag)

func _squad_roster(faction_id: String, squad_index: int, count: int, combined_extra: bool = false) -> Array:
	return CFWorldScenario._squad_roster(self, faction_id, squad_index, count, combined_extra)

func _setup_grand_forces(md: Dictionary) -> void:
	CFWorldScenario._setup_grand_forces(self, md)

func _setup_army_forces(md: Dictionary) -> void:
	CFWorldScenario._setup_army_forces(self, md)

func _setup_objectives() -> void:
	CFWorldScenario._setup_objectives(self)

func team_squad_ids(team: int) -> Array[int]:
	return CFWorldScenario.team_squad_ids(self, team)

func player_squad_ids() -> Array[int]:
	return CFWorldScenario.player_squad_ids(self)

func player_unit_id() -> int:
	return CFWorldScenario.player_unit_id(self)

func enemy_unit_id() -> int:
	return CFWorldScenario.enemy_unit_id(self)

func ai_team() -> int:
	return CFWorldScenario.ai_team(self)

func player_result() -> String:
	return CFWorldScenario.player_result(self)

func ai_result() -> String:
	return CFWorldScenario.ai_result(self)

func player_won() -> bool:
	return CFWorldScenario.player_won(self)

func ai_controls_team(team: int) -> bool:
	return CFWorldScenario.ai_controls_team(self, team)

func clamp_world(p: Vector2, margin: float = 20.0) -> Vector2:
	return CFWorldScenario.clamp_world(self, p, margin)

func spawn_vehicle(kind: String, team: int, unit_id: int, pos: Vector2, facing: float = 0.0, vehicle_name: String = "") -> CFVehicle:
	return CFWorldScenario.spawn_vehicle(self, kind, team, unit_id, pos, facing, vehicle_name)

func vehicle_by_id(vid: int) -> CFVehicle:
	return CFWorldScenario.vehicle_by_id(self, vid)

func warhorse_vehicle_ids() -> Array:
	return CFWorldScenario.warhorse_vehicle_ids(self)

func spawn_map_vehicles(per_side: int = 0) -> void:
	CFWorldScenario.spawn_map_vehicles(self, per_side)

func _new_unit(id: int) -> Dictionary:
	return CFWorldScenario._new_unit(self, id)

func _grand_squad_unit(id: int, team: int, title: String, short: String, fac: Dictionary) -> Dictionary:
	return CFWorldScenario._grand_squad_unit(self, id, team, title, short, fac)

func _unit_dict(id: int, team: int, kind: String, name: String, short: String, subtitle: String) -> Dictionary:
	return CFWorldScenario._unit_dict(self, id, team, kind, name, short, subtitle)

func _spawn_soldier(team: int, unit_id: int, entry: Dictionary, pos: Vector2, facing: float) -> CFSoldier:
	return CFWorldScenario._spawn_soldier(self, team, unit_id, entry, pos, facing)

func _snap_unit_to_order(unit_id: int) -> void:
	CFWorldScenario._snap_unit_to_order(self, unit_id)


# ---------------------------------------------------------------------------
# Cover spots (body in sim/cf_world_spots.gd, class CFWorldSpots)
# ---------------------------------------------------------------------------

var _spot_grid: Dictionary = {}
## Bumped whenever the cover spot layout or a cover's state changes, so a
## cached per-man cover result can tell that its answer is still good.
var _cover_rev: int = 0
var _sv_covers: Dictionary = {}
var _sv_blds: Dictionary = {}

func _generate_cover_spots() -> void:
	CFWorldSpots.generate(self)

func _spot_cell(pos: Vector2) -> Vector2i:
	return CFWorldSpots.spot_cell(self, pos)

func _snap_pocket_spots() -> Array:
	return CFWorldSpots.snap_pocket_spots(self)

func _rebuild_spot_grid() -> void:
	CFWorldSpots.rebuild_spot_grid(self)

func _near_outer_door(b: CFBuilding, pos: Vector2) -> bool:
	return CFWorldSpots.near_outer_door(self, b, pos)

func _generate_interior_spots(b: CFBuilding, bi: int) -> void:
	CFWorldSpots.generate_interior_spots(self, b, bi)

func _interior_spot_clear(b: CFBuilding, pos: Vector2, floor: int, ignore_rect: Rect2) -> bool:
	return CFWorldSpots.interior_spot_clear(self, b, pos, floor, ignore_rect)

func _append_interior_spot(cover_id: int, pos: Vector2, out_dir: Vector2, bi: int, room: int, floor: int, kind: String, window_id: int) -> void:
	CFWorldSpots.append_interior_spot(self, cover_id, pos, out_dir, bi, room, floor, kind, window_id)

func _add_spots_for_rect(cover_id: int, r: Rect2, offset: float, spacing: float, ignore_building: bool) -> void:
	CFWorldSpots.add_spots_for_rect(self, cover_id, r, offset, spacing, ignore_building)

func _try_add_spot(cover_id: int, pos: Vector2, out_dir: Vector2, ignore_building: bool = false) -> void:
	CFWorldSpots.try_add_spot(self, cover_id, pos, out_dir, ignore_building)

func _build_spot_valid_grid() -> void:
	CFWorldSpots.build_spot_valid_grid(self)

func _spot_valid(pos: Vector2, ignore_cover_id: int, ignore_building: bool = false) -> bool:
	return CFWorldSpots.spot_valid(self, pos, ignore_cover_id, ignore_building)


	return true

func _rebuild_nav(region: Rect2 = Rect2(), update_tank: bool = true) -> void:
	var huge_map: bool = map_id == CFMaps.GRAND_ID
	if huge_map and region.has_area() and nav_inf != null and nav_tank != null and nav_inf.cols >= 600 and nav_inf.blocked.size() == nav_inf.cols * nav_inf.rows:
		nav_inf.update_region(self, region, false)
		if update_tank:
			nav_tank.update_region(self, region, true)
		CFWorldOrders.repath_after_nav_change(self, region)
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
	if not _spots_prepared:
		_spots_prepared = true
		CFWorldOrders.prepare_spot_legs(self)
	CFWorldOrders.repath_after_nav_change(self, region)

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
	# Heavy fire tells the player two different things. A squad he has sent
	# forward is PRESSING, and one the fire has stopped is PINNED. The flag
	# holds between the two lines, so the word cannot flicker.
	var pressing_n: int = 0
	for mid in unit["member_ids"]:
		var sp: CFSoldier = soldiers[mid]
		if sp.is_effective() and sp.is_pressing_on():
			pressing_n += 1
	if pressing_n > 0 and unit_suppress_avg(unit_id) >= CFWorldOrders.PIN_RELEASE:
		return "PRESSING"
	if bool(unit.get("pinned", false)):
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

## Build the per-unit answers for one phase: effective leaders, effective head
## counts and (for the status pass) spotted effective enemies per team.
func _cache_phase_units(with_status: bool) -> void:
	var n: int = units.size()
	if phase_leader_eff.size() != n:
		phase_leader_eff.resize(n)
		phase_unit_eff.resize(n)
	var c_us: int = 0
	var c_ins: int = 0
	for uid in range(n):
		var u: Dictionary = units[uid]
		var kind: String = String(u["kind"])
		var le: bool = false
		var ec: int = 0
		if kind == "tank":
			if with_status:
				var vid: int = int(u.get("vehicle_id", -1))
				if vid >= 0 and vid < vehicles.size() and vehicles[vid].alive:
					ec = 1
		elif kind == "infantry":
			if with_status:
				for mid in u["member_ids"]:
					var ms: CFSoldier = soldiers[mid]
					var eff_m: bool = ms.is_effective()
					if eff_m:
						ec += 1
					if ms.is_leader:
						le = eff_m
			else:
				for mid in u["member_ids"]:
					var ms_l: CFSoldier = soldiers[mid]
					if ms_l.is_leader:
						le = ms_l.is_effective()
						break
		elif with_status:
			for mid in u["member_ids"]:
				var ms2: CFSoldier = soldiers[mid]
				if ms2.is_effective():
					ec += 1
		phase_leader_eff[uid] = 1 if le else 0
		phase_unit_eff[uid] = ec
	if with_status:
		phase_status_tick = tick
		for s in soldiers:
			if not s.is_effective():
				continue
			if s.team == CF.Team.INS:
				if s.spot_us > 0.001:
					c_us += 1
			elif s.spot_ins > 0.001:
				c_ins += 1
		phase_enemy_spotted[0] = c_us
		phase_enemy_spotted[1] = c_ins

func unit_phase_leader(unit_id: int) -> bool:
	if unit_id < 0 or unit_id >= phase_leader_eff.size():
		return unit_leader_effective(unit_id)
	return phase_leader_eff[unit_id] != 0

func step() -> void:
	# A field army steps at 30 Hz, so one step covers step_dt of battle time.
	var dt: float = step_dt
	if result != "":
		return
	tick += 1
	time += dt
	if step_prof_on:
		step_prof_tick = tick
		_sp_t0 = Time.get_ticks_usec()
	# 1. Spotting (line of sight and concealment) at 15 Hz (10 Hz for 64-unit battles).
	if tick % (12 if battle_size >= CF.SIZE_ARMY else (6 if battle_size >= CF.SIZE_GRAND else SPOT_CHECK_EVERY)) == 0:
		_refresh_spotting()
	if step_prof_on:
		sp_mark("spotting")
	_update_spot_timers(dt)
	_refresh_unit_spot_state(dt)
	if step_prof_on:
		sp_mark("spot_timers")
	# 2. AI decisions at 4 Hz and surrender checks at 4 Hz.
	if ai_enabled:
		_ai_timer += dt
		if _ai_timer >= float(AI_EVERY) * dt:
			_ai_timer = 0.0
			_queue_ai()
		_run_pending_ai_order()
		_run_ai_job()
	# Men left without a route by an order burst ask again on the next ticks,
	# with or without the AI, so a player order is served the same way.
	CFWorldOrders.serve_pending_man_orders(self)
	if step_prof_on:
		sp_mark("ai")
	if tick % (STATUS_EVERY * 2 if battle_size >= CF.SIZE_ARMY else STATUS_EVERY) == 0:
		_assign_medics()
		if step_prof_on:
			sp_mark("assign_medics")
		_check_surrenders()
		if step_prof_on:
			sp_mark("check_surrenders")
		_update_body_alarms()
		if step_prof_on:
			sp_mark("body_alarms")
		if result != "":
			return
	if step_prof_on:
		sp_mark("status_4hz")
	# 3. Unit order timers, and the pinned state heavy fire puts a squad in.
	_update_unit_timers(dt)
	_update_pinned_units()
	# 4. Movement, stance and cover. Grand battles move half the men each tick
	# with double dt, so 64-unit movement costs half as much per tick.
	var _mov_dt: float = dt * 2.0 if battle_size >= CF.SIZE_GRAND else dt
	# A field army runs every per-man pass on half the men a tick with double dt,
	# the same trade the grand battle already makes for movement. No other size
	# changes, so every pinned battle still steps exactly as it did.
	var army: bool = battle_size >= CF.SIZE_ARMY
	var _army_dt: float = dt * 2.0 if army else dt
	_cache_phase_units(false)
	for s in soldiers:
		if s.alive:
			if battle_size >= CF.SIZE_GRAND and ((s.id + tick) & 1) != 0:
				continue
			_update_soldier_movement(s, _mov_dt)
	if step_prof_on:
		sp_mark("move_men")
	for v in vehicles:
		_update_vehicle_movement(v, dt)
	_update_civilians(dt)
	_update_bombers(dt)
	_update_buildings(dt)
	if step_prof_on:
		sp_mark("movement")
	var cover_every: int = 3 if battle_size >= CF.SIZE_ARMY else 2
	if battle_size >= CF.SIZE_GRAND and tick % cover_every != 0:
		_cover_skip_dt += dt
	else:
		_refresh_all_cover_and_stance(dt + _cover_skip_dt)
		_cover_skip_dt = 0.0
	if battle_size < CF.SIZE_GRAND:
		_refresh_building_occupancy()
	if step_prof_on:
		sp_mark("cover_stance")
	# 4b. Phase 3C mines, IEDs and engineer clearing.
	_update_mines(dt)
	# 5. Medical aid, bleeding, morale, supply points.
	_cache_phase_units(true)
	for s in soldiers:
		if s.alive:
			if army and ((s.id + tick) & 1) != 0:
				continue
			_update_soldier_status(s, _army_dt)
	_update_supply_points(dt)
	if step_prof_on:
		sp_mark("soldier_status")
	# 6. Weapons.
	for s in soldiers:
		if s.alive:
			if army and ((s.id + tick) & 1) != 0:
				continue
			_update_soldier_combat(s, _army_dt)
	for v in vehicles:
		_update_vehicle_combat(v, dt)
	if step_prof_on:
		sp_mark("combat")
	# 7. Real projectiles.
	_update_projectiles(dt)
	# 7b. Phase 3B support: mortars, artillery, air, drones, smoke clouds.
	_update_support_systems(dt)
	if ai_enabled and support_enabled:
		_support_ai_timer += dt
		if _support_ai_timer >= 0.25:
			_update_support_ai(_support_ai_timer)
			_support_ai_timer = 0.0
	if ai_enabled:
		_engineer_ai_timer += dt
		if _engineer_ai_timer >= 0.25:
			_update_engineer_ai(_engineer_ai_timer)
			_engineer_ai_timer = 0.0
		if mode == "defense":
			_defender_ai_timer += dt
			if _defender_ai_timer >= 0.5:
				_update_defender_ai(_defender_ai_timer)
				_defender_ai_timer = 0.0
	if wave_timed or not wave_reserve.is_empty():
		_waves_update(dt)
	if step_prof_on:
		sp_mark("projectiles_support")
	# 8. Objectives, defend timer and cosmetic effects.
	_update_objectives(dt)
	if mode == "attack" and result == "":
		defend_remaining = maxf(0.0, defend_remaining - dt)
	if step_prof_on:
		sp_mark("objectives")
	_update_effects(dt)
	if step_prof_on:
		sp_mark("effects")
	if map_id != CFMaps.GRAND_ID or tick % 6 == 0 or tick <= 2:
		if not army or tick % 2 == 0:
			_refresh_building_occupancy()
	if step_prof_on:
		sp_mark("occupancy")
	# 9. Victory check.
	_check_end()
	if step_prof_on:
		sp_mark("check_end")
	if step_prof_on:
		sp_mark("objectives_end")

# ---------------------------------------------------------------------------
# Spotting and line of sight
# ---------------------------------------------------------------------------

# ---------------------------------------------------------------------------
# Spotting and line of sight (body in sim/cf_world_sight.gd, class CFWorldSight)
# ---------------------------------------------------------------------------

const BLOCK_CELL: float = 128.0
var _block_cells: Dictionary = {}
var _block_rects: Array[Rect2] = []
var _block_blds: Array = []
var _block_parts: Array = []
## The same rects, already grown by the 0.3 the sight test adds to a wall, so a
## line of sight does not allocate a new Rect2 for every candidate it tests.
var _block_grown: Array[Rect2] = []
var _block_sig: int = -1
## Counts block index rebuilds. A rebuild can change a sight answer on its own,
## so a cached answer is only reused for the rebuild it was computed under.
var _block_epoch: int = 0
var _block_covers_serial: int = -1
var _block_seen: PackedInt32Array = PackedInt32Array()
var _block_stamp: int = 0
## One byte a block rect: bit 0 breached, bit 1 crushed, bit 2 tall. Grand keeps
## one static block index and filters every query, so these flags stand in for
## the per query Dictionary.get on the part or the cover. Refreshed when
## CFBuilding.sight_rev or cover_serial moves, or when a wreck cover grows the
## index.
var _block_flags: PackedByteArray = PackedByteArray()
var _block_flags_sight_rev: int = -1
var _block_flags_cover_serial: int = -1
## The block indices the current line of sight crosses, held between calls so a
## crowded tick does not build one array per query. _cand_n is how many entries
## of _cand_buf are live.
var _cand_buf: Array[int] = []
var _cand_n: int = 0

# Can-spot reuse. The concealment multiplier and the special forces hide test
# read only the man being looked at, so one copy a tick serves every observer.
# Off by default. CF_CAN_SPOT_REUSE=1 turns it on for one run; a caller may also
# set can_spot_reuse on the world after it is built, which is how the trace tool
# compares off against on.
var can_spot_reuse: bool = false
var can_spot_reuse_checked: bool = false
var _spot_conceal: PackedFloat32Array = PackedFloat32Array()
var _spot_sf_hidden: PackedByteArray = PackedByteArray()
var _spot_inputs_tick: int = -1

func _invalidate_los() -> void:
	return CFWorldSight._invalidate_los(self)

func _current_tank_code() -> int:
	return CFWorldSight._current_tank_code(self)

func has_los(a: Vector2, b: Vector2, floor_a: int = 0, floor_b: int = 0) -> bool:
	return CFWorldSight.has_los(self, a, b, floor_a, floor_b)

func _ensure_block_index() -> void:
	return CFWorldSight._ensure_block_index(self)

func _add_block_rect(r: Rect2, bld: Variant, part: Dictionary) -> void:
	return CFWorldSight._add_block_rect(self, r, bld, part)

func _collect_block_cell(cell: Vector2i, out: Array[int]) -> void:
	return CFWorldSight._collect_block_cell(self, cell, out)

func _block_candidates(a: Vector2, b: Vector2) -> Array[int]:
	return CFWorldSight._block_candidates(self, a, b)

func _has_los_uncached(a: Vector2, b: Vector2, floor_a: int = 0, floor_b: int = 0) -> bool:
	return CFWorldSight._has_los_uncached(self, a, b, floor_a, floor_b)

func _refresh_spotting() -> void:
	return CFWorldSight._refresh_spotting(self)

func _refresh_spotting_grand() -> void:
	return CFWorldSight._refresh_spotting_grand(self)

func _note_contact(observer_team: int, enemy_unit_id: int) -> void:
	return CFWorldSight._note_contact(self, observer_team, enemy_unit_id)

func _can_soldier_spot_target(o: CFSoldier, t: CFSoldier, base: float, fwd: Vector2) -> bool:
	return CFWorldSight._can_soldier_spot_target(self, o, t, base, fwd)

func _can_soldier_spot_tank(o: CFSoldier, v: CFVehicle, base: float, fwd: Vector2) -> bool:
	return CFWorldSight._can_soldier_spot_tank(self, o, v, base, fwd)

func _tank_can_spot_soldier(v: CFVehicle, t: CFSoldier) -> bool:
	return CFWorldSight._tank_can_spot_soldier(self, v, t)

func _update_spot_timers(dt: float) -> void:
	return CFWorldSight._update_spot_timers(self, dt)

func _refresh_unit_spot_state(dt: float) -> void:
	return CFWorldSight._refresh_unit_spot_state(self, dt)


# ---------------------------------------------------------------------------
# Orders
# ---------------------------------------------------------------------------

# ---------------------------------------------------------------------------
# Orders (body in sim/cf_world_orders.gd, class CFWorldOrders)
# ---------------------------------------------------------------------------


func set_unit_hold_fire(unit_id: int, hold: bool) -> void:
	return CFWorldOrders.set_unit_hold_fire(self, unit_id, hold)

func set_unit_prone(unit_id: int, prone: bool) -> void:
	return CFWorldOrders.set_unit_prone(self, unit_id, prone)

func release_cover_for_unit(unit_id: int) -> void:
	return CFWorldOrders.release_cover_for_unit(self, unit_id)

func issue_move_order(unit_id: int, target_pos: Vector2, facing: float, frontage: float, from_player: bool = false) -> void:
	return CFWorldOrders.issue_move_order(self, unit_id, target_pos, facing, frontage, from_player)

func _clear_area_fire(unit_id: int) -> void:
	return CFWorldOrders._clear_area_fire(self, unit_id)

func issue_hold_order(unit_id: int) -> bool:
	if battle_size >= CF.SIZE_ARMY and unit_id >= 0 and unit_id < units.size():
		_pending_ai_order(unit_id, "hold", Vector2.ZERO, 0.0, float(units[unit_id]["order_frontage"]))
		return true
	return CFWorldOrders.issue_hold_order(self, unit_id)

func order_suppress(unit_id: int, target_pos: Vector2) -> bool:
	return CFWorldOrders.order_suppress(self, unit_id, target_pos)

func order_rally(unit_id: int) -> bool:
	return CFWorldOrders.order_rally(self, unit_id)

func supply_point_for_team(team: int) -> Dictionary:
	return CFWorldOrders.supply_point_for_team(self, team)

func order_resupply(unit_id: int) -> bool:
	return CFWorldOrders.order_resupply(self, unit_id)

func _update_unit_timers(dt: float) -> void:
	return CFWorldOrders._update_unit_timers(self, dt)

func _update_pinned_units() -> void:
	return CFWorldOrders.update_pinned_units(self)

func issue_fire_order(unit_id: int, target_pos: Vector2) -> bool:
	return CFWorldOrders.issue_fire_order(self, unit_id, target_pos)

func _nearest_spotted_enemy_pos(team: int, origin: Vector2) -> Vector2:
	return CFWorldOrders._nearest_spotted_enemy_pos(self, team, origin)


# ---------------------------------------------------------------------------
# Movement, stance and cover
# ---------------------------------------------------------------------------

# ---------------------------------------------------------------------------
# Special squads: suicide bomber movement and blast
# ---------------------------------------------------------------------------

# ---------------------------------------------------------------------------
# Special squads (body in sim/cf_world_special.gd, class CFWorldSpecial)
# ---------------------------------------------------------------------------

func _update_bombers(dt: float) -> void:
	return CFWorldSpecial._update_bombers(self, dt)

func _bomber_target(s: CFSoldier) -> Vector2:
	return CFWorldSpecial._bomber_target(self, s)

func _ai_bomber_target(s: CFSoldier) -> Vector2:
	return CFWorldSpecial._ai_bomber_target(self, s)

func _bomber_cell_reachable(from: Vector2, cell: Vector2) -> bool:
	return CFWorldSpecial._bomber_cell_reachable(self, from, cell)

func _bomber_candidates(s: CFSoldier) -> Array:
	return CFWorldSpecial._bomber_candidates(self, s)

func _nearest_bomber_target(s: CFSoldier) -> Vector2:
	return CFWorldSpecial._nearest_bomber_target(self, s)

func _bomber_in_contact(s: CFSoldier) -> bool:
	return CFWorldSpecial._bomber_in_contact(self, s)

func unit_bomber_ready(unit_id: int) -> bool:
	return CFWorldSpecial.unit_bomber_ready(self, unit_id)

func unit_bomber_waiting(unit_id: int) -> bool:
	return CFWorldSpecial.unit_bomber_waiting(self, unit_id)

func order_bomber_target(unit_id: int, target_pos: Vector2) -> Dictionary:
	return CFWorldSpecial.order_bomber_target(self, unit_id, target_pos)

func _detonate_bomber(s: CFSoldier) -> void:
	return CFWorldSpecial._detonate_bomber(self, s)

func _update_soldier_movement(s: CFSoldier, dt: float) -> void:
	if not s.is_effective():
		s.medic_moving = false
		return
	if s.trapped_timer > 0.0 or s.stun_timer > 0.0:
		s.medic_moving = false
		return
	# A medic peels off to reach a wounded man, then treats him where he lies.
	if s.is_medic:
		# He is walking a man down to cover: the pair moves together until the
		# spot is reached or the way is blocked, then the medic works there.
		if s.dragging_id != -1:
			_drag_update(s, dt)
			return
		if s.aiding_target_id != -1:
			s.medic_moving = false
			return
		if s.medic_patient_id != -1:
			var patient: CFSoldier = soldiers[s.medic_patient_id]
			if patient.alive and patient.downed:
				var dist_p: float = s.pos.distance_to(patient.pos)
				# A man down in the open goes to cover first when cover is close.
				if dist_p <= AID_RANGE and s.drag_tried_id != patient.id and not CFWorldDrag._man_has_cover(self, patient):
					if _drag_start(s, patient):
						return
					s.drag_tried_id = patient.id
				if dist_p <= REVIVE_RANGE or _reach_over_low_wall(s, patient):
					s.medic_moving = false
					s.moving = false
					s.burst_left = 0
					s.aim_target_id = -1
					s.area_fire_active = false
					s.aiding_target_id = patient.id
					s.treat_timer = REVIVE_TIME
					s.treat_total = REVIVE_TIME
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
				# A man in sight inside aid range is walked to straight away. A route
				# can end on a detour point that shuttles a medic back and forth, and
				# he has to stand on this man now.
				if dist_p <= AID_RANGE and has_los(s.pos, patient.pos, 0, 0):
					var dir_d: Vector2 = (patient.pos - s.pos) / maxf(dist_p, 0.001)
					var nd: Vector2 = _resolve_soldier_position(s.pos + dir_d * 76.0 * dt, s)
					if nd.distance_to(s.pos) >= 0.15:
						s.pos = nd
						s.medic_moving = true
						s.walk_phase += dt * 8.5
						s.medic_repath_timer = 0.0
						s.stuck_time = 0.0
						return
				s.medic_repath_timer -= dt
				if s.medic_path.is_empty() or s.medic_path_index >= s.medic_path.size() or s.medic_repath_timer <= 0.0 or s.medic_path_target.distance_to(patient.pos) > 12.0:
					s.medic_path = nav_inf.find_path(s.pos, patient.pos)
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
					# The last waypoint is read at 6 m, so a route can end short of a
					# man a medic must now stand on. Close that gap on foot.
					var gap_p: float = s.pos.distance_to(patient.pos)
					if gap_p <= AID_RANGE and gap_p > REVIVE_RANGE:
						var dir_gap: Vector2 = (patient.pos - s.pos) / maxf(gap_p, 0.001)
						var npos: Vector2 = _resolve_soldier_position(s.pos + dir_gap * 76.0 * dt, s)
						if npos.distance_to(s.pos) >= 0.15:
							s.pos = npos
							s.medic_moving = true
							s.walk_phase += dt * 8.5
							s.medic_repath_timer = 0.9
							s.stuck_time = 0.0
							s.medic_stuck_total = maxf(0.0, s.medic_stuck_total - dt * 0.6)
							return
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
	if s.suppress > 50.0 and not s.is_pressing_on():
		spd *= 0.86
	if s.patched:
		spd *= 0.82
	if s.morale < 24.0 and not unit_phase_leader(s.unit_id):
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

func _on_road(pos: Vector2) -> bool:
	for rr in road_rects:
		if rr.has_point(pos):
			return true
	return false

func _soldier_terrain_slow(pos: Vector2) -> float:
	var f: float = 1.0
	var road_mult: float = CFMapKit.ROAD_INFANTRY_MULT if (not road_rects.is_empty() and _on_road(pos)) else 1.0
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
		if _move_cache_count != covers.size() or _move_cover_grid.is_empty():
			_ensure_move_cache()
		var rbkt: Variant = _cover_near_grid.get(Vector2i(int(floor(pos.x / CFWorldSpots.SPOT_GRID_CELL)), int(floor(pos.y / CFWorldSpots.SPOT_GRID_CELL))))
		if rbkt is Array:
			for c in (rbkt as Array):
				if bool(c["crushed"]) or String(c["kind"]) != "rubble":
					continue
				if (c["rect"] as Rect2).grow(2.0).has_point(pos):
					f = minf(f, 0.72)
		return f * road_mult
	for c in covers:
		if String(c["kind"]) == "rubble" and not bool(c["crushed"]):
			if (c["rect"] as Rect2).grow(2.0).has_point(pos):
				f = minf(f, 0.72)
	return f * road_mult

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
		s2.path_index = 0
		s2.has_move_target = true
		s2.moving = s2.path.size() > 0 and s2.pos.distance_to(s2.move_target) > 4.0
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
		var has_flee_path: bool = s.path.size() > 0
		s.path_index = 0
		s.has_move_target = has_flee_path
		s.moving = has_flee_path
		s.fleeing_fire = has_flee_path
		s.stuck_time = 0.0
		if has_flee_path:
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
# Wounds, medics, morale and resupply (body in sim/cf_world_wounds.gd, class CFWorldWounds)
# ---------------------------------------------------------------------------


func _medic_reset_motion(s: CFSoldier) -> void:
	CFWorldWounds._medic_reset_motion(self, s)

func _medic_clear_task(s: CFSoldier) -> void:
	CFWorldWounds._medic_clear_task(self, s)

# Drag and revive (body in sim/cf_world_drag.gd, class CFWorldDrag)

func _drag_start(s: CFSoldier, patient: CFSoldier) -> bool:
	return CFWorldDrag._drag_start(self, s, patient)

func _drag_stop(s: CFSoldier) -> void:
	CFWorldDrag._drag_stop(self, s)

func _drag_update(s: CFSoldier, dt: float) -> void:
	CFWorldDrag._drag_update(self, s, dt)

func _reach_over_low_wall(s: CFSoldier, patient: CFSoldier) -> bool:
	return CFWorldDrag._reach_over_low_wall(self, s, patient)

func _medic_blacklist(s: CFSoldier, patient: CFSoldier) -> void:
	CFWorldWounds._medic_blacklist(self, s, patient)

func _medic_start_sidestep(s: CFSoldier, dir: Vector2, patient: CFSoldier) -> void:
	CFWorldWounds._medic_start_sidestep(self, s, dir, patient)

func _medic_route_danger(team: int, path: PackedVector2Array, target_pos: Vector2) -> float:
	return CFWorldWounds._medic_route_danger(self, team, path, target_pos)

func _medic_eval_casualty(s: CFSoldier, o: CFSoldier) -> Dictionary:
	return CFWorldWounds._medic_eval_casualty(self, s, o)

func _assign_medics() -> void:
	CFWorldWounds._assign_medics(self)

func _update_soldier_status(s: CFSoldier, dt: float) -> void:
	CFWorldWounds._update_soldier_status(self, s, dt)

func _finish_aid(medic: CFSoldier, p: CFSoldier) -> void:
	CFWorldWounds._finish_aid(self, medic, p)

func _update_supply_points(_dt: float) -> void:
	CFWorldWounds._update_supply_points(self, _dt)

func _update_body_alarms() -> void:
	CFWorldWounds._update_body_alarms(self)

func _raise_body_alarm(unit_id: int, body: CFSoldier) -> void:
	CFWorldWounds._raise_body_alarm(self, unit_id, body)

func _check_surrenders() -> void:
	CFWorldWounds._check_surrenders(self)

func _surrender_unit(unit_id: int) -> void:
	CFWorldWounds._surrender_unit(self, unit_id)

func _release_soldier_cover(s: CFSoldier) -> void:
	CFWorldWounds._release_soldier_cover(self, s)

func _ensure_move_cache() -> void:
	CFWorldWounds._ensure_move_cache(self)

func _resolve_soldier_position(pos: Vector2, s: CFSoldier) -> Vector2:
	return CFWorldWounds._resolve_soldier_position(self, pos, s)

var repath_count: int = 0

func _refresh_all_cover_and_stance(dt: float) -> void:
	CFWorldWounds._refresh_all_cover_and_stance(self, dt)

func _spot_floor_ok(s: CFSoldier, sp: Dictionary) -> bool:
	return CFWorldWounds._spot_floor_ok(self, s, sp)

func _spot_usable(sp: Dictionary) -> bool:
	return CFWorldWounds._spot_usable(self, sp)

func _refresh_soldier_cover(s: CFSoldier) -> void:
	CFWorldWounds._refresh_soldier_cover(self, s)

func _nearest_spot_for_soldier(s: CFSoldier) -> Dictionary:
	return CFWorldWounds._nearest_spot_for_soldier(self, s)

func _nearest_spot_for_covered_soldier(s: CFSoldier) -> Dictionary:
	return CFWorldWounds._nearest_spot_for_covered_soldier(self, s)

func window_cover_factor(w: Dictionary) -> float:
	return CFWorldWounds.window_cover_factor(self, w)

func _has_cover_between(target_pos: Vector2, threat_pos: Vector2) -> bool:
	return CFWorldWounds._has_cover_between(self, target_pos, threat_pos)

func get_exposure(s: CFSoldier, threat_pos: Vector2) -> float:
	return CFWorldWounds.get_exposure(self, s, threat_pos)

func apply_suppression(s: CFSoldier, amount: float) -> void:
	CFWorldWounds.apply_suppression(self, s, amount)

func _update_vehicle_movement(v: CFVehicle, dt: float) -> void:
	CFWorldWounds._update_vehicle_movement(self, v, dt)

func _vehicle_move_feedback(v: CFVehicle, dt: float, dir: Vector2, reversing: bool) -> void:
	CFWorldWounds._vehicle_move_feedback(self, v, dt, dir, reversing)

func _update_vehicle_engine(v: CFVehicle, dt: float, moving: bool) -> void:
	CFWorldWounds._update_vehicle_engine(self, v, dt, moving)

func _resolve_tank_position(pos: Vector2, v: CFVehicle) -> Vector2:
	return CFWorldWounds._resolve_tank_position(self, pos, v)

func _tank_terrain_slow(v: CFVehicle) -> float:
	return CFWorldWounds._tank_terrain_slow(self, v)

func _tank_ram_building(v: CFVehicle, dt: float) -> void:
	CFWorldWounds._tank_ram_building(self, v, dt)

func _try_crush_cover(v: CFVehicle, probe: Vector2, c: Dictionary) -> bool:
	return CFWorldWounds._try_crush_cover(self, v, probe, c)

func _crush_covers_under_tank(v: CFVehicle) -> void:
	CFWorldWounds._crush_covers_under_tank(self, v)


# ---------------------------------------------------------------------------
# Soldier combat (body in sim/cf_world_soldier_combat.gd, class CFWorldSoldierCombat)
# ---------------------------------------------------------------------------


func _start_reload(s: CFSoldier, w: Dictionary) -> void:
	CFWorldSoldierCombat._start_reload(self, s, w)

func _try_close_throw(s: CFSoldier, unit: Dictionary, dt: float) -> void:
	CFWorldSoldierCombat._try_close_throw(self, s, unit, dt)

func _update_soldier_combat(s: CFSoldier, dt: float) -> void:
	CFWorldSoldierCombat._update_soldier_combat(self, s, dt)

func _pick_soldier_target(s: CFSoldier, w: Dictionary) -> int:
	return CFWorldSoldierCombat._pick_soldier_target(self, s, w)

func _soldier_target_still_valid(s: CFSoldier) -> bool:
	return CFWorldSoldierCombat._soldier_target_still_valid(self, s)

func _soldier_target_pos(s: CFSoldier) -> Vector2:
	return CFWorldSoldierCombat._soldier_target_pos(self, s)

func _soldier_fire_one_shot(s: CFSoldier, w: Dictionary) -> void:
	CFWorldSoldierCombat._soldier_fire_one_shot(self, s, w)

func note_damage(unit_id: int = -1) -> void:
	last_damage_tick = tick
	if unit_id >= 0 and unit_id < units.size():
		units[unit_id]["ai_damage_tick"] = tick

func apply_damage_to_soldier(s: CFSoldier, amount: float, attacker_soldier_id: int, attacker_team: int, attacker_unit_id: int, cause: String, attacker_vehicle_id: int = -1) -> bool:
	return CFWorldSoldierCombat.apply_damage_to_soldier(self, s, amount, attacker_soldier_id, attacker_team, attacker_unit_id, cause, attacker_vehicle_id)

func _down_soldier(s: CFSoldier, _attacker_soldier_id: int, _attacker_team: int, _attacker_vehicle_id: int, cause: String) -> void:
	CFWorldSoldierCombat._down_soldier(self, s, _attacker_soldier_id, _attacker_team, _attacker_vehicle_id, cause)

func _kill_soldier(s: CFSoldier, attacker_soldier_id: int, attacker_team: int, attacker_vehicle_id: int, cause: String) -> void:
	CFWorldSoldierCombat._kill_soldier(self, s, attacker_soldier_id, attacker_team, attacker_vehicle_id, cause)


# ---------------------------------------------------------------------------
# Tank combat (body in sim/cf_world_tank_combat.gd, class CFWorldTankCombat)
# ---------------------------------------------------------------------------


func _vehicle_hold_fire(v: CFVehicle) -> bool:
	return CFWorldTankCombat._vehicle_hold_fire(self, v)

func vehicle_shot_spread_deg(v: CFVehicle) -> float:
	return CFWorldTankCombat.vehicle_shot_spread_deg(self, v)

func _update_vehicle_combat(v: CFVehicle, dt: float) -> void:
	CFWorldTankCombat._update_vehicle_combat(self, v, dt)

func _update_tank_combat(v: CFVehicle, dt: float) -> void:
	CFWorldTankCombat._update_tank_combat(self, v, dt)

func _pick_tank_target(v: CFVehicle) -> int:
	return CFWorldTankCombat._pick_tank_target(self, v)

func _pick_coax_target(v: CFVehicle) -> int:
	return CFWorldTankCombat._pick_coax_target(self, v)

func _tank_cluster_aim(v: CFVehicle, target: CFSoldier) -> Vector2:
	return CFWorldTankCombat._tank_cluster_aim(self, v, target)

func _friendly_near(team: int, pos: Vector2, radius: float) -> bool:
	return CFWorldTankCombat._friendly_near(self, team, pos, radius)

func _tank_fire_shell(v: CFVehicle, ang: float, max_range: float, w: Dictionary, manual: bool) -> void:
	CFWorldTankCombat._tank_fire_shell(self, v, ang, max_range, w, manual)

func _tank_fire_coax_shot(v: CFVehicle, w: Dictionary) -> bool:
	return CFWorldTankCombat._tank_fire_coax_shot(self, v, w)

func _pick_vehicle_main_target(v: CFVehicle, w: Dictionary) -> int:
	return CFWorldTankCombat._pick_vehicle_main_target(self, v, w)

func _update_light_vehicle_combat(v: CFVehicle, dt: float) -> void:
	CFWorldTankCombat._update_light_vehicle_combat(self, v, dt)

func _fire_light_main(v: CFVehicle, w: Dictionary) -> bool:
	return CFWorldTankCombat._fire_light_main(self, v, w)

func _apply_vehicle_module_hit(v: CFVehicle, side: String, base_dmg: float, roll: float) -> void:
	CFWorldTankCombat._apply_vehicle_module_hit(self, v, side, base_dmg, roll)

func damage_vehicle_module(v: CFVehicle, mod: String, amount: float, source_side: String = "") -> bool:
	return CFWorldTankCombat.damage_vehicle_module(self, v, mod, amount, source_side)

func brew_up_vehicle(v: CFVehicle) -> void:
	CFWorldTankCombat.brew_up_vehicle(self, v)

func _hit_tank_with_rocket(v: CFVehicle, proj: CFProjectile, hit_pos: Vector2, side_override: String = "") -> void:
	CFWorldTankCombat._hit_tank_with_rocket(self, v, proj, hit_pos, side_override)

func _hit_vehicle_with_throwable(v: CFVehicle, p: CFProjectile, hit_pos: Vector2) -> void:
	CFWorldTankCombat._hit_vehicle_with_throwable(self, v, p, hit_pos)

func _destroy_tank(v: CFVehicle, proj: CFProjectile) -> void:
	CFWorldTankCombat._destroy_tank(self, v, proj)

func _destroy_vehicle(v: CFVehicle, proj: CFProjectile, cause: String = "destroyed") -> void:
	CFWorldTankCombat._destroy_vehicle(self, v, proj, cause)

func _damage_tank(amount: float, attacker_team: int, cause: String) -> void:
	CFWorldTankCombat._damage_tank(self, amount, attacker_team, cause)


# ---------------------------------------------------------------------------
# ---------------------------------------------------------------------------
# Projectiles (body in sim/cf_world_shots.gd, class CFWorldShots)
# ---------------------------------------------------------------------------

func _make_projectile(kind: String, team: int, pos: Vector2, angle: float, speed: float, max_range: float, dmin: float, dmax: float, weapon_id: String, owner_soldier_id: int, owner_unit_id: int, owner_vehicle_id: int, manual_fire: bool, suppress_power: float = 0.0) -> CFProjectile:
	return CFWorldShots._make_projectile(self, kind, team, pos, angle, speed, max_range, dmin, dmax, weapon_id, owner_soldier_id, owner_unit_id, owner_vehicle_id, manual_fire, suppress_power)

func _update_projectiles(dt: float) -> void:
	CFWorldShots._update_projectiles(self, dt)

func _update_bullet(p: CFProjectile, dt: float, grid: Variant = null) -> void:
	CFWorldShots._update_bullet(self, p, dt, grid)

func _update_explosive(p: CFProjectile, dt: float, grid: Variant = null) -> void:
	CFWorldShots._update_explosive(self, p, dt, grid)

func _on_local_damage(b: CFBuilding, res: Dictionary, pos: Vector2, team: int = -1) -> void:
	CFWorldShots._on_local_damage(self, b, res, pos, team)

func _dud(p: CFProjectile, pos: Vector2) -> void:
	CFWorldShots._dud(self, p, pos)

func _detonate(p: CFProjectile, pos: Vector2, grid: Variant = null) -> void:
	CFWorldShots._detonate(self, p, pos, grid)

func _damage_building(hit_pos: Vector2, b: CFBuilding = null, proj: CFProjectile = null, opts: Dictionary = {}) -> Dictionary:
	return CFWorldShots._damage_building(self, hit_pos, b, proj, opts)

func _spawn_explosion_effects(pos: Vector2, radius: float) -> void:
	CFWorldShots._spawn_explosion_effects(self, pos, radius)



# ---------------------------------------------------------------------------
# Effects and decals
# ---------------------------------------------------------------------------

func _next_seed() -> int:
	return CFWorldFx.next_seed(self)

func _add_effect(e: Dictionary) -> void:
	CFWorldFx.add_effect(self, e)

func _add_decal(d: Dictionary) -> void:
	CFWorldFx.add_decal(self, d)

func _update_effects(dt: float) -> void:
	CFWorldFx.update(self, dt)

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

## Queue one AI order for a later tick, replacing any order already waiting for
## the same squad so only the newest one runs.
func _pending_ai_order(unit_id: int, kind: String, pos: Vector2, facing: float, frontage: float) -> void:
	for i in range(_pending_ai_orders.size()):
		if int(_pending_ai_orders[i]["unit"]) == unit_id:
			_pending_ai_orders[i] = {"unit": unit_id, "kind": kind, "pos": pos, "facing": facing, "frontage": frontage}
			return
	_pending_ai_orders.append({"unit": unit_id, "kind": kind, "pos": pos, "facing": facing, "frontage": frontage})

## Run one waiting AI order, if there is one.
func _run_pending_ai_order() -> void:
	if _pending_ai_orders.is_empty():
		return
	var o: Dictionary = _pending_ai_orders.pop_front()
	var uid: int = int(o["unit"])
	if uid < 0 or uid >= units.size() or not unit_is_alive(uid):
		return
	if String(o["kind"]) == "hold":
		CFWorldOrders.issue_hold_order(self, uid)
		return
	CFWorldOrders.issue_move_order(self, uid, o["pos"], float(o["facing"]), float(o["frontage"]))
	units[uid]["ai_order_time"] = time

## Track each AI squad's last cell signature and drop a target that gives no
## damage and no cell change for AI_STUCK_WAIT_TICKS ticks.
func _ai_unit_deadlocked(unit_id: int) -> bool:
	var unit: Dictionary = units[unit_id]
	if String(unit["kind"]) != "infantry":
		return false
	var sig: int = 0
	var eff: int = 0
	for mid in unit["member_ids"]:
		var s: CFSoldier = soldiers[mid]
		if not s.is_effective():
			continue
		eff += 1
		var c: Vector2i = nav_inf._cell_of(s.pos)
		sig = (sig * 131 + c.x * 1024 + c.y) & 0x7fffffff
	if eff == 0:
		return false
	if not unit.has("ai_cell_sig") or int(unit["ai_cell_sig"]) == -1:
		unit["ai_cell_sig"] = sig
		unit["ai_progress_tick"] = tick
		return false
	if sig != int(unit["ai_cell_sig"]):
		unit["ai_cell_sig"] = sig
		unit["ai_progress_tick"] = tick
		return false
	var last_progress: int = maxi(int(unit.get("ai_progress_tick", tick)), int(unit.get("ai_damage_tick", 0)))
	return tick - last_progress >= AI_STUCK_WAIT_TICKS

func _ai_hold_dead_target(unit_id: int) -> void:
	var unit: Dictionary = units[unit_id]
	unit["holding"] = true
	unit["has_order"] = true
	unit["order_pos"] = unit_effective_centroid(unit_id)
	unit["ai_order_time"] = time
	unit["ai_progress_tick"] = tick
	unit["ai_cell_sig"] = -1
	for mid in unit["member_ids"]:
		var s: CFSoldier = soldiers[mid]
		if s.is_effective():
			s.has_move_target = false
			s.moving = false
			s.path = PackedVector2Array()
			s.path_index = 0
			s.stuck_time = 0.0

func _ai_move(unit_id: int, pos: Vector2, facing: float, frontage: float) -> void:
	if _ai_unit_deadlocked(unit_id):
		_ai_hold_dead_target(unit_id)
		return
	if battle_size >= CF.SIZE_ARMY:
		_pending_ai_order(unit_id, "move", pos, facing, frontage)
		return
	var _t: int = Time.get_ticks_usec()
	issue_move_order(unit_id, pos, facing, frontage)
	if step_prof_on:
		ai_sub_add("_ai_move/issue_move_order", Time.get_ticks_usec() - _t)
	units[unit_id]["ai_order_time"] = time

func _ai_update_unit(uid: int) -> void:
	var _t_all: int = Time.get_ticks_usec()
	_ai_update_unit_body(uid)
	if step_prof_on:
		ai_sub_add("_ai_update_unit total", Time.get_ticks_usec() - _t_all)

func _ai_update_unit_body(uid: int) -> void:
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
	if step_prof_on:
		sp_mark("ai_scan")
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
		unit["sweep_contact_tick"] = tick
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
				_ai_move(uid, CFWorldOrders.hold_pos(unit, centroid), face_ang, float(unit["order_frontage"]))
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
		# A skirmish walks straight at its line. Two cover spots near the line can
		# take turns being best, and a squad that swaps between them never closes,
		# which is the slow opening the room flagged. The grand battle and the
		# field army keep the cover bounds.
		if battle_size < CF.SIZE_GRAND and skirmish_mid() != Vector2.INF:
			# A skirmish on a big map walks straight at its line. Two cover spots
			# near the line can take turns being best, and a squad that swaps
			# between them never closes, which was the slow opening. The grand
			# battle, the field army and the Test map keep the cover bounds.
			if centroid.distance_to(staging) > 45.0:
				var sk_dir: Vector2 = (staging - centroid).normalized()
				var sk_step: Vector2 = clamp_world(centroid + sk_dir * minf(140.0, centroid.distance_to(staging)), 40.0)
				if nav_inf.is_blocked_point(sk_step):
					sk_step = clamp_world(nav_inf.nearest_free_world(sk_step), 32.0)
				_ai_move(uid, sk_step, (staging - sk_step).angle(), 1.0)
			return
		var goal: Vector2 = _ai_stage_target(uid, staging, centroid)
		if goal == Vector2.INF:
			# No cover spot on the way to the line. Walk a bounded step at the
			# line instead of standing still, so the squad closes the dead run
			# the stage filter cannot reach and re-picks from a closer centroid.
			var fb_step: Vector2 = _ai_stage_fallback_target(staging, centroid)
			if fb_step != Vector2.INF:
				if nav_inf.is_blocked_point(fb_step):
					fb_step = clamp_world(nav_inf.nearest_free_world(fb_step), 32.0)
				_ai_move(uid, fb_step, (staging - fb_step).angle(), 1.0)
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
## The line the two armies meet on: the midpoint between the two spawn lines,
## read once from where the men stand when the battle opens. Both sides walk to
## the same point from opposite edges, so they meet head on.
var _meet_x: float = -1.0

func _read_meet_x() -> float:
	var us_sum: float = 0.0
	var us_n: int = 0
	var ins_sum: float = 0.0
	var ins_n: int = 0
	for s in soldiers:
		if not s.alive:
			continue
		if s.team == CF.Team.US:
			us_sum += s.pos.x
			us_n += 1
		else:
			ins_sum += s.pos.x
			ins_n += 1
	if us_n == 0 or ins_n == 0:
		return world_w * 0.5
	return (us_sum / float(us_n) + ins_sum / float(ins_n)) * 0.5

## One lane a squad owns: its objective slot on the meet line. Both sides take
## the same slot for the same index, so squad i of each side walks the same lane
## and the two columns meet across the line between them.
func _grand_squad_target(uid: int, team: int, centroid: Vector2) -> Vector2:
	if _meet_x < 0.0:
		_meet_x = _read_meet_x()
	var squads: Array[int] = team_squad_ids(team)
	var sidx: int = squads.find(uid)
	if sidx < 0:
		sidx = 0
	if not objectives.is_empty():
		var n: int = objectives.size()
		var o: Dictionary = objectives[sidx % n]
		var base: Vector2 = o["pos"]
		var slot_i: float = float(sidx)
		if squads.size() > n:
			# More squads than objectives: four share a slot, so the band stays
			# one squad wide per objective instead of running down the column.
			slot_i = float(sidx / n)
		var off_y: float = (slot_i - 1.5) * 42.0
		var lane: Vector2 = Vector2(_meet_x, base.y + off_y)
		if lane.distance_to(centroid) < 85.0:
			lane = Vector2(_meet_x, base.y + (46.0 if sidx % 2 == 0 else -46.0))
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

## True while the squad has a spotted enemy or recent contact.
func _unit_has_contact(unit: Dictionary, team: int) -> bool:
	if (unit["ai_last_seen"] as Vector2) != Vector2.INF and time - float(unit["ai_last_seen_time"]) < 8.0:
		return true
	if CFBodyAlarm.is_alert(time, float(unit["body_alert_until"])):
		return true
	for e in soldiers:
		if e.is_effective() and e.team != team and e.spot_timer(team) > 0.001:
			return true
	return false

## The objective a squad moves on to after it reaches its lane point.
func _grand_squad_objective(uid: int, team: int) -> Vector2:
	if objectives.is_empty():
		return Vector2.INF
	var squads: Array[int] = team_squad_ids(team)
	var sidx: int = squads.find(uid)
	if sidx < 0:
		sidx = 0
	var n: int = objectives.size()
	var o: Dictionary = objectives[sidx % n]
	var base: Vector2 = o["pos"]
	var slot_i: float = float(sidx)
	if squads.size() > n:
		slot_i = float(sidx / n)
	var off_y: float = (slot_i - 1.5) * 42.0
	return clamp_world(Vector2(base.x, base.y + off_y), 40.0)

## True when a squad on hold must move again: the objective it holds has
## changed hands, or a live enemy it knows about stands within
## HELD_RETASK_RADIUS. The objective owner is read when the squad takes the
## ground, so a squad that holds ground keeps holding it while the same side
## owns the ground.
func _grand_held_retask(uid: int, team: int, centroid: Vector2) -> bool:
	var unit: Dictionary = units[uid]
	if not objectives.is_empty():
		var n: int = objectives.size()
		var squads: Array[int] = team_squad_ids(team)
		var sidx: int = squads.find(uid)
		if sidx < 0:
			sidx = 0
		var oi: int = sidx % n
		var owner: int = int(objectives[oi]["owner_team"])
		if not unit.has("hold_owner") or int(unit.get("hold_obj", -1)) != oi:
			unit["hold_owner"] = owner
			unit["hold_obj"] = oi
		elif owner != int(unit["hold_owner"]):
			unit["hold_owner"] = owner
			return true
	if _grand_held_threat(team, centroid) != Vector2.INF:
		return true
	return false

## Read the owner of the objective this squad holds, so a later change of hands
## is seen. Called when the squad takes the ground, and again on the first check
## of a hold the squad was given some other way.
func _grand_hold_owner_mark(uid: int, team: int) -> void:
	if objectives.is_empty():
		return
	var unit: Dictionary = units[uid]
	var n: int = objectives.size()
	var sidx: int = team_squad_ids(team).find(uid)
	if sidx < 0:
		sidx = 0
	var oi: int = sidx % n
	unit["hold_obj"] = oi
	unit["hold_owner"] = int(objectives[oi]["owner_team"])

## The closest live enemy the squad knows about inside HELD_RETASK_RADIUS, or
## Vector2.INF. A man counts as known when he is spotted for this team, or when
## a squad of this team saw him in the last 8 s.
## The point a squad with no contact goes to clear: the last enemy position it
## knows, else the nearest objective its side does not own. A point it has
## already cleared is skipped, so the squad does not walk to the same spot
## again. Vector2.INF when there is nothing left to clear.
func _grand_sweep_target(uid: int, team: int, centroid: Vector2) -> Vector2:
	var unit: Dictionary = units[uid]
	var done: Array = unit.get("sweep_done", [])
	var seen: Vector2 = unit["ai_last_seen"]
	if seen != Vector2.INF and centroid.distance_to(seen) > 95.0 and not _sweep_done(done, seen):
		return seen
	var best: Vector2 = Vector2.INF
	var best_d: float = 1.0e20
	for o in objectives:
		if int(o["owner_team"]) == team:
			continue
		var p: Vector2 = o["pos"]
		if _sweep_done(done, p):
			continue
		var d: float = centroid.distance_to(p)
		if d < best_d:
			best_d = d
			best = p
	return best

## True when this point was already cleared during the current wait.
func _sweep_done(done: Array, pt: Vector2) -> bool:
	for d in done:
		if pt.distance_to(d) < 60.0:
			return true
	return false

## Keep the sweep state of one squad and give the point it must clear now, or
## Vector2.INF when it must stand. Contact ends a sweep at once.
func _grand_sweep_update(uid: int, team: int, centroid: Vector2, contact: bool) -> Vector2:
	var unit: Dictionary = units[uid]
	if not unit.has("sweep_contact_tick"):
		unit["sweep_contact_tick"] = tick
	if contact:
		unit["sweep_contact_tick"] = tick
		unit.erase("sweep_done")
		unit.erase("sweep_target")
		return Vector2.INF
	if tick - int(unit["sweep_contact_tick"]) < SWEEP_NO_CONTACT_TICKS:
		return Vector2.INF
	var cur: Vector2 = unit.get("sweep_target", Vector2.INF)
	if cur != Vector2.INF:
		if centroid.distance_to(cur) > 95.0:
			return cur
		# This point is cleared. Note it, then take the next one.
		var done: Array = unit.get("sweep_done", [])
		done.append(cur)
		unit["sweep_done"] = done
	var nxt: Vector2 = _grand_sweep_target(uid, team, centroid)
	if nxt == Vector2.INF:
		# Nothing left to clear. Wait a full quiet spell before looking again.
		unit["sweep_contact_tick"] = tick
		unit.erase("sweep_done")
	unit["sweep_target"] = nxt
	return nxt

func _grand_held_threat(team: int, centroid: Vector2) -> Vector2:
	var enemy_team: int = 1 - team
	var best: Vector2 = Vector2.INF
	var best_d: float = HELD_RETASK_RADIUS
	for e in soldiers:
		if not e.is_effective() or e.team != enemy_team:
			continue
		if e.spot_timer(team) <= 0.001:
			continue
		var d: float = centroid.distance_to(e.pos)
		if d <= best_d:
			best_d = d
			best = e.pos
	if best != Vector2.INF:
		return best
	for uid in team_squad_ids(team):
		var seen: Vector2 = units[uid]["ai_last_seen"]
		if seen == Vector2.INF or time - float(units[uid]["ai_last_seen_time"]) >= 8.0:
			continue
		var d2: float = centroid.distance_to(seen)
		if d2 <= best_d:
			best_d = d2
			best = seen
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
	# Pace. A squad takes a new lane step once it has moved 240 px since its
	# last one, or 4 s have passed, whichever comes first, so the opening runs at
	# walk speed instead of standing on a finished bound.
	if not bool(unit["holding"]):
		var moved_px: float = 1.0e9
		if unit.has("lane_from"):
			moved_px = centroid.distance_to(unit["lane_from"])
		var since_lane: float = time - float(unit.get("lane_time", -100.0))
		if moved_px < 240.0 and since_lane < 4.0 and time - float(unit["ai_order_time"]) < 8.0:
			return
	var retasked: bool = false
	if bool(unit["holding"]) and _grand_held_retask(uid, team, centroid):
		# The squad takes the ground again: a plain move order to its own lane
		# clears the hold, and the next bound goes at the threat it can see.
		CFWorldOrders.issue_move_order(self, uid, centroid, float(unit["order_facing"]), float(unit["order_frontage"]))
		unit["ai_order_time"] = -100.0
		unit.erase("hold_owner")
		retasked = true
	var contact: bool = _unit_has_contact(unit, team)
	# Sweep. A squad with no contact for SWEEP_NO_CONTACT_TICKS goes and clears
	# the ground again instead of standing on it: the last enemy position it
	# knows, then the objectives in its lane rotation, then the enemy's ground.
	var sweep_pt: Vector2 = _grand_sweep_update(uid, team, centroid, contact)
	if sweep_pt != Vector2.INF and bool(unit["holding"]):
		CFWorldOrders.issue_move_order(self, uid, centroid, float(unit["order_facing"]), float(unit["order_frontage"]))
		unit["ai_order_time"] = -100.0
		unit.erase("hold_owner")
	var mission_hold: bool = bool(unit["holding"])
	var on_objective_leg: bool = bool(unit.get("lane_reached", false))
	var target: Vector2 = _grand_squad_objective(uid, team) if on_objective_leg else _grand_squad_target(uid, team, centroid)
	if retasked:
		var threat: Vector2 = _grand_held_threat(team, centroid)
		if threat != Vector2.INF:
			target = threat
			on_objective_leg = true
	elif sweep_pt != Vector2.INF:
		target = sweep_pt
		on_objective_leg = true
	if target == Vector2.INF:
		return
	var dist: float = centroid.distance_to(target)
	unit["lane_from"] = centroid
	unit["lane_time"] = time
	if dist <= 95.0:
		if not on_objective_leg and not contact and not mission_hold:
			# Reached the lane point with no contact and no hold order: go on
			# to the objective instead of holding the lane.
			unit["lane_reached"] = true
			on_objective_leg = true
			target = _grand_squad_objective(uid, team)
			if target == Vector2.INF:
				return
			dist = centroid.distance_to(target)
			unit["lane_from"] = centroid
			unit["lane_time"] = time
		if (on_objective_leg or contact or mission_hold) and dist <= 95.0 and not retasked:
			if not bool(unit["holding"]):
				issue_hold_order(uid)
				unit["ai_order_time"] = time
				_grand_hold_owner_mark(uid, team)
			return
	var used: Array = unit.get("lane_used", [])
	var adv: Vector2 = _ai_choose_advance_target(uid, target, centroid, used if (on_objective_leg and not contact) else [])
	if adv != Vector2.INF and centroid.distance_to(adv) >= 55.0:
		if on_objective_leg and not contact:
			used.append(adv)
			unit["lane_used"] = used
		_ai_move(uid, adv, (target - adv).angle(), 1.0 if unit_effective_count(uid) >= 5 else 0.9)
		return
	if on_objective_leg and not contact:
		# The cover spots in the 165 to 360 px band are used up, or the squad
		# is already at the point: take the next step to the objective
		# instead of picking another nearby cover spot.
		var dir: Vector2 = (target - centroid).normalized()
		var step: float = minf(300.0, dist)
		var pt: Vector2 = clamp_world(centroid + dir * step, 40.0)
		if nav_inf.is_blocked_point(pt):
			pt = clamp_world(nav_inf.nearest_free_world(pt), 32.0)
		_ai_move(uid, pt, (target - pt).angle(), 1.0 if unit_effective_count(uid) >= 5 else 0.9)
		return
	if dist > 80.0:
		var dir2: Vector2 = (target - centroid).normalized()
		var step2: float = minf(300.0, dist - 60.0)
		var pt2: Vector2 = clamp_world(centroid + dir2 * step2, 40.0)
		if nav_inf.is_blocked_point(pt2):
			pt2 = clamp_world(nav_inf.nearest_free_world(pt2), 32.0)
		_ai_move(uid, pt2, (target - pt2).angle(), 1.0 if unit_effective_count(uid) >= 5 else 0.9)

## Pick a cover spot near the enemy that is good for the squad's next bound.
func _ai_choose_advance_target(unit_id: int, enemy_pos: Vector2, centroid: Vector2, skip_points: Array = []) -> Vector2:
	var _t: int = Time.get_ticks_usec()
	var _r: Vector2 = _ai_choose_advance_target_grand(unit_id, enemy_pos, centroid, skip_points) if battle_size >= CF.SIZE_GRAND else _ai_choose_advance_target_small(unit_id, enemy_pos, centroid)
	if step_prof_on:
		ai_sub_add("_ai_choose_advance_target", Time.get_ticks_usec() - _t)
	return _r

## Grand-battle cover pick: only inspect spots in the 430 px grid box around
## the squad, then apply the same score and cover rules.
func _ai_choose_advance_target_grand(unit_id: int, enemy_pos: Vector2, centroid: Vector2, skip_points: Array = []) -> Vector2:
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
				var spot_used: bool = false
				for up in skip_points:
					if p.distance_to(up) < 8.0:
						spot_used = true
						break
				if spot_used:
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
	if best != Vector2.INF:
		return best
	# Second pass: a squad already near its line can be ringed by spots that the
	# 40 to 300 px band throws away, and on a thin map one occupant can take the
	# best of them. Near the line, take the nearest good spot regardless of the band.
	if centroid.distance_to(staging) > 300.0:
		return best
	for sp in cands:
		if int(sp.get("floor", 0)) != 0:
			continue
		if not _spot_usable(sp):
			continue
		var cid2: int = int(sp["cover_id"]) if not bool(sp.get("interior", false)) else -1
		var occ2: int = int(sp["occupant"])
		if occ2 != -1:
			var os2: CFSoldier = soldiers[occ2]
			if os2.is_effective() and os2.unit_id != unit_id:
				continue
		var p2: Vector2 = sp["pos"]
		var d_stage: float = p2.distance_to(staging)
		if d_stage > 260.0 or centroid.distance_to(p2) < 8.0:
			continue
		var score2: float = d_stage
		if cid2 == -1:
			score2 += 8.0
		if score2 < best_score:
			best_score = score2
			best = p2
	return best

## One bounded step at the staging line when the stage filter finds nothing.
## 300 px is the filter's own outer band, so the squad lands inside the reach
## the next pick assumes. The step is clamped at the line. Vector2.INF when the
## squad is already there.
const STAGE_FALLBACK_STEP: float = 300.0

func _ai_stage_fallback_target(staging: Vector2, centroid: Vector2) -> Vector2:
	var gap: float = centroid.distance_to(staging)
	if gap <= 45.0:
		return Vector2.INF
	var dir: Vector2 = (staging - centroid).normalized()
	return clamp_world(centroid + dir * minf(STAGE_FALLBACK_STEP, gap), 40.0)

## A skirmish on a big map is fought around the middle of the map: one squad a
## side, 550 px from the middle going in. That is the opening rule the room
## asked for, so a 6 vs 6 fight reaches first contact inside 45 s, the way a
## grand battle already does. The field army and grand sizes keep the map's own
## spawn points and staging lines, so their counts and opening do not move.
const SKIRMISH_SPAN: float = 1100.0

## The middle of the map for a small battle on a big map, else Vector2.INF.
func skirmish_mid() -> Vector2:
	if battle_size >= CF.SIZE_GRAND or map_id == CFMaps.TEST_ID:
		return Vector2.INF
	var md: Dictionary = CFMaps.get_map(map_id)
	if not bool(md.get("big", false)):
		return Vector2.INF
	return ((md["us_spawn"] as Vector2) + (md["ins_spawn"] as Vector2)) * 0.5

## Where a side's skirmish squad starts: 550 px from the middle, on its own
## side. Vector2.INF when this is not a small battle on a big map.
func skirmish_home(team: int) -> Vector2:
	if skirmish_mid() == Vector2.INF:
		return Vector2.INF
	return skirmish_lane_point(0.0 if team == CF.Team.US else 1.0)

## A point on the skirmish lane: 0.0 is the US squad's start, 1.0 the enemy's,
## 0.5 is the middle. Pushed to open ground when the middle is built on.
func skirmish_lane_point(t: float) -> Vector2:
	var mid: Vector2 = skirmish_mid()
	if mid == Vector2.INF:
		return Vector2.INF
	var md: Dictionary = CFMaps.get_map(map_id)
	var dir: Vector2 = ((md["ins_spawn"] as Vector2) - (md["us_spawn"] as Vector2)).normalized()
	var p: Vector2 = clamp_world(mid + dir * ((clampf(t, 0.0, 1.0) - 0.5) * SKIRMISH_SPAN), 56.0)
	if nav_inf.is_blocked_point(p):
		p = clamp_world(nav_inf.nearest_free_world(p), 48.0)
	return p

func map_us_stage() -> Vector2:
	var sk: Vector2 = skirmish_lane_point(0.44)
	if sk != Vector2.INF:
		return sk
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
	var sk: Vector2 = skirmish_lane_point(0.56)
	if sk != Vector2.INF:
		return sk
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
	var sk: Vector2 = skirmish_lane_point(0.30)
	if sk != Vector2.INF:
		return sk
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
	var sk: Vector2 = skirmish_lane_point(0.92)
	if sk != Vector2.INF:
		return sk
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
	var sk: Vector2 = skirmish_home(CF.Team.US)
	if sk != Vector2.INF:
		return sk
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
	var sk: Vector2 = skirmish_home(CF.Team.INS)
	if sk != Vector2.INF:
		return sk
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

## Who holds one point right now, by presence alone. Only an able man inside
## the radius counts, so a point with men of both sides inside it, or with
## nobody inside, reads unowned. owner_team keeps the last side that took it,
## which is what the HUD marks; the end rules and the debrief read this.
func objective_held_by(o: Dictionary) -> int:
	var op: Vector2 = o["pos"]
	var rr: float = float(o["radius"])
	var rr2: float = rr * rr
	var us_n: int = 0
	var ins_n: int = 0
	var us_t: int = player_side
	var ins_t: int = ai_team()
	for s in soldiers:
		if not s.is_effective():
			continue
		var dx: float = s.pos.x - op.x
		var dy: float = s.pos.y - op.y
		if dx * dx + dy * dy > rr2:
			continue
		if s.team == us_t:
			us_n += 1
		elif s.team == ins_t:
			ins_n += 1
	if us_n > 0 and ins_n == 0:
		return us_t
	if ins_n > 0 and us_n == 0:
		return ins_t
	return -1

## How many points this side holds by presence alone.
func objectives_held_by(team: int) -> int:
	var n: int = 0
	for o in objectives:
		if objective_held_by(o) == team:
			n += 1
	return n

## True only when this side holds every point by presence alone. A point that
## is empty or contested counts against it.
func all_objectives_held_by(team: int) -> bool:
	if objectives.is_empty():
		return false
	return objectives_held_by(team) == objectives.size()

func _defender_pick_spot(from_pos: Vector2, approach: Vector2, used: Dictionary, objective_idx: int = -1, post_pos: Vector2 = Vector2.INF, post_radius: float = 0.0, objective_override: int = -1) -> Dictionary:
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
		if post_radius > 0.0:
			if objective_override >= 0 and objective_override < objectives.size():
				oi = objective_override
				opos = objectives[oi]["pos"]
				d_obj = p.distance_to(opos)
			if p.distance_to(post_pos) > post_radius:
				continue
		else:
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
	var md: Dictionary = CFMaps.get_map(map_id)
	var guard_posts: Array = md.get("guard_posts", []) as Array
	var sector_load: Array[int] = []
	for oi0 in range(objectives.size()):
		sector_load.append(0)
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
			if grand and not guard_posts.is_empty():
				# Guard-post maps (Old District, Citadel compound): fill the quiet sectors
				# first so wall/gate posts do not pull all 32 defenders into one sector.
				var min_load: int = 1 << 30
				for oi_l in range(objectives.size()):
					if sector_load[oi_l] < min_load:
						min_load = sector_load[oi_l]
						pref = oi_l
			var spot: Dictionary = {}
			var gp_id: int = -1
			var gp_pos: Vector2 = Vector2.ZERO
			var gp_rad: float = 0.0
			var gp_obj: int = -1
			if man_idx < guard_posts.size():
				var gp: Dictionary = guard_posts[man_idx] as Dictionary
				var gpos: Vector2 = gp["pos"]
				var grad: float = float(gp.get("radius", 120.0))
				var gobj: int = int(gp.get("objective", -1))
				if gobj >= 0 and gobj < objectives.size():
					spot = _defender_pick_spot(s.pos, approach, used, -1, gpos, grad, gobj)
					if spot.is_empty():
						spot = _defender_pick_spot(s.pos, approach, used, -1, gpos, grad * 1.6, gobj)
					if not spot.is_empty():
						gp_id = int(gp.get("id", man_idx))
						gp_pos = gpos
						gp_rad = grad
						gp_obj = gobj
			if spot.is_empty():
				spot = _defender_pick_spot(s.pos, approach, used, pref)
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
			s.defender_objective = gp_obj if gp_obj >= 0 else _nearest_objective_index(s.pos)
			s.defender_reinforcing = false
			s.defender_post = s.pos
			s.guard_post_id = gp_id
			s.guard_post_pos = gp_pos
			s.guard_radius = gp_rad
			s.guard_objective = gp_obj
			s.moving = false
			s.has_move_target = false
			s.path = PackedVector2Array()
			s.path_index = 0
			used[int(spot["id"])] = true
			var placed_sec: int = _nearest_objective_index(s.pos)
			if placed_sec >= 0 and placed_sec < sector_load.size():
				sector_load[placed_sec] = sector_load[placed_sec] + 1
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

func _unit_guard_anchor(uid: int) -> Vector2:
	var unit: Dictionary = units[uid]
	var sum: Vector2 = Vector2.ZERO
	var n: int = 0
	for mid in unit["member_ids"]:
		var s: CFSoldier = soldiers[int(mid)]
		if s.is_effective() and s.guard_radius > 0.0:
			sum += s.guard_post_pos
			n += 1
	if n == 0:
		return Vector2.INF
	return sum / float(n)

func _unit_guard_radius(uid: int) -> float:
	var unit: Dictionary = units[uid]
	var rad: float = 0.0
	for mid in unit["member_ids"]:
		var s: CFSoldier = soldiers[int(mid)]
		if s.is_effective() and s.guard_radius > 0.0:
			rad = maxf(rad, s.guard_radius)
	return rad

func _unit_is_reinforcing(uid: int) -> bool:
	var unit: Dictionary = units[uid]
	for mid in unit["member_ids"]:
		var s: CFSoldier = soldiers[int(mid)]
		if s.is_effective() and s.defender_reinforcing:
			return true
	return false

## Defense mode: hold the guard post (or objective cover) and face the nearest
## threat. A squad steps off its post only for an enemy near that post, or when
## _update_defender_ai orders it to reinforce another sector.
func _ai_defender_update(uid: int, targets: Array) -> void:
	var unit: Dictionary = units[uid]
	var centroid: Vector2 = unit_effective_centroid(uid)
	var approach: Vector2 = map_us_hold() if player_side == CF.Team.US else map_ins_hold()
	var face: float = (approach - centroid).angle()
	var nearest: CFSoldier = null
	var nearest_d: float = 1.0e20
	if targets.size() > 0:
		var sum: Vector2 = Vector2.ZERO
		for e in targets:
			var es: CFSoldier = e as CFSoldier
			sum += es.pos
			var d_es: float = es.pos.distance_to(centroid)
			if d_es < nearest_d:
				nearest_d = d_es
				nearest = es
		face = (sum / float(targets.size()) - centroid).angle()
	var gcenter: Vector2 = _unit_guard_anchor(uid)
	if gcenter != Vector2.INF and not _unit_is_reinforcing(uid):
		var grad: float = _unit_guard_radius(uid)
		var threat_near: bool = false
		var threat: CFSoldier = null
		var threat_d: float = 1.0e20
		if targets.size() > 0:
			for e in targets:
				var es2: CFSoldier = e as CFSoldier
				var dg: float = es2.pos.distance_to(gcenter)
				if dg <= grad * 1.6 and dg < threat_d:
					threat_d = dg
					threat = es2
					threat_near = true
		if threat_near and threat != null:
			if float(unit["ai_think"]) <= 0.0:
				if centroid.distance_to(threat.pos) > 58.0:
					var dir: Vector2 = (threat.pos - gcenter)
					if dir.length() < 1.0:
						dir = (threat.pos - centroid)
					var step: float = minf(gcenter.distance_to(threat.pos) * 0.55, grad * 0.85)
					var pt: Vector2 = clamp_world(gcenter + dir.normalized() * step, 36.0)
					if nav_inf.is_blocked_point(pt):
						pt = clamp_world(nav_inf.nearest_free_world(pt), 32.0)
					_ai_move(uid, pt, (threat.pos - pt).angle(), 1.0 if unit_effective_count(uid) >= 5 else 0.9)
				else:
					var f2: float = (threat.pos - centroid).angle()
					if absf(CF.angle_diff(f2, float(unit["order_facing"]))) > 0.35:
						_ai_move(uid, CFWorldOrders.hold_pos(unit, centroid), f2, float(unit["order_frontage"]))
						unit["holding"] = true
				unit["ai_think"] = 0.9
			unit["ai_order_time"] = time
			return
		if centroid.distance_to(gcenter) > 42.0:
			if float(unit["ai_think"]) <= 0.0:
				_ai_move(uid, gcenter, (approach - gcenter).angle(), float(unit["order_frontage"]))
				unit["ai_think"] = 1.1
				unit["ai_order_time"] = time
			return
	if targets.size() == 0:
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
		s.guard_post_id = -1
		s.guard_post_pos = spot["pos"]
		s.guard_radius = 140.0
		s.guard_objective = hot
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
	var no: int = objectives.size()
	var p_ns: PackedInt32Array = PackedInt32Array()
	var a_ns: PackedInt32Array = PackedInt32Array()
	p_ns.resize(no)
	a_ns.resize(no)
	p_ns.fill(0)
	a_ns.fill(0)
	var ops: Array = []
	var r2s: PackedFloat32Array = PackedFloat32Array()
	r2s.resize(no)
	for oi in range(no):
		var o: Dictionary = objectives[oi]
		ops.append(o["pos"])
		var rr: float = float(o["radius"])
		r2s[oi] = rr * rr
	var ai_t: int = ai_team()
	for s in soldiers:
		if not s.is_effective():
			continue
		var sp: Vector2 = s.pos
		var is_p: bool = s.team == player_side
		var is_a: bool = s.team == ai_t
		if not is_p and not is_a:
			continue
		for oi in range(no):
			var op: Vector2 = ops[oi]
			var dx: float = sp.x - op.x
			var dy: float = sp.y - op.y
			if dx * dx + dy * dy <= r2s[oi]:
				if is_p:
					p_ns[oi] += 1
				else:
					a_ns[oi] += 1
	for oi in range(no):
		var o: Dictionary = objectives[oi]
		var p_n: int = p_ns[oi]
		var a_n: int = a_ns[oi]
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
		if not objectives.is_empty() and all_objectives_held_by(ai_team()):
			_set_result(ai_result(), "Defenders lost all objectives")
			return
	elif mode == "defense":
		if not objectives.is_empty() and all_objectives_held_by(player_side):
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
	if result == "":
		_check_no_damage_end()

func _team_has_effective_infantry(team: int) -> bool:
	for uid in team_squad_ids(team):
		if unit_effective_count(uid) > 0:
			return true
	return false

func _team_surrendered_out(team: int) -> bool:
	# A side has surrendered only when every man it has left, on the field or
	# in reserve, is dead, downed or surrendered, and no reserve will still
	# land. One downed man with no surrender is not a surrender.
	if CFWorldWaves.held(self, team) > 0:
		return false
	var any_surrendered: bool = false
	for s in soldiers:
		if s.team != team:
			continue
		if s.alive and not s.downed and not s.surrendered:
			return false
		if s.alive and s.surrendered:
			any_surrendered = true
	return any_surrendered

## End a battle that has had no damage from either side for the whole wait,
## but only while every man on both sides is down, surrendered or otherwise
## unable to fight. Any live man able to fight pauses the wait.
func _check_no_damage_end() -> bool:
	for s in soldiers:
		if s.is_effective():
			no_fighters_since_tick = -1
			return false
	# A held reserve is still a live side. The battle waits for it to land.
	if CFWorldWaves.held(self, CF.Team.US) > 0 or CFWorldWaves.held(self, CF.Team.INS) > 0:
		no_fighters_since_tick = -1
		return false
	if no_fighters_since_tick < 0:
		no_fighters_since_tick = tick
	var start_tick: int = no_fighters_since_tick
	if last_damage_tick > start_tick:
		start_tick = last_damage_tick
	if first_contact_time >= 0.0:
		var contact_tick: int = int(round(first_contact_time / step_dt))
		if contact_tick > start_tick:
			start_tick = contact_tick
	if tick - start_tick < NO_DAMAGE_END_TICKS:
		return false
	var us_eff: int = 0
	var ins_eff: int = 0
	for s in soldiers:
		if not s.is_effective():
			continue
		if s.team == CF.Team.US:
			us_eff += 1
		else:
			ins_eff += 1
	var winner: String = player_result()
	if us_eff > ins_eff:
		winner = "us"
	elif ins_eff > us_eff:
		winner = "ins"
	_set_result(winner, "No damage for %d ticks - the stronger side holds the field" % NO_DAMAGE_END_TICKS)
	return true

## Grand-battle victory check. One squad can break while the other squads keep
## fighting; the battle ends when a whole side is out, surrenders or runs out.
func _check_end_grand() -> void:
	if mode == "attack":
		if defend_remaining <= 0.0 and _team_has_effective_infantry(player_side):
			_set_result(player_result(), "Defense held - attackers could not break the position")
			return
		if not objectives.is_empty() and all_objectives_held_by(ai_team()):
			_set_result(ai_result(), "Defenders lost all objectives")
			return
	elif mode == "defense":
		if not objectives.is_empty() and all_objectives_held_by(player_side):
			_set_result(player_result(), "All objectives captured - defenders broken")
			return
	if _team_surrendered_out(CF.Team.US):
		_set_result("ins", "US force surrendered - the block could not be cleared")
		return
	if _team_surrendered_out(CF.Team.INS):
		_set_result("us", "Insurgent cells surrendered - the block is clear")
		return
	if not _team_has_effective_infantry(CF.Team.US) and CFWorldWaves.held(self, CF.Team.US) <= 0:
		_set_result("ins", "US force wiped out")
		return
	var counts: Dictionary = living_counts()
	if not _team_has_effective_infantry(CF.Team.INS) and CFWorldWaves.held(self, CF.Team.INS) <= 0:
		var ins_captured: int = int(stats[CF.Team.INS]["surrendered"])
		var ins_lost: int = int(stats[CF.Team.INS]["casualties"])
		if ins_captured > 0 and ins_captured >= ins_lost:
			_set_result("us", "Insurgent cells surrendered - the block is clear")
		else:
			_set_result("us", "Insurgent cells killed or captured - the block is clear")
		return
	_check_no_damage_end()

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
		"last_damage_tick": last_damage_tick,
		"no_fighters_since_tick": no_fighters_since_tick,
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
	last_damage_tick = int(state.get("last_damage_tick", tick))
	no_fighters_since_tick = int(state.get("no_fighters_since_tick", -1))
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
