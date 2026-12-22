class_name CFSpecialSquads
extends RefCounted
## Special squads for Counterfire. Two squad kinds differ by rules, not by art.
## Special forces: a small squad, faster on foot, more accurate, and hidden from
## the enemy until it fires or comes within close range.
## Suicide bomber: one man, slow, never shoots, walks to the nearest enemy squad
## or building and detonates on contact for heavy damage. Focused fire can stop
## him before he reaches the target.
## Both kinds are pickable for a squad slot in skirmish and custom games and both
## count against the 32-man squad cap per side.

const SQUAD_CAP: int = 32
const SPECIAL_FORCES_ID: String = "special_forces"
const SUICIDE_BOMBER_ID: String = "suicide_bomber"
const SPECIAL_FORCES_SIZE: int = 4
const BOMBER_SIZE: int = 1

const SPECIAL_MOVE_FACTOR: float = 1.35
const SPECIAL_ACCURACY_FACTOR: float = 1.45
## Hidden units cannot be spotted past this range until they fire.
const SPECIAL_HIDE_RANGE_M: float = 90.0
## A shot keeps a hidden unit visible for this long.
const SPECIAL_REVEAL_S: float = 2.5

## Special forces hit a building harder with the same bullet: every small arms
## hit on a wall, window or core does this much damage.
const SPECIAL_BUILDING_DAMAGE_FACTOR: float = 1.8

const BOMBER_MOVE_FACTOR: float = 0.55
const BOMBER_HEALTH: float = 100.0
const BOMBER_CONTACT_M: float = 16.0
const BOMBER_BLAST_RADIUS_M: float = 95.0
const BOMBER_BLAST_DAMAGE: float = 140.0
const BOMBER_RETARGET_S: float = 0.6

static func ids() -> Array:
	return [SPECIAL_FORCES_ID, SUICIDE_BOMBER_ID]

## How much a bullet from this shooter hurts a building.
static func building_damage_factor(is_special_forces: bool) -> float:
	return SPECIAL_BUILDING_DAMAGE_FACTOR if is_special_forces else 1.0

static func is_special(option_id: String) -> bool:
	return option_id == SPECIAL_FORCES_ID or option_id == SUICIDE_BOMBER_ID

static func size_for(option_id: String) -> int:
	match option_id:
		SPECIAL_FORCES_ID:
			return SPECIAL_FORCES_SIZE
		SUICIDE_BOMBER_ID:
			return BOMBER_SIZE
	return 0

## Loadout screen entries for both squad kinds of one side.
static func options(side: int, count: int) -> Array:
	var us: bool = side == CF.Team.US
	var out: Array = []
	out.append({
		"id": SPECIAL_FORCES_ID,
		"name": "SPECIAL FORCES",
		"desc": "Small elite squad. Moves faster, shoots straighter and stays hidden until it fires or comes close. Counts %d men against the 32-man cap." % SPECIAL_FORCES_SIZE,
		"roles": "%d SOLDIERS · Special Forces Leader %s · Marksman %s · 2 riflemen %s · fast move · high accuracy · hidden until they fire or close in" % [
			SPECIAL_FORCES_SIZE,
			"MP5" if us else "AK",
			"M14" if us else "SKS",
			"MP5" if us else "AK",
		],
	})
	out.append({
		"id": SUICIDE_BOMBER_ID,
		"name": "SUICIDE BOMBER",
		"desc": "One man. Slow, never shoots, walks to the nearest enemy squad or building and blows up on contact. Heavy damage. Focused fire can stop him. Counts 1 man against the 32-man cap." ,
		"roles": "1 SOLDIER · Suicide Bomber · no weapon · slow move · detonates on contact · dies to focused fire",
	})
	return out

## Change a built roster in place for one of the two special kinds.
## Returns true when this option is a special squad, so the caller stops.
static func apply_to_roster(roster: Array, option_id: String, side: int) -> bool:
	if not is_special(option_id):
		return false
	if roster.is_empty():
		return true
	var base_name: String = String((roster[0] as Dictionary).get("name", "SQUAD"))
	var faction: String = String((roster[0] as Dictionary).get("faction", "us_army" if side == CF.Team.US else "insurgents"))
	var us: bool = side == CF.Team.US
	if option_id == SPECIAL_FORCES_ID:
		while roster.size() > SPECIAL_FORCES_SIZE:
			roster.pop_back()
		for i in range(roster.size()):
			var e: Dictionary = roster[i]
			e["leader"] = i == 0
			e["medic"] = false
			e["engineer"] = false
			e["medkits"] = 0
			e["special_forces"] = true
			e["move_factor"] = SPECIAL_MOVE_FACTOR
			e["accuracy_factor"] = SPECIAL_ACCURACY_FACTOR
			e["faction"] = faction
			e["smokes"] = 2 if i == 0 else 1
			if i == 0:
				e["weapon"] = "mp5" if us else "ak"
				e["role"] = "Special Forces Leader"
			elif i == 1:
				e["weapon"] = "mp5" if us else "ak"
				e["role"] = "Assault Operator"
			elif i == 2:
				e["weapon"] = "m14" if us else "sks"
				e["role"] = "Marksman"
			else:
				e["weapon"] = "mp5" if us else "ak"
				e["role"] = "Breacher"
		return true
	roster.clear()
	roster.append({
		"name": base_name,
		"rank": "",
		"role": "Suicide Bomber",
		"weapon": "carbine" if us else "ak",
		"faction": faction,
		"leader": false,
		"medic": false,
		"engineer": false,
		"medkits": 0,
		"grenades": 0,
		"smokes": 0,
		"bomber": true,
		"move_factor": BOMBER_MOVE_FACTOR,
		"health": BOMBER_HEALTH,
	})
	return true

## Men one slot puts on the field for a chosen option.
static func men_for(option_id: String, default_men: int) -> int:
	var special: int = size_for(option_id)
	if special > 0:
		return special
	return default_men

## Total men one side puts on the field for a full set of slot choices.
static func total_men(side: int, size: int, choices: Array, mode: String = "firefight") -> int:
	var slots: Array = CFLoadouts.slots(side, mode, size)
	var defaults: Array = CFLoadouts.default_choices(side, mode, size)
	var n: int = CF.normalize_battle_size(size)
	var per_squad: int = 8 if n >= CF.SIZE_GRAND else (1 if n == CF.SIZE_DUEL else 6)
	var total: int = 0
	for i in range(slots.size()):
		var slot: Dictionary = slots[i]
		if String(slot.get("id", "")) == "armor":
			continue
		var opt: String = String(choices[i]) if i < choices.size() else String(defaults[i])
		total += men_for(opt, per_squad)
	return total

## True when the side stays at or under the 32-man cap.
static func cap_ok(side: int, size: int, choices: Array, mode: String = "firefight") -> bool:
	return total_men(side, size, choices, mode) <= SQUAD_CAP
