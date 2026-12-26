class_name CFSquadCard
extends RefCounted
## Squad card readout for the pre-match picker. Before a player picks a squad he
## should see what a Firefight player sees: how many men, what each man does
## (leader, machine gun, marksman, grenade, RPG, medic), the armour class where
## the unit has one, and the launcher or ATGM the squad carries.
##
## The card reads only from tables that already exist: CFFactions rosters,
## CFWeapons, CFVehicles and the loadout options. It builds no new screen and
## adds no gun. The roster it reads is the same roster the game builds, because
## it uses the same slot order and the same CFLoadouts.apply_squad_option call.

## Role order on the card, as a Firefight player reads it.
const ROLE_ORDER: Array[String] = ["LEADER", "LMG", "MARKSMAN", "GRENADE", "RPG", "MEDIC", "ENGINEER", "BOMBER"]

const MG_WEAPONS: Array[String] = ["saw", "rpk", "pkm", "hmg", "minimi"]
const MARKSMAN_WEAPONS: Array[String] = ["m14", "sks", "g3"]
const LAUNCHER_WEAPONS: Array[String] = ["atgm", "recoilless", "rpg", "nlaw", "carl_gustaf"]

## The US armoured column kept on the map for the armour slot.
const VEHICLE_FLEET: Array[String] = ["mbt", "mrap", "apc"]

const FACTION_FOR_SIDE: Dictionary = {
	0: "us_army",
	1: "insurgents",
}

## Build the base roster for one squad, the same way SimWorld._squad_roster does:
## leader, machine gunner, specialist, medic, riflemen, engineer. The only copy
## of the rule lives in SimWorld, so a test compares this against it.
static func base_roster(side: int, count: int, squad_index: int = 0, combined_extra: bool = false, faction_id: String = "") -> Array:
	var fac_id: String = faction_id if CFFactions.has_faction(faction_id) and faction_id != "insurgents" else String(FACTION_FOR_SIDE.get(side, "us_army"))
	var fac: Dictionary = CFFactions.get_faction(fac_id)
	var base: Array = fac["roster"]
	if count <= 1:
		var one: Dictionary = (base[0] as Dictionary).duplicate(true)
		one["faction"] = fac_id
		one["leader"] = true
		return [one]
	var leader_t: Dictionary = base[0]
	var mg_t: Dictionary = base[mini(1, base.size() - 1)]
	var spec_t: Dictionary = base[mini(2, base.size() - 1)]
	var medic_t: Dictionary = _roster_role_template(base, "medic")
	var eng_t: Dictionary = _roster_role_template(base, "engineer")
	var rifle_t: Dictionary = base[base.size() - 1]
	for b in base:
		var bd: Dictionary = b
		if not bool(bd.get("leader", false)) and not bool(bd.get("medic", false)) and not bool(bd.get("engineer", false)) and String(bd.get("role", "")).to_lower().contains("rifle"):
			rifle_t = bd
			break
	var slot_templates: Array = [leader_t, mg_t, medic_t, rifle_t, rifle_t, eng_t, spec_t, rifle_t]
	var out: Array = []
	var fac_team: int = CFFactions.team(fac_id)
	for j in range(count):
		var t: Dictionary = slot_templates[j % slot_templates.size()]
		var e: Dictionary = t.duplicate(true)
		e["faction"] = fac_id
		e["leader"] = j == 0
		e["medic"] = j == 2
		e["medkits"] = 3 if j == 2 else 0
		e["engineer"] = j == 5
		if combined_extra and squad_index == 3:
			if CFFactions.is_modern(fac_id):
				if j == 3 or j == 7:
					var slot_k: String = "launcher" if j == 3 else "launcher2"
					var w_k: String = CFFactions.kit_weapon(fac_id, slot_k)
					e = {"name": "%s %s" % [String(e["name"]), "II" if j == 7 else ""], "rank": String(e.get("rank", "")), "role": "Anti-Tank Gunner", "weapon": w_k, "faction": fac_id, "actor": CFFactions.actor_id(fac_id, "at"), "leader": false, "medic": false, "engineer": false}
			elif fac_team == CF.Team.US:
				if j == 3:
					e = {"name": "Mira Chen", "rank": "SPC", "role": "ATGM Gunner", "weapon": "atgm", "faction": fac_id, "actor": "psf_at_gunner", "leader": false, "medic": false, "engineer": false}
				elif j == 7:
					e = {"name": "Dante Brooks", "rank": "PFC", "role": "Recoilless Gunner", "weapon": "recoilless", "faction": fac_id, "actor": "psf_at_gunner", "leader": false, "medic": false, "engineer": false}
			elif j == 3:
				e = {"name": "Bashir Qasim", "rank": "", "role": "Recoilless Gunner", "weapon": "recoilless", "faction": fac_id, "actor": "ins_rpg_leader", "leader": false, "medic": false, "engineer": false}
		out.append(e)
	return out

static func _roster_role_template(base: Array, flag: String) -> Dictionary:
	for b in base:
		var bd: Dictionary = b
		if bool(bd.get(flag, false)):
			return bd
	return base[base.size() - 1] as Dictionary

## The roster one slot option gives: the base roster, then the same option call
## the game makes before a match.
static func roster_for(side: int, option_id: String, count: int, squad_index: int = 0, combined_extra: bool = false, faction_id: String = "") -> Array:
	var roster: Array = base_roster(side, count, squad_index, combined_extra, faction_id)
	CFLoadouts.apply_squad_option(roster, option_id, side, squad_index)
	return roster

## Is this one of the armour slot options? Old saved armour ids still read as
## the single vehicle they now map to.
static func is_vehicle_option(option_id: String) -> bool:
	return CFLoadouts.is_armour_option(option_id)

## The one vehicle kind an armour slot option puts on the map.
static func vehicle_kind_for(option_id: String) -> String:
	return "mrap" if CFLoadouts.canonical_armour(option_id) == CFLoadouts.ARMOR_OPTION_MRAP else "armored_car"

## What one soldier does, as the card names it.
static func role_of(e: Dictionary) -> String:
	var weapon: String = String(e.get("weapon", ""))
	var role: String = String(e.get("role", "")).to_lower()
	if bool(e.get("bomber", false)):
		return "BOMBER"
	if bool(e.get("leader", false)):
		return "LEADER"
	if weapon in LAUNCHER_WEAPONS:
		return "RPG" if weapon == "rpg" else "LAUNCHER"
	if weapon in MG_WEAPONS or role.contains("machine gun"):
		return "LMG"
	if weapon in MARKSMAN_WEAPONS or role.contains("marksman"):
		return "MARKSMAN"
	if bool(e.get("medic", false)) or role.contains("medic"):
		return "MEDIC"
	if int(e.get("grenades", 0)) > 0 or role.contains("grenade") or role.contains("breacher") or role.contains("sapper"):
		return "GRENADE"
	if bool(e.get("engineer", false)) or role.contains("engineer"):
		return "ENGINEER"
	return "RIFLEMAN"

## The launcher or ATGM a squad carries, as the table's short name, else "".
static func launcher_of(roster: Array) -> String:
	for e0 in roster:
		var weapon: String = String((e0 as Dictionary).get("weapon", ""))
		if weapon in LAUNCHER_WEAPONS:
			if CFWeapons.has_weapon(weapon):
				return String(CFWeapons.get_weapon(weapon).get("short", weapon)).to_upper()
			return weapon.to_upper()
	return ""

## Armour classes of the US armoured column, in fleet order.
static func armour_classes() -> Array:
	var out: Array = []
	for id in VEHICLE_FLEET:
		if CFVehicles.DATA.has(id):
			out.append(String((CFVehicles.DATA[id] as Dictionary).get("armor_label", "")).to_upper())
	return out

## True when every man in the roster carries a vest and nothing else.
static func _all_bombers(roster: Array) -> bool:
	if roster.is_empty():
		return false
	for e in roster:
		if not bool((e as Dictionary).get("bomber", false)):
			return false
	return true

## The card for one squad roster: men, roles, launcher and armour.
static func readout(roster: Array) -> Dictionary:
	var seen: Dictionary = {}
	for e0 in roster:
		seen[role_of(e0 as Dictionary)] = true
	var roles: Array = []
	for r in ROLE_ORDER:
		if seen.has(r):
			roles.append(r)
	# A role outside the list keeps the card honest: append it in the order it came.
	for e1 in roster:
		var r1: String = role_of(e1 as Dictionary)
		if r1 not in roles and r1 != "RIFLEMAN":
			roles.append(r1)
	var launcher: String = launcher_of(roster)
	var text: String = "1 MAN" if roster.size() == 1 else "%d MEN" % roster.size()
	for r2 in roles:
		text += " · " + String(r2)
	if launcher != "":
		text += " · " + launcher
	if _all_bombers(roster):
		text += " · blows up within %d px of an enemy" % int(CFSpecialSquads.BOMBER_REACH_PX)
	return {
		"men": roster.size(),
		"roles": roles,
		"launcher": launcher,
		"armour": "",
		"text": text,
	}

## The card for one picker option. Squad options read the squad roster. Armour
## slot options read the vehicle fleet and show its armour classes.
static func readout_for(side: int, option_id: String, count: int, squad_index: int = 0, combined_extra: bool = false, faction_id: String = "") -> Dictionary:
	if is_vehicle_option(option_id):
		var vkind: String = vehicle_kind_for(option_id)
		var label: String = String((CFVehicles.DATA[vkind] as Dictionary).get("armor_label", vkind)).to_upper() if CFVehicles.DATA.has(vkind) else vkind.to_upper()
		var txt: String = "ARMOUR · %s · 1 VEHICLE" % label
		return {"men": 0, "roles": [], "launcher": "", "armour": label, "text": txt}
	return readout(roster_for(side, option_id, count, squad_index, combined_extra, faction_id))

## The one line the picker card draws under the squad name.
static func card_line(side: int, option_id: String, count: int, squad_index: int = 0, combined_extra: bool = false, faction_id: String = "") -> String:
	return String(readout_for(side, option_id, count, squad_index, combined_extra, faction_id)["text"])
