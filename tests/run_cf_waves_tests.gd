extends SceneTree
## Reinforcement wave suite (buffy, 3120). A wave is men held back off the map at
## the start and sent in later as new men. The reserve comes from the armour
## shelf and is off on every shipped shelf, so nothing changes unless a shelf
## asks for one. The Test map never holds a reserve, and a shelf only applies at
## grand and field army.
## Run: godot --headless --path . -s res://tests/run_cf_waves_tests.gd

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

## A player loadout for this battle, with the armour slot set to one shelf.
func _loadout(side: int, mode: String, size: int, shelf: String) -> Array:
	var out: Array = CFLoadouts.default_choices(side, mode, size)
	while out.size() < 5:
		out.append("rifle")
	out[4] = shelf
	return out

## A grand battle on Old District with the player attacking as US.
func _grand(p_seed: int, shelf: String) -> SimWorld:
	var lo: Array = _loadout(CF.Team.US, "attack", CF.SIZE_GRAND, shelf)
	return SimWorld.new(p_seed, true, "us_army", "insurgents", true, false, 1, CFMaps.DISTRICT_ID, "attack", CF.Team.US, "", CF.SIZE_GRAND, lo)

func _effective(w: SimWorld, team: int) -> int:
	var n: int = 0
	for s in w.soldiers:
		if s.team == team and s.is_effective():
			n += 1
	return n

func _held_men(w: SimWorld) -> int:
	var n: int = 0
	for s in w.soldiers:
		if s.wave_held:
			n += 1
	return n

func _init() -> void:
	# 1. The shipped shelves hold 2 squads a side at grand (buffy, 3132), so a
	# grand battle carries a reserve and any other size carries none.
	CFLoadouts.clear_wave_plan_override()
	for shelf in ["armored", "tank_mrap", "tank_only"]:
		var plan: Dictionary = CFLoadouts.wave_shelf_plan(shelf)
		check(int(plan["us"]) == 2 and int(plan["ins"]) == 2, "shelf %s holds 2 squads a side" % shelf, "us %d ins %d" % [int(plan["us"]), int(plan["ins"])])
		check(not CFLoadouts.wave_timed_for(shelf), "shelf %s has no timed wave" % shelf)
	check(CFLoadouts.wave_shelf_plan("").is_empty() == false and int(CFLoadouts.wave_shelf_plan("")["us"]) == 0, "an empty shelf holds no reserve")
	check(CFLoadouts.wave_shelf_plan("no_such_shelf").get("us", 0) == 0, "an unknown shelf holds no reserve")

	# 2. A shelf that asks for a reserve holds the player's last squad back.
	CFLoadouts.set_wave_plan_override({"us": 1, "ins": 0, "timed": false, "timed_at": 0.0})
	var w: SimWorld = _grand(7711, "armored")
	check(w.wave_active(), "a shelf with a reserve makes the battle carry waves")
	check(w.wave_player_held() == 8, "one grand squad waits off the map", "held %d" % w.wave_player_held())
	check(_held_men(w) == 16, "the shelf holds the same one squad on both sides", "men %d" % _held_men(w))
	var counts: Dictionary = w.living_counts()
	check(int(counts["us_men"]) == 32 - 8, "held men are not on the field", "us_men %d" % int(counts["us_men"]))
	check(_effective(w, CF.Team.US) == 24, "24 US men are on the field, 8 wait", "effective %d" % _effective(w, CF.Team.US))
	check(_effective(w, CF.Team.INS) == 24, "the other side fields the same 24 men", "effective %d" % _effective(w, CF.Team.INS))

	# 3. Held men wait behind their own spawn, not inside the fight.
	var entry: Vector2 = CFWorldWaves.entry_point(w, CF.Team.US)
	check(entry.distance_to(CFMaps.get_map(w.map_id)["us_spawn"]) > 100.0, "the reserve stands behind the US spawn", "d %.1f" % entry.distance_to(CFMaps.get_map(w.map_id)["us_spawn"]))
	var near_entry: int = 0
	for s in w.soldiers:
		if s.wave_held and s.pos.distance_to(entry) <= 2.0:
			near_entry += 1
	check(near_entry == 8, "every held man stands at the entry point", "men %d" % near_entry)
	var near_objective: int = 0
	for s in w.soldiers:
		if not s.wave_held:
			continue
		for o in w.objectives:
			if s.pos.distance_to(o["pos"]) <= float(o["radius"]):
				near_objective += 1
				break
	check(near_objective == 0, "no held man stands on an objective", "men %d" % near_objective)

	# 4. Held men are no loss and no casualty while they wait.
	check(int(w.stats[CF.Team.US]["casualties"]) == 0, "held men are not counted as casualties", "cas %d" % int(w.stats[CF.Team.US]["casualties"]))
	check(int(w.stats[CF.Team.US]["surrendered"]) == 0, "held men are not counted as surrendered", "surr %d" % int(w.stats[CF.Team.US]["surrendered"]))

	# 5. The player sends his own wave, and it enters as new men, from the WAVE
	# button, which only shows while a reserve waits.
	var wave_btn: Dictionary = CFBattleDraw._wave_button(w)
	check(not wave_btn.is_empty(), "the WAVE button shows while a reserve waits")
	check(String(wave_btn.get("id", "")) == "order_wave", "the WAVE button carries its order id")
	check(String(wave_btn.get("sub", "")) == "8 READY", "the WAVE button counts the men ready", "sub %s" % String(wave_btn.get("sub", "")))
	var held_units: Array = []
	for uid in range(w.units.size()):
		var hu: Dictionary = w.units[uid]
		if bool(hu.get("wave_held", false)) and int(hu["team"]) == CF.Team.US:
			held_units.append(uid)
	check(held_units.size() == 1, "one US squad waits in the reserve", "units %d" % held_units.size())
	var landed: int = w.wave_player_send()
	check(landed == 8, "the player's wave lands eight men", "landed %d" % landed)
	check(w.wave_player_held() == 0, "no one waits after the wave lands")
	check(w.wave_player_send() == 0, "a second wave button press sends nobody")
	check(_effective(w, CF.Team.US) == 32, "the wave puts the whole force on the field", "effective %d" % _effective(w, CF.Team.US))
	check(int(w.wave_landed.get(CF.Team.US, 0)) == 8, "eight men are noted as landed", "landed %d" % int(w.wave_landed.get(CF.Team.US, 0)))
	var ordered: int = 0
	for uid_v in held_units:
		var unit: Dictionary = w.units[int(uid_v)]
		if bool(unit.get("has_order", false)):
			ordered += 1
	check(ordered == held_units.size(), "the landed squad takes its order", "units %d of %d" % [ordered, held_units.size()])

	# 6. The AI side holds its own reserve and sends it when its field force thins.
	CFLoadouts.set_wave_plan_override({"us": 0, "ins": 1, "timed": false, "timed_at": 0.0})
	var w2: SimWorld = _grand(992, "armored")
	check(CFWorldWaves.held(w2, CF.Team.INS) == 8, "the AI side holds one squad back", "held %d" % CFWorldWaves.held(w2, CF.Team.INS))
	check(CFWorldWaves.held(w2, CF.Team.US) == 8, "the US side holds the same one squad", "held %d" % CFWorldWaves.held(w2, CF.Team.US))
	check(int(w2.wave_initial.get(CF.Team.US, 0)) == 24 and int(w2.wave_initial.get(CF.Team.INS, 0)) == 24, "both opening counts read the men on the field", "us %d ins %d" % [int(w2.wave_initial.get(CF.Team.US, 0)), int(w2.wave_initial.get(CF.Team.INS, 0))])
	for i in range(4):
		w2.step()
	check(CFWorldWaves.held(w2, CF.Team.INS) == 8, "the AI wave does not land at the start", "held %d" % CFWorldWaves.held(w2, CF.Team.INS))
	check(CFWorldWaves.held(w2, CF.Team.US) == 8, "the player wave does not land at the start", "held %d" % CFWorldWaves.held(w2, CF.Team.US))
	# Thin the AI field force to below the trigger share.
	var dropped: int = 0
	for s in w2.soldiers:
		if s.team == CF.Team.INS and not s.wave_held and dropped < 14:
			s.downed = true
			dropped += 1
	for i in range(4):
		w2.step()
	check(CFWorldWaves.held(w2, CF.Team.INS) == 0, "the AI wave lands when its field force thins", "held %d" % CFWorldWaves.held(w2, CF.Team.INS))
	check(int(w2.wave_landed.get(CF.Team.INS, 0)) == 8, "eight AI men are noted as landed", "landed %d" % int(w2.wave_landed.get(CF.Team.INS, 0)))
	check(CFWorldWaves.held(w2, CF.Team.US) == 8, "the player reserve still waits for the WAVE button", "held %d" % CFWorldWaves.held(w2, CF.Team.US))

	# 7. A timed shelf sends both reserves in on the clock.
	CFLoadouts.set_wave_plan_override({"us": 1, "ins": 1, "timed": true, "timed_at": 4.0})
	var w3: SimWorld = _grand(4242, "armored")
	check(w3.wave_timed, "a timed shelf sets the timed wave")
	check(is_equal_approx(w3.wave_timed_at, 4.0), "the timed wave keeps its second", "at %.1f" % w3.wave_timed_at)
	check(CFWorldWaves.held(w3, CF.Team.US) == 8 and CFWorldWaves.held(w3, CF.Team.INS) == 8, "both sides hold a squad", "us %d ins %d" % [CFWorldWaves.held(w3, CF.Team.US), CFWorldWaves.held(w3, CF.Team.INS)])
	check(not CFBattleDraw._wave_button(w3).is_empty(), "the WAVE button shows on a timed shelf too")
	var before: int = 0
	while w3.time < 3.5 and before < 400:
		w3.step()
		before += 1
	check(CFWorldWaves.held(w3, CF.Team.US) == 8, "the timed wave waits before its second", "t %.1f" % w3.time)
	while w3.time < 4.6 and before < 400:
		w3.step()
		before += 1
	check(CFWorldWaves.held(w3, CF.Team.US) == 0 and CFWorldWaves.held(w3, CF.Team.INS) == 0, "the timed wave lands both squads", "us %d ins %d" % [CFWorldWaves.held(w3, CF.Team.US), CFWorldWaves.held(w3, CF.Team.INS)])

	# 8. A shelf with no timed wave never lands one on its own.
	CFLoadouts.set_wave_plan_override({"us": 1, "ins": 0, "timed": false, "timed_at": 4.0})
	var w4: SimWorld = _grand(4243, "armored")
	check(not w4.wave_timed, "a shelf with no timed wave stays untimed")
	for i in range(200):
		w4.step()
	check(CFWorldWaves.held(w4, CF.Team.US) == 8, "the player's reserve still waits with no timed wave", "t %.1f held %d" % [w4.time, CFWorldWaves.held(w4, CF.Team.US)])
	check(CFWorldWaves.held(w4, CF.Team.INS) == 8, "the AI reserve also waits while the fight has not thinned", "held %d" % CFWorldWaves.held(w4, CF.Team.INS))

	# 9. The Test map has no waves, and neither has a skirmish.
	CFLoadouts.set_wave_plan_override({"us": 1, "ins": 1, "timed": true, "timed_at": 3.0})
	var test_lo: Array = _loadout(CF.Team.US, "firefight", CF.SIZE_SKIRMISH, "armored")
	var wt: SimWorld = SimWorld.new(11, true, "us_army", "insurgents", false, false, 1, CFMaps.TEST_ID, "firefight", CF.Team.US, "", CF.SIZE_SKIRMISH, test_lo)
	check(not wt.wave_active(), "the Test map holds no reserve")
	check(_held_men(wt) == 0, "no man is held on the Test map")
	check(not CFLoadouts.wave_allowed(CF.SIZE_SKIRMISH, CFMaps.DISTRICT_ID), "a skirmish carries no reserve")
	check(not CFLoadouts.wave_allowed(CF.SIZE_GRAND, CFMaps.TEST_ID), "the Test map carries no reserve at any size")
	check(CFLoadouts.wave_allowed(CF.SIZE_GRAND, CFMaps.DISTRICT_ID), "a grand battle on Old District may carry a reserve")
	check(not CFLoadouts.wave_allowed(CF.SIZE_ARMY, CFMaps.DISTRICT_ID), "a field army carries no reserve")
	var w5: SimWorld = SimWorld.new(12, true, "us_army", "insurgents", true, false, 1, CFMaps.DISTRICT_ID, "attack", CF.Team.US, "", CF.SIZE_SKIRMISH, _loadout(CF.Team.US, "attack", CF.SIZE_SKIRMISH, "armored"))
	check(not w5.wave_active() and _held_men(w5) == 0, "a skirmish on Old District holds no reserve")

	# 10. The shipped shelf at grand holds its 2 squads a side and nothing else.
	CFLoadouts.clear_wave_plan_override()
	var w6: SimWorld = _grand(7711, "armored")
	check(w6.wave_active(), "the shipped grand shelf carries waves")
	check(_held_men(w6) == 32, "two squads a side wait off the map", "men %d" % _held_men(w6))
	check(CFWorldWaves.held(w6, CF.Team.US) == 16 and CFWorldWaves.held(w6, CF.Team.INS) == 16, "both sides hold 16 men", "us %d ins %d" % [CFWorldWaves.held(w6, CF.Team.US), CFWorldWaves.held(w6, CF.Team.INS)])
	check(not w6.wave_timed, "the shipped shelf has no timed wave")
	check(not CFBattleDraw._wave_button(w6).is_empty(), "the WAVE button shows while a reserve waits")
	check(_effective(w6, CF.Team.US) == 16 and _effective(w6, CF.Team.INS) == 16, "16 men a side start on the field", "us %d ins %d" % [_effective(w6, CF.Team.US), _effective(w6, CF.Team.INS)])
	check(int(w6.wave_initial.get(CF.Team.US, 0)) == 16 and int(w6.wave_initial.get(CF.Team.INS, 0)) == 16, "both opening counts read the 16 men on the field", "us %d ins %d" % [int(w6.wave_initial.get(CF.Team.US, 0)), int(w6.wave_initial.get(CF.Team.INS, 0))])
	var w6b: SimWorld = SimWorld.new(7711, true, "us_army", "insurgents", true, false, 1, CFMaps.DISTRICT_ID, "firefight", CF.Team.US, "", CF.SIZE_ARMY, _loadout(CF.Team.US, "firefight", CF.SIZE_ARMY, "armored"))
	check(not w6b.wave_active() and _held_men(w6b) == 0, "a field army holds no reserve")

	# 11. A held reserve is still a live side: the battle does not end while its
	# reserve will still land. Once it lands and is gone, the side is out.
	CFLoadouts.set_wave_plan_override({"us": 1, "ins": 0, "timed": false, "timed_at": 0.0})
	var w7: SimWorld = _grand(7712, "armored")
	for s in w7.soldiers:
		if s.team == CF.Team.US and not s.wave_held:
			s.alive = false
	for i in range(3):
		w7.step()
	check(w7.result == "", "the battle waits while a reserve will still land", "result %s" % w7.result)
	check(CFWorldWaves.held(w7, CF.Team.US) == 8, "the reserve is still off the map, so the side is not out", "held %d" % CFWorldWaves.held(w7, CF.Team.US))
	check(not w7._team_surrendered_out(CF.Team.US), "a held reserve means the US side has not surrendered out")
	var landed7: int = w7.wave_player_send()
	check(landed7 == 8, "the held reserve lands", "landed %d" % landed7)
	for s in w7.soldiers:
		if s.team == CF.Team.US:
			s.alive = false
	for i in range(3):
		w7.step()
	check(w7.result == "ins", "the battle ends once the landed side is gone", "result %s" % w7.result)
	check(w7.result_reason.contains("wiped out") and not w7.result_reason.contains("surrendered"), "a side with no surrender to its name is wiped out, not surrendered", w7.result_reason)

	# 12. The end rule names only what happened.
	CFLoadouts.set_wave_plan_override({"us": 0, "ins": 0, "timed": false, "timed_at": 0.0})
	var w8: SimWorld = _grand(7713, "armored")
	var us8: Array = []
	for s in w8.soldiers:
		if s.team == CF.Team.US:
			us8.append(s)
	for s in us8:
		s.downed = true
	check(not w8._team_surrendered_out(CF.Team.US), "one downed man with no surrender is not a surrender")
	w8._check_end_grand()
	check(w8.result == "ins" and w8.result_reason == "US force wiped out", "all downed with no surrender reads wiped out", "%s / %s" % [w8.result, w8.result_reason])
	var w9: SimWorld = _grand(7714, "armored")
	for s in w9.soldiers:
		if s.team == CF.Team.US:
			s.alive = false
	check(not w9._team_surrendered_out(CF.Team.US), "all dead with no surrender is not a surrender")
	w9._check_end_grand()
	check(w9.result == "ins" and w9.result_reason == "US force wiped out", "all dead with no surrender reads wiped out", "%s / %s" % [w9.result, w9.result_reason])
	var w10: SimWorld = _grand(7715, "armored")
	var first10: bool = true
	for s in w10.soldiers:
		if s.team == CF.Team.US:
			if first10:
				s.surrendered = true
				first10 = false
			else:
				s.alive = false
	check(w10._team_surrendered_out(CF.Team.US), "all men dead or surrendered is a surrendered side")
	w10._check_end_grand()
	check(w10.result == "ins" and w10.result_reason.contains("US force surrendered"), "a side that is really out is named as the side", "%s / %s" % [w10.result, w10.result_reason])
	CFLoadouts.set_wave_plan_override({"us": 1, "ins": 1, "timed": false, "timed_at": 0.0})
	var w11: SimWorld = _grand(7716, "armored")
	check(w11._team_surrendered_out(CF.Team.US) == false, "an intact side has not surrendered")
	CFWorldWounds._surrender_unit(w11, CF.UNIT_ALPHA)
	check(w11.result == "" and not w11._team_surrendered_out(CF.Team.US), "one broken squad does not end the side while other squads still fight")
	for s in w11.soldiers:
		if s.team == CF.Team.US and not s.wave_held:
			s.surrendered = true
			s.downed = false
	check(not w11._team_surrendered_out(CF.Team.US), "a reserve that will still land keeps the side alive")
	w11._check_end_grand()
	check(w11.result == "", "no battle end while the reserve will still land", "result %s" % w11.result)
	CFWorldWaves.send(w11, CF.Team.US)
	for s in w11.soldiers:
		if s.team == CF.Team.US:
			s.surrendered = true
	check(w11._team_surrendered_out(CF.Team.US), "once the reserve has landed and quit, the side is out")
	w11._check_end_grand()
	check(w11.result == "ins" and w11.result_reason.contains("US force surrendered"), "the side is named only after the reserve lands and quits", "%s / %s" % [w11.result, w11.result_reason])
	# 13. Parity door: a side whose reserve has landed makes the other side land
	# its own reserve on the next wave tick, even while its field is still
	# above the 62 percent door. A side whose counter never lands still waits
	# on the 62 percent door.
	CFLoadouts.set_wave_plan_override({"us": 1, "ins": 1, "timed": false, "timed_at": 0.0})
	var w12: SimWorld = _grand(7721, "mrap")
	w12.us_ai_enabled = true
	check(CFWorldWaves.held(w12, CF.Team.US) == 8 and CFWorldWaves.held(w12, CF.Team.INS) == 8, "parity setup holds a squad on both sides", "us %d ins %d" % [CFWorldWaves.held(w12, CF.Team.US), CFWorldWaves.held(w12, CF.Team.INS)])
	for i in range(4):
		w12.step()
	check(CFWorldWaves.held(w12, CF.Team.US) == 8 and CFWorldWaves.held(w12, CF.Team.INS) == 8, "both sides wait while neither reserve has landed")
	var landed_us: int = w12.wave_player_send()
	check(landed_us == 8, "the US reserve lands", "landed %d" % landed_us)
	var grace_start12: int = w12.tick
	w12.step()
	check(CFWorldWaves.held(w12, CF.Team.INS) == 8, "the INS reserve does not land on the next wave tick after the US reserve", "held %d" % CFWorldWaves.held(w12, CF.Team.INS))
	var guard12: int = 0
	while CFWorldWaves.held(w12, CF.Team.INS) > 0 and guard12 < CFWorldWaves.DOOR_GRACE_TICKS + 200:
		w12.step()
		guard12 += 1
	check(w12.tick - grace_start12 == CFWorldWaves.DOOR_GRACE_TICKS, "the INS reserve lands only once the US landing is DOOR_GRACE_TICKS old", "waited %d" % (w12.tick - grace_start12))
	check(CFWorldWaves.held(w12, CF.Team.INS) == 0, "the INS reserve lands at the end of the grace", "held %d" % CFWorldWaves.held(w12, CF.Team.INS))
	check(int(w12.wave_landed.get(CF.Team.INS, 0)) == 8, "eight INS men are noted as landed through the parity door", "landed %d" % int(w12.wave_landed.get(CF.Team.INS, 0)))

	# The parity door also follows a reserve that landed on the 62 percent door,
	# on the next tick and not the same one.
	var w13: SimWorld = _grand(7722, "mrap")
	w13.us_ai_enabled = true
	var dropped13: int = 0
	for s in w13.soldiers:
		if s.team == CF.Team.INS and not s.wave_held and dropped13 < 14:
			s.downed = true
			dropped13 += 1
	w13.step()
	check(CFWorldWaves.held(w13, CF.Team.INS) == 0, "the INS reserve lands on the 62 percent door", "held %d" % CFWorldWaves.held(w13, CF.Team.INS))
	check(CFWorldWaves.held(w13, CF.Team.US) == 8, "the US reserve waits one tick after the INS reserve lands", "held %d" % CFWorldWaves.held(w13, CF.Team.US))
	w13.step()
	check(CFWorldWaves.held(w13, CF.Team.US) == 8, "the US reserve does not land on the next wave tick through the parity door", "held %d" % CFWorldWaves.held(w13, CF.Team.US))
	# The grace is on purpose (buffy 3746): the other side lands only once the
	# first landing is DOOR_GRACE_TICKS old, and it does land then.
	var grace_start13: int = w13.tick - 1
	var guard13: int = 0
	while CFWorldWaves.held(w13, CF.Team.US) > 0 and guard13 < CFWorldWaves.DOOR_GRACE_TICKS + 200:
		w13.step()
		guard13 += 1
	check(w13.tick - grace_start13 == CFWorldWaves.DOOR_GRACE_TICKS, "the US reserve lands only once the INS landing is DOOR_GRACE_TICKS old", "waited %d" % (w13.tick - grace_start13))
	check(CFWorldWaves.held(w13, CF.Team.US) == 0, "the US reserve lands at the end of the grace", "held %d" % CFWorldWaves.held(w13, CF.Team.US))
	check(int(w13.wave_landed.get(CF.Team.US, 0)) == 8, "eight US men are noted as landed through the parity door", "landed %d" % int(w13.wave_landed.get(CF.Team.US, 0)))

	# A side whose counter never lands still waits on the 62 percent door.
	CFLoadouts.set_wave_plan_override({"us": 1, "ins": 0, "timed": false, "timed_at": 0.0})
	var w14: SimWorld = _grand(7723, "mrap")
	for i in range(200):
		w14.step()
	check(CFWorldWaves.held(w14, CF.Team.US) == 8, "the player's reserve still waits for the WAVE button", "held %d" % CFWorldWaves.held(w14, CF.Team.US))
	check(CFWorldWaves.held(w14, CF.Team.INS) == 8, "the AI reserve waits on the 62 percent door while the US counter never lands", "held %d" % CFWorldWaves.held(w14, CF.Team.INS))
	var dropped14: int = 0
	for s in w14.soldiers:
		if s.team == CF.Team.INS and not s.wave_held and dropped14 < 14:
			s.downed = true
			dropped14 += 1
	w14.step()
	check(CFWorldWaves.held(w14, CF.Team.INS) == 0, "the AI reserve lands on the 62 percent door when the counter never lands", "held %d" % CFWorldWaves.held(w14, CF.Team.INS))
	check(CFWorldWaves.held(w14, CF.Team.US) == 8, "the player reserve still waits after the AI reserve lands", "held %d" % CFWorldWaves.held(w14, CF.Team.US))

	# 14. A timed shelf never lands a reserve before its own second, even when
	# the other side's reserve has already landed on the 62 percent door.
	CFLoadouts.set_wave_plan_override({"us": 1, "ins": 1, "timed": true, "timed_at": 30.0})
	var w15: SimWorld = _grand(7724, "mrap")
	w15.us_ai_enabled = true
	var dropped15: int = 0
	for s in w15.soldiers:
		if s.team == CF.Team.INS and not s.wave_held and dropped15 < 14:
			s.downed = true
			dropped15 += 1
	w15.step()
	check(CFWorldWaves.held(w15, CF.Team.INS) == 0, "the INS reserve lands on its own 62 percent door", "held %d" % CFWorldWaves.held(w15, CF.Team.INS))
	check(CFWorldWaves.held(w15, CF.Team.US) == 8, "the timed US reserve waits after the INS reserve lands", "held %d" % CFWorldWaves.held(w15, CF.Team.US))
	var guard15: int = 0
	while w15.time < 3.0 and guard15 < 400:
		w15.step()
		guard15 += 1
	check(CFWorldWaves.held(w15, CF.Team.US) == 8 and int(w15.wave_landed.get(CF.Team.US, 0)) == 0, "no US man lands early through the parity door", "t %.2f held %d landed %d" % [w15.time, CFWorldWaves.held(w15, CF.Team.US), int(w15.wave_landed.get(CF.Team.US, 0))])
	while w15.time < 30.6 and guard15 < 4000:
		w15.step()
		guard15 += 1
	check(CFWorldWaves.held(w15, CF.Team.US) == 0 and int(w15.wave_landed.get(CF.Team.US, 0)) == 8, "the US reserve lands on its own second", "t %.2f landed %d" % [w15.time, int(w15.wave_landed.get(CF.Team.US, 0))])

	# 15. A reserve killed while it waits never lands and opens no door for the
	# other side. It is not a landing of nought men, it is no landing at all.
	CFLoadouts.set_wave_plan_override({"us": 1, "ins": 0, "timed": false, "timed_at": 0.0})
	var w16: SimWorld = _grand(7725, "mrap")
	var killed16: int = 0
	for s in w16.soldiers:
		if s.team == CF.Team.US and s.wave_held:
			s.alive = false
			killed16 += 1
	check(killed16 == 8, "eight US men in the reserve are dead", "men %d" % killed16)
	var landed16: int = CFWorldWaves.send(w16, CF.Team.US)
	check(landed16 == 0, "a dead reserve lands nobody", "landed %d" % landed16)
	check(int(w16.wave_landed.get(CF.Team.US, 0)) == 0, "a dead reserve is counted as nothing landed", "landed %d" % int(w16.wave_landed.get(CF.Team.US, 0)))
	check(CFWorldWaves.held(w16, CF.Team.US) == 0, "a dead reserve stops waiting", "held %d" % CFWorldWaves.held(w16, CF.Team.US))
	for i in range(4):
		w16.step()
	check(CFWorldWaves.held(w16, CF.Team.INS) == 8, "a dead reserve opens no door for the other side", "held %d" % CFWorldWaves.held(w16, CF.Team.INS))

	CFLoadouts.clear_wave_plan_override()

	print("=== RESULT: %d passed, %d failed ===" % [passed, failed])
	if failed > 0:
		print("FAILED: ", failures)
	quit(0 if failed == 0 else 1)
