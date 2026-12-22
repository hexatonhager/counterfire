class_name CFCtWeaponStats
extends RefCounted
## Counter Terror mod small-arms numbers, taken from the mod data of
## firefight_signed.apk (168 mod weapons parsed).
## rate of fire in rounds per minute, magazine in rounds, muzzle in metres
## per second, calibre in millimetres ("" where the mod data has none).
## Counterfire keeps its own damage, accuracy, spread, recoil and suppression.
## Only fire rate, magazine, calibre and the muzzle figure as data come from
## this table. The muzzle figure is kept for reference. The game keeps its own
## tuned bullet travel speed, because the mod figures are real-world numbers and
## the tuned ones are set for feel. buffy-3 ruled this on 2026-12-22: the
## wounded-and-aid fight in the 6v6 battle test has to keep working.

const DATA: Dictionary = {
	# ---------------------------------------------------------------- rifles
	"G3": {"rof": 550, "mag": 30, "muzzle": 800.0, "calibre": "7.62"},
	"SCAR-H": {"rof": 600, "mag": 20, "muzzle": 714.0, "calibre": "7.62"},
	"SCAR-L": {"rof": 600, "mag": 30, "muzzle": 870.0, "calibre": "5.56"},
	"Steyr Aug": {"rof": 720, "mag": 42, "muzzle": 970.0, "calibre": "5.56"},
	"HK G36": {"rof": 750, "mag": 30, "muzzle": 920.0, "calibre": "5.56"},
	"M16": {"rof": 850, "mag": 30, "muzzle": 960.0, "calibre": "5.56"},
	"M4": {"rof": 800, "mag": 30, "muzzle": 910.0, "calibre": "5.56"},
	"AK-47": {"rof": 740, "mag": 30, "muzzle": 710.0, "calibre": "7.62"},
	"AKM": {"rof": 750, "mag": 30, "muzzle": 730.0, "calibre": "7.62"},
	"AK-74": {"rof": 630, "mag": 30, "muzzle": 890.0, "calibre": "5.45"},
	"AK-74M": {"rof": 650, "mag": 30, "muzzle": 910.0, "calibre": "5.45"},
	"AK-12": {"rof": 700, "mag": 30, "muzzle": 890.0, "calibre": "5.45"},
	"AK-15": {"rof": 700, "mag": 30, "muzzle": 890.0, "calibre": "7.62"},
	"FN-FAL": {"rof": 750, "mag": 30, "muzzle": 680.0, "calibre": "7.62"},
	"VSS Vintorez": {"rof": 850, "mag": 20, "muzzle": 290.0, "calibre": "9"},
	"AS Val": {"rof": 850, "mag": 20, "muzzle": 290.0, "calibre": "9"},
	"SVD": {"rof": 120, "mag": 10, "muzzle": 830.0, "calibre": "7.62"},
	# ----------------------------------------------------------- LMG and HMG
	"MG3": {"rof": 900, "mag": 250, "muzzle": 820.0, "calibre": ""},
	"PKM": {"rof": 650, "mag": 100, "muzzle": 825.0, "calibre": ""},
	"PKP Pecheneg": {"rof": 700, "mag": 100, "muzzle": 900.0, "calibre": ""},
	"RPK": {"rof": 600, "mag": 75, "muzzle": 745.0, "calibre": ""},
	"M249": {"rof": 800, "mag": 250, "muzzle": 915.0, "calibre": ""},
	"M240": {"rof": 800, "mag": 250, "muzzle": 853.0, "calibre": ""},
	"M60": {"rof": 650, "mag": 250, "muzzle": 853.0, "calibre": ""},
	"M2HB": {"rof": 635, "mag": 100, "muzzle": 895.0, "calibre": "12.7"},
	"NSV": {"rof": 750, "mag": 50, "muzzle": 845.0, "calibre": ""},
	"KPVT": {"rof": 600, "mag": 40, "muzzle": 1005.0, "calibre": ""},
	# ---------------------------------------------------------- SMG and pistol
	"MP5": {"rof": 800, "mag": 30, "muzzle": 400.0, "calibre": "9"},
	"MP7": {"rof": 950, "mag": 30, "muzzle": 735.0, "calibre": "4.6"},
	"p229": {"rof": 345, "mag": 17, "muzzle": 262.0, "calibre": "11.4"},
	"Glock 19": {"rof": 400, "mag": 17, "muzzle": 375.0, "calibre": "9"},
}

## Counterfire weapon id -> mod name. Ids with no mod match keep their old numbers.
const MATCHED: Dictionary = {
	"carbine": "M4",
	"saw": "M249",
	"mp5": "MP5",
	"ak": "AKM",
	"rpk": "RPK",
	"pkm": "PKM",
	"g3": "G3",
	"hmg": "M2HB",
}

## Bullet travel speed in pixels per second, kept by Counterfire for feel.
## The game table must use these, not the mod muzzle figure.
const TUNED_SPEED: Dictionary = {
	"carbine": 1100.0,
	"saw": 1100.0,
	"mp5": 1000.0,
	"ak": 1050.0,
	"rpk": 1050.0,
	"pkm": 1080.0,
	"g3": 1150.0,
	"hmg": 1120.0,
}

const FAMILIES: Dictionary = {
	"rifle": ["G3", "SCAR-H", "SCAR-L", "Steyr Aug", "HK G36", "M16", "M4", "AK-47", "AKM", "AK-74", "AK-74M", "AK-12", "AK-15", "FN-FAL", "VSS Vintorez", "AS Val", "SVD"],
	"lmg": ["MG3", "PKM", "PKP Pecheneg", "RPK", "M249", "M240", "M60", "M2HB", "NSV", "KPVT"],
	"smg": ["MP5", "MP7"],
	"pistol": ["p229", "Glock 19"],
}

static func has_mod(name: String) -> bool:
	return DATA.has(name)

static func stat(name: String) -> Dictionary:
	return DATA[name]

static func rof(name: String) -> int:
	return int(DATA[name]["rof"])

static func mag(name: String) -> int:
	return int(DATA[name]["mag"])

static func muzzle(name: String) -> float:
	return float(DATA[name]["muzzle"])

static func calibre(name: String) -> String:
	return String(DATA[name]["calibre"])

## Seconds between two rounds at this rate of fire.
static func shot_gap(name: String) -> float:
	return 60.0 / maxf(1.0, float(rof(name)))

## The bullet travel speed Counterfire uses for a weapon id. Falls back to the
## mod muzzle figure only for an id that is not on the tuned list.
static func travel_speed(weapon_id: String) -> float:
	if TUNED_SPEED.has(weapon_id):
		return float(TUNED_SPEED[weapon_id])
	var mod: String = mod_name(weapon_id)
	if mod != "":
		return muzzle(mod)
	return 0.0

## Mod name for a Counterfire weapon id, or "" when the mod has no match.
static func mod_name(weapon_id: String) -> String:
	return String(MATCHED.get(weapon_id, ""))

## The one line format the room asked for: name: rate / magazine / muzzle, calibre.
static func stat_line(name: String) -> String:
	var s: Dictionary = DATA[name]
	var tail: String = ""
	if String(s["calibre"]) != "":
		tail = " " + String(s["calibre"])
	return "%s %d/%d/%d%s" % [name, int(s["rof"]), int(s["mag"]), int(s["muzzle"]), tail]

static func family_of(name: String) -> String:
	for fam in FAMILIES:
		if name in (FAMILIES[fam] as Array):
			return String(fam)
	return ""
