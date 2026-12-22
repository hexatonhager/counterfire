extends SceneTree
## Counter Terror small-arms table suite: magazine and calibre come from the mod
## data. Counterfire keeps its damage, spread, recoil, its own burst gaps and
## its own tuned bullet travel speed. One test per weapon family reads the game
## table back against the mod table.
## Run: godot --headless --path . -s res://tests/run_cf_ct_weapon_table_tests.gd

var passed: int = 0
var failed: int = 0
var failures: Array = []

const RATE_SLACK: int = 2

## The game's own burst gaps, as they stood on cf-next (buffy-3 ruling: kept).
const GAME_GAP: Dictionary = {
	"carbine": 0.080, "saw": 0.065, "mp5": 0.060, "ak": 0.084,
	"rpk": 0.075, "pkm": 0.06, "g3": 0.11, "hmg": 0.07,
}

func check(cond: bool, name: String, detail: String = "") -> void:
	if cond:
		passed += 1
		print("PASS  ", name)
	else:
		failed += 1
		failures.append(name)
		print("FAIL  ", name, ("  [" + detail + "]") if detail != "" else "")

func _initialize() -> void:
	print("=== Counterfire Counter Terror weapon table tests ===")
	test_mod_table_complete()
	test_line_format()
	test_family("rifle", ["carbine", "ak", "g3"])
	test_family("lmg", ["saw", "rpk", "pkm", "hmg"])
	test_family("smg", ["mp5"])
	test_family("pistol", ["p229", "Glock 19"])
	test_untouched_numbers()
	test_tuned_speeds()
	test_no_new_guns()
	print("CHECKS: %d   FAILURES: %d" % [passed, failed])
	if failed > 0:
		print("FAILED: ", failures)
	quit()

func test_mod_table_complete() -> void:
	var total: int = 0
	for fam in CFCtWeaponStats.FAMILIES:
		var names: Array = CFCtWeaponStats.FAMILIES[fam]
		var ok: bool = true
		for n in names:
			total += 1
			if not CFCtWeaponStats.has_mod(String(n)):
				ok = false
				continue
			var s: Dictionary = CFCtWeaponStats.stat(String(n))
			if int(s["rof"]) <= 0 or int(s["mag"]) <= 0 or float(s["muzzle"]) <= 0.0:
				ok = false
		check(ok, "mod table holds every " + fam + " weapon", str(names.size()))
	check(total == 31, "31 mod weapons are on the table", str(total))

func test_line_format() -> void:
	var line: String = CFCtWeaponStats.stat_line("M4")
	check(line == "M4 800/30/910 5.56", "stat line reads name/rate/mag/muzzle/calibre", line)
	check(CFCtWeaponStats.stat_line("PKM") == "PKM 650/100/825", "a weapon with no calibre leaves it out", CFCtWeaponStats.stat_line("PKM"))
	check(CFCtWeaponStats.shot_gap("M4") > 0.074 and CFCtWeaponStats.shot_gap("M4") < 0.076, "800 rounds a minute is a 0.075 s gap", str(CFCtWeaponStats.shot_gap("M4")))

func test_family(fam: String, ids: Array) -> void:
	var names: Array = CFCtWeaponStats.FAMILIES[fam]
	check(names.size() > 0, "the mod lists " + fam + " weapons")
	for wid in ids:
		var id: String = String(wid)
		var mod: String = CFCtWeaponStats.mod_name(id)
		if mod == "":
			# A pistol has no Counterfire weapon yet. The table still reads back.
			check(CFCtWeaponStats.has_mod(id) and not CFWeapons.has_weapon(id), "table only weapon: " + id)
			continue
		var w: Dictionary = CFWeapons.get_weapon(id)
		check(int(w["mag"]) == CFCtWeaponStats.mag(mod), "magazine of " + id + " matches " + mod, str(w["mag"]))
		check(absf(float(w["speed"]) - CFCtWeaponStats.travel_speed(id)) < 0.5, "bullet speed of " + id + " stays tuned", str(w["speed"]))
		check(CFCtWeaponStats.muzzle(mod) > 0.0, "mod muzzle figure of " + id + " stays on the table", str(CFCtWeaponStats.muzzle(mod)))
		check(absf(float(w["burst_gap"]) - float(GAME_GAP[id])) < 0.0005, "burst gap of " + id + " stays the game's own", str(w["burst_gap"]))
		var cal: String = CFCtWeaponStats.calibre(mod)
		check(CFWeapons.calibre(id) == cal, "calibre of " + id + " matches " + mod, CFWeapons.calibre(id))

func test_untouched_numbers() -> void:
	# Damage stays with Counterfire, not with the mod.
	var w: Dictionary = CFWeapons.get_weapon("carbine")
	check(float(w["damage_min"]) == 26.0 and float(w["damage_max"]) == 36.0, "M4 damage kept at 26 to 36", "%.1f-%.1f" % [float(w["damage_min"]), float(w["damage_max"])])
	check(float(w["spread"]) == 3.6, "M4 spread kept", str(w["spread"]))
	check(float(w["cooldown"]) == 1.05 and int(w["burst"]) == 3, "M4 cooldown and burst kept", "%.2f / %d" % [float(w["cooldown"]), int(w["burst"])])
	var wm: Dictionary = CFWeapons.get_weapon("pkm")
	check(float(wm["suppress"]) == 1.2, "PKM suppression kept", str(wm["suppress"]))
	check(float(wm["reload_time"]) == 5.0, "PKM reload time kept", str(wm["reload_time"]))

func test_tuned_speeds() -> void:
	# buffy-3 ruling: the mod muzzle figure is data only. The game keeps its own
	# travel speed, so the wounded-and-aid fight in the 6v6 battle test holds.
	var all_tuned: bool = true
	var all_differ: bool = true
	for id in CFCtWeaponStats.TUNED_SPEED:
		var w: Dictionary = CFWeapons.get_weapon(String(id))
		if absf(float(w["speed"]) - float(CFCtWeaponStats.TUNED_SPEED[id])) > 0.5:
			all_tuned = false
		var mod: String = CFCtWeaponStats.mod_name(String(id))
		if absf(CFCtWeaponStats.muzzle(mod) - float(CFCtWeaponStats.TUNED_SPEED[id])) < 0.5:
			all_differ = false
	check(CFCtWeaponStats.TUNED_SPEED.size() == 8, "eight weapons carry a tuned bullet speed", str(CFCtWeaponStats.TUNED_SPEED.size()))
	check(all_tuned, "every matched weapon keeps its tuned bullet speed")
	check(all_differ, "the mod muzzle figure is held apart from the tuned speed")
	check(absf(float(CFWeapons.get_weapon("carbine")["speed"]) - 1100.0) < 0.5, "M4 bullet speed is back at 1100")

func test_no_new_guns() -> void:
	check(CFWeapons.infantry_ids().size() == 10, "the ten infantry weapons are unchanged", str(CFWeapons.infantry_ids().size()))
	check(CFWeapons.DATA.size() == 20, "the game table still holds 20 weapons", str(CFWeapons.DATA.size()))
	check(not CFWeapons.has_weapon("m16") and not CFWeapons.has_weapon("ak_74") and not CFWeapons.has_weapon("glock_19"), "no mod weapon became a Counterfire gun")
	check(CFCtWeaponStats.MATCHED.size() == 8, "eight game weapons are matched to the mod", str(CFCtWeaponStats.MATCHED.size()))
