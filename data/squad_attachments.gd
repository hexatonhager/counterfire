class_name CFSquadAttachments
extends RefCounted
## Scopes and barrel or gear picked per squad in the pre-match force screen.
##
## Each squad kind carries a fixed attachment set: one scope slot and one gear
## slot. The sets are small and fixed on purpose, so a squad never carries
## something its roster cannot use:
##   rifle squad     scope off / iron / ACOG      gear off / sling / laser
##   special forces  scope off / ACOG / thermal   gear off / suppressor / bipod
##   heavy weapons   scope off / sight            gear off / mount
##   recon squad     scope off / thermal          gear off
##   bomber team     no scope                     gear off
## The assault squad, the anti-armor squad and the RPG cell use the rifle set,
## the leader and the armour slots carry none.
##
## Attachments cost no budget points: CFSquadBudget reads the force exactly as
## before. The effect numbers are picker words only, the same way the squad
## prices are. They say what a choice does in plain numbers, and no man, gun or
## vehicle changes when the battle starts.
##
## A choice is saved per squad for the mission in the loadout, and the battle
## keeps the picks so the roster can show them. Nothing chosen means the off
## entry.

## The two slots, in the order the panel shows them.
const SLOT_SCOPE: String = "scope"
const SLOT_GEAR: String = "gear"
const SLOT_ORDER: Array = ["scope", "gear"]
const SLOT_LABEL: Dictionary = {"scope": "SCOPE", "gear": "BARREL OR GEAR"}
## The entry that fits nothing.
const OFF: String = "off"

## Fixed sets per squad kind. An empty list means the squad has no such slot.
const SETS: Dictionary = {
	"rifle": {
		"scope": ["off", "iron", "acog"],
		"gear": ["off", "sling", "laser"],
	},
	"special_forces": {
		"scope": ["off", "acog", "thermal"],
		"gear": ["off", "suppressor", "bipod"],
	},
	"heavy": {
		"scope": ["off", "sight"],
		"gear": ["off", "mount"],
	},
	"recon": {
		"scope": ["off", "thermal"],
		"gear": ["off"],
	},
	"suicide_bomber": {
		"scope": [],
		"gear": ["off"],
	},
}

## Full name in the panel, short word on the picker row.
const NAMES: Dictionary = {
	"off": "NONE",
	"iron": "IRON SIGHTS",
	"acog": "ACOG SCOPE",
	"thermal": "THERMAL SCOPE",
	"sight": "REFLEX SIGHT",
	"sling": "SLING",
	"laser": "LASER",
	"suppressor": "SUPPRESSOR",
	"bipod": "BIPOD",
	"mount": "RAIL MOUNT",
}

const SHORTS: Dictionary = {
	"off": "",
	"iron": "IRON",
	"acog": "ACOG",
	"thermal": "THERM",
	"sight": "SIGHT",
	"sling": "SLING",
	"laser": "LASER",
	"suppressor": "SUPP",
	"bipod": "BIPOD",
	"mount": "MOUNT",
}

## What each choice does, in plain numbers. Range in metres, accuracy and
## spotting in percent. The off entry does nothing.
const EFFECTS: Dictionary = {
	"scope:off": {"range": 0, "accuracy": 0, "spotting": 0},
	"scope:iron": {"range": 4, "accuracy": 0, "spotting": 0},
	"scope:acog": {"range": 12, "accuracy": 2, "spotting": 3},
	"scope:thermal": {"range": 8, "accuracy": 0, "spotting": 14},
	"scope:sight": {"range": 2, "accuracy": 6, "spotting": 0},
	"gear:off": {"range": 0, "accuracy": 0, "spotting": 0},
	"gear:sling": {"range": 0, "accuracy": 2, "spotting": 0},
	"gear:laser": {"range": 0, "accuracy": 6, "spotting": 2},
	"gear:suppressor": {"range": 2, "accuracy": 4, "spotting": 0},
	"gear:bipod": {"range": 0, "accuracy": 10, "spotting": 0},
	"gear:mount": {"range": 0, "accuracy": 8, "spotting": 0},
}

## The way a choice is written in the effect line, one part per number.
const EFFECT_PARTS: Dictionary = {
	"range": "range + %d m",
	"accuracy": "accuracy + %d %%",
	"spotting": "spotting + %d %%",
}

## The attachment kind of a picker option, or "" when the slot carries none.
static func kind_for(option_id: String) -> String:
	match option_id:
		"rifle", "assault", "at":
			return "rifle"
		"recon":
			return "recon"
		"heavy":
			return "heavy"
		"special_forces":
			return "special_forces"
		"suicide_bomber":
			return "suicide_bomber"
	return ""

## True when a picker option carries attachments.
static func has_attachments(option_id: String) -> bool:
	return kind_for(option_id) != ""

## The slot list of a squad kind: only the slots the set fills.
static func slots_for(option_id: String) -> Array:
	var kind: String = kind_for(option_id)
	if not SETS.has(kind):
		return []
	var out: Array = []
	for slot in SLOT_ORDER:
		var opts: Array = (SETS[kind] as Dictionary).get(slot, [])
		if not opts.is_empty():
			out.append(slot)
	return out

## The choices of one slot for a squad kind, in panel order.
static func options_for(option_id: String, slot: String) -> Array:
	var kind: String = kind_for(option_id)
	if not SETS.has(kind):
		return []
	return ((SETS[kind] as Dictionary).get(slot, []) as Array).duplicate()

## True when the squad kind offers this slot.
static func has_slot(option_id: String, slot: String) -> bool:
	return options_for(option_id, slot).size() > 0

## True when the squad kind offers this choice on this slot.
static func is_choice(option_id: String, slot: String, choice: String) -> bool:
	return options_for(option_id, slot).has(choice)

## The set a squad starts with: the off entry on every slot it has.
static func default_for(option_id: String) -> Dictionary:
	var out: Dictionary = {}
	for slot in slots_for(option_id):
		out[slot] = OFF
	return out

## One squad's picks, with every unknown or missing entry read as the off entry.
static func validate(option_id: String, raw: Variant) -> Dictionary:
	var out: Dictionary = default_for(option_id)
	if not (raw is Dictionary):
		return out
	var src: Dictionary = raw
	for slot in slots_for(option_id):
		var want: String = String(src.get(slot, OFF))
		if options_for(option_id, slot).has(want):
			out[slot] = want
		else:
			out[slot] = OFF
	return out

## Every slot's picks, one entry per picker row. A row that changed kind keeps
## only the entries the new set still offers, and otherwise reads as off.
static func validate_all(slot_list: Array, choices: Array, raw: Variant) -> Array:
	var out: Array = []
	for i in range(slot_list.size()):
		var choice_id: String = String(choices[i]) if i < choices.size() else ""
		var raw_row: Variant = null
		if raw is Array and i < (raw as Array).size():
			raw_row = (raw as Array)[i]
		out.append(validate(choice_id, raw_row))
	return out

## True when the squad carries nothing but the off entry.
static func all_off(option_id: String, picks: Variant) -> bool:
	if not (picks is Dictionary):
		return true
	for slot in slots_for(option_id):
		if String((picks as Dictionary).get(slot, OFF)) != OFF:
			return false
	return true

## The next choice on a slot in a direction, wrapping around. Attachments cost
## nothing, so every choice is always open.
static func step(option_id: String, slot: String, current: String, delta: int) -> String:
	var opts: Array = options_for(option_id, slot)
	if opts.is_empty() or delta == 0:
		return current
	var ci: int = opts.find(current)
	if ci < 0:
		ci = 0
	return String(opts[posmod(ci + delta, opts.size())])

## The short words the picker row shows after the squad, as "ACOG  LASER".
## Nothing fitted gives "".
static func row_text(option_id: String, picks: Variant) -> String:
	if not (picks is Dictionary):
		return ""
	var parts: Array = []
	for slot in slots_for(option_id):
		var id: String = String((picks as Dictionary).get(slot, OFF))
		if id == OFF:
			continue
		parts.append(String(SHORTS.get(id, id.to_upper())))
	return "  ".join(parts)

## The full name of a choice for the panel.
static func name_for(choice: String) -> String:
	return String(NAMES.get(choice, choice.to_upper()))

## The effect of one choice, as its plain numbers.
static func effect_for(slot: String, choice: String) -> Dictionary:
	return (EFFECTS.get("%s:%s" % [slot, choice], {"range": 0, "accuracy": 0, "spotting": 0}) as Dictionary).duplicate()

## The plain effect line the panel shows for a choice, as
## "range + 12 m  ·  accuracy + 2 %  ·  spotting + 3 %". The off entry says
## what it is, so the row is never blank.
static func effect_line(slot: String, choice: String) -> String:
	if choice == OFF:
		return "nothing fitted"
	var e: Dictionary = effect_for(slot, choice)
	var parts: Array = []
	for key in ["range", "accuracy", "spotting"]:
		var n: int = int(e.get(key, 0))
		if n != 0:
			parts.append(String(EFFECT_PARTS[key]) % n)
	if parts.is_empty():
		return "nothing fitted"
	return "  ·  ".join(parts)

## The panel's rows for a squad option: each slot with its label and every
## choice, so the screen only draws what this returns.
static func panel_rows(option_id: String) -> Array:
	var out: Array = []
	for slot in slots_for(option_id):
		var choices: Array = []
		for id in options_for(option_id, slot):
			choices.append({
				"id": String(id),
				"name": name_for(String(id)),
				"short": String(SHORTS.get(String(id), "")),
				"effect": effect_line(slot, String(id)),
			})
		out.append({"slot": slot, "label": String(SLOT_LABEL.get(slot, slot.to_upper())), "choices": choices})
	return out

## Attachments never cost budget points. The budget reads the force as before.
static func cost_points(_option_id: String = "") -> int:
	return 0

## The force's picks in one line for the detail panel, or "" when it carries none.
static func squad_line(option_id: String, picks: Variant) -> String:
	if not has_attachments(option_id):
		return ""
	var parts: Array = []
	for slot in slots_for(option_id):
		var id: String = String((picks as Dictionary).get(slot, OFF)) if picks is Dictionary else OFF
		parts.append("%s: %s" % [String(SLOT_LABEL.get(slot, slot.to_upper())), name_for(id)])
	return "  ·  ".join(parts)
