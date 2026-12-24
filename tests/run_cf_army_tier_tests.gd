extends SceneTree
## Field army tier suite: the fourth battle size is offered in the custom game
## difficulty step, the step still fits a phone screen, tapping it sets the size
## a custom game then spawns, and the map budget can pay for a field army while
## every other size reads the budget it read before.
## Run: godot --headless --path . -s res://tests/run_cf_army_tier_tests.gd

var passed: int = 0
var failed: int = 0
var failures: Array = []
var main: Node = null

func check(cond: bool, name: String, detail: String = "") -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		failures.append(name)
		print("FAIL  ", name, ("  [" + detail + "]") if detail != "" else "")

func _main_ui(m: Node, action: String, data: Variant = null) -> void:
	m._handle_ui({"action": action, "data": data, "rect": Rect2()}, Vector2.ZERO)

func _men(w: SimWorld, team: int) -> int:
	var n: int = 0
	for s in w.soldiers:
		if s != null and s.team == team:
			n += 1
	return n

## Draw the difficulty step at one screen size and hand back its tap boxes.
func _draw_page(vp: Vector2) -> Array:
	main.ui.size = vp
	main.ui._hits.clear()
	main.ui.queue_redraw()
	await process_frame
	await process_frame
	return main.ui._hits.duplicate()

func _hits_with(hits: Array, action: String) -> Array:
	var out: Array = []
	for h in hits:
		if String((h as Dictionary)["action"]) == action:
			out.append(h)
	return out

## The four sizes the step offers, smallest first.
func test_size_choices() -> void:
	var sizes: Array = CFGameUI.battle_size_choices()
	check(sizes.size() == 4, "the custom game offers four battle sizes", str(sizes))
	check(int(sizes[0]) == CF.SIZE_DUEL, "the first size is the duel", str(sizes))
	check(int(sizes[1]) == CF.SIZE_SKIRMISH, "the second size is skirmish", str(sizes))
	check(int(sizes[2]) == CF.SIZE_GRAND, "the third size is the big battle", str(sizes))
	check(int(sizes[3]) == CF.SIZE_ARMY, "the fourth size is the field army", str(sizes))
	check(int(sizes[3]) == 384, "the field army size is 384 a side", str(sizes[3]))
	check(CFGameUI.size_detail_line(CF.SIZE_ARMY) == "32 squads of 12 men a side  ·  768 men on the field", "the field army line names 32 squads of 12 and 768 men", CFGameUI.size_detail_line(CF.SIZE_ARMY))
	check(CFGameUI.size_detail_line(CF.SIZE_GRAND) == "4 squads of 8 men a side  ·  64 men on the field", "the big battle line names 4 squads of 8", CFGameUI.size_detail_line(CF.SIZE_GRAND))
	check(CFGameUI.size_detail_line(CF.SIZE_SKIRMISH) == "one squad of 6 men a side  ·  12 men on the field", "the skirmish line is unchanged in meaning", CFGameUI.size_detail_line(CF.SIZE_SKIRMISH))
	check(CFGameUI.size_detail_line(CF.SIZE_DUEL) == "one man a side  ·  two men on the field", "the duel line reads as one man a side", CFGameUI.size_detail_line(CF.SIZE_DUEL))
	check(CF.battle_size_name(CF.SIZE_ARMY).contains("384"), "the full field army name names 384", CF.battle_size_name(CF.SIZE_ARMY))

## The step draws all four size boxes, and every box stays on the screen at a
## phone size and at a desktop size.
func test_picker_offers_four() -> void:
	for vp in [Vector2(844, 390), Vector2(1080, 608), Vector2(1280, 720), Vector2(1920, 1080)]:
		main._to_menu()
		main.menu_page = "custom_difficulty"
		main.custom_battle_size = CF.SIZE_ARMY
		var hits: Array = await _draw_page(vp)
		var size_hits: Array = _hits_with(hits, "custom_pick_size")
		check(size_hits.size() == 4, "the step draws four size boxes at %dx%d" % [int(vp.x), int(vp.y)], str(size_hits.size()))
		var values: Array = []
		for h in size_hits:
			values.append(int((h as Dictionary)["data"]))
		values.sort()
		check(values == [CF.SIZE_DUEL, CF.SIZE_SKIRMISH, CF.SIZE_GRAND, CF.SIZE_ARMY], "the four boxes carry the four sizes at %dx%d" % [int(vp.x), int(vp.y)], str(values))
		var off: int = 0
		var worst: String = ""
		for h in size_hits:
			var r: Rect2 = (h as Dictionary)["rect"]
			if r.position.x < -0.5 or r.position.y < -0.5 or r.end.x > vp.x + 0.5 or r.end.y > vp.y + 0.5:
				off += 1
				worst = str(r)
		check(off == 0, "every size box stays on a %dx%d screen" % [int(vp.x), int(vp.y)], "%d off, %s" % [off, worst])
		var back: Array = _hits_with(hits, "menu_back")
		check(back.size() == 1, "the step still draws its BACK box at %dx%d" % [int(vp.x), int(vp.y)], str(back.size()))
		if back.size() == 1:
			var btop: float = ((back[0] as Dictionary)["rect"] as Rect2).position.y
			var overlap: int = 0
			for h in _hits_with(hits, "custom_pick_size") + _hits_with(hits, "custom_pick_difficulty") + _hits_with(hits, "custom_pick_force"):
				if ((h as Dictionary)["rect"] as Rect2).end.y > btop + 0.5:
					overlap += 1
			check(overlap == 0, "no pick box runs into BACK at %dx%d" % [int(vp.x), int(vp.y)], str(overlap))
		check(_hits_with(hits, "custom_pick_difficulty").size() == 3, "the step still draws three difficulty boxes at %dx%d" % [int(vp.x), int(vp.y)])
		check(_hits_with(hits, "custom_pick_force").size() == 1, "the step still draws the NEXT box at %dx%d" % [int(vp.x), int(vp.y)])

## A tap on the field army box sets the size and keeps the step open.
func test_tap_sets_size() -> void:
	main._to_menu()
	main.menu_page = "custom_difficulty"
	main.custom_battle_size = CF.SIZE_SKIRMISH
	_main_ui(main, "custom_pick_size", CF.SIZE_ARMY)
	check(int(main.custom_battle_size) == CF.SIZE_ARMY, "a tap on 384 sets the field army size", str(main.custom_battle_size))
	check(String(main.menu_page) == "custom_difficulty", "a size tap keeps the difficulty step open", String(main.menu_page))
	_main_ui(main, "custom_pick_size", CF.SIZE_SKIRMISH)
	check(int(main.custom_battle_size) == CF.SIZE_SKIRMISH, "a tap on 6 goes back to skirmish", str(main.custom_battle_size))

## The force picker the field army size opens holds 32 squads of 12 and the
## armour slot, and the map budget can pay for it.
func test_force_picker() -> void:
	main._to_menu()
	main.menu_page = "custom_map"
	_main_ui(main, "custom_pick_map", CFMaps.TEST_ID)
	_main_ui(main, "custom_pick_mode", "firefight")
	_main_ui(main, "custom_pick_side", CF.Team.US)
	_main_ui(main, "custom_pick_difficulty", 1)
	_main_ui(main, "custom_pick_size", CF.SIZE_ARMY)
	_main_ui(main, "custom_pick_force", null)
	check(String(main.menu_page) == "custom_briefing", "NEXT opens the briefing, as it does for every size", String(main.menu_page))
	_main_ui(main, "briefing_start", null)
	check(String(main.menu_page) == "custom_loadout", "START opens the force picker", String(main.menu_page))
	check(int(main.loadout_size) == CF.SIZE_ARMY, "the picker is opened for the field army size", str(main.loadout_size))
	check(main.loadout_slots.size() == 33, "the US field army picker holds 32 squad slots and the armour slot", str(main.loadout_slots.size()))
	var twelve: bool = true
	for i in range(32):
		if String((main.loadout_slots[i] as Dictionary)["subtitle"]) != "12 soldiers":
			twelve = false
	check(twelve, "every one of the 32 slots says 12 soldiers")
	check(String((main.loadout_slots[32] as Dictionary)["id"]) == "armor", "the last slot is the armour slot")
	var summary: String = CFLoadouts.slot_summary(CF.Team.US, "firefight", CF.SIZE_ARMY)
	check(summary.contains("384 SOLDIERS"), "the picker line names 384 soldiers", summary)
	check(main._loadout_map() == CFMaps.DISTRICT_ID, "the field army moves off the Test map to Old District", main._loadout_map())
	check(main._loadout_budget() == 240, "the field army budget is eight times Old District's 30 points", str(main._loadout_budget()))
	check(CFSquadBudget.start_ready(main._loadout_budget(), main.loadout_slots, main.loadout_choices), "the budget pays for the default field army")

## The battle a custom game starts is the size the picker showed.
func test_world_is_the_size_chosen() -> void:
	_main_ui(main, "custom_start", null)
	await process_frame
	check(String(main.screen) == "battle", "the field army custom game starts a battle", String(main.screen))
	var w: SimWorld = main.world
	check(w != null, "the field army battle builds a world")
	if w == null:
		return
	check(int(w.battle_size) == CF.SIZE_ARMY, "the world runs at the field army size", str(w.battle_size))
	check(w.map_id == CFMaps.DISTRICT_ID, "the world moved off the Test map to Old District", w.map_id)
	check(w.soldiers.size() == 768, "the field holds 768 men", str(w.soldiers.size()))
	check(_men(w, CF.Team.US) == 384, "the US side puts 384 men on the map", str(_men(w, CF.Team.US)))
	check(_men(w, CF.Team.INS) == 384, "the INS side puts 384 men on the map", str(_men(w, CF.Team.INS)))
	check(w.units.size() == CF.ARMY_UNIT_COUNT, "the world holds 68 units, no id gaps", str(w.units.size()))
	var squads: bool = true
	for i in range(CF.SQUADS_ARMY):
		var uu: Dictionary = w.units[int(CF.army_squad_ids(CF.Team.US)[i])]
		var ui: Dictionary = w.units[int(CF.army_squad_ids(CF.Team.INS)[i])]
		if (uu["member_ids"] as Array).size() != 12 or (ui["member_ids"] as Array).size() != 12:
			squads = false
	check(squads, "all 64 squads on the field hold 12 men")

## The map budget of every other size reads exactly what it read before.
func test_budget_unchanged() -> void:
	check(CFSquadBudget.budget_for_map_size(CFMaps.TEST_ID, CF.SIZE_SKIRMISH) == 24, "skirmish on the Test map still spends 24", str(CFSquadBudget.budget_for_map_size(CFMaps.TEST_ID, CF.SIZE_SKIRMISH)))
	check(CFSquadBudget.budget_for_map_size(CFMaps.DISTRICT_ID, CF.SIZE_GRAND) == 30, "a big battle on Old District still spends 30", str(CFSquadBudget.budget_for_map_size(CFMaps.DISTRICT_ID, CF.SIZE_GRAND)))
	check(CFSquadBudget.budget_for_map_size(CFMaps.VALLEY_ID, CF.SIZE_DUEL) == 34, "a duel on Twin Valley still spends 34", str(CFSquadBudget.budget_for_map_size(CFMaps.VALLEY_ID, CF.SIZE_DUEL)))
	check(CFSquadBudget.budget_for_map_size(CFMaps.GRAND_ID, CF.SIZE_ARMY) == 384, "the field army on Grand Citadel spends 8 times 48", str(CFSquadBudget.budget_for_map_size(CFMaps.GRAND_ID, CF.SIZE_ARMY)))
	check(CFSquadBudget.budget_scale(CF.SIZE_ARMY) == 8, "the field army scale is eight", str(CFSquadBudget.budget_scale(CF.SIZE_ARMY)))
	check(CFSquadBudget.budget_scale(CF.SIZE_GRAND) == 1, "a big battle keeps the map budget", str(CFSquadBudget.budget_scale(CF.SIZE_GRAND)))
	var ins_slots: Array = CFLoadouts.slots(CF.Team.INS, "firefight", CF.SIZE_ARMY)
	var ins_choices: Array = CFLoadouts.default_choices(CF.Team.INS, "firefight", CF.SIZE_ARMY)
	check(ins_slots.size() == 32, "the INS field army has 32 squad slots and no armour slot", str(ins_slots.size()))
	check(CFSquadBudget.start_ready(CFSquadBudget.budget_for_map_size(CFMaps.DISTRICT_ID, CF.SIZE_ARMY), ins_slots, ins_choices), "the budget pays for the INS field army too")

func _initialize() -> void:
	print("=== Counterfire field army tier tests ===")
	test_size_choices()
	main = load("res://main.gd").new()
	get_root().add_child(main)
	await process_frame
	main.shot_mode = false
	await test_picker_offers_four()
	test_tap_sets_size()
	test_force_picker()
	await test_world_is_the_size_chosen()
	test_budget_unchanged()
	print("CHECKS: %d   FAILURES: %d" % [passed, failed])
	if failed > 0:
		print("FAILED: ", failures)
	main.free()
	quit(0 if failed == 0 else 1)
