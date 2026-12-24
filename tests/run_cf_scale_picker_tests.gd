extends SceneTree
## Field army picker suite: the pre-match force screen has to reach all 32 squad
## slots plus the armour slot on a desktop and on a phone, so the scale can be
## chosen and not just spawned.
## Run: godot --headless --path . -s res://tests/run_cf_scale_picker_tests.gd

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

## Every card of the visible window stays on screen, stays out of the detail
## panel and overlaps no other card. Same rule the grand picker is held to.
func _cards_fit(vp: Vector2) -> String:
	var lay: Dictionary = CFGameUI.loadout_layout(vp, 33)
	var cards: Array = lay["cards"]
	var detail: Rect2 = lay["detail"]
	for i in range(cards.size()):
		var cr: Rect2 = cards[i]
		if cr.position.x < 0.0 or cr.position.y < 120.0 or cr.end.x > vp.x or cr.end.y > vp.y or cr.size.y < 44.0 or cr.intersects(detail):
			return "card %d %s" % [i, str(cr)]
		for j in range(i + 1, cards.size()):
			if cr.intersects(cards[j]):
				return "overlap %d %d" % [i, j]
	return ""

func _initialize() -> void:
	print("=== Counterfire field army picker tests ===")

	var us_slots: Array = CFLoadouts.slots(CF.Team.US, "firefight", CF.SIZE_ARMY)
	check(us_slots.size() == 33, "the US field army picker has 33 rows", str(us_slots.size()))

	for vp0 in [Vector2(1280.0, 720.0), Vector2(1558.0, 720.0), Vector2(844.0, 390.0), Vector2(960.0, 540.0)]:
		var vp: Vector2 = vp0
		var vis: int = CFGameUI.loadout_visible_rows(vp)
		check(vis >= 1, "the list shows at least one row at %s" % str(vp), str(vis))
		check(vis < 33, "33 rows do not fit at once, so the list scrolls at %s" % str(vp), str(vis))
		var lay: Dictionary = CFGameUI.loadout_layout(vp, 33)
		check((lay["cards"] as Array).size() == vis, "the layout places exactly the visible rows at %s" % str(vp), str((lay["cards"] as Array).size()))
		check(_cards_fit(vp) == "", "33 rows lay out on screen with no overlap at %s" % str(vp), _cards_fit(vp))

		# The window walks to the last row and back.
		var first0: int = CFLoadoutNav.window_first(0, vis, 33)
		var first_last: int = CFLoadoutNav.window_first(32, vis, 33)
		check(first0 == 0, "the first row opens the list at the top at %s" % str(vp), str(first0))
		check(first_last + vis >= 33, "the last row is on screen when it is focused at %s" % str(vp), "%d + %d" % [first_last, vis])
		check(first_last <= 32 and first_last >= 0, "the window start stays inside the list at %s" % str(vp), str(first_last))

		# The scroll track shows and its thumb travels down the list.
		var st0: Dictionary = CFGameUI.loadout_scroll_track(vp, 33, 0)
		var st1: Dictionary = CFGameUI.loadout_scroll_track(vp, 33, 32)
		check(bool(st0["show"]) and bool(st1["show"]), "the scroll track shows for 33 rows at %s" % str(vp))
		var track: Rect2 = st0["track"]
		var th0: Rect2 = st0["thumb"]
		var th1: Rect2 = st1["thumb"]
		var along_x: bool = track.size.x > track.size.y
		var thumb_long: float = th0.size.x if along_x else th0.size.y
		var track_long: float = track.size.x if along_x else track.size.y
		check(thumb_long >= 24.0 - 0.01 and thumb_long <= track_long + 0.01, "the thumb is a sensible length at %s" % str(vp), str(thumb_long))
		check(track.encloses(th0) and track.encloses(th1), "the thumb stays inside the track at %s" % str(vp), "%s %s %s" % [str(track), str(th0), str(th1)])
		var moved: bool = (th1.position.x > th0.position.x) if along_x else (th1.position.y > th0.position.y)
		check(moved, "the thumb moves along the list as the focus reaches the last row at %s" % str(vp), "%s to %s" % [str(th0.position), str(th1.position)])

	# The old sizes never scroll.
	var grand_slots: int = 5
	for vp0 in [Vector2(1280.0, 720.0), Vector2(844.0, 390.0)]:
		var vpg: Vector2 = vp0
		var stg: Dictionary = CFGameUI.loadout_scroll_track(vpg, grand_slots, 0)
		check(not bool(stg["show"]), "a grand picker still needs no scroll track at %s" % str(vpg))

	# Focus walks all 33 rows and wraps at both ends.
	var idx: int = 0
	var seen: Dictionary = {}
	for i in range(33):
		seen[idx] = true
		idx = CFLoadoutNav.step(idx, 1, 33)
	check(seen.size() == 33 and idx == 0, "focus reaches all 33 rows and wraps to the top", str(seen.size()))
	var back: int = CFLoadoutNav.step(0, -1, 33)
	check(back == 32, "focus wraps backwards onto the armour slot", str(back))
	check(CFLoadoutNav.starts_battle(32, 33), "the last row is a start row, not a blocked one")

	# Every row has a title and a pick, all the way to the end.
	var titles: bool = true
	for i in range(33):
		var sd: Dictionary = us_slots[i]
		if String(sd["title"]).is_empty() or (sd["options"] as Array).is_empty():
			titles = false
	check(titles, "every one of the 33 rows has a title and options")
	var ins_slots: Array = CFLoadouts.slots(CF.Team.INS, "firefight", CF.SIZE_ARMY)
	check(ins_slots.size() == 32, "the INS field army picker has 32 rows", str(ins_slots.size()))

	# The battle HUD holds a field army too: the left unit column scrolls instead
	# of running 32 squad cards off the bottom of the screen.
	for vp0 in [Vector2(1280, 720), Vector2(1558, 720), Vector2(844, 390)]:
		var vp: Vector2 = vp0
		var u: Dictionary = CFGameUI.unit_card_layout(vp, 32, -1)
		var ucards: Array = u["cards"]
		var umm: Rect2 = u["minimap"]
		var uvis: int = int(u["visible"])
		check(bool(u["fits"]), "32 squad cards and the minimap fit on screen at %s" % str(vp), str(umm.end.y))
		check(uvis >= 1 and uvis < 32 and ucards.size() == uvis, "the column shows a window, not all 32 cards, at %s" % str(vp), str(uvis))
		check(float(u["card_height"]) >= 34.0 and float(u["card_height"]) <= 66.0, "the cards keep a usable height at %s" % str(vp), str(u["card_height"]))
		var uok: bool = true
		for i in range(ucards.size()):
			var cr: Rect2 = ucards[i]
			if cr.position.y < 51.9 or cr.end.y > umm.position.y - 0.01 or cr.end.x > vp.x:
				uok = false
		check(uok, "every visible card sits above the minimap and inside the screen at %s" % str(vp))
		var rail: Rect2 = u["rail"]
		check(rail.size.y > 0.0 and rail.encloses(u["thumb"]), "the column shows a rail with the thumb inside it at %s" % str(vp), str(rail))
		var u_last: Dictionary = CFGameUI.unit_card_layout(vp, 32, 31)
		check(int(u_last["first"]) == 32 - uvis, "focus on squad 32 scrolls the window to the bottom at %s" % str(vp), str(u_last["first"]))
		var u_top: Dictionary = CFGameUI.unit_card_layout(vp, 32, 0)
		check(int(u_top["first"]) == 0, "focus on squad 1 keeps the window at the top at %s" % str(vp), str(u_top["first"]))
		var small: Dictionary = CFGameUI.unit_card_layout(vp, 5, 0)
		var all_five: bool = int(small["visible"]) == 5
		var no_rail: bool = (small["rail"] as Rect2).size.y == 0.0
		check(bool(small["fits"]) and all_five == no_rail, "a grand battle fits, and shows a rail only when 5 cards do not fit at %s" % str(vp), "%d vis, rail %s" % [int(small["visible"]), str(no_rail)])

	print("=== RESULT: ", passed, " passed, ", failed, " failed ===")
	if failed > 0:
		print("FAILED: ", failures)
	# The suite quits on its own, so a batch run does not wait on it after the
	# last check. It used to print its result and then keep running.
	quit(0 if failed == 0 else 1)
