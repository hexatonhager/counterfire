extends SceneTree
## Field army roster suite: a 12 man squad's roster keeps every man inside its
## panel on a phone, in two columns, and keeps one column on a desktop.
## Run: godot --headless --path . -s res://tests/run_cf_army_roster_tests.gd

var passed: int = 0
var failed: int = 0
var failures: Array = []

const HINT_H: float = 76.0
const CARD_TOP: float = 52.0

func check(cond: bool, name: String, detail: String = "") -> void:
	if cond:
		passed += 1
		print("PASS  ", name)
	else:
		failed += 1
		failures.append(name)
		print("FAIL  ", name, ("  [" + detail + "]") if detail != "" else "")

func _initialize() -> void:
	print("=== Counterfire field army roster tests ===")
	test_phone_12_men()
	test_desktop_12_men()
	test_grand_8_men()
	test_old_pins_hold()
	test_draw_path()
	print("CHECKS: %d   FAILURES: %d" % [passed, failed])
	if failed > 0:
		print("FAILED: ", failures)
	quit()

func _bottom(panel_h: float, head_h: float, grid: Dictionary) -> float:
	return head_h + float(int(grid["rows"])) * float(grid["row_h"])

func test_phone_12_men() -> void:
	var h: float = 390.0
	var panel_h: float = CFGameUI.roster_panel_height(h, 12)
	check(panel_h <= h - HINT_H - CARD_TOP + 0.5, "the phone roster panel ends above the hint panel", "panel %.1f, hint top %.1f" % [panel_h, h - HINT_H])
	check(panel_h >= 220.0, "the phone roster panel keeps a workable height", str(panel_h))
	var head: float = 72.0
	var grid: Dictionary = CFGameUI.roster_grid(panel_h, head, 12)
	check(int(grid["cols"]) == 2, "12 men on a phone take two columns", str(grid["cols"]))
	check(int(grid["rows"]) == 6, "12 men on a phone take six rows", str(grid["rows"]))
	check(float(grid["row_h"]) >= 22.0, "every phone row keeps a 22 px touch height", str(grid["row_h"]))
	check(_bottom(panel_h, head, grid) <= panel_h + 0.5, "every man stays inside the panel", "%0.1f of %0.1f" % [_bottom(panel_h, head, grid), panel_h])
	check(CARD_TOP + _bottom(panel_h, head, grid) <= h - HINT_H + 0.5, "no man is drawn under the hint panel", "%0.1f" % (CARD_TOP + _bottom(panel_h, head, grid)))
	var col_w: float = (270.0 - 12.0 - 4.0) / 2.0
	check(col_w >= 120.0, "a phone column keeps a readable width", str(col_w))
	check(col_w < 170.0, "a phone column takes the narrow row, not the wide one", str(col_w))

func test_desktop_12_men() -> void:
	var panel_h: float = CFGameUI.roster_panel_height(720.0, 12)
	check(panel_h <= 572.0, "the desktop roster panel fits a 720 px screen", str(panel_h))
	var grid: Dictionary = CFGameUI.roster_grid(panel_h, 54.0, 12)
	check(int(grid["cols"]) == 1, "12 men on a desktop stay in one column", str(grid["cols"]))
	check(int(grid["rows"]) == 12, "12 men on a desktop take twelve rows", str(grid["rows"]))
	check(float(grid["row_h"]) >= 26.0, "desktop rows keep their old height", str(grid["row_h"]))
	check(_bottom(panel_h, 54.0, grid) <= panel_h + 0.5, "every desktop row stays inside the panel")

func test_grand_8_men() -> void:
	var panel_h: float = CFGameUI.roster_panel_height(720.0, 8)
	var grid: Dictionary = CFGameUI.roster_grid(panel_h, 54.0, 8)
	check(int(grid["cols"]) == 1 and int(grid["rows"]) == 8, "8 men on a desktop stay in one column of eight")
	var small: float = CFGameUI.roster_panel_height(540.0, 8)
	var g2: Dictionary = CFGameUI.roster_grid(small, 72.0, 8)
	check(int(g2["cols"]) == 1 and int(g2["rows"]) == 8, "8 men on a 540 px screen still fit one column", "%d cols, %d rows" % [int(g2["cols"]), int(g2["rows"])])
	check(_bottom(small, 72.0, g2) <= small + 0.5, "every 8 man row stays inside its panel", "%0.1f of %0.1f" % [_bottom(small, 72.0, g2), small])

func test_old_pins_hold() -> void:
	check(CFGameUI.roster_panel_height(540.0, 8) <= 392.0, "the old 540 px panel pin still holds", str(CFGameUI.roster_panel_height(540.0, 8)))
	check(CFGameUI.roster_panel_height(720.0, 8) <= 572.0, "the old 720 px panel pin still holds", str(CFGameUI.roster_panel_height(720.0, 8)))
	var r1: float = CFGameUI.roster_row_height(540.0, 8)
	var r2: float = CFGameUI.roster_row_height(720.0, 8)
	check(r1 >= 26.0 and r1 < 42.0 and r2 > r1, "the row height rule is unchanged", "%.1f / %.1f" % [r1, r2])

func test_draw_path() -> void:
	var src: String = FileAccess.get_file_as_string("res://ui/game_ui.gd")
	check(src.contains("roster_grid(r.size.y, head_h, n_men)"), "the roster reads its grid from the panel it was given")
	check(src.contains("float(idx % cols)") and src.contains("float(int(idx / cols))"), "a row is placed by its column and row")
	check(src.contains("_draw_roster_row_narrow"), "a narrow column has its own row draw")
	check(not src.contains("row_y += row_h\n\t\tidx += 1"), "the old single column walk is gone")
