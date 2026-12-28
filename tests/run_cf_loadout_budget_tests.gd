extends SceneTree
## Checks the squad point budget on the pre-match picker: the cost of each squad
## kind, the budget each map gives, the grey out, the refused pick, the start
## guard and the AI side. No battle is run here: the budget is picker numbers.
##
## Bomber cost moved from 3 to 4 to match data/special_squads.gd:70, buffy call
## 2026-12-27, base cf-next 8e67cde. Rows 40, 46 and 116 moved with it.

var fails: int = 0
var checks: int = 0

func check(ok: bool, what: String, extra: String = "") -> void:
	checks += 1
	if not ok:
		fails += 1
		print("FAIL: ", what, "  ", extra)

func _slots(side: int, size: int) -> Array:
	return CFLoadouts.slots(side, "firefight", size)

func _defaults(side: int, size: int) -> Array:
	return CFLoadouts.default_choices(side, "firefight", size)

func _main_ui(m: Node, action: String, data: Variant = null) -> void:
	m._handle_ui({"action": action, "data": data, "rect": Rect2()}, Vector2.ZERO)

## Every id the picker can offer must carry a price, or the budget would count
## that squad as free.
func test_every_option_has_a_cost() -> void:
	for side in [CF.Team.US, CF.Team.INS]:
		for size in [CF.SIZE_DUEL, CF.SIZE_SKIRMISH, CF.SIZE_GRAND]:
			for sd in _slots(side, size):
				for op in ((sd as Dictionary)["options"] as Array):
					var oid: String = String((op as Dictionary).get("id", ""))
					check(CFSquadBudget.has_cost(oid), "option %s has a price" % oid)
					check(CFSquadBudget.cost_for(oid) > 0, "option %s costs more than 0" % oid)

## The job's costs: rifle 4, special forces 11, bomber 4, heavy 12, and the
## armour slot at 7 for one MRAP and 8 for one scout armoured car.
func test_cost_table() -> void:
	check(CFSquadBudget.cost_for("rifle") == 4, "rifle squad costs 4", str(CFSquadBudget.cost_for("rifle")))
	check(CFSquadBudget.cost_for("special_forces") == 11, "special forces cost 11")
	check(CFSquadBudget.cost_for("suicide_bomber") == 4, "bomber team costs 4")
	check(CFSquadBudget.cost_for("heavy") == 12, "heavy weapons squad costs 12")
	check(CFSquadBudget.cost_for("mrap") == 7, "one MRAP costs 7")
	check(CFSquadBudget.cost_for("light_armour") == 8, "one light armour costs 8")
	check(CFSquadBudget.cost_for("armored") == 7, "an old saved armour group prices as the one MRAP it loads as")
	check(CFSquadBudget.cost_for("special_forces") > CFSquadBudget.cost_for("rifle"), "special forces cost more than a rifle squad")
	check(CFSquadBudget.cost_for("suicide_bomber") == CFSquadBudget.cost_for("rifle"), "bomber and rifle squads cost the same")
	check(CFSquadBudget.cost_for("no_such_kind") == CFSquadBudget.FALLBACK_COST, "a kind with no price costs a rifle squad")

## One budget per map, the Test map at 24, and CFFactions reads the same table.
func test_budget_per_map() -> void:
	check(CFSquadBudget.budget_for_map(CFMaps.TEST_ID) == 24, "the Test map starts at 24", str(CFSquadBudget.budget_for_map(CFMaps.TEST_ID)))
	check(CFFactions.squad_budget(CFMaps.TEST_ID) == 24, "CFFactions gives the Test map 24")
	for id in CFMaps.all_ids():
		check(CFFactions.MAP_BUDGET.has(id), "map %s has a budget" % id)
		check(CFSquadBudget.budget_for_map(id) >= 24, "map %s pays for at least one heavy squad" % id)
		check(CFFactions.squad_budget(id) == CFSquadBudget.budget_for_map(id), "map %s reads the same budget" % id)
	check(CFSquadBudget.budget_for_map("no_such_map") == CFSquadBudget.DEFAULT_BUDGET, "a map with no budget gets the default")
	var sizes: Array = []
	for id2 in CFMaps.all_ids():
		sizes.append(CFSquadBudget.budget_for_map(id2))
	for i in range(1, sizes.size()):
		check(int(sizes[i]) >= int(sizes[i - 1]), "a larger map never gets a smaller budget")

func test_spend_sums_the_picks() -> void:
	var slots: Array = _slots(CF.Team.US, CF.SIZE_GRAND)
	check(CFSquadBudget.spend(slots, ["rifle", "rifle", "rifle", "rifle", "mrap"]) == 23, "4 rifle squads and one MRAP cost 23")
	check(CFSquadBudget.spend(slots, ["heavy", "heavy", "heavy", "heavy", "light_armour"]) == 56, "4 heavy squads and one scout car cost 56")
	check(CFSquadBudget.spend(slots, []) == 0, "no picks spend nothing")
	check(CFSquadBudget.spend(slots, ["", "", "", "", ""]) == 0, "empty picks spend nothing")

## The default force of every side, size and map is inside its map's budget, so
## a player who never touches the picker can always deploy.
## A grand battle moves off the Test map, so it is fought and paid for on Old
## District. That is the same swap _start_custom_game makes.
func _battle_map(id: String, size: int) -> String:
	return CFMaps.battle_map_id(id, size)

func test_defaults_fit_every_map() -> void:
	for id in CFMaps.all_ids():
		for side in [CF.Team.US, CF.Team.INS]:
			for size in [CF.SIZE_DUEL, CF.SIZE_SKIRMISH, CF.SIZE_GRAND, CF.SIZE_ARMY]:
				var budget: int = CFSquadBudget.battle_budget(_battle_map(id, size), size)
				var slots: Array = _slots(side, size)
				var picks: Array = _defaults(side, size)
				var cost: int = CFSquadBudget.spend(slots, picks)
				check(cost <= budget, "%s side %d size %d: the default force fits %d points" % [id, side, size, budget], "%d spent" % cost)
				check(CFSquadBudget.start_ready(budget, slots, picks), "%s side %d size %d: the default force may deploy" % [id, side, size])

## The budget of a battle is the map budget for its size, but never below what
## the fixed slots of that size cost. A field army of 33 slots of 12 men must
## always fit, or the player cannot start.
func test_fixed_slot_floor() -> void:
	var us_slots: Array = _slots(CF.Team.US, CF.SIZE_ARMY)
	var ins_slots: Array = _slots(CF.Team.INS, CF.SIZE_ARMY)
	check(us_slots.size() == 33, "a US field army is 33 slots", str(us_slots.size()))
	check(ins_slots.size() == 32, "an INS field army is 32 slots", str(ins_slots.size()))
	check(CFSquadBudget.cost_for("rifle") == 4, "one 12 man rifle slot costs 4 points", str(CFSquadBudget.cost_for("rifle")))
	# 32 of the 33 slots take a rifle squad; the 33rd is the armour slot, whose
	# cheapest kind is light armour at 7. The cheapest force that fills all 33
	# slots is 32 bomber squads at 4 points and light armour at 7, which is 135.
	var rifle_slots: int = 0
	var cheapest: int = 0
	for sd in us_slots:
		var cheapest_slot: int = 999
		var takes_rifle: bool = false
		for op in ((sd as Dictionary)["options"] as Array):
			var oid: String = String((op as Dictionary).get("id", ""))
			cheapest_slot = mini(cheapest_slot, CFSquadBudget.cost_for(oid))
			if oid == "rifle":
				takes_rifle = true
		if takes_rifle:
			rifle_slots += 1
		cheapest += cheapest_slot
	check(rifle_slots == 32, "32 of the 33 US field army slots take a rifle squad", str(rifle_slots))
	check(rifle_slots * 4 == 128, "those 32 rifle slots cost 128 points", str(rifle_slots * 4))
	check(cheapest == 135, "the cheapest force that fills all 33 slots costs 135", str(cheapest))
	check(CFSquadBudget.cost_for("mrap") == 7, "the armour slot's cheapest kind costs 7")
	check(CFSquadBudget.fixed_slot_floor(CF.SIZE_ARMY) == 135, "the field army default force costs 135", str(CFSquadBudget.fixed_slot_floor(CF.SIZE_ARMY)))
	check(CFSquadBudget.battle_budget(CFMaps.GRAND_ID, CF.SIZE_ARMY) == 384, "Grand Citadel at a field army pays 384", str(CFSquadBudget.battle_budget(CFMaps.GRAND_ID, CF.SIZE_ARMY)))
	# A map budget under the fixed slots is lifted to the fixed slots, so the
	# default force never opens the picker already over budget.
	check(CFSquadBudget.battle_budget(CFMaps.TEST_ID, CF.SIZE_GRAND) == 24, "the Test map at 32 a side keeps its 24", str(CFSquadBudget.battle_budget(CFMaps.TEST_ID, CF.SIZE_GRAND)))
	check(CFSquadBudget.battle_budget(CFMaps.TEST_ID, CF.SIZE_SKIRMISH) == 24, "a skirmish on the Test map keeps its 24")
	check(CFSquadBudget.battle_budget(CFMaps.DISTRICT_ID, CF.SIZE_GRAND) == 30, "Old District at 32 a side keeps its 30")
	check(CFSquadBudget.battle_budget(CFMaps.GRAND_ID, CF.SIZE_GRAND) == 48, "Grand Citadel at 32 a side keeps its 48")

## A saved force over a smaller budget greys its own row out, and only that one.
func test_grey_out() -> void:
	var slots: Array = _slots(CF.Team.US, CF.SIZE_GRAND)
	var picks: Array = ["rifle", "rifle", "rifle", "rifle", "mrap"]
	check(CFSquadBudget.slot_unpaid(8, slots, picks, 4), "the armour row greys out under 8 points")
	check(not CFSquadBudget.slot_unpaid(48, slots, picks, 4), "the armour row is not grey under 48 points")
	var cheap: Array = ["rifle", "", "", "", ""]
	check(not CFSquadBudget.slot_unpaid(4, slots, cheap, 0), "a rifle squad the budget pays for stays lit")
	check(CFSquadBudget.slot_unpaid(3, slots, cheap, 0), "a rifle squad over the budget greys out")
	check(not CFSquadBudget.slot_unpaid(3, slots, cheap, 1), "an empty slot is never grey")

## The picker refuses an option the force cannot pay for, and skips one that
## does not fit to land on the next that does.
func test_refuse_over_budget() -> void:
	var slots: Array = _slots(CF.Team.US, CF.SIZE_GRAND)
	var picks: Array = ["rifle", "rifle", "rifle", "rifle", "mrap"]
	# 16 + 7 = 23 points. A step to the scout car at 8 makes 24, over a budget
	# of 23, so the pick is refused; at 24 it fits.
	check(CFSquadBudget.step_choice(23, slots, picks, 4, 1) == "mrap", "a step to light armour is refused at 23 of 23")
	check(CFSquadBudget.step_choice(24, slots, picks, 4, 1) == "light_armour", "a step to light armour is allowed at 23 of 24")
	# A light-armour pick steps back to the MRAP at 23 of 23.
	var picks2: Array = ["rifle", "rifle", "rifle", "rifle", "light_armour"]
	check(CFSquadBudget.step_choice(23, slots, picks2, 4, -1) == "mrap", "a step down to the MRAP fits at 23 of 23")
	check(not CFSquadBudget.can_pay(23, slots, picks2, 4, "light_armour"), "light armour cannot be paid at 16 of 23")
	check(CFSquadBudget.can_pay(23, slots, picks2, 4, "mrap"), "the MRAP can be paid at 16 of 23")
	# Nothing fits: the pick stays where it was.
	var picks3: Array = ["heavy", "heavy", "heavy", "heavy", "mrap"]
	check(CFSquadBudget.step_choice(10, slots, picks3, 0, 1) == "heavy", "no affordable option leaves the pick alone")

## The start button is off with no squad picked and off over budget.
func test_start_guard() -> void:
	var slots: Array = _slots(CF.Team.US, CF.SIZE_GRAND)
	check(not CFSquadBudget.start_ready(24, slots, ["", "", "", "", ""]), "no pick keeps the start button off")
	check(CFSquadBudget.start_block_text(24, slots, ["", "", "", "", ""]) == "PICK A SQUAD FIRST", "the reason for no pick")
	check(not CFSquadBudget.start_ready(23, slots, ["rifle", "rifle", "rifle", "rifle", "light_armour"]), "24 points of 23 keeps the start button off")
	check(CFSquadBudget.start_block_text(23, slots, ["rifle", "rifle", "rifle", "rifle", "light_armour"]) == "OVER BUDGET  ·  1 POINTS TOO MANY", "the reason over budget", CFSquadBudget.start_block_text(23, slots, ["rifle", "rifle", "rifle", "rifle", "light_armour"]))
	check(CFSquadBudget.start_ready(24, slots, ["rifle", "rifle", "rifle", "rifle", "mrap"]), "23 points of 24 lets the force deploy")
	check(CFSquadBudget.start_block_text(24, slots, ["rifle", "rifle", "rifle", "rifle", "mrap"]) == "", "no reason when the force fits")
	# A single-squad force on the Test map is always inside 24 points.
	for side in [CF.Team.US, CF.Team.INS]:
		var sk: Array = _slots(side, CF.SIZE_SKIRMISH)
		check(CFSquadBudget.start_ready(24, sk, _defaults(side, CF.SIZE_SKIRMISH)), "side %d skirmish defaults may deploy" % side)

## The AI side never spends over the budget, on any map, size or side.
func test_ai_never_over_budget() -> void:
	for id in CFMaps.all_ids():
		for side in [CF.Team.US, CF.Team.INS]:
			for size in [CF.SIZE_DUEL, CF.SIZE_SKIRMISH, CF.SIZE_GRAND, CF.SIZE_ARMY]:
				var budget: int = CFSquadBudget.battle_budget(_battle_map(id, size), size)
				var slots: Array = _slots(side, size)
				var defs: Array = _defaults(side, size)
				var ai: Array = CFSquadBudget.ai_choices(slots, budget, defs)
				check(ai.size() == slots.size(), "%s side %d size %d: the AI fills every slot" % [id, side, size])
				var cost: int = CFSquadBudget.spend(slots, ai)
				check(cost <= budget, "%s side %d size %d: the AI stays inside %d points" % [id, side, size, budget], "%d spent" % cost)
				check(ai == defs, "%s side %d size %d: the AI keeps the default setup when it fits" % [id, side, size])
	# A budget too small for the default setup still never goes over.
	var slots2: Array = _slots(CF.Team.US, CF.SIZE_GRAND)
	var tight: Array = CFSquadBudget.ai_choices(slots2, 10, _defaults(CF.Team.US, CF.SIZE_GRAND))
	check(CFSquadBudget.spend(slots2, tight) <= 10, "the AI fits a 10 point budget", str(CFSquadBudget.spend(slots2, tight)))

## The world keeps the same budget as the picker and gives the AI its picks.
func test_world_budget() -> void:
	var w: SimWorld = SimWorld.new(20261216, false, "us_army", "insurgents", false, false, 1, CFMaps.TEST_ID, "firefight", CF.Team.US, "", CF.SIZE_SKIRMISH, [])
	check(w.squad_budget == 24, "the Test map battle keeps a 24 point budget", str(w.squad_budget))
	check(w.ai_side() == CF.Team.INS, "the AI is the other side from a US player")
	check(w.ai_loadout.size() == _slots(CF.Team.INS, CF.SIZE_SKIRMISH).size(), "the AI side has one pick per slot")
	check(CFSquadBudget.spend(_slots(CF.Team.INS, CF.SIZE_SKIRMISH), w.ai_loadout) <= 24, "the AI side stays inside the budget")
	var w2: SimWorld = SimWorld.new(20261216, false, "us_army", "insurgents", false, false, 1, CFMaps.GRAND_ID, "firefight", CF.Team.INS, "", CF.SIZE_GRAND, [])
	check(w2.squad_budget == CFSquadBudget.budget_for_map(CFMaps.GRAND_ID), "a grand battle keeps its map budget")
	check(w2.ai_side() == CF.Team.US, "the AI is US against an insurgent player")
	check(CFSquadBudget.spend(_slots(CF.Team.US, CF.SIZE_GRAND), w2.ai_loadout) <= w2.squad_budget, "the AI grand force stays inside the budget")
	# The field army battle reads the size scaled budget, and the AI keeps the
	# whole default force instead of the twelve squads a map only budget bought.
	var w3: SimWorld = SimWorld.new(20261216, false, "us_army", "insurgents", false, false, 1, CFMaps.GRAND_ID, "attack", CF.Team.INS, "", CF.SIZE_ARMY, [])
	check(w3.squad_budget == 384, "a field army battle pays 384 on Grand Citadel", str(w3.squad_budget))
	var us_army_slots: Array = _slots(CF.Team.US, CF.SIZE_ARMY)
	check(w3.ai_loadout == _defaults(CF.Team.US, CF.SIZE_ARMY), "the AI field army keeps the whole default force")
	check(CFSquadBudget.spend(us_army_slots, w3.ai_loadout) == 135, "the AI field army spends 135 of 384", str(CFSquadBudget.spend(us_army_slots, w3.ai_loadout)))
	# The default field army force on Grand Citadel starts and runs, both sides
	# whole, which is the screen Jameson had in his hand.
	var w4: SimWorld = SimWorld.new(20261224, false, "us_army", "insurgents", false, false, 1, CFMaps.GRAND_ID, "attack", CF.Team.US, "", CF.SIZE_ARMY, _defaults(CF.Team.US, CF.SIZE_ARMY))
	check(w4.squad_budget == 384, "the field army battle on Grand Citadel pays 384", str(w4.squad_budget))
	check(CFSquadBudget.start_ready(w4.squad_budget, us_army_slots, w4.player_loadout), "the default field army force may deploy")
	check(w4.ai_loadout == _defaults(CF.Team.INS, CF.SIZE_ARMY), "the INS field army keeps its whole default force")
	for t in range(30):
		w4.step()
	check(w4.tick == 30, "the 384 vs 384 grand battle runs 30 ticks", str(w4.tick))

## The number on the briefing is the number the battle builds. All four big maps
## at 32 a side and at field army, through the one map resolver.
func test_briefing_and_battle_agree() -> void:
	for id in [CFMaps.DISTRICT_ID, CFMaps.VALLEY_ID, CFMaps.CITADEL_ID, CFMaps.GRAND_ID]:
		for size in [CF.SIZE_GRAND, CF.SIZE_ARMY]:
			var resolved: String = CFMaps.battle_map_id(id, size)
			check(resolved == id, "%s stays %s at size %d" % [id, id, size], resolved)
			var battle: int = CFSquadBudget.battle_budget(resolved, size, "firefight")
			check(CFBriefing.budget(id, size) == battle, "%s size %d: the briefing pays %d like the battle" % [id, size, battle], str(CFBriefing.budget(id, size)))
			check(CFBriefing.budget_line(id, size) == "POINTS  %d" % battle, "%s size %d: the briefing line shows %d" % [id, size, battle], CFBriefing.budget_line(id, size))
			var br: Dictionary = CFBriefing.brief(id, "firefight", CF.Team.US, "", 0, size)
			check(int(br["budget"]) == battle, "%s size %d: the brief carries %d" % [id, size, battle], str(br["budget"]))
			check(String(br["budget_line"]) == "POINTS  %d" % battle, "%s size %d: the brief line shows %d" % [id, size, battle], String(br["budget_line"]))
			var w: SimWorld = SimWorld.new(20261216, false, "us_army", "insurgents", false, false, 1, id, "firefight", CF.Team.US, "", size, [])
			check(w.map_id == resolved, "%s size %d: the battle fights on %s" % [id, size, resolved], w.map_id)
			check(w.squad_budget == battle, "%s size %d: the battle pays %d like the briefing" % [id, size, battle], str(w.squad_budget))
	# The Test map at field army is fought on Old District and reads 240 on the
	# briefing, on the picker and in the battle.
	check(CFMaps.battle_map_id(CFMaps.TEST_ID, CF.SIZE_ARMY) == CFMaps.DISTRICT_ID, "the Test map at field army resolves to Old District")
	check(CFSquadBudget.battle_budget(CFMaps.battle_map_id(CFMaps.TEST_ID, CF.SIZE_ARMY), CF.SIZE_ARMY, "firefight") == 240, "the Test map at field army pays 240 on Old District")
	check(CFBriefing.budget(CFMaps.TEST_ID, CF.SIZE_ARMY) == 240, "the Test map field army briefing reads 240", str(CFBriefing.budget(CFMaps.TEST_ID, CF.SIZE_ARMY)))
	var w_test: SimWorld = SimWorld.new(20261216, false, "us_army", "insurgents", false, false, 1, CFMaps.TEST_ID, "firefight", CF.Team.US, "", CF.SIZE_ARMY, [])
	check(w_test.map_id == CFMaps.DISTRICT_ID, "the Test map field army battle fights on Old District", w_test.map_id)
	check(w_test.squad_budget == 240, "the Test map field army battle pays 240", str(w_test.squad_budget))
	var m: Node = load("res://main.gd").new()
	m.shot_mode = false
	m._to_menu()
	m.settings.reset_loadouts()
	_main_ui(m, "menu_page", "custom_map")
	_main_ui(m, "custom_pick_map", CFMaps.TEST_ID)
	_main_ui(m, "custom_pick_mode", "firefight")
	_main_ui(m, "custom_pick_side", CF.Team.US)
	_main_ui(m, "custom_pick_difficulty", 1)
	_main_ui(m, "custom_pick_size", CF.SIZE_ARMY)
	_main_ui(m, "custom_pick_force")
	check(m.menu_page == "custom_loadout", "the Test map field army opens the picker straight away", String(m.menu_page))
	var br_test: Dictionary = CFBriefing.brief(String(m.custom_map_id), String(m.custom_mode), int(m.custom_side), "", 0, int(m.custom_battle_size))
	check(int(br_test["budget"]) == 240, "the Test map field army brief data shows 240", str(br_test["budget"]))
	check(String(br_test["title"]) == CFMaps.map_name(CFMaps.DISTRICT_ID), "the Test map field army brief data names Old District", String(br_test["title"]))
	check(m.menu_page == "custom_loadout", "the picker opens for the Test map field army", String(m.menu_page))
	check(String(m.custom_map_id) == CFMaps.TEST_ID, "the chosen map stays the Test map", String(m.custom_map_id))
	check(m._loadout_map() == CFMaps.DISTRICT_ID, "the picker map resolves to Old District", m._loadout_map())
	check(m._loadout_budget() == 240, "the Test map field army picker reads 240", str(m._loadout_budget()))
	check(CFUiSource.text().contains("CFMaps.battle_map_id("), "the picker draws through the map resolver")
	m.free()

func test_points_text() -> void:
	check(CFSquadBudget.points_text(16, 24) == "POINTS 16 OF 24", "the picker line", CFSquadBudget.points_text(16, 24))
	check(CFSquadBudget.points_text(30, 24) == "POINTS 30 OF 24", "the picker line over budget")

func _init() -> void:
	test_every_option_has_a_cost()
	test_cost_table()
	test_budget_per_map()
	test_spend_sums_the_picks()
	test_defaults_fit_every_map()
	test_fixed_slot_floor()
	test_grey_out()
	test_refuse_over_budget()
	test_start_guard()
	test_ai_never_over_budget()
	test_world_budget()
	test_briefing_and_battle_agree()
	test_points_text()
	print("CHECKS: %d FAILURES: %d" % [checks, fails])
	quit(0 if fails == 0 else 1)
