extends SceneTree
## Scenario guard suite: the mission build must come out with objectives, and in
## defense mode with defenders in cover. Also pins a fingerprint of four
## missions in three modes, so a cut that changes the map or the units is caught
## even when every other suite stays green.
## Run: godot --headless --path . -s tests/run_cf_c3_scenario_guard_tests.gd

var passed: int = 0
var failed: int = 0
var failures: Array = []

const MISSIONS: Array = ["first_contact", "hold_the_line", "valley_push", "valley_ambush"]
const MODES: Array = ["defense", "attack", "firefight"]
const SEED: int = 20261216

## The fingerprint as it read on the head before the sim_world split, step 9
## b96333e: mission, mode, buildings, soldiers, objectives, defender deploy
## count, then a hash of every building rect and every soldier position, team,
## unit and weapon.
## Re-pinned on cf-next 95fa991 for freebuff/cf-leg-nosearch 11f983c: the
## last-leg change moved the 8 attack and firefight hashes from h921130 to
## h814413, because ordered men now stop on the cell at their spot. Defense
## hashes did not move.
## Re-pinned again on cf-next f62f486 for buffy 3889: 78f829c free_stand_point
## moved two INS men on unit 2 (man 7 to 843,449 and man 10 to 841,349), so the
## 8 attack and firefight hashes went from h814413 to h908850. Counts and the
## tick 0 read are the same. Defense hashes did not move.
const EXPECTED: Array = [
	"first_contact defense n4 s12 o2 d6 h83094",
	"first_contact attack n4 s12 o2 d0 h908850",
	"first_contact firefight n4 s12 o2 d0 h908850",
	"hold_the_line defense n4 s12 o2 d6 h83094",
	"hold_the_line attack n4 s12 o2 d0 h908850",
	"hold_the_line firefight n4 s12 o2 d0 h908850",
	"valley_push defense n4 s12 o2 d6 h83094",
	"valley_push attack n4 s12 o2 d0 h908850",
	"valley_push firefight n4 s12 o2 d0 h908850",
	"valley_ambush defense n4 s12 o2 d6 h83094",
	"valley_ambush attack n4 s12 o2 d0 h908850",
	"valley_ambush firefight n4 s12 o2 d0 h908850",
]

func check(cond: bool, name: String, detail: String = "") -> void:
	if cond:
		passed += 1
		print("PASS  ", name)
	else:
		failed += 1
		failures.append(name)
		print("FAIL  ", name, ("  [" + detail + "]") if detail != "" else "")

func _initialize() -> void:
	print("=== Counterfire C3 scenario guard tests ===")
	test_every_mode_has_objectives()
	test_defense_deploys_defenders()
	test_fingerprint()
	print("CHECKS: %d   FAILURES: %d" % [passed, failed])
	if failed > 0:
		print("FAILED: ", failures)
	quit()

func _world(mission_id: String, mode: String) -> SimWorld:
	return SimWorld.new(SEED, false, "us_army", "insurgents", false, false, 1, mission_id, mode, CF.Team.US, mission_id, CF.SIZE_SKIRMISH, [])

## Every mission in every mode must come out with objectives, or defense mode
## has nothing to hold and attack mode nothing to take.
func test_every_mode_has_objectives() -> void:
	for mission_id in MISSIONS:
		for mode in MODES:
			var w: SimWorld = _world(mission_id, mode)
			check(w.objectives.size() > 0, "%s in %s reads its objectives" % [mission_id, mode],
				"objectives %d" % w.objectives.size())
			check(w.defender_heat.size() == w.objectives.size(),
				"%s in %s keeps a heat count per objective" % [mission_id, mode],
				"heat %d objectives %d" % [w.defender_heat.size(), w.objectives.size()])

## Defense mode must put the AI side's men in cover spots, not leave them at the
## spawn, and every man placed must hold a spot.
func test_defense_deploys_defenders() -> void:
	for mission_id in MISSIONS:
		var w: SimWorld = _world(mission_id, "defense")
		var team: int = w.ai_team()
		var defenders: int = 0
		for s in w.soldiers:
			if s.team != team:
				continue
			defenders += 1
			check(s.assigned_spot >= 0, "%s puts defender %d on a spot" % [mission_id, s.id],
				"spot %d" % s.assigned_spot)
			check(s.in_cover, "%s has defender %d in cover" % [mission_id, s.id])
			check(s.pos == s.defender_post, "%s has defender %d at his post" % [mission_id, s.id],
				str(s.pos))
		check(defenders > 0, "%s has defenders to deploy" % mission_id, str(defenders))
		check(w.defender_deploy_count == defenders,
			"%s counts every defender as deployed" % mission_id,
			"count %d defenders %d" % [w.defender_deploy_count, defenders])

func _fingerprint(w: SimWorld, mission_id: String, mode: String) -> String:
	var acc: int = 17
	for b in w.buildings:
		var r: Rect2 = b.rect
		acc = (acc * 31 + int(r.position.x) * 7 + int(r.position.y) * 13 + int(r.size.x) * 17 + int(r.size.y) * 19) % 1000003
	for s in w.soldiers:
		acc = (acc * 31 + int(s.pos.x) * 7 + int(s.pos.y) * 13 + s.team * 3 + s.unit_id * 5 + s.weapon_id.length()) % 1000003
	return "%s %s n%d s%d o%d d%d h%d" % [mission_id, mode, w.buildings.size(),
		w.soldiers.size(), w.objectives.size(), w.defender_deploy_count, acc]

## The map and the units on the ground, mission by mission, mode by mode, must
## read the same as before the sim_world cut. A cut that changes one position,
## one building or one man shows up here as a different line.
func test_fingerprint() -> void:
	for i in range(MISSIONS.size()):
		for j in range(MODES.size()):
			var w: SimWorld = _world(String(MISSIONS[i]), String(MODES[j]))
			var got: String = _fingerprint(w, String(MISSIONS[i]), String(MODES[j]))
			var want: String = String(EXPECTED[ELEMENT_INDEX(i, j)])
			check(got == want, "the fingerprint of %s in %s matches the pre-cut head" % [MISSIONS[i], MODES[j]],
				got + " != " + want)

func ELEMENT_INDEX(i: int, j: int) -> int:
	return i * MODES.size() + j
