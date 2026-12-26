extends SceneTree
## Faction rules suite (v0.25.3): suicide bombers may only be put in an
## insurgent-side force and special forces may only be put in a US-side force.
## Checks the picker option list, step cycle, defaults, old saved loadouts,
## save, the budget AI, and real worlds on every side, mode and battle size.
## Run: godot --headless --path . -s res://tests/run_cf_faction_rules_tests.gd

var passed: int = 0
var failed: int = 0
var failures: Array = []

const SF: String = "special_forces"
const BOMB: String = "suicide_bomber"

func check(cond: bool, name: String, detail: String = "") -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		failures.append(name)
		print("FAIL  ", name, ("  [" + detail + "]") if detail != "" else "")

func _side_name(side: int) -> String:
	return "US" if side == CF.Team.US else "INS"

func _has_wrong_special(choices: Array, side: int) -> bool:
	var forbidden: String = BOMB if side == CF.Team.US else SF
	return choices.has(forbidden)

func _option(slots: Array, option_id: String) -> Dictionary:
	for sl0 in slots:
		var sl: Dictionary = sl0
		for op0 in (sl.get("options", []) as Array):
			var op: Dictionary = op0
			if String(op.get("id", "")) == option_id:
				return op
	return {}

## The picker: both kinds stay listed, the forbidden one is marked and skipped.
func test_picker_sides() -> void:
	for side in [CF.Team.US, CF.Team.INS]:
		for mode in ["firefight", "attack", "defense"]:
			for size in [CF.SIZE_SKIRMISH, CF.SIZE_GRAND, CF.SIZE_ARMY]:
				var slots: Array = CFLoadouts.slots(side, mode, size)
				var sf_op: Dictionary = _option(slots, SF)
				var bm_op: Dictionary = _option(slots, BOMB)
				var tag: String = "%s %s size %d" % [_side_name(side), mode, size]
				check(not sf_op.is_empty() and not bm_op.is_empty(), tag + ": both special kinds are still listed so the slot shows what the side cannot have")
				check(bool(sf_op.get("allowed", false)) == (side == CF.Team.US), tag + ": special forces allowed only on US")
				check(bool(bm_op.get("allowed", false)) == (side == CF.Team.INS), tag + ": suicide bomber allowed only on INS")
				if side == CF.Team.US:
					check(String(bm_op.get("unavailable", "")) != "", tag + ": US slot says it cannot field the suicide bomber", String(bm_op.get("unavailable", "")))
				else:
					check(String(sf_op.get("unavailable", "")) != "", tag + ": INS slot says it cannot field special forces", String(sf_op.get("unavailable", "")))
				# Defaults never hold the forbidden kind.
				var defaults: Array = CFLoadouts.default_choices(side, mode, size)
				check(not _has_wrong_special(defaults, side), tag + ": default loadout obeys the faction rule", str(defaults))
				# Cycling every special slot with a full budget never lands on the forbidden kind.
				var reached_wrong: bool = false
				for si in range(slots.size()):
					var ops: Array = (slots[si] as Dictionary).get("options", [])
					var has_special: bool = false
					for op1 in ops:
						if String((op1 as Dictionary).get("id", "")) in [SF, BOMB]:
							has_special = true
					if not has_special:
						continue
					for dir in [1, -1]:
						var cur: Array = defaults.duplicate()
						var start_id: String = String(cur[si])
						var seen: int = 0
						while seen < ops.size() + 2:
							var nxt: String = CFSquadBudget.step_choice(9999, slots, cur, si, dir)
							cur[si] = nxt
							seen += 1
							if _has_wrong_special(cur, side):
								reached_wrong = true
							if nxt == start_id:
								break
				check(not reached_wrong, tag + ": the picker cycle never lands on a kind this side cannot have")

## Old saved loadouts, save, and validate all strip the forbidden kind.
func test_saves_and_validate() -> void:
	for side in [CF.Team.US, CF.Team.INS]:
		for mode in ["firefight", "attack", "defense"]:
			for size in [CF.SIZE_SKIRMISH, CF.SIZE_GRAND, CF.SIZE_ARMY]:
				var slots: Array = CFLoadouts.slots(side, mode, size)
				var defaults: Array = CFLoadouts.default_choices(side, mode, size)
				var forbidden: String = BOMB if side == CF.Team.US else SF
				var tag: String = "%s %s size %d" % [_side_name(side), mode, size]
				var raw: Array = defaults.duplicate()
				raw[0] = forbidden
				var cleaned: Array = CFLoadouts.validate_choices(slots, raw, defaults)
				check(not _has_wrong_special(cleaned, side), tag + ": validate drops the forbidden special kind", str(cleaned))
				check(cleaned == defaults, tag + ": the forbidden slot falls back to the default squad", str(cleaned))
				var settings: CFGameSettings = CFGameSettings.new()
				settings.saved_loadouts[CFLoadouts.loadout_key(side, mode, size)] = raw
				var loaded: Array = CFLoadouts.saved_choices(settings, side, mode, size)
				check(not _has_wrong_special(loaded, side) and loaded == defaults, tag + ": an old saved loadout with a forbidden kind loads as defaults", str(loaded))
				var saved_ok: bool = CFLoadouts.save(settings, side, mode, size, raw)
				var stored: Array = settings.saved_loadouts.get(CFLoadouts.loadout_key(side, mode, size), [])
				check(saved_ok, tag + ": save returns true")
				check(not _has_wrong_special(stored, side) and stored == defaults, tag + ": save cannot store a forbidden kind", str(stored))

## AI choices obey the rule at every budget and keep the allowed kind when the
## default itself is legal.
func test_ai_choices() -> void:
	for side in [CF.Team.US, CF.Team.INS]:
		for mode in ["firefight", "attack", "defense"]:
			for size in [CF.SIZE_SKIRMISH, CF.SIZE_GRAND, CF.SIZE_ARMY]:
				var slots: Array = CFLoadouts.slots(side, mode, size)
				var defaults: Array = CFLoadouts.default_choices(side, mode, size)
				var tag: String = "%s %s size %d" % [_side_name(side), mode, size]
				for budget in [0, 3, 10, 24, 60, 9999]:
					var ai: Array = CFSquadBudget.ai_choices(slots, budget, defaults)
					check(ai.size() == slots.size(), tag + ": AI fills every slot at budget %d" % budget)
					check(not _has_wrong_special(ai, side), tag + ": AI never picks a forbidden kind at budget %d" % budget, str(ai))
				var rich: Array = CFSquadBudget.ai_choices(slots, 9999, defaults)
				check(rich == defaults, tag + ": AI keeps the allowed default force at a full budget", str(rich))

## Real worlds: forbidden kinds never reach a roster on any side or mode, and the
## allowed kind does deploy on its own side.
func test_worlds() -> void:
	for side in [CF.Team.US, CF.Team.INS]:
		var allowed_id: String = SF if side == CF.Team.US else BOMB
		var forbidden: String = BOMB if side == CF.Team.US else SF
		var other_side: int = CF.Team.INS if side == CF.Team.US else CF.Team.US
		for mode in ["firefight", "attack", "defense"]:
			for size in [CF.SIZE_SKIRMISH, CF.SIZE_GRAND, CF.SIZE_ARMY]:
				var map_id: String = CFMaps.TEST_ID if size <= CF.SIZE_SKIRMISH else CFMaps.DISTRICT_ID
				var tag: String = "%s %s size %d" % [_side_name(side), mode, size]
				var defaults: Array = CFLoadouts.default_choices(side, mode, size)
				var allowed_raw: Array = defaults.duplicate()
				allowed_raw[0] = allowed_id
				var w: SimWorld = SimWorld.new(20261226, false, "us_army", "insurgents", false, false, 1, map_id, mode, side, "", size, allowed_raw)
				w.ai_enabled = false
				var wrong_on_field: bool = false
				var allowed_count: int = 0
				for s in w.soldiers:
					if s.team == side:
						if s.is_bomber and side == CF.Team.US:
							wrong_on_field = true
						if s.is_special_forces and side == CF.Team.INS:
							wrong_on_field = true
						if s.is_bomber and allowed_id == BOMB:
							allowed_count += 1
						if s.is_special_forces and allowed_id == SF:
							allowed_count += 1
					else:
						if s.is_bomber and other_side == CF.Team.US:
							wrong_on_field = true
						if s.is_special_forces and other_side == CF.Team.INS:
							wrong_on_field = true
				check(not wrong_on_field, tag + ": no forbidden special unit deploys on either side", "allowed=%d" % allowed_count)
				check(allowed_count > 0, tag + ": the allowed special kind deploys for its side", "%s count %d" % [allowed_id, allowed_count])
				check(not _has_wrong_special(w.ai_loadout, w.ai_side()), tag + ": the AI setup obeys the rule", str(w.ai_loadout))
				# Asking for the forbidden kind falls back to a plain squad.
				var raw_bad: Array = defaults.duplicate()
				raw_bad[0] = forbidden
				var w2: SimWorld = SimWorld.new(20261226, false, "us_army", "insurgents", false, false, 1, map_id, mode, side, "", size, raw_bad)
				w2.ai_enabled = false
				var bad_on_field: bool = false
				for s in w2.soldiers:
					if s.team == side:
						if s.is_bomber and side == CF.Team.US:
							bad_on_field = true
						if s.is_special_forces and side == CF.Team.INS:
							bad_on_field = true
				check(not bad_on_field, tag + ": a direct loadout asking for the forbidden kind deploys a plain squad instead", forbidden)

func _init() -> void:
	test_picker_sides()
	test_saves_and_validate()
	test_ai_choices()
	test_worlds()
	print("CHECKS: %d FAILURES: %d" % [passed, failed])
	if failed > 0:
		print("FAILED: ", failures)
	quit(0 if failed == 0 else 1)
