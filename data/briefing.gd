class_name CFBriefing
extends RefCounted
## The mission briefing panel that opens before the squad picker. One table
## names every objective, so the art hook and the text always agree. The panel
## reads the map name, one plain line, the objective rows and the points budget
## of the map. START opens the picker for the same map, BACK goes to map select,
## and no battle ever starts from here.

## Objective names. The id is what the art hook takes and what the tests read.
const OBJECTIVES: Dictionary = {
	"hold": {
		"name": "HOLD",
		"line": "Hold the objectives until the timer ends.",
		"icon": "obj_hold",
	},
	"take": {
		"name": "TAKE",
		"line": "Take and hold the objectives.",
		"icon": "obj_take",
	},
	"escort": {
		"name": "ESCORT",
		"line": "Bring the convoy through the map in one piece.",
		"icon": "obj_escort",
	},
	"survive": {
		"name": "SURVIVE",
		"line": "Keep your squad alive until the timer ends.",
		"icon": "obj_survive",
	},
	"civ_safe": {
		"name": "CIVILIANS SAFE",
		"line": "Civilians are on the map. Your fire can kill them.",
		"icon": "obj_civ_safe",
	},
	"civ_limit": {
		"name": "CIVILIAN LIMIT",
		"line": "You lose the mission when too many civilians die.",
		"icon": "obj_civ_limit",
	},
}

## The order the panel lists the objectives in, so a panel never shuffles.
const ORDER: Array = ["hold", "take", "escort", "survive", "civ_safe", "civ_limit"]

## The mission goal words of the existing mission table, read as one of the
## objective ids above.
const GOAL_IDS: Dictionary = {
	"defend": "hold",
	"capture": "take",
	"eliminate": "take",
	"escort": "escort",
	"survive": "survive",
}

static func has_objective(id: String) -> bool:
	return OBJECTIVES.has(id)

static func objective_name(id: String) -> String:
	var row: Dictionary = OBJECTIVES.get(id, {})
	return String(row.get("name", String(id).to_upper()))

static func objective_line(id: String) -> String:
	var row: Dictionary = OBJECTIVES.get(id, {})
	return String(row.get("line", ""))

## The art hook name for an objective, or the empty name when the art has no
## icon for it and the panel keeps its plain text.
static func objective_icon_name(id: String, size: int = 32) -> String:
	var row: Dictionary = OBJECTIVES.get(id, {})
	var icon: String = String(row.get("icon", ""))
	if icon == "":
		return ""
	return CFArtHooks.objective_icon(icon, size)

## How many objectives the map holds. The panel counts them in the take line.
static func objective_count(map_id: String) -> int:
	var md: Dictionary = CFMaps.get_map(map_id)
	return (md.get("objectives", []) as Array).size()

## The goal word of a mission turned into an objective id.
static func goal_id(goal: String) -> String:
	return String(GOAL_IDS.get(goal, "take"))

## The objective ids of a map and a mode, in listing order. A mission adds its
## own goal and its civilian rows; a custom game reads its mode and the map's
## own objective count.
static func objective_ids(map_id: String, mode: String, mission_id: String = "") -> Array:
	var out: Array = []
	if mission_id != "" and CFMissions.has_mission(mission_id):
		var m: Dictionary = CFMissions.get_mission(mission_id)
		out.append(goal_id(String(m.get("objective", "eliminate"))))
		if int(m.get("defend_time", 0.0)) > 0.0 and String(m.get("objective", "")) == "defend":
			out.append("survive")
		if int(m.get("civilians", 0)) > 0:
			out.append("civ_safe")
		if int(m.get("civilian_limit", 0)) > 0:
			out.append("civ_limit")
	else:
		out.append("hold" if mode == "attack" else "take")
	var ordered: Array = []
	for id in ORDER:
		if out.has(id):
			ordered.append(id)
	return ordered

## One row per objective, ready for the panel: the id, the name, the line and
## the art icon name (empty when the art is not there).
static func objective_rows(map_id: String, mode: String, mission_id: String = "", icon_size: int = 32) -> Array:
	var rows: Array = []
	for id in objective_ids(map_id, mode, mission_id):
		rows.append({
			"id": id,
			"name": objective_name(id),
			"line": objective_line(id),
			"icon": objective_icon_name(id, icon_size),
		})
	return rows

## The plain one line of a map, the same words the map picker shows.
static func map_line(map_id: String) -> String:
	return CFMaps.map_desc(map_id)

## The points budget of a battle on this map: the same size and mode budget the
## picker and the simulation use, on the map the battle is really fought on.
static func budget(map_id: String, size: int = CF.SIZE_SKIRMISH, mode: String = "firefight") -> int:
	return CFSquadBudget.battle_budget(CFMaps.battle_map_id(map_id, size), size, mode)

## The budget line of the panel: the points the map allows for this size.
static func budget_line(map_id: String, size: int = CF.SIZE_SKIRMISH, mode: String = "firefight") -> String:
	return "POINTS  %d" % budget(map_id, size, mode)

## The spend line: what the force on show costs against the battle's budget.
static func spend_line(map_id: String, spent: int, size: int = CF.SIZE_SKIRMISH, mode: String = "firefight") -> String:
	return "SPEND  %d OF %d" % [maxi(0, spent), budget(map_id, size, mode)]

## The short header line of the panel: map, mode and side.
static func header_line(map_id: String, mode: String, side: int) -> String:
	return "%s  ·  %s  ·  %s" % [CFMaps.map_name(map_id), CFMaps.mode_name(mode), CFMaps.side_name(side)]

## The whole briefing of one map in one dictionary, so the panel and the tests
## read the same words.
static func brief(map_id: String, mode: String, side: int, mission_id: String = "", spent: int = 0, size: int = CF.SIZE_SKIRMISH) -> Dictionary:
	var map_use: String = CFMaps.battle_map_id(map_id, size)
	return {
		"map_id": map_use,
		"title": CFMaps.map_name(map_use),
		"line": map_line(map_use),
		"header": header_line(map_use, mode, side),
		"objectives": objective_rows(map_use, mode, mission_id),
		"objective_count": objective_count(map_use),
		"budget": budget(map_use, size, mode),
		"budget_line": budget_line(map_use, size, mode),
		"spend_line": spend_line(map_use, spent, size, mode),
	}
