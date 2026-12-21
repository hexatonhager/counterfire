class_name CFAttachmentUnlocks
extends RefCounted
## Unlock rules for the locked attachment parts.
## A rule names the mission that opens the part. Finishing that mission opens
## every part it holds. The plan screen refuses a locked pick and says why, and
## the settings sheet has a dev switch that opens every part for testing.
##
## The unlock state lives in the save file (CFGameSettings.unlocked_parts), so a
## part stays open after a reload. A mission win adds its parts at once.

## Part id -> the mission that opens it. Every locked part has one rule.
const RULES: Dictionary = {
	"optic_reddot": {"mission": "first_contact"},
	"stock_heavy": {"mission": "first_contact"},
	"muzzle_suppressor": {"mission": "hold_the_line"},
	"muzzle_comp": {"mission": "hold_the_line"},
	"under_bipod": {"mission": "valley_push"},
	"mag_drum": {"mission": "valley_push"},
	"optic_scope4": {"mission": "valley_ambush"},
	"under_launcher": {"mission": "valley_ambush"}
}

## The rule for a part, or an empty dictionary when the part is always open.
static func rule(part_id: String) -> Dictionary:
	if not RULES.has(part_id):
		return {}
	return (RULES[part_id] as Dictionary).duplicate()

static func has_rule(part_id: String) -> bool:
	return RULES.has(part_id)

## The mission id that opens a part, or "" when no mission is needed.
static func required_mission(part_id: String) -> String:
	if not RULES.has(part_id):
		return ""
	return String((RULES[part_id] as Dictionary).get("mission", ""))

## One-based place of a mission in the campaign list, or 0 when unknown.
static func mission_number(mission_id: String) -> int:
	var list: Array = CFMissions.all()
	for i in range(list.size()):
		if String((list[i] as Dictionary).get("id", "")) == mission_id:
			return i + 1
	return 0

static func mission_title(mission_id: String) -> String:
	return CFMissions.mission_name(mission_id)

## The plain line a locked part shows: why it is locked and what opens it,
## for example "Locked: finish mission 1, FIRST CONTACT."
static func reason(part_id: String) -> String:
	var mid: String = required_mission(part_id)
	if mid == "":
		return ""
	var num: int = mission_number(mid)
	var name: String = mission_title(mid)
	if num <= 0:
		return "Locked: finish %s." % name
	return "Locked: finish mission %d, %s." % [num, name]

## A one word summary for the padlock tag, such as "MISSION 3".
static func short_tag(part_id: String) -> String:
	var mid: String = required_mission(part_id)
	if mid == "":
		return ""
	return "MISSION %d" % mission_number(mid)

## The parts opened by the missions already finished.
static func earned_parts(completed: Array) -> Array[String]:
	var out: Array[String] = []
	for pid in RULES.keys():
		if completed.has(required_mission(String(pid))):
			out.append(String(pid))
	out.sort()
	return out

## Locked parts that no rule can open. Empty in a good build.
static func parts_without_rule() -> Array[String]:
	var out: Array[String] = []
	for pid in CFAttachments.PARTS.keys():
		if CFAttachments.is_locked(String(pid)) and not RULES.has(String(pid)):
			out.append(String(pid))
	return out

## True when the dev switch or an earned part opens this part.
static func is_open(part_id: String, unlocked: Array, dev_all: bool) -> bool:
	if dev_all:
		return true
	if not CFAttachments.is_locked(part_id):
		return true
	return unlocked.has(part_id)

## A choice set with every locked pick put back on its slot default. This is
## the guard that keeps a locked part out of the battle. With a weapon id, a
## part the weapon cannot take also falls back, so the RPG never carries a
## side rail into a mission.
static func sanitize(choice: Dictionary, unlocked: Array, dev_all: bool, weapon_id: String = "") -> Dictionary:
	var out: Dictionary = CFAttachments.normalize_for(weapon_id, choice) if weapon_id != "" else CFAttachments.normalize(choice)
	for pid in out.keys():
		var slot: String = String(pid)
		var part: String = String(out[slot])
		if part == "":
			continue
		if not is_open(part, unlocked, dev_all):
			out[slot] = CFAttachments.default_for(weapon_id, slot) if weapon_id != "" else CFAttachments.default_choice(slot)
	return out
