class_name CFVehicle
extends RefCounted
## A ground vehicle from the Phase 3A roster. Defaults are the Phase 0 main
## battle tank so old tests that instantiate CFVehicle.new() stay valid.

var kind: String = "mbt"
var id: int = 0
var team: int = CF.Team.US
var unit_id: int = CF.UNIT_WARHORSE
var name: String = "Warhorse"
var pos: Vector2 = Vector2.ZERO
var hull_facing: float = 0.0
var turret_facing: float = 0.0
var final_facing: float = 0.0
var speed: float = 0.0
var max_speed: float = 86.0
var accel: float = 42.0
var brake: float = 85.0
var reverse_factor: float = 0.35
var hull_turn_rate: float = 1.05
var pivot_rate: float = 1.55
var turret_speed: float = 1.25
var hp: float = 120.0
var max_hp: float = 120.0
var alive: bool = true
var radius: float = 24.0
var open_top: bool = false
var light: bool = false
var mass: float = 62.0
var cost: int = 900
var crew_max: int = 4
var crew_alive: int = 4
var armor_label: String = "Composite"

# Physics feel: gears, revs, pivot, steering, terrain feedback.
var gear: int = 1
var rpm: float = 0.18
var engine_load: float = 0.0
var pivoting: bool = false
var braking_turn: bool = false
var reverse_mode: bool = false
var one_track_stopped: bool = false
var steering: float = 0.0
var jolt_timer: float = 0.0
var jolt_count: int = 0
var dust_timer: float = 0.0
var exhaust_timer: float = 0.0
var engine_event_timer: float = 0.0
var engine_sound_running: bool = false

# Directional armor and modules.
var armor: Dictionary = {"front": 0.66, "side": 0.96, "rear": 1.04, "top": 1.20}
var threshold: Dictionary = {"front": 34.0, "side": 30.0, "rear": 26.0, "top": 22.0}
var mod_hp: Dictionary = {"tracks": 45.0, "engine": 40.0, "gun": 40.0, "optics": 25.0, "ammo_rack": 35.0}
var mod_max: Dictionary = {"tracks": 45.0, "engine": 40.0, "gun": 40.0, "optics": 25.0, "ammo_rack": 35.0}
var brew_time_max: float = 1.8
var burn_dps: float = 7.0
var brew_timer: float = -1.0
var burning: bool = false
var module_flash: String = ""
var module_flash_timer: float = 0.0

# Movement orders.
var move_target: Vector2 = Vector2.ZERO
var has_move_target: bool = false
var path: PackedVector2Array = PackedVector2Array()
var path_index: int = 0
var stuck_time: float = 0.0
var crushing_timer: float = 0.0
var ram_timer: float = 0.0
var ram_part_id: int = -1
var slow_terrain: bool = false
var mine_reroute_cd: float = 0.0
var last_rammed_part: int = -1

# Weapons.
var main_weapon_id: String = "cannon"
var has_coax: bool = true
var cannon_cooldown: float = 0.0
var cannon_align_timer: float = 0.0
var cannon_ammo: int = 12
var cannon_ammo_max: int = 12
var coax_ammo: int = 350
var coax_ammo_max: int = 350
## Area suppression burst: coax rounds fired at a remembered contact point, not a man.
var coax_area: bool = false
var coax_area_pos: Vector2 = Vector2.ZERO
var main_ammo: int = 12
var main_ammo_max: int = 12
var main_ammo_events: int = 0
var coax_cooldown: float = 0.0
var coax_burst_left: int = 0
var coax_burst_timer: float = 0.0
var coax_target_id: int = -1
var auto_target_id: int = -1
var manual_fire_active: bool = false
var manual_fire_target: Vector2 = Vector2.ZERO
var aim_point: Vector2 = Vector2.ZERO
var has_aim_target: bool = false
var target_retarget_timer: float = 0.0
var fire_serial: int = 0
var burst_left: int = 0
var burst_timer: float = 0.0
var main_target_vehicle_id: int = -1

# Spotting and feedback.
var spot_us: float = 0.0
var spot_ins: float = 0.0
var last_seen_us: Vector2 = Vector2.ZERO
var last_seen_ins: Vector2 = Vector2.ZERO
var hit_flash: float = 0.0
var muzzle_timer: float = 0.0
var track_timer: float = 0.0
var smoke_timer: float = 0.0
var last_hit_side: String = ""
var fires_fired: int = 0
var fires_hit: int = 0
var kills: int = 0

func apply_kind(kind_id: String) -> void:
	var spec: Dictionary = CFVehicles.get_vehicle(kind_id)
	kind = kind_id
	name = String(spec["name"])
	max_speed = float(spec["max_speed"])
	accel = float(spec["accel"])
	brake = float(spec["brake"])
	reverse_factor = float(spec["reverse_factor"])
	hull_turn_rate = float(spec["hull_turn_rate"])
	pivot_rate = float(spec["pivot_rate"])
	turret_speed = float(spec["turret_speed"])
	radius = float(spec["radius"])
	max_hp = float(spec["hp"])
	hp = max_hp
	open_top = bool(spec["open_top"])
	light = bool(spec["light"])
	mass = float(spec["mass"])
	cost = int(spec["cost"])
	crew_max = int(spec["crew"])
	crew_alive = crew_max
	armor_label = String(spec["armor_label"])
	armor = (spec["armor"] as Dictionary).duplicate()
	threshold = (spec["threshold"] as Dictionary).duplicate()
	mod_hp = (spec["modules"] as Dictionary).duplicate()
	mod_max = (spec["modules"] as Dictionary).duplicate()
	brew_time_max = float(spec["brew_time"])
	burn_dps = float(spec["burn_dps"])
	var ws: Array = spec["weapons"]
	main_weapon_id = String((ws[0] as Dictionary)["id"])
	has_coax = ws.size() > 1
	main_ammo_max = int((ws[0] as Dictionary).get("ammo", 0))
	main_ammo = main_ammo_max
	if has_coax:
		coax_ammo_max = int((ws[1] as Dictionary).get("ammo", 350))
		coax_ammo = coax_ammo_max
	else:
		coax_ammo_max = 0
		coax_ammo = 0
	cannon_ammo_max = main_ammo_max
	cannon_ammo = main_ammo
	# Turret on open-top and light vehicles is the pintle weapon mount.
	turret_facing = hull_facing

func is_alive() -> bool:
	return alive

func spot_timer(team: int) -> float:
	return spot_us if team == CF.Team.US else spot_ins

func set_spot_timer(team: int, value: float) -> void:
	if team == CF.Team.US:
		spot_us = value
	else:
		spot_ins = value

func module_frac(mod: String) -> float:
	var mx: float = float(mod_max.get(mod, 1.0))
	if mx <= 0.0:
		return 0.0
	return clampf(float(mod_hp.get(mod, 0.0)) / mx, 0.0, 1.0)

func module_dead(mod: String) -> bool:
	return float(mod_hp.get(mod, 0.0)) <= 0.0

func is_immobilized() -> bool:
	return module_dead("tracks") or module_dead("engine")

func optics_lost() -> bool:
	return module_dead("optics")

func gun_lost() -> bool:
	return module_dead("gun")

func ammo_rack_dead() -> bool:
	return module_dead("ammo_rack")

func track_damaged() -> bool:
	return not module_dead("tracks") and module_frac("tracks") <= 0.5

func optics_spot_factor() -> float:
	return 0.25 if optics_lost() else 1.0

func optics_spread_factor() -> float:
	return 2.2 if optics_lost() else 1.0

func armor_side(incoming_dir: Vector2) -> String:
	var rel: float = absf(CF.angle_diff(incoming_dir.angle(), hull_facing))
	if rel > 2.15:
		return "front"
	if rel < 0.95:
		return "rear"
	return "side"

func armor_mult(side: String) -> float:
	return float(armor.get(side, 1.0))

func armor_threshold(side: String) -> float:
	return float(threshold.get(side, 0.0))

func state_name() -> String:
	if not alive or hp <= 0.0:
		return "wreck"
	if hp <= max_hp * 0.55:
		return "damaged"
	return "intact"

func gear_label() -> String:
	if is_immobilized():
		return "N"
	if gear < 0:
		return "R"
	if speed < 2.0 and not has_move_target:
		return "N"
	return str(clampi(gear, 1, 5))

func gear_and_revs() -> String:
	return "G%s %d%%" % [gear_label(), int(round(rpm * 100.0))]

func ammo_label() -> String:
	if main_weapon_id == "cannon":
		return "CANNON %d/%d  COAX %d" % [cannon_ammo, cannon_ammo_max, coax_ammo]
	return "%s %d/%d" % [CFWeapons.get_weapon(main_weapon_id)["short"], main_ammo, main_ammo_max]

func status_markers() -> Array[String]:
	var out: Array[String] = []
	if not alive:
		return ["WRECK"]
	if is_immobilized():
		out.append("IMMOBILIZED")
	if one_track_stopped and not module_dead("tracks"):
		out.append("TRACK PIVOT")
	if optics_lost():
		out.append("OPTICS LOST")
	if gun_lost():
		out.append("GUN OUT")
	if ammo_rack_dead() or brewing():
		out.append("AMMO RACK FIRE")
	if burning:
		out.append("BURNING")
	return out

func brewing() -> bool:
	return brew_timer >= 0.0

func module_status_text() -> String:
	return "TRK %d%% ENG %d%% GUN %d%% OPT %d%% AMMO %d%%" % [
		int(round(module_frac("tracks") * 100.0)),
		int(round(module_frac("engine") * 100.0)),
		int(round(module_frac("gun") * 100.0)),
		int(round(module_frac("optics") * 100.0)),
		int(round(module_frac("ammo_rack") * 100.0))
	]

func main_weapon_def() -> Dictionary:
	return CFWeapons.get_weapon(main_weapon_id)
