extends SceneTree
## Checks the one damage and armour table: the plain file loads with every
## damage type and armour class the game uses, every pair returns a number, an
## unknown damage type or armour class falls back to the default row or column
## and never to zero, a new row or column added to the table needs no code
## change, the cause words read as damage types, and the sim damage path keeps
## its numbers today.

var fails: int = 0
var checks: int = 0

func check(ok: bool, what: String, extra: String = "") -> void:
	checks += 1
	if not ok:
		fails += 1
		print("FAIL: ", what, "  ", extra)

const WANT_DAMAGE: Array = ["bullet", "heavy_bullet", "sniper_bullet", "missile", "rocket", "explosion", "c4", "fire", "fall", "crush", "bash", "blade", "gas", "script"]
const WANT_ARMOR: Array = ["soft_body", "special_forces", "light", "medium", "heavy", "mrap", "tank", "building", "bunker", "crate", "prop", "aircraft"]

## The plain file loads and holds every damage type and every armour class.
func test_table_loads() -> void:
	var t: Dictionary = CFDamageTable.table()
	var types: Array = t["damage_types"]
	var classes: Array = t["armor_classes"]
	for id in WANT_DAMAGE:
		check(types.has(id), "the table has the damage type " + id)
	for id in WANT_ARMOR:
		check(classes.has(id), "the table has the armour class " + id)
	check(CFDamageTable.has_damage_type(CFDamageTable.DEFAULT_DAMAGE), "the default damage row is in the table")
	check(classes.has(CFDamageTable.DEFAULT_ARMOR), "the default armour column is in the table")
	var v: Dictionary = CFDamageTable.validate()
	check(bool(v["ok"]), "the shipped table checks out", str(v["missing"]))
	check((v["missing"] as Array).is_empty(), "no pair is missing")
	check(int(v["pairs"]) == types.size() * classes.size(), "every pair is counted")
	check(CFDamageTable.has_damage_type("explosion") and CFDamageTable.has_damage_type("no_such") == false, "a damage type is looked up by name")
	check(CFDamageTable.has_armor_class("tank") and CFDamageTable.has_armor_class("no_such") == false, "an armour class is looked up by name")
	# The file is a plain documented text, not code.
	var text: String = FileAccess.get_file_as_string(CFDamageTable.PATH)
	check(text.begins_with("#"), "the table file opens with its notes")
	check(text.contains("damage_type,soft_body"), "the table file has its header row")
	check(text.split("\n").size() > 15, "the table file holds its rows")
	check(CFDamageTable.PATH.ends_with(".csv"), "the table is a plain csv file")

## Every damage type and armour class pair returns a number, and an unknown
## pair never returns zero.
func test_every_pair() -> void:
	for dt in WANT_DAMAGE:
		for ac in WANT_ARMOR:
			var m: float = CFDamageTable.multiplier(dt, ac)
			check(typeof(m) == TYPE_FLOAT, "the pair %s/%s returns a number" % [dt, ac])
			check(m > 0.0, "the pair %s/%s is not zero" % [dt, ac], str(m))
			check(m == 1.0, "the pair %s/%s matches today's raw damage" % [dt, ac], str(m))
	# An unknown damage type reads the default row.
	check(CFDamageTable.multiplier("no_such_type", "tank") == CFDamageTable.multiplier(CFDamageTable.DEFAULT_DAMAGE, "tank"), "an unknown damage type reads the default row")
	# An unknown armour class reads the default column.
	check(CFDamageTable.multiplier("rocket", "no_such_class") == CFDamageTable.multiplier("rocket", CFDamageTable.DEFAULT_ARMOR), "an unknown armour class reads the default column")
	# Both unknown still gives a number, never zero.
	check(CFDamageTable.multiplier("no_such_type", "no_such_class") == CFDamageTable.DEFAULT_MULT, "an unknown class adds to the default column")
	check(CFDamageTable.multiplier("no_such_type", "no_such_class") > 0.0, "an unknown pair never reads zero")

## A new damage type or a new armour class added to the table needs no code
## change: the lookup reads whatever the text holds.
func test_new_rows_and_columns() -> void:
	var text: String = "# test table\ndamage_type,soft_body,tank,shield\nbullet,1.0,0.5,1.0\nplasma,0.25,2.0,1.5\n"
	var t: Dictionary = CFDamageTable.parse(text)
	check((t["damage_types"] as Array) == ["bullet", "plasma"], "a new damage type is read from the text", str(t["damage_types"]))
	check((t["armor_classes"] as Array) == ["soft_body", "tank", "shield"], "a new armour class is read from the text", str(t["armor_classes"]))
	check(CFDamageTable.multiplier_in(t, "plasma", "shield") == 1.5, "the new row and column read their cell", str(CFDamageTable.multiplier_in(t, "plasma", "shield")))
	check(CFDamageTable.multiplier_in(t, "bullet", "tank") == 0.5, "an old row reads a new column", str(CFDamageTable.multiplier_in(t, "bullet", "tank")))
	check(CFDamageTable.multiplier_in(t, "plasma", "soft_body") == 0.25, "a new row reads an old column")
	# A table without the default row or column still answers: the first row or
	# the fallback number.
	check(CFDamageTable.multiplier_in(t, "no_such", "tank") == 0.5, "an unknown type on a small table reads the default row", str(CFDamageTable.multiplier_in(t, "no_such", "tank")))
	check(CFDamageTable.multiplier_in(t, "plasma", "no_such") == 0.25, "an unknown class on a small table reads the default column", str(CFDamageTable.multiplier_in(t, "plasma", "no_such")))
	# A small table with no default row or column still answers with a number.
	var narrow: Dictionary = CFDamageTable.parse("damage_type,heavy\nplasma,2.0\n")
	check(CFDamageTable.multiplier_in(narrow, "no_such", "heavy") == CFDamageTable.DEFAULT_MULT, "a table with no default row reads the fallback number")
	check(CFDamageTable.multiplier_in(narrow, "plasma", "no_such") == CFDamageTable.DEFAULT_MULT, "a table with no default column reads the fallback number")
	# A short row is dropped, not read as a wrong number.
	var bad: Dictionary = CFDamageTable.parse("damage_type,soft_body,tank\nbullet,1.0,1.0\nbroken,0.5\n")
	check((bad["damage_types"] as Array) == ["bullet"], "a short row is dropped", str(bad["damage_types"]))
	check(CFDamageTable.multiplier_in(bad, "broken", "tank") == CFDamageTable.DEFAULT_MULT, "a dropped row reads the fallback")
	# An empty value in a cell reads 1.0, not zero.
	var blank: Dictionary = CFDamageTable.parse("damage_type,soft_body\nbullet,\n")
	check(CFDamageTable.multiplier_in(blank, "bullet", "soft_body") == 1.0, "a blank cell reads 1.0")
	check(CFDamageTable.parse("")["cells"].is_empty(), "an empty text gives an empty table")
	check(CFDamageTable.multiplier_in({}, "bullet", "soft_body") == CFDamageTable.DEFAULT_MULT, "an empty table reads the fallback")

## The cause words of the game read as the damage types of the table.
func test_causes_and_classes() -> void:
	check(CFDamageTable.damage_type_for_cause("rifle") == "bullet", "a rifle reads as a bullet")
	check(CFDamageTable.damage_type_for_cause("mp5") == "bullet", "an mp5 reads as a bullet")
	check(CFDamageTable.damage_type_for_cause("test_bullet") == "bullet", "a test bullet reads as a bullet")
	check(CFDamageTable.damage_type_for_cause("saw") == "heavy_bullet", "a SAW reads as a heavy bullet")
	check(CFDamageTable.damage_type_for_cause("sniper") == "sniper_bullet", "a sniper reads as a sniper bullet")
	check(CFDamageTable.damage_type_for_cause("atgm") == "missile", "an atgm reads as a missile")
	check(CFDamageTable.damage_type_for_cause("rpg") == "rocket", "an rpg reads as a rocket")
	check(CFDamageTable.damage_type_for_cause("blast") == "explosion", "a blast reads as an explosion")
	check(CFDamageTable.damage_type_for_cause("ied") == "explosion", "an ied reads as an explosion")
	check(CFDamageTable.damage_type_for_cause("c4") == "c4", "c4 reads as c4")
	check(CFDamageTable.damage_type_for_cause("molotov") == "fire", "a molotov reads as fire")
	check(CFDamageTable.damage_type_for_cause("collapse") == "fall", "a collapse reads as fall")
	check(CFDamageTable.damage_type_for_cause("tracked") == "crush", "a track hit reads as crush")
	check(CFDamageTable.damage_type_for_cause("bash") == "bash", "a bash reads as bash")
	check(CFDamageTable.damage_type_for_cause("knife") == "blade", "a knife reads as a blade")
	check(CFDamageTable.damage_type_for_cause("tear_gas") == "gas", "tear gas reads as gas")
	check(CFDamageTable.damage_type_for_cause("no_such_cause") == CFDamageTable.DEFAULT_DAMAGE, "an unknown cause reads the default row", CFDamageTable.damage_type_for_cause("no_such_cause"))
	check(CFDamageTable.damage_type_for_cause("") == CFDamageTable.DEFAULT_DAMAGE, "an empty cause reads the default row")
	check(CFDamageTable.damage_type_for_cause("RPG") == "rocket", "a cause is read in any case")
	# Every cause word of the mapping points at a row that is in the table.
	for cause in CFDamageTable.CAUSE_TYPES.keys():
		var dt: String = String(CFDamageTable.CAUSE_TYPES[cause])
		check(CFDamageTable.has_damage_type(dt), "the cause %s points at a row of the table" % cause, dt)
	# The vehicle kinds read as armour classes that are in the table.
	check(CFDamageTable.armor_class_for_vehicle("mbt") == "tank", "an mbt reads as tank")
	check(CFDamageTable.armor_class_for_vehicle("mrap") == "mrap", "an mrap reads as mrap")
	check(CFDamageTable.armor_class_for_vehicle("apc") == "heavy", "an apc reads as heavy")
	check(CFDamageTable.armor_class_for_vehicle("armored_car") == "medium", "an armored car reads as medium")
	check(CFDamageTable.armor_class_for_vehicle("technical_mg") == "light", "a technical reads as light")
	check(CFDamageTable.armor_class_for_vehicle("no_such_kind") == "light", "an unknown vehicle kind reads as light")
	for kind in CFDamageTable.VEHICLE_ARMOR.keys():
		var ac: String = String(CFDamageTable.VEHICLE_ARMOR[kind])
		check(CFDamageTable.has_armor_class(ac), "the vehicle %s reads a class of the table" % kind, ac)
	# A special forces man reads as his own class, every other man as soft body.
	var w: SimWorld = SimWorld.new(20261216, false, "us_army", "insurgents", false, false, 1, "test", "firefight", 0, "", CF.SIZE_SKIRMISH, [], [])
	var man: CFSoldier = w.soldiers[0]
	check(CFDamageTable.armor_class_for_soldier(man) == "soft_body", "a line soldier reads as a soft body")
	man.is_special_forces = true
	check(CFDamageTable.armor_class_for_soldier(man) == "special_forces", "a special forces man reads as special forces")
	check(CFDamageTable.soldier_damage(30.0, "rifle", man) == 30.0, "the soldier damage keeps its number today", str(CFDamageTable.soldier_damage(30.0, "rifle", man)))
	check(CFDamageTable.vehicle_damage(30.0, "shell", "mbt") == 30.0, "the vehicle damage keeps its number today", str(CFDamageTable.vehicle_damage(30.0, "shell", "mbt")))
	check(CFDamageTable.multiplier_for_cause("rpg", "mrap") == 1.0, "a cause and a class read through the table")

## The sim damage path reads the table, and the numbers are what they were.
func test_damage_path() -> void:
	# The sim is split into files now, so read every script under sim/ and look
	# for the calls in all of them rather than only in sim_world.gd.
	var sim_src: String = ""
	for file_name in DirAccess.get_files_at("res://sim"):
		if file_name.ends_with(".gd"):
			sim_src += FileAccess.get_file_as_string("res://sim/" + file_name)
	check(sim_src.contains("CFDamageTable.soldier_damage(amount, cause, s)"), "the soldier damage path reads the table")
	check(sim_src.contains("CFDamageTable.vehicle_damage(1.0, proj.kind, v.kind)"), "the rocket hull hit reads the table")
	check(sim_src.contains("CFDamageTable.vehicle_damage(1.0, p.kind, v.kind)"), "the throwable hit reads the table")
	check(sim_src.contains("CFDamageTable.vehicle_damage(1.0, p.kind, hit_vehicle.kind)"), "the small arms armour hit reads the table")
	var w: SimWorld = SimWorld.new(20261216, false, "us_army", "insurgents", false, false, 1, "test", "firefight", 0, "", CF.SIZE_SKIRMISH, [], [])
	w.ai_enabled = false
	var victim: CFSoldier = w.soldiers[0]
	victim.in_cover = false
	victim.health = 100.0
	var before: float = victim.health
	w.apply_damage_to_soldier(victim, 45.0, -1, CF.Team.INS, CF.UNIT_RED_CELL, "test_bullet")
	check(is_equal_approx(victim.health, before - 45.0), "a 45 damage bullet hit takes 45 health", str(victim.health))
	var before2: float = victim.health
	w.apply_damage_to_soldier(victim, 12.0, -1, CF.Team.INS, CF.UNIT_RED_CELL, "no_such_cause")
	check(is_equal_approx(victim.health, before2 - 12.0), "an unknown cause still takes the raw damage", str(victim.health))
	# Tiny hits keep the 1.0 floor of the path.
	var victim2: CFSoldier = w.soldiers[1]
	victim2.in_cover = false
	victim2.health = 100.0
	w.apply_damage_to_soldier(victim2, 0.2, -1, CF.Team.INS, CF.UNIT_RED_CELL, "rifle")
	check(is_equal_approx(victim2.health, 99.0), "the 1.0 damage floor still holds", str(victim2.health))

func _init() -> void:
	test_table_loads()
	test_every_pair()
	test_new_rows_and_columns()
	test_causes_and_classes()
	test_damage_path()
	print("CHECKS: %d FAILURES: %d" % [checks, fails])
	quit(0 if fails == 0 else 1)
