extends SceneTree
## Does a squad ordered forward actually go there? Orders the first player squad
## 30 m toward the enemy at contact plus 30 ticks, then reports how close the
## squad centre came to the point, the tick it got inside 8 m, and where it
## settled. Measurement only, no change to the battle.
## Run: godot --headless --path . -s res://tools/cf_order_settle_probe.gd
const SEED: int = 7711
func _one(size: int, label: String, map_id: String = CFMaps.DISTRICT_ID) -> void:
	var loadout: Array = CFLoadouts.default_choices(CF.Team.US, "firefight", size)
	var w: SimWorld = SimWorld.new(SEED, true, "us_army", "insurgents", false, false, 1, map_id, "firefight", CF.Team.US, "", size, loadout)
	var guard: int = 0
	while w.first_contact_time < 0.0 and guard < 1200:
		w.step()
		guard += 1
	for i in range(30):
		w.step()
	var ids: Array = CFWorldScenario.player_squad_ids(w)
	var uid: int = int(ids[0])
	var start: Vector2 = w.unit_center_pos(uid)
	var foes: Array[int] = CFWorldScenario.team_squad_ids(w, 1 - w.player_side)
	var foe: Vector2 = w.unit_center_pos(int(foes[0]))
	var dest: Vector2 = start + (foe - start).normalized() * 30.0
	w.issue_move_order(uid, dest, 0.0, 1.0, true)
	var best: float = 9999.0
	var arrive: int = -1
	for t in range(300):
		w.step()
		var c: Vector2 = w.unit_center_pos(uid)
		best = minf(best, c.distance_to(dest))
		if arrive < 0 and c.distance_to(dest) <= 8.0:
			arrive = t + 1
	print("--- %s size %d: %d men, closest centroid %.1f m short, arrived(8 m) %s, final %.1f m short ---" % [label, size, w.units[uid]["member_ids"].size(), best, str(arrive), w.unit_center_pos(uid).distance_to(dest)])
func _initialize() -> void:
	_one(CF.SIZE_DUEL, "duel")
	_one(CF.SIZE_SKIRMISH, "skirmish district")
	_one(CF.SIZE_SKIRMISH, "skirmish test", CFMaps.TEST_ID)
	_one(CF.SIZE_GRAND, "grand")
	_one(CF.SIZE_ARMY, "army")
	quit()
