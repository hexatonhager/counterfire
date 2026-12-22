class_name CFPlanGear
extends RefCounted
## Scopes and attachments chosen in mission planning, before the first tick.
## The step follows the deploy step. Each squad of the player's side that can
## carry one gets a scope slot and an attachment slot. The picks are kept with
## the plan for the same match setup, and each pick changes the sim:
##
##   Scope 4x         the man sees 25 percent further, so he spots at longer range.
##   Scope red dot    no sim change; a short range sight for close work.
##   Scope iron       the default sight, no sim change.
##   Suppressor       his shots do not enter the alarm rule, so no body near his
##                    fire is found and no alarm is called from it.
##   Extended mag     1.5 times the rounds in the magazine and in the reserve.
##
## The class owns the picks and the numbers. The world owns the men.

const SCOPE_IRON: String = "iron"
const SCOPE_RED_DOT: String = "red_dot"
const SCOPE_X4: String = "x4"

const ATTACH_NONE: String = "none"
const ATTACH_SUPPRESSOR: String = "suppressor"
const ATTACH_EXT_MAG: String = "ext_mag"

## How much further a man with a 4x scope spots, as a multiplier of his sight.
const X4_SIGHT_MULT: float = 1.25
## How many rounds an extended magazine adds, as a multiplier of the weapon mag.
const EXT_MAG_MULT: float = 1.5

## Squad slot index -> scope id.
var scopes: Dictionary = {}
## Squad slot index -> attachment id.
var attachments: Dictionary = {}
## How many squad slots this plan has.
var slot_count: int = 1

func _init(p_slots: int = 1) -> void:
	slot_count = maxi(1, p_slots)
	reset()

## Every slot starts on the iron sight and no attachment.
func reset() -> void:
	scopes = {}
	attachments = {}
	for i in range(slot_count):
		scopes[i] = SCOPE_IRON
		attachments[i] = ATTACH_NONE

static func _opt(id: String, name: String, desc: String) -> Dictionary:
	return {"id": id, "name": name, "desc": desc}

static func scope_options() -> Array:
	return [
		_opt(SCOPE_IRON, "IRON SIGHT", "Default sight. No change to the man or the weapon."),
		_opt(SCOPE_RED_DOT, "RED DOT", "Fast close sight. No change to the man or the weapon."),
		_opt(SCOPE_X4, "4X SCOPE", "Sees 25 percent further. The man spots the enemy at longer range."),
	]

static func attachment_options() -> Array:
	return [
		_opt(ATTACH_NONE, "NONE", "Bare weapon. Normal rounds, normal report."),
		_opt(ATTACH_SUPPRESSOR, "SUPPRESSOR", "His shots stay out of the alarm rule. Bodies near his fire are not found."),
		_opt(ATTACH_EXT_MAG, "EXTENDED MAG", "1.5 times the rounds in the magazine and in the reserve."),
	]

static func has_scope(id: String) -> bool:
	for op in scope_options():
		if String((op as Dictionary)["id"]) == id:
			return true
	return false

static func has_attachment(id: String) -> bool:
	for op in attachment_options():
		if String((op as Dictionary)["id"]) == id:
			return true
	return false

static func scope_option(id: String) -> Dictionary:
	for op in scope_options():
		if String((op as Dictionary)["id"]) == id:
			return op
	return scope_options()[0]

static func attachment_option(id: String) -> Dictionary:
	for op in attachment_options():
		if String((op as Dictionary)["id"]) == id:
			return op
	return attachment_options()[0]

static func scope_sight_mult(id: String) -> float:
	return X4_SIGHT_MULT if id == SCOPE_X4 else 1.0

static func attachment_silent(id: String) -> bool:
	return id == ATTACH_SUPPRESSOR

static func attachment_mag_mult(id: String) -> float:
	return EXT_MAG_MULT if id == ATTACH_EXT_MAG else 1.0

## One pick on a slot. An unknown id or a slot out of range is refused.
func set_scope(slot: int, id: String) -> bool:
	if slot < 0 or slot >= slot_count or not has_scope(id):
		return false
	scopes[slot] = id
	return true

func set_attachment(slot: int, id: String) -> bool:
	if slot < 0 or slot >= slot_count or not has_attachment(id):
		return false
	attachments[slot] = id
	return true

func scope_of(slot: int) -> String:
	return String(scopes.get(slot, SCOPE_IRON))

func attachment_of(slot: int) -> String:
	return String(attachments.get(slot, ATTACH_NONE))

## Next scope in the list, wrapped. Used by the planning screen arrows.
func cycle_scope(slot: int, step: int = 1) -> String:
	var list: Array = scope_options()
	var ids: Array[String] = []
	for op in list:
		ids.append(String((op as Dictionary)["id"]))
	var at: int = ids.find(scope_of(slot))
	at = posmod(at + step, ids.size())
	set_scope(slot, ids[at])
	return ids[at]

func cycle_attachment(slot: int, step: int = 1) -> String:
	var list: Array = attachment_options()
	var ids: Array[String] = []
	for op in list:
		ids.append(String((op as Dictionary)["id"]))
	var at: int = ids.find(attachment_of(slot))
	at = posmod(at + step, ids.size())
	set_attachment(slot, ids[at])
	return ids[at]

## One line for the planning screen.
func slot_line(slot: int) -> String:
	return "%s  ·  %s" % [String(scope_option(scope_of(slot))["name"]), String(attachment_option(attachment_of(slot))["name"])]

## The plan for the match setup: [[scope, attachment], ...] by squad slot.
func plan() -> Array:
	var out: Array = []
	for i in range(slot_count):
		out.append([scope_of(i), attachment_of(i)])
	return out

## Put a saved plan back. Returns how many slots it set.
func apply_plan(saved: Array) -> int:
	var n: int = 0
	for i in range(mini(slot_count, saved.size())):
		var entry: Variant = saved[i]
		if not (entry is Array) or (entry as Array).size() < 2:
			continue
		var sc: String = String((entry as Array)[0])
		var at: String = String((entry as Array)[1])
		if set_scope(i, sc) and set_attachment(i, at):
			n += 1
	return n

## The player's squads that can carry a scope and an attachment, in unit order.
## units is an array of unit dictionaries with team and member_ids.
static func squad_units(units: Array, player_side: int) -> Array:
	var out: Array = []
	for u in units:
		var ud: Dictionary = u
		if int(ud.get("team", -1)) != player_side:
			continue
		if (ud.get("member_ids", []) as Array).is_empty():
			continue
		out.append(ud)
	return out

static func slot_count_for(units: Array, player_side: int) -> int:
	return maxi(1, squad_units(units, player_side).size())

## Apply every pick to the men of the world's player side. Returns the number of
## soldiers the plan touched.
func apply_to_world(w: SimWorld) -> int:
	if w == null:
		return 0
	var squads: Array = squad_units(w.units, w.player_side)
	var touched: int = 0
	for i in range(mini(slot_count, squads.size())):
		var sight: float = scope_sight_mult(scope_of(i))
		var silent: bool = attachment_silent(attachment_of(i))
		var mag_mult: float = attachment_mag_mult(attachment_of(i))
		var members: Array = (squads[i] as Dictionary)["member_ids"]
		for mid in members:
			var idx: int = int(mid)
			if idx < 0 or idx >= w.soldiers.size():
				continue
			var s: CFSoldier = w.soldiers[idx]
			s.sight_factor = sight
			s.silenced = silent
			if mag_mult != 1.0 and s.mag_size > 0:
				var new_mag: int = int(round(float(s.mag_size) * mag_mult))
				var new_res: int = int(round(float(s.reserve_max) * mag_mult))
				s.mag_size = new_mag
				s.reserve_max = new_res
				s.ammo_in_mag = new_mag
				s.ammo_reserve = new_res
			touched += 1
	return touched
