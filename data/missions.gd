class_name CFMissions
extends RefCounted
## Phase 4 mission list. Each mission is a short playable battle on one map
## and one mode, using the existing factions and units.

const LIST: Array = [
	{
		"id": "first_contact", "name": "FIRST CONTACT",
		"desc": "Clear the Al-Salam block on the Test map. Break the insurgent cell before it breaks Alpha Squad.",
		"map": CFMaps.TEST_ID, "mode": "firefight", "side": CF.Team.US, "difficulty": 1,
		"combined_arms": false, "support": false, "destruction": false,
		"objective": "eliminate", "defend_time": 0.0,
		"civilians": 6, "civilian_limit": 2
	},
	{
		"id": "hold_the_line", "name": "HOLD THE LINE",
		"desc": "Defend the Old District clinic for 75 seconds. The insurgent cell attacks with vehicles and fire support.",
		"map": CFMaps.DISTRICT_ID, "mode": "attack", "side": CF.Team.US, "difficulty": 1,
		"combined_arms": true, "support": false, "destruction": false,
		"objective": "defend", "defend_time": 75.0,
		"civilians": 8, "civilian_limit": 3
	},
	{
		"id": "valley_push", "name": "TWIN VALLEY PUSH",
		"desc": "Attack the Twin Valley ridge positions. Capture every objective or break the defending cell.",
		"map": CFMaps.VALLEY_ID, "mode": "defense", "side": CF.Team.US, "difficulty": 1,
		"combined_arms": false, "support": false, "destruction": false,
		"objective": "capture", "defend_time": 0.0,
		"civilians": 4, "civilian_limit": 1
	},
	{
		"id": "valley_ambush", "name": "VALLEY AMBUSH",
		"desc": "As the insurgent cell, hold Twin Valley against a US Army attack for 60 seconds.",
		"map": CFMaps.VALLEY_ID, "mode": "attack", "side": CF.Team.INS, "difficulty": 2,
		"combined_arms": false, "support": false, "destruction": false,
		"objective": "defend", "defend_time": 60.0,
		"civilians": 5, "civilian_limit": 2
	}
]

static func all() -> Array:
	return LIST

static func has_mission(id: String) -> bool:
	return not get_mission(id).is_empty()

static func get_mission(id: String) -> Dictionary:
	for m in LIST:
		if String(m["id"]) == id:
			return m
	return {}

static func mission_name(id: String) -> String:
	var m: Dictionary = get_mission(id)
	return String(m.get("name", "CUSTOM GAME"))

static func mission_desc(id: String) -> String:
	var m: Dictionary = get_mission(id)
	return String(m.get("desc", ""))

static func mission_map(id: String) -> String:
	var m: Dictionary = get_mission(id)
	return String(m.get("map", CFMaps.TEST_ID))

static func mission_mode(id: String) -> String:
	var m: Dictionary = get_mission(id)
	return String(m.get("mode", "firefight"))

static func mission_side(id: String) -> int:
	var m: Dictionary = get_mission(id)
	return int(m.get("side", CF.Team.US))

static func mission_difficulty(id: String) -> int:
	var m: Dictionary = get_mission(id)
	return int(m.get("difficulty", 1))

static func mission_objective(id: String) -> String:
	var m: Dictionary = get_mission(id)
	return String(m.get("objective", "eliminate"))

static func mission_defend_time(id: String) -> float:
	var m: Dictionary = get_mission(id)
	return float(m.get("defend_time", 0.0))

static func mission_summary(id: String) -> String:
	var m: Dictionary = get_mission(id)
	if m.is_empty():
		return ""
	return "%s  ·  %s  ·  %s" % [CFMaps.map_name(String(m["map"])), CFMaps.mode_name(String(m["mode"])), CFMaps.side_name(int(m["side"]))]
