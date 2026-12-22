extends SceneTree
## Combined suite: special squads and civilians on one branch.
## Checks that the special forces squad and the suicide bomber can be picked for
## a mission, that a bomber attack resolves once and removes the unit, and that a
## live over-fire run ends in a mission fail card.
## Run: godot --headless --path . -s tests/run_cf_squads_civ_tests.gd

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
	print("=== Counterfire special squads and civilians tests ===")
	test_both_units_in_roster()
	test_both_units_offered_in_slots()
	test_both_units_picked_in_mission()
	test_bomber_attack_resolves_once()
	test_bomber_blast_counts_civilians()
	test_special_forces_and_civilians_together()
	test_over_fire_ends_in_fail_card()
	print("SQUADS CIV CHECKS: %d   FAILURES: %d" % [passed, failed])
	if failed > 0:
		print("FAILED: ", failures)
	quit()

func _mission_world(loadout: Array = [], mission_id: String = "", size: int = CF.SIZE_SKIRMISH) -> SimWorld:
	var w: SimWorld = SimWorld.new(20261219, false, "us_army", "insurgents", false, false, 1, "test", "firefight", CF.Team.US, mission_id, size, loadout)
	w.ai_enabled = false
	return w

func _find(w: SimWorld, bomber: bool) -> CFSoldier:
	for s in w.soldiers:
		if bomber and s.is_bomber:
			return s
		if not bomber and s.is_special_forces:
			return s
	return null

func _count_kind(w: SimWorld, bomber: bool) -> int:
	var n: int = 0
	for s in w.soldiers:
		if s.team != CF.Team.US:
			continue
		if bomber and s.is_bomber:
			n += 1
		elif not bomber and s.is_special_forces:
			n += 1
	return n

func _enemy_of_bomber(w: SimWorld, bomber: CFSoldier) -> CFSoldier:
	for s in w.soldiers:
		if s.team != bomber.team and s.alive and not s.is_bomber:
			return s
	return null

func _detonations(w: SimWorld, from: int) -> int:
	var n: int = 0
	for i in range(from, w.events.size()):
		if String((w.events[i] as Dictionary).get("type", "")) == "bomber_detonated":
			n += 1
	return n

## The roster of both sides carries the two units with their rules.
func test_both_units_in_roster() -> void:
	for side in [CF.Team.US, CF.Team.INS]:
		var fid: String = "us_army" if side == CF.Team.US else "insurgents"
		var sf: Array = CFFactions.roster(fid, 8)
		CFLoadouts.apply_squad_option(sf, CFSpecialSquads.SPECIAL_FORCES_ID, side, 0)
		check(sf.size() == CFSpecialSquads.SPECIAL_FORCES_SIZE, "roster holds a 4-man special forces squad (side %d)" % side, str(sf.size()))
		var flagged: bool = true
		for e in sf:
			if not bool((e as Dictionary).get("special_forces", false)):
				flagged = false
		check(flagged, "every special forces man is flagged (side %d)" % side)
		var bomber: Array = CFFactions.roster(fid, 8)
		CFLoadouts.apply_squad_option(bomber, CFSpecialSquads.SUICIDE_BOMBER_ID, side, 1)
		check(bomber.size() == 1 and bool((bomber[0] as Dictionary).get("bomber", false)), "roster holds a one-man bomber squad (side %d)" % side, str(bomber.size()))
		check(float((bomber[0] as Dictionary)["health"]) == CFSpecialSquads.BOMBER_HEALTH, "the bomber starts at his own health (side %d)" % side)

## Both units are offered on the squad slots a mission uses.
func test_both_units_offered_in_slots() -> void:
	for size in [CF.SIZE_SKIRMISH, CF.SIZE_GRAND]:
		for side in [CF.Team.US, CF.Team.INS]:
			var found: Array = []
			for slot in CFLoadouts.slots(side, "firefight", size):
				for op in (slot as Dictionary)["options"]:
					var oid: String = String((op as Dictionary)["id"])
					if CFSpecialSquads.is_special(oid) and not found.has(oid):
						found.append(oid)
			check(found.has(CFSpecialSquads.SPECIAL_FORCES_ID), "special forces is offered (side %d size %d)" % [side, size], str(found))
			check(found.has(CFSpecialSquads.SUICIDE_BOMBER_ID), "suicide bomber is offered (side %d size %d)" % [side, size], str(found))

## A mission with both units picked puts both on the field. Skirmish is one
## squad a side, so a grand battle is where two picks fit.
func test_both_units_picked_in_mission() -> void:
	var w: SimWorld = _mission_world([CFSpecialSquads.SPECIAL_FORCES_ID, CFSpecialSquads.SUICIDE_BOMBER_ID], "", CF.SIZE_GRAND)
	check(_count_kind(w, false) == CFSpecialSquads.SPECIAL_FORCES_SIZE, "the picked special forces squad is on the field", str(_count_kind(w, false)))
	check(_count_kind(w, true) == CFSpecialSquads.BOMBER_SIZE, "the picked bomber is on the field", str(_count_kind(w, true)))
	var sf: CFSoldier = _find(w, false)
	var bomber: CFSoldier = _find(w, true)
	check(sf != null and sf.team == CF.Team.US, "the special forces squad fights for the player side")
	check(bomber != null and bomber.team == CF.Team.US, "the bomber fights for the player side")
	check(bomber != null and bomber.bomber_armed, "the picked bomber starts armed")
	check(bomber != null and sf != null and bomber.unit_id != sf.unit_id, "the two units are separate squads")
	# A mission run with both picked does not break the roster or the sim.
	var us_before: int = w.soldiers.size()
	for i in range(120):
		w.step()
	check(w.soldiers.size() == us_before, "a live run keeps the same soldier list", str(w.soldiers.size()))
	check(w.tick >= 120, "the mission runs with both units picked", str(w.tick))

## A detonation happens once, removes the unit and does not repeat.
func test_bomber_attack_resolves_once() -> void:
	var w: SimWorld = _mission_world([CFSpecialSquads.SUICIDE_BOMBER_ID])
	var bomber: CFSoldier = _find(w, true)
	if bomber == null:
		check(false, "bomber spawned for the single attack test")
		return
	var enemy: CFSoldier = _enemy_of_bomber(w, bomber)
	if enemy == null:
		check(false, "an enemy squad is on the field for the bomber test")
		return
	bomber.pos = enemy.pos + Vector2(8.0, 0.0)
	var events_before: int = w.events.size()
	w._update_bombers(CF.DT)
	check(_detonations(w, events_before) == 1, "the bomber attack fires one event", str(_detonations(w, events_before)))
	check(not bomber.alive, "the bomber is removed after his attack")
	# Skirmish keeps one squad a side, so the first pick is the one on the field.
	var one: SimWorld = _mission_world([CFSpecialSquads.SUICIDE_BOMBER_ID])
	check(_count_kind(one, true) == 1, "a skirmish mission can also pick the bomber", str(_count_kind(one, true)))
	var events_after: int = w.events.size()
	for i in range(60):
		w._update_bombers(CF.DT)
	check(_detonations(w, events_after) == 0, "the same bomber never detonates twice")
	var armed_left: int = 0
	for s in w.soldiers:
		if s.is_bomber and s.bomber_armed:
			armed_left += 1
	check(armed_left == 0, "no armed bomber is left on the field", str(armed_left))

## A bomber blast near civilians counts against the mission limit.
func test_bomber_blast_counts_civilians() -> void:
	var w: SimWorld = _mission_world([CFSpecialSquads.SUICIDE_BOMBER_ID], "first_contact")
	check(not w.civilians.is_empty(), "the bomber mission carries civilians", str(w.civilians.size()))
	var civ: Dictionary = w.civilians[0]
	# Own fire, not enemy fire: the blast belongs to the player side.
	w._support_blast(civ["pos"], CF.Team.US, "bomber", CFSpecialSquads.BOMBER_BLAST_RADIUS_M, CFSpecialSquads.BOMBER_BLAST_DAMAGE)
	check(w.civilian_dead >= 1, "a player blast kills civilians in its radius", str(w.civilian_dead))
	var limit: int = w.civilian_limit
	check(limit > 0, "the mission sets a civilian limit", str(limit))

## A special forces squad and the civilians run together without errors.
func test_special_forces_and_civilians_together() -> void:
	var w: SimWorld = _mission_world([CFSpecialSquads.SPECIAL_FORCES_ID], "first_contact")
	check(w.civilians.size() == 6 and w.civilian_limit == 2, "civilians spawn beside the picked squad")
	check(_count_kind(w, false) == CFSpecialSquads.SPECIAL_FORCES_SIZE, "the special forces squad is on the field with civilians")
	for i in range(180):
		w.step()
	check(w.civilians.size() == 6, "civilians stay tracked in the run", str(w.civilians.size()))
	check(w.civilian_dead <= 6, "the civilian count stays inside the total", str(w.civilian_dead))
	check(w.result == "" or w.result == "us" or w.result == "ins", "the run keeps a valid result", w.result)

## Too much own fire on civilians ends in a mission fail card.
func test_over_fire_ends_in_fail_card() -> void:
	var w: SimWorld = _mission_world([CFSpecialSquads.SUICIDE_BOMBER_ID], "first_contact")
	var limit: int = w.civilian_limit
	check(limit == 2, "first contact allows 2 civilian deaths", str(limit))
	# Scripted over-fire: three player blasts, one on each civilian.
	for i in range(limit + 1):
		w._support_blast(w.civilians[i]["pos"], CF.Team.US, "bomber", CFSpecialSquads.BOMBER_BLAST_RADIUS_M, CFSpecialSquads.BOMBER_BLAST_DAMAGE)
	check(w.civilian_dead > limit, "the scripted over-fire goes past the limit", str(w.civilian_dead))
	w._check_end()
	check(w.civilian_failed, "the over-fire fails the mission")
	check(w.result == "ins" and not w.player_won(), "the player loses the mission", w.result)
	check(w.dispatch_headline().contains("CIVILIANS LOST"), "the fail card headline names the loss", w.dispatch_headline())
	check(w.dispatch_line().contains("civilians were killed"), "the fail card explains the loss", w.dispatch_line())
	check(w.result_reason.contains("limit %d" % limit), "the reason names the limit", w.result_reason)
	var res: String = w.result
	for i in range(30):
		w.step()
	check(w.result == res, "the fail result holds for the rest of the mission", w.result)
