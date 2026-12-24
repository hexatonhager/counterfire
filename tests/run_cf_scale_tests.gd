extends SceneTree
## Field army scale suite, piece 1: the sizes, the squad counts, the per squad
## men and the slot tables. Nothing here builds a battle; it proves the scale
## rules and that every old size reads exactly as it did before.
## Run: godot --headless --path . -s res://tests/run_cf_scale_tests.gd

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

func _slot_ids(slot_list: Array) -> Array:
	var out: Array = []
	for s in slot_list:
		out.append(String((s as Dictionary)["id"]))
	return out

func _initialize() -> void:
	print("=== Counterfire field army scale tests ===")

	# The stated scale.
	check(CF.SIZE_ARMY == 384, "the field army size is 384 a side", str(CF.SIZE_ARMY))
	check(CF.SQUADS_ARMY == 32, "a field army is 32 squads a side", str(CF.SQUADS_ARMY))
	check(CF.SQUAD_MEN_ARMY == 12, "a field army squad holds up to 12 men", str(CF.SQUAD_MEN_ARMY))
	check(CF.SQUADS_GRAND == 4 and CF.SQUAD_MEN_GRAND == 8, "the grand battle keeps 4 squads of 8")
	check(CF.men_per_side_for_size(CF.SIZE_ARMY) == 384, "a field army side is 384 men")

	# Normalising keeps every old size where it was.
	check(CF.normalize_battle_size(CF.SIZE_ARMY) == CF.SIZE_ARMY, "the field army size normalises to itself")
	check(CF.normalize_battle_size(4000) == CF.SIZE_ARMY, "a size above the field army normalises down to it")
	check(CF.normalize_battle_size(CF.SIZE_GRAND) == CF.SIZE_GRAND, "the grand size still normalises to itself")
	check(CF.normalize_battle_size(64) == CF.SIZE_GRAND, "a size between grand and army stays grand")
	check(CF.normalize_battle_size(CF.SIZE_SKIRMISH) == CF.SIZE_SKIRMISH, "skirmish is unchanged")
	check(CF.normalize_battle_size(CF.SIZE_DUEL) == CF.SIZE_DUEL, "the duel is unchanged")
	check(CF.normalize_battle_size(0) == CF.SIZE_SKIRMISH, "an unknown size still falls back to skirmish")

	# Squads and men by size.
	check(CF.squad_count_for_size(CF.SIZE_ARMY) == 32, "32 squads a side at the field army size")
	check(CF.squad_count_for_size(CF.SIZE_GRAND) == 4, "4 squads a side at the grand size")
	check(CF.squad_count_for_size(CF.SIZE_SKIRMISH) == 1, "1 squad a side at skirmish")
	check(CF.squad_count_for_size(CF.SIZE_DUEL) == 1, "1 squad a side at the duel")
	check(CF.men_per_squad_for_size(CF.SIZE_ARMY) == 12, "12 men a squad at the field army size")
	check(CF.men_per_squad_for_size(CF.SIZE_GRAND) == 8, "8 men a squad at the grand size")
	check(CF.men_per_squad_for_size(CF.SIZE_SKIRMISH) == 6, "6 men a squad at skirmish")
	check(CF.men_per_squad_for_size(CF.SIZE_DUEL) == 1, "1 man a squad at the duel")
	check(CF.men_per_side_for_size(CF.SIZE_GRAND) == 32, "a grand side is still 32 men")

	# Size names and keys.
	check(CF.battle_size_name(CF.SIZE_ARMY).contains("384"), "the field army name names 384", CF.battle_size_name(CF.SIZE_ARMY))
	check(CF.battle_size_name(CF.SIZE_GRAND) == "BIG BATTLE  ·  32 VS 32", "the grand name is unchanged")
	check(CF.battle_size_desc(CF.SIZE_ARMY).contains("32 squads"), "the field army line names 32 squads", CF.battle_size_desc(CF.SIZE_ARMY))
	check(CFLoadouts.size_key(CF.SIZE_ARMY) == "army", "the field army has its own save key")
	check(CFLoadouts.size_key(CF.SIZE_GRAND) == "grand", "the grand key is unchanged")
	check(CFLoadouts.size_key(CF.SIZE_SKIRMISH) == "skirmish", "the skirmish key is unchanged")
	check(CFLoadouts.size_key(CF.SIZE_DUEL) == "duel", "the duel key is unchanged")
	check(CFLoadouts.loadout_key(CF.Team.US, "firefight", CF.SIZE_ARMY) == "us_firefight_army", "the field army loadout key is us_firefight_army")

	# The US field army slot table.
	var us_slots: Array = CFLoadouts.slots(CF.Team.US, "firefight", CF.SIZE_ARMY)
	check(us_slots.size() == 33, "the US field army has 32 squad slots and the armour slot", str(us_slots.size()))
	var ids: Array = _slot_ids(us_slots)
	check(String(ids[32]) == "armor", "the last US slot is the armour slot")
	var squad_ok: bool = true
	var subtitle_ok: bool = true
	var options_ok: bool = true
	for i in range(32):
		if String(ids[i]) != "squad_%d" % i:
			squad_ok = false
		var sd: Dictionary = us_slots[i]
		if String(sd["subtitle"]) != "12 soldiers":
			subtitle_ok = false
		if (sd["title"] as String).is_empty():
			subtitle_ok = false
		if (sd["options"] as Array).is_empty():
			options_ok = false
		for op in (sd["options"] as Array):
			if String((op as Dictionary).get("roles", "")).is_empty():
				options_ok = false
	check(squad_ok, "the US field army slots run squad_0 to squad_31 in order")
	check(subtitle_ok, "every US field army squad slot says 12 soldiers and has a title")
	check(options_ok, "every US field army squad slot lists options with a roster line")

	# The INS field army slot table.
	var ins_slots: Array = CFLoadouts.slots(CF.Team.INS, "firefight", CF.SIZE_ARMY)
	check(ins_slots.size() == 32, "the INS field army has 32 squad slots, no armour slot", str(ins_slots.size()))
	var ins_ids: Array = _slot_ids(ins_slots)
	check(not ins_ids.has("armor"), "the INS field army has no armour slot")

	# Every slot is choosable and every choice validates.
	var us_def: Array = CFLoadouts.default_choices(CF.Team.US, "firefight", CF.SIZE_ARMY)
	check(us_def.size() == 33, "the US field army has a default for every slot", str(us_def.size()))
	var us_val: Array = CFLoadouts.validate_choices(us_slots, us_def, us_def)
	check(us_val == us_def, "the US field army defaults validate to themselves")
	var bad_ok: bool = true
	for i in range(us_def.size()):
		var sd: Dictionary = us_slots[i]
		var found: bool = false
		for op in (sd["options"] as Array):
			if String((op as Dictionary)["id"]) == String(us_def[i]):
				found = true
		if not found:
			bad_ok = false
	check(bad_ok, "every US default is one of that slot's own options")
	var ins_def: Array = CFLoadouts.default_choices(CF.Team.INS, "firefight", CF.SIZE_ARMY)
	check(ins_def.size() == 32, "the INS field army has a default for every slot")

	# The slots summary names the scale.
	var us_sum: String = CFLoadouts.slot_summary(CF.Team.US, "firefight", CF.SIZE_ARMY)
	check(us_sum.contains("384") and us_sum.contains("33 FIXED SLOTS"), "the US summary names 33 slots and 384 men", us_sum)
	var ins_sum: String = CFLoadouts.slot_summary(CF.Team.INS, "firefight", CF.SIZE_ARMY)
	check(ins_sum.contains("384") and ins_sum.contains("32 FIXED SLOTS"), "the INS summary names 32 slots and 384 men", ins_sum)

	# Every old size reads exactly as before.
	var us_g: Array = CFLoadouts.slots(CF.Team.US, "firefight", CF.SIZE_GRAND)
	check(us_g.size() == 5, "the US grand battle still has 5 slots", str(us_g.size()))
	check(String((us_g[0] as Dictionary)["subtitle"]) == "8 soldiers", "the grand squad slot still says 8 soldiers")
	var ins_g: Array = CFLoadouts.slots(CF.Team.INS, "firefight", CF.SIZE_GRAND)
	check(ins_g.size() == 4, "the INS grand battle still has 4 slots", str(ins_g.size()))
	check(CFLoadouts.slot_summary(CF.Team.US, "firefight", CF.SIZE_GRAND) == "5 FIXED SLOTS · 32 SOLDIERS + ARMOR · AI USES NORMAL SETUP", "the grand summary is unchanged")
	check(CFLoadouts.slots(CF.Team.US, "firefight", CF.SIZE_SKIRMISH).size() == 1, "skirmish still has 1 slot")
	check(String((CFLoadouts.slots(CF.Team.US, "firefight", CF.SIZE_SKIRMISH)[0] as Dictionary)["subtitle"]) == "6 soldiers", "the skirmish slot still says 6 soldiers")
	check(CFLoadouts.slots(CF.Team.US, "firefight", CF.SIZE_DUEL).size() == 1, "the duel still has 1 slot")

	# The men cap follows the size.
	check(CFSpecialSquads.SQUAD_CAP == 32, "the grand 32-man cap is unchanged")
	check(CFSpecialSquads.cap_for_size(CF.SIZE_GRAND) == 32, "the grand cap is 32 men")
	check(CFSpecialSquads.cap_for_size(CF.SIZE_ARMY) == 384, "the field army cap is 384 men", str(CFSpecialSquads.cap_for_size(CF.SIZE_ARMY)))
	check(CFSpecialSquads.cap_for_size(CF.SIZE_SKIRMISH) == 32, "the skirmish cap is unchanged")
	var army_men: int = CFSpecialSquads.total_men(CF.Team.US, CF.SIZE_ARMY, us_def)
	check(army_men == 384, "an all-rifle US field army is 384 men", str(army_men))
	check(CFSpecialSquads.cap_ok(CF.Team.US, CF.SIZE_ARMY, us_def), "the US field army passes its own cap")
	var grand_men: int = CFSpecialSquads.total_men(CF.Team.US, CF.SIZE_GRAND, CFLoadouts.default_choices(CF.Team.US, "firefight", CF.SIZE_GRAND))
	check(grand_men == 32, "a grand side is still 32 men", str(grand_men))

	# A 12-man roster builds, with one leader and one medic.
	var roster: Array = CFSquadCard.roster_for(CF.Team.US, "rifle", 12)
	check(roster.size() == 12, "a field army squad builds 12 men", str(roster.size()))
	var leaders: int = 0
	var medics: int = 0
	for e in roster:
		if bool((e as Dictionary).get("leader", false)):
			leaders += 1
		if bool((e as Dictionary).get("medic", false)):
			medics += 1
	check(leaders == 1, "a 12-man squad has one leader", str(leaders))
	check(medics == 1, "a 12-man squad has one medic", str(medics))
	var ins_roster: Array = CFSquadCard.roster_for(CF.Team.INS, "rifle", 12)
	check(ins_roster.size() == 12, "an INS field army squad builds 12 men", str(ins_roster.size()))

	print("=== RESULT: ", passed, " passed, ", failed, " failed ===")
	if failed > 0:
		print("FAILED: ", failures)
	# The suite quits on its own, so a batch run does not wait on it after the
	# last check. It used to print its result and then keep running.
	quit(0 if failed == 0 else 1)
