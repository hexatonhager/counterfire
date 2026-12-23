class_name CFFactions
extends RefCounted
## Faction table for Counterfire.
## Three starting factions are fully playable: US Army, insurgents, militia.
## Two more (contractors, coalition) carry cheap data so skirmishes and later
## phases can use them without touching the simulation.
## Teams stay in the two-side simulation: US = 0, INS = 1. Militia fights on the INS side.

const ORDER: Array[String] = ["us_army", "insurgents", "militia", "contractors", "coalition"]

const DATA: Dictionary = {
	"us_army": {
		"name": "US Army", "short": "US ARMY", "team": 0, "sprite": "us_army",
		"weapons": ["carbine", "saw", "m14", "mp5"],
		"morale_base": 84.0, "surrender_morale": 12.0, "surrender_suppress": 48.0,
		"morale_drain": 1.25, "leader_aura": 1.15, "aggression": 0.82, "desired_range": 205.0,
		"medic_title": "Combat Medic",
		"roster": [
			{"name": "SGT Marcus Hale", "rank": "SGT", "role": "Team Leader", "weapon": "carbine", "leader": true},
			{"name": "CPL Elias Ward", "rank": "CPL", "role": "Machine Gunner", "weapon": "saw"},
			{"name": "SPC Jonah Price", "rank": "SPC", "role": "Marksman", "weapon": "m14"},
			{"name": "SPC Owen Mercer", "rank": "SPC", "role": "Combat Medic", "weapon": "mp5", "medic": true, "medkits": 3},
			{"name": "PFC Theo Larkin", "rank": "PFC", "role": "Rifleman", "weapon": "carbine"},
			{"name": "PFC Diego Salas", "rank": "PFC", "role": "Combat Engineer", "weapon": "carbine", "engineer": true}
		]
	},
	"insurgents": {
		"name": "Insurgent Cell", "short": "CELL", "team": 1, "sprite": "insurgents",
		"weapons": ["ak", "rpk", "pkm", "rpg"],
		"morale_base": 72.0, "surrender_morale": 26.0, "surrender_suppress": 42.0,
		"morale_drain": 2.4, "leader_aura": 1.0, "aggression": 0.58, "desired_range": 235.0,
		"medic_title": "Cell Medic",
		"roster": [
			{"name": "EMIR Rashid Karim", "rank": "EMIR", "role": "Cell Leader", "weapon": "ak", "leader": true},
			{"name": "Tariq Nasser", "rank": "", "role": "Machine Gunner", "weapon": "pkm"},
			{"name": "Sami Aziz", "rank": "", "role": "Rocket Gunner", "weapon": "rpg"},
			{"name": "Faris Halabi", "rank": "", "role": "Rifleman", "weapon": "ak"},
			{"name": "Nabil Mansour", "rank": "", "role": "Sapper", "weapon": "ak", "engineer": true},
			{"name": "Yusuf Darwish", "rank": "", "role": "Cell Medic", "weapon": "ak", "medic": true, "medkits": 3}
		]
	},
	"militia": {
		"name": "Militia", "short": "MILITIA", "team": 1, "sprite": "militia",
		"weapons": ["sks", "g3", "ak", "rpk"],
		"morale_base": 64.0, "surrender_morale": 30.0, "surrender_suppress": 36.0,
		"morale_drain": 2.6, "leader_aura": 0.9, "aggression": 0.62, "desired_range": 240.0,
		"medic_title": "Militia Medic",
		"roster": [
			{"name": "COMMANDER Adel Saab", "rank": "CMDR", "role": "Militia Leader", "weapon": "g3", "leader": true},
			{"name": "Hassan Barakat", "rank": "", "role": "Machine Gunner", "weapon": "rpk"},
			{"name": "Ziad Aoun", "rank": "", "role": "Rifleman", "weapon": "sks"},
			{"name": "Majid Chami", "rank": "", "role": "Rifleman", "weapon": "sks"},
			{"name": "Walid Fares", "rank": "", "role": "Engineer", "weapon": "ak", "engineer": true},
			{"name": "Salim Rizk", "rank": "", "role": "Militia Medic", "weapon": "ak", "medic": true, "medkits": 3}
		]
	},
	"contractors": {
		"name": "Contractors", "short": "CONTRACTORS", "team": 0, "sprite": "us_army",
		"weapons": ["carbine", "mp5", "saw", "m14"],
		"morale_base": 70.0, "surrender_morale": 14.0, "surrender_suppress": 44.0,
		"morale_drain": 1.4, "leader_aura": 1.05, "aggression": 0.78, "desired_range": 190.0,
		"medic_title": "Contract Medic",
		"roster": [
			{"name": "CHIEF Ruben Vance", "rank": "CHIEF", "role": "Team Leader", "weapon": "carbine", "leader": true},
			{"name": "Dane Mercer", "rank": "", "role": "Machine Gunner", "weapon": "saw"},
			{"name": "Cole Ramsey", "rank": "", "role": "Marksman", "weapon": "m14"},
			{"name": "Ira Blake", "rank": "", "role": "Contract Medic", "weapon": "mp5", "medic": true, "medkits": 3},
			{"name": "Nico Vance", "rank": "", "role": "Combat Engineer", "weapon": "mp5", "engineer": true},
			{"name": "Roy Calloway", "rank": "", "role": "Rifleman", "weapon": "carbine"}
		]
	},
	"coalition": {
		"name": "Coalition Forces", "short": "COALITION", "team": 0, "sprite": "us_army",
		"weapons": ["carbine", "m14", "saw", "mp5"],
		"morale_base": 72.0, "surrender_morale": 12.0, "surrender_suppress": 45.0,
		"morale_drain": 1.35, "leader_aura": 1.1, "aggression": 0.8, "desired_range": 205.0,
		"medic_title": "Coalition Medic",
		"roster": [
			{"name": "CAPT Henrik Vahl", "rank": "CAPT", "role": "Team Leader", "weapon": "carbine", "leader": true},
			{"name": "Lars Holm", "rank": "", "role": "Machine Gunner", "weapon": "saw"},
			{"name": "Nils Berg", "rank": "", "role": "Marksman", "weapon": "m14"},
			{"name": "Sven Aagaard", "rank": "", "role": "Coalition Medic", "weapon": "mp5", "medic": true, "medkits": 3},
			{"name": "Mikkel Ravn", "rank": "", "role": "Combat Engineer", "weapon": "carbine", "engineer": true},
			{"name": "Emil Skov", "rank": "", "role": "Rifleman", "weapon": "mp5"}
		]
	}
}

## Squad budget in points for the pre-match picker, one total per map. A force
## may spend up to its map's budget and no more. The Test map starts at 24, and
## the larger maps scale up with the room they give a force. CFSquadBudget reads
## this table for the picker cost of each squad kind.
const MAP_BUDGET: Dictionary = {
	"test": 24,
	"district": 30,
	"valley": 34,
	"citadel": 40,
	"grand": 48,
}

## Point budget of a map, for the picker.
static func squad_budget(map_id: String) -> int:
	return CFSquadBudget.budget_for_map(map_id)

static func get_faction(id: String) -> Dictionary:
	if DATA.has(id):
		return DATA[id]
	return DATA["us_army"]

static func has_faction(id: String) -> bool:
	return DATA.has(id)

static func team(id: String) -> int:
	return int(get_faction(id)["team"])

static func sprite(id: String) -> String:
	return String(get_faction(id)["sprite"])

static func display_name(id: String) -> String:
	return String(get_faction(id)["name"])

## Returns `count` roster entries for a faction. Extra men beyond the template
## repeat the last rifleman with a numeral suffix so names stay unique.
static func roster(id: String, count: int = 6) -> Array:
	var fac: Dictionary = get_faction(id)
	var base: Array = fac["roster"]
	var out: Array = []
	for i in range(count):
		var entry: Dictionary = (base[mini(i, base.size() - 1)] as Dictionary).duplicate(true)
		entry["faction"] = id
		if i >= base.size():
			entry["name"] = "%s %d" % [String(entry["name"]), i + 1]
			entry["leader"] = false
			entry["medic"] = false
			entry["engineer"] = false
			entry["role"] = "Rifleman"
			entry["rank"] = ""
		out.append(entry)
	var has_engineer: bool = false
	for e in out:
		if bool((e as Dictionary).get("engineer", false)):
			has_engineer = true
			break
	if not has_engineer and out.size() > 0:
		for j in range(out.size() - 1, -1, -1):
			var ej: Dictionary = out[j]
			if not bool(ej.get("leader", false)) and not bool(ej.get("medic", false)):
				ej["engineer"] = true
				ej["role"] = "Engineer"
				break
	return out

static func all_weapons_known() -> bool:
	for id in ORDER:
		for wid in (DATA[id]["weapons"] as Array):
			if not CFWeapons.has_weapon(String(wid)):
				return false
	return true
