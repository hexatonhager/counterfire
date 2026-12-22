class_name CFCtLauncherStats
extends RefCounted
## Counter Terror mod launcher numbers: rocket speed in metres per second, the
## guidance style, and the arming distance.
## Unguided rockets fly straight. Guided ones turn toward their target.
## A rocket inside the arming distance does nothing.

## 6 m, so 48 px. It stays under the AI's 55 px minimum firing range, so no AI
## shot is ever a dud. buffy-3 set this on 2026-12-22.
const MIN_ARM_M: float = 6.0
## The original Firefight map is 8 px to the metre, the scale Counterfire keeps.
const PX_PER_M: float = 8.0
const MIN_ARM_PX: float = MIN_ARM_M * PX_PER_M

## name: speed m/s, guided, top attack.
const DATA: Dictionary = {
	"RPG-7": {"speed": 330.0, "guided": false, "top_attack": false},
	"RPG-18": {"speed": 115.0, "guided": false, "top_attack": false},
	"RPG-26": {"speed": 144.0, "guided": false, "top_attack": false},
	"RPG-27": {"speed": 120.0, "guided": false, "top_attack": false},
	"RPG-28": {"speed": 250.0, "guided": false, "top_attack": false},
	"RPG-29": {"speed": 280.0, "guided": false, "top_attack": false},
	"RPG-30": {"speed": 120.0, "guided": false, "top_attack": false},
	"RPG-32": {"speed": 140.0, "guided": false, "top_attack": false},
	"AT4": {"speed": 290.0, "guided": false, "top_attack": false},
	"M3 MAAWS": {"speed": 255.0, "guided": false, "top_attack": false},
	"Panzerfaust 3": {"speed": 115.0, "guided": false, "top_attack": false},
	"NLAW": {"speed": 200.0, "guided": true, "top_attack": true},
	"Javelin": {"speed": 100.0, "guided": true, "top_attack": true},
	"TOW": {"speed": 300.0, "guided": true, "top_attack": false},
	"Kornet": {"speed": 300.0, "guided": true, "top_attack": false},
	"Konkurs": {"speed": 208.0, "guided": true, "top_attack": false},
	"Fagot": {"speed": 186.0, "guided": true, "top_attack": false},
	"MILAN": {"speed": 200.0, "guided": true, "top_attack": false},
	"Stugna-P": {"speed": 300.0, "guided": true, "top_attack": false},
	"Cornet": {"speed": 900.0, "guided": true, "top_attack": true},
}

## Counterfire weapon id -> mod name. Launchers the mod does not list keep their
## own speed.
const MATCHED: Dictionary = {
	"rpg": "RPG-7",
	"atgm": "Javelin",
}

static func has_mod(name: String) -> bool:
	return DATA.has(name)

static func speed(name: String) -> float:
	return float(DATA[name]["speed"])

static func is_guided(name: String) -> bool:
	return bool(DATA[name]["guided"])

static func is_top_attack(name: String) -> bool:
	return bool(DATA[name]["top_attack"])

## Mod name for a Counterfire launcher id, or "" when the mod has no match.
static func mod_name(weapon_id: String) -> String:
	return String(MATCHED.get(weapon_id, ""))

## Arming distance in game pixels, 0 when the weapon is not a launcher.
static func arming_px(weapon_id: String) -> float:
	if not (weapon_id in ["rpg", "atgm", "recoilless", "rocket_pod"]):
		return 0.0
	return MIN_ARM_PX

## True when the rocket has flown far enough to go off.
static func armed(travelled_px: float) -> bool:
	return travelled_px >= MIN_ARM_PX
