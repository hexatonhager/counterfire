class_name CFSquadBudget
extends RefCounted
## Squad budget for the pre-match picker. Every force has a point cost and the
## map gives a point budget. A squad the budget cannot pay for is greyed out in
## the picker and cannot be picked, and the start button stays off until the
## spend fits the budget.
##
## The yardstick is the rifle squad at 4 points. Special forces and heavy
## weapons cost more, a bomber team costs the same as a rifle squad, and the
## armour options cost the most. Every number here is a picker number: nothing
## in the simulation reads it, and no man, gun or vehicle changes.
##
## The budget itself lives in CFFactions.MAP_BUDGET, one point total per map, so
## a mission uses the budget of the map it fights on. The Test map starts at 24.

## Cost of one squad kind or one armour option, in points.
const COST: Dictionary = {
	"rifle": 4,
	"assault": 4,
	"recon": 4,
	"at": 7,
	"heavy": 12,
	"special_forces": 11,
	"suicide_bomber": 4,
	"halberd_team": 8,
	"halberd_assault": 8,
	"leader_rifle": 1,
	"leader_assault": 1,
	"leader_marksman": 1,
	"leader_heavy": 1,
	# Armour slot: one vehicle per pick. One MRAP 7, one scout armoured car 8.
	"mrap": 7,
	"light_armour": 8,
}

## A kind with no price in the table still costs something: a rifle squad.
const FALLBACK_COST: int = 4
## Budget of a map the table does not name.
const DEFAULT_BUDGET: int = 24

## Points one squad of this kind costs.
static func cost_for(option_id: String) -> int:
	var canon: String = CFLoadouts.canonical_armour(option_id)
	if COST.has(canon):
		return int(COST[canon])
	return FALLBACK_COST

## True when the table names a price for this kind.
static func has_cost(option_id: String) -> bool:
	return COST.has(CFLoadouts.canonical_armour(option_id))

## Point budget of a map, read from the map table.
static func budget_for_map(map_id: String) -> int:
	return int(CFFactions.MAP_BUDGET.get(map_id, DEFAULT_BUDGET))

## A field army is eight grand-battle forces on one field, so its map budget is
## eight times the map's own budget. Every other size keeps the map budget as it
## was, so no force that could deploy before reads a different number now.
const ARMY_BUDGET_SCALE: int = 8

## How many times the map budget a battle size may spend.
static func budget_scale(size: int) -> int:
	return ARMY_BUDGET_SCALE if CF.normalize_battle_size(size) >= CF.SIZE_ARMY else 1

## Point budget of a map for one battle size. A field army gets eight times the
## map budget because it fields eight times the squads of a grand battle.
static func budget_for_map_size(map_id: String, size: int) -> int:
	return budget_for_map(map_id) * budget_scale(size)

## What the fixed slots of a battle size cost when every one of them holds the
## force it starts with. The bigger of the two sides is the floor: a budget below
## it would flag every row of a default force as over budget and leave the player
## no way to start.
static func fixed_slot_floor(size: int, mode: String = "firefight") -> int:
	var top: int = 0
	for side in [CF.Team.US, CF.Team.INS]:
		var slot_list: Array = CFLoadouts.slots(side, mode, size)
		var cost: int = spend(slot_list, CFLoadouts.default_choices(side, mode, size))
		top = maxi(top, cost)
	return top

## The point budget a battle really gets: the map budget for its size, but never
## less than the fixed slots of that size cost. Every caller reads the budget
## here, so the picker, the briefing and the simulation always agree.
static func battle_budget(map_id: String, size: int, mode: String = "firefight") -> int:
	return maxi(budget_for_map_size(map_id, size), fixed_slot_floor(size, mode))

## Points the picked force spends.
static func spend(slot_list: Array, choices: Array) -> int:
	var total: int = 0
	for i in range(slot_list.size()):
		if i >= choices.size():
			break
		var id: String = String(choices[i])
		if id == "":
			continue
		total += cost_for(id)
	return total

## Points still free once the force is paid for. Never below 0.
static func remaining(budget: int, slot_list: Array, choices: Array) -> int:
	return maxi(0, budget - spend(slot_list, choices))

## Points the force would spend with one slot set to another kind.
static func spend_with(slot_list: Array, choices: Array, slot_index: int, option_id: String) -> int:
	var total: int = 0
	for i in range(slot_list.size()):
		if i >= choices.size():
			break
		var id: String = String(choices[i])
		if i == slot_index:
			id = option_id
		if id == "":
			continue
		total += cost_for(id)
	return total

## True when the budget can pay for the force with that one slot changed.
static func can_pay(budget: int, slot_list: Array, choices: Array, slot_index: int, option_id: String) -> bool:
	return spend_with(slot_list, choices, slot_index, option_id) <= budget

## True when the picked force is inside the budget.
static func within_budget(budget: int, slot_list: Array, choices: Array) -> bool:
	return spend(slot_list, choices) <= budget

## True when the force is over the budget.
static func over_budget(budget: int, slot_list: Array, choices: Array) -> bool:
	return not within_budget(budget, slot_list, choices)

## True when a slot holds a kind the budget cannot pay for, as a saved loadout
## made under a smaller budget can. The picker greys that row out.
static func slot_unpaid(budget: int, slot_list: Array, choices: Array, slot_index: int) -> bool:
	if slot_index < 0 or slot_index >= choices.size():
		return false
	if String(choices[slot_index]) == "":
		return false
	return not can_pay(budget, slot_list, choices, slot_index, String(choices[slot_index]))

## The next option in a direction the budget can pay for, or the current kind
## when no option in that direction fits. Gaps are skipped, so one tap never
## lands on a squad the force cannot pay for.
static func step_choice(budget: int, slot_list: Array, choices: Array, slot_index: int, delta: int) -> String:
	if slot_index < 0 or slot_index >= slot_list.size() or slot_index >= choices.size():
		return ""
	var opts: Array = (slot_list[slot_index] as Dictionary).get("options", [])
	if opts.is_empty() or delta == 0:
		return String(choices[slot_index])
	var cur: String = String(choices[slot_index])
	var ci: int = 0
	for oi in range(opts.size()):
		if String((opts[oi] as Dictionary).get("id", "")) == cur:
			ci = oi
			break
	for step in range(1, opts.size() + 1):
		var ni: int = posmod(ci + delta * step, opts.size())
		var nop: Dictionary = opts[ni]
		# A kind this side cannot have is skipped: it stays in the list so the
		# slot shows it, but no step can land on it.
		if not bool(nop.get("allowed", true)):
			continue
		var nid: String = String(nop.get("id", ""))
		if can_pay(budget, slot_list, choices, slot_index, nid):
			return nid
	# Nothing in that direction fits: the pick stays where it was.
	return cur

## Points a list of picks spends, with no slot list in hand. Used where a force
## is read back from the settings save.
static func spend_choices(choices: Array) -> int:
	var total: int = 0
	for id in choices:
		var cid: String = String(id)
		if cid == "":
			continue
		total += cost_for(cid)
	return total

## What a force spends with its scopes and gear fitted. Attachments cost no
## points, so this is the same sum as spend(). The picker and SimWorld both read
## the spend here, so the rule lives in one place.
static func spend_with_attachments(slot_list: Array, choices: Array, _attachments: Array = []) -> int:
	return spend(slot_list, choices)

## The one line the picker shows for the force, as "POINTS 26 OF 24".
static func points_text(spend_points: int, budget: int) -> String:
	return "POINTS %d OF %d" % [spend_points, budget]

## True when the force may deploy: at least one squad is picked and the spend
## fits the budget. The START button stays off until this is true.
static func start_ready(budget: int, slot_list: Array, choices: Array) -> bool:
	var picked: int = 0
	for i in range(mini(slot_list.size(), choices.size())):
		if String(choices[i]) != "":
			picked += 1
	if picked == 0:
		return false
	return within_budget(budget, slot_list, choices)

## The reason the start button is off, or "" when the force may deploy.
static func start_block_text(budget: int, slot_list: Array, choices: Array) -> String:
	var picked: int = 0
	for i in range(mini(slot_list.size(), choices.size())):
		if String(choices[i]) != "":
			picked += 1
	if picked == 0:
		return "PICK A SQUAD FIRST"
	if over_budget(budget, slot_list, choices):
		return "OVER BUDGET  ·  %d POINTS TOO MANY" % (spend(slot_list, choices) - budget)
	return ""

## The AI force for one side. The AI runs the table's own default setup when the
## budget pays for it, which it does on every map. When a budget is too small
## the AI takes the dearest kind it can still pay for on each slot, cheapest
## first, so its spend never goes over the budget.
static func ai_choices(slot_list: Array, budget: int, defaults: Array = []) -> Array:
	var out: Array = []
	var left: int = budget
	for i in range(slot_list.size()):
		var opts2: Array = (slot_list[i] as Dictionary).get("options", [])
		if opts2.is_empty():
			out.append("")
			continue
		var pick: String = ""
		var pref: String = String(defaults[i]) if i < defaults.size() else String((opts2[0] as Dictionary).get("id", ""))
		var pref_ok: bool = false
		for op0 in opts2:
			var od0: Dictionary = op0
			if String(od0.get("id", "")) == pref and bool(od0.get("allowed", true)):
				pref_ok = true
				break
		if pref_ok and cost_for(pref) <= left:
			pick = pref
		else:
			# Dearest kind on this slot the budget still pays for, of the kinds
			# this side may field.
			for op in opts2:
				var od: Dictionary = op
				if not bool(od.get("allowed", true)):
					continue
				var oid: String = String(od.get("id", ""))
				if cost_for(oid) <= left:
					if pick == "" or cost_for(oid) > cost_for(pick):
						pick = oid
		if pick == "":
			# Not one kind on this slot fits. The AI fields plain men here and
			# spends nothing, so its force still never goes over the budget.
			out.append("")
			continue
		left -= cost_for(pick)
		out.append(pick)
	return out
