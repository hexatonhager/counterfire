extends SceneTree
## Squad card readout suite: before a pick, the card says the men count, the
## squad's roles (leader, LMG, marksman, grenade, RPG, medic), the launcher or
## ATGM it carries and the armour class where it has one.
## One test per squad type: the card text must match the roster the option
## builds. The base roster is also compared with SimWorld's own builder, so the
## card can never drift from the game.
## Run: godot --headless --path . -s res://tests/run_cf_squad_card_readout_tests.gd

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

func _initialize() -> void:
	print("=== Counterfire squad card readout tests ===")
	test_base_roster_matches_sim()
	test_us_types()
	test_ins_types()
	test_duel_leaders()
	test_armour_slot()
	test_card_text_shape()
	test_no_new_guns()
	print("CHECKS: %d   FAILURES: %d" % [passed, failed])
	if failed > 0:
		print("FAILED: ", failures)
	quit()

func _world() -> SimWorld:
	var w: SimWorld = SimWorld.new(20261222, false, "us_army", "insurgents", false, false, 1, "test", "firefight", CF.Team.US, "", CF.SIZE_SKIRMISH, [])
	w.ai_enabled = false
	return w

## The card must read the same roster the game builds.
func test_base_roster_matches_sim() -> void:
	var w: SimWorld = _world()
	for side in [CF.Team.US, CF.Team.INS]:
		var fac: String = "us_army" if side == CF.Team.US else "insurgents"
		for count in [6, 8]:
			var mine: Array = CFSquadCard.base_roster(side, count)
			var game: Array = w._squad_roster(fac, 0, count, false)
			var same: bool = mine.size() == game.size()
			if same:
				for i in range(mine.size()):
					var a: Dictionary = mine[i]
					var b: Dictionary = game[i]
					if String(a.get("role", "")) != String(b.get("role", "")) or String(a.get("weapon", "")) != String(b.get("weapon", "")):
						same = false
						break
			check(same, "base roster of %s at %d men matches the game" % [fac, count])
	check(CFSquadCard.base_roster(CF.Team.US, 8, 3, true).size() == 8, "combined arms fourth squad holds 8 men")

## The card text, roles and launcher for one option, checked against its roster.
func card_matches_roster(side: int, option_id: String, count: int, label: String, must_have: Array = []) -> void:
	var roster: Array = CFSquadCard.roster_for(side, option_id, count)
	var card: Dictionary = CFSquadCard.readout(roster)
	check(int(card["men"]) == roster.size(), label + " card men count matches the roster", "%d / %d" % [int(card["men"]), roster.size()])
	var men_txt: String = "1 MAN" if roster.size() == 1 else "%d MEN" % roster.size()
	check(String(card["text"]).begins_with(men_txt), label + " card text opens with the men count", String(card["text"]))
	# Every role on the card is carried by a man in the roster, and every man
	# except a plain rifleman shows up on the card.
	var seen: Dictionary = {}
	for e in roster:
		seen[CFSquadCard.role_of(e as Dictionary)] = true
	var roles: Array = card["roles"]
	var all_seen: bool = true
	for r in roles:
		if not seen.has(String(r)):
			all_seen = false
	for r2 in seen:
		if String(r2) != "RIFLEMAN" and not (String(r2) in roles):
			all_seen = false
	check(all_seen, label + " card roles match the roster", str(roles))
	var text_holds: bool = true
	for r3 in roles:
		if not String(card["text"]).contains(String(r3)):
			text_holds = false
	check(text_holds, label + " card text names every role", String(card["text"]))
	for need in must_have:
		check(String(need) in roles, label + " card shows " + String(need), str(roles))
	var roster_launcher: String = CFSquadCard.launcher_of(roster)
	check(String(card["launcher"]) == roster_launcher, label + " card launcher matches the roster", String(card["launcher"]))
	if roster_launcher != "":
		check(String(card["text"]).contains(roster_launcher), label + " card text names the launcher", roster_launcher)

func test_us_types() -> void:
	card_matches_roster(CF.Team.US, "rifle", 6, "US rifle squad", ["LEADER", "LMG", "MEDIC"])
	card_matches_roster(CF.Team.US, "rifle", 8, "US rifle squad at 8 men", ["LEADER", "LMG", "MARKSMAN", "MEDIC"])
	card_matches_roster(CF.Team.US, "assault", 6, "US assault squad", ["LEADER", "GRENADE"])
	card_matches_roster(CF.Team.US, "heavy", 6, "US heavy squad", ["LEADER", "LMG"])
	card_matches_roster(CF.Team.US, "recon", 6, "US recon squad", ["LEADER", "MARKSMAN"])
	card_matches_roster(CF.Team.US, "at", 6, "US anti-armor squad", ["LEADER", "LAUNCHER"])
	card_matches_roster(CF.Team.US, "special_forces", 6, "US special forces", ["LEADER", "MARKSMAN", "GRENADE"])
	# Suicide bombers are an insurgent-side kind; US gets a plain squad instead.
	card_matches_roster(CF.Team.INS, "suicide_bomber", 6, "INS bomber card", ["BOMBER"])
	card_matches_roster(CF.Team.US, "suicide_bomber", 6, "US forbidden bomber slot falls back to a rifle squad", ["LEADER", "LMG", "MEDIC", "ENGINEER"])
	var at: Dictionary = CFSquadCard.readout(CFSquadCard.roster_for(CF.Team.US, "at", 6))
	check(String(at["launcher"]) == "JAVELIN", "US anti-armor card names the Javelin ATGM", String(at["launcher"]))
	var bomber: Dictionary = CFSquadCard.readout(CFSquadCard.roster_for(CF.Team.INS, "suicide_bomber", 6))
	check(int(bomber["men"]) == 3 and String(bomber["text"]) == "3 MEN · BOMBER · blows up within 40 px of an enemy", "bomber card reads 3 MEN · BOMBER and what he does", String(bomber["text"]))

func test_ins_types() -> void:
	card_matches_roster(CF.Team.INS, "rifle", 6, "INS rifle cell", ["LEADER", "LMG", "MEDIC", "GRENADE"])
	card_matches_roster(CF.Team.INS, "rifle", 8, "INS rifle cell at 8 men", ["LEADER", "LMG", "RPG", "MEDIC"])
	card_matches_roster(CF.Team.INS, "assault", 6, "INS assault cell", ["LEADER", "GRENADE"])
	card_matches_roster(CF.Team.INS, "heavy", 6, "INS MG cell", ["LEADER", "LMG"])
	card_matches_roster(CF.Team.INS, "heavy", 8, "INS MG cell at 8 men", ["LEADER", "LMG", "RPG"])
	card_matches_roster(CF.Team.INS, "recon", 6, "INS recon cell", ["LEADER", "MARKSMAN"])
	card_matches_roster(CF.Team.INS, "at", 6, "INS anti-armor cell", ["LEADER", "LAUNCHER"])
	card_matches_roster(CF.Team.INS, "special_forces", 6, "INS special forces slot falls back to a rebel cell", ["LEADER", "LMG", "MEDIC", "GRENADE"])
	card_matches_roster(CF.Team.INS, "suicide_bomber", 6, "INS bomber card", ["BOMBER"])
	var rifle: Dictionary = CFSquadCard.readout(CFSquadCard.roster_for(CF.Team.INS, "rifle", 8))
	check(String(rifle["launcher"]) == "RPG-7", "INS rifle cell card names the RPG", String(rifle["launcher"]))
	var small: Dictionary = CFSquadCard.readout(CFSquadCard.roster_for(CF.Team.INS, "rifle", 6))
	check(String(small["launcher"]) == "", "a 6-man INS rifle cell card claims no RPG", String(small["launcher"]))

func test_duel_leaders() -> void:
	for side in [CF.Team.US, CF.Team.INS]:
		for oid in ["leader_rifle", "leader_assault", "leader_marksman", "leader_heavy"]:
			var roster: Array = CFSquadCard.roster_for(side, String(oid), 1)
			var card: Dictionary = CFSquadCard.readout(roster)
			var who: String = "US" if side == CF.Team.US else "INS"
			check(int(card["men"]) == 1, "%s %s card reads one man" % [who, String(oid)])
			check(String(card["text"]).begins_with("1 MAN · LEADER"), "%s %s card names the leader" % [who, String(oid)], String(card["text"]))

func test_armour_slot() -> void:
	var txt: String = CFSquadCard.card_line(CF.Team.US, "mrap", 0)
	check(txt.begins_with("ARMOUR"), "armour card names the armour class", txt)
	check(txt.contains("MRAP") and txt.contains("1 VEHICLE"), "MRAP card names its single vehicle", txt)
	var light: String = CFSquadCard.card_line(CF.Team.US, "light_armour", 0)
	check(light.contains("STEEL") and light.contains("1 VEHICLE"), "light armour card names one scout car", light)
	check(CFSquadCard.card_line(CF.Team.US, "armored", 0) == txt, "an old saved armour group reads as one MRAP")
	var ro: Dictionary = CFSquadCard.readout_for(CF.Team.US, "mrap", 0)
	check(String(ro["armour"]) != "" and int(ro["men"]) == 0, "armour card has an armour class and no men count")
	check(CFSquadCard.card_line(CF.Team.INS, "suicide_bomber", 6).find("ARMOUR") < 0, "a squad card carries no armour class", CFSquadCard.card_line(CF.Team.INS, "suicide_bomber", 6))

func test_card_text_shape() -> void:
	var line: String = CFSquadCard.card_line(CF.Team.US, "rifle", 6)
	check(line == "6 MEN · LEADER · LMG · MEDIC · ENGINEER", "US rifle card reads men then roles in order", line)
	check(not line.contains("  "), "card line has no double space", line)
	var grand: String = CFSquadCard.card_line(CF.Team.US, "rifle", 8)
	check(grand.begins_with("8 MEN"), "grand battle card reads 8 men", grand)

func test_no_new_guns() -> void:
	check(CFWeapons.infantry_ids().size() == 10, "the ten infantry weapons are unchanged", str(CFWeapons.infantry_ids().size()))
	check(not CFWeapons.has_weapon("m203"), "no grenade launcher gun was added")
	check(not CFWeapons.has_weapon("at4"), "no AT4 gun was added")
