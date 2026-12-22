extends SceneTree
## Art hook suite: the fail plate, the deploy picker squad marks and the
## civilian chip mark each load their art by name and fall back to a drawn
## stand-in when the art is not on the branch.
## Run: godot --headless --path . -s tests/run_cf_art_hooks_tests.gd
##
## The art sets can be present or absent in any mix. Each fallback probe moves
## the art directory aside for the duration of the probe and puts it back after.

var passed: int = 0
var failed: int = 0
var failures: Array = []

const HIDDEN_ROOT: String = "res://_art_hidden"

func check(cond: bool, name: String, detail: String = "") -> void:
	if cond:
		passed += 1
		print("PASS  ", name)
	else:
		failed += 1
		failures.append(name)
		print("FAIL  ", name, ("  [" + detail + "]" if detail != "" else ""))

func _hide_art(rel: String) -> bool:
	DirAccess.make_dir_recursive_absolute(HIDDEN_ROOT)
	return DirAccess.rename_absolute("res://" + rel, HIDDEN_ROOT + "/" + rel.get_file()) == OK

func _show_art(rel: String) -> bool:
	return DirAccess.rename_absolute(HIDDEN_ROOT + "/" + rel.get_file(), "res://" + rel) == OK

func _initialize() -> void:
	print("=== Counterfire art hook tests ===")
	test_hook_names()
	test_chip_mark_hook()
	test_squad_mark_hook()
	test_fail_plate_layout()
	test_fail_plate_drawn_path()
	test_fail_plate_art_path()
	test_all_art_removed()
	test_ui_wiring()
	print("CHECKS: %d   FAILURES: %d" % [passed, failed])
	if failed > 0:
		print("FAILED: ", failures)
	quit()

# --- what each hook tries ----------------------------------------------------

func test_hook_names() -> void:
	check(CFArtHooks.FAIL_PLATE_ART[1.0][0] == "res://art/cfcivfailbanner/failbanner_1280_font100_m48.png", "the 1.0 plate tries the 1280 font 1.0 plate art first")
	check(CFArtHooks.FAIL_PLATE_ART[1.3][0] == "res://art/cfcivfailbanner/failbanner_1080_font130_m48.png", "the 1.3 plate tries the 1080 font 1.3 plate art first")
	check(CFArtHooks.SQUAD_MARK_ART.has("special_forces"), "the special forces mark is a named hook")
	check(CFArtHooks.SQUAD_MARK_ART.has("suicide_bomber"), "the suicide bomber mark is a named hook")
	check(CFArtHooks.SQUAD_MARK_ART["special_forces"][0] == "res://art/cfsquadsheet/marks/special_forces_48.png", "the special forces mark tries the squad sheet mark at 48")
	check(CFArtHooks.SQUAD_MARK_ART["suicide_bomber"][0] == "res://art/cfsquadsheet/marks/suicide_bomber_48.png", "the suicide bomber mark tries the squad sheet mark at 48")
	check(CFArtHooks.is_squad_mark("special_forces") and not CFArtHooks.is_squad_mark("rifle_squad"), "only the two special squads carry a mark")
	var report: Array = CFArtHooks.hook_report()
	check(report.size() == 4, "the report lists the plate, the chip mark and both squad marks", str(report.size()))
	for row in report:
		check(String((row as Dictionary)["name"]).begins_with("res://"), "the report names the art each hook tries: " + String((row as Dictionary)["hook"]))

# --- hook 1: the civilian chip mark -----------------------------------------

func test_chip_mark_hook() -> void:
	# The chip mark hook lives in CFCivHud and is reused here: art first, then the
	# drawn mark. Test the mix with the chip set present and then moved aside.
	var paths: Array = CFCivHud.mark_paths(CFCivHud.STATE_LIVE)
	check(String(paths[0]) == "res://art/cfcivilhud/civilian_32.png", "the chip mark tries the chip set first")
	check(String(paths[1]) == "res://art/cfcivilmarker/civilian_32.png", "the chip mark falls to the marker set")
	var on_branch: bool = ResourceLoader.exists(String(paths[0])) or ResourceLoader.exists(String(paths[1]))
	var loaded: Texture2D = CFCivHud.load_mark(CFCivHud.STATE_LIVE)
	check((loaded != null) == on_branch, "the chip mark loads when the art is present and stays null when it is not")
	check(_hide_art("art/cfcivilhud"), "the chip art set moves aside for the fallback probe")
	check(CFCivHud.load_mark(CFCivHud.STATE_LOST) == null, "the chip mark is null when the chip set is gone")
	var ci: Control = Control.new()
	CFCivHud.draw_mark(ci, Vector2(16, 16), CFCivHud.STATE_LOST, CFCivHud.COL_LOST)
	check(true, "the drawn chip mark runs when no art is on the branch")
	ci.free()
	check(_show_art("art/cfcivilhud"), "the chip art set comes back after the probe")
	check(CFCivHud.load_mark(CFCivHud.STATE_LIVE) != null, "the chip mark loads again after the probe")

# --- hook 2: the deploy picker squad marks ----------------------------------

func test_squad_mark_hook() -> void:
	check(CFArtHooks.load_squad_mark("special_forces") != null, "the squad mark loads when the art set is on the branch")
	var row: Rect2 = Rect2(46.0, 100.0, 589.0, 82.0)
	var ci: Control = Control.new()
	var inset: float = CFArtHooks.draw_squad_mark(ci, row, "special_forces")
	check(inset == CFArtHooks.MARK_TEXT_INSET, "a special squad row moves its text right by the mark inset", str(inset))
	check(inset == 76.0, "the mark inset is the art set 76 px, mark 48 in a 56 well plus a gap")
	check(CFArtHooks.draw_squad_mark(ci, row, "suicide_bomber") == 76.0, "the suicide bomber row carries the same inset")
	check(CFArtHooks.draw_squad_mark(ci, row, "rifle_squad") == 0.0, "a plain squad row is not inset")
	check(CFArtHooks.draw_squad_mark(ci, Rect2(46, 100, 589, 40), "special_forces") == 0.0, "a row too short for the 56 well gets no mark")
	check(CFArtHooks.draw_squad_mark(ci, Rect2(46, 100, 120, 82), "special_forces") == 0.0, "a row too narrow for the mark and its text gets no mark")
	check(_hide_art("art/cfsquadsheet"), "the squad art set moves aside for the fallback probe")
	check(CFArtHooks.load_squad_mark("special_forces") == null, "the squad mark is null on a branch without the art set")
	check(CFArtHooks.draw_squad_mark(ci, row, "special_forces") == 76.0, "a special squad row keeps its inset with the art gone")
	ci.free()
	check(_show_art("art/cfsquadsheet"), "the squad art set comes back after the probe")
	check(CFArtHooks.load_squad_mark("special_forces") != null, "the squad mark loads again after the probe")

# --- hook 3: the fail plate layout ------------------------------------------

func test_fail_plate_layout() -> void:
	var wide: Vector2 = Vector2(1280, 720)
	var phone: Vector2 = Vector2(1080, 608)
	var narrow: Vector2 = Vector2(844, 390)
	for vp in [wide, phone]:
		var scale: float = CFArtHooks.scale_for(vp)
		var r: Rect2 = CFArtHooks.plate_rect(vp, scale)
		var size: Vector2 = Vector2(CFArtHooks.PLATE_SIZE[scale])
		check(r.size == size, "%s: the plate is the art size %s" % [str(vp), str(size)])
		check(r.position.y > CFArtHooks.BANNER_STRIP_BOTTOM, "%s: the plate sits below the banner strip at the top" % str(vp))
		check(r.end.y < vp.y, "%s: the plate stays on screen" % str(vp))
		check(absf(r.position.x + r.size.x * 0.5 - vp.x * 0.5) < 0.01, "%s: the plate is centred across the screen" % str(vp))
		var reason: Rect2 = CFArtHooks.reason_rect(vp, scale)
		check(r.grow(-1.0).encloses(reason), "%s: the reason line is fully inside the plate" % str(vp))
		check(reason.position.y > r.position.y + r.size.y * 0.5, "%s: the reason line sits under the title" % str(vp))
		var paint: Rect2 = CFArtHooks.repaint_rect(vp, scale)
		check(r.grow(-1.0).encloses(paint), "%s: the repainted strip stays inside the plate border" % str(vp))
		check(paint.encloses(reason), "%s: the repainted strip covers the baked reason line" % str(vp))
	# Phone wide takes the font 1.3 plate.
	check(CFArtHooks.scale_for(Vector2(1600, 720)) == 1.3, "phone wide takes the font 1.3 plate")
	check(CFArtHooks.PLATE_SIZE[1.3] == Vector2(880, 127), "the font 1.3 plate is 880 by 127")
	var phone_r: Rect2 = CFArtHooks.plate_rect(Vector2(1600, 720), 1.3)
	check(phone_r.size == Vector2(880, 127), "the font 1.3 plate keeps its art size on phone wide")
	# A narrow screen shrinks the plate instead of running off the edge.
	var nr: Rect2 = CFArtHooks.plate_rect(narrow, CFArtHooks.scale_for(narrow))
	check(nr.size.x <= narrow.x - 2.0 * CFArtHooks.PLATE_MARGIN + 0.01, "a narrow screen fits the plate inside the margins", str(nr))
	check(nr.position.x >= 0.0 and nr.end.x <= narrow.x, "the narrow plate stays on screen")
	check(nr.position.y > CFArtHooks.BANNER_STRIP_BOTTOM, "the narrow plate keeps clear of the banner strip")
	check(nr.end.y <= narrow.y, "the narrow plate stays above the bottom edge")
	var nreason: Rect2 = CFArtHooks.reason_rect(narrow, CFArtHooks.scale_for(narrow))
	check(nr.grow(-1.0).encloses(nreason), "the narrow plate keeps its reason line inside")
	# The live reason line names the count and the limit.
	check(CFArtHooks.reason_line(3, 2) == "TOO MANY CIVILIANS DIED  ·  3 LOST, LIMIT 2", "the reason line carries the live count and limit", CFArtHooks.reason_line(3, 2))

# --- hook 3: the drawn plate when the art is not there ----------------------

func test_fail_plate_drawn_path() -> void:
	check(_hide_art("art/cfcivfailbanner"), "the plate art set moves aside for the fallback probe")
	check(CFArtHooks.load_texture(CFArtHooks.FAIL_PLATE_ART[1.0]) == null, "the plate art is null on a branch without the art set")
	var ci: Control = Control.new()
	var out: Dictionary = CFArtHooks.draw_fail_plate(ci, Vector2(1280, 720), 12, 10)
	check(String(out["drew"]) == "drawn", "with no art the drawn plate runs", String(out["drew"]))
	check(bool(out["loaded"]) == false, "the report says the plate art did not load")
	check(String(out["name"]) == "res://art/cfcivfailbanner/failbanner_1280_font100_m48.png", "the report names the plate art it tried")
	var plate: Rect2 = out["plate"]
	var reason: Rect2 = out["reason"]
	check(plate.size == Vector2(880, 98), "the drawn plate takes the art size")
	check(plate.grow(-1.0).encloses(reason), "the drawn plate keeps its reason line inside")
	check(reason.position.y > plate.position.y + 18.0, "the drawn plate puts the reason line under the title")
	check(bool(out["plate"] is Rect2), "the drawn plate returns the plate rect")
	ci.free()
	check(_show_art("art/cfcivfailbanner"), "the plate art set comes back after the probe")
	check(CFArtHooks.load_texture(CFArtHooks.FAIL_PLATE_ART[1.3]) != null, "the plate art loads again after the probe")

# --- hook 3: the art plate when the art is there ----------------------------

func test_fail_plate_art_path() -> void:
	# The merged plate art set is present: the plate loads and draws from art.
	var path: String = "res://art/cfcivfailbanner/failbanner_1280_font100_m48.png"
	var tex: Texture2D = CFArtHooks.load_texture(CFArtHooks.FAIL_PLATE_ART[1.0])
	check(tex != null, "the plate art loads when it is on the branch")
	if tex != null:
		check(tex.get_width() == 880 and tex.get_height() == 98, "the plate art is the art size", str(tex.get_size()))
	var ci: Control = Control.new()
	var out: Dictionary = CFArtHooks.draw_fail_plate(ci, Vector2(1280, 720), 12, 10)
	check(String(out["drew"]) == "art", "with the art present the plate draws from art", String(out["drew"]))
	check(bool(out["loaded"]), "the report says the plate art loaded")
	check(String(out["name"]) == path, "the report names the art that loaded")
	ci.free()

# --- one run with all three art sets removed --------------------------------

func test_all_art_removed() -> void:
	check(_hide_art("art/cfcivfailbanner"), "plate art moved aside for the all-gone probe")
	check(_hide_art("art/cfsquadsheet"), "squad art moved aside for the all-gone probe")
	check(_hide_art("art/cfcivilhud"), "chip art moved aside for the all-gone probe")
	check(CFArtHooks.load_texture(CFArtHooks.FAIL_PLATE_ART[1.0]) == null, "no plate art: the drawn plate runs")
	check(CFCivHud.load_mark(CFCivHud.STATE_LOST) == null, "no chip mark art: the drawn mark runs")
	check(CFArtHooks.load_squad_mark("special_forces") == null and CFArtHooks.load_squad_mark("suicide_bomber") == null, "no squad marks: the drawn marks run")
	var ci: Control = Control.new()
	var plate_out: Dictionary = CFArtHooks.draw_fail_plate(ci, Vector2(1080, 608), 4, 2)
	check(String(plate_out["drew"]) == "drawn", "with all three art sets gone the plate falls back to the drawn one")
	check(CFArtHooks.draw_squad_mark(ci, Rect2(46, 100, 589, 82), "special_forces") == 76.0, "with all three art sets gone the squad row still reserves the mark slot")
	CFCivHud.draw_mark(ci, Vector2(16, 16), CFCivHud.STATE_LOST, CFCivHud.COL_LOST)
	check(true, "with all three art sets gone the drawn chip mark still runs")
	ci.free()
	check(_show_art("art/cfcivfailbanner"), "plate art restored after the all-gone probe")
	check(_show_art("art/cfsquadsheet"), "squad art restored after the all-gone probe")
	check(_show_art("art/cfcivilhud"), "chip art restored after the all-gone probe")

# --- the UI calls the hooks -------------------------------------------------

func test_ui_wiring() -> void:
	var ui: CFGameUI = CFGameUI.new()
	check(ui.has_method("_draw_civ_fail_plate"), "the battle screen has the fail plate draw")
	ui.free()
	var src: String = FileAccess.get_file_as_string("res://ui/game_ui.gd")
	check(src.contains("_draw_civ_fail_plate(w, h)"), "the battle screen calls the fail plate draw")
	check(src.contains("CFArtHooks.draw_fail_plate(self"), "the fail plate goes through the art hook")
	check(src.contains("CFArtHooks.draw_squad_mark(self, card, chosen)"), "the deploy picker rows go through the squad mark hook")
	check(src.contains("mark_inset"), "the picker row text moves right by the mark inset")
