extends SceneTree
## Checks that the deploy picker line names only the men a squad really holds.
## The line is read from the same roster the game builds, so it can never claim
## a marksman or an RPG gunner in a squad that has no room for the specialist.

var fails: int = 0
var checks: int = 0

func check(ok: bool, what: String, extra: String = "") -> void:
	checks += 1
	if not ok:
		fails += 1
		print("FAIL: ", what, "  ", extra)

func _options(side: int, size: int) -> Array:
	var slots: Array = CFLoadouts.slots(side, "firefight", size)
	var out: Array = []
	for sd in slots:
		var d: Dictionary = sd
		if String(d.get("id", "")) == "armor":
			continue
		out.append_array(d["options"] as Array)
	return out

func _roles_have(roster: Array, role: String) -> bool:
	for e in roster:
		if CFSquadCard.role_of(e as Dictionary) == role:
			return true
	return false

func _is_special(option_id: String) -> bool:
	return CFSpecialSquads.is_special(option_id)

## Every squad option of both sides and both sizes: men and roles agree.
func test_every_option_line_matches_roster() -> void:
	for side in [CF.Team.US, CF.Team.INS]:
		for size in [CF.SIZE_SKIRMISH, CF.SIZE_GRAND]:
			var n: int = CF.normalize_battle_size(size)
			var per: int = 8 if n >= CF.SIZE_GRAND else 6
			for op in _options(side, size):
				var o: Dictionary = op
				var oid: String = String(o.get("id", ""))
				# A unit the side cannot field is shown as unavailable, not as a squad
				# it can deploy; its roster line is checked on the side that can.
				if not CFLoadouts.option_allowed(oid, side):
					continue
				var text: String = String(o.get("roles", ""))
				var roster: Array = CFSquadCard.roster_for(side, oid, per)
				check(not text.is_empty(), "side %d %s: the picker line is not empty" % [side, oid])
				var heads: String = "1 SOLDIER" if roster.size() == 1 else "%d SOLDIERS" % roster.size()
				check(text.begins_with(heads), "side %d %s: the line names the real head count %d" % [side, oid, roster.size()], text)
				check(text.contains("Marksman") == _roles_have(roster, "MARKSMAN"), "side %d %s: the line names a marksman only when one deploys" % [side, oid], text)
				var has_launcher: bool = _roles_have(roster, "RPG") or _roles_have(roster, "LAUNCHER")
				var line_launcher: bool = text.contains("RPG-7") or text.contains("JAVELIN") or text.contains("SPG-9")
				check(line_launcher == has_launcher, "side %d %s: the line names a launcher only when one deploys" % [side, oid], text)

## The cases buffy-3 named: the 6-man roster has no specialist, so the line
## drops the marksman on the US side and the RPG on the insurgent side.
func test_six_man_line_drops_the_specialist() -> void:
	var us: String = CFLoadouts.squad_roles_text(CF.Team.US, "rifle", 6)
	check(not us.contains("Marksman"), "US 6-man rifle squad claims no marksman", us)
	check(us.contains("gunner"), "US 6-man rifle squad still shows its machine gun", us)
	check(us.contains("Medic"), "US 6-man rifle squad still shows its medic", us)
	check(us.begins_with("6 SOLDIERS"), "US 6-man rifle squad says six men", us)
	var ins: String = CFLoadouts.squad_roles_text(CF.Team.INS, "rifle", 6)
	check(not ins.contains("RPG"), "INS 6-man rifle cell claims no RPG", ins)
	check(ins.contains("PKM gunner"), "INS 6-man rifle cell shows its machine gun", ins)
	check(ins.contains("Medic"), "INS 6-man rifle cell shows its medic", ins)

## The 8-man roster has slot 7, so the specialist comes back.
func test_eight_man_line_has_the_specialist() -> void:
	var us: String = CFLoadouts.squad_roles_text(CF.Team.US, "rifle", 8)
	check(us.contains("Marksman M14"), "US 8-man rifle squad shows its marksman", us)
	check(us.begins_with("8 SOLDIERS"), "US 8-man rifle squad says eight men", us)
	var ins: String = CFLoadouts.squad_roles_text(CF.Team.INS, "rifle", 8)
	check(ins.contains("RPG-7"), "INS 8-man rifle cell shows its RPG gunner", ins)

## The line is built once per option, so the picker can call it every frame.
func test_line_is_stable() -> void:
	var a: String = CFLoadouts.squad_roles_text(CF.Team.US, "assault", 6)
	var b: String = CFLoadouts.squad_roles_text(CF.Team.US, "assault", 6)
	check(a == b, "the same option gives the same line")

func _init() -> void:
	test_every_option_line_matches_roster()
	test_six_man_line_drops_the_specialist()
	test_eight_man_line_has_the_specialist()
	test_line_is_stable()
	print("CHECKS: %d FAILURES: %d" % [checks, fails])
	quit(0 if fails == 0 else 1)
