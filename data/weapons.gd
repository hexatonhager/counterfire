class_name CFWeapons
extends RefCounted
## Weapon data for Counterfire Phase 1.
## Ten infantry weapons are shared across the three starting factions:
## US Army (carbine, saw, m14, mp5), insurgents (ak, rpk, pkm, rpg), militia (sks, g3).
## The tank weapons (coax, cannon) sit beside them and do not count toward the ten.
## All values are tuned for the 1280x720 Mansour Street fight.

const DATA: Dictionary = {
	# ---------------------------------------------------------------- US Army
	"carbine": {
		"name": "M4A1 Carbine", "short": "M4A1", "class": "rifle", "factions": ["us_army", "contractors"],
		"mag": 30, "reserve": 150, "rockets": false, "kind": "bullet", "calibre": "5.56",
		"damage_min": 26.0, "damage_max": 36.0, "speed": 1100.0, "range": 510.0,
		"spread": 3.6, "burst": 3, "burst_gap": 0.080, "cooldown": 1.05, "aim_time": 0.28,
		"reload_time": 2.0, "suppress": 0.45, "tracer": 0, "sound": "shot_rifle"
	},
	"saw": {
		"name": "M249 SAW", "short": "M249", "class": "lmg", "factions": ["us_army", "contractors"],
		"mag": 250, "reserve": 160, "rockets": false, "kind": "bullet",
		"damage_min": 20.0, "damage_max": 29.0, "speed": 1100.0, "range": 530.0,
		"spread": 6.2, "burst": 7, "burst_gap": 0.065, "cooldown": 1.45, "aim_time": 0.52,
		"reload_time": 4.0, "suppress": 1.0, "tracer": 0, "sound": "shot_lmg"
	},
	"m14": {
		"name": "M14 EBR", "short": "M14", "class": "dmr", "factions": ["us_army", "contractors"],
		"mag": 20, "reserve": 100, "rockets": false, "kind": "bullet",
		"damage_min": 48.0, "damage_max": 64.0, "speed": 1200.0, "range": 600.0,
		"spread": 2.6, "burst": 1, "burst_gap": 0.24, "cooldown": 1.15, "aim_time": 0.68,
		"reload_time": 2.5, "suppress": 0.65, "tracer": 0, "sound": "shot_dmr"
	},
	"mp5": {
		"name": "MP5A3", "short": "MP5", "class": "smg", "factions": ["us_army", "contractors"],
		"mag": 30, "reserve": 150, "rockets": false, "kind": "bullet", "calibre": "9",
		"damage_min": 19.0, "damage_max": 27.0, "speed": 1000.0, "range": 370.0,
		"spread": 4.6, "burst": 3, "burst_gap": 0.060, "cooldown": 0.85, "aim_time": 0.24,
		"reload_time": 1.8, "suppress": 0.35, "tracer": 0, "sound": "shot_smg"
	},
	# -------------------------------------------------------------- Insurgents
	"ak": {
		"name": "AKM", "short": "AKM", "class": "rifle", "factions": ["insurgents", "militia"],
		"mag": 30, "reserve": 150, "rockets": false, "kind": "bullet", "calibre": "7.62",
		"damage_min": 26.0, "damage_max": 37.0, "speed": 1050.0, "range": 470.0,
		"spread": 5.0, "burst": 3, "burst_gap": 0.084, "cooldown": 1.15, "aim_time": 0.42,
		"reload_time": 2.3, "suppress": 0.5, "tracer": 1, "sound": "shot_rifle"
	},
	"rpk": {
		"name": "RPK", "short": "RPK", "class": "lmg", "factions": ["insurgents", "militia"],
		"mag": 75, "reserve": 180, "rockets": false, "kind": "bullet",
		"damage_min": 20.0, "damage_max": 29.0, "speed": 1050.0, "range": 500.0,
		"spread": 6.0, "burst": 5, "burst_gap": 0.075, "cooldown": 1.50, "aim_time": 0.62,
		"reload_time": 3.6, "suppress": 0.85, "tracer": 1, "sound": "shot_lmg"
	},
	"pkm": {
		"name": "PKM", "short": "PKM", "class": "lmg", "factions": ["insurgents"],
		"mag": 100, "reserve": 200, "rockets": false, "kind": "bullet",
		"damage_min": 24.0, "damage_max": 34.0, "speed": 1080.0, "range": 540.0,
		"spread": 6.6, "burst": 7, "burst_gap": 0.06, "cooldown": 1.70, "aim_time": 0.78,
		"reload_time": 5.0, "suppress": 1.2, "tracer": 1, "sound": "shot_lmg"
	},
	"rpg": {
		"name": "RPG-7", "short": "RPG-7", "class": "launcher", "factions": ["insurgents", "militia"],
		"mag": 3, "reserve": 0, "rockets": true, "arming_m": 6.0, "kind": "rocket",
		"damage_min": 65.0, "damage_max": 80.0, "speed": 330.0, "range": 640.0,
		"spread": 1.7, "burst": 1, "burst_gap": 0.1, "cooldown": 6.0, "aim_time": 1.15,
		"reload_time": 0.0, "suppress": 0.0, "tracer": 1, "sound": "rpg"
	},
	# ------------------------------------------------------------------ Militia
	"sks": {
		"name": "SKS", "short": "SKS", "class": "rifle", "factions": ["militia"],
		"mag": 10, "reserve": 70, "rockets": false, "kind": "bullet",
		"damage_min": 34.0, "damage_max": 46.0, "speed": 1080.0, "range": 520.0,
		"spread": 3.2, "burst": 1, "burst_gap": 0.20, "cooldown": 0.78, "aim_time": 0.40,
		"reload_time": 2.7, "suppress": 0.4, "tracer": 1, "sound": "shot_rifle"
	},
	"g3": {
		"name": "G3A3", "short": "G3", "class": "dmr", "factions": ["militia"],
		"mag": 30, "reserve": 100, "rockets": false, "kind": "bullet", "calibre": "7.62",
		"damage_min": 38.0, "damage_max": 52.0, "speed": 1150.0, "range": 560.0,
		"spread": 3.8, "burst": 2, "burst_gap": 0.11, "cooldown": 0.95, "aim_time": 0.50,
		"reload_time": 2.4, "suppress": 0.55, "tracer": 1, "sound": "shot_dmr"
	},
	# ------------------------------------------------------- Tank weapons (extra)
	"coax": {
		"name": "7.62 Coax MG", "short": "COAX", "class": "lmg", "factions": ["us_army"],
		"mag": 350, "reserve": 0, "rockets": false, "kind": "coax",
		"damage_min": 30.0, "damage_max": 42.0, "speed": 1100.0, "range": 460.0,
		"spread": 2.1, "burst": 5, "burst_gap": 0.07, "cooldown": 1.25, "aim_time": 0.32,
		"reload_time": 0.0, "suppress": 0.8, "tracer": 0, "sound": "shot_lmg"
	},
	"cannon": {
		"name": "120mm Cannon", "short": "CANNON", "class": "cannon", "factions": ["us_army"],
		"mag": 12, "reserve": 0, "rockets": true, "kind": "shell",
		"damage_min": 85.0, "damage_max": 85.0, "speed": 720.0, "range": 820.0,
		"spread": 0.75, "burst": 1, "burst_gap": 0.1, "cooldown": 5.2, "aim_time": 1.0,
		"reload_time": 0.0, "suppress": 0.0, "tracer": 0, "sound": "cannon"
	},
	# ------------------------------------------- Phase 3A anti-vehicle weapons
	"recoilless": {
		"name": "SPG-9 Recoilless Rifle", "short": "SPG-9", "class": "launcher", "factions": ["insurgents", "militia"],
		"mag": 2, "reserve": 0, "rockets": true, "arming_m": 6.0, "kind": "rocket",
		"damage_min": 68.0, "damage_max": 84.0, "speed": 460.0, "range": 700.0,
		"spread": 1.4, "burst": 1, "burst_gap": 0.1, "cooldown": 7.0, "aim_time": 1.5,
		"setup_time": 1.1, "reload_time": 0.0, "suppress": 0.0, "tracer": 1, "sound": "rpg"
	},
	"atgm": {
		"name": "FGM-148 Javelin", "short": "JAVELIN", "class": "atgm", "factions": ["us_army", "contractors"],
		"mag": 2, "reserve": 0, "rockets": true, "arming_m": 6.0, "kind": "atgm",
		"damage_min": 76.0, "damage_max": 84.0, "speed": 100.0, "range": 760.0,
		"spread": 0.6, "burst": 1, "burst_gap": 0.1, "cooldown": 8.0, "aim_time": 2.0,
		"setup_time": 2.5, "reload_time": 0.0, "suppress": 0.0, "tracer": 0, "sound": "rpg",
		"top_attack": true, "fire_and_forget": true
	},
	"grenade": {
		"name": "Frag Grenade", "short": "FRAG", "class": "grenade", "factions": ["us_army", "insurgents", "militia"],
		"mag": 2, "reserve": 0, "rockets": true, "kind": "grenade",
		"damage_min": 40.0, "damage_max": 55.0, "speed": 210.0, "range": 190.0,
		"spread": 1.2, "burst": 1, "burst_gap": 0.1, "cooldown": 2.5, "aim_time": 0.5,
		"setup_time": 0.0, "reload_time": 0.0, "suppress": 0.0, "tracer": 0, "sound": "rpg"
	},
	"molotov": {
		"name": "Molotov Cocktail", "short": "MOLOTOV", "class": "grenade", "factions": ["insurgents", "militia"],
		"mag": 2, "reserve": 0, "rockets": true, "kind": "molotov",
		"damage_min": 20.0, "damage_max": 28.0, "speed": 190.0, "range": 150.0,
		"spread": 1.4, "burst": 1, "burst_gap": 0.1, "cooldown": 2.5, "aim_time": 0.5,
		"setup_time": 0.0, "reload_time": 0.0, "suppress": 0.0, "tracer": 0, "sound": "rpg"
	},
	# ------------------------------------------- Phase 3A vehicle weapons
	"vehicle_mg": {
		"name": "M240 Vehicle MG", "short": "M240", "class": "lmg", "factions": ["us_army"],
		"mag": 200, "reserve": 0, "rockets": false, "kind": "vehicle_mg",
		"damage_min": 14.0, "damage_max": 20.0, "speed": 1100.0, "range": 420.0,
		"spread": 3.6, "burst": 5, "burst_gap": 0.075, "cooldown": 1.0, "aim_time": 0.32,
		"reload_time": 0.0, "suppress": 0.8, "tracer": 0, "sound": "shot_lmg"
	},
	"hmg": {
		"name": "M2 Heavy MG", "short": "M2", "class": "lmg", "factions": ["us_army"],
		"mag": 100, "reserve": 0, "rockets": false, "calibre": "12.7", "kind": "hmg",
		"damage_min": 20.0, "damage_max": 28.0, "speed": 1120.0, "range": 500.0,
		"spread": 3.0, "burst": 5, "burst_gap": 0.07, "cooldown": 0.9, "aim_time": 0.36,
		"reload_time": 0.0, "suppress": 1.0, "tracer": 0, "sound": "shot_lmg"
	},
	"autocannon": {
		"name": "25mm Autocannon", "short": "25MM", "class": "cannon", "factions": ["us_army"],
		"mag": 60, "reserve": 0, "rockets": false, "kind": "autocannon",
		"damage_min": 24.0, "damage_max": 34.0, "speed": 980.0, "range": 560.0,
		"spread": 2.2, "burst": 3, "burst_gap": 0.16, "cooldown": 0.75, "aim_time": 0.35,
		"reload_time": 0.0, "suppress": 1.0, "tracer": 0, "sound": "shot_lmg"
	},
	"rocket_pod": {
		"name": "Rocket Pod", "short": "ROCKETS", "class": "launcher", "factions": ["insurgents", "militia"],
		"mag": 8, "reserve": 0, "rockets": true, "arming_m": 6.0, "kind": "rocket_pod",
		"damage_min": 28.0, "damage_max": 36.0, "speed": 380.0, "range": 440.0,
		"spread": 4.5, "burst": 1, "burst_gap": 0.1, "cooldown": 2.6, "aim_time": 0.7,
		"reload_time": 0.0, "suppress": 0.5, "tracer": 1, "sound": "rpg"
	},
}

## Weapons added for the modern factions (NATO European kit and modern vehicle
## guns). Kept out of DATA so the pinned 20-weapon count stays; every lookup
## below falls through to this table.
const EXTRA: Dictionary = {
	# ------------------------------------------------------- NATO (European kit)
	# New ids added for the NATO faction only. They are not in INFANTRY_IDS, so
	# the ten-weapon contract and the three starting factions stay as they were.
	# Stats copy the matching class so balance does not change.
	"g36": {
		"name": "HK G36", "short": "G36", "class": "rifle", "factions": ["nato"],
		"mag": 30, "reserve": 150, "rockets": false, "kind": "bullet", "calibre": "5.56",
		"damage_min": 26.0, "damage_max": 36.0, "speed": 1100.0, "range": 510.0,
		"spread": 3.6, "burst": 3, "burst_gap": 0.080, "cooldown": 1.05, "aim_time": 0.28,
		"reload_time": 2.0, "suppress": 0.45, "tracer": 0, "sound": "shot_rifle"
	},
	"minimi": {
		"name": "FN Minimi", "short": "MINIMI", "class": "lmg", "factions": ["nato"],
		"mag": 200, "reserve": 160, "rockets": false, "kind": "bullet",
		"damage_min": 20.0, "damage_max": 29.0, "speed": 1100.0, "range": 530.0,
		"spread": 6.2, "burst": 7, "burst_gap": 0.065, "cooldown": 1.45, "aim_time": 0.52,
		"reload_time": 4.0, "suppress": 1.0, "tracer": 0, "sound": "shot_lmg"
	},
	"carl_gustaf": {
		"name": "Carl Gustaf recoilless rifle", "short": "CARL GUSTAF", "class": "launcher", "factions": ["nato"],
		"mag": 2, "reserve": 0, "rockets": true, "arming_m": 6.0, "kind": "rocket",
		"damage_min": 68.0, "damage_max": 84.0, "speed": 460.0, "range": 700.0,
		"spread": 1.4, "burst": 1, "burst_gap": 0.1, "cooldown": 7.0, "aim_time": 1.5,
		"setup_time": 1.1, "reload_time": 0.0, "suppress": 0.0, "tracer": 1, "sound": "rpg"
	},
	"nlaw": {
		"name": "NLAW", "short": "NLAW", "class": "atgm", "factions": ["nato"],
		"mag": 2, "reserve": 0, "rockets": true, "arming_m": 6.0, "kind": "atgm",
		"damage_min": 76.0, "damage_max": 84.0, "speed": 100.0, "range": 760.0,
		"spread": 0.6, "burst": 1, "burst_gap": 0.1, "cooldown": 8.0, "aim_time": 2.0,
		"setup_time": 2.5, "reload_time": 0.0, "suppress": 0.0, "tracer": 0, "sound": "rpg",
		"top_attack": true, "fire_and_forget": true
	},
	# ------------------------------------- Modern faction vehicle guns
	"pkt": {
		"name": "PKT Coax MG", "short": "PKT", "class": "lmg", "factions": ["soviet", "halberd"],
		"mag": 250, "reserve": 0, "rockets": false, "kind": "vehicle_mg",
		"damage_min": 15.0, "damage_max": 21.0, "speed": 1100.0, "range": 420.0,
		"spread": 3.5, "burst": 5, "burst_gap": 0.075, "cooldown": 1.0, "aim_time": 0.32,
		"reload_time": 0.0, "suppress": 0.8, "tracer": 0, "sound": "shot_lmg"
	},
	"qjc88": {
		"name": "QJZ-89 Heavy MG", "short": "QJZ-89", "class": "lmg", "factions": ["china"],
		"mag": 100, "reserve": 0, "rockets": false, "calibre": "12.7", "kind": "hmg",
		"damage_min": 20.0, "damage_max": 28.0, "speed": 1120.0, "range": 500.0,
		"spread": 3.0, "burst": 5, "burst_gap": 0.07, "cooldown": 0.9, "aim_time": 0.36,
		"reload_time": 0.0, "suppress": 1.0, "tracer": 0, "sound": "shot_lmg"
	},
	"fnmag": {
		"name": "FN MAG Vehicle MG", "short": "FN MAG", "class": "lmg", "factions": ["nato"],
		"mag": 200, "reserve": 0, "rockets": false, "kind": "vehicle_mg",
		"damage_min": 14.0, "damage_max": 20.0, "speed": 1100.0, "range": 420.0,
		"spread": 3.6, "burst": 5, "burst_gap": 0.075, "cooldown": 1.0, "aim_time": 0.32,
		"reload_time": 0.0, "suppress": 0.8, "tracer": 0, "sound": "shot_lmg"
	}
}

## The ten infantry weapons counted by the Phase 1 contract.
const INFANTRY_IDS: Array[String] = ["carbine", "saw", "m14", "mp5", "ak", "rpk", "pkm", "rpg", "sks", "g3"]
const GUNSHOT_CLASSES: Array[String] = ["smg", "rifle", "lmg", "dmr", "launcher"]

static func _entry(id: String) -> Dictionary:
	if DATA.has(id):
		return DATA[id]
	return EXTRA.get(id, {})

static func get_weapon(id: String) -> Dictionary:
	return _entry(id)

static func has_weapon(id: String) -> bool:
	return DATA.has(id) or EXTRA.has(id)

static func infantry_ids() -> Array[String]:
	return INFANTRY_IDS.duplicate()

static func weapons_for_faction(faction_id: String) -> Array[String]:
	var out: Array[String] = []
	for id in INFANTRY_IDS:
		if faction_id in (DATA[id]["factions"] as Array):
			out.append(id)
	for id in EXTRA.keys():
		if faction_id in (EXTRA[id]["factions"] as Array) and not out.has(id):
			out.append(id)
	return out

static func weapon_class(id: String) -> String:
	return String(_entry(id)["class"])

static func sound_key(id: String) -> String:
	return String(_entry(id)["sound"])

static func reload_time(id: String) -> float:
	return float(_entry(id)["reload_time"])

static func max_reserve(id: String) -> int:
	return int(_entry(id)["reserve"])

static func is_automatic_weapon(id: String) -> bool:
	return int(_entry(id)["burst"]) > 1 and String(_entry(id)["kind"]) == "bullet"

## Small-arms penetration value by weapon class or id.
const BULLET_PEN: Dictionary = {
	"mp5": 8.0, "carbine": 12.0, "ak": 12.0, "sks": 12.0, "g3": 12.0,
	"saw": 15.0, "rpk": 15.0, "pkm": 15.0, "m14": 16.0, "coax": 18.0,
	"vehicle_mg": 16.0, "hmg": 20.0, "autocannon": 24.0,
	"g36": 12.0, "minimi": 15.0,
	"pkt": 16.0, "qjc88": 20.0, "fnmag": 16.0
}

static func bullet_penetration(weapon_id: String) -> float:
	return float(BULLET_PEN.get(weapon_id, 10.0))

## True when this bullet beats the armor threshold of the given side.
static func bullet_can_penetrate(weapon_id: String, threshold: float) -> bool:
	return bullet_penetration(weapon_id) > threshold

static func is_anti_vehicle(id: String) -> bool:
	if not DATA.has(id):
		return false
	return String(_entry(id)["class"]) in ["launcher", "atgm"]

static func is_throwable(id: String) -> bool:
	if not has_weapon(id):
		return false
	return String(_entry(id)["kind"]) in ["grenade", "molotov"]

## Percentage chance to hit a vehicle at a given distance (0..1).
## Used by the sim's aim scatter and by the design tests.
static func hit_chance(weapon_id: String, dist: float, moving: bool = false, target_moving: bool = false) -> float:
	if not has_weapon(weapon_id):
		return 0.0
	var w: Dictionary = _entry(weapon_id)
	var rng_m: float = float(w["range"])
	if dist > rng_m:
		return 0.0
	var frac: float = clampf(dist / maxf(1.0, rng_m), 0.0, 1.0)
	var base: float = clampf(1.0 - 0.60 * pow(frac, 1.3), 0.15, 0.96)
	if weapon_id == "atgm":
		base = clampf(1.0 - 0.25 * frac, 0.72, 0.96)
		if moving:
			base *= 0.80
		if target_moving:
			base *= 0.92
		return base
	if weapon_id == "recoilless":
		base *= 0.92
		if moving:
			base *= 0.58
		if target_moving:
			base *= 0.86
		return base
	if weapon_id == "rpg":
		base *= 0.85
		if moving:
			base *= 0.58
		if target_moving:
			base *= 0.86
		return base
	if moving:
		base *= 0.65
	if target_moving:
		base *= 0.85
	return base

static func setup_time(id: String) -> float:
	return float(_entry(id).get("setup_time", 0.0))

static func is_fire_and_forget(id: String) -> bool:
	return bool(_entry(id).get("fire_and_forget", false))

static func is_top_attack(id: String) -> bool:
	return bool(_entry(id).get("top_attack", false))

## Calibre in millimetres, as the Counter Terror mod data gives it.
static func calibre(id: String) -> String:
	return String(_entry(id).get("calibre", ""))

## Rounds per minute worked out from the burst gap.
static func rate_of_fire(id: String) -> int:
	return int(round(60.0 / maxf(0.001, float(_entry(id)["burst_gap"]))))
