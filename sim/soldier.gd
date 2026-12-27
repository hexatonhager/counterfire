class_name CFSoldier
extends RefCounted
## One individual soldier. Every man has a name, faction, weapon, ammo, health,
## morale, stance and medical state.

var id: int = -1
var team: int = 0
var faction: String = "us_army"
var actor: String = ""
var unit_id: int = -1
var name: String = ""
var rank: String = ""
var role: String = ""
var weapon_id: String = "carbine"
var is_leader: bool = false
var is_medic: bool = false
var medkits_left: int = 0
# Phase 3C engineer role and mine clearing state.
var is_engineer: bool = false
var engineer_av_mines_left: int = 0
var engineer_ieds_left: int = 0
var engineer_place_cd: float = 0.0
var clearing_mine_id: int = -1
var clear_timer: float = 0.0
var clear_total: float = 0.0
var engineer_ai_task: String = ""
var engineer_ai_kind: String = ""
var engineer_ai_mine_id: int = -1
var engineer_ai_target: Vector2 = Vector2.ZERO
var engineer_ai_control: bool = false
# Special squad rules: special forces move faster, shoot straighter and stay
# hidden at range until they fire. A suicide bomber walks and detonates.
var is_special_forces: bool = false
var is_bomber: bool = false
var move_factor: float = 1.0
var accuracy_factor: float = 1.0
var bomber_target: Vector2 = Vector2.ZERO
var bomber_retarget: float = 0.0
var bomber_armed: bool = false
# The player picked the spot this bomber walks to and blows up. Until then a
# player bomber waits where he started (CFBomberTarget).
var bomber_has_order: bool = false
var bomber_order: Vector2 = Vector2.ZERO

# Phase 4 defender AI state.
var defender_objective: int = -1
var defender_reinforcing: bool = false
var defender_post: Vector2 = Vector2.ZERO
var guard_post_id: int = -1
var guard_post_pos: Vector2 = Vector2.ZERO
var guard_radius: float = 0.0
var guard_objective: int = -1

# Ammo and weapon state.
var ammo_in_mag: int = 30
var ammo_reserve: int = 120
var mag_size: int = 30
var reserve_max: int = 120
var reload_timer: float = 0.0
var reload_total: float = 0.0
var fire_cooldown: float = 0.0
var burst_left: int = 0
var burst_timer: float = 0.0
var aim_timer: float = 0.0
var retarget_timer: float = 0.0
var aim_target_id: int = -1
var aim_vehicle_id: int = -1
var setup_timer: float = 0.0
var setup_needed: float = 0.0
var setup_ready: bool = true
var throw_cooldown: float = 0.0
var throw_target_vehicle_id: int = -1
var grenades_left: int = 0
var molotovs_left: int = 0
var smokes_left: int = 0
var smoke_throw_cd: float = 0.0
var auto_throw_scan: float = 0.0
var last_shot_time: float = -99.0
var shoot_anim_timer: float = 0.0
var resupply_timer: float = 0.0

# Area suppression fire (set by a squad SUPPRESS order).
var area_fire_active: bool = false
var area_fire_base: Vector2 = Vector2.ZERO
var area_fire_pos: Vector2 = Vector2.ZERO

# Body, movement, morale and medical state.
var health: float = 120.0
var max_health: float = 120.0
var alive: bool = true
var downed: bool = false
var patched: bool = false
var surrendered: bool = false
var bleed_timer: float = 0.0
var bleed_total: float = 0.0
var being_aided_by: int = -1
var aiding_target_id: int = -1
var medic_patient_id: int = -1
var treat_timer: float = 0.0
var treat_total: float = 0.0
var medic_moving: bool = false
var medic_path: PackedVector2Array = PackedVector2Array()
var medic_path_index: int = 0
var medic_path_target: Vector2 = Vector2.ZERO
var medic_repath_timer: float = 0.0
var medic_sidestep_timer: float = 0.0
var medic_sidestep_dir: Vector2 = Vector2.ZERO
var medic_wait_timer: float = 0.0
var medic_wait_elapsed: float = 0.0
var medic_wait_cooldown: float = 0.0
var medic_waiting: bool = false
var medic_stuck_total: float = 0.0
var medic_blacklist_id: int = -1
var medic_blacklist_timer: float = 0.0
# Dragging a man down to cover: the medic holds the man's id, the man holds
# the medic's id, and the path takes the pair to the spot the medic chose.
var dragging_id: int = -1
var drag_to: int = -1
var being_dragged_by: int = -1
var drag_target: Vector2 = Vector2.ZERO
var drag_path: PackedVector2Array = PackedVector2Array()
var drag_path_index: int = 0
var drag_repath_timer: float = 0.0
var drag_stuck_total: float = 0.0
var drag_tried_id: int = -1
var morale: float = 70.0
var base_morale: float = 70.0
var stance: int = CF.Stance.STAND
var force_prone: bool = false
var auto_prone_timer: float = 0.0
var suppress: float = 0.0
var pos: Vector2 = Vector2.ZERO
var facing: float = 0.0
var moving: bool = false
var move_target: Vector2 = Vector2.ZERO
var has_move_target: bool = false
## True when the live move order came from the player. A player order is fought
## through: the man keeps his feet and his pace while he has ground to make.
var order_from_player: bool = false
var assigned_spot: int = -1
var path: PackedVector2Array = PackedVector2Array()
var path_index: int = 0
# Where the man stood when this path was issued, so the first leg can be judged
# from the plan rather than from wherever he has walked to since.
var path_origin: Vector2 = Vector2.ZERO
var in_cover: bool = false
var cover_protected: bool = false
# Cover result cache. A man who has not moved and whose own spot and the spot
# layout have not changed gets the same in_cover as last time, so the cover
# pass skips him. See CFWorldWounds._refresh_soldier_cover.
var cover_cache_ok: bool = false
var cover_cache_found: bool = false
var cover_cache_pos: Vector2 = Vector2.ZERO
var cover_cache_spot: int = -1
var cover_cache_occ: int = -2
var cover_cache_floor: int = -1
var cover_cache_rev: int = -1
var stuck_time: float = 0.0
var death_facing: float = 0.0
var death_pos: Vector2 = Vector2.ZERO
var death_time: float = -1.0
var discovered_by_us: bool = false

# Phase 2 building and hazard state.
var floor_level: int = 0          # 0 ground floor, 1 upper floor
var stairs_order: int = -1        # -1 none, 0 go down, 1 go up
var blind_timer: float = 0.0      # dust from a hard hit blinds and suppresses
var trapped_timer: float = 0.0    # collapse trap remaining (seconds)
var trapped_total: float = 0.0
var trapped_kind: String = ""     # "crawl" (light wounds) or "bad" (badly wounded)
var stun_timer: float = 0.0       # short stun after blast/ram
var fleeing_fire: bool = false
var fire_damage_tick: float = 0.0

# Spotting and feedback.
var spot_us: float = 0.0
var spot_ins: float = 0.0
var last_seen_us: Vector2 = Vector2.ZERO
var last_seen_ins: Vector2 = Vector2.ZERO
var muzzle_timer: float = 0.0
var hit_flash: float = 0.0
var step_timer: float = 0.0
var walk_phase: float = 0.0
var action_anim_timer: float = 0.0

# Personal statistics.
var shots_fired: int = 0
var shots_hit: int = 0
var kills: int = 0
var wounds: int = 0
var cause_of_death: String = ""
var surrendered_at: float = -1.0
var downed_at: float = -1.0

func _arrive() -> void:
	moving = false
	has_move_target = false
	stuck_time = 0.0

## A man under a live player move order with ground still to make.
func is_pressing_on() -> bool:
	return order_from_player and has_move_target

func is_alive() -> bool:
	return alive

## A man held back off the map as a wave reserve (buffy, 3120). He is on the
## roster and alive, but he is not on the field until his wave lands, so every
## casualty, surrender, strength and end check skips him.
var wave_held: bool = false
## Where his wave enters the map, set when his squad goes into the reserve.
var wave_entry: Vector2 = Vector2.ZERO

## A man who can still move and fight. Wounded, surrendered, dead and held-back
## men cannot.
func is_effective() -> bool:
	return alive and not downed and not surrendered and not wave_held

## A man who can move and fire right now (not stunned, trapped or blinded into inaction).
func is_mobile() -> bool:
	return is_effective() and trapped_timer <= 0.0 and stun_timer <= 0.0

func is_blinded() -> bool:
	return blind_timer > 0.0

func is_trapped() -> bool:
	return trapped_timer > 0.0

func spot_timer(team: int) -> float:
	return spot_us if team == CF.Team.US else spot_ins

func set_spot_timer(team: int, value: float) -> void:
	if team == CF.Team.US:
		spot_us = value
	else:
		spot_ins = value

func display_name() -> String:
	return (rank + " " + name).strip_edges()

func short_name() -> String:
	var parts: PackedStringArray = name.split(" ")
	if parts.size() > 0:
		return (rank + " " + parts[parts.size() - 1]).strip_edges()
	return display_name()

func weapon_class() -> String:
	if not CFWeapons.has_weapon(weapon_id):
		return "rifle"
	return CFWeapons.weapon_class(weapon_id)

func can_fire() -> bool:
	if not is_effective():
		return false
	var w: Dictionary = CFWeapons.get_weapon(weapon_id)
	if bool(w.get("rockets", false)):
		return ammo_in_mag > 0
	return ammo_in_mag > 0 or ammo_reserve > 0

func is_at_weapon() -> bool:
	return CFWeapons.is_anti_vehicle(weapon_id)

func is_thrower() -> bool:
	return CFWeapons.is_throwable(weapon_id) or grenades_left > 0 or molotovs_left > 0

func has_throwables() -> bool:
	return grenades_left > 0 or molotovs_left > 0

func total_ammo() -> int:
	return ammo_in_mag + ammo_reserve

func full_ammo() -> int:
	return mag_size + reserve_max

func health_frac() -> float:
	return clampf(health / max_health, 0.0, 1.0)
