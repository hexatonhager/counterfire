class_name CFFactions
extends RefCounted
## Faction table for Counterfire.
## Three starting factions are fully playable: US Army, insurgents, militia.
## Two more (contractors, coalition) carry cheap data so skirmishes and later
## phases can use them without touching the simulation.
## Teams stay in the two-side simulation: US = 0, INS = 1. Militia fights on the INS side.

const ORDER: Array[String] = ["us_army", "soviet", "halberd", "china", "nato", "insurgents", "militia", "contractors", "coalition"]

## The conventional factions the player can pick in the Custom Game faction step.
## They all fight on team 0; the AI plays the chosen faction when the player picks
## the insurgent side. Halberd is a PMC group inside the Soviet force, not a
## separate pick.
const SELECTABLE: Array[String] = ["us_army", "soviet", "china", "nato"]
## The factions added with the faction job. Their squad options read their own
## kit instead of the US/INS tables.
const MODERN: Array[String] = ["soviet", "halberd", "china", "nato"]
## PMC squad options that field Halberd men inside a Soviet force.
const PMC_OPTIONS: Array[String] = ["halberd_team", "halberd_assault"]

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
	},
	"soviet": {
		"name": "Soviet Armed Forces", "short": "SOVIET", "team": 0, "sprite": "soviet",
		"weapons": ["ak", "rpk", "pkm", "rpg", "sks", "recoilless"],
		"morale_base": 78.0, "surrender_morale": 14.0, "surrender_suppress": 46.0,
		"morale_drain": 1.45, "leader_aura": 1.08, "aggression": 0.8, "desired_range": 210.0,
		"medic_title": "Combat Medic", "pmc": "halberd", "actor_prefix": "sov",
		"kit": {"rifle": "ak", "smg": "ak", "lmg": "pkm", "lmg2": "rpk", "dmr": "sks", "launcher": "rpg", "launcher2": "recoilless"},
		"squad_names": {"rifle": "MOTOR RIFLE SQUAD", "assault": "ASSAULT MOTOR SQUAD", "heavy": "MACHINE GUN PLATOON", "recon": "MOTOR RECON SQUAD", "at": "ANTI-TANK SQUAD", "halberd_team": "HALBERD CONTRACT TEAM", "halberd_assault": "HALBERD ASSAULT TEAM"},
		"vehicles": {"mbt": "t72b3", "mrap": "tigr", "light": "btr82a"},
		"roster": [
			{"name": "Starshina Viktor Orlov", "rank": "STSH", "role": "Motor Rifle Leader", "weapon": "ak", "leader": true, "actor": "sov_leader"},
			{"name": "Yefreytor Pavel Sorokin", "rank": "YEF", "role": "Machine Gunner", "weapon": "pkm", "actor": "sov_mg"},
			{"name": "Ryadovoy Timur Volkov", "rank": "RYAD", "role": "Marksman", "weapon": "sks", "actor": "sov_dmr"},
			{"name": "Ryadovoy Oleg Sokolov", "rank": "RYAD", "role": "Combat Medic", "weapon": "ak", "medic": true, "medkits": 3, "actor": "sov_rifleman"},
			{"name": "Ryadovoy Andrei Morozov", "rank": "RYAD", "role": "Rifleman", "weapon": "ak", "actor": "sov_rifleman"},
			{"name": "Ryadovoy Kirill Zaitsev", "rank": "RYAD", "role": "Rifleman", "weapon": "rpk", "engineer": true, "actor": "sov_rifleman_2"}
		]
	},
	"halberd": {
		"name": "PMC Halberd", "short": "HALBERD", "team": 0, "sprite": "halberd",
		"weapons": ["ak", "rpk", "pkm", "rpg", "sks", "recoilless"],
		"morale_base": 72.0, "surrender_morale": 13.0, "surrender_suppress": 44.0,
		"morale_drain": 1.3, "leader_aura": 1.05, "aggression": 0.78, "desired_range": 195.0,
		"medic_title": "Contract Medic", "parent": "soviet", "pmc": true, "actor_prefix": "hlb",
		"kit": {"rifle": "ak", "smg": "ak", "lmg": "pkm", "lmg2": "rpk", "dmr": "sks", "launcher": "rpg", "launcher2": "recoilless"},
		"squad_names": {"halberd_team": "HALBERD CONTRACT TEAM", "halberd_assault": "HALBERD ASSAULT TEAM"},
		"vehicles": {"mbt": "t72b3", "mrap": "tigr", "light": "btr82a"},
		"roster": [
			{"name": "Chief Handler Yuri Barsov", "rank": "CHIEF", "role": "Halberd Team Leader", "weapon": "ak", "leader": true, "actor": "hlb_leader"},
			{"name": "Contractor Lev Markov", "rank": "", "role": "Machine Gunner", "weapon": "pkm", "actor": "hlb_mg"},
			{"name": "Contractor Gleb Antonov", "rank": "", "role": "Marksman", "weapon": "sks", "actor": "hlb_dmr"},
			{"name": "Contractor Ivan Belov", "rank": "", "role": "Contract Medic", "weapon": "ak", "medic": true, "medkits": 3, "actor": "hlb_rifleman"},
			{"name": "Contractor Maxim Gusev", "rank": "", "role": "Rifleman", "weapon": "ak", "actor": "hlb_rifleman"},
			{"name": "Contractor Yevgeny Titov", "rank": "", "role": "Contract Engineer", "weapon": "rpk", "engineer": true, "actor": "hlb_rifleman_2"}
		]
	},
	"china": {
		"name": "People's Liberation Army", "short": "PLA", "team": 0, "sprite": "china",
		"weapons": ["ak", "rpk", "pkm", "rpg", "sks", "recoilless"],
		"morale_base": 80.0, "surrender_morale": 14.0, "surrender_suppress": 47.0,
		"morale_drain": 1.4, "leader_aura": 1.1, "aggression": 0.82, "desired_range": 215.0,
		"medic_title": "Combat Medic", "actor_prefix": "pla",
		"kit": {"rifle": "ak", "smg": "ak", "lmg": "rpk", "lmg2": "pkm", "dmr": "sks", "launcher": "recoilless", "launcher2": "rpg"},
		"squad_names": {"rifle": "COMBINED ARMS SQUAD", "assault": "ASSAULT SQUAD", "heavy": "MACHINE GUN TEAM", "recon": "RECON SQUAD", "at": "ANTI-TANK TEAM"},
		"vehicles": {"mbt": "ztz99a", "mrap": "mengshi", "light": "zbl08"},
		"roster": [
			{"name": "Shangwei Liu Wei", "rank": "SW", "role": "Squad Leader", "weapon": "ak", "leader": true, "actor": "pla_leader"},
			{"name": "Zhongwei Chen Jie", "rank": "ZW", "role": "Machine Gunner", "weapon": "rpk", "actor": "pla_mg"},
			{"name": "Lieshi Zhao Long", "rank": "LS", "role": "Marksman", "weapon": "sks", "actor": "pla_dmr"},
			{"name": "Shangdeng Wang Tao", "rank": "SD", "role": "Combat Medic", "weapon": "ak", "medic": true, "medkits": 3, "actor": "pla_rifleman"},
			{"name": "Yingzhang Li Ming", "rank": "YZ", "role": "Rifleman", "weapon": "ak", "actor": "pla_rifleman"},
			{"name": "Shangdeng Sun Peng", "rank": "SD", "role": "Rifleman", "weapon": "ak", "engineer": true, "actor": "pla_rifleman_2"}
		]
	},
	"nato": {
		"name": "NATO Allied Force", "short": "NATO", "team": 0, "sprite": "nato",
		"weapons": ["g36", "minimi", "g3", "nlaw", "carl_gustaf"],
		"morale_base": 82.0, "surrender_morale": 12.0, "surrender_suppress": 46.0,
		"morale_drain": 1.35, "leader_aura": 1.12, "aggression": 0.8, "desired_range": 210.0,
		"medic_title": "Combat Medic", "actor_prefix": "nato",
		"kit": {"rifle": "g36", "smg": "g36", "lmg": "minimi", "lmg2": "minimi", "dmr": "g3", "launcher": "nlaw", "launcher2": "carl_gustaf"},
		"squad_names": {"rifle": "RIFLE SECTION", "assault": "ASSAULT SECTION", "heavy": "MACHINE GUN SECTION", "recon": "RECON SECTION", "at": "ANTI-TANK SECTION"},
		"vehicles": {"mbt": "leopard2a7", "mrap": "dingo", "light": "amx10rc"},
		"roster": [
			{"name": "Sergeant Lukas Brandt", "rank": "SGT", "role": "Section Leader", "weapon": "g36", "leader": true, "actor": "nato_leader"},
			{"name": "Corporal Jonas Keller", "rank": "CPL", "role": "Machine Gunner", "weapon": "minimi", "actor": "nato_mg"},
			{"name": "Specialist Emiel Vos", "rank": "SPC", "role": "Marksman", "weapon": "g3", "actor": "nato_dmr"},
			{"name": "Private Niels Bakker", "rank": "PVT", "role": "Combat Medic", "weapon": "g36", "medic": true, "medkits": 3, "actor": "nato_rifleman"},
			{"name": "Private Thibaut Morel", "rank": "PVT", "role": "Rifleman", "weapon": "g36", "actor": "nato_rifleman"},
			{"name": "Private Mateo Rossi", "rank": "PVT", "role": "Rifleman", "weapon": "g36", "engineer": true, "actor": "nato_rifleman_2"}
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

## True for a faction added with the faction job (Soviet, Halberd, China, NATO).
static func is_modern(id: String) -> bool:
	return id in MODERN

## The actor id for one role of a modern faction: <prefix>_<role>.
static func actor_id(faction_id: String, role: String) -> String:
	var fac: Dictionary = get_faction(faction_id)
	if not fac.has("actor_prefix"):
		return ""
	return "%s_%s" % [String(fac["actor_prefix"]), role]

## The kit weapon for one squad role of a modern faction.
static func kit_weapon(faction_id: String, slot: String) -> String:
	var kit: Dictionary = get_faction(faction_id).get("kit", {})
	return String(kit.get(slot, "ak"))

## The mapped vehicle kind for a map or slot class on a modern faction, or the
## same class when the faction has no mapping (US and INS keep their own kit).
static func vehicle_kind(faction_id: String, base_kind: String) -> String:
	var vs: Dictionary = get_faction(faction_id).get("vehicles", {})
	if vs.has(base_kind):
		return String(vs[base_kind])
	var alias: String = String({"light_armour": "light", "armored_car": "light", "apc": "light", "mbt": "mbt", "mrap": "mrap"}.get(base_kind, base_kind))
	return String(vs.get(alias, base_kind))

## The faction the player picks for the conventional (team 0) side.
static func selectable() -> Array[String]:
	return SELECTABLE.duplicate()

## The display name the menu and the debrief use for the chosen faction.
static func side_faction(side: int, chosen: String) -> String:
	if side == CF.Team.INS:
		return "insurgents"
	return chosen if has_faction(chosen) and is_modern(chosen) else "us_army"

## Halberd is a PMC group inside the Soviet faction. The roster entries of PMC
## squad options carry the Halberd faction id so they use Halberd look and stats.
static func is_pmc_option(option_id: String) -> bool:
	return option_id in PMC_OPTIONS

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
