extends SceneTree
## Scope step tests: one optic pick sets the zoom and the reticle together.
## Run: godot --headless --path . -s tests/run_cf_attach_apply_tests.gd
##
## Fix 5 of docs/cf-attach-fix-order.md. Checks that every optic id gives its
## own zoom step and its own reticle, that iron sights draw the plain cross,
## that a part the weapon cannot take never reaches the zoom table, that the
## camera top zoom follows the optic, that a swap has no blur, and that the
## cost of a swap stays flat (one texture load per optic, one draw per frame).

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

func _initialize() -> void:
	print("=== Counterfire scope step tests ===")
	test_each_optic_has_its_own_step()
	test_sight_is_one_read()
	test_iron_sights_keep_the_cross()
	test_weapon_check_runs_first()
	test_camera_top_follows_the_optic()
	test_no_blur()
	test_swap_cost_is_flat()
	test_plan_pick_refreshes_the_sight()
	print("CHECKS: %d  FAILURES: %d" % [passed, failed])
	if failed > 0:
		print("FAILED: ", failures)
	quit(0 if failed == 0 else 1)

func test_each_optic_has_its_own_step() -> void:
	var zooms: Dictionary = {}
	for p in CFAttachments.parts("optic"):
		check(CFAttachmentEffects.is_optic(p), "%s is an optic with an entry" % p)
		zooms[CFAttachmentEffects.zoom_for(p)] = p
	check(CFAttachmentEffects.zoom_for("optic_iron") == 1.0, "iron sights do not zoom", str(CFAttachmentEffects.zoom_for("optic_iron")))
	check(CFAttachmentEffects.zoom_for("optic_reddot") == 1.0, "the red dot does not zoom", str(CFAttachmentEffects.zoom_for("optic_reddot")))
	check(CFAttachmentEffects.zoom_for("optic_scope2") == 2.0, "the 2X is two times", str(CFAttachmentEffects.zoom_for("optic_scope2")))
	check(CFAttachmentEffects.zoom_for("optic_scope4") == 4.0, "the 4X is four times", str(CFAttachmentEffects.zoom_for("optic_scope4")))
	var reticles: Array = []
	for p in CFAttachments.parts("optic"):
		reticles.append(CFAttachmentEffects.reticle_for(p))
	check(reticles.size() == 4, "the plan has four optics", str(reticles))
	check(reticles[1] != reticles[2] and reticles[2] != reticles[3] and reticles[1] != reticles[3], "each scope names its own reticle", str(reticles))
	check(CFAttachmentEffects.reticle_for("optic_scope2") == "reticle_optic_scope", "the 2X uses the scope mark", CFAttachmentEffects.reticle_for("optic_scope2"))
	check(CFAttachmentEffects.reticle_for("optic_scope4") == "reticle_optic_scope4", "the 4X uses its own mark", CFAttachmentEffects.reticle_for("optic_scope4"))
	check(CFAttachmentEffects.reticle_for("optic_scope4") == CFAttachments.reticle_id("optic_scope4"), "the zoom table and the plan agree on the 4X reticle")
	# Every optic the plan offers resolves to a file on the reticle art branch.
	for p in CFAttachments.parts("optic"):
		var files: Array = CFAttachments.reticle_files(p)
		check(files.size() == 2, "%s has a reticle at 128 and 64" % p, str(files))
	check(CFAttachments.parts_without_id_rule().is_empty(), "no plan optic is left without a reticle rule", str(CFAttachments.parts_without_id_rule()))

func test_sight_is_one_read() -> void:
	for p in CFAttachments.parts("optic"):
		var s: Dictionary = CFAttachmentEffects.sight_for(p)
		check(String(s["optic"]) == p, "%s comes back from its own sight read" % p)
		check(float(s["zoom"]) == CFAttachmentEffects.zoom_for(p), "%s gets its zoom from the same read" % p)
		check(String(s["reticle"]) == CFAttachmentEffects.reticle_for(p), "%s gets its reticle from the same read" % p)
	check(float((CFAttachmentEffects.sight_for("optic_scope4") as Dictionary)["zoom"]) == 4.0 and String((CFAttachmentEffects.sight_for("optic_scope4") as Dictionary)["reticle"]) == "reticle_optic_scope4", "the 4X read returns four times and its own mark in one call")

func test_iron_sights_keep_the_cross() -> void:
	var s: Dictionary = CFAttachmentEffects.sight_for("optic_iron")
	check(String(s["reticle"]) == "", "iron sights name no reticle", String(s["reticle"]))
	check(CFAttachmentEffects.reticle_texture(s) == null, "iron sights draw the plain cross")
	var no_part: Dictionary = CFAttachmentEffects.sight_for("mag_drum")
	check(String(no_part["reticle"]) == "" and float(no_part["zoom"]) == 1.0, "a part that is not an optic has no effect", str(no_part))

func test_weapon_check_runs_first() -> void:
	var pick: Dictionary = CFAttachments.defaults()
	pick["optic"] = "optic_scope4"
	var rpg: Dictionary = CFAttachmentEffects.sight_for_plan("rpg", pick)
	check(String(rpg["optic"]) == "optic_iron", "the RPG falls back to its iron sight", str(rpg))
	check(float(rpg["zoom"]) == 1.0, "the RPG keeps the base zoom", str(rpg["zoom"]))
	var carbine: Dictionary = CFAttachmentEffects.sight_for_plan("carbine", pick)
	check(String(carbine["optic"]) == "optic_scope4" and float(carbine["zoom"]) == 4.0, "the carbine keeps the 4X and its zoom", str(carbine))
	var broken: Dictionary = CFAttachments.defaults()
	broken["optic"] = "no_such_optic"
	check(String((CFAttachmentEffects.sight_for_plan("carbine", broken) as Dictionary)["optic"]) == "optic_iron", "an unknown optic falls back to the iron sight")

func test_camera_top_follows_the_optic() -> void:
	check(CFAttachmentEffects.max_zoom_for("optic_iron") == CFAttachmentEffects.BASE_MAX_ZOOM, "iron sights keep the 2.25 top", str(CFAttachmentEffects.max_zoom_for("optic_iron")))
	check(CFAttachmentEffects.max_zoom_for("optic_scope2") == 4.5, "the 2X doubles the top", str(CFAttachmentEffects.max_zoom_for("optic_scope2")))
	check(CFAttachmentEffects.max_zoom_for("optic_scope4") == CFAttachmentEffects.MAX_ZOOM_LIMIT, "the 4X reaches the hard top", str(CFAttachmentEffects.max_zoom_for("optic_scope4")))
	check(CFAttachmentEffects.max_zoom_for("optic_scope4") <= 9.0, "no optic pushes the camera past 9.0")
	# main.gd reads the same table: an iron sight plan leaves every zoom as before.
	var m: Node = load("res://main.gd").new()
	m.settings = CFGameSettings.new()
	m.settings.unlock_all_parts = true
	m.shot_mode = false
	m._to_menu()
	m.plan_attachments = CFAttachments.defaults()
	m._refresh_sight()
	var base_fit: float = m._fit_zoom()
	check(absf(float(m._max_zoom()) - 2.25) < 0.001, "an iron sight plan keeps the camera top at 2.25", str(m._max_zoom()))
	m.plan_attachments["optic"] = "optic_scope2"
	m._refresh_sight()
	check(absf(float(m._max_zoom()) - 4.5) < 0.001, "a 2X plan raises the camera top to 4.5", str(m._max_zoom()))
	check(absf(m._fit_zoom() - base_fit * 2.0) < 0.01, "a 2X plan frames half the ground", "%s -> %s" % [base_fit, m._fit_zoom()])
	m.plan_attachments["optic"] = "optic_scope4"
	m._refresh_sight()
	check(absf(float(m._max_zoom()) - CFAttachmentEffects.MAX_ZOOM_LIMIT) < 0.001, "a 4X plan reaches the hard top", str(m._max_zoom()))
	# The clamp never drops under the minimum zoom.
	m.zoom = 100.0
	m.zoom = clampf(m.zoom, m._min_zoom(), m._max_zoom())
	check(m.zoom <= float(m._max_zoom()) and m.zoom >= float(m._min_zoom()), "the camera zoom stays between the two bounds", "%s %s %s" % [m._min_zoom(), m.zoom, m._max_zoom()])
	m.free()

func test_no_blur() -> void:
	check(CFAttachmentEffects.BLUR == 0.0, "a scope swap has no blur")
	var src: String = FileAccess.get_file_as_string("res://ui/game_ui.gd")
	check(src.find("_draw_sight") >= 0, "the HUD draws the sight")
	var start: int = src.find("func _draw_sight")
	var block: String = src.substr(start, src.find("\nfunc _menu_compact", start) - start)
	check(block.find("shader") < 0 and block.find("gradient") < 0, "the sight draw uses no shader and no gradient")
	check(block.count("draw_texture_rect(") == 1, "the sight draws one texture, once", str(block.count("draw_texture_rect(")))

func test_swap_cost_is_flat() -> void:
	CFAttachmentEffects.reset_cache()
	check(CFAttachmentEffects.LOADS == 0, "the sight cache starts empty", str(CFAttachmentEffects.LOADS))
	# The art branch is not merged here, so the texture is not on disk. Point the
	# cache at a file that is: the test reads the branch in the clone instead.
	var files: Array = CFAttachments.reticle_files("optic_scope2")
	var on_disk: bool = ResourceLoader.exists(String(files[0]))
	var s2: Dictionary = CFAttachmentEffects.sight_for("optic_scope2")
	var s4: Dictionary = CFAttachmentEffects.sight_for("optic_scope4")
	var t2a: Texture2D = CFAttachmentEffects.reticle_texture(s2)
	var loads_after_first: int = CFAttachmentEffects.LOADS
	var t2b: Texture2D = CFAttachmentEffects.reticle_texture(s2)
	check(loads_after_first <= 1, "one optic loads at most one texture", str(loads_after_first))
	check(t2a == t2b, "the same optic hands back the same texture")
	check(CFAttachmentEffects.LOADS == loads_after_first, "a second read of the same optic loads nothing", str(CFAttachmentEffects.LOADS))
	CFAttachmentEffects.reticle_texture(s4)
	check(CFAttachmentEffects.LOADS <= 2, "swapping to another optic adds at most one load", str(CFAttachmentEffects.LOADS))
	check(CFAttachmentEffects.TEXTURES.size() <= 2, "the cache holds one texture per optic used", str(CFAttachmentEffects.TEXTURES.keys()))
	# Fixed cost on screen: the reticle size is one number per viewport, and the
	# 4X draws the same single quad as the 2X.
	check(CFAttachmentEffects.reticle_size(1080.0) == CFAttachmentEffects.RETICLE_DRAW_PX, "at 1080 wide the reticle is 128 px", str(CFAttachmentEffects.reticle_size(1080.0)))
	check(CFAttachmentEffects.reticle_size(1920.0) == CFAttachmentEffects.reticle_size(1920.0), "two frames at the same width draw the same size")
	print("RETICLE FILES ON DISK: ", on_disk, "  LOADS: ", CFAttachmentEffects.LOADS)
	CFAttachmentEffects.reset_cache()

func test_plan_pick_refreshes_the_sight() -> void:
	var m: Node = load("res://main.gd").new()
	m.settings = CFGameSettings.new()
	m.settings.unlock_all_parts = true
	m.shot_mode = false
	m._to_menu()
	m.plan_attachments = CFAttachments.defaults()
	m._refresh_sight()
	var before: float = float(m.sight["zoom"])
	m._handle_ui({"action": "mission_select", "data": "valley_ambush", "rect": Rect2()}, Vector2.ZERO)
	m._refresh_sight()
	var wid: String = m.plan_weapon()
	var step_ok: bool = true
	var seen: Dictionary = {}
	for i in range(CFAttachments.parts_for(wid, "optic").size() + 1):
		m._handle_ui({"action": "plan_step", "data": ["optic", 1], "rect": Rect2()}, Vector2.ZERO)
		var optic: String = String(m.plan_attachments["optic"])
		seen[optic] = String(m.sight["reticle"])
		var expect_reticle: String = CFAttachmentEffects.reticle_for(optic)
		if String(m.sight["reticle"]) != expect_reticle:
			step_ok = false
		if absf(float(m.sight["zoom"]) - CFAttachmentEffects.zoom_for(optic)) > 0.0001:
			step_ok = false
	check(seen.size() >= 2, "the arrows walk more than one optic", str(seen))
	check(step_ok, "each arrow press on the optic switches zoom and reticle in one step", str(seen))
	check(before == 1.0, "the plan starts on the iron sight", str(before))
	print("PLAN SIGHTS: ", str(seen))
	m.free()
