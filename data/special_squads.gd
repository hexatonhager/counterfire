class_name CFSpecialSquads
extends RefCounted
## Special squads for Counterfire. Two squad kinds differ by rules, not by art.
## Special forces: 8 elite men with light kit, faster on foot and more accurate,
## with one machine gun, one marksman and one grenade role, and no launcher. It
## costs more than a rifle squad. Only a grand battle has 8 slots in a squad, so
## a smaller battle fills the men the slot holds.
## Suicide bomber team: 3 men, each with a vest and a pistol and no other weapon.
## Each man walks fast at the nearest enemy and blows up within 40 px of an enemy
## man or vehicle. Focused fire stops him before he gets there, and a man shot
## dead never explodes. One who reaches the enemy does not blow up beside his own
## squad or a civilian: only an enemy man, an enemy vehicle or a building sets
## him off.
## Side rule (v0.25.3): suicide bombers may only be put in an insurgent-side
## force, and special forces may only be put in a US-side force. The picker still
## lists both kinds for both sides so a player sees what the other side can
## have; an option the side cannot have is marked allowed = false, is skipped by
## the picker and is never saved or deployed. Old saves that hold a forbidden
## kind load as the side's default squad.
## Both kinds count against the 32-man squad cap per side.

const SQUAD_CAP: int = 32
const SPECIAL_FORCES_ID: String = "special_forces"
const SUICIDE_BOMBER_ID: String = "suicide_bomber"
## The one side each special kind may be fielded by.
const ALLOWED_SIDE: Dictionary = {
	SPECIAL_FORCES_ID: CF.Team.US,
	SUICIDE_BOMBER_ID: CF.Team.INS,
}
const SPECIAL_FORCES_SIZE: int = 8
const BOMBER_SIZE: int = 3

const SPECIAL_MOVE_FACTOR: float = 1.35
const SPECIAL_ACCURACY_FACTOR: float = 1.45
## Hidden units cannot be spotted past this range until they fire.
const SPECIAL_HIDE_RANGE_M: float = 90.0
## A shot keeps a hidden unit visible for this long.
const SPECIAL_REVEAL_S: float = 2.5
## Elite men hold their nerve better than a rifle squad.
const ELITE_MORALE_BONUS: float = 12.0

## Special forces hit a building harder with the same bullet: every small arms
## hit on a wall, window or core does this much damage.
const SPECIAL_BUILDING_DAMAGE_FACTOR: float = 1.8

## Fast on foot: a bomber crosses the street quicker than a rifleman.
const BOMBER_MOVE_FACTOR: float = 1.2
const BOMBER_HEALTH: float = 100.0
## A bomber sets the vest off this close to an enemy man or vehicle.
const BOMBER_REACH_PX: float = 40.0
## The blast hurts everyone inside this radius, weakest at the edge.
const BOMBER_BLAST_RADIUS_PX: float = 60.0
const BOMBER_BLAST_DAMAGE: float = 140.0
const BOMBER_RETARGET_S: float = 0.6

## Cost of one squad of each kind, in points, for the day the game spends points
## on a force. Nothing spends them yet: the loadout slots are fixed. The rifle
## squad is the yardstick, so special forces cost more and a bomber team less.
const COST: Dictionary = {
	"rifle": 6,
	"assault": 7,
	"heavy": 8,
	"recon": 7,
	"at": 10,
	"leader_rifle": 1,
	"leader_assault": 1,
	"leader_marksman": 1,
	"leader_heavy": 1,
	"special_forces": 11,
	"suicide_bomber": 4,
	"mrap": 7,
	"light_armour": 8,
}

static func ids() -> Array:
	return [SPECIAL_FORCES_ID, SUICIDE_BOMBER_ID]

## Points one squad of this kind costs, or 0 for a kind with no price yet.
static func cost_for(option_id: String) -> int:
	return int(COST.get(option_id, 0))

## True when this kind costs more than a plain rifle squad.
static func costs_more_than_rifle(option_id: String) -> bool:
	return cost_for(option_id) > cost_for("rifle")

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

## The men this kind puts on the field when the slot holds this many.
static func men_in_slot(option_id: String, slot_men: int) -> int:
	var want: int = size_for(option_id)
	if want <= 0:
		return slot_men
	return mini(want, slot_men)

## True when this side may field this special kind. Every other option is
## allowed on both sides.
static func allowed_for_side(option_id: String, side: int) -> bool:
	if not ALLOWED_SIDE.has(option_id):
		return true
	return int(ALLOWED_SIDE[option_id]) == side

## The line the picker shows for a kind this side cannot have, or "".
static func unavailable_text(option_id: String, side: int) -> String:
	if allowed_for_side(option_id, side):
		return ""
	var who: String = "US FORCES" if side == CF.Team.US else "INSURGENT FORCES"
	var what: String = "SUICIDE BOMBERS" if option_id == SUICIDE_BOMBER_ID else "SPECIAL FORCES"
	return "%s CANNOT FIELD %s" % [who, what]

## Loadout screen entries for both squad kinds of one side. A kind the side
## cannot have stays in the list, marked allowed = false with the reason, so the
## slot shows what the side cannot have; the picker skips it.
static func options(side: int, count: int) -> Array:
	var men: int = men_in_slot(SPECIAL_FORCES_ID, count)
	var sf_side: int = side if allowed_for_side(SPECIAL_FORCES_ID, side) else CF.Team.US
	var out: Array = [{
		"id": SPECIAL_FORCES_ID,
		"name": "SPECIAL FORCES",
		"desc": "Elite squad with light kit: one machine gun, one marksman and one grenade role, no launcher. Moves faster, shoots straighter and stays hidden until it fires or comes close. Costs more than a rifle squad. Counts %d men against the 32-man cap." % men,
		"roles": CFLoadouts.squad_roles_text(sf_side, SPECIAL_FORCES_ID, men),
		"allowed": allowed_for_side(SPECIAL_FORCES_ID, side),
		"unavailable": unavailable_text(SPECIAL_FORCES_ID, side),
	}]
	var bmen: int = men_in_slot(SUICIDE_BOMBER_ID, count)
	var bm_side: int = side if allowed_for_side(SUICIDE_BOMBER_ID, side) else CF.Team.INS
	out.append({
		"id": SUICIDE_BOMBER_ID,
		"name": "SUICIDE BOMBER",
		"desc": "Each man has a vest and a pistol, no other weapon. He walks fast at the nearest enemy and blows up within 40 px of a man or a vehicle. Shot before he gets there, he does not explode. Counts %d men against the 32-man cap." % bmen,
		"roles": CFLoadouts.squad_roles_text(bm_side, SUICIDE_BOMBER_ID, bmen),
		"allowed": allowed_for_side(SUICIDE_BOMBER_ID, side),
		"unavailable": unavailable_text(SUICIDE_BOMBER_ID, side),
	})
	return out

## Change a built roster in place for one of the two special kinds. The roster
## keeps the size the slot holds: 8 men in a grand battle, fewer in a small one.
## Returns true when this option is a special squad, so the caller stops.
static func apply_to_roster(roster: Array, option_id: String, side: int) -> bool:
	if not is_special(option_id):
		return false
	# A kind this side cannot have never changes the roster: the slot stays a
	# plain squad, so no AI setup or old save can put it on the wrong side.
	if not allowed_for_side(option_id, side):
		return true
	if roster.is_empty():
		return true
	var base_name: String = String((roster[0] as Dictionary).get("name", "SQUAD"))
	var faction: String = String((roster[0] as Dictionary).get("faction", "us_army" if side == CF.Team.US else "insurgents"))
	var us: bool = side == CF.Team.US
	if option_id == SPECIAL_FORCES_ID:
		while roster.size() > SPECIAL_FORCES_SIZE:
			roster.pop_back()
		var lmg: String = "saw" if us else "rpk"
		var marks: String = "m14" if us else "sks"
		var light: String = "mp5" if us else "ak"
		for i in range(roster.size()):
			var e: Dictionary = roster[i]
			e["leader"] = i == 0
			e["medic"] = false
			e["engineer"] = false
			e["medkits"] = 0
			e["special_forces"] = true
			e["elite"] = true
			e["move_factor"] = SPECIAL_MOVE_FACTOR
			e["accuracy_factor"] = SPECIAL_ACCURACY_FACTOR
			e["faction"] = faction
			e["grenades"] = 0
			e["smokes"] = 1
			match i:
				0:
					e["weapon"] = light
					e["role"] = "Special Forces Leader"
					e["smokes"] = 2
				1:
					e["weapon"] = lmg
					e["role"] = "Machine Gunner"
				2:
					e["weapon"] = marks
					e["role"] = "Marksman"
				3:
					e["weapon"] = light
					e["role"] = "Grenadier"
					e["grenades"] = 2
				_:
					e["weapon"] = light
					e["role"] = "Assault Operator"
		# No launcher in a special forces squad, whatever the slot held before.
		for e2 in roster:
			var d: Dictionary = e2
			if String(d.get("weapon", "")) in ["rpg", "atgm", "recoilless"]:
				d["weapon"] = light
		return true
	# Suicide bomber team: every man carries the vest, a pistol and nothing else.
	var slot_men: int = maxi(roster.size(), 1)
	roster.clear()
	var men: int = mini(BOMBER_SIZE, slot_men)
	for i in range(men):
		roster.append({
			"name": "%s %d" % [base_name, i + 1] if i > 0 else base_name,
			"rank": "",
			"role": "Suicide Bomber",
			"weapon": "",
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
	if is_special(option_id):
		return men_in_slot(option_id, default_men)
	return default_men

## Men one side may put on the field at this battle size. The 32-man cap is
## kept for grand battles and everything smaller; a field army holds 32 squads
## of 12, so its cap is that many men.
static func cap_for_size(size: int) -> int:
	var n: int = CF.normalize_battle_size(size)
	if n >= CF.SIZE_ARMY:
		return CF.men_per_side_for_size(CF.SIZE_ARMY)
	return SQUAD_CAP

## Total men one side puts on the field for a full set of slot choices.
static func total_men(side: int, size: int, choices: Array, mode: String = "firefight") -> int:
	var slots: Array = CFLoadouts.slots(side, mode, size)
	var defaults: Array = CFLoadouts.default_choices(side, mode, size)
	var per_squad: int = CF.men_per_squad_for_size(size)
	var total: int = 0
	for i in range(slots.size()):
		var slot: Dictionary = slots[i]
		if String(slot.get("id", "")) == "armor":
			continue
		var opt: String = String(choices[i]) if i < choices.size() else String(defaults[i])
		total += men_for(opt, per_squad)
	return total

## True when the side stays at or under the cap for this battle size.
static func cap_ok(side: int, size: int, choices: Array, mode: String = "firefight") -> bool:
	return total_men(side, size, choices, mode) <= cap_for_size(size)
