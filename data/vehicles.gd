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
	},
	# ----------------------------------------------------- Soviet / Halberd (RU)
	"t72b3": {
		"name": "T-72B3", "short": "T-72B3", "class": "mbt", "sprite": "t72b3",
		"cost": 900, "crew": 3, "armor_label": "Composite",
		"hp": 115.0, "max_speed": 82.0, "accel": 40.0, "brake": 82.0, "reverse_factor": 0.35,
		"hull_turn_rate": 1.0, "pivot_rate": 1.5, "turret_speed": 1.2, "radius": 24.0,
		"open_top": false, "light": false, "mass": 46.0,
		"armor": {"front": 0.68, "side": 0.98, "rear": 1.06, "top": 1.22},
		"threshold": {"front": 33.0, "side": 29.0, "rear": 25.0, "top": 21.0},
		"modules": {"tracks": 45.0, "engine": 40.0, "gun": 40.0, "optics": 25.0, "ammo_rack": 30.0},
		"brew_time": 1.9, "burn_dps": 7.0,
		"weapons": [
			{"slot": "main", "id": "cannon", "ammo": 12, "cooldown": 5.2, "aim_time": 1.0},
			{"slot": "coax", "id": "coax", "ammo": 350}
		]
	},
	"tigr": {
		"name": "GAZ Tigr-M", "short": "TIGR", "class": "mrap", "sprite": "tigr",
		"cost": 320, "crew": 3, "armor_label": "MRAP",
		"hp": 88.0, "max_speed": 125.0, "accel": 60.0, "brake": 100.0, "reverse_factor": 0.48,
		"hull_turn_rate": 1.45, "pivot_rate": 2.1, "turret_speed": 2.4, "radius": 20.0,
		"open_top": false, "light": false, "mass": 15.0,
		"armor": {"front": 0.36, "side": 0.60, "rear": 0.82, "top": 0.98},
		"threshold": {"front": 17.0, "side": 15.0, "rear": 13.0, "top": 9.0},
		"modules": {"tracks": 30.0, "engine": 30.0, "gun": 25.0, "optics": 18.0, "ammo_rack": 22.0},
		"brew_time": 1.1, "burn_dps": 5.0,
		"weapons": [{"slot": "main", "id": "pkt", "ammo": 200}]
	},
	"btr82a": {
		"name": "BTR-82A", "short": "BTR-82A", "class": "armored_car", "sprite": "btr82a",
		"cost": 280, "crew": 3, "armor_label": "Light Steel",
		"hp": 92.0, "max_speed": 122.0, "accel": 56.0, "brake": 96.0, "reverse_factor": 0.46,
		"hull_turn_rate": 1.5, "pivot_rate": 2.1, "turret_speed": 2.4, "radius": 21.0,
		"open_top": false, "light": false, "mass": 16.0,
		"armor": {"front": 0.40, "side": 0.64, "rear": 0.92, "top": 1.05},
		"threshold": {"front": 15.0, "side": 12.0, "rear": 9.0, "top": 6.0},
		"modules": {"tracks": 28.0, "engine": 28.0, "gun": 24.0, "optics": 16.0, "ammo_rack": 20.0},
		"brew_time": 1.2, "burn_dps": 5.0,
		"weapons": [{"slot": "main", "id": "autocannon", "ammo": 60}]
	},
	# ------------------------------------------------------------- China (PLA)
	"ztz99a": {
		"name": "ZTZ-99A", "short": "ZTZ-99A", "class": "mbt", "sprite": "ztz99a",
		"cost": 900, "crew": 3, "armor_label": "Composite",
		"hp": 118.0, "max_speed": 86.0, "accel": 42.0, "brake": 85.0, "reverse_factor": 0.36,
		"hull_turn_rate": 1.02, "pivot_rate": 1.52, "turret_speed": 1.22, "radius": 24.0,
		"open_top": false, "light": false, "mass": 58.0,
		"armor": {"front": 0.66, "side": 0.96, "rear": 1.05, "top": 1.20},
		"threshold": {"front": 34.0, "side": 30.0, "rear": 26.0, "top": 22.0},
		"modules": {"tracks": 45.0, "engine": 40.0, "gun": 40.0, "optics": 25.0, "ammo_rack": 32.0},
		"brew_time": 1.8, "burn_dps": 7.0,
		"weapons": [
			{"slot": "main", "id": "cannon", "ammo": 12, "cooldown": 5.2, "aim_time": 1.0},
			{"slot": "coax", "id": "coax", "ammo": 350}
		]
	},
	"mengshi": {
		"name": "Dongfeng Mengshi", "short": "MENGSHI", "class": "mrap", "sprite": "mengshi",
		"cost": 320, "crew": 3, "armor_label": "MRAP",
		"hp": 94.0, "max_speed": 120.0, "accel": 56.0, "brake": 96.0, "reverse_factor": 0.46,
		"hull_turn_rate": 1.38, "pivot_rate": 2.0, "turret_speed": 2.25, "radius": 20.0,
		"open_top": false, "light": false, "mass": 14.0,
		"armor": {"front": 0.33, "side": 0.56, "rear": 0.79, "top": 0.96},
		"threshold": {"front": 17.5, "side": 15.5, "rear": 13.5, "top": 10.0},
		"modules": {"tracks": 30.0, "engine": 30.0, "gun": 25.0, "optics": 18.0, "ammo_rack": 22.0},
		"brew_time": 1.15, "burn_dps": 5.0,
		"weapons": [{"slot": "main", "id": "qjc88", "ammo": 180}]
	},
	"zbl08": {
		"name": "ZBL-08", "short": "ZBL-08", "class": "armored_car", "sprite": "zbl08",
		"cost": 270, "crew": 3, "armor_label": "Light Steel",
		"hp": 86.0, "max_speed": 128.0, "accel": 58.0, "brake": 100.0, "reverse_factor": 0.48,
		"hull_turn_rate": 1.55, "pivot_rate": 2.2, "turret_speed": 2.5, "radius": 20.0,
		"open_top": false, "light": false, "mass": 21.0,
		"armor": {"front": 0.39, "side": 0.63, "rear": 0.90, "top": 1.04},
		"threshold": {"front": 14.0, "side": 11.0, "rear": 8.0, "top": 6.0},
		"modules": {"tracks": 27.0, "engine": 27.0, "gun": 24.0, "optics": 16.0, "ammo_rack": 20.0},
		"brew_time": 1.15, "burn_dps": 5.0,
		"weapons": [{"slot": "main", "id": "autocannon", "ammo": 80}]
	},
	# ------------------------------------------------------------- NATO (EU kit)
	"leopard2a7": {
		"name": "Leopard 2A7", "short": "LEOPARD 2", "class": "mbt", "sprite": "leopard2a7",
		"cost": 900, "crew": 4, "armor_label": "Composite",
		"hp": 122.0, "max_speed": 84.0, "accel": 41.0, "brake": 84.0, "reverse_factor": 0.36,
		"hull_turn_rate": 1.04, "pivot_rate": 1.55, "turret_speed": 1.25, "radius": 24.0,
		"open_top": false, "light": false, "mass": 64.0,
		"armor": {"front": 0.64, "side": 0.94, "rear": 1.04, "top": 1.20},
		"threshold": {"front": 35.0, "side": 31.0, "rear": 27.0, "top": 22.0},
		"modules": {"tracks": 46.0, "engine": 40.0, "gun": 40.0, "optics": 25.0, "ammo_rack": 34.0},
		"brew_time": 1.8, "burn_dps": 7.0,
		"weapons": [
			{"slot": "main", "id": "cannon", "ammo": 12, "cooldown": 5.2, "aim_time": 1.0},
			{"slot": "coax", "id": "coax", "ammo": 350}
		]
	},
	"dingo": {
		"name": "ATF Dingo 1", "short": "DINGO", "class": "mrap", "sprite": "dingo",
		"cost": 320, "crew": 3, "armor_label": "MRAP",
		"hp": 96.0, "max_speed": 116.0, "accel": 54.0, "brake": 95.0, "reverse_factor": 0.45,
		"hull_turn_rate": 1.36, "pivot_rate": 2.0, "turret_speed": 2.2, "radius": 20.0,
		"open_top": false, "light": false, "mass": 13.0,
		"armor": {"front": 0.32, "side": 0.55, "rear": 0.78, "top": 0.95},
		"threshold": {"front": 18.0, "side": 16.0, "rear": 14.0, "top": 10.0},
		"modules": {"tracks": 30.0, "engine": 30.0, "gun": 25.0, "optics": 18.0, "ammo_rack": 22.0},
		"brew_time": 1.2, "burn_dps": 5.0,
		"weapons": [{"slot": "main", "id": "fnmag", "ammo": 200}]
	},
	"amx10rc": {
		"name": "AMX-10RC", "short": "AMX-10RC", "class": "armored_car", "sprite": "amx10rc",
		"cost": 275, "crew": 3, "armor_label": "Light Steel",
		"hp": 84.0, "max_speed": 130.0, "accel": 60.0, "brake": 102.0, "reverse_factor": 0.48,
		"hull_turn_rate": 1.55, "pivot_rate": 2.2, "turret_speed": 2.5, "radius": 20.0,
		"open_top": false, "light": false, "mass": 16.0,
		"armor": {"front": 0.38, "side": 0.62, "rear": 0.90, "top": 1.05},
		"threshold": {"front": 13.0, "side": 11.0, "rear": 8.0, "top": 6.0},
		"modules": {"tracks": 26.0, "engine": 26.0, "gun": 24.0, "optics": 16.0, "ammo_rack": 20.0},
		"brew_time": 1.1, "burn_dps": 5.0,
		"weapons": [{"slot": "main", "id": "autocannon", "ammo": 70}]
	}
}

## The six Phase 3A vehicle classes. The pin test reads this list, so the
## modern faction kinds live in MODERN_KINDS and in DATA only.
const ORDER: Array[String] = ["mbt", "mrap", "apc", "armored_car", "technical_mg", "technical_rocket"]
const MODERN_KINDS: Array[String] = ["t72b3", "tigr", "btr82a", "ztz99a", "mengshi", "zbl08", "leopard2a7", "dingo", "amx10rc"]

## Vehicle kinds added for the modern factions, mapped from the base class the
## map spawner and the picker ask for.
const FACTION_VEHICLE: Dictionary = {
	"soviet": {"mbt": "t72b3", "mrap": "tigr", "light": "btr82a", "armored_car": "btr82a", "apc": "btr82a"},
	"halberd": {"mbt": "t72b3", "mrap": "tigr", "light": "btr82a", "armored_car": "btr82a", "apc": "btr82a"},
	"china": {"mbt": "ztz99a", "mrap": "mengshi", "light": "zbl08", "armored_car": "zbl08", "apc": "zbl08"},
	"nato": {"mbt": "leopard2a7", "mrap": "dingo", "light": "amx10rc", "armored_car": "amx10rc", "apc": "amx10rc"},
}

## Map a base vehicle class (mbt, mrap, armored_car) to the modern faction's
## own vehicle kind. US, INS and every other faction keep the base kind.
static func faction_kind(base_kind: String, faction_id: String) -> String:
	if FACTION_VEHICLE.has(faction_id):
		return String((FACTION_VEHICLE[faction_id] as Dictionary).get(base_kind, base_kind))
	return base_kind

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
	for k in MODERN_KINDS:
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
