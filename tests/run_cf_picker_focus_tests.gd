extends SceneTree
## Picker focus scroll suite: a battle that holds more squads than the rows that
## fit keeps the focused row in view, scrolls the row list only, and never moves
## the detail panel or the bottom buttons.
## Run: godot --headless --path . -s tests/run_cf_picker_focus_tests.gd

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

const VIEWS: Array = [Vector2(1280.0, 720.0), Vector2(1080.0, 608.0), Vector2(1558.0, 720.0)]

func _initialize() -> void:
	print("=== Counterfire picker focus scroll tests ===")
	test_visible_rows()
	test_focus_always_visible()
	test_step_wraps()
	test_layout_rows()
	test_panel_and_buttons_fixed()
	test_scroll_track()
	test_drag_window()
	test_phone_reaches_every_row()
	test_ui_wiring()
	print("CHECKS: %d   FAILURES: %d" % [passed, failed])
	if failed > 0:
		print("FAILED: ", failures)
	quit()

# --- how many rows fit --------------------------------------------------------

func test_visible_rows() -> void:
	check(CFGameUI.loadout_visible_rows(Vector2(1280.0, 720.0)) == 9, "1280x720 shows 9 rows", str(CFGameUI.loadout_visible_rows(Vector2(1280.0, 720.0))))
	check(CFGameUI.loadout_visible_rows(Vector2(1080.0, 608.0)) == 5, "1080x608 shows 5 rows at the 53 px floor", str(CFGameUI.loadout_visible_rows(Vector2(1080.0, 608.0))))
	check(CFGameUI.loadout_row_min_height(Vector2(1080.0, 608.0)) == 53.0 and CFGameUI.loadout_row_min_height(Vector2(1280.0, 720.0)) == 44.0, "the narrow canvas raises the row floor to 53 px, the wide one keeps 44")
	check(CFGameUI.loadout_visible_rows(Vector2(1558.0, 720.0)) == 5, "1558x720 phone shows 5 rows", str(CFGameUI.loadout_visible_rows(Vector2(1558.0, 720.0))))
	check(CFGameUI.loadout_visible_rows(Vector2(844.0, 390.0)) == 15, "the short screen shows the chips that keep a 44 px touch width", str(CFGameUI.loadout_visible_rows(Vector2(844.0, 390.0))))
	check(CFLoadoutNav.visible_rows(100.0, 600.0, 6.0, 44.0) == 10, "the row count follows the gap and the smallest row", str(CFLoadoutNav.visible_rows(100.0, 600.0, 6.0, 44.0)))
	check(CFLoadoutNav.visible_rows(100.0, 140.0, 6.0, 44.0) == 1, "a short list still shows one row")

# --- the focused row always stays inside the visible rows ---------------------

func test_focus_always_visible() -> void:
	for vp in VIEWS:
		var v: Vector2 = vp
		var vis: int = CFGameUI.loadout_visible_rows(v)
		var ok: bool = true
		var worst: String = ""
		for count in range(1, 21):
			for focus in range(count):
				var first: int = CFLoadoutNav.window_first(focus, vis, count)
				var shown: int = mini(count, vis)
				if focus < first or focus >= first + shown:
					ok = false
					worst = "count %d focus %d first %d" % [count, focus, first]
				if first < 0 or first > maxi(0, count - shown):
					ok = false
					worst = "out of range: count %d focus %d first %d" % [count, focus, first]
		check(ok, "the focused row stays in view for every count and focus at %s" % str(v), worst)

func test_step_wraps() -> void:
	for count in [5, 12]:
		check(CFLoadoutNav.step(0, -1, count) == count - 1, "up on the first row wraps to the last, %d rows" % count)
		check(CFLoadoutNav.step(count - 1, 1, count) == 0, "down on the last row wraps to the first, %d rows" % count)
	var vis: int = CFGameUI.loadout_visible_rows(Vector2(1280.0, 720.0))
	check(CFLoadoutNav.window_first(0, vis, 12) == 0, "a wrap back to the first row shows the top of the list")
	check(CFLoadoutNav.window_first(11, vis, 12) == 3, "the last row of a 12 row list shows the bottom window", str(CFLoadoutNav.window_first(11, vis, 12)))
	var steps_ok: bool = true
	var focus: int = 0
	for n in range(1, 24):
		var next: int = CFLoadoutNav.step(focus, 1, 12)
		if absi(next - focus) != 1 and not (focus == 11 and next == 0):
			steps_ok = false
		focus = next
	check(steps_ok, "the focus moves one row per step and wraps once")

# --- the list only builds the rows it can show --------------------------------

func test_layout_rows() -> void:
	for vp in VIEWS:
		var v: Vector2 = vp
		var vis: int = CFGameUI.loadout_visible_rows(v)
		for count in [1, 5, 9, 12, 20]:
			var lay: Dictionary = CFGameUI.loadout_layout(v, count)
			var cards: Array = lay["cards"]
			var want: int = mini(count, vis)
			check(cards.size() == want, "the list builds %d rows of %d at %s" % [want, count, str(v)], str(cards.size()))
			check(int(lay["count"]) == count and int(lay["visible"]) == want, "the layout reports its row count and visible rows at %s" % str(v))
			var inside: bool = true
			for cr0 in cards:
				var cr: Rect2 = cr0
				if cr.end.y > v.y or cr.position.y < 120.0 or cr.size.y < 44.0:
					inside = false
			check(inside, "every visible row stays on screen at %s with %d rows" % [str(v), count])
	var short_lay: Dictionary = CFGameUI.loadout_layout(Vector2(844.0, 390.0), 12)
	check((short_lay["cards"] as Array).size() == 12 and int(short_lay["visible"]) == 12 and int(short_lay["count"]) == 12, "the short screen shows all 12 chips in one row", "%d cards, visible %d of %d" % [(short_lay["cards"] as Array).size(), int(short_lay["visible"]), int(short_lay["count"])])
	check(not bool(CFGameUI.loadout_scroll_track(Vector2(844.0, 390.0), 12, int(short_lay["visible"]))["show"]), "12 chips fit at 44 px, so the rail stays hidden")
	var short33: Dictionary = CFGameUI.loadout_layout(Vector2(844.0, 390.0), 33)
	check((short33["cards"] as Array).size() == 15 and int(short33["visible"]) == 15 and bool(CFGameUI.loadout_scroll_track(Vector2(844.0, 390.0), 33, 15)["show"]), "a 33 row field army shows 15 chips and the rail", "%d cards" % (short33["cards"] as Array).size())
	var short5: Dictionary = CFGameUI.loadout_layout(Vector2(844.0, 390.0), 5)
	check((short5["cards"] as Array).size() == 5 and not bool(CFGameUI.loadout_scroll_track(Vector2(844.0, 390.0), 5, int(short5["visible"]))["show"]), "a 5 row grand picker on the short screen fits and shows no rail")

func test_panel_and_buttons_fixed() -> void:
	for vp in VIEWS:
		var v: Vector2 = vp
		var small: Dictionary = CFGameUI.loadout_layout(v, 5)
		var big: Dictionary = CFGameUI.loadout_layout(v, 12)
		check(small["detail"] == big["detail"], "the detail panel never moves when the list scrolls at %s" % str(v))
		for key in ["back", "reset", "save", "start", "prev", "next"]:
			check(small[key] == big[key], "the %s button never moves when the list scrolls at %s" % [key, str(v)])

# --- the scroll lives inside the row list -------------------------------------

func test_scroll_track() -> void:
	for vp in VIEWS:
		var v: Vector2 = vp
		var hidden: Dictionary = CFGameUI.loadout_scroll_track(v, 5, 0)
		check(not bool(hidden["show"]), "no track when every row fits at %s" % str(v))
		var vis: int = CFGameUI.loadout_visible_rows(v)
		var shown: Dictionary = CFGameUI.loadout_scroll_track(v, vis + 5, vis)
		check(bool(shown["show"]), "a track shows when the list is longer than the rows at %s" % str(v))
		var lay: Dictionary = CFGameUI.loadout_layout(v, vis + 5)
		var cards: Array = lay["cards"]
		var track: Rect2 = shown["track"]
		var thumb: Rect2 = shown["thumb"]
		var detail: Rect2 = lay["detail"]
		check(not track.intersects(detail), "the track stays off the detail panel at %s" % str(v))
		var hits_card: bool = false
		for cr in cards:
			if track.intersects(cr):
				hits_card = true
		check(not hits_card, "the track never covers a row at %s" % str(v))
		var acts: Array = [lay["back"], lay["reset"], lay["save"], lay["start"]]
		var hits_act: bool = false
		for ar in acts:
			if track.intersects(ar) or thumb.intersects(ar):
				hits_act = true
		check(not hits_act, "the track stays off the bottom buttons at %s" % str(v))
		check(track.encloses(thumb), "the thumb sits inside its track at %s" % str(v))
		check(thumb.size.y >= 24.0, "the thumb stays big enough to see at %s" % str(v))
		var top_thumb: Rect2 = CFGameUI.loadout_scroll_track(v, vis + 5, 0)["thumb"]
		var last_thumb: Rect2 = CFGameUI.loadout_scroll_track(v, vis + 5, vis + 4)["thumb"]
		check(last_thumb.position.y > top_thumb.position.y, "the thumb moves down as the focus moves down at %s" % str(v))
		check(is_equal_approx(last_thumb.end.y, track.end.y), "the thumb reaches the bottom at the last row at %s" % str(v))

# --- a finger drag moves the window on its own -------------------------------

func test_drag_window() -> void:
	var count: int = 33
	var vis: int = CFGameUI.loadout_visible_rows(Vector2(1404.0, 720.0))
	check(vis == 5, "the narrowest phone width shows 5 rows", str(vis))
	var moved: Dictionary = CFLoadoutNav.drag_window(0, 3, 0, vis, count)
	check(int(moved["first"]) == 3, "a 3 row drag moves the window to row 4", str(moved["first"]))
	check(int(moved["focus"]) == 3, "the focus comes along when the drag would leave it out", str(moved["focus"]))
	check(CFLoadoutNav.view_first(3, 3, vis, count) == 3, "the drawn window is the dragged row", str(CFLoadoutNav.view_first(3, 3, vis, count)))
	var end: Dictionary = CFLoadoutNav.drag_window(0, 99, 0, vis, count)
	check(int(end["first"]) == 28, "a long drag stops at the last window", str(end["first"]))
	check(int(end["focus"]) == 28, "the focus ends inside the last window", str(end["focus"]))
	check(int(CFLoadoutNav.drag_window(28, 5, 32, vis, count)["first"]) == 28, "the window does not drag past the end")
	check(int(CFLoadoutNav.drag_window(0, -5, 3, vis, count)["first"]) == 0, "the window does not drag above the top")
	check(CFLoadoutNav.view_first(0, 12, vis, count) == 8, "a focus below the window pulls the window down", str(CFLoadoutNav.view_first(0, 12, vis, count)))
	check(CFLoadoutNav.drag_rows(149.0, 80.0) == 1, "149 px of drag is one row at an 80 px step", str(CFLoadoutNav.drag_rows(149.0, 80.0)))
	check(CFLoadoutNav.drag_rows(160.0, 80.0) == 2, "160 px of drag is two rows")
	check(CFLoadoutNav.drag_rows(-80.0, 80.0) == -1, "a drag back up is a row the other way")
	check(CFLoadoutNav.drag_rows(10.0, 0.0) == 0, "no row step moves no row")

## The whole field army force, on the narrowest phone the game supports: a drag
## reaches every one of the 33 rows, the focused row is always one of the drawn
## rows, and the detail panel and the bottom buttons never move.
func test_phone_reaches_every_row() -> void:
	var vp: Vector2 = Vector2(1404.0, 720.0)
	var count: int = 33
	var vis: int = CFGameUI.loadout_visible_rows(vp)
	var lay: Dictionary = CFGameUI.loadout_layout(vp, count)
	var detail: Rect2 = lay["detail"]
	var start: Rect2 = lay["start"]
	var shown: int = mini(count, vis)
	var seen: Dictionary = {}
	var first: int = 0
	var focus: int = 0
	var rows_ok: bool = true
	var fixed_ok: bool = true
	var reach: int = 0
	for step in range(count * 2):
		var top: int = CFLoadoutNav.view_first(first, focus, vis, count)
		for vi in range((lay["cards"] as Array).size()):
			var i: int = top + vi
			if i >= count:
				break
			seen[i] = true
			var card: Rect2 = (lay["cards"] as Array)[vi]
			if card.position.y < 0.0 or card.end.y > vp.y or card.end.x > vp.x:
				rows_ok = false
		if focus < top or focus >= top + shown:
			rows_ok = false
		if CFGameUI.loadout_layout(vp, count)["detail"] != detail or CFGameUI.loadout_layout(vp, count)["start"] != start:
			fixed_ok = false
		var moved: Dictionary = CFLoadoutNav.drag_window(first, 1, focus, vis, count)
		var was_first: int = first
		var was_focus: int = focus
		first = int(moved["first"])
		focus = int(moved["focus"])
		# The window stops at the end: one drag that moves nothing ends the run.
		if first == was_first and focus == was_focus:
			break
	reach = seen.size()
	check(rows_ok, "every drawn row of a 33 row force stays on a 1404 px phone")
	check(fixed_ok, "the detail panel and the bottom buttons never move while the list scrolls")
	check(reach == count, "a drag reaches all 33 rows on a 1404 px phone", "%d of %d seen" % [reach, count])
	check(first == count - vis and focus == count - vis, "the drag ends on the last window of the force")
	var band: Rect2 = CFGameUI.loadout_list_band(vp, count)
	check(band.size.x > 100.0 and band.size.y > 100.0, "the drag band covers the row list", str(band))
	check(band.has_point(Vector2(band.position.x + 20.0, band.position.y + 20.0)), "a press on the first row is inside the drag band")
	check(not band.intersects(detail), "the drag band never covers the detail panel")
	check(CFGameUI.loadout_row_step(vp, count) > 60.0, "a row step is a whole row and its gap", str(CFGameUI.loadout_row_step(vp, count)))

func test_ui_wiring() -> void:
	var src: String = CFUiSource.text()
	check(src.contains("CFLoadoutNav.view_first("), "the picker draws the rows of the scrolled window")
	check(src.contains("loadout_scroll_track(Vector2(w, h), slots.size(), sel_i, first_row)"), "the picker draws its own scroll track at the dragged window")
	check(src.contains("first_row + vi"), "the picker maps the visible row to its real slot")
	check(src.contains("\"loadout_slot\", i"), "a tap on a scrolled row picks that real slot")
	check(src.contains("loadout_visible_rows(viewport)"), "the layout asks for the visible row count")
	check(CFLoadoutNav.action_for(InputEventKey.new()) == "", "a bare key event asks for no action")
