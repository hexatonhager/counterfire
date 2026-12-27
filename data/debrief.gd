class_name CFDebrief
extends RefCounted
## The end of mission screen. It opens when a campaign mission or a custom game
## ends. It reads only what the mission state already holds: the mission name,
## the side, the result word and the reason line of the sim, the objectives and
## their owner, and the four plain stats. No scoring is worked out here.

## The result word and the state of the art frame.
const WORD_SUCCESS: String = "SUCCESS"
const WORD_FAILED: String = "FAILED"

## The four stat lines of the debrief, in listing order, with the art mark name
## of each. An empty mark keeps the plain text.
const STAT_IDS: Array = ["time", "soldiers_lost", "civilians_lost", "objectives_met"]
const STAT_MARKS: Dictionary = {
	"time": "stat_time",
	"soldiers_lost": "stat_squads",
	"civilians_lost": "stat_civ",
	"objectives_met": "",
}
const STAT_LABELS: Dictionary = {
	"time": "MISSION TIME",
	"soldiers_lost": "SOLDIERS LOST",
	"civilians_lost": "CIVILIANS LOST",
	"objectives_met": "OBJECTIVES MET",
}

static func result_word(won: bool) -> String:
	return WORD_SUCCESS if won else WORD_FAILED

## The frame state of the art hook: a civilian failure, a win or a loss.
static func panel_state(won: bool, civ_failed: bool) -> String:
	if civ_failed:
		return "civ_fail"
	return "win" if won else "loss"

## The mission name of a battle: the mission name of a campaign mission, the
## map name of a custom game.
static func title(world: RefCounted) -> String:
	if world == null:
		return ""
	if String(world.mission_name) != "":
		return String(world.mission_name)
	return String(world.map_name)

## The side the player fought for.
static func side_name(world: RefCounted) -> String:
	if world == null:
		return ""
	return CFMaps.side_name(int(world.player_side))

## One plain reason line. It is the reason the sim ended the battle with. When
## the sim gave none, the card names the cause it can read from the battle.
static func reason_line(world: RefCounted) -> String:
	if world == null:
		return ""
	var reason: String = String(world.result_reason)
	if reason != "":
		return reason
	if bool(world.player_won()):
		return "Mission complete."
	return loss_cause(world)

## How many squads of a side can still fight: they have men standing and have
## not surrendered.
static func fighting_squads(world: RefCounted, team: int) -> int:
	var n: int = 0
	for uid in world.team_squad_ids(team):
		var u: Dictionary = world.units[int(uid)]
		if bool(u.get("surrendered", false)):
			continue
		if int(world.unit_effective_count(int(uid))) > 0:
			n += 1
	return n

## The cause of a lost battle when the sim gave no reason line. It reads the
## battle as it stands: no fighting squads left, the other side holding every
## objective, or the clock running out on an attack.
static func loss_cause(world: RefCounted) -> String:
	if world == null:
		return ""
	var side: int = int(world.player_side)
	var other: int = int(world.ai_team())
	if fighting_squads(world, side) == 0 and fighting_squads(world, other) > 0:
		return "All your squads are down or captured"
	if not world.objectives.is_empty() and bool(world.all_objectives_held_by(other)):
		return "The enemy holds every objective"
	if String(world.mode) == "attack" and float(world.defend_remaining) <= 0.0:
		return "Time ran out before the objective was taken"
	if String(world.mode) == "defense" and not world.objectives.is_empty():
		return "The objectives were not held"
	return "Mission failed."

## Mission time as minutes and seconds.
static func time_text(seconds: float) -> String:
	var whole: int = maxi(0, int(floor(seconds)))
	return "%02d:%02d" % [whole / 60, whole % 60]

## The objective rows of the battle, each with its word and its state. A
## campaign mission leads with its own goal row, marked done when the mission
## was won. Then one row per map objective, done when the player's side holds it.
static func objective_rows(world: RefCounted) -> Array:
	var rows: Array = []
	if world == null:
		return rows
	if String(world.mission_id) != "":
		var goal: String = String(world.mission_objective)
		rows.append({
			"id": "goal_" + goal,
			"name": CFBriefing.objective_name(CFBriefing.goal_id(goal)),
			"done": bool(world.player_won()),
		})
	for o in world.objectives:
		var od: Dictionary = o
		rows.append({
			"id": "obj_%d" % int(od.get("id", rows.size())),
			"name": String(od.get("name", "")),
			"done": int(world.objective_held_by(od)) == int(world.player_side),
		})
	return rows

## How many objective rows the player met, out of how many.
static func objectives_met(rows: Array) -> int:
	var n: int = 0
	for r in rows:
		if bool((r as Dictionary).get("done", false)):
			n += 1
	return n

## One stat row: the id, the label, the value word and the art mark name.
static func stat_row(id: String, value: String) -> Dictionary:
	var mark: String = CFArtHooks.stat_mark(String(STAT_MARKS.get(id, "")))
	return {
		"id": id,
		"label": String(STAT_LABELS.get(id, id.to_upper())),
		"value": value,
		"mark": mark,
	}

## The four stat lines of a finished battle, in listing order: mission time,
## soldiers lost, civilians lost, objectives met.
static func stat_rows(world: RefCounted, rows: Array) -> Array:
	var out: Array = []
	if world == null:
		return out
	var t: float = float(world.result_time)
	if t <= 0.0:
		t = float(world.time)
	out.append(stat_row("time", time_text(t)))
	var lost: int = 0
	if int(world.player_side) >= 0 and int(world.player_side) < world.stats.size():
		lost = int((world.stats[int(world.player_side)] as Dictionary).get("casualties", 0))
	out.append(stat_row("soldiers_lost", str(maxi(0, lost))))
	var civ_word: String = "NONE"
	if int(world.civilian_total) > 0:
		civ_word = "%d OF %d" % [int(world.civilian_dead), int(world.civilian_total)]
	out.append(stat_row("civilians_lost", civ_word))
	out.append(stat_row("objectives_met", "%d OF %d" % [objectives_met(rows), rows.size()]))
	return out

## The star count of the battle, 0 to 3, on the same rule the after-action
## report and the sim use: a lost battle earns none, a win earns one to three
## from the men lost. Read only, the sim works it out.
static func stars(world: RefCounted) -> int:
	if world == null:
		return 0
	if not world.has_method("compute_stars"):
		return 0
	return clampi(int(world.compute_stars()), 0, 3)

## The rating line. The budget code gives no rating numbers, so the debrief
## keeps to the four stat lines and this reads empty until one exists.
static func rating_line(_world: RefCounted) -> String:
	return ""

## The next mission of the campaign after this one, or empty when this was the
## last mission or the battle was not a campaign mission.
static func next_mission_id(mission_id: String) -> String:
	if mission_id == "":
		return ""
	var list: Array = CFMissions.all()
	for i in range(list.size()):
		if String((list[i] as Dictionary)["id"]) == mission_id:
			if i + 1 < list.size():
				return String((list[i + 1] as Dictionary)["id"])
			return ""
	return ""

## The whole debrief of a finished battle, so the screen and the tests read the
## same words.
static func build(world: RefCounted) -> Dictionary:
	if world == null:
		return {}
	var won: bool = bool(world.player_won())
	var civ_failed: bool = bool(world.civilian_failed)
	var rows: Array = objective_rows(world)
	return {
		"title": title(world),
		"side": side_name(world),
		"result": result_word(won),
		"won": won,
		"reason": reason_line(world),
		"state": panel_state(won, civ_failed),
		"stars": stars(world),
		"rows": rows,
		"stats": stat_rows(world, rows),
		"rating": rating_line(world),
		"next_mission": next_mission_id(String(world.mission_id)),
		"mission_id": String(world.mission_id),
	}
