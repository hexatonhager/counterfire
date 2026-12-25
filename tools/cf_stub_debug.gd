extends SceneTree
## Why some order routes come out as one point that is not the man's spot. The
## count is the same on the base and on the merged head, so this is only to name
## the case for the room. Prints the first few per seed.

func _run(seed_value: int, ticks: int) -> void:
	var loadout: Array = CFLoadouts.default_choices(CF.Team.US, "firefight", CF.SIZE_ARMY)
	var w: SimWorld = SimWorld.new(seed_value, true, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "firefight", CF.Team.US, "", CF.SIZE_ARMY, loadout)
	var shown: int = 0
	var total: int = 0
	for t in range(ticks):
		w.nav_inf.order_men_stub = 0
		var pre: Dictionary = {}
		for u in w.units:
			pre[int(u["id"])] = [Vector2(u["order_pos"]), float(u["order_facing"]), bool(u["has_order"])]
		w.step()
		if w.nav_inf.order_men_stub == 0:
			continue
		total += w.nav_inf.order_men_stub
		if shown >= 4:
			continue
		for u in w.units:
			var key: int = int(u["id"])
			var now: Vector2 = u["order_pos"]
			var was: Vector2 = pre[key][0]
			if now.distance_to(was) <= 0.01 and bool(pre[key][2]) == bool(u["has_order"]):
				continue
			for mid in u["member_ids"]:
				var s: CFSoldier = w.soldiers[mid]
				if not s.is_effective() or not s.has_move_target or s.path.size() != 1:
					continue
				if s.path[0].distance_to(s.move_target) <= 1.0:
					continue
				if shown >= 4:
					break
				shown += 1
				print("seed %d tick %d: %s unit %s spot %d, path one point %.1f,%.1f, move target %.1f,%.1f, gap %.1f m, order target %.1f,%.1f" % [seed_value, t, s.name, String(u.get("name", "?")), s.assigned_spot, s.path[0].x, s.path[0].y, s.move_target.x, s.move_target.y, s.path[0].distance_to(s.move_target), now.x, now.y])
	print("seed %d: %d one point stub routes over %d ticks" % [seed_value, total, ticks])


func _initialize() -> void:
	for seed_value in [992, 7711, 4242]:
		_run(int(seed_value), 400)
	quit(0)
