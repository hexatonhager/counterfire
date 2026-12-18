class_name CFVehicles
extends RefCounted
## Phase 3A vehicle roster. Each vehicle has its own weight, speed, armor,
## modules, weapons, crew and points cost. Armor values are damage multipliers
## for explosive hits; thresholds are the minimum bullet penetration needed to
## hurt the hull from that side.

const DATA: Dictionary = {
	"mbt": {
		"name": "M1A2 Warhorse", "short": "WARHORSE", "class": "mbt", "sprite": "mbt_vanguard",
		"cost": 900, "crew": 4, "armor_label": "Composite",
		"hp": 120.0, "max_speed": 86.0, "accel": 42.0, "brake": 85.0, "reverse_factor": 0.35,
		"hull_turn_rate": 1.05, "pivot_rate": 1.55, "turret_speed": 1.25, "radius": 24.0,
		"open_top": false, "light": false, "mass": 62.0,
		"armor": {"front": 0.66, "side": 0.96, "rear": 1.04, "top": 1.20},
		"threshold": {"front": 34.0, "side": 30.0, "rear": 26.0, "top": 22.0},
		"modules": {"tracks": 45.0, "engine": 40.0, "gun": 40.0, "optics": 25.0, "ammo_rack": 35.0},
		"brew_time": 1.8, "burn_dps": 7.0,
		"weapons": [
			{"slot": "main", "id": "cannon", "ammo": 12, "cooldown": 5.2, "aim_time": 1.0},
			{"slot": "coax", "id": "coax", "ammo": 350}
		]
	},
	"mrap": {
		"name": "Cougar MRAP", "short": "MRAP", "class": "mrap", "sprite": "mrap_cougar",
		"cost": 320, "crew": 3, "armor_label": "MRAP",
		"hp": 95.0, "max_speed": 118.0, "accel": 55.0, "brake": 96.0, "reverse_factor": 0.45,
		"hull_turn_rate": 1.35, "pivot_rate": 2.0, "turret_speed": 2.2, "radius": 20.0,
		"open_top": false, "light": false, "mass": 18.0,
		"armor": {"front": 0.32, "side": 0.55, "rear": 0.78, "top": 0.95},
		"threshold": {"front": 18.0, "side": 16.0, "rear": 14.0, "top": 10.0},
		"modules": {"tracks": 30.0, "engine": 30.0, "gun": 25.0, "optics": 18.0, "ammo_rack": 22.0},
		"brew_time": 1.2, "burn_dps": 5.0,
		"weapons": [{"slot": "main", "id": "vehicle_mg", "ammo": 200}]
	},
	"apc": {
		"name": "Mule APC", "short": "APC", "class": "apc", "sprite": "apc_mule",
		"cost": 480, "crew": 3, "armor_label": "Steel",
		"hp": 150.0, "max_speed": 92.0, "accel": 44.0, "brake": 88.0, "reverse_factor": 0.40,
		"hull_turn_rate": 1.2, "pivot_rate": 1.75, "turret_speed": 1.7, "radius": 23.0,
		"open_top": false, "light": false, "mass": 25.0,
		"armor": {"front": 0.42, "side": 0.68, "rear": 0.82, "top": 1.0},
		"threshold": {"front": 22.0, "side": 18.0, "rear": 15.0, "top": 12.0},
		"modules": {"tracks": 55.0, "engine": 45.0, "gun": 40.0, "optics": 24.0, "ammo_rack": 35.0},
		"brew_time": 1.5, "burn_dps": 6.0,
		"weapons": [{"slot": "main", "id": "autocannon", "ammo": 60}]
	},
	"armored_car": {
		"name": "Scout Armored Car", "short": "SCOUT", "class": "armored_car", "sprite": "armored_car_scout",
		"cost": 260, "crew": 3, "armor_label": "Light Steel",
		"hp": 78.0, "max_speed": 135.0, "accel": 62.0, "brake": 105.0, "reverse_factor": 0.50,
		"hull_turn_rate": 1.6, "pivot_rate": 2.25, "turret_speed": 2.6, "radius": 19.0,
		"open_top": false, "light": false, "mass": 8.0,
		"armor": {"front": 0.38, "side": 0.62, "rear": 0.90, "top": 1.05},
		"threshold": {"front": 12.0, "side": 10.0, "rear": 7.0, "top": 5.0},
		"modules": {"tracks": 26.0, "engine": 26.0, "gun": 24.0, "optics": 16.0, "ammo_rack": 20.0},
		"brew_time": 1.1, "burn_dps": 5.0,
		"weapons": [{"slot": "main", "id": "hmg", "ammo": 150}]
	},
	"technical_mg": {
		"name": "Pickup Technical (MG)", "short": "TECH-MG", "class": "technical", "sprite": "technical_mg",
		"cost": 90, "crew": 2, "armor_label": "Unarmored",
		"hp": 42.0, "max_speed": 140.0, "accel": 70.0, "brake": 110.0, "reverse_factor": 0.55,
		"hull_turn_rate": 1.9, "pivot_rate": 2.6, "turret_speed": 3.4, "radius": 17.0,
		"open_top": true, "light": true, "mass": 2.6,
		"armor": {"front": 1.0, "side": 1.0, "rear": 1.0, "top": 1.0},
		"threshold": {"front": 0.0, "side": 0.0, "rear": 0.0, "top": 0.0},
		"modules": {"tracks": 18.0, "engine": 18.0, "gun": 14.0, "optics": 12.0, "ammo_rack": 14.0},
		"brew_time": 0.9, "burn_dps": 6.0,
		"weapons": [{"slot": "main", "id": "vehicle_mg", "ammo": 160}]
	},
	"technical_rocket": {
		"name": "Pickup Technical (Rocket Pod)", "short": "TECH-RKT", "class": "technical", "sprite": "technical_rocket",
		"cost": 130, "crew": 2, "armor_label": "Unarmored",
		"hp": 42.0, "max_speed": 132.0, "accel": 66.0, "brake": 108.0, "reverse_factor": 0.55,
		"hull_turn_rate": 1.85, "pivot_rate": 2.5, "turret_speed": 3.0, "radius": 17.0,
		"open_top": true, "light": true, "mass": 3.0,
		"armor": {"front": 1.0, "side": 1.0, "rear": 1.0, "top": 1.0},
		"threshold": {"front": 0.0, "side": 0.0, "rear": 0.0, "top": 0.0},
		"modules": {"tracks": 18.0, "engine": 18.0, "gun": 15.0, "optics": 12.0, "ammo_rack": 16.0},
		"brew_time": 0.9, "burn_dps": 6.0,
		"weapons": [{"slot": "main", "id": "rocket_pod", "ammo": 8}]
	}
}

const ORDER: Array[String] = ["mbt", "mrap", "apc", "armored_car", "technical_mg", "technical_rocket"]

static func get_vehicle(kind: String) -> Dictionary:
	if DATA.has(kind):
		return DATA[kind]
	return DATA["mbt"]

static func has_kind(kind: String) -> bool:
	return DATA.has(kind)

static func ids() -> Array[String]:
	return ORDER.duplicate()

static func kind_for_sprite(sprite_id: String) -> String:
	for k in ORDER:
		if String(DATA[k]["sprite"]) == sprite_id:
			return k
	return ""

static func cost(kind: String) -> int:
	return int(get_vehicle(kind)["cost"])

static func name_for(kind: String) -> String:
	return String(get_vehicle(kind)["name"])

static func crew_for(kind: String) -> int:
	return int(get_vehicle(kind)["crew"])

static func is_open_top(kind: String) -> bool:
	return bool(get_vehicle(kind)["open_top"])

static func is_light(kind: String) -> bool:
	return bool(get_vehicle(kind)["light"])

static func main_weapon_id(kind: String) -> String:
	var ws: Array = get_vehicle(kind)["weapons"]
	if ws.size() > 0:
		return String((ws[0] as Dictionary)["id"])
	return ""
