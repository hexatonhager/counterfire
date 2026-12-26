extends SceneTree
## Squad mix suite: each Counterfire squad type carries the weapon roles the
## Firefight mod's squads carry, with no new gun, no RPG in a US squad and no
## change to men counts, squad limits or deploy rules.
## Run: godot --headless --path . -s res://tests/run_cf_squad_mix_tests.gd

var passed: int = 0
var failed: int = 0
var failures: Array = []

func check(cond: bool, name: String, detail: String = "") -> void:
	if cond:
		passed += 1
		print("PASS  ", name)
	else:
		failed += 1
		failures.append(name)
		print("FAIL  ", name, ("  [" + detail + "]") if detail != "" else "")

const COUNT: int = 8

func _initialize() -> void:
	print("=== Counterfire squad mix tests ===")
	test_target_roles_present()
	test_us_has_no_rpg()
	test_rebels_keep_an_rpg()
	test_no_change_to_counts_or_deploy()
	test_small_squad_untouched()
	test_bombers_untouched()
	test_no_new_guns()
	test_roles_are_real_weapons()
	print("CHECKS: %d   FAILURES: %d" % [passed, failed])
	if failed > 0:
		print("FAILED: ", failures)
	quit()

## Every picker squad type at the 8-man battle size carries its target roles.
func test_target_roles_present() -> void:
	for side in [CF.Team.US, CF.Team.INS]:
		var seen: Array = []
		for sl0 in CFLoadouts.slots(side, "firefight", CF.SIZE_GRAND):
			var sl: Dictionary = sl0
			if String(sl.get("id", "")) == "armor":
				continue
			for op0 in (sl.get("options", []) as Array):
				var op: Dictionary = op0
				var oid: String = String(op.get("id", ""))
				if not CFSquadMix.is_mixed(side, oid) or seen.has(oid):
					continue
				seen.append(oid)
				var roster: Array = CFSquadCard.roster_for(side, oid, COUNT)
				var have: Dictionary = CFSquadMix.role_counts(roster)
				var want: Dictionary = {}
				var ok: bool = true
				var detail: String = ""
				for role in CFSquadMix.target_roles(side, oid):
					var r: String = String(role)
					want[r] = int(want.get(r, 0)) + 1
					if int(have.get(r, 0)) < int(want[r]):
						ok = false
						detail += "%s want %d have %d; " % [r, int(want[r]), int(have.get(r, 0))]
				check(ok, "side %d %s carries its target roles" % [side, oid], detail)

## The ruling: no RPG in a US squad, at any size and in any picker option.
func test_us_has_no_rpg() -> void:
	var bad: int = 0
	var where: String = ""
	for sz in [CF.SIZE_SKIRMISH, CF.SIZE_GRAND]:
		for oid in ["rifle", "assault", "heavy", "recon", "at", "special_forces"]:
			# special forces is a US-side kind; the rebel side never carries it.
			for e0 in CFSquadCard.roster_for(CF.Team.US, oid, sz):
				if String((e0 as Dictionary).get("weapon", "")) == "rpg":
					bad += 1
					where = "%s at %d men" % [oid, sz]
	check(bad == 0, "no US squad carries an RPG", where)

## Rebel squads keep an RPG, which the mod gives them inside the squad.
func test_rebels_keep_an_rpg() -> void:
	for oid in ["rifle", "assault", "heavy", "recon", "at"]:
		var have: bool = false
		for e0 in CFSquadCard.roster_for(CF.Team.INS, oid, COUNT):
			if CFSquadCard.role_of(e0 as Dictionary) == "RPG":
				have = true
		check(have, "rebel %s carries an RPG" % oid)
	# A special squad stays light: the older special-squad rule gives it one gun,
	# one marksman and one grenade role, and no launcher.
	var kept: int = 0
	for e1 in CFSquadCard.roster_for(CF.Team.US, "special_forces", COUNT):
		if CFSquadCard.role_of(e1 as Dictionary) in ["RPG", "LAUNCHER"]:
			kept += 1
	check(kept == 0, "US special forces carry no launcher", str(kept))

## Men counts, the picker option list and the saved deploy choices do not move.
func test_no_change_to_counts_or_deploy() -> void:
	var counts_ok: bool = true
	var detail: String = ""
	for side in [CF.Team.US, CF.Team.INS]:
		for oid in ["rifle", "assault", "heavy", "recon", "at", "special_forces", "suicide_bomber"]:
			if oid == "suicide_bomber":
				continue
			var n: int = CFSquadCard.roster_for(side, oid, COUNT).size()
			if n != COUNT:
				counts_ok = false
				detail += "%d %s %d; " % [side, oid, n]
	check(counts_ok, "an 8-man squad still deploys 8 men", detail)
	var ids_ok: bool = true
	for side in [CF.Team.US, CF.Team.INS]:
		var seen: Array = []
		for sl0 in CFLoadouts.slots(side, "firefight", CF.SIZE_GRAND):
			for op0 in ((sl0 as Dictionary).get("options", []) as Array):
				seen.append(String((op0 as Dictionary).get("id", "")))
		for must in ["rifle", "assault", "heavy", "recon", "at"]:
			if not seen.has(must):
				ids_ok = false
	check(ids_ok, "the picker keeps every squad type")
	var d_us: Array = CFLoadouts.default_choices(CF.Team.US, "firefight", CF.SIZE_GRAND)
	var d_ins: Array = CFLoadouts.default_choices(CF.Team.INS, "firefight", CF.SIZE_GRAND)
	check(d_us.size() == 5 and d_ins.size() == 4, "the default deploy keeps 5 US slots and 4 rebel slots", "%d / %d" % [d_us.size(), d_ins.size()])
	check(CFSpecialSquads.SQUAD_CAP == 32, "the 32-man side cap is unchanged", str(CFSpecialSquads.SQUAD_CAP))

## A 6-man squad has no spare man, so the mix leaves it exactly as it was.
func test_small_squad_untouched() -> void:
	var roles: Array = []
	for e0 in CFSquadCard.roster_for(CF.Team.US, "rifle", CF.SIZE_SKIRMISH):
		roles.append(CFSquadCard.role_of(e0 as Dictionary))
	check(roles == ["LEADER", "LMG", "MEDIC", "RIFLEMAN", "RIFLEMAN", "ENGINEER"], "US 6-man rifle squad keeps its roles", str(roles))
	check(CFSquadMix.apply_to_roster(CFSquadCard.base_roster(CF.Team.US, CF.SIZE_SKIRMISH), "rifle", CF.Team.US).is_empty(), "the mix fills nothing in a 6-man squad")

## A vest-only bomber squad gets no gun handed to it.
func test_bombers_untouched() -> void:
	var roster: Array = CFSquadCard.roster_for(CF.Team.INS, "suicide_bomber", COUNT)
	var guns: int = 0
	for e0 in roster:
		var e: Dictionary = e0
		if String(e.get("weapon", "")) != "":
			guns += 1
	check(guns == 0, "bomber squad men still carry no gun", str(guns))
	check(not CFSquadMix.is_mixed(CF.Team.INS, "suicide_bomber"), "the bomber squad is not in the mix")

## The ten infantry guns are unchanged and the mod's grenade launcher stays out.
func test_no_new_guns() -> void:
	check(CFWeapons.infantry_ids().size() == 10, "the ten infantry weapons are unchanged", str(CFWeapons.infantry_ids().size()))
	check(not CFWeapons.has_weapon("m203"), "no grenade launcher gun was added")
	check(not CFWeapons.has_weapon("at4"), "no AT4 gun was added")

## Every filled role carries a weapon the gun table knows.
func test_roles_are_real_weapons() -> void:
	var bad: int = 0
	var where: String = ""
	for side in [CF.Team.US, CF.Team.INS]:
		for oid in ["rifle", "assault", "heavy", "recon", "at", "special_forces"]:
			for e0 in CFSquadCard.roster_for(side, oid, COUNT):
				var w: String = String((e0 as Dictionary).get("weapon", ""))
				if not CFWeapons.has_weapon(w):
					bad += 1
					where = "%d %s %s" % [side, oid, w]
	check(bad == 0, "every man carries a gun from the table", where)
