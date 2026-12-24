extends SceneTree
## Deploy picker row width suite: squad name, men count and the one-line effect
## fit on the row at font 1.0 and 1.3 on every canvas, with the 48 mark well and
## no overlap with the detail panel or the bottom buttons.
## Run: godot --headless --path . -s tests/run_cf_picker_row_tests.gd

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

const MARK: float = 76.0
const VIEWS: Array = [Vector2(1280.0, 720.0), Vector2(1080.0, 608.0), Vector2(1558.0, 720.0)]
const FONTS: Array = [1.0, 1.3]

func _initialize() -> void:
	print("=== Counterfire deploy picker row tests ===")
	test_effects_present()
	test_row_fit_all_cases()
	test_min_width()
	test_mark_well_inset()
	test_no_overlap()
	test_phone_case()
	test_ui_wiring()
	print("CHECKS: %d   FAILURES: %d" % [passed, failed])
	if failed > 0:
		print("FAILED: ", failures)
	quit()

# --- every option carries a one-line effect ---------------------------------

func test_effects_present() -> void:
	var ids: Array = []
	for side in [CF.Team.US, CF.Team.INS]:
		for mode in ["firefight", "duel"]:
			for size in [CF.SIZE_SKIRMISH, CF.SIZE_DUEL, CF.SIZE_GRAND]:
				var slots: Array = CFLoadouts.slots(side, mode, size)
				for sd in slots:
					for op in (sd as Dictionary)["options"]:
						var oid: String = String((op as Dictionary).get("id", ""))
						if not ids.has(oid):
							ids.append(oid)
	check(ids.size() >= 14, "the option sets cover every squad kind", str(ids.size()))
	for oid in ids:
		var eff: String = CFLoadouts.effect_for(String(oid), "")
		check(eff != "", "every option has a one-line effect: " + String(oid))
		check(eff.length() <= 70, "the effect stays one short line: " + String(oid), eff)
		check(not eff.contains("\n"), "the effect is a single line: " + String(oid))
	var fallback: String = CFLoadouts.effect_for("not_a_real_id", "First sentence here. Second sentence.")
	check(fallback == "First sentence here", "an unknown option falls back to its first sentence", fallback)

# --- the row holds all three lines at every canvas and font -----------------

func test_row_fit_all_cases() -> void:
	for vp in VIEWS:
		var v: Vector2 = vp
		var slots: Array = CFLoadouts.slots(CF.Team.US, "firefight", CF.SIZE_GRAND)
		var lay: Dictionary = CFGameUI.loadout_layout(v, slots.size())
		var cards: Array = lay["cards"]
		for fs in FONTS:
			var cut_count: int = 0
			var tightest: float = 9999.0
			var worst: String = ""
			var rows_ok: bool = true
			for side_i in range(slots.size()):
				var sd: Dictionary = slots[side_i]
				var card: Rect2 = cards[side_i]
				var opts: Array = sd["options"]
				for op in opts:
					var men: String = String(sd.get("subtitle", "")).to_upper()
					var eff: String = CFLoadouts.effect_for(String((op as Dictionary).get("id", "")), String((op as Dictionary).get("desc", "")))
					var row: Dictionary = CFGameUI.loadout_row_measure(card, fs, MARK, String(sd.get("title", "")), String((op as Dictionary).get("name", "")), men, eff)
					if bool(row["cut"]):
						cut_count += 1
					if float(row["tightest"]) < tightest:
						tightest = float(row["tightest"])
						worst = String((op as Dictionary).get("name", ""))
					# Every line stays inside the row, right of the mark well.
					if float(row["name_y"]) < card.position.y or float(row["effect_y"]) < card.position.y:
						rows_ok = false
					if float(row["effect_y"]) > card.end.y:
						rows_ok = false
					if float(row["text_x"]) < card.position.x + MARK:
						rows_ok = false
			check(cut_count == 0, "no line is cut at %s font %.1f" % [str(v), fs], "%d cut, tightest %.1f on %s" % [cut_count, tightest, worst])
			check(tightest > 4.0, "every line clears its room at %s font %.1f" % [str(v), fs], "%.1f on %s" % [tightest, worst])
			check(rows_ok, "every row line sits inside its card at %s font %.1f" % [str(v), fs])

func test_min_width() -> void:
	check(CFGameUI.loadout_row_min_width(1.0, MARK) == 247.0 + 28.0 + MARK, "the 1.0 row never goes under the fitted width", str(CFGameUI.loadout_row_min_width(1.0, MARK)))
	check(CFGameUI.loadout_row_min_width(1.3, MARK) == 301.0 + 28.0 + MARK, "the 1.3 row never goes under the fitted width", str(CFGameUI.loadout_row_min_width(1.3, MARK)))
	for vp in VIEWS:
		var v: Vector2 = vp
		var lay: Dictionary = CFGameUI.loadout_layout(v, 5)
		var cards: Array = lay["cards"]
		var card: Rect2 = cards[0]
		var fs: float = CFCivHud.font_scale(v)
		check(card.size.x >= CFGameUI.loadout_row_min_width(fs, MARK), "the row is at least the fitted width at %s" % str(v), str(card.size.x))
		# The text room after the mark well and the padding is the fitted width.
		var room: float = card.size.x - CFGameUI.ROW_PAD * 2.0 - MARK
		check(room >= (301.0 if fs >= 1.3 else 247.0), "the row text room reaches the fitted width at %s" % str(v), str(room))
		check(card.size.y >= CFGameUI.loadout_row_min_height(v), "the row is at least the canvas floor tall at %s" % str(v), str(card.size.y))

func test_mark_well_inset() -> void:
	var card: Rect2 = Rect2(46, 190, 588.8, 82)
	var with_mark: Dictionary = CFGameUI.loadout_row_measure(card, 1.0, MARK, "SLOT 2 · BRAVO SQUAD", "HEAVY WEAPONS SQUAD", "8 SOLDIERS", "Machine guns and ammo to pin the enemy at range")
	var no_mark: Dictionary = CFGameUI.loadout_row_measure(card, 1.0, 0.0, "SLOT 2 · BRAVO SQUAD", "HEAVY WEAPONS SQUAD", "8 SOLDIERS", "Machine guns and ammo to pin the enemy at range")
	check(float(with_mark["text_x"]) == card.position.x + 14.0 + MARK, "the text moves right by the 48 mark well", str(with_mark["text_x"]))
	check(float(no_mark["text_x"]) == card.position.x + 14.0, "a row without a mark keeps the plain padding")
	check(float(with_mark["text_w"]) == card.size.x - 28.0 - MARK, "the mark well keeps its own room", str(with_mark["text_w"]))
	check(not bool(with_mark["cut"]), "the widest squad name and option fit with the mark well")
	check(int(with_mark["title_px"]) == 14 and int(with_mark["name_px"]) == 20, "the row keeps its type sizes at font 1.0")
	var big: Dictionary = CFGameUI.loadout_row_measure(Rect2(46, 204, 640, 82), 1.3, MARK, "SLOT 2 · BRAVO SQUAD", "HEAVY WEAPONS SQUAD", "8 SOLDIERS", "Machine guns and ammo to pin the enemy at range")
	check(int(big["title_px"]) >= 18 and int(big["name_px"]) >= 22 and int(big["effect_px"]) >= 14, "the row grows its type at font 1.3", "%d/%d/%d" % [int(big["title_px"]), int(big["name_px"]), int(big["effect_px"])])
	check(float(big["effect_y"]) + 16.0 <= 204.0 + 82.0, "the three lines stay inside the 82 px phone row", str(big["effect_y"]))
	check(not bool(big["cut"]), "the widest squad name and option fit at font 1.3")

# --- nothing lands on the detail panel or the bottom buttons ---------------

func test_no_overlap() -> void:
	for vp in VIEWS:
		var v: Vector2 = vp
		var lay: Dictionary = CFGameUI.loadout_layout(v, 5)
		var cards: Array = lay["cards"]
		var detail: Rect2 = lay["detail"]
		var acts: Array = [lay["back"], lay["reset"], lay["save"], lay["start"]]
		var ok: bool = true
		for i in range(cards.size()):
			var cr: Rect2 = cards[i]
			if cr.intersects(detail):
				ok = false
			if cr.end.x > v.x or cr.position.x < 0.0:
				ok = false
			for a in acts:
				if cr.intersects(a):
					ok = false
			for j in range(i + 1, cards.size()):
				if cr.intersects(cards[j]):
					ok = false
		check(ok, "the picker rows stay clear of the detail panel and the bottom buttons at %s" % str(v))

func test_phone_case() -> void:
	# A phone in landscape runs the logical 1558 x 720 canvas; 844 x 390 is the
	# short screen that takes the compact chip row.
	for vp in [Vector2(844.0, 390.0), Vector2(1558.0, 720.0)]:
		var v: Vector2 = vp
		var lay: Dictionary = CFGameUI.loadout_layout(v, 5)
		var cards: Array = lay["cards"]
		var ok: bool = true
		for cr0 in cards:
			var cr: Rect2 = cr0
			if cr.position.x < 0.0 or cr.end.x > v.x or cr.position.y < 0.0 or cr.end.y > v.y:
				ok = false
		check(ok, "the picker rows fit the screen with no sideways scroll at %s" % str(v))
		var acts: Array = [lay["back"], lay["reset"], lay["save"], lay["start"]]
		var acts_ok: bool = true
		for ar0 in acts:
			var ar: Rect2 = ar0
			if ar.position.x < 0.0 or ar.end.x > v.x or ar.position.y < 0.0 or ar.end.y > v.y:
				acts_ok = false
		check(acts_ok, "the bottom buttons stay on screen at %s" % str(v))
		var detail: Rect2 = lay["detail"]
		check(detail.end.x <= v.x and detail.end.y <= v.y, "the detail panel stays on screen at %s" % str(v))

func test_ui_wiring() -> void:
	var src: String = CFUiSource.text()
	check(src.contains("loadout_row_measure(card, font_scale, mark_inset"), "the picker rows use the measured row layout")
	check(src.contains("CFLoadouts.effect_for(chosen"), "the picker rows take the one-line effect from the loadout data")
	check(src.contains("loadout_row_min_width(CFCivHud.font_scale(viewport)"), "the picker row width never goes under the fitted width")
	check(src.contains("to_upper()"), "the men count is drawn on the row")
	# The row draw moved to CFMenuDraw in the C3 split, so the call takes the
	# node as its first argument now. The mark still draws on the row.
	check(src.contains("CFArtHooks.draw_squad_mark(v, card, chosen)") or src.contains("CFArtHooks.draw_squad_mark(self, card, chosen)"), "the 48 mark well still draws on the row")
	check(src.contains("draw_rect(Rect2(card.position.x, card.position.y, 4.0, card.size.y), CFTheme.COL_AMBER)"), "the amber bar stays on the selected row")
	check(src.contains("card, CFTheme.COL_AMBER if selected else CFTheme.COL_BORDER, false, 2.0 if selected else 1.0"), "the lit border stays on the selected row")
