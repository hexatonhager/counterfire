extends SceneTree
func _initialize() -> void:
	var loadout: Array = CFLoadouts.default_choices(CF.Team.US, "firefight", CF.SIZE_SKIRMISH)
	var w: SimWorld = SimWorld.new(992, true, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "firefight", CF.Team.US, "", CF.SIZE_SKIRMISH, loadout)
	for i in range(900):
		SimWorld.ai_sub = {}
		SimWorld.step_prof = {}
		SimWorld.step_prof_on = true
		w.step()
		if w.tick == 768:
			var keys: Array = SimWorld.ai_sub.keys()
			keys.sort()
			var out: Array = []
			for k in keys:
				var r: Array = SimWorld.ai_sub[k]
				if int(r[0]) > 2000:
					out.append("%s %.2f ms (max %.2f)" % [k, float(r[0]) / 1000.0, float(r[1]) / 1000.0])
			print("tick 768 ai subs: " + ", ".join(out))
	quit(0)
