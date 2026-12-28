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
	test_faction_mark_report()
	test_rocket_fx_hooks()
	test_wounded_aid_hooks()
	test_special_squads_hooks()
	test_civ_hooks()
	test_hud_art_hooks()
	test_budget_art_hooks()
	test_attach_art_hooks()
	test_brief_art_hooks()
	test_debrief_art_hooks()
	test_fail_plate_layout()
	test_fail_plate_drawn_path()
	test_fail_plate_art_path()
	test_safe_plate_names()
	test_safe_plate_rules()
	test_safe_plate_drawn_path()
	test_safe_plate_art_path()
	test_safe_plate_hidden()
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
	check(CFArtHooks.is_squad_mark("special_forces") and not CFArtHooks.is_squad_mark("rifle_squad"), "the two special squads carry a mark and a plain squad does not")
	check(CFArtHooks.is_squad_mark("rifle", CF.Team.US) and CFArtHooks.is_squad_mark("rifle", CF.Team.INS), "both sides carry a rifle mark key")
	check(CFArtHooks.SQUAD_MARK_ART.has("us_at") and CFArtHooks.SQUAD_MARK_ART.has("ins_heavy") and CFArtHooks.SQUAD_MARK_ART.has("mrap"), "the at, heavy and mrap marks are in the same table")
	check(CFArtHooks.SQUAD_MARK_ART["mrap"][0] == "res://art/cfsquadsheet/marks/mrap_48.png", "the mrap mark tries the 48 file at 1.0x")
	check(CFArtHooks.SQUAD_MARK_ART["mrap"][1] == "res://art/cfsquadsheet/marks/mrap_72.png", "the mrap mark carries the 72 file for 1.5x")
	# The accepted badges are their own named hook: 48 first, then 72, both cut
	# from the 512 master so neither is ever upscaled.
	for id in ["special_forces", "suicide_bomber"]:
		check(CFArtHooks.SQUAD_BADGE_ART.has(id), "the %s badge is a named hook" % id)
		check(String(CFArtHooks.SQUAD_BADGE_ART[id][0]) == "res://art/cfsquadbadges/" + id + "_48.png", "the %s badge tries its 48 file first" % id, String(CFArtHooks.SQUAD_BADGE_ART[id][0]))
		check(String(CFArtHooks.SQUAD_BADGE_ART[id][1]) == "res://art/cfsquadbadges/" + id + "_72.png", "the %s badge carries its 72 file for 1.5x" % id, String(CFArtHooks.SQUAD_BADGE_ART[id][1]))
	check(CFArtHooks.has_squad_badge("special_forces") and CFArtHooks.has_squad_badge("suicide_bomber"), "both special squads read a badge")
	check(not CFArtHooks.has_squad_badge("mrap") and not CFArtHooks.has_squad_badge("rifle", CF.Team.US), "a slot squad reads no badge")
	var report: Array = CFArtHooks.hook_report()
	check(report.size() == 167, "the report lists both plates, the chip mark, the eighteen squad marks, the two squad badges, the seventeen faction marks, the seven rocket fx sheets, the seven wounded aid sheets, the seven special squad sheets, the seven civilian sheets, the seven status icons, the five order icons, the four fight effects, the fifteen budget strips, the three budget icons, the twenty seven attachment sheets, the nineteen briefing sheets and the nineteen debrief sheets", str(report.size()))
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

# --- rocket fx: the trail, backblast, arming and impact sheets --------------

func test_rocket_fx_hooks() -> void:
	check(CFArtHooks.ROCKET_FX_ART.size() == 7, "seven rocket fx sheets are named hooks", str(CFArtHooks.ROCKET_FX_ART.size()))
	for id in ["rocket_smoke_trail", "rocket_steer_trail", "rocket_backblast", "rocket_arming_flash", "rocket_impact_small", "rocket_impact_medium", "rocket_impact_wall"]:
		check(CFArtHooks.is_rocket_fx(id), "the rocket fx hook exists: " + id)
		check(String(CFArtHooks.rocket_fx_paths(id)[0]) == "res://art/fx/" + id + ".png", "the rocket fx hook names its sheet: " + id)
		check(CFArtHooks.load_rocket_fx(id) != null, "the rocket fx sheet loads: " + id)
	check(CFArtHooks.rocket_trail_for(true) == "rocket_steer_trail" and CFArtHooks.rocket_trail_for(false) == "rocket_smoke_trail", "a guided missile gets the steering trail, a rocket the thin one")
	check(CFArtHooks.rocket_impact_for("wall") == "rocket_impact_wall" and CFArtHooks.rocket_impact_for("vehicle") == "rocket_impact_medium" and CFArtHooks.rocket_impact_for("ground") == "rocket_impact_small", "the impact mark follows what the rocket hit")
	var row: Dictionary = CFArt.fx_frame("rocket_smoke_trail", 5)
	check(not row.is_empty() and int(row.get("fps", 0)) == 24, "the smoke trail sheet reads six frames at 24 fps")
	var bb: Dictionary = CFArt.fx_frame("rocket_backblast", 3)
	check(not bb.is_empty(), "the backblast reads its fourth frame")
	check(CFArt.fx_frame("rocket_backblast", 9).is_empty() == false, "a frame past the end clamps to the last backblast frame")

# --- wounded and aid: downed, crawl, buddy aid, marker, decals --------------

func test_wounded_aid_hooks() -> void:
	check(CFArtHooks.WOUNDED_AID_ART.size() == 7, "seven wounded and aid sheets are named hooks", str(CFArtHooks.WOUNDED_AID_ART.size()))
	for id in ["wounded_downed", "wounded_crawl", "wounded_buddy_aid", "aid_marker", "blood_decal_small", "blood_decal_medium", "blood_decal_large"]:
		check(CFArtHooks.is_wounded_aid(id), "the wounded aid hook exists: " + id)
		check(String(CFArtHooks.wounded_aid_paths(id)[0]) == "res://art/wounded/" + id + ".png", "the wounded aid hook names its sheet: " + id)
		check(CFArtHooks.load_wounded_aid(id) != null, "the wounded aid sheet loads: " + id)
	check(not CFArtHooks.is_wounded_aid("rocket_impact_small"), "a rocket sheet is not a wounded aid sheet")
	# Frame counts, as the manifest reads them.
	var downed: Dictionary = CFArt.fx_frame("wounded_downed", 1)
	check(not downed.is_empty(), "the downed sheet reads its second breathing frame")
	check(CFArt.fx_frame("wounded_downed", 2).get("region") == downed.get("region"), "a frame past the end clamps to the last downed frame")
	check(int(downed["cell"].x) == 96 and int(downed["cell"].y) == 96, "the downed cell is the soldier cell 96x96", str(downed.get("cell")))
	check(downed["anchor"] == Vector2(48, 72), "the downed ground point is (48, 72)", str(downed.get("anchor")))
	var crawl: Dictionary = CFArt.fx_frame("wounded_crawl", 3)
	check(not crawl.is_empty(), "the crawl sheet reads its fourth frame")
	check(int(crawl["region"].position.x) == 288, "the fourth crawl frame starts at column 3", str(crawl.get("region")))
	var aid: Dictionary = CFArt.fx_frame("wounded_buddy_aid", 2)
	check(not aid.is_empty(), "the buddy aid sheet reads its third frame")
	check(int(aid["cell"].x) == 192, "the buddy aid cell holds both men at 192 wide", str(aid.get("cell")))
	check(aid["anchor"] == Vector2(144, 72), "the buddy aid ground point is the wounded man's", str(aid.get("anchor")))
	var marker: Dictionary = CFArt.fx_frame("aid_marker", 1)
	check(not marker.is_empty(), "the aid marker reads its second frame")
	check(int(marker["cell"].x) == 24, "the aid marker cell is small at 24 px", str(marker.get("cell")))
	# Decals: one frame each, chosen by size.
	check(CFArtHooks.blood_decal_for("large") == "blood_decal_large", "a big mark takes the large decal")
	check(CFArtHooks.blood_decal_for("medium") == "blood_decal_medium", "a mid mark takes the medium decal")
	check(CFArtHooks.blood_decal_for("small") == "blood_decal_small", "a small mark takes the small decal")
	check(CFArtHooks.blood_decal_for("huge") == "blood_decal_small", "an unknown size falls to the small decal")
	var decal: Dictionary = CFArt.fx_frame("blood_decal_large", 0)
	check(not decal.is_empty() and int(decal["cell"].x) == 64, "the large decal is 64 wide", str(decal.get("cell")))
	# Placement: the marker sits above the man, never on him.
	var ground: Vector2 = Vector2(640, 400)
	var rect: Rect2 = CFArtHooks.aid_marker_rect(ground, 1.0)
	check(rect.size == Vector2(24, 24), "the marker draws at 24 art px at zoom 1", str(rect.size))
	check(rect.end.y == ground.y - CFArtHooks.AID_MARKER_LIFT, "the marker tip sits the lift above the man", str(rect.end.y))
	check(is_equal_approx(rect.position.x + rect.size.x * 0.5, ground.x), "the marker is centred on the man")
	var big: Rect2 = CFArtHooks.aid_marker_rect(ground, 3.0)
	check(big.size == Vector2(72, 72) and big.end.y == ground.y - CFArtHooks.AID_MARKER_LIFT * 3.0, "the marker scales with the zoom and keeps its lift", str(big))
	check(CFArtHooks.load_wounded_aid("wounded_downed") != null, "the downed sheet is on this branch for the fallback probe")

# --- special squads: rifleman, leader, bomber, burst, scorch, two icons -----

func test_special_squads_hooks() -> void:
	check(CFArtHooks.SPECIAL_SQUADS_ART.size() == 7, "seven special squad sheets are named hooks", str(CFArtHooks.SPECIAL_SQUADS_ART.size()))
	for id in ["sf_rifleman", "sf_squad_leader", "rebel_bomber", "bomber_detonation", "bomber_scorch", "icon_special_forces", "icon_suicide_bomber"]:
		check(CFArtHooks.is_special_squad_art(id), "the special squad hook exists: " + id)
		check(String(CFArtHooks.special_squad_paths(id)[0]) == "res://art/special/" + id + ".png", "the special squad hook names its sheet: " + id)
		check(CFArtHooks.load_special_squad_art(id) != null, "the special squad sheet loads: " + id)
	check(not CFArtHooks.is_special_squad_art("wounded_downed"), "a wounded sheet is not a special squad sheet")
	check(CFArtHooks.special_squad_paths("nope").is_empty(), "an unknown special squad name has no paths")
	# Units: idle at 0, four walk frames from 1, the bomber's beat on frame 5.
	check(CFArtHooks.SPECIAL_SQUADS_WALK_FIRST == 1, "the walk starts on frame 1 in every unit sheet")
	var walk4: Dictionary = CFArt.fx_frame("sf_rifleman", 4)
	check(not walk4.is_empty(), "the rifleman reads its fourth walk frame")
	check(int(walk4["region"].position.x) == 384, "the fourth walk frame starts at column 4 (idle takes column 0)", str(walk4.get("region")))
	check(walk4["anchor"] == Vector2(48, 72), "the rifleman's ground point is (48, 72)", str(walk4.get("anchor")))
	check(CFArt.fx_frame("sf_rifleman", 5).get("region") == walk4.get("region"), "a frame past the end clamps to the last walk frame")
	var lead: Dictionary = CFArt.fx_frame("sf_squad_leader", 0)
	check(not lead.is_empty() and int(lead["cell"].x) == 96, "the squad leader keeps the soldier cell", str(lead.get("cell")))
	var beat: Dictionary = CFArt.fx_frame("rebel_bomber", CFArtHooks.BOMBER_DETONATE_FRAME)
	check(not beat.is_empty(), "the bomber reads the detonator beat")
	check(CFArtHooks.BOMBER_DETONATE_FRAME == 5, "the detonator beat is the last of the bomber's six frames")
	check(int(beat["region"].position.x) == 480, "the detonator beat starts at column 5", str(beat.get("region")))
	var walker: Dictionary = CFArt.fx_frame("rebel_bomber", 2)
	check(not walker.is_empty() and walker["anchor"] == Vector2(48, 72), "the bomber walks on the same ground point", str(walker.get("anchor")))
	# The burst and the mark it leaves.
	check(CFArtHooks.DETONATION_FPS == 14.0, "the burst plays at 14 frames a second")
	var blast: Dictionary = CFArt.fx_frame("bomber_detonation", 1)
	check(not blast.is_empty() and int(blast["cell"].x) == 96, "the detonation cell is 96x96", str(blast.get("cell")))
	check(int(blast["region"].position.x) == 96, "the second burst frame starts at column 1", str(blast.get("region")))
	check(CFArt.fx_frame("bomber_detonation", 7).get("region") == CFArt.fx_frame("bomber_detonation", 2).get("region"), "a frame past the end clamps to the smoke")
	var mark: Dictionary = CFArt.fx_frame("bomber_scorch", 0)
	check(not mark.is_empty() and int(mark["cell"].x) == 56 and int(mark["cell"].y) == 40, "the scorch decal is 56x40", str(mark.get("cell")))
	check(CFArtHooks.SCORCH_ANCHOR == Vector2(28, 20), "the scorch mark centres on its cell")
	check(String(CFArtHooks.bomber_scorch_path()) == "res://art/special/bomber_scorch.png", "the scorch hook names the sheet", CFArtHooks.bomber_scorch_path())
	# Picker icons: 32x32, one per special squad, none for a plain squad.
	for id in ["icon_special_forces", "icon_suicide_bomber"]:
		var icon: Dictionary = CFArt.fx_frame(id, 0)
		check(not icon.is_empty() and int(icon["cell"].x) == 32 and int(icon["cell"].y) == 32, "the picker icon is 32x32: " + id)
	check(CFArtHooks.squad_picker_icon("special_forces") == "icon_special_forces", "the special forces squad takes its icon")
	check(CFArtHooks.squad_picker_icon("suicide_bomber") == "icon_suicide_bomber", "the suicide bomber takes its icon")
	check(CFArtHooks.squad_picker_icon("rifle_squad") == "", "a plain squad keeps its plain plate")

# --- civilians: three standers, the runaway, the person down, two icons -----

func test_civ_hooks() -> void:
	check(CFArtHooks.CIV_ART.size() == 7, "seven civilian sheets are named hooks", str(CFArtHooks.CIV_ART.size()))
	for id in ["civ_man", "civ_woman", "civ_elder", "civ_flee", "civ_down", "icon_civ_safe", "icon_civ_lost"]:
		check(CFArtHooks.is_civ_art(id), "the civilian hook exists: " + id)
		check(String(CFArtHooks.civ_paths(id)[0]) == "res://art/civilian/" + id + ".png", "the civilian hook names its sheet: " + id)
		check(CFArtHooks.load_civ_art(id) != null, "the civilian sheet loads: " + id)
	check(not CFArtHooks.is_civ_art("sf_rifleman"), "a special squad sheet is not a civilian sheet")
	check(CFArtHooks.civ_paths("nope").is_empty(), "an unknown civilian name has no paths")
	check(CFArtHooks.CIV_CELL.size() == 7, "every civilian sheet has a cell", str(CFArtHooks.CIV_CELL.size()))
	# The three standing sheets: idle at 0, walk from 1, hands up on the last.
	check(CFArtHooks.CIV_WALK_FIRST == 1, "the civilian walk starts on frame 1")
	for id in ["civ_man", "civ_woman"]:
		var walk4: Dictionary = CFArt.fx_frame(id, 4)
		check(not walk4.is_empty(), "the fourth walk frame reads: " + id)
		check(int(walk4["region"].position.x) == 384, "the fourth walk frame starts at column 4: " + id, str(walk4.get("region")))
		check(walk4["anchor"] == Vector2(48, 72), "the ground point is (48, 72): " + id, str(walk4.get("anchor")))
		var up: Dictionary = CFArt.fx_frame(id, 5)
		check(not up.is_empty() and int(up["region"].position.x) == 480, "the hands up pose is the sixth frame: " + id, str(up.get("region")))
		check(CFArt.fx_frame(id, 9).get("region") == up.get("region"), "a frame past the end clamps to the hands up pose: " + id)
		var cell: Vector2 = CFArtHooks.CIV_CELL[id]
		check(cell == Vector2(96, 96), "the standing cell is 96x96: " + id, str(cell))
	var elder: Dictionary = CFArt.fx_frame("civ_elder", 3)
	check(not elder.is_empty() and int(elder["region"].position.x) == 288, "the elder walks three frames, so frame 3 is the last step", str(elder.get("region")))
	check(int(CFArt.fx_frame("civ_elder", 4).get("region", Rect2()).position.x) == 384, "the elder's hands up pose sits on frame 4")
	# The flight.
	check(CFArtHooks.CIV_FLEE_FRAMES == 6, "the flight is six frames")
	check(not CFArt.fx_frame("civ_flee", 5).is_empty(), "the last flight frame reads")
	check(int(CFArt.fx_frame("civ_flee", 5)["region"].position.x) == 480, "the last flight frame starts at column 5")
	check(CFArt.fx_frame("civ_flee", 0)["anchor"] == Vector2(48, 72), "the runaway keeps the ground point", str(CFArt.fx_frame("civ_flee", 0)["anchor"]))
	# Down, no gore.
	check(CFArtHooks.CIV_DOWN_FRAMES == 3, "a person down is three frames")
	check(int(CFArt.fx_frame("civ_down", 2)["region"].position.x) == 192, "the still frame starts at column 2")
	# Icons.
	for id in ["icon_civ_safe", "icon_civ_lost"]:
		check(CFArtHooks.CIV_CELL[id] == Vector2(32, 32), "the state icon is 32x32: " + id, str(CFArtHooks.CIV_CELL[id]))
		var icon: Dictionary = CFArt.fx_frame(id, 0)
		check(not icon.is_empty() and int(icon["cell"].x) == 32, "the state icon reads: " + id, str(icon.get("cell")))
	check(CFArtHooks.civ_icon("safe") == "icon_civ_safe", "a safe civilian takes the safe icon")
	check(CFArtHooks.civ_icon("lost") == "icon_civ_lost", "a lost civilian takes the lost icon")
	check(CFArtHooks.civ_icon("unknown") == "", "an unknown state keeps the plain plate")

# --- hook 8: the HUD status, order and fight effect art ---------------------

func test_hud_art_hooks() -> void:
	check(CFArtHooks.STATUS_ART.size() == 7, "seven squad status icons are named hooks", str(CFArtHooks.STATUS_ART.size()))
	check(CFArtHooks.ORDER_ART.size() == 5, "five order icons are named hooks", str(CFArtHooks.ORDER_ART.size()))
	check(CFArtHooks.FX_ART.size() == 4, "four fight effects are named hooks", str(CFArtHooks.FX_ART.size()))
	for id in ["status_ok", "status_pinned", "status_suppressed", "status_wounded", "status_no_ammo", "status_broken", "status_elite"]:
		check(CFArtHooks.is_status_art(id), "the status hook exists: " + id)
		check(String(CFArtHooks.status_paths(id)[0]) == "res://art/hud/" + id + ".png", "the status hook names its icon: " + id)
		var tex: Texture2D = CFArtHooks.load_hud_art(id)
		check(tex != null, "the status icon loads: " + id)
		if tex != null:
			check(tex.get_width() == 32 and tex.get_height() == 32, "the status icon is 32x32: " + id, str(tex.get_size()))
		else:
			check(false, "the status icon is 32x32: " + id, "no texture")
	check(not CFArtHooks.is_status_art("order_hold"), "an order icon is not a status icon")
	check(CFArtHooks.status_paths("nope").is_empty(), "an unknown status name has no paths")
	for id in ["order_hold", "order_move", "order_fire", "order_ambush", "order_mount"]:
		check(CFArtHooks.is_order_art(id), "the order hook exists: " + id)
		check(String(CFArtHooks.order_paths(id)[0]) == "res://art/hud/" + id + ".png", "the order hook names its icon: " + id)
		var otex: Texture2D = CFArtHooks.load_hud_art(id)
		check(otex != null and otex.get_width() == 32 and otex.get_height() == 32, "the order icon is 32x32: " + id, str(otex.get_size()) if otex != null else "no texture")
	check(not CFArtHooks.is_order_art("status_ok"), "a status icon is not an order icon")
	check(CFArtHooks.order_paths("nope").is_empty(), "an unknown order name has no paths")
	# The state and order names map onto the icon names.
	check(CFArtHooks.status_icon("ok") == "status_ok", "the ok state takes the ok icon")
	check(CFArtHooks.status_icon("no_ammo") == "status_no_ammo", "the no ammo state takes the no ammo icon")
	check(CFArtHooks.status_icon("elite") == "status_elite", "the elite state takes the elite icon")
	check(CFArtHooks.status_icon("unknown") == "", "an unknown state keeps the plain plate")
	check(CFArtHooks.order_icon("hold") == "order_hold", "the hold order takes the hold icon")
	check(CFArtHooks.order_icon("mount") == "order_mount", "the mount order takes the mount icon")
	check(CFArtHooks.order_icon("unknown") == "", "an unknown order keeps the plain plate")
	# The fight effects: cell, frame count and the frame each one reads.
	check(CFArtHooks.FX_CELL.size() == 4 and CFArtHooks.FX_FRAMES.size() == 4, "every fight effect has a cell and a frame count", str(CFArtHooks.FX_CELL.size()) + "/" + str(CFArtHooks.FX_FRAMES.size()))
	check(CFArtHooks.FX_CELL["hit_dust"] == Vector2(96, 96), "the hit dust cell is 96x96", str(CFArtHooks.FX_CELL["hit_dust"]))
	check(CFArtHooks.FX_CELL["ground_scorch"] == Vector2(56, 40), "the scorch mark is 56x40", str(CFArtHooks.FX_CELL["ground_scorch"]))
	check(CFArtHooks.FX_CELL["tracers"] == Vector2(96, 96), "the tracer cell is 96x96", str(CFArtHooks.FX_CELL["tracers"]))
	check(CFArtHooks.FX_FRAMES["hit_dust"] == 4, "the hit dust is four frames")
	check(CFArtHooks.FX_FRAMES["blast_smoke"] == 4, "the blast smoke is four frames")
	check(CFArtHooks.FX_FRAMES["tracers"] == 3, "the tracer streak is three frames")
	check(CFArtHooks.FX_FRAMES["ground_scorch"] == 1, "the scorch is a single still mark")
	check(is_equal_approx(CFArtHooks.FX_FPS, 12.0), "the fight effects play at 12 fps")
	check(is_equal_approx(CFArtHooks.TRACER_FPS, 18.0), "the tracer streak plays at 18 fps")
	for id in ["hit_dust", "blast_smoke", "ground_scorch", "tracers"]:
		check(CFArtHooks.is_fx_art(id), "the fight effect hook exists: " + id)
		check(String(CFArtHooks.fx_paths(id)[0]) == "res://art/hud/" + id + ".png", "the fight effect hook names its sheet: " + id)
		check(CFArtHooks.load_hud_art(id) != null, "the fight effect loads: " + id)
	check(CFArtHooks.load_hud_art("nope") == null, "an unknown name loads nothing")
	var last_dust: Dictionary = CFArt.fx_frame("hit_dust", 3)
	check(not last_dust.is_empty() and int(last_dust["region"].position.x) == 288, "the last hit dust frame starts at column 3", str(last_dust.get("region")))
	var last_tracer: Dictionary = CFArt.fx_frame("tracers", 2)
	check(not last_tracer.is_empty() and int(last_tracer["region"].position.x) == 192, "the last tracer frame starts at column 2", str(last_tracer.get("region")))
	var scorch: Dictionary = CFArt.fx_frame("ground_scorch", 0)
	check(not scorch.is_empty() and int(scorch["cell"].x) == 56 and int(scorch["cell"].y) == 40, "the scorch mark reads as one 56x40 cell", str(scorch.get("cell")))

# --- hook 9: the point budget strip and picker icons -----------------------

func test_budget_art_hooks() -> void:
	check(CFArtHooks.BUDGET_ART.size() == 18, "fifteen budget strips and three budget icons are named hooks", str(CFArtHooks.BUDGET_ART.size()))
	check(CFArtHooks.BUDGET_STRIP_WIDTHS == [96, 144, 192], "the strip comes in three widths", str(CFArtHooks.BUDGET_STRIP_WIDTHS))
	check(CFArtHooks.BUDGET_STRIP_H == 32, "the strip is 32 tall")
	check(CFArtHooks.BUDGET_BAR_MARGIN == 4 and CFArtHooks.BUDGET_BAR_H == 10, "the bar keeps a 4 px margin and is 10 px tall")
	for w in [96, 144, 192]:
		for state in ["empty", "ok", "near", "full", "over"]:
			var id: String = "strip_%d_%s" % [w, state]
			check(CFArtHooks.is_budget_art(id), "the budget hook exists: " + id)
			check(String(CFArtHooks.budget_paths(id)[0]) == "res://art/budget/" + id + ".png", "the budget hook names its sheet: " + id)
			var tex: Texture2D = CFArtHooks.load_budget_art(id)
			check(tex != null, "the budget strip loads: " + id)
			if tex != null:
				check(tex.get_width() == w and tex.get_height() == 32, "the strip is %d x 32: " % w + id, str(tex.get_size()))
			else:
				check(false, "the strip is %d x 32: " % w + id, "no texture")
	for id in ["budget_ok", "budget_short", "budget_blocked"]:
		check(CFArtHooks.is_budget_art(id), "the budget icon hook exists: " + id)
		var itex: Texture2D = CFArtHooks.load_budget_art(id)
		check(itex != null and itex.get_width() == 32 and itex.get_height() == 32, "the budget icon is 32x32: " + id, str(itex.get_size()) if itex != null else "no texture")
	check(not CFArtHooks.is_budget_art("status_ok"), "a status icon is not a budget hook")
	check(CFArtHooks.budget_paths("nope").is_empty(), "an unknown budget name has no paths")
	check(CFArtHooks.load_budget_art("nope") == null, "an unknown budget name loads nothing")
	# The five bar states at each width, through budget_bar().
	for w in [96, 144, 192]:
		var empty: Dictionary = CFArtHooks.budget_bar(w, "empty", 0.0)
		check(String(empty["name"]) == "strip_%d_empty" % w, "the empty bar names the empty strip: %d" % w, str(empty.get("name")))
		check(bool(empty["loaded"]), "the empty strip loads at %d" % w)
		check(empty["well"] == Rect2(4, 11, w - 8, 10), "the well sits 4 px in: %d" % w, str(empty.get("well")))
		var ok: Dictionary = CFArtHooks.budget_bar(w, "ok", 0.5)
		check(String(ok["state"]) == "ok" and ok["fill_col"] == CFArtHooks.BUDGET_OK_COL, "the ok bar fills good green: %d" % w, str(ok.get("fill_col")))
		var near: Dictionary = CFArtHooks.budget_bar(w, "near", 0.8)
		check(near["fill_col"] == CFArtHooks.BUDGET_NEAR_COL, "the near bar fills gold: %d" % w, str(near.get("fill_col")))
		var full: Dictionary = CFArtHooks.budget_bar(w, "full", 1.0)
		check(String(full["name"]) == "strip_%d_full" % w and full["fill_col"] == CFArtHooks.BUDGET_NEAR_COL, "the full bar fills gold across: %d" % w, str(full.get("name")))
		check(is_equal_approx(float(full["fill_ratio"]), 1.0), "the full bar fills to 1.0: %d" % w, str(full.get("fill_ratio")))
		var over: Dictionary = CFArtHooks.budget_bar(w, "over", 1.2)
		check(String(over["name"]) == "strip_%d_over" % w and over["fill_col"] == CFArtHooks.BUDGET_OVER_COL, "the over bar fills red: %d" % w, str(over.get("name")))
		check(is_equal_approx(float(over["fill_ratio"]), 1.0), "the over bar clamps its ratio to 1.0: %d" % w, str(over.get("fill_ratio")))
	# An unknown state and an odd width both fall back.
	var odd: Dictionary = CFArtHooks.budget_bar(144, "nope", 0.3)
	check(String(odd["state"]) == "empty" and String(odd["name"]) == "strip_144_empty", "an unknown state takes the empty strip", str(odd.get("name")))
	check(CFArtHooks.budget_strip_width(120) == 96, "a 120 px room takes the 96 px strip", str(CFArtHooks.budget_strip_width(120)))
	check(CFArtHooks.budget_strip_width(150) == 144, "a 150 px room takes the 144 px strip", str(CFArtHooks.budget_strip_width(150)))
	check(CFArtHooks.budget_strip_width(400) == 192, "a wide room takes the 192 px strip", str(CFArtHooks.budget_strip_width(400)))
	# The state rules: 0 empty, under 0.6 ok, 0.6 to 0.99 near, exactly full, over.
	check(CFArtHooks.budget_state(0, 24) == "empty", "no spend is the empty state")
	check(CFArtHooks.budget_state(12, 24) == "ok", "12 of 24 is ok")
	check(CFArtHooks.budget_state(15, 24) == "near", "15 of 24 is near")
	check(CFArtHooks.budget_state(23, 24) == "near", "23 of 24 is near")
	check(CFArtHooks.budget_state(24, 24) == "full", "24 of 24 is full")
	check(CFArtHooks.budget_state(27, 24) == "over", "27 of 24 is over")
	# The three icons answer for a spend.
	check(CFArtHooks.budget_icon("ok") == "budget_ok", "a fitting spend takes the ok icon")
	check(CFArtHooks.budget_icon("over") == "budget_short", "an over spend takes the short icon")
	check(CFArtHooks.budget_icon("blocked") == "budget_blocked", "an unpayable slot takes the blocked icon")
	check(CFArtHooks.budget_icon("nope") == "", "an unknown state keeps the plain plate")

# --- hook 10: the attachment icons, slot frames and effect marks ------------

func test_attach_art_hooks() -> void:
	check(CFArtHooks.ATTACH_ART.size() == 27, "ten icons at two sizes, four frames and three marks are named hooks", str(CFArtHooks.ATTACH_ART.size()))
	check(CFArtHooks.ATTACH_SIZES == [16, 32], "the icons come in 16 and 32", str(CFArtHooks.ATTACH_SIZES))
	check(CFArtHooks.ATTACH_FRAME_WIDTHS == [96, 128], "the frames come in 96 and 128 wide", str(CFArtHooks.ATTACH_FRAME_WIDTHS))
	check(CFArtHooks.ATTACH_FRAME_H == 32, "the frames are 32 tall")
	for slot in ["scope", "gear"]:
		var names: Array = ["iron", "acog", "thermal", "none"] if slot == "scope" else ["sling", "laser", "suppressor", "bipod", "mount", "none"]
		for name in names:
			for size in [16, 32]:
				var id: String = "%s_%s_%d" % [slot, name, size]
				check(CFArtHooks.is_attach_art(id), "the attachment hook exists: " + id)
				check(String(CFArtHooks.attach_paths(id)[0]) == "res://art/attach/" + id + ".png", "the attachment hook names its sheet: " + id)
				var tex: Texture2D = CFArtHooks.load_attach_art(id)
				check(tex != null, "the attachment icon loads: " + id)
				if tex != null:
					check(tex.get_width() == size and tex.get_height() == size, "the icon is %d x %d: " % [size, size] + id, str(tex.get_size()))
				else:
					check(false, "the icon is %d x %d: " % [size, size] + id, "no texture")
				check(CFArtHooks.attach_icon(slot, name, size) == id, "the icon name resolves: " + id, String(CFArtHooks.attach_icon(slot, name, size)))
	# fallbacks
	check(CFArtHooks.attach_icon("scope", "nope", 32) == "scope_none_32", "an unknown scope falls to the none icon", String(CFArtHooks.attach_icon("scope", "nope", 32)))
	check(CFArtHooks.attach_icon("gear", "nope", 16) == "gear_none_16", "an unknown gear falls to the none icon", String(CFArtHooks.attach_icon("gear", "nope", 16)))
	check(CFArtHooks.attach_icon("nope", "acog", 32) == "gear_acog_32" or CFArtHooks.attach_icon("nope", "acog", 32) == "gear_none_32", "an unknown slot takes the gear slot", String(CFArtHooks.attach_icon("nope", "acog", 32)))
	check(CFArtHooks.attach_icon("scope", "acog", 20) == "scope_acog_16", "a size under 24 takes the 16 icon", String(CFArtHooks.attach_icon("scope", "acog", 20)))
	check(CFArtHooks.attach_icon("scope", "acog", 40) == "scope_acog_32", "a size over 24 takes the 32 icon", String(CFArtHooks.attach_icon("scope", "acog", 40)))
	# slot frames
	for w in [96, 128]:
		for filled in [false, true]:
			var id: String = CFArtHooks.slot_frame(w, filled)
			check(id == "slot_%d_%s" % [w, "filled" if filled else "empty"], "the slot frame name: %d" % w, id)
			var ftex: Texture2D = CFArtHooks.load_attach_art(id)
			check(ftex != null and ftex.get_width() == w and ftex.get_height() == 32, "the slot frame is %d x 32" % w, str(ftex.get_size()) if ftex != null else "no texture")
	check(CFArtHooks.slot_frame(100, false) == "slot_96_empty", "a 100 px frame takes the 96 one", CFArtHooks.slot_frame(100, false))
	check(CFArtHooks.slot_frame(200, true) == "slot_128_filled", "a wide frame takes the 128 one", CFArtHooks.slot_frame(200, true))
	# effect marks
	for id in ["eff_range", "eff_accuracy", "eff_spot"]:
		check(CFArtHooks.effect_mark(id) == id, "the effect mark exists: " + id)
		var mtex: Texture2D = CFArtHooks.load_attach_art(id)
		check(mtex != null and mtex.get_width() == 16 and mtex.get_height() == 16, "the effect mark is 16x16: " + id, str(mtex.get_size()) if mtex != null else "no texture")
	check(CFArtHooks.effect_mark("nope") == "", "an unknown effect kind keeps its plain text")
	check(not CFArtHooks.is_attach_art("budget_ok"), "a budget icon is not an attachment hook")
	check(CFArtHooks.attach_paths("nope").is_empty(), "an unknown attachment name has no paths")
	check(CFArtHooks.load_attach_art("nope") == null, "an unknown attachment name loads nothing")

# --- hook 11: the briefing map cards, objective icons and budget line -------

func test_brief_art_hooks() -> void:
	check(CFArtHooks.BRIEF_ART.size() == 19, "six map frames, twelve objective icons and the budget line are named hooks", str(CFArtHooks.BRIEF_ART.size()))
	check(CFArtHooks.BRIEF_CARD_WIDTHS == [192, 256], "the map cards come in 192 and 256 wide", str(CFArtHooks.BRIEF_CARD_WIDTHS))
	check(CFArtHooks.BRIEF_CARD_STATES == ["plain", "picked", "locked"], "the map cards have three states", str(CFArtHooks.BRIEF_CARD_STATES))
	for st in ["plain", "picked", "locked"]:
		for w in [192, 256]:
			var id: String = "frame_%s_%d" % [st, w]
			var h: int = 120 if w == 192 else 160
			check(CFArtHooks.is_brief_art(id), "the map frame hook exists: " + id)
			check(String(CFArtHooks.brief_paths(id)[0]) == "res://art/briefing/" + id + ".png", "the map frame hook names its sheet: " + id)
			var tex: Texture2D = CFArtHooks.load_brief_art(id)
			check(tex != null, "the map frame loads: " + id)
			if tex != null:
				check(tex.get_width() == w and tex.get_height() == h, "the map frame is %d x %d: " % [w, h] + id, str(tex.get_size()))
			else:
				check(false, "the map frame is %d x %d: " % [w, h] + id, "no texture")
			check(CFArtHooks.map_card(w, st) == id, "the map frame name resolves: " + id, CFArtHooks.map_card(w, st))
	check(CFArtHooks.map_card(200, "picked") == "frame_picked_192", "a 200 px card takes the 192 frame", CFArtHooks.map_card(200, "picked"))
	check(CFArtHooks.map_card(240, "locked") == "frame_locked_256", "a 240 px card takes the 256 frame", CFArtHooks.map_card(240, "locked"))
	check(CFArtHooks.map_card(256, "nope") == "frame_plain_256", "an unknown card state falls to plain", CFArtHooks.map_card(256, "nope"))
	for name in ["obj_hold", "obj_take", "obj_escort", "obj_survive", "obj_civ_safe", "obj_civ_limit"]:
		for size in [16, 32]:
			var id: String = "%s_%d" % [name, size]
			check(CFArtHooks.is_brief_art(id), "the objective icon hook exists: " + id)
			var tex: Texture2D = CFArtHooks.load_brief_art(id)
			check(tex != null, "the objective icon loads: " + id)
			if tex != null:
				check(tex.get_width() == size and tex.get_height() == size, "the objective icon is %d x %d: " % [size, size] + id, str(tex.get_size()))
			else:
				check(false, "the objective icon is %d x %d: " % [size, size] + id, "no texture")
			check(CFArtHooks.objective_icon(name, size) == id, "the objective icon name resolves: " + id, CFArtHooks.objective_icon(name, size))
	check(CFArtHooks.objective_icon("obj_hold", 20) == "obj_hold_16", "a size under 24 takes the 16 icon", CFArtHooks.objective_icon("obj_hold", 20))
	check(CFArtHooks.objective_icon("obj_hold", 40) == "obj_hold_32", "a size over 24 takes the 32 icon", CFArtHooks.objective_icon("obj_hold", 40))
	check(CFArtHooks.objective_icon("obj_nope", 32) == "", "an unknown objective keeps its plain text", CFArtHooks.objective_icon("obj_nope", 32))
	check(not CFArtHooks.is_brief_art("obj_nope_32"), "an unknown objective is not a briefing hook")
	check(CFArtHooks.budget_line_path() == "res://art/briefing/budget_line.png", "the budget line names its sheet")
	var bl: Texture2D = CFArtHooks.load_budget_line()
	check(bl != null, "the budget line loads")
	if bl != null:
		check(bl.get_width() == 24 and bl.get_height() == 24, "the budget line is 24x24", str(bl.get_size()))
	else:
		check(false, "the budget line is 24x24", "no texture")
	check(CFArtHooks.is_brief_art("budget_line"), "the budget line is a briefing hook")
	check(not CFArtHooks.is_brief_art("attach_scope_iron"), "an attachment icon is not a briefing hook")
	check(CFArtHooks.brief_paths("nope").is_empty(), "an unknown briefing name has no paths")
	check(CFArtHooks.load_brief_art("nope") == null, "an unknown briefing name loads nothing")

# --- hook 12: the debrief panels, stat marks and grade stamps ---------------

func test_debrief_art_hooks() -> void:
	check(CFArtHooks.DEBRIEF_ART.size() == 19, "six debrief frames, ten stat marks and three grade stamps are named hooks", str(CFArtHooks.DEBRIEF_ART.size()))
	check(CFArtHooks.DEBRIEF_PANEL_WIDTHS == [240, 320], "the debrief frames come in 240 and 320 wide", str(CFArtHooks.DEBRIEF_PANEL_WIDTHS))
	check(CFArtHooks.DEBRIEF_STATES == ["win", "loss", "civ_fail"], "the debrief frames have three states", str(CFArtHooks.DEBRIEF_STATES))
	for st in ["win", "loss", "civ_fail"]:
		for w in [240, 320]:
			var id: String = "debrief_%s_%d" % [st, w]
			var h: int = 150 if w == 240 else 200
			check(CFArtHooks.is_debrief_art(id), "the debrief frame hook exists: " + id)
			check(String(CFArtHooks.debrief_paths(id)[0]) == "res://art/debrief/" + id + ".png", "the debrief frame hook names its sheet: " + id)
			var tex: Texture2D = CFArtHooks.load_debrief_art(id)
			check(tex != null, "the debrief frame loads: " + id)
			if tex != null:
				check(tex.get_width() == w and tex.get_height() == h, "the debrief frame is %d x %d: " % [w, h] + id, str(tex.get_size()))
			else:
				check(false, "the debrief frame is %d x %d: " % [w, h] + id, "no texture")
			check(CFArtHooks.debrief_panel(w, st) == id, "the debrief frame name resolves: " + id, CFArtHooks.debrief_panel(w, st))
	check(CFArtHooks.debrief_panel(260, "win") == "debrief_win_240", "a 260 px panel takes the 240 frame", CFArtHooks.debrief_panel(260, "win"))
	check(CFArtHooks.debrief_panel(320, "civ_fail") == "debrief_civ_fail_320", "a 320 px panel takes the 320 frame", CFArtHooks.debrief_panel(320, "civ_fail"))
	check(CFArtHooks.debrief_panel(320, "nope") == "debrief_win_320", "an unknown debrief state falls to win", CFArtHooks.debrief_panel(320, "nope"))
	for name in ["stat_kills", "stat_civ", "stat_squads", "stat_time", "stat_points"]:
		check(CFArtHooks.is_debrief_art(name), "the stat mark hook exists: " + name)
		check(CFArtHooks.stat_mark(name) == name, "the stat mark name resolves: " + name, CFArtHooks.stat_mark(name))
		var tex: Texture2D = CFArtHooks.load_debrief_art(name)
		check(tex != null and tex.get_width() == 16 and tex.get_height() == 16, "the stat mark is 16x16: " + name, str(tex.get_size()) if tex != null else "no texture")
	for i in range(1, 6):
		var id: String = "stat_grade_%d" % i
		check(CFArtHooks.is_debrief_art(id), "the grade pip mark hook exists: " + id)
		var gtex: Texture2D = CFArtHooks.load_debrief_art(id)
		check(gtex != null and gtex.get_width() == 16 and gtex.get_height() == 16, "the grade pip mark is 16x16: " + id, str(gtex.get_size()) if gtex != null else "no texture")
		check(CFArtHooks.grade_mark(i) == id, "the grade pip name resolves: " + id, CFArtHooks.grade_mark(i))
	check(CFArtHooks.grade_mark(0) == "stat_grade_1", "a grade under 1 takes one pip", CFArtHooks.grade_mark(0))
	check(CFArtHooks.grade_mark(9) == "stat_grade_5", "a grade over 5 takes five pips", CFArtHooks.grade_mark(9))
	check(CFArtHooks.stat_mark("stat_civ_limit") == "stat_civ", "the civilian limit row takes the civilian mark", CFArtHooks.stat_mark("stat_civ_limit"))
	check(CFArtHooks.stat_mark("stat_nope") == "", "an unknown stat keeps its plain text", CFArtHooks.stat_mark("stat_nope"))
	for st in ["grade_a", "grade_b", "grade_fail"]:
		check(CFArtHooks.is_debrief_art(st), "the grade stamp hook exists: " + st)
		var stex: Texture2D = CFArtHooks.load_debrief_art(st)
		check(stex != null and stex.get_width() == 48 and stex.get_height() == 48, "the grade stamp is 48x48: " + st, str(stex.get_size()) if stex != null else "no texture")
		check(CFArtHooks.grade_stamp(st) == st, "the grade stamp name resolves: " + st, CFArtHooks.grade_stamp(st))
	check(CFArtHooks.grade_stamp("a") == "grade_a", "a grade of a takes the gold stamp", CFArtHooks.grade_stamp("a"))
	check(CFArtHooks.grade_stamp("F") == "grade_fail", "a grade of F takes the fail stamp", CFArtHooks.grade_stamp("F"))
	check(CFArtHooks.grade_stamp("nope") == "grade_b", "an unknown grade takes the bone stamp", CFArtHooks.grade_stamp("nope"))
	check(not CFArtHooks.is_debrief_art("frame_plain_192"), "a briefing map frame is not a debrief hook")
	check(CFArtHooks.debrief_paths("nope").is_empty(), "an unknown debrief name has no paths")
	check(CFArtHooks.load_debrief_art("nope") == null, "an unknown debrief name loads nothing")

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
	# Every new slot mark resolves by side plus option id and loads at 48.
	for side in [CF.Team.US, CF.Team.INS]:
		var pre: String = "us" if side == CF.Team.US else "ins"
		for opt in ["rifle", "assault", "heavy", "recon", "at"]:
			var id: String = pre + "_" + opt
			check(CFArtHooks.squad_mark_key(opt, side) == id, "the %s mark resolves by side plus option id" % id, CFArtHooks.squad_mark_key(opt, side))
			check(String(CFArtHooks.squad_mark_paths(opt, side)[0]) == "res://art/cfsquadsheet/slots/" + id + "_48.png", "the %s mark names its 48 file" % id, String(CFArtHooks.squad_mark_paths(opt, side)[0]))
			check(CFArtHooks.load_squad_mark(opt, side) != null, "the %s mark loads" % id)
	for opt in ["leader_rifle", "leader_assault", "leader_heavy", "leader_marksman"]:
		check(String(CFArtHooks.squad_mark_paths(opt, CF.Team.US)[0]) == "res://art/cfsquadsheet/slots/" + opt + "_48.png", "the %s leader mark names its 48 file" % opt)
		check(CFArtHooks.load_squad_mark(opt, CF.Team.INS) != null, "the %s leader mark loads on both sides" % opt)
	# Armour: 48 at 1.0x, 72 at the phone 1.5x, never upscale and never the 32 file.
	check(String(CFArtHooks.squad_mark_paths("mrap", CF.Team.US, 1.0)[0]) == "res://art/cfsquadsheet/marks/mrap_48.png", "the mrap mark takes the 48 file at 1.0x")
	check(String(CFArtHooks.squad_mark_paths("mrap", CF.Team.US, 1.5)[0]) == "res://art/cfsquadsheet/marks/mrap_72.png", "the mrap mark takes the 72 file at the phone 1.5x stretch")
	check(String(CFArtHooks.squad_mark_paths("mrap", CF.Team.US, Vector2(1600, 720))[0]) == "res://art/cfsquadsheet/marks/mrap_72.png", "the mrap mark takes the 72 file on the phone canvas")
	check(String(CFArtHooks.squad_mark_paths("mrap", CF.Team.US, Vector2(1280, 720))[0]) == "res://art/cfsquadsheet/marks/mrap_48.png", "the mrap mark takes the 48 file on the desktop canvas")
	check(String(CFArtHooks.squad_mark_paths("light_armour", CF.Team.US, 1.0)[0]) == "res://art/cfsquadsheet/marks/light_armour_48.png", "the light armour mark takes the 48 file at 1.0x")
	check(String(CFArtHooks.squad_mark_paths("light_armour", CF.Team.US, 1.5)[0]) == "res://art/cfsquadsheet/marks/light_armour_72.png", "the light armour mark takes the 72 file at the phone 1.5x stretch")
	check(String(CFArtHooks.squad_mark_paths("light_armour", CF.Team.US, Vector2(1600, 720))[0]) == "res://art/cfsquadsheet/marks/light_armour_72.png", "the light armour mark takes the 72 file on the phone canvas")
	check(CFArtHooks.load_squad_mark("light_armour", CF.Team.US, 1.5) != null, "the light armour 72 file loads")
	# The fourteen slot marks: the 72 file is cut for the phone, so 1.5x draws it
	# 1:1 and 1.0x keeps the 48 file. Never upscale, never the 32 file.
	for id in ["us_rifle", "us_assault", "us_heavy", "us_recon", "us_at", "ins_rifle", "ins_assault", "ins_heavy", "ins_recon", "ins_at", "leader_rifle", "leader_assault", "leader_heavy", "leader_marksman"]:
		var side_opt: String = id
		var team: Variant = CF.Team.US
		if id.begins_with("ins_"):
			team = CF.Team.INS
		if id.begins_with("leader_"):
			side_opt = id
			team = CF.Team.US
		var p15: Array = CFArtHooks.squad_mark_paths(side_opt, team, 1.5)
		var p10: Array = CFArtHooks.squad_mark_paths(side_opt, team, 1.0)
		check(String(p15[0]) == "res://art/cfsquadsheet/slots/" + id + "_72.png", "the %s mark takes its 72 file at the phone 1.5x stretch" % id, String(p15[0]))
		check(String(p10[0]) == "res://art/cfsquadsheet/slots/" + id + "_48.png", "the %s mark keeps its 48 file at 1.0x" % id, String(p10[0]))
		check(CFArtHooks.load_squad_mark(side_opt, team, 1.5) != null, "the %s 72 file loads" % id)
	check(String(CFArtHooks.squad_mark_paths("rifle", CF.Team.US, Vector2(1600, 720))[0]) == "res://art/cfsquadsheet/slots/us_rifle_72.png", "a slot mark takes its 72 file on the phone canvas")
	check(String(CFArtHooks.squad_mark_paths("rifle", CF.Team.US, Vector2(1280, 720))[0]) == "res://art/cfsquadsheet/slots/us_rifle_48.png", "a slot mark keeps its 48 file on the desktop canvas")
	# The two special squads: the same rule as the fourteen slot marks, cut from
	# their own accepted geometry. The old flat 48 path stays last in each entry.
	for id in ["special_forces", "suicide_bomber"]:
		var s15: Array = CFArtHooks.squad_mark_paths(id, -1, 1.5)
		var s10: Array = CFArtHooks.squad_mark_paths(id, -1, 1.0)
		check(String(s15[0]) == "res://art/cfsquadsheet/marks/" + id + "_72.png", "the %s mark takes its 72 file at the phone 1.5x stretch" % id, String(s15[0]))
		check(String(s10[0]) == "res://art/cfsquadsheet/marks/" + id + "_48.png", "the %s mark keeps its 48 file at 1.0x" % id, String(s10[0]))
		check(String(s10[2]) == "res://art/cfsquadsheet/" + id + "_48.png", "the %s mark keeps its old flat path last" % id, String(s10[2]))
		check(CFArtHooks.load_squad_mark(id, -1, 1.5) != null, "the %s 72 file loads" % id)
	check(String(CFArtHooks.squad_mark_paths("special_forces", -1, Vector2(1600, 720))[0]) == "res://art/cfsquadsheet/marks/special_forces_72.png", "the special forces mark takes its 72 file on the phone canvas")
	check(String(CFArtHooks.squad_mark_paths("suicide_bomber", -1, Vector2(1280, 720))[0]) == "res://art/cfsquadsheet/marks/suicide_bomber_48.png", "the suicide bomber mark keeps its 48 file on the desktop canvas")
	# The accepted badges are the drawn mark for the two special squads: 48 at
	# the 1.0x canvas, 72 at the phone 1.5x canvas, never upscaled.
	for id in ["special_forces", "suicide_bomber"]:
		var b10: Array = CFArtHooks.squad_badge_paths(id, 1.0)
		var b15: Array = CFArtHooks.squad_badge_paths(id, 1.5)
		check(String(b10[0]) == "res://art/cfsquadbadges/" + id + "_48.png", "the %s badge keeps its 48 file at 1.0x" % id, String(b10[0]))
		check(String(b15[0]) == "res://art/cfsquadbadges/" + id + "_72.png", "the %s badge takes its 72 file at the phone 1.5x stretch" % id, String(b15[0]))
		check(CFArtHooks.load_squad_badge(id, -1, 1.0) != null, "the %s 48 badge loads" % id)
		var b72: Texture2D = CFArtHooks.load_squad_badge(id, -1, 1.5)
		check(b72 != null and b72.get_width() == 72 and b72.get_height() == 72, "the %s phone badge is 72 by 72" % id)
		check(not String(b10[0]).contains("_32.png") and not String(b15[0]).contains("_32.png"), "the %s badge names no 32 px file" % id)
	check(CFArtHooks.squad_badge_paths("rifle", 1.0, CF.Team.US).is_empty(), "a slot mark resolves no badge")
	check(String(CFArtHooks.squad_badge_paths("special_forces", Vector2(1600, 720))[0]).ends_with("special_forces_72.png"), "the phone canvas gives the special forces badge its 72 file")
	check(String(CFArtHooks.squad_badge_paths("suicide_bomber", Vector2(1280, 720))[0]).ends_with("suicide_bomber_48.png"), "the desktop canvas keeps the suicide bomber badge on its 48 file")
	# The readout badge: the same 56 well and a gap, and no inset at all for a
	# squad that carries no badge.
	check(CFArtHooks.draw_readout_badge(ci, Vector2(10, 10), "special_forces") == 66.0, "the readout badge well plus a gap moves the readout right", str(CFArtHooks.draw_readout_badge(ci, Vector2(10, 10), "special_forces")))
	check(CFArtHooks.draw_readout_badge(ci, Vector2(10, 10), "suicide_bomber", -1, Vector2(1600, 720)) == 66.0, "the readout badge takes the phone art at 1.5x")
	check(CFArtHooks.draw_readout_badge(ci, Vector2(10, 10), "rifle_squad") == 0.0, "a squad with no badge leaves the readout at full width")
	var all_mark_paths: Array = []
	for k in CFArtHooks.SQUAD_MARK_ART.keys():
		all_mark_paths.append_array(CFArtHooks.SQUAD_MARK_ART[k])
	var names_32: bool = false
	for p in all_mark_paths:
		if String(p).contains("_32.png"):
			names_32 = true
	check(not names_32, "no squad mark hook names a 32 px file")
	check(CFArtHooks.draw_squad_mark(ci, row, "rifle", CF.Team.US) == 76.0, "a US rifle row carries the mark inset")
	check(CFArtHooks.draw_squad_mark(ci, row, "mrap", CF.Team.US, Vector2(1600, 720)) == 76.0, "an MRAP row carries the mark inset on the phone")
	check(CFArtHooks.draw_squad_mark(ci, row, "heavy", CF.Team.INS) == 76.0, "an INS heavy row carries the mark inset")
	check(_hide_art("art/cfsquadsheet"), "the squad art set moves aside for the fallback probe")
	check(CFArtHooks.load_squad_mark("special_forces") == null, "the squad mark is null on a branch without the art set")
	check(CFArtHooks.load_squad_mark("rifle", CF.Team.US) == null, "a slot mark is null on a branch without the art set")
	check(CFArtHooks.draw_squad_mark(ci, row, "special_forces") == 76.0, "a special squad row keeps its inset with the art gone")
	check(CFArtHooks.draw_squad_mark(ci, row, "rifle", CF.Team.US) == 76.0, "a slot squad row keeps its inset with the art gone")
	ci.free()
	check(_show_art("art/cfsquadsheet"), "the squad art set comes back after the probe")
	check(CFArtHooks.load_squad_mark("special_forces") != null, "the squad mark loads again after the probe")

# --- the seventeen faction marks in the report --------------------------------

## The faction marks carry no drawn stand-in, so each one is a hook that must
## load. hook_report names all seventeen and fails the gate if one is missing.
func test_faction_mark_report() -> void:
	var keys: Array = CFArtHooks.FACTION_MARK_ART.keys()
	check(keys.size() == 17, "the faction table holds seventeen marks", str(keys.size()))
	var report: Array = CFArtHooks.hook_report()
	var seen: Dictionary = {}
	for row in report:
		var hook: String = String((row as Dictionary)["hook"])
		if hook.begins_with("faction mark "):
			seen[hook.substr(13)] = row
	check(seen.size() == 17, "the report lists every faction mark as its own hook", str(seen.size()))
	for k in keys:
		var loaded: bool = CFArtHooks.load_faction_mark(String(k)) != null
		check(loaded, "the faction mark %s loads" % String(k))
		var row: Variant = seen.get(String(k))
		check(row != null and bool((row as Dictionary)["loaded"]) == loaded, "the report reads the faction mark %s as loaded" % String(k))
		check(String(CFArtHooks.faction_mark_paths(String(k))[0]) == "res://art/cfsquadmarks_factions/" + String(k) + "_48.png", "the faction mark %s names its 48 file first" % String(k), String(CFArtHooks.faction_mark_paths(String(k))[0]))
		check(String(CFArtHooks.faction_mark_paths(String(k), 1.5)[0]).ends_with("_48.png"), "the faction mark %s stays on its 48 file at the phone stretch, never upscaled" % String(k))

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
	check(_hide_art("art/cfsquadbadges"), "badge art moved aside for the all-gone probe")
	check(CFArtHooks.load_texture(CFArtHooks.FAIL_PLATE_ART[1.0]) == null, "no plate art: the drawn plate runs")
	check(CFCivHud.load_mark(CFCivHud.STATE_LOST) == null, "no chip mark art: the drawn mark runs")
	check(CFArtHooks.load_squad_mark("special_forces") == null and CFArtHooks.load_squad_mark("suicide_bomber") == null, "no squad marks: the drawn marks run")
	check(CFArtHooks.load_squad_badge("special_forces") == null and CFArtHooks.load_squad_badge("suicide_bomber") == null, "no badge art: no badge loads")
	var ci: Control = Control.new()
	check(CFArtHooks.draw_readout_badge(ci, Vector2(10, 10), "special_forces") == 0.0, "no badge art: the readout keeps its full width")
	var plate_out: Dictionary = CFArtHooks.draw_fail_plate(ci, Vector2(1080, 608), 4, 2)
	check(String(plate_out["drew"]) == "drawn", "with all three art sets gone the plate falls back to the drawn one")
	check(CFArtHooks.draw_squad_mark(ci, Rect2(46, 100, 589, 82), "special_forces") == 76.0, "with all three art sets gone the squad row still reserves the mark slot")
	CFCivHud.draw_mark(ci, Vector2(16, 16), CFCivHud.STATE_LOST, CFCivHud.COL_LOST)
	check(true, "with all three art sets gone the drawn chip mark still runs")
	ci.free()
	check(_show_art("art/cfcivfailbanner"), "plate art restored after the all-gone probe")
	check(_show_art("art/cfsquadsheet"), "squad art restored after the all-gone probe")
	check(_show_art("art/cfcivilhud"), "chip art restored after the all-gone probe")
	check(_show_art("art/cfsquadbadges"), "badge art restored after the all-gone probe")
	check(CFArtHooks.load_squad_badge("special_forces") != null, "the special forces badge loads again after the all-gone probe")

# --- the UI calls the hooks -------------------------------------------------

# The moved draw files pass the CFGameUI node as their first argument, so a
# hook call can read self, v or ui there. Same call, same node.
func _hook_call(src: String, hook: String, rest: String = "") -> bool:
	for recv in ["self, ", "v, ", "ui, "]:
		if src.contains("CFArtHooks." + hook + "(" + recv + rest):
			return true
	return false

func test_ui_wiring() -> void:
	var ui: CFGameUI = CFGameUI.new()
	check(CFBattleDraw.new().has_method("_draw_civ_fail_plate"), "the battle screen has the fail plate draw")
	ui.free()
	var src: String = CFUiSource.text()
	check(src.contains("_draw_civ_fail_plate(v, w, h)") or src.contains("_draw_civ_fail_plate(self, w, h)") or src.contains("_draw_civ_fail_plate(w, h)"), "the battle screen calls the fail plate draw")
	check(_hook_call(src, "draw_fail_plate"), "the fail plate goes through the art hook")
	check(_hook_call(src, "draw_squad_mark", "card, chosen"), "the deploy picker rows go through the squad mark hook")
	check(src.contains("mark_inset"), "the picker row text moves right by the mark inset")

# --- hook 4: the win-side civilian plate ------------------------------------

func test_safe_plate_names() -> void:
	var all10: Array = CFArtHooks.safe_plate_paths(1.0, true)
	var some10: Array = CFArtHooks.safe_plate_paths(1.0, false)
	var all13: Array = CFArtHooks.safe_plate_paths(1.3, true)
	var some13: Array = CFArtHooks.safe_plate_paths(1.3, false)
	check(String(all10[0]) == "res://art/cfcivsafebanner/safebanner_1280_font100.png", "the 1.0 all-kept plate tries the safe banner set first", String(all10[0]))
	check(String(some10[0]) == "res://art/cfcivsafebanner/safebanner_1280_font100_somekept_m48.png", "the 1.0 some-kept plate tries its own file", String(some10[0]))
	check(String(all13[0]) == "res://art/cfcivsafebanner/safebanner_1080_font130.png", "the 1.3 all-kept plate tries the safe banner set first", String(all13[0]))
	check(String(some13[0]) == "res://art/cfcivsafebanner/safebanner_1080_font130_somekept_m48.png", "the 1.3 some-kept plate tries its own file", String(some13[0]))
	for p in all10 + some10 + all13 + some13:
		check(String(p).begins_with("res://art/cfcivsafebanner/"), "every safe plate name is under the art set: " + String(p))
	check(CFArtHooks.SAFE_PLATE_ART[1.0]["all"][0] != CFArtHooks.SAFE_PLATE_ART[1.0]["some"][0], "the two states do not share the first file")
	var r: Array = CFArtHooks.hook_report()
	var found: bool = false
	for row in r:
		if String((row as Dictionary)["hook"]) == "safe plate":
			found = true
			check(String((row as Dictionary)["name"]).begins_with("res://art/cfcivsafebanner/"), "the report names the safe plate art")
	check(found, "the report lists the safe plate")

func test_safe_plate_rules() -> void:
	check(CFArtHooks.safe_state(0, 0) == "none", "a mission with no civilians has no plate")
	check(CFArtHooks.safe_state(6, 0) == "all", "civilians kept and none lost is the all-kept plate")
	check(CFArtHooks.safe_state(6, 2) == "some", "civilians lost under the limit is the some-kept plate")
	check(not CFArtHooks.safe_visible(0, 0), "no civilians: the plate stays hidden")
	check(CFArtHooks.safe_visible(6, 0), "civilians and none lost: the plate shows")
	check(not CFArtHooks.safe_visible(6, 1), "one civilian lost: the plate stays hidden")
	check(CFArtHooks.safe_line(10, 0) == "10 SAVED OF 10 ALLOWED", "the all-kept line matches the art", CFArtHooks.safe_line(10, 0))
	check(CFArtHooks.safe_line(10, 3) == "7 SAVED OF 10 ALLOWED", "the some-kept line matches the art", CFArtHooks.safe_line(10, 3))
	check(CFArtHooks.safe_line(6, 0) == "6 SAVED OF 6 ALLOWED", "the live line follows the mission count", CFArtHooks.safe_line(6, 0))
	check(CFArtHooks.SAFE_EDGE.r > CFArtHooks.SAFE_EDGE.b, "the safe edge is green-amber, not red")
	check(CFArtHooks.SAFE_FILL != CFArtHooks.PLATE_FILL, "the safe plate keeps its own fill so a repaint matches its art")

func test_safe_plate_drawn_path() -> void:
	if CFArtHooks.load_texture(CFArtHooks.safe_plate_paths(1.0, true)) != null:
		return
	var ci: Control = Control.new()
	var out: Dictionary = CFArtHooks.draw_safe_plate(ci, Vector2(1280, 720), 6, 0)
	check(String(out["drew"]) == "drawn", "with no safe banner art the plate is drawn", String(out["drew"]))
	check(String(out["state"]) == "all", "the drawn plate reports the all-kept state")
	check(String(out["line"]) == "6 SAVED OF 6 ALLOWED", "the drawn plate draws the live line", String(out["line"]))
	var plate: Rect2 = out["plate"]
	check(plate == CFArtHooks.plate_rect(Vector2(1280, 720), 1.0), "the safe plate sits where the fail plate sits")
	check(bool(plate.encloses(out["reason"])), "the drawn safe plate keeps its line inside")
	var out13: Dictionary = CFArtHooks.draw_safe_plate(ci, Vector2(1558, 720), 4, 0)
	check(bool((out13["plate"] as Rect2).encloses(out13["reason"])), "the 1.3 drawn safe plate keeps its line inside")
	check((out13["plate"] as Rect2).size == Vector2(880, 127), "the 1.3 safe plate is the taller art size", str((out13["plate"] as Rect2).size))
	var rep: Rect2 = CFArtHooks.repaint_rect(Vector2(1280, 720), 1.0)
	check(rep.position.y > CFArtHooks.BANNER_STRIP_BOTTOM, "the safe repaint row never reaches the banner strip", str(rep.position.y))
	ci.free()

func test_safe_plate_art_path() -> void:
	var dir: String = "res://art/cfcivsafebanner"
	var path: String = dir + "/safebanner_1280_font100.png"
	var had_art: bool = FileAccess.file_exists(path)
	if not had_art:
		DirAccess.make_dir_recursive_absolute(dir)
		var img: Image = Image.create(880, 98, false, Image.FORMAT_RGBA8)
		img.fill(CFArtHooks.SAFE_FILL)
		check(img.save_png(path) == OK, "a stand-in safe plate PNG saves for the art present run")
	var tex: Texture2D = CFArtHooks.load_texture(CFArtHooks.safe_plate_paths(1.0, true))
	check(tex != null, "the safe plate art loads when it is on the branch")
	if tex != null:
		check(tex.get_width() == 880 and tex.get_height() == 98, "the safe plate art is the art size", str(tex.get_size()))
	var ci: Control = Control.new()
	var out: Dictionary = CFArtHooks.draw_safe_plate(ci, Vector2(1280, 720), 6, 0)
	check(String(out["drew"]) == "art", "with the art present the safe plate draws from art", String(out["drew"]))
	check(bool(out["loaded"]), "the report says the safe plate art loaded")
	check(String(out["name"]) == path, "the report names the safe plate art", String(out["name"]))
	check(bool((out["plate"] as Rect2).encloses(out["reason"])), "the art safe plate keeps its live line inside")
	ci.free()
	if not had_art:
		DirAccess.remove_absolute(path)
		check(CFArtHooks.load_texture(CFArtHooks.safe_plate_paths(1.0, true)) == null, "the safe plate art is gone again after the probe")
	else:
		check(FileAccess.file_exists(path), "the real safe plate art stays in place after the probe")

func test_safe_plate_hidden() -> void:
	var ci: Control = Control.new()
	var out: Dictionary = CFArtHooks.draw_safe_plate(ci, Vector2(1280, 720), 0, 0)
	check(String(out["drew"]) == "none", "a mission with no civilians draws nothing", String(out["drew"]))
	check((out["plate"] as Rect2).size == Vector2.ZERO, "the hidden plate has no rect")
	var src: String = CFUiSource.text()
	check(src.contains("_draw_civ_safe_plate(v, w, h)") or src.contains("_draw_civ_safe_plate(self, w, h)") or src.contains("_draw_civ_safe_plate(w, h)"), "the battle screen calls the safe plate draw")
	check(_hook_call(src, "draw_safe_plate"), "the safe plate goes through the art hook")
	check(src.contains("CFArtHooks.safe_visible(total, dead)"), "the battle screen hides the safe plate with the hook rule")
	check(src.contains("civilian_failed"), "the battle screen never draws the safe plate over a failed mission")
	var ui: CFGameUI = CFGameUI.new()
	check(CFBattleDraw.new().has_method("_draw_civ_safe_plate"), "the battle screen has the safe plate draw")
	ui.free()
	ci.free()
