extends SceneTree
## True size read back of the two HUD draws artist flagged: the "YOUR FORCE
## TAP TO PICK" label above the first squad card, and the phone roster row,
## where the health bar now keeps its own line under the name and role.
## Run: godot --headless --path . -s res://tests/run_cf_hud_fit_tests.gd

var fails: int = 0
var checks: int = 0

func check(ok: bool, what: String, extra: String = "") -> void:
	checks += 1
	if not ok:
		fails += 1
		print("FAIL: ", what, "  ", extra)

func _lines_for(vp: Vector2, men: int) -> Dictionary:
	var r: Rect2 = CFGameUI.slim_roster_rect(vp)
	var phone: bool = CFGameUI.is_phone_wide(vp)
	var head_h: float = 72.0 if phone else 54.0
	var grid: Dictionary = CFGameUI.roster_grid(r.size.y, head_h, men)
	var cols: int = int(grid["cols"])
	var row_h: float = float(grid["row_h"])
	var col_w: float = (r.size.x - 12.0 - 4.0 * float(cols - 1)) / float(cols)
	var rr: Rect2 = Rect2(r.position.x + 6.0, r.position.y + head_h, col_w, row_h - 1.5)
	return {"rr": rr, "lines": CFRosterDraw.roster_row_lines(rr, col_w >= 280.0), "row_h": row_h, "col_w": col_w}

func _check_lines(name: String, d: Dictionary) -> void:
	var rr: Rect2 = d["rr"]
	var l: Dictionary = d["lines"]
	var name_bottom: float = float(l["name_y"]) + float(l["name_h"])
	var role_bottom: float = float(l["role_y"]) + float(l["role_h"])
	var bar: Rect2 = l["bar"]
	check(float(l["role_y"]) >= name_bottom - 0.01, "%s: the role line starts below the name line" % name, "name bottom %.2f, role top %.2f" % [name_bottom, float(l["role_y"])])
	check(bar.position.y >= role_bottom + 1.0, "%s: the health bar keeps its own line, 1 px clear of the role" % name, "role bottom %.2f, bar top %.2f" % [role_bottom, bar.position.y])
	check(bar.end.y <= rr.end.y + 0.01, "%s: the health bar stays inside its row" % name, "bar bottom %.2f, row bottom %.2f" % [bar.end.y, rr.end.y])
	check(float(l["name_y"]) >= rr.position.y - 0.01, "%s: the name stays inside its row" % name, "name top %.2f, row top %.2f" % [float(l["name_y"]), rr.position.y])

func test_label_clears_the_card() -> void:
	for vp in [Vector2(1600, 720), Vector2(1920, 1080), Vector2(1280, 720), Vector2(2400, 1080)]:
		var phone: bool = CFGameUI.is_phone_wide(vp)
		var picks: Array = CFGameUI.slim_picker_layout(vp, 3)
		var card_top: float = (picks[0] as Rect2).position.y
		var lab_sz: int = 17 if phone else 12
		var top: float = CFHudDraw.force_label_top(phone, card_top)
		var bottom: float = top + CFTheme.F_COND_SEMI.get_height(lab_sz)
		check(bottom <= card_top - 2.0, "label at %s clears the first squad card" % vp, "label bottom %.2f, card top %.2f" % [bottom, card_top])
		check(top >= 2.0, "label at %s stays on screen" % vp, "top %.2f" % top)
		var card_top4: float = (CFGameUI.slim_picker_layout(vp, 6)[0] as Rect2).position.y
		var bottom4: float = CFHudDraw.force_label_top(phone, card_top4) + CFTheme.F_COND_SEMI.get_height(lab_sz)
		check(bottom4 <= card_top4 - 2.0, "label at %s clears the card with six cards" % vp, "label bottom %.2f, card top %.2f" % [bottom4, card_top4])

func test_phone_rows() -> void:
	_check_lines("phone 12 men", _lines_for(Vector2(1600, 720), 12))
	_check_lines("phone 8 men", _lines_for(Vector2(1600, 720), 8))
	_check_lines("phone 6 men", _lines_for(Vector2(1600, 720), 6))
	var d: Dictionary = _lines_for(Vector2(1600, 720), 12)
	check(absf(float(d["row_h"]) - 34.83) < 0.01, "the phone 12 man row is still 34.83 canvas tall", str(d["row_h"]))
	check(not bool((d["lines"] as Dictionary)["big"]), "a 34.83 row does not take the big type")

func test_desktop_rows_unchanged() -> void:
	var d: Dictionary = _lines_for(Vector2(1920, 1080), 12)
	var l: Dictionary = d["lines"]
	var rr: Rect2 = d["rr"]
	check(int(l["name_size"]) == 13 and int(l["role_size"]) == 10, "the desktop row keeps its 13 and 10 type", "%d and %d" % [int(l["name_size"]), int(l["role_size"])])
	check(absf(float(l["name_y"]) - (rr.position.y - 1.0)) < 0.01, "the desktop name sits where it did", "%.2f" % float(l["name_y"]))
	check(absf((l["bar"] as Rect2).position.y - (rr.end.y - 2.8)) < 0.01, "the desktop bar sits where it did", "%.2f" % (l["bar"] as Rect2).position.y)
	check(absf(float(d["row_h"]) - 32.17) < 0.01, "the desktop 12 man row is still 32.17 canvas tall", str(d["row_h"]))

func test_big_type_needs_a_tall_row() -> void:
	var short_row: Dictionary = CFRosterDraw.roster_row_lines(Rect2(0, 0, 308, 34.83), true)
	check(not bool(short_row["big"]), "a wide but short row keeps the small type")
	check(int(short_row["name_size"]) == 13, "the phone row keeps its name at 13", str(int(short_row["name_size"])))
	var tall_row: Dictionary = CFRosterDraw.roster_row_lines(Rect2(0, 0, 308, 60.0), true)
	check(bool(tall_row["big"]), "a wide row of 60 keeps the big type")
	check(int(tall_row["name_size"]) == 20, "the big row still draws its name at 20", str(int(tall_row["name_size"])))
	var tb: Rect2 = tall_row["bar"]
	check(tb.position.y >= float(tall_row["role_y"]) + float(tall_row["role_h"]) + 1.0, "the big row also keeps the bar on its own line")

func _init() -> void:
	test_label_clears_the_card()
	test_phone_rows()
	test_desktop_rows_unchanged()
	test_big_type_needs_a_tall_row()
	print("CHECKS: %d FAILURES: %d" % [checks, fails])
	quit(0 if fails == 0 else 1)
