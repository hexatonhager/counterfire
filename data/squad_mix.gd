class_name CFSquadMix
extends RefCounted
## Squad weapon mix, written from the Firefight mod's 34 squad dump.
##
## The mod gives most of its infantry squads a machine gun, a grenade launcher
## and an RPG inside the same squad. Counterfire has no grenade launcher gun, so
## the squad's grenade role is one man with frag grenades (buffy-3 ruling, room
## 1387). No RPG goes into a US squad: the US side keeps its ATGM and recoilless
## options. RPGs go in rebel squads only.
##
## Men counts, squad limits and deploy rules do not change. This file only fills
## a role that a squad type is missing, by giving one existing rifleman that
## role. It never adds or removes a man.

## The roles each squad type should carry after the mix. A role listed twice
## means the squad wants two of it.
const TARGET: Dictionary = {
	0: {
		"rifle": ["LEADER", "LMG", "MARKSMAN", "GRENADE", "MEDIC"],
		"assault": ["LEADER", "LMG", "GRENADE", "MEDIC"],
		"heavy": ["LEADER", "LMG", "GRENADE", "MEDIC"],
		"recon": ["LEADER", "MARKSMAN", "LMG", "GRENADE", "MEDIC"],
		"at": ["LEADER", "LAUNCHER", "LAUNCHER", "LMG", "GRENADE", "MEDIC"],
		"special_forces": ["LEADER", "LMG", "MARKSMAN", "GRENADE"],
	},
	1: {
		"rifle": ["LEADER", "LMG", "RPG", "MARKSMAN", "GRENADE", "MEDIC"],
		"assault": ["LEADER", "LMG", "RPG", "GRENADE", "MEDIC"],
		"heavy": ["LEADER", "LMG", "RPG", "GRENADE", "MEDIC"],
		"recon": ["LEADER", "MARKSMAN", "RPG", "GRENADE", "MEDIC"],
		"at": ["LEADER", "LAUNCHER", "RPG", "LMG", "GRENADE", "MEDIC"],
		"special_forces": ["LEADER", "LMG", "MARKSMAN", "RPG", "GRENADE"],
	},
}

## Squad types the mix leaves alone: every man is a bomber and carries no gun.
const NO_MIX: Array[String] = ["suicide_bomber", "bomber"]

## The LMG each side carries.
const LMG_WEAPON: Dictionary = {0: "saw", 1: "pkm"}

static func is_mixed(side: int, option_id: String) -> bool:
	if option_id in NO_MIX:
		return false
	return (TARGET.get(0 if side == 0 else 1, {}) as Dictionary).has(option_id)

## The roles this squad type should carry, as the mix table lists them.
static func target_roles(side: int, option_id: String) -> Array:
	var table: Dictionary = TARGET.get(0 if side == 0 else 1, {})
	return (table.get(option_id, []) as Array).duplicate()

## What the roster carries now, counted the way the squad card counts it.
static func role_counts(roster: Array) -> Dictionary:
	var out: Dictionary = {}
	for e0 in roster:
		var r: String = CFSquadCard.role_of(e0 as Dictionary)
		out[r] = int(out.get(r, 0)) + 1
	return out

## Missing roles for one squad type, in the order the target lists them and only
## as many as the target asks for.
static func missing_roles(roster: Array, side: int, option_id: String) -> Array:
	if not is_mixed(side, option_id) or roster.size() < MIN_MEN:
		return []
	var have: Dictionary = role_counts(roster)
	var want: Dictionary = {}
	var out: Array = []
	for role in target_roles(side, option_id):
		var r: String = String(role)
		var need: int = int(want.get(r, 0)) + 1
		want[r] = need
		if int(have.get(r, 0)) < need:
			out.append(r)
	return out

## The smallest squad the mix touches. A 6-man squad is already leader, gunner,
## specialist, medic and two riflemen, and the roster has no spare man for one
## more role, so the mix starts at the 8-man battle squad.
const MIN_MEN: int = 8

## Fill the missing roles with existing riflemen. Returns the roles it filled.
static func apply_to_roster(roster: Array, option_id: String, side: int) -> Array:
	var filled: Array = []
	if roster.size() < MIN_MEN:
		return filled
	for role in missing_roles(roster, side, option_id):
		var man: Dictionary = _finder_for(roster, side, option_id)
		if man.is_empty():
			continue
		_make_role(man, String(role), side, roster)
		filled.append(role)
	return filled

## A man who can take a new role: an ordinary rifleman, last one first, never a
## leader, medic, engineer, bomber, gunner or launcher. An ammo bearer is a
## second machine gunner, so he can take another role when no rifleman is left.
static func _finder_for(roster: Array, _side: int, _option_id: String) -> Dictionary:
	var rifleman: Dictionary = _finder_role(roster, "RIFLEMAN")
	if not rifleman.is_empty():
		return rifleman
	for i in range(roster.size() - 1, -1, -1):
		var b: Dictionary = roster[i]
		if String(b.get("role", "")) == "Ammo Bearer" and not bool(b.get("bomber", false)):
			return b
	return {}

static func _finder_role(roster: Array, want: String) -> Dictionary:
	for i in range(roster.size() - 1, -1, -1):
		var e: Dictionary = roster[i]
		if bool(e.get("bomber", false)):
			continue
		if CFSquadCard.role_of(e) != want:
			continue
		if bool(e.get("leader", false)) or bool(e.get("medic", false)) or bool(e.get("engineer", false)):
			continue
		return e
	return {}

static func _make_role(e: Dictionary, role: String, side: int, roster: Array) -> void:
	var us: bool = side == 0
	match role:
		"LMG":
			var extra: bool = int(role_counts(roster).get("LMG", 0)) > 0
			e["weapon"] = String(LMG_WEAPON.get(0 if us else 1, "pkm"))
			e["role"] = "Ammo Bearer" if extra else "Machine Gunner"
			e["grenades"] = 0
		"MARKSMAN":
			e["weapon"] = "m14" if us else "sks"
			e["role"] = "Marksman"
			e["grenades"] = 0
		"GRENADE":
			# A machine gunner keeps no belt if he takes the grenade role.
			if String(e.get("weapon", "")) in ["saw", "rpk", "pkm", "hmg"]:
				e["weapon"] = "carbine" if us else "ak"
			e["role"] = "Grenadier"
			e["grenades"] = 1
			e["smokes"] = 0
		"RPG":
			e["weapon"] = "rpg"
			e["role"] = "RPG Gunner"
			e["actor"] = "ins_rpg_leader"
			e["grenades"] = 0
		"LAUNCHER":
			if us:
				e["weapon"] = "atgm" if int(role_counts(roster).get("LAUNCHER", 0)) == 0 else "recoilless"
				e["role"] = "ATGM Gunner" if String(e["weapon"]) == "atgm" else "Recoilless Gunner"
				e["actor"] = "psf_at_gunner"
			else:
				e["weapon"] = "recoilless" if int(role_counts(roster).get("LAUNCHER", 0)) == 0 else "rpg"
				e["role"] = "Recoilless Gunner" if String(e["weapon"]) == "recoilless" else "RPG Gunner"
				e["actor"] = "ins_rpg_leader"
			e["grenades"] = 0
