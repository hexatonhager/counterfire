class_name CFLoadouts
extends RefCounted
## Phase 8 pre-match force selection (v0.11.0).
## Fixed slots fit the existing squad system: duel = 1 leader, skirmish = 1 squad
## of 6, grand = 4 squads of 8 plus a US armor slot. Slot choices change roles
## and weapons but never the head count per side. The AI always uses its normal
## default setup. Saved loadouts are keyed by side + mode + battle size, so
## Attack (you defend) and Defense (you attack) loadouts can differ.

const SLOT_OPTION_COUNT: int = 5

static func size_key(size: int) -> String:
	var n: int = CF.normalize_battle_size(size)
	if n >= CF.SIZE_ARMY:
		return "army"
	if n >= CF.SIZE_GRAND:
		return "grand"
	if n == CF.SIZE_DUEL:
		return "duel"
	return "skirmish"

static func mode_key(mode: String) -> String:
	if mode == "attack" or mode == "defense":
		return mode
	return "firefight"

static func side_key(side: int) -> String:
	return "us" if side == CF.Team.US else "ins"

static func loadout_key(side: int, mode: String, size: int, faction_id: String = "") -> String:
	var base: String = "%s_%s_%s" % [side_key(side), mode_key(mode), size_key(size)]
	if side == CF.Team.US and CFFactions.is_modern(faction_id):
		return base + "_" + faction_id
	return base

static func _opt(id: String, name: String, desc: String, roles: String) -> Dictionary:
	return {"id": id, "name": name, "desc": desc, "roles": roles}

## The picker line for a squad option, read from the roster the game builds.
## The roster holds the specialist in slot 7 and has no room for one in a
## 6-man squad, so a line written by hand claimed marksmen and RPG gunners a
## small squad never carries. This line names only the men who deploy.
static var _roles_text_cache: Dictionary = {}

static func squad_roles_text(side: int, option_id: String, count: int, faction_id: String = "") -> String:
	var key: String = "%d|%s|%d|%s" % [side, option_id, count, faction_id]
	if _roles_text_cache.has(key):
		return String(_roles_text_cache[key])
	var roster: Array = CFSquadCard.roster_for(side, option_id, count, 0, false, faction_id)
	var heads: String = "1 SOLDIER" if roster.size() == 1 else "%d SOLDIERS" % roster.size()
	var text: String = heads + " · " + _men_summary(roster)
	_roles_text_cache[key] = text
	return text

## Men in the roster, grouped by what each man does, in the order they stand.
static func _men_summary(roster: Array) -> String:
	var labels: Array = []
	var counts: Array = []
	for e0 in roster:
		var label: String = _man_label(e0 as Dictionary)
		var at: int = labels.find(label)
		if at < 0:
			labels.append(label)
			counts.append(1)
		else:
			counts[at] = int(counts[at]) + 1
	var parts: Array = []
	for i in range(labels.size()):
		var n: int = int(counts[i])
		parts.append(String(labels[i]) if n == 1 else "%s x%d" % [String(labels[i]), n])
	return " · ".join(parts)

static func _man_label(e: Dictionary) -> String:
	var weapon: String = String(e.get("weapon", ""))
	var short: String = weapon.to_upper()
	if weapon != "" and CFWeapons.has_weapon(weapon):
		short = String(CFWeapons.get_weapon(weapon).get("short", weapon)).to_upper()
	var grenade: String = " + grenade" if int(e.get("grenades", 0)) > 0 else ""
	var role: String = CFSquadCard.role_of(e)
	match role:
		"BOMBER":
			return "Bomber vest, no gun"
		"LEADER":
			return "Leader " + short + grenade
		"LMG":
			return short + " gunner"
		"MARKSMAN":
			return "Marksman " + short
		"RPG", "LAUNCHER":
			return short + " gunner"
		"GRENADE":
			return "Grenadier " + short + " + grenade"
		"MEDIC":
			return "Medic " + short
		"ENGINEER":
			return "Engineer " + short
	return "Rifleman " + short + grenade

static func _us_squad_options(count: int, include_at: bool = true) -> Array:
	var us: int = CF.Team.US
	var out: Array = [
		_opt("rifle", "RIFLE SQUAD",
			"Balanced US Army squad. Standard setup with one machine gun, a medic, an engineer and riflemen.",
			squad_roles_text(us, "rifle", count)),
		_opt("assault", "ASSAULT SQUAD",
			"Close-range breachers with MP5s and extra smoke. Best for buildings, alleys and short streets.",
			squad_roles_text(us, "assault", count)),
		_opt("heavy", "HEAVY WEAPONS SQUAD",
			"Extra SAW machine guns and ammo. Pins enemies at range and covers open streets.",
			squad_roles_text(us, "heavy", count)),
		_opt("recon", "RECON SQUAD",
			"Marksmen and scouts with extra smoke. Good for spotting, flanking and long sight lines.",
			squad_roles_text(us, "recon", count)),
	]
	if include_at:
		out.append(_opt("at", "ANTI-ARMOR SQUAD",
			"Adds an ATGM and a recoilless gun to stop tanks and vehicles. Lighter small-arms fire.",
			squad_roles_text(us, "at", count)))
	out.append_array(CFSpecialSquads.options(CF.Team.US, count))
	return out

static func _ins_squad_options(count: int, include_at: bool = true) -> Array:
	var ins: int = CF.Team.INS
	var out: Array = [
		_opt("rifle", "RIFLE CELL",
			"Balanced Insurgent Cell. Standard setup with a PKM gunner, RPG gunner, sapper and medic.",
			squad_roles_text(ins, "rifle", count)),
		_opt("assault", "ASSAULT CELL",
			"Close-range fighters with AKs and extra smoke. Good for alleys, courtyards and buildings.",
			squad_roles_text(ins, "assault", count)),
		_opt("heavy", "MG CELL",
			"Extra PKM and RPK machine guns. Pins defenders from range and holds crossing points.",
			squad_roles_text(ins, "heavy", count)),
		_opt("recon", "RECON CELL",
			"SKS marksmen and scouts with extra smoke. Good for flanking and spotting in the city.",
			squad_roles_text(ins, "recon", count)),
	]
	if include_at:
		out.append(_opt("at", "RPG CELL",
			"Carries a recoilless gun and extra RPGs to threaten tanks and vehicles.",
			squad_roles_text(ins, "at", count)))
	out.append_array(CFSpecialSquads.options(CF.Team.INS, count))
	return out

static func _armor_options_for(fac_id: String) -> Array:
	if not CFFactions.is_modern(fac_id):
		return _armor_options()
	var mrap_k: String = CFFactions.vehicle_kind(fac_id, "mrap")
	var light_k: String = CFFactions.vehicle_kind(fac_id, "light_armour")
	var mrap_label: String = String(CFVehicles.get_vehicle(mrap_k).get("armor_label", "MRAP"))
	var light_label: String = String(CFVehicles.get_vehicle(light_k).get("armor_label", "Light Steel"))
	return [
		_opt(ARMOR_OPTION_MRAP, CFVehicles.name_for(mrap_k).to_upper(),
			"One %s from the map. One vehicle only for this slot." % CFVehicles.name_for(mrap_k),
			"1 vehicle · " + mrap_label),
		_opt(ARMOR_OPTION_LIGHT, CFVehicles.name_for(light_k).to_upper(),
			"One %s from the map. One vehicle only for this slot." % CFVehicles.name_for(light_k),
			"1 vehicle · " + light_label)
	]

## Squad options of a modern faction: same five kinds as the US side, read from
## the faction's own kit and roster. The Soviet force also hires PMC Halberd
## teams, listed as their own squad kinds inside the same force.
static func _faction_squad_options(fac_id: String, count: int, include_at: bool = true) -> Array:
	var fac: Dictionary = CFFactions.get_faction(fac_id)
	var names: Dictionary = fac.get("squad_names", {})
	var who: String = String(fac["name"])
	var out: Array = [
		_opt("rifle", String(names.get("rifle", "RIFLE SQUAD")),
			"Regular %s squad. One machine gun, a medic, an engineer and riflemen." % who,
			squad_roles_text(CF.Team.US, "rifle", count, fac_id)),
		_opt("assault", String(names.get("assault", "ASSAULT SQUAD")),
			"Close-range assault squad with extra smoke. Best for buildings, alleys and short streets.",
			squad_roles_text(CF.Team.US, "assault", count, fac_id)),
		_opt("heavy", String(names.get("heavy", "HEAVY WEAPONS SQUAD")),
			"Extra machine guns and ammo. Pins enemies at range and covers open streets.",
			squad_roles_text(CF.Team.US, "heavy", count, fac_id)),
		_opt("recon", String(names.get("recon", "RECON SQUAD")),
			"Marksmen and scouts with extra smoke. Good for spotting, flanking and long sight lines.",
			squad_roles_text(CF.Team.US, "recon", count, fac_id)),
	]
	if include_at:
		out.append(_opt("at", String(names.get("at", "ANTI-TANK SQUAD")),
			"Anti-tank gunners with launchers to stop tanks and vehicles.",
			squad_roles_text(CF.Team.US, "at", count, fac_id)))
	if fac_id == "soviet":
		out.append(_opt("halberd_team", String(names.get("halberd_team", "HALBERD CONTRACT TEAM")),
			"Hired PMC Halberd contract team. Own kit and look, hired as part of the same Soviet force.",
			squad_roles_text(CF.Team.US, "halberd_team", count, fac_id)))
		if include_at:
			out.append(_opt("halberd_assault", String(names.get("halberd_assault", "HALBERD ASSAULT TEAM")),
				"Hired PMC Halberd assault team. Close-range breachers with extra smoke.",
				squad_roles_text(CF.Team.US, "halberd_assault", count, fac_id)))
	return out

static func _faction_duel_options(fac_id: String) -> Array:
	var fac: Dictionary = CFFactions.get_faction(fac_id)
	var rifle: String = String(CFWeapons.get_weapon(CFFactions.kit_weapon(fac_id, "rifle")).get("short", "RIFLE")).to_upper()
	var smg: String = String(CFWeapons.get_weapon(CFFactions.kit_weapon(fac_id, "smg")).get("short", "SMG")).to_upper()
	var dmr: String = String(CFWeapons.get_weapon(CFFactions.kit_weapon(fac_id, "dmr")).get("short", "DMR")).to_upper()
	var lmg: String = String(CFWeapons.get_weapon(CFFactions.kit_weapon(fac_id, "lmg")).get("short", "LMG")).to_upper()
	return [
		_opt("leader_rifle", "TEAM LEADER", "Balanced 1 vs 1 leader with a %s." % rifle, "1 soldier · Leader · %s · 1 smoke" % rifle),
		_opt("leader_assault", "ASSAULT LEADER", "Close-range leader with a %s and two smoke grenades." % smg, "1 soldier · Leader · %s · 2 smoke" % smg),
		_opt("leader_marksman", "MARKSMAN LEADER", "Long-range leader with a %s marksman rifle." % dmr, "1 soldier · Leader · %s · 1 smoke" % dmr),
		_opt("leader_heavy", "MG LEADER", "Leader with a %s machine gun for heavy fire." % lmg, "1 soldier · Leader · %s · 1 smoke" % lmg)
	]

static func _duel_options(side: int) -> Array:
	if side == CF.Team.US:
		return [
			_opt("leader_rifle", "TEAM LEADER", "Balanced 1 vs 1 leader with a carbine.", "1 soldier · Leader · Carbine · 1 smoke"),
			_opt("leader_assault", "ASSAULT LEADER", "Close-range leader with an MP5 and two smoke grenades.", "1 soldier · Leader · MP5 · 2 smoke"),
			_opt("leader_marksman", "MARKSMAN LEADER", "Long-range leader with an M14 marksman rifle.", "1 soldier · Leader · M14 · 1 smoke"),
			_opt("leader_heavy", "MG LEADER", "Leader with a SAW light machine gun for heavy fire.", "1 soldier · Leader · SAW · 1 smoke")
		]
	return [
		_opt("leader_rifle", "CELL LEADER", "Balanced 1 vs 1 leader with an AK.", "1 soldier · Leader · AK · 1 smoke"),
		_opt("leader_assault", "ASSAULT LEADER", "Aggressive leader with an AK and two smoke grenades.", "1 soldier · Leader · AK · 2 smoke"),
		_opt("leader_marksman", "MARKSMAN LEADER", "Long-range leader with an SKS marksman rifle.", "1 soldier · Leader · SKS · 1 smoke"),
		_opt("leader_heavy", "RPK LEADER", "Leader with an RPK machine gun for heavy fire.", "1 soldier · Leader · RPK · 1 smoke")
	]

## The armour slot picks one vehicle. No option is a group: one MRAP or one
## scout armoured car, both taken from the map's own list at the map's own spot.
## The Warhorse main tank stays the player's separate tank unit.
const ARMOR_OPTION_MRAP: String = "mrap"
const ARMOR_OPTION_LIGHT: String = "light_armour"
## Old saved armour shelf ids. They were groups; each one loads as one MRAP so
## an old save still opens and deploys exactly one vehicle from the slot.
const ARMOR_LEGACY: Dictionary = {
	"armored": ARMOR_OPTION_MRAP,
	"tank_mrap": ARMOR_OPTION_MRAP,
	"tank_only": ARMOR_OPTION_MRAP,
}

static func _armor_options() -> Array:
	return [
		_opt(ARMOR_OPTION_MRAP, "MRAP",
			"One MRAP armoured vehicle from the map. One vehicle only for this slot.",
			"1 vehicle · MRAP"),
		_opt(ARMOR_OPTION_LIGHT, "LIGHT ARMOUR",
			"One scout armoured car from the map. One vehicle only for this slot.",
			"1 vehicle · scout armoured car")
	]

## Map an old armour group id to its single-vehicle choice, and leave every
## other option id as it is.
static func canonical_armour(option_id: String) -> String:
	if ARMOR_LEGACY.has(option_id):
		return String(ARMOR_LEGACY[option_id])
	return option_id

## True for the armour slot's option ids, old and new.
static func is_armour_option(option_id: String) -> bool:
	return option_id == ARMOR_OPTION_MRAP or option_id == ARMOR_OPTION_LIGHT or ARMOR_LEGACY.has(option_id)

## True when this side may field this option. A slot list carries the same rule
## on each option as allowed; this reads it straight from the option id.
static func option_allowed(option_id: String, side: int) -> bool:
	return CFSpecialSquads.allowed_for_side(option_id, side)

## One-line effect for each option, for the deploy picker row. Short on purpose:
## the row shows it whole at font 1.0 and 1.3, so it never needs a cut line.
const EFFECT_TEXT: Dictionary = {
	"rifle": "Balanced line squad with a machine gun and a medic",
	"assault": "Close range breachers, MP5s and extra smoke",
	"heavy": "Machine guns and ammo to pin the enemy at range",
	"recon": "Marksmen and scouts for spotting and flanking",
	"at": "Anti-tank missile and recoilless gun for vehicles",
	"leader_rifle": "Balanced leader with a carbine",
	"leader_assault": "Close range leader, MP5 and two smoke",
	"leader_marksman": "Long range leader with a marksman rifle",
	"leader_heavy": "Leader with a light machine gun",
	"mrap": "One MRAP armoured vehicle for this slot",
	"light_armour": "One scout armoured car for this slot",
	"special_forces": "Elite, faster, hidden until they fire, no launcher",
	"suicide_bomber": "Vest men who blow up within 40 px of an enemy",
	"halberd_team": "Hired PMC Halberd team with its own look and kit",
	"halberd_assault": "Hired PMC Halberd assault team, close range and smoke",
}

## The one-line effect for an option id, or the first sentence of its own text
## when the id is not in the table.
static func effect_for(option_id: String, desc: String = "") -> String:
	var canon: String = canonical_armour(option_id)
	if EFFECT_TEXT.has(canon):
		return String(EFFECT_TEXT[canon])
	var cut: int = desc.find(". ")
	if cut > 0:
		return desc.substr(0, cut)
	return desc

## The name a squad slot carries. The first four keep the names the grand
## battle already uses; the rest are numbered, so a field army has no missing
## name and no second table to keep in step.
static func army_squad_name(team: int, i: int) -> String:
	var us: Array[String] = ["ALPHA SQUAD", "BRAVO SQUAD", "CHARLIE SQUAD", "DELTA SQUAD"]
	var ins: Array[String] = ["RED CELL", "CELL 2", "CELL 3", "CELL 4"]
	if team == CF.Team.US:
		if i < us.size():
			return us[i]
		return "SQUAD %02d" % [i + 1]
	if i < ins.size():
		return ins[i]
	return "CELL %d" % [i + 1]

static func slots(side: int, mode: String, size: int, faction_id: String = "") -> Array:
	var n: int = CF.normalize_battle_size(size)
	var team: int = CF.Team.US if side == CF.Team.US else CF.Team.INS
	if team == CF.Team.US and CFFactions.is_modern(faction_id):
		return _modern_slots(faction_id, mode, size, n)
	var out: Array = []
	if n >= CF.SIZE_ARMY:
		var per_squad: int = CF.SQUAD_MEN_ARMY
		for i in range(CF.SQUADS_ARMY):
			var title_a: String = "SLOT %d · %s" % [i + 1, army_squad_name(team, i)]
			var opts_a: Array = _us_squad_options(per_squad) if team == CF.Team.US else _ins_squad_options(per_squad)
			out.append({"id": "squad_%d" % i, "title": title_a, "subtitle": "%d soldiers" % per_squad, "options": opts_a})
		if team == CF.Team.US:
			out.append({"id": "armor", "title": "SLOT %d · ARMOR" % [CF.SQUADS_ARMY + 1], "subtitle": "US vehicle fleet", "options": _armor_options()})
	elif n >= CF.SIZE_GRAND:
		var us_names: Array[String] = ["ALPHA SQUAD", "BRAVO SQUAD", "CHARLIE SQUAD", "DELTA SQUAD"]
		var ins_names: Array[String] = ["RED CELL", "CELL 2", "CELL 3", "CELL 4"]
		for i in range(4):
			var title: String = "SLOT %d · %s" % [i + 1, us_names[i] if team == CF.Team.US else ins_names[i]]
			var opts: Array = _us_squad_options(8) if team == CF.Team.US else _ins_squad_options(8)
			out.append({"id": "squad_%d" % i, "title": title, "subtitle": "8 soldiers", "options": opts})
		if team == CF.Team.US:
			out.append({"id": "armor", "title": "SLOT 5 · ARMOR", "subtitle": "US vehicle fleet", "options": _armor_options()})
	elif n == CF.SIZE_DUEL:
		var opts_d: Array = _duel_options(team)
		out.append({"id": "leader", "title": "SLOT 1 · LEADER", "subtitle": "1 soldier", "options": opts_d})
	else:
		var title_s: String = "SLOT 1 · ALPHA SQUAD" if team == CF.Team.US else "SLOT 1 · RED CELL"
		var opts_s: Array = _us_squad_options(6) if team == CF.Team.US else _ins_squad_options(6)
		out.append({"id": "squad_0", "title": title_s, "subtitle": "6 soldiers", "options": opts_s})
	return out

## Fixed slots for one modern faction. Same slot counts and men per slot as the
## US side; only the squad kinds and the vehicle names come from the faction.
static func _modern_slots(fac_id: String, _mode: String, _size: int, n: int) -> Array:
	var out: Array = []
	if n >= CF.SIZE_ARMY:
		var per_squad: int = CF.SQUAD_MEN_ARMY
		for i in range(CF.SQUADS_ARMY):
			out.append({"id": "squad_%d" % i, "title": "SLOT %d · %s" % [i + 1, army_squad_name(CF.Team.US, i)], "subtitle": "%d soldiers" % per_squad, "options": _faction_squad_options(fac_id, per_squad)})
		out.append({"id": "armor", "title": "SLOT %d · ARMOR" % [CF.SQUADS_ARMY + 1], "subtitle": String(CFFactions.get_faction(fac_id)["short"]) + " vehicle fleet", "options": _armor_options_for(fac_id)})
	elif n >= CF.SIZE_GRAND:
		var names: Array[String] = ["ALPHA SQUAD", "BRAVO SQUAD", "CHARLIE SQUAD", "DELTA SQUAD"]
		for i in range(4):
			out.append({"id": "squad_%d" % i, "title": "SLOT %d · %s" % [i + 1, names[i]], "subtitle": "8 soldiers", "options": _faction_squad_options(fac_id, 8)})
		out.append({"id": "armor", "title": "SLOT 5 · ARMOR", "subtitle": String(CFFactions.get_faction(fac_id)["short"]) + " vehicle fleet", "options": _armor_options_for(fac_id)})
	elif n == CF.SIZE_DUEL:
		out.append({"id": "leader", "title": "SLOT 1 · LEADER", "subtitle": "1 soldier", "options": _faction_duel_options(fac_id)})
	else:
		out.append({"id": "squad_0", "title": "SLOT 1 · ALPHA SQUAD", "subtitle": "6 soldiers", "options": _faction_squad_options(fac_id, 6)})
	return out

## The first option of a slot that this side may have, or "".
static func _first_allowed_option(sd: Dictionary) -> String:
	for op in (sd["options"] as Array):
		var od: Dictionary = op
		if bool(od.get("allowed", true)):
			return String(od["id"])
	return ""

## True when the slot offers this option id and the side may field it.
static func _slot_accepts(sd: Dictionary, option_id: String) -> bool:
	for op in (sd["options"] as Array):
		var od: Dictionary = op
		if String(od["id"]) == option_id:
			return bool(od.get("allowed", true))
	return false

static func default_choices(side: int, mode: String, size: int) -> Array:
	var out: Array = []
	for slot in slots(side, mode, size):
		var sd: Dictionary = slot
		var def_id: String = ARMOR_OPTION_MRAP if String(sd.get("id", "")) == "armor" else ("leader_rifle" if String(sd.get("id", "")) == "leader" else "rifle")
		if not _slot_accepts(sd, def_id):
			def_id = _first_allowed_option(sd)
		out.append(def_id)
	return out

static func validate_choices(slot_list: Array, raw: Variant, fallback: Array) -> Array:
	var out: Array = []
	for i in range(slot_list.size()):
		var sd: Dictionary = slot_list[i]
		var want: String = canonical_armour(String((fallback[i] if i < fallback.size() else "")))
		if not _slot_accepts(sd, want):
			want = _first_allowed_option(sd)
		if raw is Array and i < (raw as Array).size():
			var cand: String = canonical_armour(String((raw as Array)[i]))
			if _slot_accepts(sd, cand):
				want = cand
		out.append(want)
	return out

static func saved_choices(settings: CFGameSettings, side: int, mode: String, size: int, faction_id: String = "") -> Array:
	var slot_list: Array = slots(side, mode, size, faction_id)
	var defaults: Array = default_choices(side, mode, size)
	if settings == null:
		return defaults
	var key: String = loadout_key(side, mode, size, faction_id)
	if not settings.saved_loadouts.has(key):
		return defaults
	return validate_choices(slot_list, settings.saved_loadouts[key], defaults)

static func is_saved(settings: CFGameSettings, side: int, mode: String, size: int, choices: Array, faction_id: String = "") -> bool:
	if settings == null:
		return false
	var key: String = loadout_key(side, mode, size, faction_id)
	if not settings.saved_loadouts.has(key):
		return false
	var cur: Array = validate_choices(slots(side, mode, size, faction_id), choices, default_choices(side, mode, size))
	var old: Array = validate_choices(slots(side, mode, size, faction_id), settings.saved_loadouts[key], default_choices(side, mode, size))
	return cur == old

static func save(settings: CFGameSettings, side: int, mode: String, size: int, choices: Array, faction_id: String = "") -> bool:
	if settings == null:
		return false
	var key: String = loadout_key(side, mode, size, faction_id)
	settings.saved_loadouts[key] = validate_choices(slots(side, mode, size, faction_id), choices, default_choices(side, mode, size))
	return settings.save_to()

static func reset_saved(settings: CFGameSettings, side: int, mode: String, size: int, faction_id: String = "") -> void:
	if settings != null:
		settings.saved_loadouts.erase(loadout_key(side, mode, size, faction_id))

static func slot_summary(side: int, mode: String, size: int) -> String:
	var n: int = CF.normalize_battle_size(size)
	if n >= CF.SIZE_ARMY:
		var slots_a: int = CF.SQUADS_ARMY + 1 if side == CF.Team.US else CF.SQUADS_ARMY
		var armor_a: String = " + ARMOR" if side == CF.Team.US else ""
		return "%d FIXED SLOTS · %d SOLDIERS%s · AI USES NORMAL SETUP" % [slots_a, CF.men_per_side_for_size(CF.SIZE_ARMY), armor_a]
	if n >= CF.SIZE_GRAND:
		if side == CF.Team.US:
			return "5 FIXED SLOTS · 32 SOLDIERS + ARMOR · AI USES NORMAL SETUP"
		return "4 FIXED SLOTS · 32 SOLDIERS · AI USES NORMAL SETUP"
	if n == CF.SIZE_DUEL:
		return "1 FIXED SLOT · 1 LEADER · AI USES NORMAL SETUP"
	return "1 FIXED SLOT · 6 SOLDIERS · AI USES NORMAL SETUP"

static func mode_note(mode: String) -> String:
	match mode:
		"attack":
			return "ATTACK: YOU DEFEND. Your defending loadout is saved separately from Defense."
		"defense":
			return "DEFENSE: YOU ATTACK. Your attacking loadout is saved separately from Attack."
	return "FIREFIGHT: BOTH SIDES FIGHT. Your loadout is saved for this mode and side."

static func _is_leader(e: Dictionary) -> bool:
	return bool(e.get("leader", false))

static func _is_medic(e: Dictionary) -> bool:
	return bool(e.get("medic", false)) or String(e.get("role", "")).to_lower().contains("medic")

static func _is_engineer(e: Dictionary) -> bool:
	return bool(e.get("engineer", false)) or String(e.get("role", "")).to_lower().contains("engineer") or String(e.get("role", "")).to_lower().contains("sapper")

static func _is_mg(e: Dictionary) -> bool:
	var w: String = String(e.get("weapon", ""))
	return w in ["saw", "rpk", "pkm", "minimi"] or String(e.get("role", "")).to_lower().contains("machine gun")

static func _is_launcher(e: Dictionary) -> bool:
	return String(e.get("weapon", "")) in ["rpg", "atgm", "recoilless", "nlaw", "carl_gustaf"]

static func _is_ordinary(e: Dictionary) -> bool:
	return not _is_leader(e) and not _is_medic(e) and not _is_engineer(e) and not _is_mg(e)

## Modify a squad roster in place for the player's chosen slot option, then fill
## the weapon roles the squad type is missing. The mix changes no men count.
static func apply_squad_option(roster: Array, option_id: String, side: int, squad_index: int = 0) -> void:
	# A special kind this side cannot have never reaches a roster: the slot
	# falls back to a plain rifle squad whatever the caller passed.
	if not option_allowed(option_id, side):
		option_id = "rifle"
	var fac_id: String = String((roster[0] as Dictionary).get("faction", "")) if roster.size() > 0 else ""
	if CFFactions.is_pmc_option(option_id):
		_switch_to_pmc(roster)
		fac_id = "halberd"
	if CFFactions.is_modern(fac_id):
		_apply_modern_option(roster, option_id, fac_id)
		return
	_apply_base_option(roster, option_id, side, squad_index)
	CFSquadMix.apply_to_roster(roster, option_id, side)

## Turn a Soviet roster into a PMC Halberd roster: Halberd faction id, Halberd
## look (actor prefix hlb) and Halberd role names. Weapons stay the contract kit.
static func _switch_to_pmc(roster: Array) -> void:
	for e0 in roster:
		var e: Dictionary = e0
		e["faction"] = "halberd"
		var role_key: String = "rifleman"
		if bool(e.get("leader", false)):
			role_key = "leader"
		elif bool(e.get("medic", false)):
			role_key = "rifleman"
		elif String(e.get("weapon", "")) in ["pkm", "rpk", "saw", "minimi"]:
			role_key = "mg"
		elif String(e.get("weapon", "")) in ["sks", "g3", "m14"]:
			role_key = "dmr"
		elif String(e.get("weapon", "")) in ["rpg", "atgm", "recoilless", "nlaw", "carl_gustaf"]:
			role_key = "at"
		var actor: String = CFFactions.actor_id("halberd", role_key)
		if actor != "":
			e["actor"] = actor

## Option effect for the modern factions: same squad kinds and rules as the US
## side, with each faction's own weapons and actors.
static func _apply_modern_option(roster: Array, option_id: String, fac_id: String) -> void:
	if option_id == "" or option_id == "rifle":
		return
	var kit_r: String = CFFactions.kit_weapon(fac_id, "rifle")
	var kit_s: String = CFFactions.kit_weapon(fac_id, "smg")
	var kit_lmg: String = CFFactions.kit_weapon(fac_id, "lmg")
	var kit_lmg2: String = CFFactions.kit_weapon(fac_id, "lmg2")
	var kit_dmr: String = CFFactions.kit_weapon(fac_id, "dmr")
	var kit_l1: String = CFFactions.kit_weapon(fac_id, "launcher")
	var kit_l2: String = CFFactions.kit_weapon(fac_id, "launcher2")
	var at_actor: String = CFFactions.actor_id(fac_id, "at")
	var is_pmc: bool = fac_id == "halberd"
	if option_id == "assault":
		var breacher_done: bool = false
		for e0 in roster:
			var e: Dictionary = e0
			if _is_leader(e):
				e["weapon"] = kit_s
				e["role"] = "Halberd Assault Leader" if is_pmc else "Assault Leader"
				e["smokes"] = 2
			elif _is_medic(e):
				e["weapon"] = kit_s
			elif _is_engineer(e):
				e["weapon"] = kit_s
				if not breacher_done:
					e["role"] = "Breacher"
					e["grenades"] = 1
					breacher_done = true
			elif _is_mg(e) or _is_launcher(e):
				continue
			else:
				e["weapon"] = kit_s
				if not breacher_done:
					e["role"] = "Breacher"
					e["grenades"] = 1
					breacher_done = true
				else:
					e["role"] = "Assault Rifleman"
					e["smokes"] = 1
		return
	if option_id == "heavy":
		var extra: int = 0
		for e0 in roster:
			var e: Dictionary = e0
			if _is_mg(e):
				continue
			if _is_leader(e):
				e["smokes"] = 1
				continue
			if _is_medic(e) or _is_engineer(e) or _is_launcher(e):
				continue
			if _is_ordinary(e):
				e["weapon"] = kit_lmg if extra % 2 == 0 else kit_lmg2
				e["role"] = "Machine Gunner" if extra == 0 else "Ammo Bearer"
				if extra % 2 == 1:
					e["actor"] = CFFactions.actor_id(fac_id, "mg")
				extra += 1
		return
	if option_id == "recon":
		var marks: int = 0
		for e0 in roster:
			var e: Dictionary = e0
			if _is_leader(e):
				e["smokes"] = 2
				continue
			if _is_medic(e) or _is_engineer(e) or _is_launcher(e):
				continue
			if _is_mg(e):
				continue
			if _is_ordinary(e):
				if marks % 2 == 0:
					e["weapon"] = kit_dmr
					e["role"] = "Marksman"
					e["actor"] = CFFactions.actor_id(fac_id, "dmr")
				else:
					e["weapon"] = kit_r
					e["role"] = "Scout"
				marks += 1
		return
	if option_id == "at":
		var picks: int = 0
		for e0 in roster:
			var e: Dictionary = e0
			if not _is_ordinary(e):
				continue
			if picks == 0:
				e["weapon"] = kit_l1
				e["role"] = "Anti-Tank Gunner"
			else:
				e["weapon"] = kit_l2
				e["role"] = "Recoilless Gunner"
			if at_actor != "":
				e["actor"] = at_actor
			e["leader"] = false
			e["medic"] = false
			e["engineer"] = false
			picks += 1
			if picks >= 2:
				break
		return

## The option on its own, before the squad mix fills missing roles.
static func _apply_base_option(roster: Array, option_id: String, side: int, squad_index: int = 0) -> void:
	if option_id == "" or option_id == "rifle":
		return
	if CFSpecialSquads.apply_to_roster(roster, option_id, side):
		return
	var us: bool = side == CF.Team.US
	if option_id == "assault":
		var breacher_done: bool = false
		for e0 in roster:
			var e: Dictionary = e0
			if _is_leader(e):
				e["weapon"] = "mp5" if us else "ak"
				e["role"] = "Assault Leader"
				e["smokes"] = 2
			elif _is_medic(e):
				e["weapon"] = "mp5" if us else "ak"
			elif _is_engineer(e):
				e["weapon"] = "mp5" if us else "ak"
				if not breacher_done:
					e["role"] = "Breacher"
					e["grenades"] = 1
					breacher_done = true
			elif _is_mg(e) or _is_launcher(e):
				continue
			else:
				e["weapon"] = "mp5" if us else "ak"
				if not breacher_done:
					e["role"] = "Breacher"
					e["grenades"] = 1
					breacher_done = true
				else:
					e["role"] = "Assault Rifleman" if us else "Assault Fighter"
				if not us:
					e["smokes"] = 1
		return
	if option_id == "heavy":
		var extra: int = 0
		for e0 in roster:
			var e: Dictionary = e0
			if _is_mg(e):
				continue
			if _is_leader(e):
				if us:
					e["smokes"] = 1
				continue
			if _is_medic(e) or _is_engineer(e) or _is_launcher(e):
				continue
			if _is_ordinary(e):
				if us:
					e["weapon"] = "saw"
					e["role"] = "Machine Gunner" if extra == 0 else "Ammo Bearer"
				else:
					e["weapon"] = "pkm" if extra % 2 == 0 else "rpk"
					e["role"] = "Machine Gunner" if extra == 0 else "Ammo Bearer"
				extra += 1
		return
	if option_id == "recon":
		var marks: int = 0
		for e0 in roster:
			var e: Dictionary = e0
			if _is_leader(e):
				e["smokes"] = 2
				if us:
					e["weapon"] = "carbine"
				continue
			if _is_medic(e) or _is_engineer(e) or _is_launcher(e):
				if us and _is_medic(e):
					e["weapon"] = "mp5"
				continue
			if _is_mg(e):
				continue
			if _is_ordinary(e):
				if us:
					e["weapon"] = "m14" if marks % 2 == 0 else "carbine"
					e["role"] = "Marksman" if marks % 2 == 0 else "Scout"
				else:
					e["weapon"] = "sks" if marks % 2 == 0 else "ak"
					e["role"] = "Marksman" if marks % 2 == 0 else "Scout"
				marks += 1
		return
	if option_id == "at":
		var picks: int = 0
		for e0 in roster:
			var e: Dictionary = e0
			if not _is_ordinary(e):
				continue
			if picks == 0:
				if us:
					e["weapon"] = "atgm"
					e["role"] = "ATGM Gunner"
					e["actor"] = "psf_at_gunner"
				else:
					e["weapon"] = "recoilless"
					e["role"] = "Recoilless Gunner"
					e["actor"] = "ins_rpg_leader"
			else:
				if us:
					e["weapon"] = "recoilless"
					e["role"] = "Recoilless Gunner"
					e["actor"] = "psf_at_gunner"
				else:
					e["weapon"] = "rpg"
					e["role"] = "RPG Gunner"
					e["actor"] = "ins_rpg_leader"
			e["leader"] = false
			e["medic"] = false
			e["engineer"] = false
			picks += 1
			if picks >= 2:
				break
		return

## Apply a duel leader choice to the single-soldier roster.
static func apply_duel_option(roster: Array, option_id: String, side: int) -> void:
	if roster.is_empty():
		return
	var e: Dictionary = roster[0]
	var us: bool = side == CF.Team.US
	var dfac: String = String(e.get("faction", ""))
	if CFFactions.is_modern(dfac):
		match option_id:
			"leader_assault":
				e["weapon"] = CFFactions.kit_weapon(dfac, "smg")
				e["role"] = "Assault Leader"
				e["smokes"] = 2
				e["grenades"] = 1
			"leader_marksman":
				e["weapon"] = CFFactions.kit_weapon(dfac, "dmr")
				e["role"] = "Marksman Leader"
				e["smokes"] = 1
				var dmr_actor: String = CFFactions.actor_id(dfac, "dmr")
				if dmr_actor != "":
					e["actor"] = dmr_actor
			"leader_heavy":
				e["weapon"] = CFFactions.kit_weapon(dfac, "lmg")
				e["role"] = "MG Leader"
				e["smokes"] = 1
				var mg_actor: String = CFFactions.actor_id(dfac, "mg")
				if mg_actor != "":
					e["actor"] = mg_actor
			_:
				pass
		return
	match option_id:
		"leader_assault":
			e["weapon"] = "mp5" if us else "ak"
			e["role"] = "Assault Leader"
			e["smokes"] = 2
			e["grenades"] = 1 if not us else 0
		"leader_marksman":
			e["weapon"] = "m14" if us else "sks"
			e["role"] = "Marksman Leader"
			e["smokes"] = 1
		"leader_heavy":
			e["weapon"] = "saw" if us else "rpk"
			e["role"] = "MG Leader"
			e["smokes"] = 1
		_:
			pass

## Hard per-side armour limits for beta. A side never fields more than this
## many of a kind, whatever the shelf option, the map or the battle size says.
## The spawner reads these numbers for both sides.
const ARMOUR_LIMIT_MRAP: int = 2
const ARMOUR_LIMIT_LIGHT: int = 1

## The least MRAP an AI/map fleet fields. A player's armour slot now spawns
## exactly the one vehicle it names, so the minimum is not forced onto a slot
## that picked the scout car.
const ARMOUR_MIN_MRAP: int = 1

## Light armour is the scout armoured car. Technicals are marked light in the
## vehicle table, but they carry no armour, so they are not counted here.
static func is_light_armour(kind: String) -> bool:
	return kind == "armored_car"

## The hard per-side limit for one vehicle kind. 0 means the kind has no limit
## of its own.
static func armour_limit_for(kind: String) -> int:
	if kind == "mrap":
		return ARMOUR_LIMIT_MRAP
	if is_light_armour(kind):
		return ARMOUR_LIMIT_LIGHT
	return 0

## Clamp a side's vehicle kinds to the hard limits. The list is kept in order;
## a kind past its limit is dropped.
static func clamp_fleet_kinds(kinds: Array) -> Array:
	var out: Array = []
	var counts: Dictionary = {}
	for k0 in kinds:
		var k: String = String(k0)
		var lim: int = armour_limit_for(k)
		if lim > 0 and int(counts.get(k, 0)) >= lim:
			continue
		counts[k] = int(counts.get(k, 0)) + 1
		out.append(k)
	return out

## What the picked armour slot spawns beyond the main tank, by vehicle kind.
## Exactly one vehicle, never a group. An old saved group id loads as one MRAP.
## The spawner takes it from the map's own vehicle list and the hard limits
## still cap the side's total.
static func fleet_plan_for(option_id: String) -> Dictionary:
	match canonical_armour(option_id):
		ARMOR_OPTION_MRAP:
			return {"mrap": 1}
		ARMOR_OPTION_LIGHT:
			return {"armored_car": 1}
	return {}

## Vehicle cap for the player's armor slot choice. AI keeps its normal fleet.
static func vehicle_cap_for(_option_id: String, default_cap: int) -> int:
	return default_cap

## Reinforcement waves (buffy, 3120). A wave is men held back off the map at the
## start and sent in later as new men. A shelf that holds no reserve plays
## exactly as the battle does today. A reserve applies at grand only, as buffy
## called at 3132: 2 squads a side, attacker and defender, no timed wave. Field
## army holds 0 and the Test map has no waves at all.
## "us" and "ins" are squads held back per side, "timed" sends both reserves in
## at "timed_at" seconds, and the player can send his own reserve earlier with
## the WAVE button.
const WAVE_SHELF_OFF: Dictionary = {"us": 0, "ins": 0, "timed": false, "timed_at": 0.0}
const WAVE_SHELF_PLAN: Dictionary = {
	"mrap": {"us": 2, "ins": 2, "timed": false, "timed_at": 0.0},
	"light_armour": {"us": 2, "ins": 2, "timed": false, "timed_at": 0.0},
	"armored": {"us": 2, "ins": 2, "timed": false, "timed_at": 0.0},
	"tank_mrap": {"us": 2, "ins": 2, "timed": false, "timed_at": 0.0},
	"tank_only": {"us": 2, "ins": 2, "timed": false, "timed_at": 0.0}
}
## The one battle size a reserve applies at (buffy, 3132). Field army holds 0.
static func wave_size() -> int:
	return CF.SIZE_GRAND
## Set by a test to try a shelf plan without changing the shipped table.
static var wave_plan_override: Dictionary = {}

static func set_wave_plan_override(plan: Dictionary) -> void:
	wave_plan_override = plan.duplicate(true)

static func clear_wave_plan_override() -> void:
	wave_plan_override = {}

## The wave plan for one armour shelf. An unknown or empty shelf carries none.
## A shelf always holds the same number of squads on both sides, so neither
## side can start a 32 a side fight with half the men.
static func wave_shelf_plan(option_id: String) -> Dictionary:
	var plan: Dictionary
	if not wave_plan_override.is_empty():
		plan = wave_plan_override.duplicate(true)
	else:
		var canon: String = canonical_armour(option_id)
		if WAVE_SHELF_PLAN.has(canon):
			plan = (WAVE_SHELF_PLAN[canon] as Dictionary).duplicate(true)
		else:
			plan = WAVE_SHELF_OFF.duplicate(true)
	var count: int = maxi(int(plan.get("us", 0)), int(plan.get("ins", 0)))
	plan["us"] = count
	plan["ins"] = count
	return plan

## Squads a side holds back at this shelf. 0 means no reserve and no waves.
static func wave_reserve_for(option_id: String, team: int) -> int:
	var plan: Dictionary = wave_shelf_plan(option_id)
	var key: String = "us" if team == CF.Team.US else "ins"
	return maxi(0, int(plan.get(key, 0)))

## True when this shelf sends both reserves in on the clock.
static func wave_timed_for(option_id: String) -> bool:
	return bool(wave_shelf_plan(option_id).get("timed", false))

## The second a timed wave lands at. Ignored when the shelf is not timed.
static func wave_timed_at(option_id: String) -> float:
	return maxf(1.0, float(wave_shelf_plan(option_id).get("timed_at", 0.0)))

## A reserve is allowed at grand only, on every map but Test.
static func wave_allowed(battle_size: int, map_id: String) -> bool:
	if String(map_id) == CFMaps.TEST_ID:
		return false
	return battle_size == wave_size()
