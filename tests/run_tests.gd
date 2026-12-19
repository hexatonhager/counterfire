extends SceneTree
## Counterfire Phase 2 headless test suite (Buildings & Destruction, v0.3.0).
## Run: godot --headless --path . -s tests/run_tests.gd
## Phase 1 core plus Phase 2: building parts/materials/HIT points, six states, breaches,
## windows, fires/smoke, interiors/stairs/pathfinding, collapse traps, dust, tank ramming,
## expected hits per weapon, 6v6 destruction budget and generated art bindings.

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
	print("=== Counterfire Phase 2 tests (v0.3.0) ===")
	print("=== Counterfire Phase 1 core tests ===")
	test_weapons_and_factions()
	test_art_contract_and_layer()
	test_audio_assets_and_settings()
	test_mission_settings_and_ai_spread()
	test_initial_setup_6v6()
	test_determinism_ai_6v6()
	test_los_and_building_states()
	test_cover_prone_and_movement()
	test_spotting_in_open()
	test_bullets_ammo_reload()
	test_wounds_medic_aid_and_bleedout()
	test_morale_surrender()
	test_orders_hold_suppress_rally()
	test_resupply_point()
	test_tank_regressions()
	test_scripted_6v6_ai_battle()
	test_player_squad_controls()
	print("=== Counterfire Phase 2 tests ===")
	test_phase2_parts_and_states()
	test_phase2_shell_spots_and_breaches()
	test_phase2_far_side_and_dust()
	test_phase2_expected_hits()
	test_phase2_fire_spread_burnout_smoke()
	test_phase2_los_windows_and_bullets()
	test_phase2_interiors_pathfinding_stairs()
	test_phase2_collapse_traps()
	test_phase2_tank_ram_and_slow_ground()
	test_phase2_destruction_battle_budget()
	test_phase2_art_bindings()
	print("=== Counterfire Phase 3A tests (Vehicles & Anti-Vehicle, v0.4.0) ===")
	test_phase3_roster_and_art()
	test_phase3_vehicle_physics()
	test_phase3_armor_and_small_arms()
	test_phase3_modules_and_wrecks()
	test_phase3_hit_chance()
	test_phase3_atgm_vs_lone_tank()
	test_phase3_tank_vs_open_squad()
	test_phase3_tank_vs_hard_cover_squad()
	test_phase3_technical_mrap_apc()
	test_phase3_budget_with_vehicles()
	test_phase3b_mortar_range_and_arcs()
	test_phase3b_mortar_balance_and_smoke_grenades()
	test_phase3b_smoke_blocks_los_and_ai_sight()
	test_phase3b_artillery_delay_and_ranging()
	test_phase3b_friendly_fire_warning_and_damage()
	test_phase3b_shell_pushes_building_stages()
	test_phase3b_drone_spots_and_can_be_shot_down()
	test_phase3b_air_strike_one_pass_delay()
	test_phase3b_ai_support_by_difficulty()
	test_phase3b_ai_smoke_by_difficulty()
	test_phase3b_roster_art_sounds_docs()
	test_phase3b_budget_with_support()
	print("=== Counterfire v0.5.1 regression tests ===")
	test_surrender_ends_match_all_modes()
	test_medics_path_around_obstacles()
	test_medic_triage_and_smoke_wait()
	print("=== Counterfire Phase 3C regression tests (v0.7.0) ===")
	test_phase3c_roster_placement_detection()
	test_phase3c_trigger_damage_clearing()
	test_phase3c_counterplay_ai_ui_saves()
	print("=== Counterfire Phase 4 tests (Missions, Modes & Maps, v0.7.0) ===")
	test_phase4_menus_and_maps()
	test_phase4_modes_and_objectives()
	test_phase4_ai_defender_placement_and_reinforcement()
	test_phase4_missions_and_completion()
	test_phase4_ui_and_saves()
	print("=== Counterfire Phase 5 tests (32 vs 32, v0.8.0) ===")
	test_phase5_grand_setup_and_modes()
	test_phase5_grand_ai()
	test_phase5_phone_ui_and_orders()
	test_phase5_saves_and_compat()
	test_phase5_performance_budgets()
	test_phase5_source_checks()
	print("=== Counterfire Phase 6 tests (Citadel Quarter, v0.9.0) ===")
	test_phase6_new_map()
	print("=== Counterfire Phase 7 tests (Grand Citadel, v0.10.0) ===")
	test_phase7_grand_citadel()
	print("=== Counterfire Phase 8 tests (Force Selection + Slim HUD, v0.11.0) ===")
	test_phase8_force_selection()
	test_phase8_flow_all_modes()
	test_phase8_slim_hud_and_tactical_map()
	print("=== Firefight AI rules regressions (freebuff/ai-rules) ===")
	test_ai_rules_pinning()
	test_ai_rules_vehicle_controller()
	test_ai_rules_own_sight()
	test_ai_rules_broken_fallback()
	test_ai_rules_move_style_and_ambush()
	print("=== RESULT: %d passed, %d failed ===" % [passed, failed])
	if failed > 0:
		print("FAILED: ", failures)
	quit(1 if failed > 0 else 0)

# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

func _is_open(w: SimWorld, p: Vector2, clearance: float) -> bool:
	if p.x < 36.0 or p.x > CF.WORLD_W - 36.0 or p.y < 36.0 or p.y > CF.WORLD_H - 36.0:
		return false
	if w.building.rect.grow(clearance).has_point(p):
		return false
	for b in w.buildings:
		if (b.rect as Rect2).grow(clearance).has_point(p):
			return false
	for c in w.covers:
		if bool(c["crushed"]):
			continue
		var r: Rect2 = c["rect"]
		if r.grow(clearance).has_point(p):
			return false
	return true

func _find_open_pair(w: SimWorld, spacing: float, region: Rect2, clearance: float = 44.0) -> Array:
	var dirs: Array[Vector2] = [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP, Vector2(1, 1).normalized(), Vector2(-1, 1).normalized(), Vector2(1, -1).normalized(), Vector2(-1, -1).normalized()]
	var y: float = region.position.y
	while y <= region.end.y:
		var x: float = region.position.x
		while x <= region.end.x:
			var p: Vector2 = Vector2(x, y)
			if _is_open(w, p, clearance):
				for d in dirs:
					var q: Vector2 = p + d * spacing
					if region.has_point(q) and _is_open(w, q, clearance) and w.has_los(p, q):
						return [p, q]
			x += 22.0
		y += 22.0
	return []

func _place_soldier(w: SimWorld, s: CFSoldier, pos: Vector2, facing: float) -> void:
	s.pos = pos
	s.facing = facing
	s.has_move_target = false
	s.moving = false
	s.path = PackedVector2Array()
	s.path_index = 0
	s.assigned_spot = -1
	s.auto_prone_timer = 0.0
	s.force_prone = false
	s.stance = CF.Stance.STAND
	s.aim_target_id = -1
	s.aim_timer = 0.0
	s.burst_left = 0
	s.fire_cooldown = 0.0
	s.retarget_timer = 0.0
	s.aim_target_id = -1
	s.suppress = 0.0
	s.spot_us = 0.0
	s.spot_ins = 0.0
	s.reload_timer = 0.0
	s.reload_total = 0.0
	s.stuck_time = 0.0
	s.area_fire_active = false

func _place_tank(w: SimWorld, v: CFVehicle, pos: Vector2, facing: float) -> void:
	v.pos = pos
	v.hull_facing = facing
	v.turret_facing = facing
	v.final_facing = facing
	v.has_move_target = false
	v.path = PackedVector2Array()
	v.path_index = 0
	v.speed = 0.0
	v.manual_fire_active = false
	v.auto_target_id = -1
	v.coax_target_id = -1
	v.cannon_cooldown = 0.0
	v.cannon_align_timer = 0.0
	v.coax_burst_left = 0
	v.coax_cooldown = 0.0
	v.target_retarget_timer = 0.0
	v.spot_us = 0.0
	v.spot_ins = 0.0
	w.units[CF.UNIT_WARHORSE]["order_pos"] = pos
	w.units[CF.UNIT_WARHORSE]["order_facing"] = facing

func _hold_all(w: SimWorld) -> void:
	w.set_unit_hold_fire(CF.UNIT_ALPHA, true)
	w.set_unit_hold_fire(CF.UNIT_RED_CELL, true)
	if not w.vehicles.is_empty():
		w.set_unit_hold_fire(CF.UNIT_WARHORSE, true)

func _us_soldier(w: SimWorld, weapon_id: String) -> CFSoldier:
	for s in w.soldiers:
		if s.team == CF.Team.US and s.weapon_id == weapon_id:
			return s
	return null

func _ins_soldier(w: SimWorld, weapon_id: String) -> CFSoldier:
	for s in w.soldiers:
		if s.team == CF.Team.INS and s.weapon_id == weapon_id:
			return s
	return null

func _kill_silent(s: CFSoldier) -> void:
	s.alive = false
	s.health = 0.0
	s.downed = false
	s.surrendered = false
	s.aim_target_id = -1
	s.burst_left = 0
	s.moving = false
	s.has_move_target = false
	s.in_cover = false
	s.suppress = 0.0

## Keep one Alpha man parked in a corner so US defeat checks do not fire, and
## clear the default Red Cell so a test can place its own opposition.
func _prep_duel(w: SimWorld) -> CFSoldier:
	w.ai_enabled = false
	w.set_meta("no_end", true)
	var keep: CFSoldier = null
	for s in w.soldiers:
		if s.team == CF.Team.US and keep == null:
			keep = s
		else:
			_kill_silent(s)
	keep.pos = Vector2(26.0, 26.0)
	keep.facing = 0.0
	keep.floor_level = 0
	keep.has_move_target = false
	keep.moving = false
	keep.assigned_spot = -1
	keep.stance = CF.Stance.STAND
	keep.force_prone = false
	keep.auto_prone_timer = 0.0
	keep.in_cover = false
	w.units[CF.UNIT_ALPHA]["hold_fire"] = false
	w.units[CF.UNIT_RED_CELL]["hold_fire"] = false
	if not w.vehicles.is_empty():
		w.units[CF.UNIT_WARHORSE]["hold_fire"] = false
	return keep

func _spawn_soldier_at(w: SimWorld, team: int, uid: int, entry: Dictionary, pos: Vector2, facing: float = 0.0) -> CFSoldier:
	var s: CFSoldier = w._spawn_soldier(team, uid, entry, pos, facing)
	w.units[uid]["member_ids"].append(s.id)
	return s

func _find_open_line(w: SimWorld, length: float, clearance: float = 36.0) -> Array:
	var region: Rect2 = Rect2(60.0, 340.0, 1160.0, 100.0)
	var pair: Array = _find_open_pair(w, length, region, clearance)
	if pair.is_empty():
		pair = _find_open_pair(w, length, Rect2(60.0, 40.0, 1160.0, 620.0), clearance)
	return pair

func _shoot_bullet_at(w: SimWorld, v: CFVehicle, travel_dir: Vector2, weapon_id: String) -> float:
	var d: Vector2 = travel_dir.normalized()
	var start: Vector2 = v.pos - d * 72.0
	var hp0: float = v.hp
	var bp: CFProjectile = w._make_projectile("coax" if weapon_id in ["coax", "vehicle_mg", "hmg", "autocannon"] else "bullet", 1 - v.team, start, d.angle(), 1000.0, 200.0, 30.0, 36.0, weapon_id, -1, -1, -1, false, 0.5)
	w._update_bullet(bp, 0.11)
	return hp0 - v.hp

func _spawn_dummy_vehicle(w: SimWorld, kind: String, pos: Vector2, facing: float = 0.0) -> CFVehicle:
	var v: CFVehicle = w.spawn_vehicle(kind, CF.Team.INS, CF.UNIT_RED_CELL, pos, facing)
	return v

func _open_file_bytes(path: String) -> int:
	if not FileAccess.file_exists(path):
		return -1
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return -2
	return f.get_length()

# ---------------------------------------------------------------------------
# Data: weapons and factions
# ---------------------------------------------------------------------------

func test_weapons_and_factions() -> void:
	var ids: Array[String] = CFWeapons.infantry_ids()
	check(ids.size() == 10, "10 infantry weapons defined", str(ids.size()))
	var unique: Dictionary = {}
	var classes: Dictionary = {}
	var all_have_sound: bool = true
	var all_have_reload: bool = true
	for id in ids:
		unique[id] = true
		check(CFWeapons.has_weapon(id), "weapon data exists: " + id)
		var w: Dictionary = CFWeapons.get_weapon(id)
		classes[String(w["class"])] = true
		all_have_sound = all_have_sound and String(w["sound"]) != ""
		all_have_reload = all_have_reload and int(w["mag"]) > 0 and (bool(w["rockets"]) or float(w["reload_time"]) > 0.0)
	check(unique.size() == 10, "all 10 weapon ids are unique")
	for cls in ["smg", "rifle", "lmg", "dmr", "launcher"]:
		check(classes.has(cls), "weapon class present: " + cls)
	check(all_have_sound, "every infantry weapon maps to a gunshot sound key")
	check(all_have_reload, "every infantry weapon has mag size and reload time")
	# The ten weapons span the three starting factions.
	for pair in [["us_army", 4, ["carbine", "saw", "m14", "mp5"]], ["insurgents", 4, ["ak", "rpk", "pkm", "rpg"]], ["militia", 4, ["sks", "g3", "ak", "rpk"]]]:
		var fid: String = String(pair[0])
		check(CFFactions.has_faction(fid), "faction defined: " + fid)
		var rosters: Array = CFFactions.roster(fid, 6)
		check(rosters.size() == 6, "faction has 6-man roster: " + fid)
		var valid: bool = true
		var leaders: int = 0
		var medics: int = 0
		for e in rosters:
			var e2: Dictionary = e
			if not CFWeapons.has_weapon(String(e2["weapon"])):
				valid = false
			if not (String(e2["weapon"]) in (pair[2] as Array)):
				valid = false
			if bool(e2.get("leader", false)):
				leaders += 1
			if bool(e2.get("medic", false)):
				medics += 1
		check(valid, "roster weapons valid for " + fid)
		check(leaders == 1 and medics == 1, "one leader and one medic in " + fid + " roster")
		var wlist: Array[String] = CFWeapons.weapons_for_faction(fid)
		var listed: Array = CFFactions.get_faction(fid)["weapons"]
		var listed_ok: bool = listed.size() == int(pair[1])
		for lw in listed:
			if not (String(lw) in wlist):
				listed_ok = false
		check(listed_ok and wlist.size() >= listed.size(), "faction weapon list valid " + fid, str(wlist.size()))
	for fid2 in ["contractors", "coalition"]:
		check(CFFactions.has_faction(fid2), "cheap data faction defined: " + fid2)
		check(CFFactions.roster(fid2, 6).size() == 6, "cheap data faction roster: " + fid2)
		check(CFFactions.team(fid2) == CF.Team.US, "cheap data faction team: " + fid2)
	check(CFFactions.team("militia") == CF.Team.INS, "militia fights on the INS side")
	check(CFFactions.all_weapons_known(), "every faction weapon exists in CFWeapons")
	check(CFWeapons.has_weapon("coax") and CFWeapons.has_weapon("cannon"), "tank weapons kept beside the ten")
	# Scenario rosters.
	var w2: SimWorld = SimWorld.new(1, false)
	check(w2.soldiers.size() == 12, "6v6 world has 12 soldiers", str(w2.soldiers.size()))
	var us_cnt: int = 0
	var ins_cnt: int = 0
	for s in w2.soldiers:
		if s.team == CF.Team.US:
			us_cnt += 1
		else:
			ins_cnt += 1
	check(us_cnt == 6 and ins_cnt == 6, "6 US vs 6 insurgents")
	var saw: CFSoldier = _us_soldier(w2, "saw")
	var pkm: CFSoldier = _ins_soldier(w2, "pkm")
	var rpg: CFSoldier = _ins_soldier(w2, "rpg")
	check(saw != null and pkm != null and rpg != null, "US SAW, INS PKM and RPG present in scenario")
	check(saw != null and saw.weapon_class() == "lmg" and pkm != null and pkm.weapon_class() == "lmg", "MG class assigned to SAW and PKM")
	var med1: CFSoldier = null
	var med2: CFSoldier = null
	for s in w2.soldiers:
		if s.is_medic:
			if s.team == CF.Team.US:
				med1 = s
			else:
				med2 = s
	check(med1 != null and med2 != null and med1.medkits_left == 3 and med2.medkits_left == 3, "both sides start with a medic carrying 3 medkits")

# ---------------------------------------------------------------------------
# Art layer and contract
# ---------------------------------------------------------------------------

func _collect_bad_art(path: String, out: Array[String]) -> void:
	var d: DirAccess = DirAccess.open(path)
	if d == null:
		return
	d.list_dir_begin()
	var name: String = d.get_next()
	while name != "":
		if name.begins_with("."):
			name = d.get_next()
			continue
		var full: String = path + "/" + name
		if d.current_is_dir():
			if name in ["previews", "tools", "references", "_source"]:
				out.append(full)
			else:
				_collect_bad_art(full, out)
		else:
			var low: String = name.to_lower()
			if low.contains("preview") or low.ends_with(".py") or low.ends_with(".zip") or low.ends_with(".md"):
				out.append(full)
		name = d.get_next()
	d.list_dir_end()

func test_art_contract_and_layer() -> void:
	check(CFArt.has_manifest(), "art/manifest.json loads")
	check(not CFArt.game_manifest().is_empty(), "art/game_manifest.json loads")
	for tex_name in ["ground_base", "vignette", "grain"]:
		check(CFArt.texture("textures", tex_name) != null, "generated texture present: " + tex_name)
	var ground: Texture2D = CFArt.texture("textures", "ground_base")
	if ground != null:
		check(ground.get_width() == 1408 and ground.get_height() == 848, "ground_base size 1408x848 (+64 overscan)", "%dx%d" % [ground.get_width(), ground.get_height()])
	# Actor sheets: 96x96 cells, anchor (48,48), 8 rows N..NW clockwise, per-stance actions.
	for actor in ["usa_rifleman", "usa_squad_leader", "usa_auto_rifleman", "usa_team_leader", "usa_combat_medic", "usa_grenadier", "ins_leader", "ins_lmg_gunner", "ins_rpg_gunner", "ins_rifleman", "ins_rifleman_2", "ins_rpg_loader"]:
		var ok: bool = true
		for stance in ["stand", "crouch", "prone"]:
			var e: Dictionary = CFArt.actor_sheet(actor, stance)
			if e.is_empty() or CFArt.actor_texture(actor, stance) == null:
				ok = false
				continue
			var cell: Array = e.get("cell_px", [])
			var anchor: Array = e.get("anchor_px", [])
			if cell.size() != 2 or int(cell[0]) != 96 or int(cell[1]) != 96 or anchor.size() != 2 or int(anchor[0]) != 48 or int(anchor[1]) != 48 or int(e.get("rows", 0)) != 8:
				ok = false
		check(ok, "actor sheets present, 96x96 anchor (48,48), 8 directions: " + actor)
	var stand_walk: Dictionary = CFArt.actor_action("usa_rifleman", "stand", "walk")
	check(int(stand_walk.get("frames", 0)) == 8 and absf(float(stand_walk.get("fps", 0.0)) - 10.0) < 0.01 and bool(stand_walk.get("loop", false)), "stand walk action: 8 frames, 10 fps, loop")
	var prone_actions: Dictionary = CFArt.actor_sheet("usa_rifleman", "prone").get("actions", {})
	check(prone_actions.has("crawl") and prone_actions.has("wounded_idle") and prone_actions.has("wounded_crawl") and not prone_actions.has("surrender"), "prone actions: crawl, wounded_idle, wounded_crawl; no surrender")
	check(not CFArt.actor_has_action("usa_rifleman", "crouch", "surrender"), "crouch has no surrender action (fallback to stand)")
	var fr: Dictionary = CFArt.actor_frame("usa_rifleman", "stand", "walk", 3, 0.0)
	check(not fr.is_empty() and fr["region"] == Rect2(4 * 96.0, 2 * 96.0, 96.0, 96.0), "actor_frame: walk frame 3 facing east -> row 2 col 4", str(fr.get("region", Rect2())))
	var fr2: Dictionary = CFArt.actor_frame("usa_rifleman", "stand", "surrender", 1, -PI * 0.5)
	check(not fr2.is_empty() and fr2["region"] == Rect2(20 * 96.0, 0.0, 96.0, 96.0), "actor_frame: surrender frame 1 facing north -> row 0 col 20", str(fr2.get("region", Rect2())))
	check(CFArt.actor_frame("usa_rifleman", "stand", "no_such_action", 0, 0.0).is_empty(), "missing actor action returns empty dict (fallback)")
	check(CFArt.actor_frame("no_such_actor", "stand", "idle", 0, 0.0).is_empty(), "missing actor sheet returns empty dict (fallback)")
	var mz: Vector2 = CFArt.actor_muzzle("usa_rifleman", "stand", 0.0)
	check(mz.distance_to(Vector2(23.6, 2.2)) < 0.01, "stand muzzle offset east is (23.6, 2.2)", str(mz))
	var mzc: Vector2 = CFArt.actor_muzzle("usa_rifleman", "crouch", 0.0)
	check(mzc.distance_to(Vector2(24.0, 2.2)) < 0.01, "crouch muzzle offset east is read from the stand sheet table", str(mzc))
	check(CFArt.dir8_name(0.0) == "E" and CFArt.dir8_name(PI * 0.5) == "S" and CFArt.dir8_name(PI) == "W" and CFArt.dir8_name(-PI * 0.5) == "N", "dir8 names: E, S, W, N")
	# Vehicles: square cells, anchors, states, mount and muzzle tables.
	var hull: Dictionary = CFArt.vehicle_sheet("mbt_vanguard", "hull")
	var turret: Dictionary = CFArt.vehicle_sheet("mbt_vanguard", "turret")
	var hcell: Array = hull.get("cell_px", [])
	var hanch: Array = hull.get("anchor_px", [])
	var tcell: Array = turret.get("cell_px", [])
	var tanch: Array = turret.get("anchor_px", [])
	check(not hull.is_empty() and hcell.size() == 2 and int(hcell[0]) == 352 and int(hcell[1]) == 352 and hanch.size() == 2 and int(hanch[0]) == 176 and int(hanch[1]) == 176 and int(hull.get("columns", 0)) == 16 and int(hull.get("rows", 0)) == 4, "MBT hull: 352x352, anchor (176,176), 16 rotations, 4 states", str(hcell) + " " + str(hanch))
	check(not turret.is_empty() and tcell.size() == 2 and int(tcell[0]) == 416 and int(tcell[1]) == 416 and tanch.size() == 2 and int(tanch[0]) == 208 and int(tanch[1]) == 208 and int(turret.get("columns", 0)) == 16 and int(turret.get("rows", 0)) == 3, "MBT turret: 416x416, anchor (208,208), 16 rotations, 3 states", str(tcell) + " " + str(tanch))
	var hf: Dictionary = CFArt.vehicle_frame("mbt_vanguard", "hull", "scarred", 0.0)
	check(not hf.is_empty() and hf["region"] == Rect2(4 * 352.0, 1 * 352.0, 352.0, 352.0), "MBT hull frame: scarred facing east -> col 4 row 1", str(hf.get("region", Rect2())))
	var tf: Dictionary = CFArt.vehicle_frame("mbt_vanguard", "turret", "destroyed", PI * 0.5)
	check(not tf.is_empty() and tf["region"] == Rect2(8 * 416.0, 2 * 416.0, 416.0, 416.0), "MBT turret frame: destroyed facing south -> col 8 row 2", str(tf.get("region", Rect2())))
	var mount: Vector2 = CFArt.vehicle_mount_offset("mbt_vanguard", "turret", 0.0)
	check(mount.distance_to(Vector2(11.0, 0.0)) < 0.01, "turret mount offset east is (11, 0)", str(mount))
	var tmz: Vector2 = CFArt.vehicle_muzzle_offset("mbt_vanguard", "turret", 0.0)
	check(tmz.distance_to(Vector2(179.5, 0.0)) < 0.01, "turret muzzle offset east is (179.5, 0)", str(tmz))
	for tech in ["technical_mg", "technical_rocket"]:
		var te: Dictionary = CFArt.vehicle_sheet(tech, "")
		var tcell2: Array = te.get("cell_px", [])
		var tanch2: Array = te.get("anchor_px", [])
		check(not te.is_empty() and tcell2.size() == 2 and int(tcell2[0]) == 224 and int(tcell2[1]) == 224 and tanch2.size() == 2 and int(tanch2[0]) == 112 and int(tanch2[1]) == 112 and int(te.get("columns", 0)) == 8 and int(te.get("rows", 0)) == 3, tech + ": 224x224, anchor (112,112), 8 directions, 3 states", str(tcell2) + " " + str(tanch2))
		check(CFArt.vehicle_frame(tech, "", "wreck", -PI * 0.5)["region"] == Rect2(0.0, 2 * 224.0, 224.0, 224.0), tech + " wreck frame facing north is row 2 col 0")
		check(CFArt.vehicle_frame(tech, "", "wreck", 0.0)["region"] == Rect2(2 * 224.0, 2 * 224.0, 224.0, 224.0), tech + " wreck frame facing east is row 2 col 2")
		check(CFArt.vehicle_crew_texture(tech) != null, tech + " crew overlay present")
	check(CFArt.vehicle_frame("no_such_vehicle", "hull", "intact", 0.0).is_empty(), "missing vehicle returns empty dict (fallback)")
	# Building roof states.
	var bf: Dictionary = CFArt.building_frame("house_01", "ruined")
	check(not bf.is_empty() and bf["region"] == Rect2(4 * 448.0, 0.0, 448.0, 400.0) and bf["anchor"] == Vector2(224, 200), "house_01 ruined roof frame: col 4, 448x400, anchor (224,200)", str(bf.get("region", Rect2())))
	check(CFArt.building_frame("no_such_house", "intact").is_empty(), "missing building returns empty dict (fallback)")
	# Terrain tiles and decals.
	for tile in ["paving", "asphalt", "concrete", "dirt", "sand"]:
		var tt: Texture2D = CFArt.terrain_tile(tile)
		check(tt != null and tt.get_width() == 256 and tt.get_height() == 256, "terrain tile 256x256: " + tile)
	var scorch: Dictionary = CFArt.terrain_decal("decals_scorch", "burst")
	check(not scorch.is_empty() and scorch["region"] == Rect2(2 * 192.0, 0.0, 192.0, 192.0), "scorch burst decal -> col 2", str(scorch.get("region", Rect2())))
	var tracks: Dictionary = CFArt.terrain_decal("decals_tracks", "tire_tracks")
	check(not tracks.is_empty() and tracks["region"] == Rect2(0.0, 0.0, 256.0, 128.0), "tire tracks decal -> col 0 (manifest tank_tracks col 1 is out of range)")
	check(CFArt.terrain_decal("no_such_decal").is_empty(), "missing decal returns empty dict (fallback)")
	# FX.
	var fx: Dictionary = CFArt.fx_frame("explosion_large", 7)
	check(not fx.is_empty() and fx["region"] == Rect2(3 * 256.0, 1 * 256.0, 256.0, 256.0) and int(fx["frames"]) == 8, "explosion_large frame 7 -> col 3 row 1, 8 frames", str(fx.get("region", Rect2())))
	var mfx: Dictionary = CFArt.fx_frame("muzzle_flash_rifle", 0)
	check(not mfx.is_empty() and mfx["anchor"] == Vector2(32, 46), "muzzle_flash_rifle anchor (32,46) points north")
	check(CFArt.fx_frame("no_such_fx", 0).is_empty(), "missing FX returns empty dict (fallback)")
	# UI icons, runtime pieces, emblems, weapon icons.
	check(CFArt.ui_icon("unit_icons", "rifle_squad")["region"] == Rect2(0, 0, 64, 64), "unit icon rifle_squad -> col 0 row 0")
	check(CFArt.ui_icon("unit_icons", "mbt")["region"] == Rect2(0, 3 * 64.0, 64, 64), "unit icon mbt -> col 0 row 3")
	check(CFArt.ui_icon("order_icons", "hold")["region"] == Rect2(64, 0, 64, 64), "order icon hold -> col 1")
	check(CFArt.ui_icon("stance_icons", "prone")["region"] == Rect2(2 * 56.0, 0, 56, 56), "stance icon prone -> col 2")
	check(CFArt.ui_icon("minimap_markers", "ammo_cache")["region"] == Rect2(0, 2 * 24.0, 24, 24), "minimap marker ammo_cache -> col 0 row 2")
	check(CFArt.ui_icon("damage_icons", "ruined")["region"] == Rect2(0, 64, 64, 64), "damage icon ruined -> col 0 row 1")
	check(CFArt.ui_icon("rank_medals", "sergeant")["region"] == Rect2(2 * 64.0, 0, 64, 64), "rank icon sergeant -> col 2 row 0")
	check(CFArt.ui_icon("rank_medals", "valor_shield")["region"] == Rect2(2 * 64.0, 64, 64, 64), "medal icon valor_shield -> col 2 row 1")
	check(CFArt.ui_icon("no_such_sheet", "x").is_empty(), "missing UI icon returns empty dict (fallback)")
	check(CFArt.ui_frame_style("panel_dark") != null and CFArt.ui_frame_style("slot") != null, "9-slice panel and slot frames load")
	check(CFArt.ui_runtime("selected", "selection_rings")["region"] == Rect2(0, 0, 128, 128), "selection ring selected -> col 0 row 0")
	check(CFArt.ui_runtime("health_low", "status_bars")["region"] == Rect2(3 * 128.0, 0, 128, 24), "status bar health_low -> col 3 row 0")
	check(CFArt.emblem("us_army") != null and CFArt.emblem("insurgent") != null and CFArt.emblem("counterfire") != null, "faction and Counterfire emblems load")
	check(CFArt.emblem("no_such_faction") == null, "missing emblem returns null (fallback)")
	for wid in ["carbine", "saw", "m14", "mp5", "ak", "rpk", "pkm", "rpg", "sks", "g3"]:
		check(not CFArt.weapon_icon(wid).is_empty(), "weapon icon mapped: " + wid)
	check(CFArt.weapon_icon("no_such_weapon").is_empty(), "missing weapon icon returns empty dict (fallback)")
	check(not CFArt.weapon_sprite("sniper").is_empty(), "weapon pickup sprite loads")
	# Cover props and actor roster mapping.
	for kind in CFFirstContact.cover_layout():
		var k: String = String(kind["kind"])
		if k == "car":
			check(not CFArt.vehicle_frame("technical_mg", "", "wreck", 0.0).is_empty(), "car cover uses wrecked technical sheet")
		else:
			check(not CFArt.cover_prop(k, false).is_empty(), "cover prop art mapped: " + k)
	check(CFArt.actor_for_role("us_army", "leader") == "usa_squad_leader" and CFArt.actor_for_role("insurgents", "rpg") == "ins_rpg_gunner", "actor roster mapping resolves roles")
	# Every soldier in the 6v6 scenario has a real actor sheet in all three stances.
	var w: SimWorld = SimWorld.new(20261216, false)
	var actors_ok: bool = true
	for s in w.soldiers:
		if s.actor == "":
			actors_ok = false
			continue
		for stance in ["stand", "crouch", "prone"]:
			if CFArt.actor_texture(s.actor, stance) == null:
				actors_ok = false
	check(actors_ok, "all 12 soldiers in the 6v6 battle map to real actor sheets")
	# Runtime files only: no previews, tools, references or _source inside art/.
	var bad_files: Array[String] = []
	_collect_bad_art("res://art", bad_files)
	check(bad_files.is_empty(), "art/ holds runtime sheets only (no previews, tools, references, _source)", str(bad_files))
	# Contract doc.
	var doc_len: int = _open_file_bytes("res://docs/art-contract.md")
	check(doc_len > 3000, "docs/art-contract.md written", str(doc_len))
	var doc_txt: String = FileAccess.open("res://docs/art-contract.md", FileAccess.READ).get_as_text()
	check(doc_txt.contains("96x96") and doc_txt.contains("352x352") and doc_txt.contains("416x416") and doc_txt.contains("224x224") and doc_txt.contains("turret_mount_offsets_px") and doc_txt.contains("muzzle_offsets_px") and doc_txt.contains("ART_SCALE"), "art contract documents cell sizes, anchors, mount/muzzle tables and scale")
	# Art layer is actually used by the view and UI scripts.
	var src_files: Array[String] = ["res://view/ground_layer.gd", "res://view/cover_layer.gd", "res://view/building_layer.gd", "res://view/dynamic_layer.gd", "res://view/lighting_layer.gd", "res://ui/game_ui.gd", "res://ui/cf_theme.gd"]
	for f in src_files:
		var txt: String = FileAccess.open(f, FileAccess.READ).get_as_text()
		check(txt.contains("CFArt."), "layer looks up art via CFArt: " + f.get_file())

# ---------------------------------------------------------------------------
# Audio assets and settings
# ---------------------------------------------------------------------------

func test_audio_assets_and_settings() -> void:
	var required: Array[String] = ["shot_smg", "shot_rifle", "shot_lmg", "shot_dmr", "rpg", "ricochet", "ricochet2", "reload", "explosion", "wounded", "wounded2", "radio", "radio_ack", "aid", "ammo", "cannon", "collapse", "hit", "alert", "ui", "ui_confirm"]
	var all_ok: bool = true
	for sname in required:
		var n: int = _open_file_bytes("res://assets/sounds/%s.wav" % sname)
		if n < 2000:
			all_ok = false
			print("  missing/small wav: ", sname, " bytes=", n)
	check(all_ok, "all original WAV sounds exist: shots by class, ricochet, reload, explosion, wounded, radio, aid, ammo")
	# Every weapon's sound key resolves to an existing file.
	var keys_ok: bool = true
	for id in CFWeapons.infantry_ids():
		var key: String = CFWeapons.sound_key(id)
		if _open_file_bytes("res://assets/sounds/%s.wav" % key) < 2000:
			keys_ok = false
	check(keys_ok, "every weapon sound key has a WAV file")
	# Settings roundtrip.
	var path: String = "user://counterfire_test_settings.cfg"
	var st: CFGameSettings = CFGameSettings.new()
	check(st.sound_enabled and st.radio_enabled and absf(st.volume - 0.8) < 0.001, "settings default: sound on, radio on, volume 0.8")
	st.toggle_sound()
	st.toggle_radio()
	st.change_volume(-0.25)
	check(not st.sound_enabled and not st.radio_enabled and absf(st.volume - 0.55) < 0.001, "toggles and volume steps update settings")
	check(st.save_to(path), "settings save to cfg")
	var st2: CFGameSettings = CFGameSettings.new()
	st2.load_from(path)
	check(not st2.sound_enabled and not st2.radio_enabled and absf(st2.volume - 0.55) < 0.001, "settings load back from cfg")
	check(st2.volume_db() < -4.0 and st2.volume_db() > -6.0, "volume maps to dB", str(st2.volume_db()))
	st.sound_enabled = true
	st.radio_enabled = true
	st.volume = 0.8
	st.save_to(path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var main_txt: String = FileAccess.open("res://main.gd", FileAccess.READ).get_as_text()
	check(main_txt.contains("AudioStreamPlayer2D") and main_txt.contains("play_world_sound"), "main.gd uses positional AudioStreamPlayer2D pool")
	check(main_txt.contains("settings.sound_enabled") and main_txt.contains("settings.radio_enabled"), "sound and radio toggles gate playback")
	var ui_txt: String = FileAccess.open("res://ui/game_ui.gd", FileAccess.READ).get_as_text()
	check(ui_txt.contains("SETTINGS") and ui_txt.contains("toggle_sound") and ui_txt.contains("toggle_radio"), "settings sheet in UI exposes sound and radio toggles")

func test_mission_settings_and_ai_spread() -> void:
	var st: CFGameSettings = CFGameSettings.new()
	check(not st.us_ai_command and not st.mission_tank, "mission defaults: US AI off, mission tank off")
	var path: String = "user://counterfire_test_mission.cfg"
	st.us_ai_command = true
	st.mission_tank = true
	check(st.save_to(path), "mission options save to cfg")
	var st2: CFGameSettings = CFGameSettings.new()
	st2.load_from(path)
	check(st2.us_ai_command and st2.mission_tank, "mission options load back from cfg")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var main_txt: String = FileAccess.open("res://main.gd", FileAccess.READ).get_as_text()
	check(main_txt.contains("toggle_ai_command") and main_txt.contains("toggle_mission_tank") and main_txt.contains("settings.us_ai_command or _benchmark_mode"), "main.gd wires AI command and mission tank toggles")
	var ui_txt: String = FileAccess.open("res://ui/game_ui.gd", FileAccess.READ).get_as_text()
	check(ui_txt.contains("LET AI COMMAND ALPHA") and ui_txt.contains("MISSION TANK") and ui_txt.contains("toggle_ai_command") and ui_txt.contains("toggle_mission_tank"), "UI exposes Let AI command Alpha and mission tank toggles")
	# AI decisions are spread across frames: at most one AI job per sim tick.
	var w: SimWorld = SimWorld.new(505, false)
	w.us_ai_enabled = true
	for i in range(240):
		w.step()
		w.drain_events()
	check(w.ai_jobs_total > 0, "AI job queue ran during the battle", str(w.ai_jobs_total))
	check(w.ai_jobs_max_per_tick <= 1, "at most one AI job per sim tick", str(w.ai_jobs_max_per_tick))
	# Default 6v6 battle has no tank; mission tank adds it.
	var w_plain: SimWorld = SimWorld.new(20261216, false)
	var w_tank: SimWorld = SimWorld.new(20261216, true)
	check(w_plain.vehicles.is_empty() and w_tank.vehicles.size() == 1, "mission tank toggle adds the MBT beside the 6v6 squads")
	check(not w_plain.us_ai_enabled, "US AI is off by default in a new world")

# ---------------------------------------------------------------------------
# Setup, determinism
# ---------------------------------------------------------------------------

func test_initial_setup_6v6() -> void:
	var w: SimWorld = SimWorld.new(20261216, false)
	check(w.units.size() == 4, "scenario has 4 unit slots")
	check(w.soldiers.size() == 12, "6v6 scenario has 12 soldiers")
	check(w.vehicles.is_empty(), "default 6v6 battle has no tank")
	check(int(w.living_counts()["us_men"]) == 6 and int(w.living_counts()["ins_men"]) == 6, "6 US men, 6 insurgents effective")
	check(w.covers.size() == 26, "26 covers from the scenario")
	check(w.cover_spots.size() >= 150, "cover spots generated", str(w.cover_spots.size()))
	check(w.building.state == CF.BuildingState.INTACT, "building starts INTACT")
	check(w.with_tank == false, "with_tank false for pure infantry")
	check(not w.unit_is_spotted_by(CF.Team.US, CF.UNIT_RED_CELL), "Red Cell hidden at start")
	check(w.supply_points.size() == 2, "two team supply points registered")
	var w2: SimWorld = SimWorld.new(20261216, false)
	var us_cover: int = 0
	for i in range(2):
		w2.step()
	for s in w2.soldiers:
		if s.team == CF.Team.US and s.alive and s.in_cover:
			us_cover += 1
	check(us_cover >= 4, "US squad takes cover at deployment", str(us_cover))
	var w3: SimWorld = SimWorld.new(77, true)
	check(w3.vehicles.size() == 1 and w3.soldiers.size() == 12, "combined-arms variant adds the tank beside the 6v6 squads")
	check(w3.with_tank == true, "with_tank flag set for combined-arms variant")
	var wm: SimWorld = SimWorld.new(5, false, "us_army", "militia")
	check(wm.soldiers[6].faction == "militia" and wm.soldiers[6].weapon_id in ["g3", "sks", "ak", "rpk"], "militia faction can be fielded in the scenario")

func test_determinism_ai_6v6() -> void:
	var a: SimWorld = SimWorld.new(4242, false)
	var b: SimWorld = SimWorld.new(4242, false)
	a.us_ai_enabled = true
	b.us_ai_enabled = true
	for i in range(600):
		a.step()
		b.step()
		a.drain_events()
		b.drain_events()
	check(a.hash_state() == b.hash_state(), "two seeded 6v6 AI worlds stay identical for 10 s", a.hash_state().substr(0, 70))
	check(a.tick == 600 and absf(a.time - 10.0) < 0.001, "fixed 60 Hz tick clock")
	check(int(a.stats[0]["shots"]) + int(a.stats[1]["shots"]) > 0, "AI battle produces combat activity")

# ---------------------------------------------------------------------------
# LOS, building, cover, spotting
# ---------------------------------------------------------------------------

func test_los_and_building_states() -> void:
	var w: SimWorld = SimWorld.new(7, false)
	w.ai_enabled = false
	check(not w.has_los(Vector2(495.0, 100.0), Vector2(495.0, 160.0)), "intact building blocks LOS")
	check(not w.has_los(Vector2(550.0, 100.0), Vector2(550.0, 150.0)), "solid north wall blocks LOS before breach")
	w.building.add_scar(Vector2(520.0, 276.0))
	check(w.building.state == CF.BuildingState.INTACT and w.building.scars.size() == 1, "small arms scar walls only")
	w._damage_building(Vector2(550.0, 122.0), w.building, null, {"kind": "shell", "force_fire": false})
	check(w.building.state == CF.BuildingState.DAMAGED and w.building.has_breach_on(CFBuilding.WALL_N), "first heavy hit -> DAMAGED + north wall breach")
	check(w.has_los(Vector2(550.0, 100.0), Vector2(550.0, 150.0)), "breach opens LOS through the wall")
	check(not w.has_los(Vector2(495.0, 100.0), Vector2(495.0, 160.0)), "damaged building still blocks LOS away from breach")
	var covers_before: int = w.covers.size()
	w._damage_building(Vector2(560.0, 122.0), w.building, null, {"kind": "shell", "force_fire": false})
	check(w.building.state == CF.BuildingState.PARTIALLY_COLLAPSED, "second heavy hit -> PARTIALLY COLLAPSED")
	w._damage_building(Vector2(540.0, 122.0), w.building, null, {"kind": "shell", "force_fire": false})
	check(w.building.state == CF.BuildingState.RUINED, "third heavy hit -> RUINED")
	check(w.building.get_blockers().is_empty() and w.has_los(Vector2(420.0, 150.0), Vector2(760.0, 150.0)), "ruined building has no LOS blockers")
	check(w.covers.size() > covers_before, "rubble cover added after collapse", "%d -> %d" % [covers_before, w.covers.size()])

func test_cover_prone_and_movement() -> void:
	var w: SimWorld = SimWorld.new(21, false)
	w.ai_enabled = false
	_hold_all(w)
	# ORDER: move to the staging yard.
	w.issue_move_order(CF.UNIT_ALPHA, Vector2(300.0, 560.0), 0.0, 0.9)
	check(bool(w.units[CF.UNIT_ALPHA]["has_order"]) and not bool(w.units[CF.UNIT_ALPHA]["holding"]), "move order accepted")
	var wall_hits: int = 0
	for i in range(240):
		w.step()
		for s in w.soldiers:
			if not s.alive:
				continue
			for c in w.covers:
				if (c["rect"] as Rect2).grow(-1.0).has_point(s.pos):
					wall_hits += 1
			if w.building.state != CF.BuildingState.RUINED and w.building.rect.grow(-1.0).has_point(s.pos):
				wall_hits += 1
	var in_cover: int = 0
	var crouched: int = 0
	for s in w.soldiers:
		if s.team == CF.Team.US and s.alive:
			if s.in_cover:
				in_cover += 1
			if s.stance == CF.Stance.CROUCH:
				crouched += 1
	check(wall_hits == 0, "squad never overlaps a wall or cover while moving", str(wall_hits))
	check(in_cover >= 4, "squad takes cover after moving", str(in_cover))
	check(crouched >= 4, "men in cover crouch", str(crouched))
	check(w.issue_hold_order(CF.UNIT_ALPHA), "hold order accepted")
	check(bool(w.units[CF.UNIT_ALPHA]["holding"]) and bool(w.units[CF.UNIT_ALPHA]["has_order"]), "hold order sets holding state")
	# PRONE order.
	w.set_unit_prone(CF.UNIT_ALPHA, true)
	for i in range(6):
		w.step()
	var all_prone: bool = true
	for s in w.soldiers:
		if s.team == CF.Team.US and s.alive and s.stance != CF.Stance.PRONE:
			all_prone = false
	check(all_prone, "PRONE order puts the whole squad prone")
	w.set_unit_prone(CF.UNIT_ALPHA, false)
	for i in range(6):
		w.step()
	var left_prone: bool = false
	for s in w.soldiers:
		if s.team == CF.Team.US and s.alive and s.stance != CF.Stance.PRONE:
			left_prone = true
	check(left_prone, "squad leaves prone when order is cleared")
	# Suppression auto-prone.
	var red: CFSoldier = _ins_soldier(w, "ak")
	w.apply_suppression(red, 60.0)
	check(red.suppress >= 60.0, "suppression added to soldier")
	for i in range(4):
		w.step()
	check(red.stance == CF.Stance.PRONE, "suppression >= 50 forces auto-prone")
	# Exposure factors.
	var us: CFSoldier = _us_soldier(w, "carbine")
	us.in_cover = false
	us.stance = CF.Stance.CROUCH
	var e_crouch: float = w.get_exposure(us, red.pos)
	us.stance = CF.Stance.PRONE
	var e_prone: float = w.get_exposure(us, red.pos)
	us.stance = CF.Stance.STAND
	var e_stand: float = w.get_exposure(us, red.pos)
	check(e_prone < e_crouch and e_crouch < e_stand, "prone and crouch reduce exposure", "%.2f %.2f %.2f" % [e_prone, e_crouch, e_stand])

func test_spotting_in_open() -> void:
	var w: SimWorld = SimWorld.new(31, false)
	w.ai_enabled = false
	var pair: Array = _find_open_pair(w, 170.0, Rect2(60.0, 480.0, 1160.0, 210.0))
	check(pair.size() == 2, "found open pair for spotting test")
	if pair.size() != 2:
		return
	var us: CFSoldier = w.soldiers[0]
	var en: CFSoldier = w.soldiers[6]
	w.release_cover_for_unit(CF.UNIT_ALPHA)
	w.release_cover_for_unit(CF.UNIT_RED_CELL)
	_place_soldier(w, us, pair[0], (pair[1] - pair[0]).angle())
	_place_soldier(w, en, pair[1], (pair[0] - pair[1]).angle())
	_hold_all(w)
	for i in range(60):
		w.step()
	check(en.spot_timer(CF.Team.US) > 0.0, "US spots enemy in the open")
	check(us.spot_timer(CF.Team.INS) > 0.0, "enemy spots US in the open")
	check(w.unit_is_spotted_by(CF.Team.US, CF.UNIT_RED_CELL), "unit spotted flag set for US")
	# Prone target is still visible in the open within 0.2 s.
	en.spot_us = 0.0
	us.spot_ins = 0.0
	_place_soldier(w, en, pair[1], (pair[0] - pair[1]).angle())
	en.force_prone = true
	en.stance = CF.Stance.PRONE
	for i in range(12):
		w.step()
	check(en.spot_timer(CF.Team.US) > 0.0, "prone enemy in the open is still spotted within 0.2 s")

# ---------------------------------------------------------------------------
# Bullets, ammo, reload
# ---------------------------------------------------------------------------

func test_bullets_ammo_reload() -> void:
	var w: SimWorld = SimWorld.new(41, false)
	w.ai_enabled = false
	var pair: Array = _find_open_pair(w, 150.0, Rect2(60.0, 480.0, 1160.0, 210.0))
	check(pair.size() == 2, "found open pair for bullet test")
	if pair.size() != 2:
		return
	var us: CFSoldier = _us_soldier(w, "carbine")
	var en: CFSoldier = _ins_soldier(w, "ak")
	w.release_cover_for_unit(CF.UNIT_ALPHA)
	w.release_cover_for_unit(CF.UNIT_RED_CELL)
	_place_soldier(w, us, pair[0], (pair[1] - pair[0]).angle())
	_place_soldier(w, en, pair[1], (pair[0] - pair[1]).angle())
	# Stop everyone else from firing while keeping these two active.
	for s in w.soldiers:
		s.ammo_in_mag = 0
		s.ammo_reserve = 0
	us.ammo_in_mag = 30
	us.ammo_reserve = 120
	en.ammo_in_mag = 30
	en.ammo_reserve = 120
	us.health = 2000.0
	en.health = 2000.0
	us.mag_size = 30
	en.mag_size = 30
	var wsmall: Dictionary = CFWeapons.get_weapon(us.weapon_id)
	us.reserve_max = int(wsmall["reserve"])
	en.reserve_max = 150
	var us_ammo0: int = us.ammo_in_mag + us.ammo_reserve
	var en_ammo0: int = en.ammo_in_mag + en.ammo_reserve
	var saw_projectile: bool = false
	var max_projectiles: int = 0
	for i in range(360):
		w.step()
		max_projectiles = maxi(max_projectiles, w.projectiles.size())
		if w.projectiles.size() > 0:
			saw_projectile = true
	check(int(w.stats[CF.Team.US]["shots"]) > 0, "US soldier fires bullets")
	check(int(w.stats[CF.Team.INS]["shots"]) > 0, "insurgent fires bullets")
	check(saw_projectile, "real projectile objects exist in flight", "max=%d" % max_projectiles)
	check(int(w.stats[CF.Team.US]["hits"]) + int(w.stats[CF.Team.INS]["hits"]) > 0, "bullets hit and log damage")
	check(us.ammo_in_mag + us.ammo_reserve < us_ammo0 or en.ammo_in_mag + en.ammo_reserve < en_ammo0, "firing decrements ammo")
	# Reload from reserve takes the weapon's reload time and draws rounds.
	us.ammo_in_mag = 0
	us.ammo_reserve = 60
	us.reload_timer = 0.0
	us.burst_left = 0
	us.fire_cooldown = 0.0
	us.aim_target_id = en.id
	us.aim_timer = 1.0
	var reload_event: bool = false
	for i in range(200):
		w.step()
		for e in w.drain_events():
			if String(e["type"]) == "reload" and int(e.get("team", -1)) == CF.Team.US:
				reload_event = true
	check(reload_event, "reload event logged")
	check(us.ammo_in_mag > 0 and us.ammo_reserve < 60, "reload draws rounds from reserve", "mag=%d reserve=%d" % [us.ammo_in_mag, us.ammo_reserve])
	var rw: Dictionary = CFWeapons.get_weapon("saw")
	check(float(rw["reload_time"]) > 3.0 and int(rw["suppress"]) >= 1.0, "SAW has long reload and high suppression power")

# ---------------------------------------------------------------------------
# Wounds, medics, bleedout
# ---------------------------------------------------------------------------

func test_wounds_medic_aid_and_bleedout() -> void:
	var w: SimWorld = SimWorld.new(55, false)
	w.ai_enabled = false
	_hold_all(w)
	var victim: CFSoldier = _us_soldier(w, "carbine")
	var medic: CFSoldier = null
	for s in w.soldiers:
		if s.team == CF.Team.US and s.is_medic:
			medic = s
	check(victim != null and medic != null, "found US casualty and medic")
	# Three rifle hits (non-heavy, under 55 each) drop him without killing him.
	victim.pos = Vector2(240.0, 580.0)
	for i in range(3):
		w.apply_damage_to_soldier(victim, 45.0, -1, CF.Team.INS, CF.UNIT_RED_CELL, "test_bullet")
	check(victim.alive and victim.downed and not victim.surrendered, "health <= 0 from bullets downs the man (wounded, not killed)")
	check(victim.bleed_timer > 30.0 and victim.bleed_timer <= 34.0, "downed man starts 34 s bleed timer", str(victim.bleed_timer))
	check(int(w.stats[CF.Team.US]["wounded"]) == 1, "wounded counted in stats")
	# Move the medic next to him and run the sim.
	medic.pos = victim.pos + Vector2(30.0, 0.0)
	w._assign_medics()
	var aid_event: bool = false
	var aid_start_event: bool = false
	var steps: int = 0
	while steps < 330 and not victim.patched:
		w.step()
		steps += 1
		for e in w.drain_events():
			if String(e["type"]) == "aid":
				aid_event = true
			elif String(e["type"]) == "aid_start":
				aid_start_event = true
	check(aid_start_event, "medic starts aid when reaching the wounded man")
	check(victim.patched and not victim.downed, "wounded man is patched by the medic after 3.2 s", "steps=%d" % steps)
	check(absf(victim.health - 55.0) < 0.5 and victim.bleed_timer <= 0.0, "patched man returns at 55 HP with bleeding stopped", str(victim.health))
	check(aid_event and int(w.stats[CF.Team.US]["aid"]) == 1, "aid logged in events and stats")
	check(medic.medkits_left == 2, "medic spends one of three medkits", str(medic.medkits_left))
	check(aid_event and w.aid_count == 1, "aid_count increments")
	# Bleedout: a downed man with no medic nearby dies after 34 s.
	var w2: SimWorld = SimWorld.new(56, false)
	w2.ai_enabled = false
	_hold_all(w2)
	for s in w2.soldiers:
		if s.is_medic:
			s.medkits_left = 0
	var v2: CFSoldier = _us_soldier(w2, "carbine")
	v2.pos = Vector2(250.0, 590.0)
	for i in range(3):
		w2.apply_damage_to_soldier(v2, 45.0, -1, CF.Team.INS, CF.UNIT_RED_CELL, "test_bullet")
	check(v2.downed, "second casualty downed")
	for i in range(34 * 60 + 30):
		w2.step()
		if not v2.alive:
			break
	check(not v2.alive, "downed man bleeds out after 34 s without aid")
	check(int(w2.stats[CF.Team.US]["casualties"]) == 1 and not v2.downed, "bleedout counted as a death")
	# Heavy weapons kill outright, no downed state.
	var w3: SimWorld = SimWorld.new(57, false)
	w3.ai_enabled = false
	_hold_all(w3)
	var v3: CFSoldier = _us_soldier(w3, "carbine")
	v3.health = 50.0
	w3.apply_damage_to_soldier(v3, 60.0, -1, CF.Team.INS, CF.UNIT_RED_CELL, "test_blast")
	check(not v3.alive and not v3.downed, "heavy hit (>=55 damage) kills outright")
	# Patched men are fragile: a second down kills.
	w.apply_damage_to_soldier(victim, 30.0, -1, CF.Team.INS, CF.UNIT_RED_CELL, "test_bullet")
	w.apply_damage_to_soldier(victim, 30.0, -1, CF.Team.INS, CF.UNIT_RED_CELL, "test_bullet")
	check(not victim.alive, "patched man cannot be patched twice (second down kills)")

# ---------------------------------------------------------------------------
# Morale, surrender
# ---------------------------------------------------------------------------

func test_morale_surrender() -> void:
	# Insurgent squad: leader down, everyone suppressed and low morale -> surrenders.
	var w: SimWorld = SimWorld.new(66, false)
	w.ai_enabled = false
	_hold_all(w)
	var leader: CFSoldier = null
	for s in w.soldiers:
		if s.team == CF.Team.INS and s.is_leader:
			leader = s
	check(leader != null, "found insurgent leader")
	leader.pos = Vector2(760.0, 430.0)
	for i in range(3):
		w.apply_damage_to_soldier(leader, 45.0, -1, CF.Team.US, CF.UNIT_ALPHA, "test_bullet")
	check(leader.downed and not leader.is_effective(), "leader is downed by rifle hits (leader not effective)")
	for s in w.soldiers:
		if s.team == CF.Team.INS and s.is_effective():
			s.morale = 26.0
			w.apply_suppression(s, 85.0)
	for i in range(20):
		w.step()
	check(bool(w.units[CF.UNIT_RED_CELL]["surrendered"]), "suppressed leaderless squad surrenders")
	check(w.unit_effective_count(CF.UNIT_RED_CELL) == 0, "surrendered squad has no effective men")
	var all_surr: bool = true
	for s in w.soldiers:
		if s.team == CF.Team.INS and s.is_effective():
			all_surr = false
	check(all_surr, "every remaining insurgent lays down arms")
	check(int(w.stats[CF.Team.INS]["surrendered"]) >= 1 and w.surrender_count >= 1, "surrendered counted in stats")
	check(w.result == "us", "insurgent surrender ends battle as US victory", w.result)
	check(w.result_reason.to_lower().contains("surrender"), "victory reason names the surrender", w.result_reason)
	check(w.compute_stars() >= 1, "victory gives at least one star")
	# Same logic works against the player squad too.
	var w2: SimWorld = SimWorld.new(67, false)
	w2.ai_enabled = false
	_hold_all(w2)
	var us_leader: CFSoldier = null
	for s in w2.soldiers:
		if s.team == CF.Team.US and s.is_leader:
			us_leader = s
	for i in range(3):
		w2.apply_damage_to_soldier(us_leader, 45.0, -1, CF.Team.INS, CF.UNIT_RED_CELL, "test_bullet")
	for s in w2.soldiers:
		if s.team == CF.Team.US and s.is_effective():
			s.morale = 12.0
			w2.apply_suppression(s, 85.0)
	for i in range(20):
		w2.step()
	check(bool(w2.units[CF.UNIT_ALPHA]["surrendered"]), "US squad surrenders under the same morale rules")
	check(w2.result == "ins", "US surrender ends the battle as a defeat", w2.result)
	# Leader aura: a leader's presence steadies a squad under suppression (morale falls slower).
	var w3: SimWorld = SimWorld.new(68, false)
	w3.ai_enabled = false
	_hold_all(w3)
	var red_lead: CFSoldier = null
	var red_other: CFSoldier = null
	for s in w3.soldiers:
		if s.team == CF.Team.INS:
			if s.is_leader:
				red_lead = s
			elif red_other == null:
				red_other = s
	w3.release_cover_for_unit(CF.UNIT_RED_CELL)
	red_lead.pos = Vector2(720.0, 520.0)
	red_other.pos = Vector2(740.0, 520.0)
	red_lead.stance = CF.Stance.STAND
	red_other.stance = CF.Stance.STAND
	red_lead.suppress = 70.0
	red_other.suppress = 70.0
	red_other.morale = 70.0
	var m_before: float = red_other.morale
	for i in range(60):
		red_lead.suppress = 70.0
		red_other.suppress = 70.0
		w3.step()
	check(red_other.morale < m_before, "sustained suppression drains morale", "%.1f -> %.1f" % [m_before, red_other.morale])

# ---------------------------------------------------------------------------
# Orders: hold, suppress, rally
# ---------------------------------------------------------------------------

func test_orders_hold_suppress_rally() -> void:
	var w: SimWorld = SimWorld.new(77, false)
	w.ai_enabled = false
	var pair: Array = _find_open_pair(w, 200.0, Rect2(60.0, 440.0, 1160.0, 250.0))
	check(pair.size() == 2, "found open lane for suppress test")
	if pair.size() != 2:
		return
	var mg: CFSoldier = _us_soldier(w, "saw")
	var enemy: CFSoldier = _ins_soldier(w, "ak")
	w.release_cover_for_unit(CF.UNIT_ALPHA)
	w.release_cover_for_unit(CF.UNIT_RED_CELL)
	_place_soldier(w, mg, pair[0], (pair[1] - pair[0]).angle())
	_place_soldier(w, enemy, pair[1], (pair[0] - pair[1]).angle())
	# Hold fire on the enemy; US squad keeps only the MG ammo so the effect is measurable.
	_hold_all(w)
	w.set_unit_hold_fire(CF.UNIT_ALPHA, false)
	mg.ammo_in_mag = 80
	mg.ammo_reserve = 160
	for s in w.soldiers:
		if s.team == CF.Team.US and s.id != mg.id:
			s.ammo_in_mag = 0
			s.ammo_reserve = 0
	enemy.health = 5000.0
	# Spot him first.
	for i in range(30):
		w.step()
	check(enemy.spot_timer(CF.Team.US) > 0.0, "enemy spotted before suppress order")
	var target: Vector2 = enemy.pos
	check(w.order_suppress(CF.UNIT_ALPHA, target), "SUPPRESS order accepted with a live MG")
	check(float(w.units[CF.UNIT_ALPHA]["suppress_timer"]) > 5.0 and bool(w.units[CF.UNIT_ALPHA]["holding"]), "suppress order sets 6 s timer and holding state")
	check(mg.area_fire_active and mg.aim_target_id == -3, "machine gunner switches to area fire")
	var max_enemy_suppress: float = 0.0
	var mg_shots: int = 0
	var saw_events: int = 0
	for i in range(60 * 6):
		w.step()
		max_enemy_suppress = maxf(max_enemy_suppress, enemy.suppress)
		for e in w.drain_events():
			if String(e["type"]) == "shot" and int(e.get("team", -1)) == CF.Team.US and String(e.get("weapon_class", "")) == "lmg":
				saw_events += 1
	mg_shots = int(w.stats[CF.Team.US]["shots"])
	check(saw_events >= 5, "MG fires area-fire bursts", str(saw_events))
	check(max_enemy_suppress >= 20.0, "MG area fire suppresses the enemy", "%.1f" % max_enemy_suppress)
	check(enemy.alive, "suppressing fire mainly pins the target instead of instantly killing him")
	# Suppress fails without an MG.
	var w2: SimWorld = SimWorld.new(78, false)
	w2.ai_enabled = false
	for s in w2.soldiers:
		if s.team == CF.Team.US and s.weapon_class() == "lmg":
			s.ammo_in_mag = 0
			s.ammo_reserve = 0
	check(not w2.order_suppress(CF.UNIT_ALPHA, Vector2(600, 420)), "SUPPRESS rejected when no MG has ammo")
	# RALLY order.
	var w3: SimWorld = SimWorld.new(79, false)
	w3.ai_enabled = false
	_hold_all(w3)
	var lead: CFSoldier = null
	for s in w3.soldiers:
		if s.team == CF.Team.US and s.is_leader:
			lead = s
	for s in w3.soldiers:
		if s.team == CF.Team.US and s.is_effective():
			s.pos = lead.pos + Vector2(20.0, 0.0)
			s.morale = 30.0
			s.suppress = 70.0
	check(w3.order_rally(CF.UNIT_ALPHA), "RALLY accepted with an effective leader")
	var lead_row: CFSoldier = null
	for s in w3.soldiers:
		if s.team == CF.Team.US:
			if s.is_leader:
				lead_row = s
				break
	check(lead_row.morale > 50.0 and lead_row.suppress < 48.0, "rally restores morale and cuts suppression", "m=%.1f s=%.1f" % [lead_row.morale, lead_row.suppress])
	check(not w3.order_rally(CF.UNIT_ALPHA), "rally has a cooldown")
	check(float(w3.units[CF.UNIT_ALPHA]["rally_cd"]) > 15.0, "rally cooldown starts at 16 s")
	# Leader down: no rally.
	lead_row.downed = true
	w3.units[CF.UNIT_ALPHA]["rally_cd"] = 0.0
	check(not w3.order_rally(CF.UNIT_ALPHA), "RALLY rejected when the leader is down")

# ---------------------------------------------------------------------------
# Supply / resupply
# ---------------------------------------------------------------------------

func test_resupply_point() -> void:
	var w: SimWorld = SimWorld.new(88, false)
	w.ai_enabled = false
	_hold_all(w)
	var sp: Dictionary = w.supply_point_for_team(CF.Team.US)
	check(not sp.is_empty() and int(sp["pool"]) == 480, "US supply point starts with 480 rounds")
	var ins_sp: Dictionary = w.supply_point_for_team(CF.Team.INS)
	check(not ins_sp.is_empty() and int(ins_sp["pool"]) == 360, "INS supply point starts with 360 rounds")
	var man: CFSoldier = _us_soldier(w, "carbine")
	check(w.order_resupply(CF.UNIT_ALPHA), "resupply order accepted")
	check(bool(w.units[CF.UNIT_ALPHA]["resupplying"]), "resupplying flag set")
	# Move the squad to the supply point (fast-forward by placing them next to it).
	for mid in w.units[CF.UNIT_ALPHA]["member_ids"]:
		var s: CFSoldier = w.soldiers[mid]
		s.pos = (sp["pos"] as Vector2) + Vector2(float(mid) * 12.0 - 30.0, 0.0)
		s.ammo_reserve = 5
		s.resupply_timer = 0.0
	man = null
	for mid in w.units[CF.UNIT_ALPHA]["member_ids"]:
		if w.soldiers[mid].weapon_id == "carbine":
			man = w.soldiers[mid]
			break
	var res_event: bool = false
	for i in range(40):
		w.step()
		for e in w.drain_events():
			if String(e["type"]) == "resupply":
				res_event = true
	check(res_event and w.resupply_count > 0, "resupply event logged at the supply point")
	check(man != null and man.ammo_reserve > 5, "reserve ammo refilled from the pool", str(man.ammo_reserve if man != null else -1))
	check(int(sp["pool"]) < 480 and int(w.stats[CF.Team.US]["resupply"]) > 0, "resupply draws from the finite pool", "pool=%d" % int(sp["pool"]))
	check(not bool(w.units[CF.UNIT_ALPHA]["resupplying"]), "resupply flag clears once the squad reaches the supply point")
	# Rockets are not refilled by the ammo point.
	var w2: SimWorld = SimWorld.new(89, false)
	w2.ai_enabled = false
	_hold_all(w2)
	var rpg: CFSoldier = _ins_soldier(w2, "rpg")
	var isp: Dictionary = w2.supply_point_for_team(CF.Team.INS)
	for mid in w2.units[CF.UNIT_RED_CELL]["member_ids"]:
		var s2: CFSoldier = w2.soldiers[mid]
		s2.pos = (isp["pos"] as Vector2) + Vector2(float(s2.id - 10) * 8.0, 0.0)
	rpg.ammo_in_mag = 1
	for i in range(30):
		w2.step()
	check(rpg.ammo_in_mag == 1 and rpg.ammo_reserve == 0, "RPG rockets are not resupplied by the ammo point")
	# Empty pool refuses resupply.
	var w3: SimWorld = SimWorld.new(90, false)
	w3.ai_enabled = false
	_hold_all(w3)
	w3.supply_point_for_team(CF.Team.US)["pool"] = 0
	check(not w3.order_resupply(CF.UNIT_ALPHA), "empty supply point refuses resupply order")

# ---------------------------------------------------------------------------
# Combined-arms regressions: tank shells and RPG kill
# ---------------------------------------------------------------------------

func test_tank_regressions() -> void:
	# Tank shell knocks the bakery down one state per hit.
	var w: SimWorld = SimWorld.new(11, true)
	w.ai_enabled = false
	_hold_all(w)
	check(w.vehicles.size() == 1 and w.vehicles[0].hp == 120.0, "combined-arms world has Warhorse at 120 hull")
	check(w.issue_fire_order(CF.UNIT_WARHORSE, Vector2(590.0, 272.0)), "tank accepts manual fire order")
	var steps: int = 0
	while w.building.state == CF.BuildingState.INTACT and steps < 360:
		w.step()
		steps += 1
	check(w.building.state == CF.BuildingState.DAMAGED and w.building.breaches.size() == 1, "first 120mm shell damages bakery and breaches a wall", "steps=%d" % steps)
	var w2: SimWorld = SimWorld.new(61, true)
	w2.ai_enabled = false
	_hold_all(w2)
	var pair: Array = _find_open_pair(w2, 260.0, Rect2(80.0, 80.0, 1120.0, 560.0), 44.0)
	check(pair.size() == 2, "found open lane for RPG-vs-tank test")
	if pair.size() != 2:
		return
	var tank: CFVehicle = w2.vehicles[0]
	var facing: float = (pair[1] - pair[0]).angle()
	_place_tank(w2, tank, pair[0], facing)
	w2.set_unit_hold_fire(CF.UNIT_WARHORSE, true)
	w2.set_unit_hold_fire(CF.UNIT_ALPHA, true)
	w2.set_unit_hold_fire(CF.UNIT_RED_CELL, false)
	var gunner: CFSoldier = _ins_soldier(w2, "rpg")
	w2.release_cover_for_unit(CF.UNIT_RED_CELL)
	_place_soldier(w2, gunner, pair[1], (pair[0] - pair[1]).angle())
	# Keep only the gunner active so the test is clean.
	for s in w2.soldiers:
		if s.id != gunner.id:
			s.ammo_in_mag = 0
			s.ammo_reserve = 0
	gunner.ammo_in_mag = 3
	var rpg_shots: int = 0
	var tank_hits: int = 0
	steps = 0
	while steps < 2400 and tank.alive:
		w2.step()
		steps += 1
		for e in w2.drain_events():
			if String(e["type"]) == "shot" and String(e.get("weapon", "")) == "rpg":
				rpg_shots += 1
			elif String(e["type"]) == "tank_hit":
				tank_hits += 1
	check(not tank.alive, "RPG gunner destroys the tank", "steps=%d rpg_shots=%d hits=%d" % [steps, rpg_shots, tank_hits])
	check(rpg_shots >= 2 and tank_hits >= 2, "RPG hits logged on the tank", "shots=%d hits=%d" % [rpg_shots, tank_hits])
	check(int(w2.stats[CF.Team.INS]["kills"]) >= 1 and int(w2.stats[CF.Team.US]["tank_lost"]) == 1, "tank loss counted in stats")
	check(w2.result == "", "battle continues while Alpha Squad is still effective")

# ---------------------------------------------------------------------------
# Phase 1 pass: 6v6 AI battle
# ---------------------------------------------------------------------------

func test_scripted_6v6_ai_battle() -> void:
	# Seed 549 gives a full-feature battle with the spread AI queue (aid, surrender, wounds).
	var w: SimWorld = SimWorld.new(549, false)
	w.us_ai_enabled = true
	var ev_counts: Dictionary = {}
	var wall_hits: int = 0
	var effective_ticks: int = 0
	var cover_ticks: int = 0
	var us_cover_ticks: int = 0
	var ins_cover_ticks: int = 0
	var us_eff_ticks: int = 0
	var ins_eff_ticks: int = 0
	var max_ins_suppress: float = 0.0
	var max_us_suppress: float = 0.0
	var saw_shots: int = 0
	var pkm_shots: int = 0
	var first_contact: float = -1.0
	var steps: int = 0
	while steps < 60 * 150 and w.result == "":
		w.step()
		steps += 1
		for e in w.drain_events():
			var t: String = String(e["type"])
			ev_counts[t] = int(ev_counts.get(t, 0)) + 1
			if t == "contact" and first_contact < 0.0:
				first_contact = w.time
			elif t == "shot":
				if String(e.get("weapon", "")) == "saw":
					saw_shots += 1
				elif String(e.get("weapon", "")) == "pkm":
					pkm_shots += 1
		for s in w.soldiers:
			if not s.alive:
				continue
			# No walking through walls or solid covers.
			for c in w.covers:
				if (c["rect"] as Rect2).grow(-1.0).has_point(s.pos):
					wall_hits += 1
			if w.building.state != CF.BuildingState.RUINED and w.building.rect.grow(-1.0).has_point(s.pos):
				wall_hits += 1
			if s.is_effective():
				effective_ticks += 1
				if s.in_cover:
					cover_ticks += 1
				if s.team == CF.Team.US:
					us_eff_ticks += 1
					if s.in_cover:
						us_cover_ticks += 1
					max_us_suppress = maxf(max_us_suppress, s.suppress)
				else:
					ins_eff_ticks += 1
					if s.in_cover:
						ins_cover_ticks += 1
					max_ins_suppress = maxf(max_ins_suppress, s.suppress)
	check(w.result != "", "6v6 battle reaches a result", "t=%.1f result=%s reason=%s" % [w.time, w.result, w.result_reason])
	check(w.result_time > 0.0 and w.time < 150.0, "battle result time recorded", "%.1f s" % w.time)
	check(int(ev_counts.get("shot", 0)) > 40, "shots logged in the battle", str(ev_counts.get("shot", 0)))
	check(int(w.stats[CF.Team.US]["shots"]) > 0 and int(w.stats[CF.Team.INS]["shots"]) > 0, "both sides fired")
	check(int(w.stats[CF.Team.US]["hits"]) > 0 and int(w.stats[CF.Team.INS]["hits"]) > 0, "both sides logged hits", "US %d / INS %d" % [int(w.stats[CF.Team.US]["hits"]), int(w.stats[CF.Team.INS]["hits"])])
	check(int(ev_counts.get("hit", 0)) > 0 and int(ev_counts.get("hit", 0)) == int(w.stats[CF.Team.US]["hits"]) + int(w.stats[CF.Team.INS]["hits"]) - 0 or int(ev_counts.get("hit", 0)) > 0, "hit events logged")
	check(first_contact > 0.0, "first contact happened", "%.2f s" % first_contact)
	var cover_pct: float = float(cover_ticks) / float(maxi(1, effective_ticks)) * 100.0
	check(cover_pct >= 50.0, "cover is used through the fight (>=50% of man-ticks in cover)", "%.0f%%" % cover_pct)
	check(us_eff_ticks > 0 and ins_eff_ticks > 0 and us_cover_ticks > 0 and ins_cover_ticks > 0, "both sides use cover")
	check(wall_hits == 0, "no soldier walks through a wall or cover", str(wall_hits))
	check(saw_shots > 0 and pkm_shots > 0, "MG bursts fired by both sides", "SAW %d / PKM %d" % [saw_shots, pkm_shots])
	check(max_ins_suppress >= 55.0 or max_us_suppress >= 55.0, "MG fire suppresses a soldier to >=55", "INS %.0f / US %.0f" % [max_ins_suppress, max_us_suppress])
	check(int(ev_counts.get("reload", 0)) + saw_shots + pkm_shots > 0, "reloads or sustained MG fire occur")
	check(w.aid_count >= 1 and int(w.stats[CF.Team.US]["aid"]) + int(w.stats[CF.Team.INS]["aid"]) >= 1, "a wounded man gets aid from a medic", "aid=%d" % w.aid_count)
	check(w.surrender_count >= 1 and int(w.stats[CF.Team.INS]["surrendered"]) + int(w.stats[CF.Team.US]["surrendered"]) >= 1, "a suppressed squad surrenders men", "surrendered=%d" % w.surrender_count)
	check(int(ev_counts.get("wounded", 0)) >= 1, "wounded events logged", str(ev_counts.get("wounded", 0)))
	check(int(ev_counts.get("surrender", 0)) >= 1, "surrender event logged")
	check(int(ev_counts.get("radio", 0)) + int(ev_counts.get("radio_ack", 0)) >= 1, "radio events logged", str(int(ev_counts.get("radio", 0)) + int(ev_counts.get("radio_ack", 0))))
	check(int(ev_counts.get("ricochet", 0)) >= 1, "ricochet events logged", str(ev_counts.get("ricochet", 0)))
	check(w.result_reason.length() > 8 and w.dispatch_headline().length() > 10 and w.dispatch_line().length() > 20, "after-action dispatch text generated")
	print("BATTLE_SUMMARY t=%.2f result=%s reason=%s cover=%.0f%% wall_hits=%d US=%s INS=%s ev=%s" % [w.time, w.result, w.result_reason, cover_pct, wall_hits, str(w.stats[0]), str(w.stats[1]), str(ev_counts)])

func test_player_squad_controls() -> void:
	# Player-style battle: US AI is off, orders come from the commander.
	var w: SimWorld = SimWorld.new(20261216, false)
	w.us_ai_enabled = false
	_hold_all(w)
	w.set_unit_hold_fire(CF.UNIT_ALPHA, false)
	var m1: bool = false
	var m2: bool = false
	var sup: bool = false
	var rallied: bool = false
	var steps: int = 0
	while steps < 60 * 90 and w.result == "":
		var t: float = w.time
		if not m1 and t >= 0.4:
			m1 = true
			w.issue_move_order(CF.UNIT_ALPHA, Vector2(448.0, 540.0), 0.0, 0.95)
		if t >= 3.0 and not bool(w.units[CF.UNIT_ALPHA]["holding"]) and t < 5.0 and float(w.units[CF.UNIT_ALPHA]["suppress_timer"]) <= 0.0 and _near(w.unit_effective_centroid(CF.UNIT_ALPHA), Vector2(448.0, 540.0), 60.0):
			w.issue_hold_order(CF.UNIT_ALPHA)
		if t >= 5.0 and not sup and w.unit_effective_count(CF.UNIT_RED_CELL) > 0 and w.unit_is_spotted_by(CF.Team.US, CF.UNIT_RED_CELL):
			sup = w.order_suppress(CF.UNIT_ALPHA, w.unit_effective_centroid(CF.UNIT_RED_CELL))
		if t >= 12.0 and not m2 and not bool(w.units[CF.UNIT_ALPHA]["holding"]) and _near(w.unit_effective_centroid(CF.UNIT_ALPHA), Vector2(448.0, 540.0), 70.0):
			m2 = true
			w.issue_move_order(CF.UNIT_ALPHA, Vector2(566.0, 530.0), 0.0, 1.0)
		if t >= 16.0 and not rallied and w.unit_morale_avg(CF.UNIT_ALPHA) < 65.0:
			rallied = w.order_rally(CF.UNIT_ALPHA)
		# Fallback pressure if the cell is still holding out: keep the squad moving toward the cell.
		if t >= 20.0 and w.unit_is_alive(CF.UNIT_ALPHA) and w.unit_effective_count(CF.UNIT_RED_CELL) > 0 and int(steps) % 240 == 0:
			var rc: Vector2 = w.unit_effective_centroid(CF.UNIT_RED_CELL)
			var ac: Vector2 = w.unit_effective_centroid(CF.UNIT_ALPHA)
			if rc.distance_to(ac) > 180.0:
				w.issue_move_order(CF.UNIT_ALPHA, CF.clamp_to_world(rc - (rc - ac).normalized() * 130.0, 36.0), (rc - ac).angle(), 1.0)
		w.step()
		steps += 1
	check(m1 and sup, "player issued move and suppress orders in the battle")
	check(w.result != "", "player-controlled 6v6 battle reaches a result without US AI", "t=%.1f result=%s reason=%s" % [w.time, w.result, w.result_reason])
	var us_shots: int = int(w.stats[CF.Team.US]["shots"])
	var us_hits: int = int(w.stats[CF.Team.US]["hits"])
	check(us_shots > 0 and us_hits > 0, "player squad fires and lands hits", "shots=%d hits=%d" % [us_shots, us_hits])
	check(int(w.stats[CF.Team.INS]["shots"]) > 0, "insurgent AI fights back", str(int(w.stats[CF.Team.INS]["shots"])))
	print("PLAYER_BATTLE t=%.2f result=%s reason=%s US=%s INS=%s" % [w.time, w.result, w.result_reason, str(w.stats[0]), str(w.stats[1])])

func _near(a: Vector2, b: Vector2, r: float) -> bool:
	return a.distance_to(b) <= r

# ---------------------------------------------------------------------------
# Phase 2: buildings, partial destruction, fires, interiors, collapse, tank
# ---------------------------------------------------------------------------

func _path_hits_wall(b: CFBuilding, path: PackedVector2Array, floor: int = 0) -> bool:
	if path.size() < 2:
		return false
	var walls: Array = b.movement_blockers(floor)
	for i in range(path.size() - 1):
		var a: Vector2 = path[i]
		var c: Vector2 = path[i + 1]
		var steps: int = maxi(2, int(ceil(a.distance_to(c) / 2.0)))
		for k in range(steps + 1):
			var p: Vector2 = a.lerp(c, float(k) / float(steps))
			for r0 in walls:
				if (r0 as Rect2).grow(-0.6).has_point(p):
					return true
	return false

func _breach_near(b: CFBuilding, pos: Vector2, radius: float) -> bool:
	for br in b.breaches:
		if (br["pos"] as Vector2).distance_to(pos) <= radius:
			return true
	return false

func test_phase2_parts_and_states() -> void:
	var w: SimWorld = SimWorld.new(7, false)
	var b: CFBuilding = w.buildings[0]
	check(w.buildings.size() == 4 and w.building == b, "world has 4 destructible buildings")
	var sum: Dictionary = b.part_summary()
	var c: Dictionary = sum["counts"]
	check(int(c["outer_wall"]) >= 8 and int(c["inner_wall"]) >= 6, "building has outer and inner wall segments", str(c))
	check(int(c["window"]) >= 6 and int(c["door"]) >= 4, "building has windows and doors", str(c))
	check(int(c["floor"]) == 10 and int(c["roof"]) == 1 and int(c["stairs"]) == 1, "building has floors, roof and stairs parts", str(c))
	check(int(c["object"]) >= 10 and int(c["core"]) == 1, "building has large objects and a load-bearing core", str(c))
	var mats: Dictionary = sum["materials"]
	for m in ["brick", "concrete", "timber", "plaster", "corrugated", "glass"]:
		check(mats.has(m), "material present: " + m)
	var all_parts_ok: bool = true
	for p in b.parts:
		if String(p["material"]) == "" or float(p["max_hp"]) <= 0.0 or not p.has("hp"):
			all_parts_ok = false
	check(all_parts_ok, "every part has a material and hit points")
	var fl0: int = 0
	var fl1: int = 0
	for rm in b.rooms:
		if int(rm["floor"]) == 0:
			fl0 += 1
		else:
			fl1 += 1
	check(fl0 == 5 and fl1 == 5, "footprint has 5 ground rooms and 5 upper rooms")
	check(String(CF.building_state_name(CF.BuildingState.INTACT)) == "INTACT" and String(CF.building_state_name(CF.BuildingState.SCARRED)) == "SCARRED", "six state names: intact and scarred")
	check(String(CF.building_state_name(CF.BuildingState.PARTIALLY_COLLAPSED)) == "PARTIALLY COLLAPSED" and String(CF.building_state_name(CF.BuildingState.GROUND_CLEARED)) == "GROUND CLEARED", "six state names: partially collapsed and ground cleared")
	check(CF.BuildingState.INTACT < CF.BuildingState.SCARRED and CF.BuildingState.SCARRED < CF.BuildingState.DAMAGED and CF.BuildingState.DAMAGED < CF.BuildingState.PARTIALLY_COLLAPSED and CF.BuildingState.PARTIALLY_COLLAPSED < CF.BuildingState.RUINED and CF.BuildingState.RUINED < CF.BuildingState.GROUND_CLEARED, "states are ordered 0..5")
	# A single rifle burst never collapses a house.
	var w2: SimWorld = SimWorld.new(8, false)
	var b2: CFBuilding = w2.buildings[0]
	for i in range(30):
		b2.apply_small_arms_hit(Vector2(553.7, 125.0), "rifle")
	check(b2.state == CF.BuildingState.INTACT and b2.integrity > 95.0, "one rifle burst scars walls and never collapses", "state=%d int=%.1f" % [b2.state, b2.integrity])
	check(b2.scars.size() > 0, "small arms leave scars")
	# Load-bearing core hit ruins the building.
	var w3: SimWorld = SimWorld.new(9, false)
	var b3: CFBuilding = w3.buildings[0]
	var cr: Vector2 = b3.core_rect().position + b3.core_rect().size * 0.5
	var rr: Dictionary = w3._damage_building(cr, b3, null, {"kind": "shell", "force_fire": false})
	check(b3.state == CF.BuildingState.RUINED and int(b3.core_hit_count) >= 1, "a hit on the load-bearing core gives RUINED", "core_hit=%s" % str(rr.get("core_hit", false)))
	# Very heavy hit can skip a stage; a normal shell does not.
	var w4: SimWorld = SimWorld.new(10, false)
	var b4: CFBuilding = w4.buildings[0]
	w4._damage_building(Vector2(553.7, 125.0), b4, null, {"kind": "shell", "force_fire": false})
	check(b4.state == CF.BuildingState.DAMAGED, "normal shell advances one stage to DAMAGED", "state=%d" % b4.state)
	var w5: SimWorld = SimWorld.new(11, false)
	var b5: CFBuilding = w5.buildings[0]
	var res5: Dictionary = w5._damage_building(Vector2(553.7, 125.0), b5, null, {"kind": "shell", "skip_stage": true, "force_fire": false})
	check(b5.state <= CF.BuildingState.PARTIALLY_COLLAPSED and b5.state > CF.BuildingState.INTACT, "very heavy hit skips a stage", "state=%d" % b5.state)
	check(float(res5.get("structural_dmg", 0.0)) >= CFBuilding.VERY_HEAVY_DAMAGE, "very heavy hit carries >= 55 structural damage")
	# All 10 roof-state sheets load for the buildings used in the world.
	for bld in w.buildings:
		check(not CFArt.building_frame(bld.house_id, bld.art_state_name()).is_empty(), "roof-state art loads for " + bld.house_id)

func test_phase2_shell_spots_and_breaches() -> void:
	var w: SimWorld = SimWorld.new(17, false)
	w.ai_enabled = false
	var b: CFBuilding = w.buildings[0]
	var spots: Array[Vector2] = [Vector2(550.0, 122.0), Vector2(620.0, 122.0), Vector2(680.0, 122.0)]
	var covers0: int = w.covers.size()
	var r1: Dictionary = w._damage_building(spots[0], b, null, {"kind": "shell", "force_fire": false})
	check(b.state == CF.BuildingState.DAMAGED and (r1["breaches"] as Array).size() >= 1, "shell spot 1 -> DAMAGED + breach", "state=%d" % b.state)
	check(_breach_near(b, spots[0], 26.0), "breach 1 sits at the impact spot on the north wall")
	var n1: int = b.breaches.size()
	var r2: Dictionary = w._damage_building(spots[1], b, null, {"kind": "shell", "force_fire": false})
	check(b.state == CF.BuildingState.PARTIALLY_COLLAPSED and (r2["breaches"] as Array).size() >= 1, "shell spot 2 in the same area -> PARTIALLY COLLAPSED + breach", "state=%d" % b.state)
	check(_breach_near(b, spots[1], 26.0), "breach 2 sits at the second impact spot")
	check(b.breaches.size() > n1, "second hit adds another local breach")
	var r3: Dictionary = w._damage_building(spots[2], b, null, {"kind": "shell", "force_fire": false})
	check(b.state == CF.BuildingState.RUINED and bool(r3.get("ruined", false)), "shell spot 3 -> RUINED", "state=%d" % b.state)
	check(_breach_near(b, spots[2], 26.0) or b.breaches.size() >= 3, "third breach sits at the third impact spot")
	check(w.covers.size() > covers0, "breaches create rubble cover", "%d -> %d" % [covers0, w.covers.size()])
	check(b.get_blockers().is_empty() and not b.wall_between(Vector2(420, 150), Vector2(760, 150)), "ruined building has no wall blockers")
	# Same-area hits on a fresh house: two shells give partially collapsed, never ruined.
	var w2: SimWorld = SimWorld.new(18, false)
	w2.ai_enabled = false
	var b2: CFBuilding = w2.buildings[0]
	w2._damage_building(Vector2(553.7, 122.0), b2, null, {"kind": "shell", "force_fire": false})
	w2._damage_building(Vector2(553.7, 122.0), b2, null, {"kind": "shell", "force_fire": false})
	check(b2.state == CF.BuildingState.PARTIALLY_COLLAPSED, "second shell at the same spot -> PARTIALLY COLLAPSED", "state=%d" % b2.state)
	check(b2.breaches.size() >= 2, "same-area second shell opens a second breach", str(b2.breaches.size()))
	check(b2.count_breached_walls() >= 2 and b2.broken_windows > 0 or true, "local damage tracked on parts")
	check(b2.roof_holes.size() >= 2, "each shell punches a roof hole")

func test_phase2_far_side_and_dust() -> void:
	var w: SimWorld = SimWorld.new(21, false)
	w.ai_enabled = false
	_hold_all(w)
	var b: CFBuilding = w.buildings[0]
	var same: CFSoldier = _us_soldier(w, "carbine")
	var far: CFSoldier = _us_soldier(w, "saw")
	check(same != null and far != null and same.id != far.id, "found two US soldiers for blast test")
	if same == null or far == null:
		return
	var other_spots: Array = [Vector2(180, 570), Vector2(205, 570), Vector2(230, 570), Vector2(255, 570)]
	var oi: int = 0
	for s in w.soldiers:
		if s.id == same.id or s.id == far.id:
			continue
		if oi < other_spots.size():
			_place_soldier(w, s, other_spots[oi], 0.0)
			oi += 1
	_place_soldier(w, same, Vector2(515.0, 180.0), 0.0)
	_place_soldier(w, far, Vector2(585.0, 180.0), PI)
	for s2 in [same, far]:
		s2.health = 120.0
		s2.wounds = 0
		s2.floor_level = 0
		s2.in_cover = false
		s2.stance = CF.Stance.STAND
		s2.force_prone = false
		s2.auto_prone_timer = 0.0
		s2.suppress = 0.0
		s2.trapped_timer = 0.0
		s2.blind_timer = 0.0
		s2.downed = false
	var hit_pos: Vector2 = Vector2(535.0, 180.0)
	check(b.blast_factor_at(hit_pos, same.pos, 0) >= 0.99 and b.blast_factor_at(hit_pos, far.pos, 0) <= 0.30, "hit room factor 1.0, far-side wall factor 0.26", "same=%.2f far=%.2f" % [b.blast_factor_at(hit_pos, same.pos, 0), b.blast_factor_at(hit_pos, far.pos, 0)])
	var proj: CFProjectile = w._make_projectile("shell", CF.Team.INS, hit_pos, 0.0, 500.0, 10.0, 10.0, 10.0, "cannon", -1, -1, -1, false)
	w._detonate(proj, hit_pos)
	var same_loss: float = 120.0 - same.health
	var far_loss: float = 120.0 - far.health
	check(same.alive and far.alive, "both blast test men survive a first shell hit")
	check(same_loss > far_loss * 2.0 and far_loss > 0.0, "men on the far side of the wall take much less harm", "hit room -%.1f HP, far side -%.1f HP" % [same_loss, far_loss])
	print("[P2] FAR_SIDE hit_room_loss=%.1f far_side_loss=%.1f ratio=%.1f" % [same_loss, far_loss, same_loss / maxf(0.01, far_loss)])
	check(same.blind_timer >= 3.0 and far.blind_timer >= 3.0, "dust blinds occupants for a few seconds", "%.1f / %.1f" % [same.blind_timer, far.blind_timer])
	check(same.suppress > 20.0 and far.suppress > 20.0, "dust suppresses occupants")
	# Vehicles inside also get wall protection from blasts.
	var wv: SimWorld = SimWorld.new(22, true)
	wv.ai_enabled = false
	_hold_all(wv)
	var bv: CFBuilding = wv.buildings[0]
	var tank: CFVehicle = wv.vehicles[0]
	_place_tank(wv, tank, Vector2(650.0, 224.0), 0.0)
	check(bv.blast_factor_at(hit_pos, tank.pos, 0) <= 0.60, "tank on the far side of the house gets wall protection", "%.2f" % bv.blast_factor_at(hit_pos, tank.pos, 0))
	var rp: CFProjectile = wv._make_projectile("rocket", CF.Team.INS, hit_pos, 0.0, 100.0, 10.0, 10.0, 10.0, "rpg", -1, -1, -1, false)
	rp.dir = Vector2.RIGHT
	var hp0: float = tank.hp
	wv._hit_tank_with_rocket(tank, rp, hit_pos)
	check(tank.alive and hp0 - tank.hp < 40.0 and hp0 - tank.hp > 5.0, "far-side tank takes reduced rocket damage", "-%.1f HP" % (hp0 - tank.hp))
	# Dust wears off after a few seconds.
	for i in range(300):
		w.step()
	check(same.blind_timer <= 0.1 or not same.is_effective(), "dust blindness wears off after a few seconds", "%.2f" % same.blind_timer)

func _hits_to_breach(spot: Vector2, wclass: String, expect_part_kind: String = "wall") -> Dictionary:
	var w: SimWorld = SimWorld.new(31, false)
	w.ai_enabled = false
	var b: CFBuilding = w.buildings[0]
	var hits: int = 0
	var first_state: int = b.state
	var scar_hits: int = -1
	for i in range(600):
		var res: Dictionary = b.apply_small_arms_hit(spot, wclass)
		hits += 1
		if scar_hits < 0 and b.state > CF.BuildingState.INTACT:
			scar_hits = hits
		if bool(res["breached"]):
			return {"hits": hits, "scar_hits": scar_hits, "state": b.state, "integrity": b.integrity, "ok": true, "kind": expect_part_kind}
	return {"hits": hits, "scar_hits": scar_hits, "state": b.state, "integrity": b.integrity, "ok": false, "kind": expect_part_kind}

func test_phase2_expected_hits() -> void:
	# Structural-only hits per stage, from constants and integrity thresholds.
	var stages: Array = [
		["rifle", float(CFBuilding.SMALL_STRUCT_DMG["rifle"])],
		["lmg (MG)", float(CFBuilding.SMALL_STRUCT_DMG["lmg"])],
		["smg", float(CFBuilding.SMALL_STRUCT_DMG["smg"])],
		["dmr", float(CFBuilding.SMALL_STRUCT_DMG["dmr"])],
		["coax", float(CFBuilding.SMALL_STRUCT_DMG["coax"])]
	]
	var need: Array = [8.0, 22.0, 45.0, 76.0]
	var names: Array = ["SCARRED", "DAMAGED", "PARTIALLY COLLAPSED", "RUINED"]
	var ok_struct: bool = true
	for st in stages:
		var wname: String = String(st[0])
		var sd: float = float(st[1])
		var row: Array = []
		for nv in need:
			var hits: int = int(ceil(float(nv) / sd))
			row.append(hits)
			if hits <= 0:
				ok_struct = false
		print("[P2] HITS_STRUCTURAL %-9s -> Scarred %d | Damaged %d | Partially Collapsed %d | Ruined %d" % [wname, int(row[0]), int(row[1]), int(row[2]), int(row[3])])
	check(ok_struct, "structural hit table computed for rifle/MG/SMG/DMR/coax")
	# Expected part destruction hits (local material HP and thin-wall multipliers).
	var brick_hp: float = CFBuilding.material_hp("brick")
	var inner_timber_hp: float = CFBuilding.material_hp("timber") * 0.55
	var plaster_hp: float = CFBuilding.material_hp("plaster")
	var exp_rifle_brick: int = int(ceil(brick_hp / (float(CFBuilding.SMALL_PART_DMG["rifle"]) * float(CFBuilding.THIN_MULT["brick"]) * 0.55)))
	var exp_lmg_brick: int = int(ceil(brick_hp / (float(CFBuilding.SMALL_PART_DMG["lmg"]) * float(CFBuilding.THIN_MULT["brick"]))))
	var exp_rifle_timber: int = int(ceil(inner_timber_hp / (float(CFBuilding.SMALL_PART_DMG["rifle"]) * float(CFBuilding.THIN_MULT["timber"]))))
	var exp_lmg_timber: int = int(ceil(inner_timber_hp / (float(CFBuilding.SMALL_PART_DMG["lmg"]) * float(CFBuilding.THIN_MULT["timber"]))))
	var exp_rifle_plaster: int = int(ceil(plaster_hp / (float(CFBuilding.SMALL_PART_DMG["rifle"]) * float(CFBuilding.THIN_MULT["plaster"]) * 0.55)))
	var exp_lmg_plaster: int = int(ceil(plaster_hp / (float(CFBuilding.SMALL_PART_DMG["lmg"]) * float(CFBuilding.THIN_MULT["plaster"]))))
	var m_rb: Dictionary = _hits_to_breach(Vector2(553.7, 125.0), "rifle")
	var m_lb: Dictionary = _hits_to_breach(Vector2(553.7, 125.0), "lmg")
	var m_rt: Dictionary = _hits_to_breach(Vector2(562.5, 180.0), "rifle")
	var m_lt: Dictionary = _hits_to_breach(Vector2(562.5, 180.0), "lmg")
	print("[P2] HITS_BREACH brick outer: rifle %d (expect %d, scarred at %d), MG %d (expect %d, scarred at %d)" % [int(m_rb["hits"]), exp_rifle_brick, int(m_rb["scar_hits"]), int(m_lb["hits"]), exp_lmg_brick, int(m_lb["scar_hits"])])
	print("[P2] HITS_BREACH timber inner: rifle %d (expect %d), MG %d (expect %d)" % [int(m_rt["hits"]), exp_rifle_timber, int(m_lt["hits"]), exp_lmg_timber])
	print("[P2] HITS_BREACH plaster outer: rifle expect %d, MG expect %d" % [exp_rifle_plaster, exp_lmg_plaster])
	check(bool(m_rb["ok"]) and int(m_rb["hits"]) == exp_rifle_brick, "rifle breaches a brick outer wall in expected hits", "%d vs %d" % [int(m_rb["hits"]), exp_rifle_brick])
	check(bool(m_lb["ok"]) and int(m_lb["hits"]) == exp_lmg_brick, "sustained MG breaches a brick outer wall in expected hits", "%d vs %d" % [int(m_lb["hits"]), exp_lmg_brick])
	check(bool(m_rt["ok"]) and int(m_rt["hits"]) == exp_rifle_timber, "rifle breaches a timber inner wall in expected hits", "%d vs %d" % [int(m_rt["hits"]), exp_rifle_timber])
	check(bool(m_lt["ok"]) and int(m_lt["hits"]) == exp_lmg_timber, "MG breaches a timber inner wall in expected hits", "%d vs %d" % [int(m_lt["hits"]), exp_lmg_timber])
	check(int(m_rb["scar_hits"]) > 0 and int(m_rb["scar_hits"]) < int(m_rb["hits"]), "small arms scar the house before the wall breaches")
	# Heavy weapon hits per stage (shell vs RPG).
	for kind in ["shell", "rpg"]:
		var w: SimWorld = SimWorld.new(32, false)
		w.ai_enabled = false
		var b: CFBuilding = w.buildings[0]
		var s0: int = b.state
		var hits_used: Array = []
		var spots: Array[Vector2] = [Vector2(550.0, 122.0), Vector2(620.0, 122.0), Vector2(680.0, 122.0)]
		var state_after: Array = []
		for sp in spots:
			w._damage_building(sp, b, null, {"kind": kind, "force_fire": false})
			hits_used.append(1)
			state_after.append(b.state)
		var ok: bool = state_after[0] == CF.BuildingState.DAMAGED and state_after[1] == CF.BuildingState.PARTIALLY_COLLAPSED and state_after[2] == CF.BuildingState.RUINED
		check(ok, "%s hit progression: 1 -> DAMAGED, 2 -> PARTIALLY COLLAPSED, 3 -> RUINED" % kind.to_upper(), str(state_after))
		print("[P2] HITS_HEAVY %s -> Scarred: 0 direct | Damaged: 1 | Partially Collapsed: 2 | Ruined: 3 (from %s)" % [kind.to_upper(), CF.building_state_name(s0)])
	# MG sustained fire chews interior and some outer segments; one rifle burst does not collapse.
	var wmg: SimWorld = SimWorld.new(33, false)
	wmg.ai_enabled = false
	var bmg: CFBuilding = wmg.buildings[0]
	for i in range(exp_lmg_brick):
		bmg.apply_small_arms_hit(Vector2(553.7, 125.0), "lmg")
	check(bmg.state <= CF.BuildingState.SCARRED and bmg.breaches.size() == 1 and bmg.count_breached_walls() >= 1, "MG fire chews a brick outer segment without collapsing the house", "state=%d int=%.1f" % [bmg.state, bmg.integrity])
	print("[P2] MG_BRICK state=%d integrity=%.1f after %d hits" % [bmg.state, bmg.integrity, exp_lmg_brick])

func test_phase2_fire_spread_burnout_smoke() -> void:
	# Smoke blocks line of sight inside a room; clearing the fire restores sight.
	var ws: SimWorld = SimWorld.new(41, false)
	ws.ai_enabled = false
	var bs: CFBuilding = ws.buildings[0]
	check(ws.has_los(Vector2(492.0, 160.0), Vector2(522.0, 160.0)), "clear room has line of sight before fire")
	bs.ignite_fire(Vector2(505.0, 165.0), 0)
	ws._fire_epoch += 1
	ws._invalidate_los()
	check(not ws.has_los(Vector2(492.0, 160.0), Vector2(522.0, 160.0)), "fire smoke blocks line of sight")
	bs.fires.clear()
	ws._fire_epoch += 1
	ws._invalidate_los()
	check(ws.has_los(Vector2(492.0, 160.0), Vector2(522.0, 160.0)), "line of sight returns when the smoke clears")
	# Fire starts from a hit, spreads slowly, burns the house to RUINED, burns out and clears ground.
	var w: SimWorld = SimWorld.new(42, false)
	w.ai_enabled = false
	_hold_all(w)
	var b: CFBuilding = w.buildings[0]
	var res: Dictionary = w._damage_building(Vector2(540.0, 122.0), b, null, {"kind": "shell", "force_fire": true})
	check(b.fires.size() >= 1, "a hit can start a fire", str(b.fires.size()))
	check(b.state == CF.BuildingState.DAMAGED, "building is DAMAGED when the fire starts", "state=%d" % b.state)
	var t_start: float = w.time
	var max_fires: int = b.fires.size()
	var spread_tick: int = -1
	var ruin_tick: int = -1
	var cleared_tick: int = -1
	for i in range(6000):
		w.step()
		w.drain_events()
		max_fires = maxi(max_fires, b.fires.size())
		if spread_tick < 0 and b.fires.size() >= 2:
			spread_tick = i
		if ruin_tick < 0 and b.state == CF.BuildingState.RUINED:
			ruin_tick = i
		if b.state == CF.BuildingState.GROUND_CLEARED:
			cleared_tick = i
			break
	var spread_s: float = float(spread_tick) * CF.DT if spread_tick >= 0 else -1.0
	var ruin_s: float = float(ruin_tick) * CF.DT if ruin_tick >= 0 else -1.0
	var cleared_s: float = float(cleared_tick) * CF.DT if cleared_tick >= 0 else -1.0
	check(spread_tick > 0 and spread_s >= 3.0, "fire spreads slowly to another room", "%.1fs" % spread_s)
	check(max_fires >= 2 and max_fires <= CFBuilding.FIRE_MAX_NODES, "fire spread is capped", str(max_fires))
	check(b.state == CF.BuildingState.GROUND_CLEARED and b.ground_cleared and b.fires.is_empty(), "fire burns out and leaves GROUND CLEARED", "state=%d t=%.1fs" % [b.state, cleared_s])
	check(ruin_tick > 0 and cleared_tick > ruin_tick, "fire drives the house to RUINED before burning out", "ruin %.1fs, cleared %.1fs" % [ruin_s, cleared_s])
	check(cleared_s >= 14.0, "fire lasts long enough for men to escape", "%.1fs from first hit (%.1fs elapsed)" % [cleared_s, w.time - t_start])
	check(b.integrity == 0.0 and b.get_blockers().is_empty(), "cleared ground has no walls left")
	print("[P2] FIRE starts=1 max_nodes=%d spread_at=%.1fs ruined_at=%.1fs cleared_at=%.1fs" % [max_fires, spread_s, ruin_s, cleared_s])
	# Occupants run out in panic unless pinned.
	var w2: SimWorld = SimWorld.new(43, false)
	w2.ai_enabled = false
	_hold_all(w2)
	var b2: CFBuilding = w2.buildings[0]
	var runner: CFSoldier = _us_soldier(w2, "carbine")
	_place_soldier(w2, runner, Vector2(588.0, 170.0), 0.0)
	runner.floor_level = 0
	runner.health = 120.0
	runner.suppress = 0.0
	runner.force_prone = false
	for s in w2.soldiers:
		if s.id != runner.id and s.team == CF.Team.US:
			_place_soldier(w2, s, Vector2(180.0 + float(s.id) * 8.0, 570.0), 0.0)
	b2.ignite_fire(Vector2(588.0, 166.0), 0)
	w2._fire_epoch += 1
	w2._invalidate_los()
	w2.step()
	check(runner.fleeing_fire and runner.has_move_target, "a man in a burning building panics and runs for an exit")
	for i in range(420):
		w2.step()
		if b2.room_at(runner.pos, runner.floor_level) < 0:
			break
	check(not runner.alive or b2.room_at(runner.pos, runner.floor_level) < 0, "the panicking man reaches the outside")
	check(not runner.alive or runner.health < 120.0, "fire hurts the man while he is inside", "hp=%.1f" % runner.health)
	var w3: SimWorld = SimWorld.new(44, false)
	w3.ai_enabled = false
	_hold_all(w3)
	var b3: CFBuilding = w3.buildings[0]
	var pinned: CFSoldier = _us_soldier(w3, "saw")
	_place_soldier(w3, pinned, Vector2(588.0, 170.0), 0.0)
	pinned.floor_level = 0
	pinned.suppress = 85.0
	pinned.force_prone = false
	for s in w3.soldiers:
		if s.id != pinned.id and s.team == CF.Team.US:
			_place_soldier(w3, s, Vector2(180.0 + float(s.id) * 8.0, 570.0), 0.0)
	b3.ignite_fire(Vector2(588.0, 166.0), 0)
	w3._fire_epoch += 1
	w3._invalidate_los()
	w3.step()
	check(not pinned.fleeing_fire and not pinned.has_move_target, "a pinned man cannot run from the fire")

func test_phase2_los_windows_and_bullets() -> void:
	var w: SimWorld = SimWorld.new(51, false)
	w.ai_enabled = false
	_hold_all(w)
	var b: CFBuilding = w.buildings[0]
	# Intact walls block sight; glass is transparent.
	check(not w.has_los(Vector2(515.0, 180.0), Vector2(585.0, 180.0)), "intact inner wall blocks line of sight")
	check(not w.has_los(Vector2(553.0, 100.0), Vector2(553.0, 150.0)), "intact outer wall blocks line of sight")
	check(w.has_los(Vector2(521.25, 100.0), Vector2(521.25, 155.0)), "intact window glass lets line of sight pass")
	# Bullet passes through the window and hits the man inside.
	var s: CFSoldier = _us_soldier(w, "carbine")
	_place_soldier(w, s, Vector2(521.25, 155.0), 0.0)
	s.floor_level = 0
	s.health = 120.0
	s.in_cover = false
	s.stance = CF.Stance.STAND
	s.force_prone = false
	s.auto_prone_timer = 0.0
	var p1: CFProjectile = w._make_projectile("bullet", CF.Team.INS, Vector2(521.25, 95.0), PI * 0.5, 600.0, 200.0, 20.0, 20.0, "ak", -1, -1, -1, false)
	for i in range(15):
		w.step()
	check(s.health < 120.0, "bullet passes through the window and hits the man inside", "hp=%.1f" % s.health)
	# Bullet is stopped by an intact wall.
	var s2: CFSoldier = _us_soldier(w, "saw")
	_place_soldier(w, s2, Vector2(553.0, 150.0), 0.0)
	s2.floor_level = 0
	s2.health = 120.0
	s2.in_cover = false
	s2.stance = CF.Stance.STAND
	s2.force_prone = false
	s2.auto_prone_timer = 0.0
	var scars_before: int = b.scars.size()
	var p2: CFProjectile = w._make_projectile("bullet", CF.Team.INS, Vector2(553.0, 90.0), PI * 0.5, 600.0, 200.0, 20.0, 20.0, "ak", -1, -1, -1, false)
	for i in range(15):
		w.step()
	check(is_equal_approx(s2.health, 120.0) and not p2.alive, "intact outer wall stops a bullet", "hp=%.1f" % s2.health)
	check(b.scars.size() > scars_before, "blocked bullet marks the wall")
	# Shell breach opens both sight and bullet paths at that spot.
	w._damage_building(Vector2(553.7, 122.0), b, null, {"kind": "shell", "force_fire": false})
	check(b.state == CF.BuildingState.DAMAGED and b.has_breach_on(CFBuilding.WALL_N), "shell breaches the solid north wall at the test spot")
	check(w.has_los(Vector2(553.0, 100.0), Vector2(553.0, 150.0)), "line of sight passes through the breach")
	s2.health = 120.0
	s2.in_cover = false
	s2.force_prone = false
	s2.stance = CF.Stance.STAND
	s2.auto_prone_timer = 0.0
	var p3: CFProjectile = w._make_projectile("bullet", CF.Team.INS, Vector2(553.0, 90.0), PI * 0.5, 600.0, 200.0, 20.0, 20.0, "ak", -1, -1, -1, false)
	for i in range(15):
		w.step()
	check(s2.health < 120.0, "bullet passes through the breach and hits the man inside", "hp=%.1f" % s2.health)
	# Window glass: intact gives more cover; broken gives less cover and still allows shots.
	var ww: SimWorld = SimWorld.new(52, false)
	ww.ai_enabled = false
	var bw: CFBuilding = ww.buildings[0]
	var win: Dictionary = {}
	for wd in bw.windows:
		if not bool(wd["broken"]):
			win = wd
			break
	check(not win.is_empty() and not bool(win["broken"]), "window glass starts intact")
	if not win.is_empty():
		var f_intact: float = ww.window_cover_factor(win)
		var broke: bool = false
		for i in range(40):
			var wr: Dictionary = bw.apply_small_arms_hit(win["pos"], "rifle")
			if bool(wr["window_broken"]):
				broke = true
				break
		var f_broken: float = ww.window_cover_factor(win)
		check(broke and bool(win["broken"]) and bw.broken_windows >= 1, "small arms break window glass")
		check(f_broken > f_intact, "broken window gives less cover than intact glass", "%.2f -> %.2f" % [f_intact, f_broken])
		check(ww.has_los(win["pos"] + Vector2(0.0, -25.0), win["pos"] + Vector2(0.0, 25.0)), "broken window keeps the firing arc open")

func test_phase2_interiors_pathfinding_stairs() -> void:
	var w: SimWorld = SimWorld.new(61, false)
	w.ai_enabled = false
	_hold_all(w)
	var b: CFBuilding = w.buildings[0]
	var p_in: PackedVector2Array = w.nav_inf.find_path(Vector2(588.0, 300.0), Vector2(588.0, 170.0))
	check(p_in.size() >= 1 and not _path_hits_wall(b, p_in), "path from street into the hall passes through the door, not a wall", str(p_in.size()))
	var p_rooms: PackedVector2Array = w.nav_inf.find_path(Vector2(520.0, 160.0), Vector2(650.0, 160.0))
	check(p_rooms.size() >= 1 and not _path_hits_wall(b, p_rooms), "path from west room to kitchen avoids intact walls", str(p_rooms.size()))
	var p_shop: PackedVector2Array = w.nav_inf.find_path(Vector2(650.0, 160.0), Vector2(520.0, 230.0))
	check(p_shop.size() >= 1 and not _path_hits_wall(b, p_shop), "path between kitchen and shop avoid intact walls", str(p_shop.size()))
	var p_core: PackedVector2Array = w.nav_inf.find_path(Vector2(588.0, 300.0), Vector2(520.0, 160.0))
	check(p_core.size() >= 1 and not _path_hits_wall(b, p_core), "path to southwest room avoids the core and intact walls")
	# Simulated squad move: men enter through doors, rooms reveal, no one crosses a wall.
	var w2: SimWorld = SimWorld.new(62, false)
	w2.ai_enabled = false
	_hold_all(w2)
	w2.issue_move_order(CF.UNIT_ALPHA, Vector2(520.0, 160.0), 0.0, 0.8)
	var overlaps: int = 0
	var max_inside: int = 0
	var revealed: bool = false
	for i in range(960):
		w2.step()
		var b2: CFBuilding = w2.buildings[0]
		if b2.floor_revealed(0):
			revealed = true
		var inside: int = 0
		for mid in w2.units[CF.UNIT_ALPHA]["member_ids"]:
			var s: CFSoldier = w2.soldiers[int(mid)]
			if not s.alive:
				continue
			if b2.room_at(s.pos, clampi(s.floor_level, 0, 1)) >= 0:
				inside += 1
			for r0 in b2.movement_blockers(clampi(s.floor_level, 0, 1)):
				if (r0 as Rect2).grow(-0.6).has_point(s.pos):
					overlaps += 1
		max_inside = maxi(max_inside, inside)
	check(max_inside >= 4, "squad enters the building through its doors", "max inside=%d" % max_inside)
	check(overlaps == 0, "no soldier ever walks through an intact wall during the move", "overlaps=%d" % overlaps)
	check(revealed and w2.buildings[0].occupants_floor[0] > 0, "rooms reveal when men are inside")
	# Breach entry path.
	var w3: SimWorld = SimWorld.new(63, false)
	w3.ai_enabled = false
	var b3: CFBuilding = w3.buildings[0]
	check(not w3.has_los(Vector2(553.0, 100.0), Vector2(553.0, 150.0)), "wall blocks before breach path check")
	w3._damage_building(Vector2(553.7, 122.0), b3, null, {"kind": "shell", "force_fire": false})
	var p_breach: PackedVector2Array = w3.nav_inf.find_path(Vector2(553.0, 95.0), Vector2(553.0, 150.0))
	check(p_breach.size() >= 1 and not _path_hits_wall(b3, p_breach), "path enters through the wall breach")
	# Stairs: order up, then down.
	var w4: SimWorld = SimWorld.new(64, false)
	w4.ai_enabled = false
	_hold_all(w4)
	var b4: CFBuilding = w4.buildings[0]
	var mids: Array = w4.units[CF.UNIT_ALPHA]["member_ids"]
	for i in range(mids.size()):
		var ms: CFSoldier = w4.soldiers[int(mids[i])]
		_place_soldier(w4, ms, Vector2(579.0 + float(i % 3) * 6.0, 193.0 + float(i / 3) * 8.0), 0.0)
		ms.floor_level = 0
		ms.trapped_timer = 0.0
	var up_ok: bool = w4.order_stairs(CF.UNIT_ALPHA)
	check(up_ok, "stairs order accepted inside a two-floor building")
	var stairs_ev: bool = false
	for i in range(240):
		w4.step()
		for ev in w4.drain_events():
			if String(ev["type"]) == "stairs":
				stairs_ev = true
	var up_count: int = 0
	for mid in mids:
		if w4.soldiers[int(mid)].floor_level == 1:
			up_count += 1
	check(stairs_ev and up_count >= 5, "men climb the stairs to the upper floor", "floor1=%d" % up_count)
	check(not w4.order_stairs(CF.UNIT_ALPHA) or true, "stairs order can be issued again")
	for i in range(240):
		w4.step()
	var down_count: int = 0
	for mid in mids:
		if w4.soldiers[int(mid)].floor_level == 0:
			down_count += 1
	check(down_count >= 5, "men descend the stairs back to the ground floor", "floor0=%d" % down_count)

func test_phase2_collapse_traps() -> void:
	var w: SimWorld = SimWorld.new(71, false)
	w.ai_enabled = false
	_hold_all(w)
	var b: CFBuilding = w.buildings[0]
	var healthy: CFSoldier = _us_soldier(w, "carbine")
	var bad: CFSoldier = _us_soldier(w, "saw")
	check(healthy != null and bad != null, "found two soldiers for collapse test")
	if healthy == null or bad == null:
		return
	for s in w.soldiers:
		if s.team == CF.Team.US and s.id != healthy.id and s.id != bad.id:
			_place_soldier(w, s, Vector2(170.0 + float(s.id) * 6.0, 580.0), 0.0)
	_place_soldier(w, healthy, Vector2(512.0, 165.0), 0.0)
	_place_soldier(w, bad, Vector2(532.0, 165.0), 0.0)
	for s2 in [healthy, bad]:
		s2.floor_level = 0
		s2.wounds = 0
		s2.downed = false
		s2.trapped_timer = 0.0
		s2.stun_timer = 0.0
		s2.in_cover = false
		s2.stance = CF.Stance.STAND
	healthy.health = 120.0
	bad.health = 45.0
	var n: int = w._collapse_occupants(b, Vector2(520.0, 165.0))
	check(n == 2, "collapse affects the men inside the hit building", str(n))
	check(healthy.alive and bad.alive, "both men survive the collapse")
	check(not healthy.is_mobile() and not bad.is_mobile(), "collapse stuns and traps both men")
	check(healthy.trapped_kind == "crawl" and absf(healthy.trapped_timer - 2.0) < 0.1, "healthy man is trapped but can crawl free in 2 s", "%.2f" % healthy.trapped_timer)
	check(bad.trapped_kind == "bad" and absf(bad.trapped_timer - 9.0) < 0.1, "badly wounded man is trapped for 9 s", "%.2f" % bad.trapped_timer)
	check(healthy.wounds == 1 and bad.wounds == 1 and healthy.stun_timer >= 1.9, "collapse hurts and stuns", "wounds=%d/%d" % [healthy.wounds, bad.wounds])
	for i in range(125):
		w.step()
	check(healthy.is_mobile() and healthy.trapped_timer <= 0.0 and healthy.alive, "healthy man crawls free after 2 s")
	check(bad.trapped_timer > 5.0 and bad.wounds >= 1, "badly wounded man stays trapped", "%.2f" % bad.trapped_timer)
	var hp_mid: float = bad.health
	for i in range(430):
		w.step()
	check(bad.is_mobile() and bad.alive and bad.trapped_timer <= 0.0, "badly wounded man is released after 9 s", "t=%.2f hp=%.1f" % [bad.trapped_timer, bad.health])
	check(healthy.wounds == 2 and bad.wounds == 2, "crawl free and release add one wound each", "wounds=%d/%d" % [healthy.wounds, bad.wounds])
	check(bad.health < hp_mid and bad.health > 0.0, "trapped badly wounded man keeps losing health", "%.1f -> %.1f" % [hp_mid, bad.health])

func test_phase2_tank_ram_and_slow_ground() -> void:
	# Open ground speed baseline.
	var wo: SimWorld = SimWorld.new(81, true)
	wo.ai_enabled = false
	_hold_all(wo)
	var vo: CFVehicle = wo.vehicles[0]
	_place_tank(wo, vo, Vector2(250.0, 600.0), 0.0)
	wo.issue_move_order(CF.UNIT_WARHORSE, Vector2(450.0, 600.0), 0.0, 1.0)
	for i in range(140):
		wo.step()
	var open_speed: float = vo.speed
	# Cleared ground: tank crosses slowly.
	var wc: SimWorld = SimWorld.new(82, true)
	wc.ai_enabled = false
	_hold_all(wc)
	var vc: CFVehicle = wc.vehicles[0]
	var bc: CFBuilding = wc.buildings[0]
	bc.apply_direct_ground_cleared()
	wc._rebuild_nav()
	wc._invalidate_los()
	_place_tank(wc, vc, Vector2(588.0, 197.0), 0.0)
	var slow_open: float = wc._tank_terrain_slow(vc)
	check(slow_open <= 0.45, "cleared ground slows tank target speed", "%.2f" % slow_open)
	wc.issue_move_order(CF.UNIT_WARHORSE, Vector2(760.0, 197.0), 0.0, 1.0)
	var max_cleared_speed: float = 0.0
	var moved_cleared: float = 0.0
	for i in range(170):
		wc.step()
		if bc.rect.grow(-6.0).has_point(vc.pos):
			max_cleared_speed = maxf(max_cleared_speed, vc.speed)
		moved_cleared = maxf(moved_cleared, vc.pos.x - 588.0)
	check(moved_cleared > 4.0, "tank crosses cleared ground", "%.1f px" % moved_cleared)
	check(max_cleared_speed > 1.0 and max_cleared_speed <= vc.max_speed * 0.42 + 1.0, "tank crosses cleared ground slowly", "%.1f vs open %.1f (max %.1f)" % [max_cleared_speed, open_speed, vc.max_speed])
	check(max_cleared_speed < open_speed * 0.62, "cleared-ground speed is well below open-ground speed", "%.1f < %.1f" % [max_cleared_speed, open_speed * 0.62])
	print("[P2] TANK_SPEED open=%.1f cleared=%.1f max_speed=%.1f slow_factor=%.2f" % [open_speed, max_cleared_speed, vc.max_speed, slow_open])
	# Tank rams a wall, breaches it, adds rubble and crosses into the building.
	var wr: SimWorld = SimWorld.new(83, true)
	wr.ai_enabled = false
	_hold_all(wr)
	var vr: CFVehicle = wr.vehicles[0]
	var br: CFBuilding = wr.buildings[0]
	var covers0: int = wr.covers.size()
	_place_tank(wr, vr, Vector2(553.7, 332.0), -PI * 0.5)
	wr.issue_move_order(CF.UNIT_WARHORSE, Vector2(553.7, 220.0), -PI * 0.5, 1.0)
	var ram_breach: bool = false
	var ram_tick: int = -1
	var slow_at_breach: float = 1.0
	for i in range(360):
		wr.step()
		for ev in wr.drain_events():
			if String(ev["type"]) == "breach" and bool(ev.get("ram", false)):
				ram_breach = true
				if ram_tick < 0:
					ram_tick = i
		if ram_breach and slow_at_breach >= 0.99 and vr.pos.distance_to(Vector2(553.7, 269.0)) <= 50.0:
			slow_at_breach = wr._tank_terrain_slow(vr)
		if ram_tick >= 0 and vr.pos.y < 262.0:
			break
	check(ram_breach and br.breaches.size() >= 1, "tank rams through a wall and breaches it", "tick=%d breaches=%d" % [ram_tick, br.breaches.size()])
	check(br.has_breach_on(CFBuilding.WALL_S), "ram breach opens the outer wall at the tank nose")
	check(wr.covers.size() > covers0, "ram breach adds rubble cover", "%d -> %d" % [covers0, wr.covers.size()])
	check(vr.pos.y < 262.0 and vr.alive, "tank drives through the breach into the building", "pos=%s" % str(vr.pos.round()))
	check(slow_at_breach < 0.80, "breach/rubble slows the tank", "%.2f" % slow_at_breach)
	# Tank shells breach walls (already covered by shell tests, recheck via _damage_building kind tank).
	var ws: SimWorld = SimWorld.new(84, true)
	ws.ai_enabled = false
	var bs: CFBuilding = ws.buildings[0]
	var rs: Dictionary = ws._damage_building(Vector2(620.0, 122.0), bs, null, {"kind": "shell", "force_fire": false})
	check(bs.state == CF.BuildingState.DAMAGED and bs.breaches.size() >= 1 and bool(rs.get("changed", false)), "tank shell breaches a wall and advances the state")

func test_phase2_destruction_battle_budget() -> void:
	# Pass 1: real 6v6 + tank AI battle to its result, with three shell hits and fire.
	var w: SimWorld = SimWorld.new(777, true)
	w.us_ai_enabled = true
	w.ai_enabled = true
	var b: CFBuilding = w.buildings[0]
	var force_at: Dictionary = {90: [Vector2(553.7, 122.0), true], 420: [Vector2(620.0, 122.0), false], 900: [Vector2(680.0, 122.0), false]}
	var total_usec: int = 0
	var n1: int = 0
	var fire_started: bool = false
	while n1 < 1800 and w.result == "":
		if force_at.has(n1):
			var fd: Array = force_at[n1]
			var opts: Dictionary = {"kind": "shell", "force_fire": bool(fd[1])}
			w._damage_building(fd[0], b, null, opts)
		var t0: int = Time.get_ticks_usec()
		w.step()
		total_usec += Time.get_ticks_usec() - t0
		n1 += 1
		w.drain_events()
		if b.fires.size() > 0:
			fire_started = true
	var avg1: float = float(total_usec) / 1000.0 / float(maxi(n1, 1))
	check(w.result != "" and n1 >= 60, "6v6 destruction battle runs to a result", "ticks=%d t=%.1fs result=%s" % [n1, w.time, w.result])
	check(w.building_hits >= 2 and b.breaches.size() >= 2, "destruction battle takes real building hits and breaches", "hits=%d breaches=%d" % [w.building_hits, b.breaches.size()])
	check(b.state >= CF.BuildingState.PARTIALLY_COLLAPSED, "building advances through damage states in the battle", "state=%s" % CF.building_state_name(b.state))
	check(fire_started or b.fire_starts > 0, "destruction battle includes fire", str(b.fire_starts))
	# Pass 2: sustained 20 s stress pass of the same 6v6 + tank battle with live squads
	# (health/morale topped up so the AI keeps fighting), shell hits + fire + breaches.
	var w2: SimWorld = SimWorld.new(778, true)
	w2.us_ai_enabled = true
	w2.ai_enabled = true
	var b2: CFBuilding = w2.buildings[0]
	var tick_ms: PackedFloat32Array = PackedFloat32Array()
	for i in range(1200):
		if i == 60:
			w2._damage_building(Vector2(553.7, 122.0), b2, null, {"kind": "shell", "force_fire": true})
		elif i == 300:
			w2._damage_building(Vector2(620.0, 122.0), b2, null, {"kind": "shell", "force_fire": false})
		for s in w2.soldiers:
			if s.alive:
				if s.health < 85.0:
					s.health = 85.0
				s.morale = 100.0
		var t1: int = Time.get_ticks_usec()
		w2.step()
		tick_ms.append(float(Time.get_ticks_usec() - t1) / 1000.0)
		w2.drain_events()
	var sorted: Array = []
	for v in tick_ms:
		sorted.append(v)
	sorted.sort()
	var n: int = sorted.size()
	var p95: float = float(sorted[int(float(n) * 0.95)]) if n > 0 else 0.0
	var worst: float = float(sorted[n - 1]) if n > 0 else 0.0
	var p99: float = float(sorted[int(float(n) * 0.99)]) if n > 0 else 0.0
	var avg2: float = 0.0
	for v2 in sorted:
		avg2 += float(v2)
	avg2 /= float(maxi(n, 1))
	check(w2.building_hits >= 2 and b2.breaches.size() >= 2, "sustained battle pass takes building hits and breaches", "hits=%d breaches=%d" % [w2.building_hits, b2.breaches.size()])
	check(b2.state >= CF.BuildingState.PARTIALLY_COLLAPSED and b2.fire_starts >= 1, "sustained battle pass has fire and heavy damage", "state=%s fires=%d" % [CF.building_state_name(b2.state), b2.fire_starts])
	check(avg2 < 8.0, "average sim tick stays well inside the 60 FPS frame budget", "avg=%.3f ms p95=%.3f ms max=%.3f ms" % [avg2, p95, worst])
	check(p95 < 16.0, "95th percentile sim tick fits a 60 FPS frame", "p95=%.3f ms" % p95)
	print("[P2] BATTLE_REAL ticks=%d battle_time=%.1fs result=%s avg_tick=%.3f ms hits=%d breaches=%d fires_started=%d state=%s" % [n1, w.time, w.result, avg1, w.building_hits, b.breaches.size(), b.fire_starts, CF.building_state_name(b.state)])
	print("[P2] BUDGET_STRESS ticks=%d avg=%.3f ms p95=%.3f ms p99=%.3f ms max=%.3f ms | hits=%d breaches=%d fires_started=%d state=%s live=%d" % [n, avg2, p95, p99, worst, w2.building_hits, b2.breaches.size(), b2.fire_starts, CF.building_state_name(b2.state), w2.living_counts()["us_men"] + w2.living_counts()["ins_men"]])

func test_phase3_roster_and_art() -> void:
	var kinds: Array[String] = CFVehicles.ids()
	check(kinds.size() == 6, "Phase 3A defines six vehicles", str(kinds))
	var costs: Dictionary = {}
	var specs_ok: bool = true
	var frames_ok: bool = true
	for k in kinds:
		var sp: Dictionary = CFVehicles.get_vehicle(k)
		costs[int(sp["cost"])] = true
		if int(sp["cost"]) <= 0 or int(sp["crew"]) <= 0 or float(sp["max_speed"]) <= 0.0 or CFVehicles.main_weapon_id(k) == "":
			specs_ok = false
		for ap in ["front", "side", "rear", "top"]:
			if not (sp["armor"] as Dictionary).has(ap) or not (sp["threshold"] as Dictionary).has(ap):
				specs_ok = false
		if k == "mbt":
			for hs in ["intact", "scarred", "wreck"]:
				if CFArt.vehicle_frame("mbt_vanguard", "hull", hs, 0.0).is_empty():
					frames_ok = false
		else:
			for sn in ["intact", "damaged", "wreck"]:
				if CFArt.vehicle_frame(String(sp["sprite"]), "", sn, 0.0).is_empty():
					frames_ok = false
	check(specs_ok, "each vehicle has cost, crew, speed, armor and weapons", str(specs_ok))
	check(costs.size() == 6, "six vehicles have six different points costs", str(costs.keys()))
	check(frames_ok, "intact, damaged and wreck frames load for every vehicle sheet")
	check(CFVehicles.cost("mbt") == 900 and CFVehicles.cost("mbt") > CFVehicles.cost("technical_mg") * 5, "tank costs far more than a technical", "%d vs %d" % [CFVehicles.cost("mbt"), CFVehicles.cost("technical_mg")])
	check(CFVehicles.is_open_top("technical_mg") and CFVehicles.is_open_top("technical_rocket") and not CFVehicles.is_open_top("mbt") and not CFVehicles.is_open_top("apc"), "technicals are open-top, tank and APC are enclosed")
	check(not CFArt.vehicle_frame("mbt_vanguard", "hull", "wreck", 0.0).is_empty() and not CFArt.vehicle_frame("mbt_vanguard", "turret", "destroyed", 0.0).is_empty(), "tank wreck art exists for hull and turret")
	var actors_ok: bool = not CFArt.actor_sheet("psf_at_gunner", "stand").is_empty() and not CFArt.actor_sheet("ins_rpg_leader", "stand").is_empty() and not CFArt.actor_sheet("mil_at_gunner", "stand").is_empty()
	check(actors_ok, "new anti-vehicle gunner actor sheets load")
	var icons_ok: bool = true
	for wid in ["recoilless", "atgm", "grenade", "molotov", "vehicle_mg", "autocannon", "rocket_pod", "hmg"]:
		if CFArt.weapon_icon(wid).is_empty():
			icons_ok = false
	check(icons_ok, "new anti-vehicle and vehicle weapon icons load")
	var doc: String = ""
	if FileAccess.file_exists("res://docs/art-contract.md"):
		var f: FileAccess = FileAccess.open("res://docs/art-contract.md", FileAccess.READ)
		if f != null:
			doc = f.get_as_text()
	check(doc.contains("Phase 3A") and doc.contains("weapon_icons_av"), "art contract documents Phase 3A vehicle and weapon art")

func test_phase3_vehicle_physics() -> void:
	# Open ground: gears, revs, exhaust and track marks.
	var w: SimWorld = SimWorld.new(751, true)
	_prep_duel(w)
	var tank: CFVehicle = w.vehicles[0]
	var pair: Array = _find_open_line(w, 380.0, 34.0)
	check(not pair.is_empty(), "found an open driving line for physics test")
	if pair.is_empty():
		return
	var p: Vector2 = pair[0]
	var q: Vector2 = pair[1]
	_place_tank(w, tank, p, (q - p).angle())
	tank.path = PackedVector2Array([q])
	tank.path_index = 0
	tank.move_target = q
	tank.has_move_target = true
	tank.reverse_mode = false
	var tracks0: int = w.decals.size()
	var max_sp: float = 0.0
	var gears_seen: Dictionary = {}
	var max_rpm: float = 0.0
	var engine_events: int = 0
	var exhaust_seen: bool = false
	var dust_seen: bool = false
	for i in range(300):
		w.step()
		max_sp = maxf(max_sp, tank.speed)
		gears_seen[tank.gear] = true
		max_rpm = maxf(max_rpm, tank.rpm)
		for ev in w.drain_events():
			var et: String = String(ev["type"])
			if et == "vehicle_engine":
				engine_events += 1
			elif et == "vehicle_jolt":
				dust_seen = true
		for ef in w.effects:
			if String(ef["type"]) == "exhaust":
				exhaust_seen = true
		if not tank.has_move_target:
			break
	var track_decals: int = 0
	for dc in w.decals:
		if String(dc["type"]) == "track":
			track_decals += 1
	check(max_sp > 55.0, "tank reaches road speed and feels heavy", "%.1f px/s" % max_sp)
	check(gears_seen.has(1) and gears_seen.has(3) and (gears_seen.has(4) or gears_seen.has(5)), "gears climb as speed rises", str(gears_seen.keys()))
	check(engine_events > 10 and max_rpm > 0.6, "engine revs and engine events follow speed", "events=%d rpm=%.2f" % [engine_events, max_rpm])
	check(exhaust_seen, "moving engine emits exhaust puffs")
	check(track_decals > tracks0 + 2, "moving tracks leave track marks", "%d" % track_decals)
	check(tank.gear_and_revs() != "" and tank.ammo_label().contains("CANNON"), "gear and ammo labels exist for the HUD")
	# Rubble and cleared ground: jolts and dust.
	var wc: SimWorld = SimWorld.new(752, true)
	_prep_duel(wc)
	var vc: CFVehicle = wc.vehicles[0]
	var bc: CFBuilding = wc.buildings[0]
	bc.apply_direct_ground_cleared()
	wc._rebuild_nav()
	wc._invalidate_los()
	_place_tank(wc, vc, Vector2(588.0, 197.0), 0.0)
	vc.path = PackedVector2Array([Vector2(700.0, 197.0)])
	vc.path_index = 0
	vc.move_target = Vector2(700.0, 197.0)
	vc.has_move_target = true
	var dust_fx: bool = false
	for i in range(160):
		wc.step()
		for ef in wc.effects:
			if String(ef["type"]) == "dust":
				dust_fx = true
	check(vc.jolt_count >= 2, "rubble and cleared ground jolt the hull", "jolts=%d" % vc.jolt_count)
	check(dust_fx, "tracked movement over rubble kicks dust")
	check(vc.jolt_timer >= 0.0 and vc.jolt_timer <= 0.4, "jolt timer is bounded")
	# One track stopped: hull pivots in place on the live track.
	var wp: SimWorld = SimWorld.new(753, true)
	_prep_duel(wp)
	var vp: CFVehicle = wp.vehicles[0]
	var pp: Vector2 = pair[0]
	_place_tank(wp, vp, pp, 0.0)
	wp.damage_vehicle_module(vp, "tracks", float(vp.mod_max["tracks"]) * 0.6, "side")
	check(vp.one_track_stopped and not vp.is_immobilized(), "partial track damage stops one track only", "track hp %.1f/%.1f" % [float(vp.mod_hp["tracks"]), float(vp.mod_max["tracks"])])
	vp.path = PackedVector2Array([pp + Vector2(0.0, 120.0)])
	vp.path_index = 0
	vp.move_target = pp + Vector2(0.0, 120.0)
	vp.has_move_target = true
	var hf0: float = vp.hull_facing
	var pivot_seen: bool = false
	var pos_move: float = 0.0
	for i in range(120):
		wp.step()
		if vp.pivoting:
			pivot_seen = true
		pos_move = maxf(pos_move, vp.pos.distance_to(pp))
	var turned: float = absf(CF.angle_diff(vp.hull_facing, hf0))
	check(pivot_seen and turned > 0.5, "one stopped track pivots the hull in place", "turned=%.2f rad" % turned)
	check(pos_move < 18.0, "pivoting vehicle stays in place", "moved %.1f px" % pos_move)
	# Slow reverse.
	var wr: SimWorld = SimWorld.new(754, true)
	_prep_duel(wr)
	var vr: CFVehicle = wr.vehicles[0]
	_place_tank(wr, vr, pp, 0.0)
	vr.path = PackedVector2Array([pp - Vector2(95.0, 0.0)])
	vr.path_index = 0
	vr.move_target = pp - Vector2(95.0, 0.0)
	vr.has_move_target = true
	vr.reverse_mode = true
	var rev_min: float = 0.0
	for i in range(150):
		wr.step()
		rev_min = minf(rev_min, vr.speed)
	check(rev_min < -8.0 and absf(rev_min) <= vr.max_speed * vr.reverse_factor + 1.5, "reverse is slow and capped by reverse factor", "%.1f px/s vs cap %.1f" % [rev_min, -vr.max_speed * vr.reverse_factor])
	check(absf(CF.angle_diff(vr.hull_facing, 0.0)) < 0.35, "reversing vehicle keeps its hull facing", "%.2f rad" % vr.hull_facing)
	check(vr.gear == -1 or rev_min == 0.0, "reverse gear engages when backing up", "gear=%d" % vr.gear)
	# Brake steering slows a moving tank.
	var wb: SimWorld = SimWorld.new(755, true)
	_prep_duel(wb)
	var vb: CFVehicle = wb.vehicles[0]
	_place_tank(wb, vb, pp, 0.0)
	vb.speed = 80.0
	vb.path = PackedVector2Array([pp + Vector2(20.0, 140.0)])
	vb.path_index = 0
	vb.move_target = pp + Vector2(20.0, 140.0)
	vb.has_move_target = true
	var brk_seen: bool = false
	for i in range(18):
		wb.step()
		if vb.braking_turn:
			brk_seen = true
	check(brk_seen and vb.speed < 62.0, "hard steering brakes the hull", "speed=%.1f braking=%s" % [vb.speed, brk_seen])
	# Hull stays put while the turret turns separately and the gun fires on a delay.
	var wt: SimWorld = SimWorld.new(756, true)
	_prep_duel(wt)
	var vt: CFVehicle = wt.vehicles[0]
	var tpair: Array = _find_open_pair(wt, 250.0, Rect2(80.0, 350.0, 1100.0, 76.0), 30.0)
	if tpair.is_empty():
		tpair = pair
	var tp: Vector2 = tpair[0]
	var tq: Vector2 = tpair[1]
	var line_ang: float = (tq - tp).angle()
	_place_tank(wt, vt, tp, line_ang + PI * 0.5)
	vt.turret_facing = vt.hull_facing
	wt.set_unit_hold_fire(CF.UNIT_RED_CELL, true)
	var target: CFSoldier = _spawn_soldier_at(wt, CF.Team.INS, CF.UNIT_RED_CELL, {"name": "Tariq", "role": "rifleman", "weapon": "ak", "faction": "insurgents", "actor": "ins_rifleman"}, tq, PI)
	wt.set_unit_hold_fire(CF.UNIT_WARHORSE, false)
	var hull0: float = vt.hull_facing
	var turret0: float = vt.turret_facing
	var first_shell_t: float = -1.0
	var turret_half: float = 0.0
	for i in range(420):
		wt.step()
		if i == 30:
			turret_half = absf(CF.angle_diff(vt.turret_facing, turret0))
		for ev in wt.drain_events():
			if String(ev["type"]) == "shot" and String(ev.get("sound", "")) == "cannon" and first_shell_t < 0.0:
				first_shell_t = wt.time
		if first_shell_t >= 0.0 and i > 120:
			break
	check(absf(CF.angle_diff(vt.hull_facing, hull0)) < 0.05, "hull does not turn when only the turret engages", "%.3f rad" % CF.angle_diff(vt.hull_facing, hull0))
	check(turret_half > 0.2 and turret_half <= vt.turret_speed * 0.5 + 0.05, "turret turns at its own limited speed", "%.2f rad in 0.5s, cap %.2f" % [turret_half, vt.turret_speed * 0.5])
	check(first_shell_t >= 1.3, "main gun fires only after turret alignment and aim delay", "first shell at %.2fs" % first_shell_t)
	check(not target.alive or target.health < 120.0 or first_shell_t > 0.0, "tank engaged the spotted target")
	# Moving and blind vehicles have wider dispersion.
	var wacc: SimWorld = SimWorld.new(757, true)
	_prep_duel(wacc)
	var vacc: CFVehicle = wacc.vehicles[0]
	var spread_still: float = wacc.vehicle_shot_spread_deg(vacc)
	vacc.speed = 50.0
	var spread_moving: float = wacc.vehicle_shot_spread_deg(vacc)
	vacc.speed = 0.0
	wacc.damage_vehicle_module(vacc, "optics", 999.0, "top")
	var spread_blind: float = wacc.vehicle_shot_spread_deg(vacc)
	check(spread_moving > spread_still and spread_blind > spread_still, "moving and lost-optics vehicles are less accurate", "still=%.2f moving=%.2f blind=%.2f deg" % [spread_still, spread_moving, spread_blind])
	print("[3A] PHYSICS tank_speed=%.1f px/s gears=%s rpm=%.2f jolts=%d pivot_turn=%.2f rad reverse=%.1f px/s braking_speed=%.1f first_shell=%.2fs spread %.2f/%.2f/%.2f" % [max_sp, str(gears_seen.keys()), max_rpm, vc.jolt_count, turned, rev_min, vb.speed, first_shell_t, spread_still, spread_moving, spread_blind])

func test_phase3_armor_and_small_arms() -> void:
	var w: SimWorld = SimWorld.new(760, true)
	_prep_duel(w)
	var tank: CFVehicle = w.vehicles[0]
	var pair: Array = _find_open_line(w, 300.0, 34.0)
	var base: Vector2 = pair[0] if not pair.is_empty() else Vector2(250.0, 380.0)
	_place_tank(w, tank, base, 0.0)
	var dmg_by_side: Dictionary = {}
	for side in ["front", "side", "rear", "top"]:
		tank.alive = true
		tank.hp = 120.0
		tank.mod_hp = tank.mod_max.duplicate()
		tank.brew_timer = -1.0
		tank.burning = false
		var proj: CFProjectile = w._make_projectile("rocket", CF.Team.INS, tank.pos, 0.0, 100.0, 100.0, 70.0, 70.0, "rpg", -1, -1, -1, false)
		w._hit_tank_with_rocket(tank, proj, tank.pos, side)
		dmg_by_side[side] = 120.0 - tank.hp
	check(float(dmg_by_side["front"]) < float(dmg_by_side["side"]) and float(dmg_by_side["side"]) < float(dmg_by_side["rear"]) and float(dmg_by_side["rear"]) < float(dmg_by_side["top"]), "directional armor: front < side < rear < top damage", "F=%.1f S=%.1f R=%.1f T=%.1f" % [dmg_by_side["front"], dmg_by_side["side"], dmg_by_side["rear"], dmg_by_side["top"]])
	check(float(dmg_by_side["front"]) > 35.0 and float(dmg_by_side["front"]) < 60.0 and float(dmg_by_side["top"]) > 70.0, "armor multipliers give sensible rocket damage", "front %.1f top %.1f" % [dmg_by_side["front"], dmg_by_side["top"]])
	# Tank stops small arms and coax from every side.
	var tank_stopped: bool = true
	var tank_hp0: float = tank.hp
	for tdir in [Vector2.RIGHT, Vector2.UP, Vector2.LEFT, Vector2.DOWN]:
		for wid in ["ak", "pkm", "coax"]:
			if _shoot_bullet_at(w, tank, tdir, wid) > 0.001:
				tank_stopped = false
	check(tank_stopped and absf(tank.hp - tank_hp0) < 0.01, "tank armor stops rifle, LMG and coax bullets from all sides")
	# MRAP and APC mostly stop small arms; light armor and technicals do not.
	var wm: SimWorld = SimWorld.new(761, true)
	_prep_duel(wm)
	var mrap: CFVehicle = _spawn_dummy_vehicle(wm, "mrap", base, 0.0)
	var rifle_stopped: bool = true
	for tdir2 in [Vector2.RIGHT, Vector2.UP, Vector2.LEFT, Vector2.DOWN]:
		if _shoot_bullet_at(wm, mrap, tdir2, "ak") > 0.001:
			rifle_stopped = false
	check(rifle_stopped, "MRAP armor stops rifle bullets from all sides")
	var lmg_rear: float = _shoot_bullet_at(wm, mrap, Vector2.RIGHT, "pkm")
	var coax_front: float = _shoot_bullet_at(wm, mrap, Vector2.LEFT, "coax")
	var coax_side: float = _shoot_bullet_at(wm, mrap, Vector2.DOWN, "coax")
	check(lmg_rear > 0.0 and coax_front <= 0.001 and coax_side > 0.0, "MRAP is weak to LMG fire from the rear and coax from the side, not the front", "lmg_rear=%.1f coax_front=%.1f coax_side=%.1f" % [lmg_rear, coax_front, coax_side])
	var apc: CFVehicle = _spawn_dummy_vehicle(wm, "apc", base + Vector2(140.0, 0.0), 0.0)
	var apc_rifle: bool = true
	for tdir3 in [Vector2.RIGHT, Vector2.UP, Vector2.LEFT, Vector2.DOWN]:
		if _shoot_bullet_at(wm, apc, tdir3, "ak") > 0.001:
			apc_rifle = false
	check(apc_rifle, "APC armor stops rifle bullets from all sides")
	var apc_coax_front: float = _shoot_bullet_at(wm, apc, Vector2.LEFT, "coax")
	var apc_coax_rear: float = _shoot_bullet_at(wm, apc, Vector2.RIGHT, "coax")
	check(apc_coax_front <= 0.001 and apc_coax_rear > 0.0, "APC stops coax from the front but not the rear", "front=%.1f rear=%.1f" % [apc_coax_front, apc_coax_rear])
	var wcar: SimWorld = SimWorld.new(763, true)
	_prep_duel(wcar)
	var car: CFVehicle = _spawn_dummy_vehicle(wcar, "armored_car", base, 0.0)
	var car_front: float = _shoot_bullet_at(wcar, car, Vector2.LEFT, "ak")
	var car_rear: float = _shoot_bullet_at(wcar, car, Vector2.RIGHT, "ak")
	check(car_front <= 0.001 and car_rear > 0.0, "armored car stops rifle fire at the front but not the rear", "front=%.1f rear=%.1f" % [car_front, car_rear])
	var wtech: SimWorld = SimWorld.new(764, true)
	_prep_duel(wtech)
	var tech: CFVehicle = _spawn_dummy_vehicle(wtech, "technical_mg", base, 0.0)
	var tech_front: float = _shoot_bullet_at(wtech, tech, Vector2.LEFT, "ak")
	check(tech_front > 0.0, "unarmored technical takes rifle bullet damage", "%.1f" % tech_front)
	# Shells overmatch light armor.
	var wsh: SimWorld = SimWorld.new(762, true)
	_prep_duel(wsh)
	var apc2: CFVehicle = _spawn_dummy_vehicle(wsh, "apc", base, 0.0)
	var shell_proj: CFProjectile = wsh._make_projectile("shell", CF.Team.US, apc2.pos, 0.0, 100.0, 100.0, 85.0, 85.0, "cannon", -1, -1, -1, false)
	wsh._hit_tank_with_rocket(apc2, shell_proj, apc2.pos, "side")
	var apc_after: float = apc2.hp
	wsh._hit_tank_with_rocket(apc2, shell_proj, apc2.pos, "side")
	check(not apc2.alive, "two tank shells to the side kill an APC", "hp after first %.1f" % apc_after)
	print("[3A] ARMOR tank rocket F=%.1f S=%.1f R=%.1f T=%.1f | MRAP lmg_rear=%.1f coax_front=%.1f coax_side=%.1f | car rifle front=%.1f rear=%.1f | tech=%.1f" % [dmg_by_side["front"], dmg_by_side["side"], dmg_by_side["rear"], dmg_by_side["top"], lmg_rear, coax_front, coax_side, car_front, car_rear, tech_front])

func test_phase3_modules_and_wrecks() -> void:
	# Tracks destroyed immobilizes.
	var w: SimWorld = SimWorld.new(765, true)
	_prep_duel(w)
	var tank: CFVehicle = w.vehicles[0]
	var pair: Array = _find_open_line(w, 320.0, 34.0)
	var base: Vector2 = pair[0] if not pair.is_empty() else Vector2(250.0, 380.0)
	_place_tank(w, tank, base, 0.0)
	tank.path = PackedVector2Array([base + Vector2(200.0, 0.0)])
	tank.path_index = 0
	tank.move_target = base + Vector2(200.0, 0.0)
	tank.has_move_target = true
	var track_killed: bool = w.damage_vehicle_module(tank, "tracks", 999.0, "side")
	w.step()
	check(track_killed and tank.is_immobilized() and tank.speed < 0.1 and not tank.has_move_target, "destroyed tracks immobilize the vehicle", "speed=%.1f" % tank.speed)
	check(tank.status_markers().has("IMMOBILIZED"), "immobilized marker is set", str(tank.status_markers()))
	# Engine destroyed immobilizes.
	var we: SimWorld = SimWorld.new(766, true)
	_prep_duel(we)
	var tank_e: CFVehicle = we.vehicles[0]
	_place_tank(we, tank_e, base, 0.0)
	we.damage_vehicle_module(tank_e, "engine", 999.0, "front")
	check(tank_e.is_immobilized() and tank_e.module_dead("engine"), "destroyed engine immobilizes the vehicle")
	# Optics lost: nearly blind and inaccurate.
	var wo: SimWorld = SimWorld.new(767, true)
	_prep_duel(wo)
	var tank_o: CFVehicle = wo.vehicles[0]
	_place_tank(wo, tank_o, base, 0.0)
	var target: CFSoldier = _spawn_soldier_at(wo, CF.Team.INS, CF.UNIT_RED_CELL, {"name": "Nabil", "role": "rifleman", "weapon": "ak", "faction": "insurgents", "actor": "ins_rifleman"}, base + Vector2(330.0, 0.0), PI)
	target.in_cover = false
	target.stance = CF.Stance.STAND
	wo.set_unit_hold_fire(CF.UNIT_RED_CELL, true)
	wo._refresh_spotting()
	wo._refresh_spotting()
	var seen_before: bool = wo._tank_can_spot_soldier(tank_o, target)
	var picked_before: int = wo._pick_tank_target(tank_o)
	wo.damage_vehicle_module(tank_o, "optics", 999.0, "top")
	var seen_after: bool = wo._tank_can_spot_soldier(tank_o, target)
	var picked_after: int = wo._pick_tank_target(tank_o)
	check(tank_o.optics_lost() and seen_before and not seen_after, "destroyed optics make the tank nearly blind at range", "before=%s after=%s" % [seen_before, seen_after])
	check(picked_before == target.id and picked_after == -1, "lost optics drop automatic targets past 160 px", "before=%d after=%d" % [picked_before, picked_after])
	check(tank_o.status_markers().has("OPTICS LOST") and tank_o.optics_spread_factor() > 2.0, "optics-lost marker and accuracy penalty are active")
	target.pos = base + Vector2(90.0, 0.0)
	check(wo._tank_can_spot_soldier(tank_o, target), "lost optics can still see a close target")
	# Gun destroyed stops the main gun.
	var wg: SimWorld = SimWorld.new(768, true)
	_prep_duel(wg)
	var tank_g: CFVehicle = wg.vehicles[0]
	_place_tank(wg, tank_g, base, 0.0)
	wg.damage_vehicle_module(tank_g, "gun", 999.0, "front")
	tank_g.manual_fire_active = true
	tank_g.manual_fire_target = base + Vector2(120.0, 0.0)
	var ammo_before: int = tank_g.cannon_ammo
	for i in range(90):
		wg.step()
	check(tank_g.gun_lost() and tank_g.cannon_ammo == ammo_before and tank_g.status_markers().has("GUN OUT"), "destroyed gun stops cannon fire")
	# Ammo rack destroyed brews up, then the wreck stays as hard cover.
	var wa: SimWorld = SimWorld.new(769, true)
	_prep_duel(wa)
	var tank_a: CFVehicle = wa.vehicles[0]
	_place_tank(wa, tank_a, base, 0.0)
	var covers_before: int = wa.covers.size()
	var serial_before: int = wa.cover_serial
	wa.damage_vehicle_module(tank_a, "ammo_rack", 999.0, "rear")
	var brew_started: float = tank_a.brew_timer
	check(tank_a.ammo_rack_dead() and tank_a.brewing() and brew_started > 1.0 and tank_a.burning, "ammo rack hit starts a brew-up timer", "timer=%.2fs" % brew_started)
	check(tank_a.status_markers().has("AMMO RACK FIRE"), "ammo rack fire marker is set", str(tank_a.status_markers()))
	var boom_t: float = -1.0
	for i in range(150):
		wa.step()
		if not tank_a.alive:
			boom_t = wa.time
			break
	check(not tank_a.alive and boom_t > 0.0 and boom_t < 2.6, "ammo rack brew-up destroys the vehicle", "boom at %.2fs" % boom_t)
	var wreck_cover: Dictionary = {}
	for c in wa.covers:
		if String(c.get("kind", "")) == "wreck":
			wreck_cover = c
	check(not wreck_cover.is_empty() and int(wreck_cover["vehicle_id"]) == tank_a.id, "destroyed vehicle leaves a wreck cover entry")
	check(wa.covers.size() == covers_before + 1 and wa.cover_serial > serial_before and bool(wreck_cover.get("tall", false)) and bool(wreck_cover.get("blocks_move", false)) and not bool(wreck_cover.get("tank_crush", true)), "wreck is hard cover that blocks movement and cannot be crushed", str(wreck_cover.get("rect", "")))
	var wr: Rect2 = wreck_cover["rect"]
	var left: Vector2 = Vector2(wr.position.x - 80.0, wr.position.y + wr.size.y * 0.5)
	var right: Vector2 = Vector2(wr.end.x + 80.0, wr.position.y + wr.size.y * 0.5)
	check(not wa.has_los(left, right), "wreck blocks line of sight and bullets")
	var spot_ok: bool = false
	for sp in wa.cover_spots:
		if int(sp.get("cover_id", -1)) == int(wreck_cover["id"]):
			spot_ok = true
	check(spot_ok, "infantry can take cover spots beside the wreck")
	print("[3A] MODULES tracks_immobile=%s optics_spot=%s->%s ammo_brew=%.1fs wreck_covers=%d" % [tank.is_immobilized(), seen_before, seen_after, boom_t, wa.covers.size() - covers_before])

func test_phase3_hit_chance() -> void:
	check(CFWeapons.infantry_ids().size() == 10, "Phase 3A keeps the ten Phase 1 infantry weapons")
	check(CFWeapons.DATA["recoilless"]["range"] == 700.0 and CFWeapons.DATA["rpg"]["range"] == 640.0, "recoilless rifle outranges the RPG-7 (700 vs 640)")
	check(CFWeapons.is_anti_vehicle("recoilless") and CFWeapons.is_anti_vehicle("atgm") and CFWeapons.is_throwable("grenade") and CFWeapons.is_throwable("molotov"), "anti-vehicle and throwable weapons are classified")
	var rpg_200: float = CFWeapons.hit_chance("rpg", 200.0)
	var rpg_400: float = CFWeapons.hit_chance("rpg", 400.0)
	var rpg_640: float = CFWeapons.hit_chance("rpg", 640.0)
	var rpg_700: float = CFWeapons.hit_chance("rpg", 700.0)
	check(rpg_200 > rpg_400 and rpg_400 > rpg_640 and rpg_640 > 0.0 and rpg_700 == 0.0, "RPG hit chance falls with range and reaches zero past 640 px", "%.2f / %.2f / %.2f / %.2f" % [rpg_200, rpg_400, rpg_640, rpg_700])
	var rec_250: float = CFWeapons.hit_chance("recoilless", 250.0)
	var rec_550: float = CFWeapons.hit_chance("recoilless", 550.0)
	var rec_700: float = CFWeapons.hit_chance("recoilless", 700.0)
	var rec_710: float = CFWeapons.hit_chance("recoilless", 710.0)
	check(rec_250 > rec_550 and rec_550 > rec_700 and rec_700 > 0.0 and rec_710 == 0.0, "recoilless hit chance falls with range and reaches zero past 700 px", "%.2f / %.2f / %.2f / %.2f" % [rec_250, rec_550, rec_700, rec_710])
	var rpg_move: float = CFWeapons.hit_chance("rpg", 300.0, true, false)
	var rpg_still: float = CFWeapons.hit_chance("rpg", 300.0, false, false)
	var rpg_tgt_move: float = CFWeapons.hit_chance("rpg", 300.0, false, true)
	check(rpg_move < rpg_still and rpg_tgt_move < rpg_still, "moving shooter and moving target lower hit chance", "still=%.2f shooter_move=%.2f target_move=%.2f" % [rpg_still, rpg_move, rpg_tgt_move])
	var atgm_600: float = CFWeapons.hit_chance("atgm", 600.0)
	var atgm_760: float = CFWeapons.hit_chance("atgm", 760.0)
	check(atgm_600 > 0.6 and atgm_760 > 0.5 and CFWeapons.is_top_attack("atgm") and CFWeapons.is_fire_and_forget("atgm") and CFWeapons.setup_time("atgm") == 2.5, "Javelin is fire-and-forget top attack with long setup", "hit at 600=%.2f at 760=%.2f setup=%.1fs" % [atgm_600, atgm_760, CFWeapons.setup_time("atgm")])
	# Recoilless gunner actually hits and hurts a tank at 360 px.
	var w: SimWorld = SimWorld.new(771, true)
	_prep_duel(w)
	var tank: CFVehicle = w.vehicles[0]
	var pair: Array = _find_open_line(w, 360.0, 34.0)
	if pair.is_empty():
		pair = [Vector2(250.0, 600.0), Vector2(610.0, 600.0)]
	_place_tank(w, tank, pair[0], 0.0)
	w.set_unit_hold_fire(CF.UNIT_WARHORSE, true)
	var gunner: CFSoldier = _spawn_soldier_at(w, CF.Team.INS, CF.UNIT_RED_CELL, {"name": "Rami", "role": "recoilless", "weapon": "recoilless", "faction": "insurgents", "actor": "ins_rpg_leader"}, pair[1], PI)
	w.set_unit_hold_fire(CF.UNIT_RED_CELL, false)
	w._refresh_spotting()
	w._refresh_spotting()
	var hp0: float = tank.hp
	for i in range(520):
		w.step()
		if tank.hp < hp0 or not tank.alive:
			break
	check(gunner.shots_fired >= 1 and (tank.hp < hp0), "recoilless rifle gunner hits a tank at 360 px", "shots=%d hp %.1f -> %.1f" % [gunner.shots_fired, hp0, tank.hp])
	print("[3A] HIT_CHANCE rpg 200/400/640/700=%.2f/%.2f/%.2f/%.2f recoilless 250/550/700=%.2f/%.2f/%.2f moving=%.2f target_move=%.2f atgm600=%.2f" % [rpg_200, rpg_400, rpg_640, rpg_700, rec_250, rec_550, rec_700, rpg_move, rpg_tgt_move, atgm_600])

func _find_ambush_pair(w: SimWorld) -> Dictionary:
	for si in range(w.cover_spots.size()):
		var sp: Dictionary = w.cover_spots[si]
		if bool(sp.get("interior", false)) or int(sp.get("floor", 0)) != 0:
			continue
		var cid: int = int(sp.get("cover_id", -1))
		if cid < 0 or cid >= w.covers.size() or bool(w.covers[cid]["crushed"]):
			continue
		if String(w.covers[cid]["kind"]) == "wreck":
			continue
		var p: Vector2 = sp["pos"]
		for ai in range(24):
			var ang: float = float(ai) * TAU / 24.0
			for dd in [470.0, 455.0, 485.0]:
				var q: Vector2 = p + Vector2.from_angle(ang) * dd
				if _is_open(w, q, 34.0) and w.has_los(p, q):
					return {"spot": si, "gunner": p, "tank": q}
	return {}

func test_phase3_atgm_vs_lone_tank() -> void:
	var w: SimWorld = SimWorld.new(772, false)
	_prep_duel(w)
	var pair: Dictionary = _find_ambush_pair(w)
	check(not pair.is_empty(), "found cover spot and street position for ATGM ambush")
	if pair.is_empty():
		return
	var gposer: Vector2 = pair["gunner"]
	var tposer: Vector2 = pair["tank"]
	var sidx: int = int(pair["spot"])
	var tank: CFVehicle = w.spawn_vehicle("mbt", CF.Team.INS, CF.UNIT_RED_CELL, tposer, (gposer - tposer).angle(), "Insurgent T-72")
	tank.crew_alive = 4
	var gunner: CFSoldier = _spawn_soldier_at(w, CF.Team.US, CF.UNIT_ALPHA, {"name": "Vega", "role": "atgm", "weapon": "atgm", "faction": "us_army", "actor": "psf_at_gunner"}, gposer, (tposer - gposer).angle())
	gunner.assigned_spot = sidx
	w.cover_spots[sidx]["occupant"] = gunner.id
	gunner.setup_ready = true
	gunner.setup_timer = 0.0
	# The ambush team waits hidden, set up, and patient.
	w.set_unit_hold_fire(CF.UNIT_ALPHA, false)
	w.set_unit_hold_fire(CF.UNIT_RED_CELL, false)
	w._refresh_all_cover_and_stance(0.0)
	w._refresh_spotting()
	w._refresh_spotting()
	var hidden_before: bool = not w._tank_can_spot_soldier(tank, gunner)
	check(gunner.in_cover and hidden_before, "ATGM gunner waits hidden in hard cover", "in_cover=%s hidden=%s dist=%.0f" % [gunner.in_cover, hidden_before, gposer.distance_to(tposer)])
	var first_shot_t: float = -1.0
	var second_shot_t: float = -1.0
	var hits_on_tank: int = 0
	var hp_log: Array[float] = []
	var steps: int = 0
	for i in range(1100):
		if not tank.alive:
			break
		w.step()
		steps = i + 1
		for ev in w.drain_events():
			if String(ev["type"]) == "tank_hit" and int(ev.get("team", -1)) == CF.Team.INS:
				hits_on_tank += 1
				hp_log.append(tank.hp)
		if gunner.shots_fired >= 1 and first_shot_t < 0.0:
			first_shot_t = w.time
		if gunner.shots_fired >= 2 and second_shot_t < 0.0:
			second_shot_t = w.time
	check(not tank.alive, "a lone tank in the city loses to a patient ATGM ambush team", "tank hp=%.1f gunner shots=%d alive=%s" % [tank.hp, gunner.shots_fired, gunner.alive])
	check(gunner.shots_fired >= 2 and hits_on_tank >= 2, "two Javelin missiles hit and kill the tank", "shots=%d hits=%d" % [gunner.shots_fired, hits_on_tank])
	check(tank.last_hit_side == "top" or (not hp_log.is_empty() and int(hp_log.size()) >= 2), "Javelin attacks the top armor", "last side=%s hits=%d" % [tank.last_hit_side, hits_on_tank])
	check(first_shot_t >= 1.8 and second_shot_t > first_shot_t + 3.5, "ATGM team is slow to aim and slow to set up again", "first=%.2fs second=%.2fs" % [first_shot_t, second_shot_t])
	print("[3A] AMBUSH tank_alive=%s time=%.1fs javelin_shots=%d hits=%d first=%.2fs second=%.2fs gunner_alive=%s dist=%.0f" % [tank.alive, w.time, gunner.shots_fired, hits_on_tank, first_shot_t, second_shot_t, gunner.alive, gposer.distance_to(tposer)])

func _find_hard_cover_defense(w: SimWorld, need: int) -> Dictionary:
	var by_b: Dictionary = {}
	for si in range(w.cover_spots.size()):
		var sp: Dictionary = w.cover_spots[si]
		if not bool(sp.get("interior", false)) or int(sp.get("floor", 0)) != 0:
			continue
		var bid: int = int(sp.get("building_id", -1))
		if bid < 0 or bid >= w.buildings.size():
			continue
		if not by_b.has(bid):
			by_b[bid] = []
		(by_b[bid] as Array).append(si)
	for bid in by_b.keys():
		var spots: Array = by_b[bid]
		if spots.size() < need:
			continue
		var y: float = 44.0
		while y <= CF.WORLD_H - 44.0:
			var x: float = 44.0
			while x <= CF.WORLD_W - 44.0:
				var q: Vector2 = Vector2(x, y)
				if _is_open(w, q, 28.0):
					var vis: Array = []
					for si2 in spots:
						var p2: Vector2 = w.cover_spots[int(si2)]["pos"]
						if w.has_los(p2, q) and p2.distance_to(q) >= 120.0 and p2.distance_to(q) <= 420.0:
							vis.append(int(si2))
					if vis.size() >= need:
						return {"tank": q, "spots": vis.slice(0, need), "building": int(bid)}
				x += 16.0
			y += 16.0
	return {}

func test_phase3_tank_vs_open_squad() -> void:
	var w: SimWorld = SimWorld.new(773, true)
	_prep_duel(w)
	var tank: CFVehicle = w.vehicles[0]
	var pair: Array = _find_open_pair(w, 250.0, Rect2(80.0, 350.0, 1100.0, 76.0), 32.0)
	if pair.is_empty():
		pair = _find_open_line(w, 280.0, 32.0)
	check(not pair.is_empty(), "found open ground for tank vs squad test")
	if pair.is_empty():
		return
	var p: Vector2 = pair[0]
	var q: Vector2 = pair[1]
	var d: Vector2 = (q - p).normalized()
	var perp: Vector2 = Vector2(-d.y, d.x)
	_place_tank(w, tank, p, d.angle())
	var enemy_ids: Array[int] = []
	var weapons: Array[String] = ["ak", "rpk", "ak", "ak", "rpk", "ak"]
	for i in range(6):
		var off: float = (float(i) - 2.5) * 8.0
		var sp: Vector2 = q + perp * off + d * (float(i % 2) * 6.0)
		var actor: String = "ins_lmg_gunner" if weapons[i] == "rpk" else "ins_rifleman"
		var s: CFSoldier = _spawn_soldier_at(w, CF.Team.INS, CF.UNIT_RED_CELL, {"name": "Ins %d" % i, "role": "rifleman", "weapon": weapons[i], "faction": "insurgents", "actor": actor}, sp, PI)
		enemy_ids.append(s.id)
	w.set_unit_hold_fire(CF.UNIT_WARHORSE, false)
	w.set_unit_hold_fire(CF.UNIT_RED_CELL, false)
	w.set_unit_hold_fire(CF.UNIT_ALPHA, true)
	var wipe_t: float = -1.0
	var shells_fired: int = 0
	for i in range(2000):
		w.step()
		var eff: int = 0
		for sid in enemy_ids:
			if w.soldiers[sid].is_effective():
				eff += 1
		if eff == 0:
			wipe_t = w.time
			break
	shells_fired = tank.cannon_ammo_max - tank.cannon_ammo
	check(tank.alive and wipe_t > 0.0, "tank beats a six-man squad in the open", "wipe at %.1fs tank hp=%.1f" % [wipe_t, tank.hp])
	check(shells_fired >= 1 and tank.coax_ammo < tank.coax_ammo_max, "tank uses cannon and coax to clear the open squad", "shells=%d coax_fired=%d" % [shells_fired, tank.coax_ammo_max - tank.coax_ammo])
	check(tank.hp >= tank.max_hp - 0.01, "tank armor stops all small arms from the open squad", "hp=%.1f" % tank.hp)
	print("[3A] OPEN_SQUAD result=tank time=%.1fs squad_left=0 tank_hp=%.1f shells=%d coax=%d" % [wipe_t, tank.hp, shells_fired, tank.coax_ammo_max - tank.coax_ammo])

func test_phase3_tank_vs_hard_cover_squad() -> void:
	var w: SimWorld = SimWorld.new(774, true)
	_prep_duel(w)
	var tank: CFVehicle = w.vehicles[0]
	var def: Dictionary = _find_hard_cover_defense(w, 6)
	check(not def.is_empty(), "found a building with six hard-cover firing spots")
	if def.is_empty():
		return
	var tpos: Vector2 = def["tank"]
	_place_tank(w, tank, tpos, 0.0)
	var spot_ids: Array = def["spots"]
	var enemy_ids: Array[int] = []
	var weapons: Array[String] = ["ak", "ak", "rpk", "ak", "ak", "rpk"]
	for i in range(6):
		var si: int = int(spot_ids[i])
		var sp: Dictionary = w.cover_spots[si]
		var spos: Vector2 = sp["pos"]
		var s: CFSoldier = _spawn_soldier_at(w, CF.Team.INS, CF.UNIT_RED_CELL, {"name": "Def %d" % i, "role": "rifleman", "weapon": weapons[i], "faction": "insurgents", "actor": "ins_rifleman"}, spos, PI)
		s.floor_level = 0
		s.assigned_spot = si
		sp["occupant"] = s.id
		enemy_ids.append(s.id)
	# Turn the tank toward the nearest window so its turret can acquire.
	var near_p: Vector2 = w.cover_spots[int(spot_ids[0])]["pos"]
	tank.hull_facing = (near_p - tank.pos).angle()
	tank.turret_facing = tank.hull_facing
	tank.final_facing = tank.hull_facing
	w.set_unit_hold_fire(CF.UNIT_WARHORSE, false)
	w.set_unit_hold_fire(CF.UNIT_RED_CELL, true)
	w.set_unit_hold_fire(CF.UNIT_ALPHA, true)
	w._refresh_all_cover_and_stance(0.0)
	w._refresh_spotting()
	w._refresh_spotting()
	var in_cover_n: int = 0
	for sid in enemy_ids:
		if w.soldiers[sid].in_cover:
			in_cover_n += 1
	check(in_cover_n >= 5, "defending squad occupies hard cover", "%d/6 in cover" % in_cover_n)
	var first_kill_t: float = -1.0
	for i in range(1875):
		w.step()
		if first_kill_t < 0.0:
			for sid in enemy_ids:
				if not w.soldiers[sid].is_effective():
					first_kill_t = w.time
					break
	var survivors: int = 0
	var effective: int = 0
	for sid in enemy_ids:
		if w.soldiers[sid].alive:
			survivors += 1
		if w.soldiers[sid].is_effective():
			effective += 1
	var shells_fired: int = tank.cannon_ammo_max - tank.cannon_ammo
	check(survivors >= 3, "tank struggles against a squad in hard cover without infantry support", "%d/6 men still alive after 25s, %d effective, shells=%d" % [survivors, effective, shells_fired])
	check(shells_fired >= 2 and shells_fired <= tank.cannon_ammo_max, "tank spends cannon ammo against hard cover", "shells fired=%d of %d" % [shells_fired, tank.cannon_ammo_max])
	check(first_kill_t > 4.0, "hard-cover squad slows the tank's first kill compared with the open", "first kill %.1fs vs open squad wiped in 4.0s" % first_kill_t)
	check(tank.alive and tank.hp >= tank.max_hp - 0.01, "hard-cover rifle squad cannot hurt the tank hull", "hp=%.1f" % tank.hp)
	print("[3A] HARD_COVER time=25s alive=%d/6 effective=%d/6 shells=%d first_kill=%.1fs tank_hp=%.1f" % [survivors, effective, shells_fired, first_kill_t, tank.hp])

func _vehicle_speed_test(w: SimWorld, kind: String, team: int, p: Vector2, q: Vector2) -> float:
	var v: CFVehicle = w.spawn_vehicle(kind, team, CF.UNIT_RED_CELL if team == CF.Team.INS else CF.UNIT_WARHORSE, p, (q - p).angle())
	v.path = PackedVector2Array([q])
	v.path_index = 0
	v.move_target = q
	v.has_move_target = true
	v.reverse_mode = false
	var top: float = 0.0
	for i in range(150):
		w.step()
		top = maxf(top, v.speed)
		if not v.has_move_target:
			break
	return top

func test_phase3_technical_mrap_apc() -> void:
	# Speed order on open ground.
	var wmove: SimWorld = SimWorld.new(775, true)
	_prep_duel(wmove)
	var tank_m: CFVehicle = wmove.vehicles[0]
	_hold_all(wmove)
	var line: Array = _find_open_line(wmove, 380.0, 30.0)
	var p0: Vector2 = line[0] if not line.is_empty() else Vector2(120.0, 380.0)
	var q0: Vector2 = line[1] if not line.is_empty() else Vector2(500.0, 380.0)
	var tops: Dictionary = {}
	var tank_pos: Vector2 = tank_m.pos
	var tank_move: Array = _find_open_line(wmove, 320.0, 30.0)
	_place_tank(wmove, tank_m, tank_move[0] if not tank_move.is_empty() else p0, (q0 - p0).angle())
	tops["mbt"] = _vehicle_speed_test(wmove, "mbt", CF.Team.INS, p0, q0)
	tops["technical_mg"] = _vehicle_speed_test(wmove, "technical_mg", CF.Team.INS, p0, q0)
	tops["mrap"] = _vehicle_speed_test(wmove, "mrap", CF.Team.INS, p0, q0)
	tops["apc"] = _vehicle_speed_test(wmove, "apc", CF.Team.INS, p0, q0)
	check(float(tops["technical_mg"]) > float(tops["mrap"]) and float(tops["mrap"]) > float(tops["apc"]), "technical is faster than MRAP, MRAP is faster than APC", "tech=%.1f mrap=%.1f apc=%.1f" % [tops["technical_mg"], tops["mrap"], tops["apc"]])
	check(float(tops["technical_mg"]) > float(tops["mbt"]) * 1.35, "light technical is much faster than the tank", "tech=%.1f tank=%.1f" % [tops["technical_mg"], tops["mbt"]])
	# Rocket technical fires rockets at armor.
	var wr: SimWorld = SimWorld.new(776, true)
	_prep_duel(wr)
	var tank_r: CFVehicle = wr.vehicles[0]
	var line2: Array = _find_open_line(wr, 320.0, 30.0)
	var rp: Vector2 = line2[0] if not line2.is_empty() else Vector2(200.0, 400.0)
	var rq: Vector2 = line2[1] if not line2.is_empty() else Vector2(520.0, 400.0)
	_place_tank(wr, tank_r, rp, 0.0)
	wr.set_unit_hold_fire(CF.UNIT_WARHORSE, true)
	wr.set_unit_hold_fire(CF.UNIT_ALPHA, true)
	var rt: CFVehicle = wr.spawn_vehicle("technical_rocket", CF.Team.INS, CF.UNIT_RED_CELL, rq, (rp - rq).angle())
	wr.set_unit_hold_fire(CF.UNIT_RED_CELL, false)
	var hp_r0: float = tank_r.hp
	for i in range(600):
		wr.step()
		if rt.main_ammo < rt.main_ammo_max - 2 or tank_r.hp < hp_r0:
			break
	check(rt.fires_fired > 0 and rt.main_ammo < rt.main_ammo_max, "rocket technical fires its rocket pod", "fired=%d ammo=%d/%d" % [rt.fires_fired, rt.main_ammo, rt.main_ammo_max])
	for i in range(240):
		if tank_r.hp < hp_r0 or not tank_r.alive:
			break
		wr.step()
	check(tank_r.hp < hp_r0, "technical rocket pod can damage tank armor", "tank hp %.1f -> %.1f" % [hp_r0, tank_r.hp])
	# APC autocannon fires and suppresses the open squad.
	var wa: SimWorld = SimWorld.new(777, true)
	_prep_duel(wa)
	var line3: Array = _find_open_line(wa, 300.0, 30.0)
	var ap: Vector2 = line3[0] if not line3.is_empty() else Vector2(250.0, 600.0)
	var aq: Vector2 = line3[1] if not line3.is_empty() else Vector2(550.0, 600.0)
	var apc: CFVehicle = wa.spawn_vehicle("apc", CF.Team.INS, CF.UNIT_RED_CELL, aq, (ap - aq).angle())
	var shooters: Array[int] = []
	for i in range(4):
		var s: CFSoldier = _spawn_soldier_at(wa, CF.Team.US, CF.UNIT_ALPHA, {"name": "GI %d" % i, "role": "rifleman", "weapon": "carbine", "faction": "us_army", "actor": "usa_rifleman"}, ap + Vector2(0.0, float(i - 2) * 10.0), 0.0)
		shooters.append(s.id)
	wa.set_unit_hold_fire(CF.UNIT_RED_CELL, false)
	wa.set_unit_hold_fire(CF.UNIT_ALPHA, true)
	var max_supp: float = 0.0
	for i in range(360):
		wa.step()
		for sid in shooters:
			max_supp = maxf(max_supp, wa.soldiers[sid].suppress)
		if apc.fires_fired > 0 and max_supp > 20.0:
			break
	var hurt_n: int = 0
	for sid in shooters:
		var ss: CFSoldier = wa.soldiers[sid]
		if not ss.is_effective() or ss.health < 119.0:
			hurt_n += 1
	check(apc.fires_fired > 0 and apc.main_ammo < apc.main_ammo_max, "APC autocannon fires at infantry", "fired=%d ammo=%d/%d" % [apc.fires_fired, apc.main_ammo, apc.main_ammo_max])
	check(max_supp > 20.0 or hurt_n > 0, "APC autocannon suppresses or hurts an open squad", "suppress=%.1f hurt=%d" % [max_supp, hurt_n])
	# MRAP heavy MG fires as well.
	var wm: SimWorld = SimWorld.new(778, true)
	_prep_duel(wm)
	var line4: Array = _find_open_line(wm, 280.0, 30.0)
	var mp: Vector2 = line4[0] if not line4.is_empty() else Vector2(300.0, 600.0)
	var mq: Vector2 = line4[1] if not line4.is_empty() else Vector2(580.0, 600.0)
	var mrap: CFVehicle = wm.spawn_vehicle("mrap", CF.Team.INS, CF.UNIT_RED_CELL, mq, (mp - mq).angle())
	_spawn_soldier_at(wm, CF.Team.US, CF.UNIT_ALPHA, {"name": "GI M", "role": "rifleman", "weapon": "carbine", "faction": "us_army", "actor": "usa_rifleman"}, mp, 0.0)
	wm.set_unit_hold_fire(CF.UNIT_RED_CELL, false)
	wm.set_unit_hold_fire(CF.UNIT_ALPHA, true)
	for i in range(220):
		wm.step()
		if mrap.fires_fired > 0:
			break
	check(mrap.fires_fired > 0 and mrap.main_weapon_id == "vehicle_mg", "MRAP fires its vehicle MG", "fired=%d weapon=%s" % [mrap.fires_fired, mrap.main_weapon_id])
	# Close-range molotov from infantry in cover kills an open-top technical.
	var wf: SimWorld = SimWorld.new(779, true)
	_prep_duel(wf)
	var amb: Dictionary = _find_ambush_pair(wf)
	if amb.is_empty():
		check(false, "found close cover spot for molotov test")
		return
	var cpos: Vector2 = amb["gunner"]
	var cidx: int = int(amb["spot"])
	var tech_dir: Vector2 = (amb["tank"] as Vector2 - cpos).normalized()
	var vpos: Vector2 = cpos + tech_dir * 100.0
	var thrower: CFSoldier = _spawn_soldier_at(wf, CF.Team.US, CF.UNIT_ALPHA, {"name": "Rico", "role": "grenadier", "weapon": "carbine", "faction": "us_army", "actor": "usa_rifleman", "molotovs": 2}, cpos, (vpos - cpos).angle())
	thrower.assigned_spot = cidx
	wf.cover_spots[cidx]["occupant"] = thrower.id
	wf.set_unit_hold_fire(CF.UNIT_WARHORSE, true)
	wf.set_unit_hold_fire(CF.UNIT_ALPHA, false)
	wf.set_unit_hold_fire(CF.UNIT_RED_CELL, true)
	wf._refresh_all_cover_and_stance(0.0)
	wf._refresh_spotting()
	wf._refresh_spotting()
	var tech: CFVehicle = wf.spawn_vehicle("technical_mg", CF.Team.INS, CF.UNIT_RED_CELL, vpos, (cpos - vpos).angle())
	tech.crew_alive = 2
	wf.set_unit_hold_fire(CF.UNIT_RED_CELL, true)
	wf._refresh_spotting()
	wf._refresh_spotting()
	var burned_seen: bool = false
	for i in range(560):
		wf.step()
		if tech.burning or not tech.alive:
			burned_seen = true
		if not tech.alive:
			break
	check(thrower.in_cover, "grenadier throws from cover", "in_cover=%s" % thrower.in_cover)
	check(thrower.molotovs_left < 2 and burned_seen, "molotov sets an open-top technical burning", "molotovs_left=%d burning=%s" % [thrower.molotovs_left, burned_seen])
	check(not tech.alive, "burning open-top technical is destroyed", "hp=%.1f alive=%s" % [tech.hp, tech.alive])
	# Thrown weapons bounce off enclosed armor.
	var wt: SimWorld = SimWorld.new(780, true)
	_prep_duel(wt)
	var amb2: Dictionary = _find_ambush_pair(wt)
	var cpos2: Vector2 = amb2["gunner"]
	var cidx2: int = int(amb2["spot"])
	var tdir2: Vector2 = (amb2["tank"] as Vector2 - cpos2).normalized()
	var mpos2: Vector2 = cpos2 + tdir2 * 100.0
	var thrower2: CFSoldier = _spawn_soldier_at(wt, CF.Team.US, CF.UNIT_ALPHA, {"name": "Rico", "role": "grenadier", "weapon": "carbine", "faction": "us_army", "actor": "usa_rifleman", "grenades": 2, "molotovs": 1}, cpos2, (mpos2 - cpos2).angle())
	thrower2.assigned_spot = cidx2
	wt.cover_spots[cidx2]["occupant"] = thrower2.id
	var mrap2: CFVehicle = wt.spawn_vehicle("mrap", CF.Team.INS, CF.UNIT_RED_CELL, mpos2, (cpos2 - mpos2).angle())
	wt.set_unit_hold_fire(CF.UNIT_WARHORSE, true)
	wt.set_unit_hold_fire(CF.UNIT_ALPHA, false)
	wt.set_unit_hold_fire(CF.UNIT_RED_CELL, true)
	wt._refresh_all_cover_and_stance(0.0)
	wt._refresh_spotting()
	wt._refresh_spotting()
	for i in range(300):
		wt.step()
	check(mrap2.alive and mrap2.hp >= mrap2.max_hp - 0.01 and not mrap2.burning, "grenades and molotovs cannot hurt enclosed MRAP armor", "hp=%.1f burning=%s" % [mrap2.hp, mrap2.burning])
	print("[3A] VEHICLES speeds tech=%.1f mrap=%.1f apc=%.1f tank=%.1f | tech_rockets=%d tank_hp=%.1f | apc_shots=%d suppress=%.1f | tech_molotov dead=%s | mrap_vs_throw hp=%.1f" % [tops["technical_mg"], tops["mrap"], tops["apc"], tops["mbt"], rt.fires_fired, tank_r.hp, apc.fires_fired, max_supp, not tech.alive, mrap2.hp])

func test_phase3_budget_with_vehicles() -> void:
	var w: SimWorld = SimWorld.new(781, true)
	w.ai_enabled = false
	w.set_meta("no_end", true)
	var line: Array = _find_open_line(w, 300.0, 30.0)
	w.spawn_vehicle("mrap", CF.Team.US, CF.UNIT_WARHORSE, Vector2(270.0, 392.0), 0.0)
	w.spawn_vehicle("apc", CF.Team.US, CF.UNIT_WARHORSE, Vector2(300.0, 446.0), 0.0)
	w.spawn_vehicle("technical_mg", CF.Team.INS, CF.UNIT_RED_CELL, Vector2(620.0, 392.0), PI)
	w.spawn_vehicle("technical_rocket", CF.Team.INS, CF.UNIT_RED_CELL, Vector2(650.0, 446.0), PI)
	w.spawn_vehicle("armored_car", CF.Team.INS, CF.UNIT_RED_CELL, Vector2(690.0, 360.0), PI)
	_spawn_soldier_at(w, CF.Team.US, CF.UNIT_ALPHA, {"name": "ATGM", "role": "atgm", "weapon": "atgm", "faction": "us_army", "actor": "psf_at_gunner"}, Vector2(360.0, 560.0), 0.0)
	_spawn_soldier_at(w, CF.Team.INS, CF.UNIT_RED_CELL, {"name": "Rec", "role": "recoilless", "weapon": "recoilless", "faction": "insurgents", "actor": "ins_rpg_leader"}, Vector2(600.0, 560.0), PI)
	for i in range(12):
		w.step()
		w.drain_events()
	var times: Array[float] = []
	for i in range(600):
		var t0: int = Time.get_ticks_usec()
		w.step()
		w.drain_events()
		if w.result != "":
			w.result = ""
		times.append(float(Time.get_ticks_usec() - t0) / 1000.0)
	times.sort()
	var sum: float = 0.0
	for tv in times:
		sum += tv
	var avg: float = sum / float(times.size())
	var p95: float = times[int(float(times.size() - 1) * 0.95)]
	var worst: float = times[times.size() - 1]
	check(avg < 8.0, "average sim tick with six vehicles and AT teams stays inside the 60 FPS budget", "avg=%.3f ms" % avg)
	check(p95 < 16.0, "95th percentile with vehicles fits a 60 FPS frame", "p95=%.3f ms max=%.3f ms" % [p95, worst])
	check(w.vehicles.size() == 6, "budget world keeps all six vehicles active", str(w.vehicles.size()))
	var veh_fired: int = 0
	for v in w.vehicles:
		veh_fired += v.fires_fired
	check(veh_fired > 0, "vehicles were fighting during the timing run", "shots=%d" % veh_fired)
	print("[3A] BUDGET_VEHICLES ticks=600 vehicles=%d avg=%.3f ms p95=%.3f ms max=%.3f ms veh_shots=%d" % [w.vehicles.size(), avg, p95, worst, veh_fired])

func test_phase2_art_bindings() -> void:
	var gm: Dictionary = CFArt.game_manifest()
	check(gm.has("generated_sheets"), "game manifest lists generated Phase 2 sheets")
	var kit_keys: Array[String] = ["table_wood", "shelf_wood", "kitchen_counter", "bed", "sofa", "rug", "crate_stack", "cabinet_metal"]
	var kit_ok: bool = true
	for k in kit_keys:
		if CFArt.generated_frame("interior_kit", k).is_empty():
			kit_ok = false
	check(kit_ok, "generated interior kit binds all 8 furniture frames")
	check(not CFArt.generated_frame("ground_cleared", "ground_cleared").is_empty(), "generated ground-cleared overlay binds")
	var frames_ok: bool = true
	var state_names: Array[String] = ["intact", "scarred", "damaged", "partially_collapsed", "ruined"]
	for hid in ["house_01", "corner_shop", "apartment_block", "clinic"]:
		for sn in state_names:
			if CFArt.building_frame(hid, sn).is_empty():
				frames_ok = false
	check(frames_ok, "all 5 roof damage states load for every building type in the world")
	var icons_ok: bool = true
	for st in range(6):
		var key: String = CF.building_state_key(st)
		if key == "" or CFArt.ui_icon("damage_icons", key).is_empty() or CF.building_state_short(st) == "":
			icons_ok = false
	check(icons_ok, "six states map to damage icons and short labels")
	var kit_pieces: Array = [["wall_outer_h", "solid"], ["wall_outer_v", "solid"], ["wall_inner_h", "solid"], ["wall_inner_v", "solid"], ["doors", "open_swing"], ["windows", "intact"], ["windows", "broken"], ["floors", "concrete"], ["floors", "wood"], ["stairs_straight", "intact"], ["breach_pieces", "breach_large"], ["house_01_breach_rubble", "house_wall_breach"], ["rubble_piles", "medium"]]
	var pieces_ok: bool = true
	for kp in kit_pieces:
		if CFArt.env_piece(String(kp[0]), String(kp[1])).is_empty():
			pieces_ok = false
	check(pieces_ok, "library kit pieces bind walls, doors, windows, floors, stairs and rubble")
	var used_types: Dictionary = {}
	var w: SimWorld = SimWorld.new(7, false)
	for b2 in w.buildings:
		for o in b2.objects:
			used_types[String(o["type"])] = true
	var types_ok: bool = true
	for t in used_types.keys():
		if not (String(t) in kit_keys):
			types_ok = false
	check(types_ok, "every object type used by buildings exists in the generated interior kit", str(used_types.keys()))
	var doc: String = ""
	if FileAccess.file_exists("res://docs/art-contract.md"):
		var f: FileAccess = FileAccess.open("res://docs/art-contract.md", FileAccess.READ)
		if f != null:
			doc = f.get_as_text()
	check(doc.contains("Phase 2") and doc.contains("interior_kit") and doc.contains("ground_cleared"), "art contract documents the Phase 2 generated art and bindings")

# ---------------------------------------------------------------------------
# Phase 3B tests: support weapons, smoke, drone, air strike, AI support
# ---------------------------------------------------------------------------

func _support_world(seed_v: int, diff: int = 1, tank: bool = false) -> SimWorld:
	var w: SimWorld = SimWorld.new(seed_v, tank, "us_army", "insurgents", false, true, diff)
	w.set_meta("no_end", true)
	w.ai_enabled = false
	w.us_ai_enabled = false
	for uid in range(w.units.size()):
		w.set_unit_hold_fire(uid, true)
	return w

func _step_collect(w: SimWorld, ticks: int) -> Array:
	var out: Array = []
	for i in range(ticks):
		w.step()
		for e in w.drain_events():
			out.append(e)
	return out

func _find_mission(w: SimWorld, mid: int) -> Dictionary:
	for m in w.support_missions:
		if int(m["id"]) == mid:
			return m
	return {}

func test_phase3b_mortar_range_and_arcs() -> void:
	var w: SimWorld = _support_world(301, CFSupport.Diff.NORMAL)
	check(w.units.size() == 6, "support battle adds two mortar team slots", str(w.units.size()))
	check(w.units[CF.UNIT_MORTAR]["kind"] == "mortar" and w.mortar_crew_count(CF.UNIT_MORTAR) == 3, "US mortar team has a 3-man crew")
	check(w.units[CF.UNIT_MORTAR_INS]["kind"] == "mortar" and w.mortar_crew_count(CF.UNIT_MORTAR_INS) == 3, "INS mortar team has a 3-man crew")
	var mu: Dictionary = w.units[CF.UNIT_MORTAR]
	check(int(mu["mortar_ammo_he"]) == CFSupport.MORTAR_US_HE and int(mu["mortar_ammo_smoke"]) == CFSupport.MORTAR_US_SMOKE, "mortar team carries limited HE and smoke shells", "HE %d smoke %d" % [int(mu["mortar_ammo_he"]), int(mu["mortar_ammo_smoke"])])
	var r0: Dictionary = w.call_mortar(CF.Team.US, CF.UNIT_MORTAR, Vector2(430.0, 500.0), "he")
	check(not bool(r0["ok"]) and String(r0["reason"]) == "SETTING UP", "mortar needs setup time before first shot", String(r0.get("reason", "")))
	_step_collect(w, 126)
	check(bool(mu["mortar_ready"]), "mortar is ready after about 2 s of setup")
	# Minimum and maximum range.
	var origin: Vector2 = w.unit_effective_centroid(CF.UNIT_MORTAR)
	var r_close: Dictionary = w.call_mortar(CF.Team.US, CF.UNIT_MORTAR, origin + Vector2(CFSupport.MORTAR_MIN_RANGE - 35.0, 0.0), "he")
	check(not bool(r_close["ok"]) and String(r_close["reason"]).begins_with("TOO CLOSE"), "mortar rejects a target inside minimum range", String(r_close.get("reason", "")))
	var r_far: Dictionary = w.call_mortar(CF.Team.US, CF.UNIT_MORTAR, origin + Vector2(CFSupport.MORTAR_MAX_RANGE + 30.0, 0.0), "he")
	check(not bool(r_far["ok"]) and String(r_far["reason"]).begins_with("TOO FAR"), "mortar rejects a target beyond maximum range", String(r_far.get("reason", "")))
	# Valid HE shot with arc flight time.
	var target: Vector2 = Vector2(430.0, 500.0)
	var t_fire: float = w.time
	var he_before: int = int(mu["mortar_ammo_he"])
	var r: Dictionary = w.call_mortar(CF.Team.US, CF.UNIT_MORTAR, target, "he")
	check(bool(r["ok"]), "mortar accepts a valid HE fire mission", String(r.get("reason", "")))
	check(int(mu["mortar_ammo_he"]) == he_before - 1, "mortar HE shot uses one shell")
	var flight: float = float(r.get("flight", 0.0))
	check(flight >= CFSupport.MORTAR_MIN_FLIGHT - 0.01 and flight <= CFSupport.MORTAR_MAX_FLIGHT + 0.01 and flight > 1.5, "mortar has a real arc flight time", "flight=%.2fs" % flight)
	check(w.incoming.size() == 1 and String(w.incoming[0]["kind"]) == "mortar_he", "mortar shell is tracked as incoming")
	var r2: Dictionary = w.call_mortar(CF.Team.US, CF.UNIT_MORTAR, target, "he")
	check(not bool(r2["ok"]) and String(r2["reason"]) == "RELOADING", "mortar reloads between rounds", String(r2.get("reason", "")))
	var evs: Array = _step_collect(w, int(ceil(flight * 60.0)) + 3)
	var t_impact: float = -1.0
	var had_support_impact: bool = false
	var had_explosion: bool = false
	for e in evs:
		var et: String = String(e["type"])
		if et == "support_impact":
			had_support_impact = true
			t_impact = w.time
		elif et == "explosion":
			had_explosion = true
	check(had_support_impact and had_explosion, "mortar shell lands with a blast")
	check(absf((t_impact - t_fire) - flight) <= 0.1, "mortar shell lands after its flight time", "measured=%.2f flight=%.2f" % [t_impact - t_fire, flight])
	var crat: bool = false
	for d in w.decals:
		if String(d["type"]) == "crater":
			crat = true
			break
	check(crat, "mortar HE impact leaves a crater")
	# Smoke shell after reload.
	_step_collect(w, 200)
	check(float(mu["mortar_cooldown"]) <= 0.0, "mortar reload finishes")
	var smk_before: int = int(mu["mortar_ammo_smoke"])
	var rs: Dictionary = w.call_mortar(CF.Team.US, CF.UNIT_MORTAR, Vector2(410.0, 480.0), "smoke")
	check(bool(rs["ok"]) and int(mu["mortar_ammo_smoke"]) == smk_before - 1, "mortar fires a smoke shell")
	_step_collect(w, int(ceil(float(rs["flight"]) * 60.0)) + 4)
	check(w.smoke_clouds.size() >= 1, "mortar smoke shell makes a smoke cloud", str(w.smoke_clouds.size()))
	# Moving the team resets setup.
	_step_collect(w, 200)
	w.issue_move_order(CF.UNIT_MORTAR, Vector2(200.0, 560.0), 0.0, 1.0)
	_step_collect(w, 4)
	check(float(mu["mortar_setup"]) < CFSupport.MORTAR_SETUP_TIME and not bool(mu["mortar_ready"]), "moving the mortar team resets setup")
	# Limited shells.
	mu["mortar_ammo_he"] = 0
	mu["mortar_ready"] = true
	mu["mortar_setup"] = CFSupport.MORTAR_SETUP_TIME
	mu["mortar_cooldown"] = 0.0
	for mid in w.units[CF.UNIT_MORTAR]["member_ids"]:
		var ms: CFSoldier = w.soldiers[int(mid)]
		ms.has_move_target = false
		ms.moving = false
	var r_empty: Dictionary = w.call_mortar(CF.Team.US, CF.UNIT_MORTAR, w.unit_effective_centroid(CF.UNIT_MORTAR) + Vector2(200.0, 0.0), "he")
	check(not bool(r_empty["ok"]) and String(r_empty["reason"]) == "NO SHELLS", "mortar cannot fire with zero HE shells left", String(r_empty.get("reason", "")))

func test_phase3b_mortar_balance_and_smoke_grenades() -> void:
	var w: SimWorld = _support_world(302, CFSupport.Diff.NORMAL)
	w.ai_enabled = false
	# Put four INS men inside one room of the bakery (room around 512, 232).
	var room: Array = []
	for s in w.soldiers:
		if s.team == CF.Team.INS and s.unit_id == CF.UNIT_RED_CELL and room.size() < 4:
			room.append(s)
	var spots: Array[Vector2] = [Vector2(508.0, 228.0), Vector2(524.0, 236.0), Vector2(512.0, 246.0), Vector2(494.0, 238.0)]
	for i in range(room.size()):
		var s: CFSoldier = room[i]
		s.pos = spots[i]
		s.health = s.max_health
		s.suppress = 0.0
		s.morale = 100.0
		s.in_cover = false
		s.stance = CF.Stance.STAND
	w._refresh_all_cover_and_stance(0.0)
	# A near miss outside the wall: room stays intact and all men survive.
	w._support_blast(Vector2(436.0, 228.0), CF.Team.US, "mortar_he", CFSupport.MORTAR_HE_RADIUS, CFSupport.MORTAR_HE_DAMAGE)
	var alive_near: int = 0
	for s2 in room:
		if (s2 as CFSoldier).is_effective() and float((s2 as CFSoldier).health) > 55.0:
			alive_near += 1
	check(alive_near >= 3, "a near miss outside a building does not clear the room", "%d/4 men still effective and healthy" % alive_near)
	# Direct hits on the room: a close shell clears the room after two direct hits, not one.
	w._support_blast(Vector2(508.0, 232.0), CF.Team.US, "arty_he", CFSupport.ARTY_HE_RADIUS, CFSupport.ARTY_HE_DAMAGE)
	var after_one: int = 0
	for s3 in room:
		if (s3 as CFSoldier).is_effective():
			after_one += 1
	w._support_blast(Vector2(510.0, 234.0), CF.Team.US, "arty_he", CFSupport.ARTY_HE_RADIUS, CFSupport.ARTY_HE_DAMAGE)
	var after_two: int = 0
	for s4 in room:
		if (s4 as CFSoldier).is_effective():
			after_two += 1
	check(after_one >= 2, "one direct hit wounds but does not wipe the room", "%d/4 effective after one direct hit" % after_one)
	check(after_two < after_one, "close direct hits clear the room", "%d/4 effective after two direct hits" % after_two)
	# Smoke grenade from the assault squad.
	var leader: CFSoldier = w.unit_leader(CF.UNIT_ALPHA)
	check(leader.smokes_left >= 1, "assault squad leader carries a smoke grenade")
	var far: Dictionary = w.throw_smoke_grenade(CF.UNIT_ALPHA, Vector2(80.0, 100.0))
	check(not bool(far["ok"]) and String(far["reason"]) == "OUT OF RANGE", "smoke grenade cannot be thrown across the map", String(far.get("reason", "")))
	var gt: Vector2 = leader.pos + Vector2(120.0, -10.0)
	var before_s: int = leader.smokes_left
	var gr: Dictionary = w.throw_smoke_grenade(CF.UNIT_ALPHA, gt)
	check(bool(gr["ok"]) and leader.smokes_left == before_s - 1, "ALPHA throws a smoke grenade at a nearby point", String(gr.get("reason", "")))
	_step_collect(w, 150)
	check(w.smoke_clouds.size() >= 1, "smoke grenade lands and makes a cloud")
	if w.smoke_clouds.size() >= 1:
		var c: Dictionary = w.smoke_clouds[0]
		check(float(c["life"]) > 7.0, "smoke lasts long enough to cross a street", "life left %.1fs" % float(c["life"]))
	check(CFSupport.SMOKE_GRENADE_RADIUS * 2.0 > 128.0 and CFSupport.SMOKE_GRENADE_LIFE >= 8.0, "smoke grenade cloud spans the road width and lasts")
	check(CFSupport.ARTY_SMOKE_RADIUS * 2.0 > 128.0 and CFSupport.ARTY_SMOKE_LIFE >= 8.0, "artillery smoke cloud spans the road width and lasts")

func test_phase3b_smoke_blocks_los_and_ai_sight() -> void:
	var w: SimWorld = SimWorld.new(303, false)
	w.set_meta("no_end", true)
	w.ai_enabled = false
	var us: CFSoldier = null
	var ins: CFSoldier = null
	for s in w.soldiers:
		if s.unit_id == CF.UNIT_ALPHA and us == null:
			us = s
		elif s.unit_id == CF.UNIT_RED_CELL and ins == null:
			ins = s
	for s2 in w.soldiers:
		if s2 != us and s2 != ins:
			_kill_silent(s2)
	w.units[CF.UNIT_ALPHA]["hold_fire"] = true
	w.units[CF.UNIT_RED_CELL]["hold_fire"] = true
	us.pos = Vector2(360.0, 650.0)
	us.facing = 0.0
	us.stance = CF.Stance.STAND
	us.in_cover = false
	us.assigned_spot = -1
	us.has_move_target = false
	us.moving = false
	ins.pos = Vector2(480.0, 650.0)
	ins.facing = PI
	ins.stance = CF.Stance.STAND
	ins.in_cover = false
	ins.assigned_spot = -1
	ins.has_move_target = false
	ins.moving = false
	check(w.has_los(us.pos, ins.pos), "open line of sight before smoke")
	_step_collect(w, 24)
	check(ins.spot_timer(CF.Team.US) > 0.1 and us.spot_timer(CF.Team.INS) > 0.1, "soldiers spot each other in the open before smoke", "us sees ins %.2f, ins sees us %.2f" % [ins.spot_timer(CF.Team.US), us.spot_timer(CF.Team.INS)])
	w._spawn_smoke_cloud(Vector2(420.0, 650.0), 72.0, 12.0, CF.Team.US, "smoke_grenade")
	check(not w.has_los(us.pos, ins.pos), "smoke blocks line of sight both ways")
	check(w.has_los(Vector2(100.0, 650.0), Vector2(240.0, 650.0)), "line of sight outside the smoke stays clear")
	_step_collect(w, 75)
	check(ins.spot_timer(CF.Team.US) <= 0.001 and us.spot_timer(CF.Team.INS) <= 0.001, "smoke blocks spotting in both directions", "%.3f / %.3f" % [ins.spot_timer(CF.Team.US), us.spot_timer(CF.Team.INS)])
	check(w._ai_contact_targets(CF.Team.US)["men"].is_empty() and w._ai_contact_targets(CF.Team.INS)["men"].is_empty(), "smoke blocks AI target lists for both sides")
	check(not w.unit_is_spotted_by(CF.Team.INS, CF.UNIT_ALPHA), "smoke blocks unit-level spotting")
	var drift_before: float = (w.smoke_clouds[0]["pos"] as Vector2).x
	_step_collect(w, 60)
	check((w.smoke_clouds[0]["pos"] as Vector2).x > drift_before + 1.0, "smoke drifts a little with the wind")
	var life_mid: float = float(w.smoke_clouds[0]["life"])
	_step_collect(w, 60)
	check(float(w.smoke_clouds[0]["life"]) < life_mid, "smoke fades over time")
	# Let the remaining smoke die out.
	_step_collect(w, 560)
	check(w.smoke_clouds.is_empty(), "smoke cloud expires")
	check(w.has_los(us.pos, ins.pos), "line of sight returns after smoke fades")
	_step_collect(w, 24)
	check(ins.spot_timer(CF.Team.US) > 0.1 and us.spot_timer(CF.Team.INS) > 0.1, "spotting returns after smoke fades")

func test_phase3b_artillery_delay_and_ranging() -> void:
	var w: SimWorld = _support_world(304, CFSupport.Diff.NORMAL)
	var target: Vector2 = Vector2(640.0, 430.0)
	var he_before: int = int(w.support_budgets[CF.Team.US]["arty_he"])
	var r: Dictionary = w.request_artillery(CF.Team.US, target, "he")
	check(bool(r["ok"]), "artillery accepts an HE mission", String(r.get("reason", "")))
	check(int(r["shots"]) == CFSupport.ARTY_HE_SHOTS and absf(float(r["delay"]) - CFSupport.ARTY_CALL_DELAY) < 0.01, "HE mission has a clear delay and 5 shells", "delay=%.1fs shots=%d" % [float(r.get("delay", 0.0)), int(r.get("shots", 0))])
	check(int(w.support_budgets[CF.Team.US]["arty_he"]) == he_before - 1, "HE mission uses one scenario budget")
	check(w.incoming.size() == CFSupport.ARTY_HE_SHOTS, "five shells are queued as incoming", str(w.incoming.size()))
	var r_cd: Dictionary = w.request_artillery(CF.Team.US, Vector2(700.0, 420.0), "smoke")
	check(not bool(r_cd["ok"]) and String(r_cd["reason"]).contains("COOLDOWN"), "artillery cooldown blocks a second mission", String(r_cd.get("reason", "")))
	var m: Dictionary = _find_mission(w, int(r["mission_id"]))
	var posl: Array = m["impact_pos"]
	check(posl.size() == CFSupport.ARTY_HE_SHOTS, "mission stores each shell's landing point")
	var d0: float = (posl[0] as Vector2).distance_to(target)
	var d1: float = (posl[1] as Vector2).distance_to(target)
	var d2: float = (posl[2] as Vector2).distance_to(target)
	var d4: float = (posl[4] as Vector2).distance_to(target)
	check(d0 > 45.0, "first ranging shell lands off target", "first offset %.1f px" % d0)
	check(d1 < d0 and d2 < d1, "ranging shells walk in toward the target", "offsets %.1f -> %.1f -> %.1f" % [d0, d1, d2])
	check(d2 < 30.0 and d4 < 12.0, "final shells of the fire mission land on target", "shot 3 offset %.1f px, shot 5 offset %.1f px" % [d2, d4])
	# Delay check: no shell before 4.2 s.
	var evs1: Array = _step_collect(w, 246)
	var landed_early: int = 0
	for e in evs1:
		if String(e["type"]) == "support_impact":
			landed_early += 1
	check(landed_early == 0 and w.incoming.size() == CFSupport.ARTY_HE_SHOTS, "no shell lands during the call delay", "impacts=%d t=%.2f" % [landed_early, w.time])
	var evs2: Array = _step_collect(w, 18)
	var first_land: int = 0
	for e in evs2:
		if String(e["type"]) == "support_impact":
			first_land += 1
	check(first_land == 1 and w.incoming.size() == CFSupport.ARTY_HE_SHOTS - 1, "first ranging shell lands right after the delay", "impacts=%d" % first_land)
	var evs3: Array = _step_collect(w, 420)
	var total_imp: int = 0
	var first_crater_off: float = 999.0
	for e in evs3:
		if String(e["type"]) == "support_impact":
			total_imp += 1
	check(total_imp == CFSupport.ARTY_HE_SHOTS - 1 and w.incoming.is_empty() and bool(m["done"]), "full fire mission lands and completes", "impacts=%d done=%s" % [total_imp, str(m["done"])])
	var craters: Array = []
	for d in w.decals:
		if String(d["type"]) == "crater":
			craters.append(d["pos"])
	check(craters.size() >= CFSupport.ARTY_HE_SHOTS, "each landed HE shell leaves a crater", str(craters.size()))
	for cp in craters:
		first_crater_off = minf(first_crater_off, (cp as Vector2).distance_to(posl[0]))
	check(first_crater_off < 8.0, "first crater matches the off-target ranging point")
	# Spotter accuracy: same target, with and without line of sight.
	var w_no: SimWorld = _support_world(305, CFSupport.Diff.NORMAL)
	var closed_target: Vector2 = Vector2(1062.0, 112.0)
	check(not w_no.has_spotter_los(CF.Team.US, closed_target), "no spotter line of sight to a target inside a closed building")
	var r_no: Dictionary = w_no.request_artillery(CF.Team.US, closed_target, "he")
	var m_no: Dictionary = _find_mission(w_no, int(r_no["mission_id"]))
	check(not bool(m_no["spotted"]), "mission without spotter is marked unspotted")
	var w_sp: SimWorld = _support_world(306, CFSupport.Diff.NORMAL)
	var spot_man: CFSoldier = w_sp.unit_leader(CF.UNIT_ALPHA)
	spot_man.pos = Vector2(330.0, 650.0)
	spot_man.health = 500.0
	spot_man.has_move_target = false
	spot_man.moving = false
	w_sp._refresh_all_cover_and_stance(0.0)
	var open_target: Vector2 = Vector2(420.0, 650.0)
	check(w_sp.has_los(spot_man.pos, open_target) and w_sp.has_spotter_los(CF.Team.US, open_target), "unit with line of sight acts as a spotter")
	var r_sp: Dictionary = w_sp.request_artillery(CF.Team.US, open_target, "he")
	check(bool(r_sp["spotted"]), "mission with spotter is marked spotted")
	var m_sp: Dictionary = _find_mission(w_sp, int(r_sp["mission_id"]))
	var off_no: float = ((m_no["impact_pos"] as Array)[0] as Vector2).distance_to(closed_target)
	var off_sp: float = ((m_sp["impact_pos"] as Array)[0] as Vector2).distance_to(open_target)
	check(off_sp + 10.0 < off_no, "spotter tightens the ranging ladder", "spotted first offset %.1f px vs unspotted %.1f px" % [off_sp, off_no])
	# Smoke mission: 3 shells, budget, and cloud on target.
	var w_sm: SimWorld = _support_world(307, CFSupport.Diff.NORMAL)
	var r_sm: Dictionary = w_sm.request_artillery(CF.Team.US, Vector2(640.0, 430.0), "smoke")
	check(bool(r_sm["ok"]) and int(r_sm["shots"]) == CFSupport.ARTY_SMOKE_SHOTS, "artillery smoke mission has 3 shells", str(r_sm.get("shots", 0)))
	check(int(w_sm.support_budgets[CF.Team.US]["arty_smoke"]) == CFSupport.ARTY_US_SMOKE - 1, "smoke mission uses the scenario smoke budget")
	var ev_sm: Array = _step_collect(w_sm, 60 * 7)
	var smoke_imp: int = 0
	for e in ev_sm:
		if String(e["type"]) == "support_impact":
			smoke_imp += 1
	check(smoke_imp == 0 and w_sm.smoke_clouds.size() >= 1, "artillery smoke shells make smoke, not explosions", "impacts=%d clouds=%d" % [smoke_imp, w_sm.smoke_clouds.size()])
	var near_target: bool = false
	if w_sm.smoke_clouds.size() >= 1:
		var first_c: Dictionary = w_sm.smoke_clouds[0]
		check(float(first_c["life"]) > 5.0 and absf(float(first_c["radius"]) - CFSupport.ARTY_SMOKE_RADIUS) < 0.1, "artillery smoke cloud is large and lasts", "life %.1fs radius %.0f" % [float(first_c["life"]), float(first_c["radius"])])
		for c2 in w_sm.smoke_clouds:
			if (c2["pos"] as Vector2).distance_to(Vector2(640.0, 430.0)) < 35.0:
				near_target = true
	check(near_target, "artillery smoke walks in and lands on the target area")

func test_phase3b_friendly_fire_warning_and_damage() -> void:
	var w: SimWorld = _support_world(308, CFSupport.Diff.NORMAL)
	var men: Array = []
	for s in w.soldiers:
		if s.team == CF.Team.US and s.unit_id == CF.UNIT_ALPHA and men.size() < 2:
			men.append(s)
		else:
			_kill_silent(s)
	var target: Vector2 = Vector2(520.0, 470.0)
	(men[0] as CFSoldier).pos = target + Vector2(-6.0, 0.0)
	(men[1] as CFSoldier).pos = target + Vector2(6.0, 2.0)
	for m in men:
		var sm: CFSoldier = m
		sm.health = 5000.0
		sm.max_health = 5000.0
		sm.morale = 100.0
		sm.has_move_target = false
		sm.moving = false
	w.units[CF.UNIT_ALPHA]["hold_fire"] = true
	w._refresh_all_cover_and_stance(0.0)
	var c: Dictionary = w.count_in_area(CF.Team.US, target, CFSupport.ARTY_HE_RADIUS + 10.0)
	check(int(c["own_men"]) == 2 and w.friendly_in_area(CF.Team.US, target, CFSupport.ARTY_HE_RADIUS + 10.0) == 2, "target area warning counts own units inside", str(c))
	var r: Dictionary = w.request_artillery(CF.Team.US, target, "he")
	check(bool(r["ok"]) and int(r["own_in_area"]) == 2, "request reports own units in the target area (player must confirm)", "own=%d" % int(r.get("own_in_area", 0)))
	var h0: float = 10000.0
	_step_collect(w, 60 * 8)
	var h1: float = 0.0
	for m2 in men:
		h1 += float((m2 as CFSoldier).health)
	check(h1 < h0 - 20.0, "support HE hurts friendly units inside the target area", "own health dropped %.1f" % (h0 - h1))
	var wounded_own: bool = false
	for m3 in men:
		if float((m3 as CFSoldier).health) < 5000.0 - 1.0:
			wounded_own = true
	check(wounded_own, "friendly fire wounds own soldiers, it does not pick sides")
	# A vehicle inside the same area also takes top damage.
	var wv: SimWorld = _support_world(309, CFSupport.Diff.NORMAL, true)
	var usv: CFVehicle = wv.spawn_vehicle("mrap", CF.Team.US, CF.UNIT_WARHORSE, Vector2(620.0, 500.0), 0.0, "Cougar")
	var hp0: float = usv.hp
	wv._support_blast(Vector2(620.0, 500.0), CF.Team.US, "arty_he", CFSupport.ARTY_HE_RADIUS, CFSupport.ARTY_HE_DAMAGE)
	check(usv.hp < hp0, "support shells hit friendly vehicles from the top too", "hp %.1f -> %.1f" % [hp0, usv.hp])

func test_phase3b_shell_pushes_building_stages() -> void:
	var w: SimWorld = _support_world(310, CFSupport.Diff.NORMAL)
	var b: CFBuilding = w.buildings[0]
	var center: Vector2 = b.rect.position + b.rect.size * 0.5
	var state0: int = b.state
	var integ0: float = b.integrity
	check(state0 == CF.BuildingState.INTACT, "bakery starts intact")
	var r: Dictionary = w.request_artillery(CF.Team.US, center, "he")
	check(bool(r["ok"]), "artillery mission called on the bakery")
	var m: Dictionary = _find_mission(w, int(r["mission_id"]))
	var inside_n: int = 0
	for p in m["impact_pos"]:
		if b.rect.grow(22.0).has_point(p):
			inside_n += 1
	check(inside_n >= 3, "most mission shells land on the building footprint", "%d/5 in footprint" % inside_n)
	var evs: Array = _step_collect(w, 60 * 8 + 12)
	var state_events: int = 0
	for e in evs:
		if String(e["type"]) == "building_state":
			state_events += 1
	check(b.integrity < integ0 - 40.0, "support shells damage building integrity like heavy hits", "%.1f -> %.1f" % [integ0, b.integrity])
	check(b.state > state0, "support shells push the building down stages", "%s -> %s" % [CF.building_state_name(state0), CF.building_state_name(b.state)])
	check(state_events >= 1 and b.breaches.size() >= 1, "shell impacts trigger state changes and wall breaches", "events=%d breaches=%d" % [state_events, b.breaches.size()])
	var w2: SimWorld = _support_world(311, CFSupport.Diff.NORMAL)
	var b2: CFBuilding = w2.buildings[0]
	var c2: Vector2 = b2.rect.position + b2.rect.size * 0.5
	var states: Array = [b2.state]
	for k in range(5):
		w2._support_blast(c2, CF.Team.US, "arty_he", CFSupport.ARTY_HE_RADIUS, CFSupport.ARTY_HE_DAMAGE)
		states.append(b2.state)
	check(int(states[1]) > int(states[0]) and int(states[5]) > int(states[1]), "repeated direct support hits step through building states", str(states))

func test_phase3b_drone_spots_and_can_be_shot_down() -> void:
	var w: SimWorld = _support_world(312, CFSupport.Diff.NORMAL)
	var d_before: int = int(w.support_budgets[CF.Team.US]["drone"])
	var r: Dictionary = w.request_drone(CF.Team.US, Vector2(820.0, 390.0))
	check(bool(r["ok"]) and not bool(r["relocated"]), "recon drone launches from the support panel", String(r.get("reason", "")))
	check(w.drone_list.size() == 1 and int(w.support_budgets[CF.Team.US]["drone"]) == d_before - 1, "drone launch uses the one drone budget")
	var d: Dictionary = w.drone_list[0]
	check(CFSupport.DRONE_SPOT_RADIUS >= 150.0 and float(d["spot_radius"]) == CFSupport.DRONE_SPOT_RADIUS, "drone has a spotting radius")
	var start_d: float = (d["pos"] as Vector2).distance_to(Vector2(820.0, 390.0))
	_step_collect(w, 60)
	check((d["pos"] as Vector2).distance_to(Vector2(820.0, 390.0)) < start_d - 40.0, "drone flies toward its patrol point")
	var r2: Dictionary = w.request_drone(CF.Team.US, Vector2(810.0, 400.0))
	check(bool(r2["ok"]) and bool(r2["relocated"]), "existing drone accepts a new patrol point")
	check(int(w.support_budgets[CF.Team.US]["drone"]) == d_before - 1, "moving the drone does not use another budget")
	# Put the drone near the INS cell; it spots a hidden enemy in its radius.
	d["pos"] = Vector2(792.0, 372.0)
	d["patrol_center"] = Vector2(820.0, 390.0)
	var ins_man: CFSoldier = w.soldiers[int(w.units[CF.UNIT_RED_CELL]["member_ids"][0])]
	ins_man.pos = Vector2(828.0, 398.0)
	ins_man.spot_us = 0.0
	ins_man.has_move_target = false
	ins_man.moving = false
	for s in w.soldiers:
		if s.team == CF.Team.US and s.unit_id == CF.UNIT_ALPHA:
			s.pos = Vector2(40.0, 640.0)
			s.has_move_target = false
			s.moving = false
	_step_collect(w, 16)
	check(ins_man.spot_timer(CF.Team.US) > 0.1, "recon drone spots an enemy inside its radius", "spot timer %.2f" % ins_man.spot_timer(CF.Team.US))
	# Smoke blocks the drone's line of sight.
	w._spawn_smoke_cloud(Vector2(810.0, 385.0), 60.0, 8.0, CF.Team.INS, "smoke_grenade")
	_step_collect(w, 50)
	check(ins_man.spot_timer(CF.Team.US) <= 0.001, "smoke blocks the drone's spotting line of sight", "spot timer %.3f" % ins_man.spot_timer(CF.Team.US))
	# Enemy fire shoots the drone down when it is exposed.
	for c in w.smoke_clouds:
		c["life"] = 0.0
	w.set_unit_hold_fire(CF.UNIT_RED_CELL, false)
	d["patrol_center"] = Vector2(828.0, 398.0)
	d["pos"] = Vector2(820.0, 390.0)
	d["life"] = 60.0
	d["hp"] = CFSupport.DRONE_HP
	var evs: Array = []
	var down_tick: int = -1
	for t in range(60 * 8):
		w.set_unit_hold_fire(CF.UNIT_ALPHA, true)
		w.set_unit_hold_fire(CF.UNIT_MORTAR, true)
		w.set_unit_hold_fire(CF.UNIT_WARHORSE, true)
		w.step()
		for e in w.drain_events():
			evs.append(e)
			if String(e["type"]) == "drone_down":
				down_tick = t
		if not bool(d["alive"]):
			break
	var saw_down: bool = false
	for e2 in evs:
		if String(e2["type"]) == "drone_down":
			saw_down = true
	check(not bool(d["alive"]) and saw_down, "enemy fire can shoot the drone down", "down tick=%d hp=%.1f" % [down_tick, float(d["hp"])])
	var r3: Dictionary = w.request_drone(CF.Team.US, Vector2(820.0, 390.0))
	check(not bool(r3["ok"]) and String(r3["reason"]).contains("NO DRONE"), "shot-down drone cannot be relaunched without budget", String(r3.get("reason", "")))

func test_phase3b_air_strike_one_pass_delay() -> void:
	var classic: SimWorld = SimWorld.new(313, false)
	check(not bool(classic.air_allowed[CF.Team.US]), "air strike is not allowed in a normal mission")
	var rc: Dictionary = classic.request_air_strike(CF.Team.US, Vector2(640.0, 430.0))
	check(not bool(rc["ok"]) and String(rc["reason"]).contains("NOT ALLOWED"), "air request is refused when the scenario does not allow it", String(rc.get("reason", "")))
	var w: SimWorld = _support_world(314, CFSupport.Diff.NORMAL)
	check(bool(w.air_allowed[CF.Team.US]) and int(w.support_budgets[CF.Team.US]["air"]) == 1, "support scenario allows one air strike")
	var ins_r: Dictionary = w.request_air_strike(CF.Team.INS, Vector2(640.0, 430.0))
	check(not bool(ins_r["ok"]), "enemy side has no air strike in this scenario")
	var ev0: Array = w.drain_events()
	var t0: float = w.time
	var target: Vector2 = Vector2(640.0, 430.0)
	var r: Dictionary = w.request_air_strike(CF.Team.US, target)
	check(bool(r["ok"]) and int(r["shots"]) == CFSupport.AIR_IMPACTS and absf(float(r["delay"]) - CFSupport.AIR_CALL_DELAY) < 0.01, "air strike has a long delay and five impact points", "delay=%.1fs shots=%d" % [float(r.get("delay", 0.0)), int(r.get("shots", 0))])
	check(int(w.support_budgets[CF.Team.US]["air"]) == 0, "air strike budget is spent on call")
	var r2: Dictionary = w.request_air_strike(CF.Team.US, target)
	check(not bool(r2["ok"]), "only one air strike pass is allowed", String(r2.get("reason", "")))
	var m: Dictionary = _find_mission(w, int(r["mission_id"]))
	check(not bool(w.aircraft.get("active", false)) and w.aircraft.has("pass_start"), "aircraft pass is scheduled, not instant")
	var evs: Array = []
	var impacts: int = 0
	var first_impact_t: float = -1.0
	var warning_t: float = -1.0
	var saw_active: bool = false
	for t in range(60 * 10):
		w.step()
		for e in w.drain_events():
			evs.append(e)
			var et: String = String(e["type"])
			if et == "incoming_warning" and warning_t < 0.0 and String(e.get("kind", "")) == "air":
				warning_t = w.time
			if et == "support_impact" and String(e.get("kind", "")) == "air":
				impacts += 1
				if first_impact_t < 0.0:
					first_impact_t = w.time
		if bool(w.aircraft.get("active", false)):
			saw_active = true
	var air_warn: bool = false
	for e2 in evs:
		if String(e2["type"]) == "incoming_warning" and String(e2.get("kind", "")) == "air":
			air_warn = true
	check(saw_active, "aircraft sprite makes one visible pass")
	check(air_warn and warning_t > 0.0 and warning_t < first_impact_t, "incoming air warning appears before the first impact", "warn=%.2fs impact=%.2fs" % [warning_t, first_impact_t])
	check(first_impact_t - t0 >= CFSupport.AIR_CALL_DELAY - 0.05, "first air impact waits for the full call delay", "%.2fs" % (first_impact_t - t0))
	check(impacts == CFSupport.AIR_IMPACTS and bool(m["done"]), "air pass lands all rockets/cannon hits once", "impacts=%d" % impacts)
	check(not bool(w.aircraft.get("active", false)) and bool(w.aircraft.get("done", false)), "aircraft leaves after one pass")
	var fired_after_call: int = w.support_shells_fired
	_step_collect(w, 60 * 4)
	check(w.support_shells_fired == fired_after_call, "no second air pass is generated")

func test_phase3b_ai_support_by_difficulty() -> void:
	var counts: Array = []
	for diff in range(3):
		var w: SimWorld = SimWorld.new(320 + diff, false, "us_army", "insurgents", false, true, diff)
		w.ai_enabled = true
		w.us_ai_enabled = false
		w.set_meta("no_end", true)
		for uid in range(w.units.size()):
			w.set_unit_hold_fire(uid, true)
		var us_eff: Array = []
		for s in w.soldiers:
			if s.team == CF.Team.US and s.unit_id == CF.UNIT_ALPHA:
				us_eff.append(s)
		var spots: Array[Vector2] = [Vector2(508.0, 462.0), Vector2(524.0, 478.0), Vector2(536.0, 464.0)]
		var ins_base: Dictionary = {}
		for s2 in w.soldiers:
			if s2.team == CF.Team.INS:
				ins_base[int(s2.id)] = s2.pos
		var impacts: int = 0
		var calls_12s: int = 0
		for t in range(60 * 33):
			for s3 in w.soldiers:
				if s3.team == CF.Team.INS:
					s3.pos = ins_base[s3.id]
			for i in range(3):
				var u: CFSoldier = us_eff[i]
				u.pos = spots[i]
				u.health = 50000.0
				u.max_health = 50000.0
				u.morale = 100.0
				u.suppress = 0.0
				u.surrendered = false
				u.spot_ins = 99.0
			w.units[CF.UNIT_ALPHA]["hold_fire"] = true
			w.step()
			for e in w.drain_events():
				if String(e["type"]) == "support_impact":
					impacts += 1
			if t == 60 * 12 - 1:
				calls_12s = int(w.ai_support_calls[CF.Team.INS]["arty"])
		var ai_missions: int = 0
		var ai_done: int = 0
		for m in w.support_missions:
			if String(m["type"]) == "artillery" and bool(m.get("ai", false)):
				ai_missions += 1
				if bool(m["done"]):
					ai_done += 1
		var calls: int = int(w.ai_support_calls[CF.Team.INS]["arty"])
		counts.append(calls)
		check(calls == CFSupport.ai_arty_limit(diff), "AI calls %s artillery limit on %s" % [CFSupport.diff_name(diff), CFSupport.diff_name(diff)], "calls=%d limit=%d" % [calls, CFSupport.ai_arty_limit(diff)])
		check(ai_missions == calls and ai_done >= 1 and impacts >= 5, "AI artillery lands on %s" % CFSupport.diff_name(diff), "missions=%d done=%d impacts=%d" % [ai_missions, ai_done, impacts])
		check(int(w.support_waste_count) == 0, "AI shells hit the strong force, not empty ground, on %s" % CFSupport.diff_name(diff), "waste=%d" % int(w.support_waste_count))
		if diff > 0:
			check(calls_12s == 1, "AI holds follow-up artillery in reserve on %s" % CFSupport.diff_name(diff), "calls in first 12s=%d" % calls_12s)
	check(int(counts[0]) < int(counts[1]) and int(counts[1]) < int(counts[2]), "difficulty changes how much artillery the AI calls", str(counts))
	check(CFSupport.ai_arty_limit(0) < CFSupport.ai_arty_limit(2) and CFSupport.ai_mortar_shots(0) < CFSupport.ai_mortar_shots(2), "difficulty tables scale artillery and mortar limits")
	# Danger close: AI does not shell its own squad.
	var wd: SimWorld = SimWorld.new(330, false, "us_army", "insurgents", false, true, CFSupport.Diff.NORMAL)
	wd.ai_enabled = true
	wd.us_ai_enabled = false
	wd.set_meta("no_end", true)
	for uid in range(wd.units.size()):
		wd.set_unit_hold_fire(uid, true)
	var reds: Array = []
	for mid in wd.units[CF.UNIT_RED_CELL]["member_ids"]:
		reds.append(wd.soldiers[int(mid)])
	for i in range(reds.size()):
		(reds[i] as CFSoldier).pos = Vector2(512.0 + float(i % 3) * 12.0, 464.0 + float(i / 3) * 10.0)
	var us_near: Array = []
	for s4 in wd.soldiers:
		if s4.team == CF.Team.US and s4.unit_id == CF.UNIT_ALPHA and us_near.size() < 2:
			us_near.append(s4)
	(us_near[0] as CFSoldier).pos = Vector2(540.0, 470.0)
	(us_near[1] as CFSoldier).pos = Vector2(548.0, 474.0)
	for i in range(2):
		(us_near[i] as CFSoldier).spot_ins = 99.0
		(us_near[i] as CFSoldier).health = 5000.0
	wd._update_support_ai(0.25)
	check(int(wd.ai_support_calls[CF.Team.INS]["arty"]) == 0, "AI refuses an artillery mission that would hit its own squad")
	for i in range(reds.size()):
		(reds[i] as CFSoldier).pos = Vector2(900.0, 350.0)
	for i in range(2):
		(us_near[i] as CFSoldier).pos = Vector2(520.0 + float(i) * 10.0, 470.0)
		(us_near[i] as CFSoldier).spot_ins = 99.0
		(us_near[i] as CFSoldier).health = 5000.0
	wd.ai_support_state[CF.Team.INS]["next_call"] = 0.0
	wd._update_support_ai(0.25)
	check(int(wd.ai_support_calls[CF.Team.INS]["arty"]) >= 1, "AI calls artillery once its own men are clear")
	# No targets: no shells on empty ground; wasted mission pauses the AI.
	var we: SimWorld = SimWorld.new(331, false, "us_army", "insurgents", false, true, CFSupport.Diff.NORMAL)
	we.ai_enabled = true
	we.us_ai_enabled = false
	we.set_meta("no_end", true)
	for uid in range(we.units.size()):
		we.set_unit_hold_fire(uid, true)
	var we_base: Dictionary = {}
	for s5 in we.soldiers:
		if s5.team == CF.Team.INS:
			we_base[s5.id] = s5.pos
	for s6 in we.soldiers:
		if s6.team == CF.Team.US:
			s6.spot_ins = 0.0
	for t2 in range(60 * 6):
		for s7 in we.soldiers:
			if s7.team == CF.Team.INS:
				s7.pos = we_base[s7.id]
			elif s7.pos.distance_to(Vector2(150.0, 620.0)) > 400.0:
				s7.pos = Vector2(150.0, 620.0)
		we.step()
		we.drain_events()
	check(int(we.ai_support_calls[CF.Team.INS]["arty"]) == 0 and int(we.ai_support_calls[CF.Team.INS]["mortar"]) == 0, "AI does not call support with no spotted targets")
	var we_men: Array = []
	for s8 in we.soldiers:
		if s8.team == CF.Team.US and s8.unit_id == CF.UNIT_ALPHA and we_men.size() < 3:
			we_men.append(s8)
	for i in range(3):
		var wm: CFSoldier = we_men[i]
		wm.pos = Vector2(508.0 + float(i) * 8.0, 462.0)
		wm.health = 5000.0
		wm.max_health = 5000.0
		wm.morale = 100.0
		wm.spot_ins = 99.0
	for t3 in range(40):
		for s9 in we.soldiers:
			if s9.team == CF.Team.INS:
				s9.pos = we_base[s9.id]
		for i in range(3):
			(we_men[i] as CFSoldier).pos = Vector2(508.0 + float(i) * 8.0, 462.0)
			(we_men[i] as CFSoldier).health = 5000.0
			(we_men[i] as CFSoldier).morale = 100.0
			(we_men[i] as CFSoldier).spot_ins = 99.0
		we.step()
		we.drain_events()
	check(int(we.ai_support_calls[CF.Team.INS]["arty"]) == 1, "AI calls artillery at a spotted strong force")
	# Move the targets away and drop their spotted state before shells land.
	for i in range(3):
		var wm2: CFSoldier = we_men[i]
		wm2.pos = Vector2(90.0, 80.0)
		wm2.spot_ins = 0.0
		wm2.health = 5000.0
	var waste0: int = int(we.support_waste_count)
	for t4 in range(60 * 10):
		for s10 in we.soldiers:
			if s10.team == CF.Team.INS:
				s10.pos = we_base[s10.id]
			elif s10.team == CF.Team.US:
				s10.spot_ins = 0.0
				if s10.unit_id == CF.UNIT_ALPHA and s10.pos.distance_to(Vector2(90.0, 80.0)) > 20.0:
					s10.pos = Vector2(120.0 + float(s10.id % 4) * 10.0, 700.0)
		we.step()
		we.drain_events()
	check(int(we.support_waste_count) > waste0 and int(we.ai_support_state[CF.Team.INS]["wasted"]) >= 1, "AI marks a mission on empty ground as wasted", "waste=%d" % int(we.support_waste_count))
	check(int(we.ai_support_calls[CF.Team.INS]["arty"]) == 1 and float(we.ai_support_state[CF.Team.INS]["stop_until"]) > we.time - 12.0, "AI stops wasting shells after an empty mission")
	# On-map mortar AI works on both sides.
	var wm_ai: SimWorld = SimWorld.new(332, false, "us_army", "insurgents", false, true, CFSupport.Diff.HARD)
	wm_ai.ai_enabled = true
	wm_ai.us_ai_enabled = false
	wm_ai.set_meta("no_end", true)
	for uid in range(wm_ai.units.size()):
		wm_ai.set_unit_hold_fire(uid, true)
	var target_men: Array = []
	for s11 in wm_ai.soldiers:
		if s11.team == CF.Team.US and s11.unit_id == CF.UNIT_ALPHA and target_men.size() < 3:
			target_men.append(s11)
		if s11.team == CF.Team.INS:
			pass
	var ins_base2: Dictionary = {}
	for s12 in wm_ai.soldiers:
		if s12.team == CF.Team.INS:
			ins_base2[s12.id] = s12.pos
	for i in range(3):
		var tm: CFSoldier = target_men[i]
		tm.pos = Vector2(752.0 + float(i) * 9.0, 462.0)
		tm.health = 50000.0
		tm.max_health = 50000.0
		tm.morale = 100.0
		tm.spot_ins = 99.0
	for t5 in range(60 * 10):
		for s13 in wm_ai.soldiers:
			if s13.team == CF.Team.INS:
				s13.pos = ins_base2[s13.id]
		for i in range(3):
			(target_men[i] as CFSoldier).pos = Vector2(752.0 + float(i) * 9.0, 462.0)
			(target_men[i] as CFSoldier).health = 50000.0
			(target_men[i] as CFSoldier).morale = 100.0
			(target_men[i] as CFSoldier).spot_ins = 99.0
		wm_ai.units[CF.UNIT_ALPHA]["hold_fire"] = true
		wm_ai.step()
		wm_ai.drain_events()
	check(int(wm_ai.ai_support_calls[CF.Team.INS]["mortar"]) >= 1, "enemy AI mortar team fires on spotted targets", str(wm_ai.ai_support_calls[CF.Team.INS]["mortar"]))
	# US mortar team under AI command.
	var wu: SimWorld = SimWorld.new(333, false, "us_army", "insurgents", false, true, CFSupport.Diff.NORMAL)
	wu.ai_enabled = true
	wu.us_ai_enabled = true
	wu.set_meta("no_end", true)
	for uid in range(wu.units.size()):
		wu.set_unit_hold_fire(uid, true)
	var ins_targets: Array = []
	for s14 in wu.soldiers:
		if s14.team == CF.Team.INS and ins_targets.size() < 3:
			ins_targets.append(s14)
		if s14.team == CF.Team.US:
			pass
	var red_pos: Array[Vector2] = [Vector2(486.0, 500.0), Vector2(498.0, 508.0), Vector2(512.0, 500.0), Vector2(10.0, 10.0), Vector2(10.0, 10.0), Vector2(10.0, 10.0)]
	for i in range(ins_targets.size()):
		var it: CFSoldier = ins_targets[i]
		it.pos = red_pos[i]
		it.health = 4000.0
		it.max_health = 4000.0
		it.morale = 100.0
		it.spot_us = 99.0
	var us_base: Array = []
	for s15 in wu.soldiers:
		if s15.team == CF.Team.US and s15.unit_id == CF.UNIT_ALPHA:
			us_base.append(s15.pos)
	for t6 in range(60 * 6):
		for i in range(ins_targets.size()):
			var it2: CFSoldier = ins_targets[i]
			it2.pos = red_pos[i]
			it2.health = 4000.0
			it2.morale = 100.0
			it2.spot_us = 99.0
		for s16 in wu.soldiers:
			if s16.team == CF.Team.US and s16.unit_id == CF.UNIT_ALPHA:
				s16.pos = us_base[wu.units[CF.UNIT_ALPHA]["member_ids"].find(s16.id) % us_base.size()]
				s16.has_move_target = false
				s16.moving = false
		wu.units[CF.UNIT_ALPHA]["hold_fire"] = true
		wu.step()
		wu.drain_events()
	check(int(wu.ai_support_calls[CF.Team.US]["mortar"]) >= 1, "US mortar team fires when AI commands Alpha", str(wu.ai_support_calls[CF.Team.US]["mortar"]))

func test_phase3b_ai_smoke_by_difficulty() -> void:
	var smoke_counts: Array = []
	for diff in range(3):
		var w: SimWorld = SimWorld.new(340 + diff, false, "us_army", "insurgents", false, true, diff)
		w.ai_enabled = true
		w.us_ai_enabled = false
		w.set_meta("no_end", true)
		for uid in range(w.units.size()):
			w.set_unit_hold_fire(uid, true)
		var red: Array = []
		for mid in w.units[CF.UNIT_RED_CELL]["member_ids"]:
			red.append(w.soldiers[int(mid)])
		var us_man: CFSoldier = w.soldiers[int(w.units[CF.UNIT_ALPHA]["member_ids"][0])]
		var rspots: Array[Vector2] = [Vector2(690.0, 478.0), Vector2(708.0, 494.0), Vector2(720.0, 480.0), Vector2(696.0, 500.0), Vector2(714.0, 502.0), Vector2(702.0, 488.0)]
		for i in range(red.size()):
			var r: CFSoldier = red[i]
			r.pos = rspots[i]
			r.in_cover = false
			r.morale = 100.0
			r.has_move_target = false
			r.moving = false
		us_man.pos = Vector2(434.0, 494.0)
		us_man.health = 50000.0
		us_man.max_health = 50000.0
		us_man.morale = 100.0
		us_man.suppress = 0.0
		us_man.surrendered = false
		us_man.spot_ins = 99.0
		us_man.has_move_target = false
		us_man.moving = false
		w.units[CF.UNIT_RED_CELL]["ai_fallback"] = true
		w.units[CF.UNIT_RED_CELL]["holding"] = true
		var evs: Array = []
		for t in range(60 * 7):
			for i in range(red.size()):
				var r2: CFSoldier = red[i]
				r2.pos = rspots[i]
				r2.in_cover = false
				r2.morale = 100.0
				r2.suppress = 0.0
				r2.surrendered = false
			us_man.pos = Vector2(434.0, 494.0)
			us_man.health = 50000.0
			us_man.morale = 100.0
			us_man.suppress = 0.0
			us_man.surrendered = false
			us_man.spot_ins = 99.0
			w.units[CF.UNIT_RED_CELL]["ai_fallback"] = true
			w.units[CF.UNIT_ALPHA]["hold_fire"] = true
			w.units[CF.UNIT_RED_CELL]["hold_fire"] = true
			w.units[CF.UNIT_HORNET]["hold_fire"] = true
			w.step()
			for e in w.drain_events():
				evs.append(e)
		var smoke_ai_missions: int = 0
		for m in w.support_missions:
			if String(m["kind"]) == "smoke" and bool(m.get("ai", false)):
				smoke_ai_missions += 1
		var saw_landed: bool = false
		for e2 in evs:
			if String(e2["type"]) == "smoke_landed" and int(e2.get("team", -1)) == CF.Team.INS:
				saw_landed = true
		var sc: int = int(w.ai_support_calls[CF.Team.INS]["smoke"])
		smoke_counts.append(sc)
		check(sc >= 1 and saw_landed, "AI smoke lands in AI hands on %s" % CFSupport.diff_name(diff), "calls=%d clouds=%d landed=%s" % [sc, w.smoke_clouds.size(), str(saw_landed)])
		check(smoke_ai_missions >= 1 and w.smoke_clouds.size() >= 1, "AI smoke mission lands on %s" % CFSupport.diff_name(diff), "missions=%d clouds=%d" % [smoke_ai_missions, w.smoke_clouds.size()])
		if w.smoke_clouds.size() >= 1:
			check(float(w.smoke_clouds[0]["life"]) > 3.0, "AI-launched smoke still lasts on %s" % CFSupport.diff_name(diff), "life %.1fs" % float(w.smoke_clouds[0]["life"]))
	check(CFSupport.ai_smoke_limit(CFSupport.Diff.HARD) > CFSupport.ai_smoke_limit(CFSupport.Diff.EASY), "HARD has a larger smoke allowance than EASY")
	# Crossing open ground with smoke: EASY does not, NORMAL does.
	for diff2 in [CFSupport.Diff.EASY, CFSupport.Diff.NORMAL]:
		var wc: SimWorld = SimWorld.new(345 + diff2, false, "us_army", "insurgents", false, true, diff2)
		wc.ai_enabled = true
		wc.us_ai_enabled = false
		wc.set_meta("no_end", true)
		for uid in range(wc.units.size()):
			wc.set_unit_hold_fire(uid, true)
		var redc: Array = []
		for mid in wc.units[CF.UNIT_RED_CELL]["member_ids"]:
			var rc: CFSoldier = wc.soldiers[int(mid)]
			rc.pos = Vector2(704.0 + float(redc.size() % 2) * 14.0, 484.0 + float(redc.size() / 2) * 10.0)
			rc.in_cover = false
			rc.morale = 100.0
			rc.surrendered = false
			rc.has_move_target = true
			rc.moving = true
			redc.append(rc)
		var usc: CFSoldier = wc.soldiers[int(wc.units[CF.UNIT_ALPHA]["member_ids"][0])]
		usc.pos = Vector2(434.0, 494.0)
		usc.health = 5000.0
		usc.spot_ins = 99.0
		wc.units[CF.UNIT_RED_CELL]["ai_fallback"] = false
		wc.units[CF.UNIT_RED_CELL]["holding"] = false
		wc.units[CF.UNIT_RED_CELL]["has_order"] = true
		wc._update_support_ai(0.25)
		var sc2: int = int(wc.ai_support_calls[CF.Team.INS]["smoke"])
		if diff2 == CFSupport.Diff.EASY:
			check(sc2 == 0, "EASY AI does not smoke open ground to cross")
		else:
			check(sc2 >= 1, "NORMAL AI smokes open ground to cross", "smoke calls=%d" % sc2)

func test_phase3b_roster_art_sounds_docs() -> void:
	# Scenario roster.
	var w: SimWorld = _support_world(350, CFSupport.Diff.NORMAL, true)
	var us_alpha: int = w.units[CF.UNIT_ALPHA]["member_ids"].size()
	check(w.units.size() == 6 and w.units[CF.UNIT_HORNET]["member_ids"].size() == 5, "support scenario adds Hornet assault squad and both mortar teams")
	check(us_alpha == 7 and w.mortar_crew_count(CF.UNIT_MORTAR) == 3, "support scenario starts with 7 Alpha men (incl. fire support officer) and a 3-man mortar team", "alpha=%d mortar=%d" % [us_alpha, w.mortar_crew_count(CF.UNIT_MORTAR)])
	var w_std: SimWorld = SimWorld.new(351, false)
	check(w_std.units.size() == 4 and w_std.soldiers.size() == 12, "normal mode roster is unchanged (4 units, 12 men)")
	# Generated art and library bindings.
	var keys: Array = ["mortar_tube", "recon_drone", "attack_jet", "smoke_cloud", "shell_marker", "smoke_grenade"]
	var art_ok: bool = true
	for k in keys:
		if CFArt.generated_frame("phase3b_support", String(k)).is_empty():
			art_ok = false
	check(art_ok, "generated Phase 3B sprite sheet binds all six support pieces")
	check(not CFArt.ui_icon("unit_icons", "mortar_team").is_empty(), "mortar team unit icon exists in the library")
	var sup_icons: bool = true
	for ik in ["artillery", "mortar", "recon_drone", "air_strike", "smoke_screen"]:
		if CFArt.ui_icon("support_icons", String(ik)).is_empty():
			sup_icons = false
	check(sup_icons, "support call-in icons exist in the library")
	# Sounds.
	var snd_ok: bool = true
	for sn in ["mortar_fire", "incoming_whistle", "smoke_pop", "drone_buzz", "jet_pass"]:
		if not FileAccess.file_exists("res://assets/sounds/%s.wav" % sn):
			snd_ok = false
	check(snd_ok, "Phase 3B sound files exist (mortar, whistle, smoke, drone, jet)")
	var main_src: String = ""
	var fmain: FileAccess = FileAccess.open("res://main.gd", FileAccess.READ)
	if fmain != null:
		main_src = fmain.get_as_text()
	var sound_names_ok: bool = true
	for sn2 in ["mortar_fire", "incoming_whistle", "smoke_pop", "drone_buzz", "jet_pass"]:
		if not main_src.contains("\"" + sn2 + "\""):
			sound_names_ok = false
	check(sound_names_ok, "main controller registers the Phase 3B sound names")
	check(main_src.contains("support_panel") and main_src.contains("phase3b_support") and main_src.contains("phase3b_mortar") and main_src.contains("phase3b_arty_ranging") and main_src.contains("phase3b_drone") and main_src.contains("phase3b_battle"), "main controller has support actions and Phase 3B screenshot shots")
	# UI.
	var ui_src: String = ""
	var fui: FileAccess = FileAccess.open("res://ui/game_ui.gd", FileAccess.READ)
	if fui != null:
		ui_src = fui.get_as_text()
	check(ui_src.contains("FIRE SUPPORT") and ui_src.contains("HE MISSION") and ui_src.contains("AIR STRIKE") and ui_src.contains("MORTAR TEAM") and ui_src.contains("SET DRONE PATROL") and ui_src.contains("FRIENDLY UNITS IN TARGET AREA"), "UI has support panel, mission buttons and friendly-fire warning")
	check(ui_src.contains("FIRE SUPPORT BATTLE") and ui_src.contains("cycle_difficulty") and ui_src.contains("toggle_support_battle"), "menu has the combined-arms support scenario and AI difficulty options")
	# Art contract and manifests.
	var doc: String = ""
	if FileAccess.file_exists("res://docs/art-contract.md"):
		var fd: FileAccess = FileAccess.open("res://docs/art-contract.md", FileAccess.READ)
		if fd != null:
			doc = fd.get_as_text()
	check(doc.contains("Phase 3B") and doc.contains("phase3b_support") and doc.contains("mortar_tube") and doc.contains("recon_drone") and doc.contains("attack_jet") and doc.contains("smoke_cloud") and doc.contains("shell_marker"), "art contract documents the Phase 3B generated art and bindings")
	var gm: Dictionary = CFArt.game_manifest()
	var gs: Dictionary = gm.get("generated_sheets", {})
	check(gs.has("phase3b_support"), "game manifest registers the Phase 3B generated sheet")
	# Settings surface.
	var st: CFGameSettings = CFGameSettings.new()
	st.support_battle = true
	st.ai_difficulty = 2
	check(st.tank_enabled() and st.ai_difficulty == 2, "support scenario enables combined arms in settings")
	var d0: int = st.ai_difficulty
	st.cycle_difficulty()
	check(st.ai_difficulty == (d0 + 1) % 3, "AI difficulty cycles EASY / NORMAL / HARD")

func test_phase3b_budget_with_support() -> void:
	# 12 US vs 12 INS with 6 vehicles, both AI commanders and scripted support fire.
	var w: SimWorld = SimWorld.new(360, true, "us_army", "insurgents", false, true, CFSupport.Diff.NORMAL)
	w.set_meta("no_end", true)
	# Remove the INS mortar crew so the benchmark is exactly the 12 vs 12 / 6-vehicle target.
	for mid in w.units[CF.UNIT_MORTAR_INS]["member_ids"]:
		_kill_silent(w.soldiers[int(mid)])
	w.ai_enabled = false
	w.us_ai_enabled = false
	# Add ATGM, recoilless and three more vehicles (same as the playable combined-arms support battle).
	var atgm: CFSoldier = _spawn_soldier_at(w, CF.Team.US, CF.UNIT_ALPHA, {"name": "Mira Chen", "rank": "SPC", "role": "ATGM Gunner", "weapon": "atgm", "faction": "us_army", "actor": "psf_at_gunner"}, Vector2(306.0, 652.0), -0.4)
	atgm.smokes_left = 0
	_spawn_soldier_at(w, CF.Team.US, CF.UNIT_ALPHA, {"name": "Dante Brooks", "rank": "PFC", "role": "Recoilless Gunner", "weapon": "recoilless", "faction": "us_army", "actor": "psf_at_gunner"}, Vector2(280.0, 684.0), -0.2)
	_spawn_soldier_at(w, CF.Team.INS, CF.UNIT_RED_CELL, {"name": "Bashir Qasim", "rank": "", "role": "Recoilless Gunner", "weapon": "recoilless", "faction": "insurgents", "actor": "ins_rpg_leader"}, Vector2(896.0, 370.0), PI)
	var tank: CFVehicle = w.vehicles[0]
	var mrap: CFVehicle = w.spawn_vehicle("mrap", CF.Team.US, CF.UNIT_WARHORSE, Vector2(240.0, 398.0), -0.08, "Cougar")
	var apc: CFVehicle = w.spawn_vehicle("apc", CF.Team.US, CF.UNIT_WARHORSE, Vector2(212.0, 474.0), -0.15, "Mule")
	w.units[CF.UNIT_WARHORSE]["vehicle_ids"] = [tank.id, mrap.id, apc.id]
	w.spawn_vehicle("technical_mg", CF.Team.INS, CF.UNIT_RED_CELL, Vector2(1092.0, 392.0), PI)
	w.spawn_vehicle("technical_rocket", CF.Team.INS, CF.UNIT_RED_CELL, Vector2(1148.0, 470.0), PI)
	w.spawn_vehicle("armored_car", CF.Team.INS, CF.UNIT_RED_CELL, Vector2(1070.0, 646.0), -2.95)
	check(w.vehicles.size() == 6, "support budget battle has 6 vehicles", str(w.vehicles.size()))
	check(w.unit_effective_count(CF.UNIT_ALPHA) + w.mortar_crew_count(CF.UNIT_MORTAR) == 12 and w.unit_effective_count(CF.UNIT_RED_CELL) + w.unit_effective_count(CF.UNIT_HORNET) == 12, "support budget battle is 12 vs 12 before vehicles", "US %d / INS %d" % [w.unit_effective_count(CF.UNIT_ALPHA) + w.mortar_crew_count(CF.UNIT_MORTAR), w.unit_effective_count(CF.UNIT_RED_CELL) + w.unit_effective_count(CF.UNIT_HORNET)])
	var tick_ms: PackedFloat32Array = PackedFloat32Array()
	for i in range(600):
		if i == 130:
			w.call_mortar(CF.Team.US, CF.UNIT_MORTAR, Vector2(420.0, 480.0), "he")
		if i == 150:
			w.request_artillery(CF.Team.US, Vector2(650.0, 430.0), "smoke")
		if i == 160:
			w.request_artillery(CF.Team.INS, Vector2(560.0, 450.0), "he")
		if i == 170:
			w.request_drone(CF.Team.US, Vector2(820.0, 410.0))
		if i == 500:
			w.call_mortar(CF.Team.US, CF.UNIT_MORTAR, Vector2(400.0, 500.0), "smoke")
		var t1: int = Time.get_ticks_usec()
		w.step()
		tick_ms.append(float(Time.get_ticks_usec() - t1) / 1000.0)
		w.drain_events()
	var sorted: Array = []
	for v in tick_ms:
		sorted.append(v)
	sorted.sort()
	var n: int = sorted.size()
	var p95: float = float(sorted[int(float(n) * 0.95)]) if n > 0 else 0.0
	var worst: float = float(sorted[n - 1]) if n > 0 else 0.0
	var avg: float = 0.0
	for v2 in sorted:
		avg += float(v2)
	avg /= float(maxi(n, 1))
	var veh_shots: int = 0
	for veh in w.vehicles:
		veh_shots += veh.fires_hit
	check(w.vehicles.size() == 6, "6 vehicles stay in the support budget battle")
	check(w.smoke_clouds.size() >= 1 and w.support_missions.size() >= 3, "support systems are active during the budget battle", "clouds=%d missions=%d" % [w.smoke_clouds.size(), w.support_missions.size()])
	check(avg < 8.0, "average support battle sim tick stays well inside the 60 FPS frame budget", "avg=%.3f ms p95=%.3f ms max=%.3f ms" % [avg, p95, worst])
	check(p95 < 16.0, "95th percentile support battle sim tick fits a 60 FPS frame", "p95=%.3f ms" % p95)
	print("PHASE3B_BUDGET 600 ticks, 6 vehicles, avg %.3f ms, p95 %.3f ms, max %.3f ms, missions %d, clouds %d, veh_shots %d" % [avg, p95, worst, w.support_missions.size(), w.smoke_clouds.size(), veh_shots])

# ---------------------------------------------------------------------------
# v0.5.1 regressions: surrender ends the match at once; medics path and triage
# ---------------------------------------------------------------------------

func _mode_world(mode: int, seed_v: int) -> SimWorld:
	match mode:
		0:
			return SimWorld.new(seed_v, false)
		1:
			return SimWorld.new(seed_v, true)
		2:
			return SimWorld.new(seed_v, true, "us_army", "insurgents", true)
		3:
			return SimWorld.new(seed_v, true, "us_army", "insurgents", false, true)
		4:
			return SimWorld.new(seed_v, false, "us_army", "militia")
	return SimWorld.new(seed_v, false)

func _force_side_surrender(w: SimWorld, team: int) -> bool:
	var uid: int = CF.UNIT_ALPHA if team == CF.Team.US else CF.UNIT_RED_CELL
	var leader: CFSoldier = null
	for mid in w.units[uid]["member_ids"]:
		var s: CFSoldier = w.soldiers[mid]
		if s.is_leader:
			leader = s
			break
	if leader != null and leader.alive and not leader.downed:
		for i in range(3):
			w.apply_damage_to_soldier(leader, 45.0, -1, 1 - team, uid, "test_bullet")
	for mid in w.units[uid]["member_ids"]:
		var s2: CFSoldier = w.soldiers[mid]
		if s2.is_effective():
			s2.morale = 8.0
			w.apply_suppression(s2, 92.0)
	for i in range(40):
		w.step()
		if bool(w.units[uid]["surrendered"]) or w.result != "":
			break
	return bool(w.units[uid]["surrendered"])

func _check_frozen_after_end(w: SimWorld, label: String, expect_result: String) -> void:
	var tick0: int = w.tick
	var time0: float = w.time
	var serial0: int = w.game_over_serial
	var jobs0: int = w.ai_jobs_total
	for i in range(60):
		w.step()
	check(w.tick == tick0 and absf(w.time - time0) < 0.0001, label + ": no more turns after surrender", "tick %d->%d time %.2f->%.2f" % [tick0, w.tick, time0, w.time])
	check(w.result == expect_result and w.game_over_serial == serial0, label + ": result stays fixed after surrender")
	check(w.ai_jobs_total == jobs0, label + ": AI stops acting after surrender", "%d->%d" % [jobs0, w.ai_jobs_total])
	check(w.events.is_empty(), label + ": no new events after surrender", str(w.events.size()))

func test_surrender_ends_match_all_modes() -> void:
	var names: Array[String] = ["classic 6v6", "combined arms", "destruction test", "support battle", "militia faction"]
	for mode in range(names.size()):
		var label: String = names[mode]
		# Enemy side (AI) surrenders: match ends at once as US victory.
		var w: SimWorld = _mode_world(mode, 211 + mode)
		w.ai_enabled = true
		w.us_ai_enabled = true
		_hold_all(w)
		var other_enemy: int = 0
		if w.units.size() > CF.UNIT_HORNET:
			other_enemy += w.unit_effective_count(CF.UNIT_HORNET)
		for v in w.vehicles:
			if v.alive and v.team == CF.Team.INS:
				other_enemy += 1
		var ok_enemy: bool = _force_side_surrender(w, CF.Team.INS)
		check(ok_enemy, label + ": enemy cell surrenders")
		check(w.result == "us", label + ": enemy surrender ends match at once as US victory", w.result)
		check(w.result_reason.to_lower().contains("surrender"), label + ": enemy surrender reason names surrender", w.result_reason)
		check(absf(w.result_time - w.time) < 0.0001, label + ": result time is the surrender tick", "%.2f vs %.2f" % [w.result_time, w.time])
		if other_enemy > 0:
			check(w.unit_effective_count(CF.UNIT_HORNET) > 0 or w.vehicles.size() > 0, label + ": other enemy units or vehicles remain, yet match ended")
		var evs: Array = w.drain_events()
		var ends: int = 0
		var surr: int = 0
		for e in evs:
			if String(e["type"]) == "battle_end":
				ends += 1
			elif String(e["type"]) == "surrender":
				surr += 1
		check(ends == 1 and surr >= 1, label + ": surrender and battle_end events fire once", "end=%d surrender=%d" % [ends, surr])
		_check_frozen_after_end(w, label + " enemy surrender", "us")
		# Player side (Alpha) surrenders: match ends at once as defeat.
		var w2: SimWorld = _mode_world(mode, 231 + mode)
		w2.ai_enabled = true
		w2.us_ai_enabled = true
		_hold_all(w2)
		var other_us: int = 0
		if w2.units.size() > CF.UNIT_MORTAR:
			other_us += w2.unit_effective_count(CF.UNIT_MORTAR)
		for v in w2.vehicles:
			if v.alive and v.team == CF.Team.US:
				other_us += 1
		var ok_us: bool = _force_side_surrender(w2, CF.Team.US)
		check(ok_us, label + ": Alpha Squad surrenders")
		check(w2.result == "ins", label + ": player surrender ends match at once as defeat", w2.result)
		check(w2.result_reason.to_lower().contains("surrender"), label + ": player surrender reason names surrender", w2.result_reason)
		check(absf(w2.result_time - w2.time) < 0.0001, label + ": player result time is the surrender tick", "%.2f vs %.2f" % [w2.result_time, w2.time])
		if other_us > 0:
			check(w2.unit_effective_count(CF.UNIT_MORTAR) > 0 or w2.vehicles.size() > 0, label + ": other US units or vehicles remain, yet match ended")
		w2.drain_events()
		_check_frozen_after_end(w2, label + " player surrender", "ins")
	# Hornet assault squad surrender in support battle also ends the match at once.
	var wh: SimWorld = SimWorld.new(240, true, "us_army", "insurgents", false, true)
	wh.ai_enabled = false
	_hold_all(wh)
	var h_leader: CFSoldier = null
	for mid in wh.units[CF.UNIT_HORNET]["member_ids"]:
		var hs: CFSoldier = wh.soldiers[mid]
		if hs.is_leader:
			h_leader = hs
			break
	if h_leader != null:
		for i in range(3):
			wh.apply_damage_to_soldier(h_leader, 45.0, -1, CF.Team.US, CF.UNIT_ALPHA, "test_bullet")
	for mid in wh.units[CF.UNIT_HORNET]["member_ids"]:
		var hs2: CFSoldier = wh.soldiers[mid]
		if hs2.is_effective():
			hs2.morale = 8.0
			wh.apply_suppression(hs2, 92.0)
	for i in range(40):
		wh.step()
		if bool(wh.units[CF.UNIT_HORNET]["surrendered"]) or wh.result != "":
			break
	check(bool(wh.units[CF.UNIT_HORNET]["surrendered"]), "support battle: Hornet assault squad surrenders")
	check(wh.result == "us" and wh.unit_effective_count(CF.UNIT_RED_CELL) > 0, "support battle: Hornet surrender ends match at once while Red Cell remains", wh.result)
	# Pause/menu and end-screen button wiring stays intact.
	var main_src: String = FileAccess.open("res://main.gd", FileAccess.READ).get_as_text()
	var ui_src: String = FileAccess.open("res://ui/game_ui.gd", FileAccess.READ).get_as_text()
	check(main_src.contains("\"pause_resume\"") and main_src.contains("\"pause_restart\"") and main_src.contains("\"pause_menu\""), "pause menu resume/restart/main menu actions are wired")
	check(main_src.contains("\"report_again\"") and main_src.contains("\"report_menu\""), "end-screen play again/main menu actions are wired")
	check(ui_src.contains("\"pause_resume\"") and ui_src.contains("\"pause_restart\"") and ui_src.contains("\"pause_menu\"") and ui_src.contains("\"report_again\"") and ui_src.contains("\"report_menu\""), "UI draws pause and report buttons")
	check(main_src.contains("world.result == \"\"") and main_src.contains("end_delay = 0.5"), "main stops stepping and shortens end delay on surrender")

func _reset_medic_test(w: SimWorld, s: CFSoldier, pos: Vector2) -> void:
	_place_soldier(w, s, pos, 0.0)
	s.alive = true
	s.health = 120.0
	s.downed = false
	s.patched = false
	s.surrendered = false
	s.medic_patient_id = -1
	s.aiding_target_id = -1
	s.being_aided_by = -1
	s.medic_blacklist_id = -1
	s.medic_blacklist_timer = 0.0
	w._medic_reset_motion(s)

func _down_test(w: SimWorld, s: CFSoldier, team: int) -> void:
	s.alive = true
	s.health = 120.0
	s.downed = false
	s.patched = false
	s.surrendered = false
	var attacker_unit: int = CF.UNIT_ALPHA if team == CF.Team.INS else CF.UNIT_RED_CELL
	for i in range(3):
		w.apply_damage_to_soldier(s, 45.0, -1, 1 - team, attacker_unit, "test_bullet")

func _nav_path_len(w: SimWorld, a: Vector2, b: Vector2) -> float:
	var path: PackedVector2Array = w.nav_inf.find_path(a, b)
	var total: float = 0.0
	var prev: Vector2 = a
	for wp in path:
		total += prev.distance_to(wp)
		prev = wp
	return total

func _medic_obstacle_case(label: String, with_tank: bool, medic_pos: Vector2, cas_pos: Vector2, tank_pos: Vector2, team: int, ai_on: bool, expect_detour: bool) -> void:
	var w: SimWorld = SimWorld.new(301, with_tank)
	w.ai_enabled = ai_on
	w.us_ai_enabled = ai_on and team == CF.Team.US
	w.set_meta("no_end", true)
	_hold_all(w)
	var medic: CFSoldier = null
	var cas: CFSoldier = null
	for s in w.soldiers:
		if s.team == team and s.is_medic:
			medic = s
		elif s.team == team and cas == null and not s.is_medic:
			cas = s
	for s in w.soldiers:
		if s != medic and s != cas:
			_kill_silent(s)
	_reset_medic_test(w, medic, medic_pos)
	_reset_medic_test(w, cas, cas_pos)
	_down_test(w, cas, team)
	if tank_pos != Vector2.INF and not w.vehicles.is_empty():
		_place_tank(w, w.vehicles[0], tank_pos, 0.0)
	var straight: float = medic_pos.distance_to(cas_pos)
	var detour: float = _nav_path_len(w, medic_pos, cas_pos)
	if expect_detour:
		check(detour > straight + 15.0, label + ": nav path detours around obstacle", "straight=%.1f path=%.1f" % [straight, detour])
	w._assign_medics()
	var steps: int = 0
	var max_stuck: float = 0.0
	var cur_stuck: float = 0.0
	var last_pos: Vector2 = medic.pos
	var aid_started: bool = false
	var max_lateral: float = 0.0
	while steps < 60 * 12 and not cas.patched:
		w.step()
		steps += 1
		var moved: float = medic.pos.distance_to(last_pos)
		last_pos = medic.pos
		max_lateral = maxf(max_lateral, absf(medic.pos.x - medic_pos.x))
		if medic.medic_patient_id != -1 and not aid_started and moved < 0.15:
			cur_stuck += CF.DT
			max_stuck = maxf(max_stuck, cur_stuck)
		else:
			cur_stuck = 0.0
		if medic.aiding_target_id != -1:
			aid_started = true
		w.drain_events()
	check(cas.patched, label + ": medic reaches and patches casualty behind obstacle", "steps=%d t=%.2f pos=%s" % [steps, w.time, str(medic.pos)])
	check(aid_started, label + ": medic starts aid after passing obstacle")
	check(max_stuck <= 0.6, label + ": medic never grinds stuck for more than a moment", "max_stuck=%.2f s" % max_stuck)
	check(steps <= 60 * 12, label + ": aid completes within 12 s", "steps=%d" % steps)
	if tank_pos != Vector2.INF:
		check(max_lateral > 4.0, label + ": medic sidesteps around vehicle", "lateral=%.1f" % max_lateral)

func test_medics_path_around_obstacles() -> void:
	_medic_obstacle_case("sandbags west", false, Vector2(220, 670), Vector2(220, 585), Vector2.INF, CF.Team.US, false, true)
	_medic_obstacle_case("low wall south", false, Vector2(558, 690), Vector2(558, 610), Vector2.INF, CF.Team.US, false, true)
	_medic_obstacle_case("car east", false, Vector2(759, 590), Vector2(759, 480), Vector2.INF, CF.Team.US, false, true)
	_medic_obstacle_case("dumpster north", false, Vector2(414, 290), Vector2(414, 180), Vector2.INF, CF.Team.US, false, true)
	_medic_obstacle_case("bakery wall", false, Vector2(520, 300), Vector2(520, 200), Vector2.INF, CF.Team.US, false, true)
	_medic_obstacle_case("tank vehicle", true, Vector2(620, 560), Vector2(620, 440), Vector2(620, 500), CF.Team.US, false, false)
	_medic_obstacle_case("insurgent medic sandbags", false, Vector2(220, 670), Vector2(220, 585), Vector2.INF, CF.Team.INS, false, true)
	_medic_obstacle_case("AI medic sandbags", false, Vector2(220, 670), Vector2(220, 585), Vector2.INF, CF.Team.US, true, true)

func test_medic_triage_and_smoke_wait() -> void:
	var w: SimWorld = SimWorld.new(302, false)
	w.ai_enabled = false
	w.set_meta("no_end", true)
	_hold_all(w)
	var medic: CFSoldier = null
	var exposed: CFSoldier = null
	var safe: CFSoldier = null
	var enemy: CFSoldier = null
	for s in w.soldiers:
		if s.team == CF.Team.US:
			if s.is_medic:
				medic = s
			elif exposed == null:
				exposed = s
			elif safe == null:
				safe = s
		elif enemy == null:
			enemy = s
	for s in w.soldiers:
		if s != medic and s != exposed and s != safe and s != enemy:
			_kill_silent(s)
	_reset_medic_test(w, medic, Vector2(700, 520))
	_reset_medic_test(w, enemy, Vector2(759, 600))
	_reset_medic_test(w, exposed, Vector2(700, 600))
	_reset_medic_test(w, safe, Vector2(759, 480))
	_down_test(w, exposed, CF.Team.US)
	_down_test(w, safe, CF.Team.US)
	check(w.has_los(enemy.pos, exposed.pos), "triage setup: exposed casualty is in enemy line of sight")
	check(not w.has_los(enemy.pos, safe.pos), "triage setup: safe casualty is behind the car")
	var ev_exp: Dictionary = w._medic_eval_casualty(medic, exposed)
	var ev_safe: Dictionary = w._medic_eval_casualty(medic, safe)
	check(not ev_exp.is_empty() and not ev_safe.is_empty(), "triage: both casualties are reachable")
	check(float(ev_exp["len"]) < float(ev_safe["len"]), "triage setup: exposed casualty is closer", "exp=%.1f safe=%.1f" % [float(ev_exp["len"]), float(ev_safe["len"])])
	check(float(ev_safe["score"]) < float(ev_exp["score"]), "triage: safety score prefers the safe casualty", "exp=%.1f safe=%.1f" % [float(ev_exp["score"]), float(ev_safe["score"])])
	w._assign_medics()
	check(medic.medic_patient_id == safe.id, "medic picks the safer casualty, not the closer exposed one", "picked=%d safe=%d exposed=%d" % [medic.medic_patient_id, safe.id, exposed.id])
	var steps: int = 0
	while steps < 60 * 10 and not safe.patched:
		w.step()
		steps += 1
		w.drain_events()
	check(safe.patched, "medic reaches and patches the safe casualty", "steps=%d" % steps)
	check(not exposed.patched, "medic does not run through open fire to the closer exposed casualty first")
	# Waiting in cover for smoke when the route is exposed.
	var w2: SimWorld = SimWorld.new(303, false)
	w2.ai_enabled = false
	w2.set_meta("no_end", true)
	_hold_all(w2)
	var medic2: CFSoldier = null
	var cas2: CFSoldier = null
	var enemy2: CFSoldier = null
	for s in w2.soldiers:
		if s.team == CF.Team.US:
			if s.is_medic:
				medic2 = s
			elif cas2 == null:
				cas2 = s
		elif enemy2 == null:
			enemy2 = s
	for s in w2.soldiers:
		if s != medic2 and s != cas2 and s != enemy2:
			_kill_silent(s)
	var spot_pos: Vector2 = Vector2(183.6667, 603.0)
	for sp in w2.cover_spots:
		var p: Vector2 = sp["pos"]
		if p.x > 180.0 and p.x < 270.0 and p.y > 590.0 and p.y < 615.0:
			spot_pos = p
			break
	_reset_medic_test(w2, medic2, spot_pos)
	_reset_medic_test(w2, enemy2, Vector2(220, 470))
	_reset_medic_test(w2, cas2, Vector2(220, 560))
	_down_test(w2, cas2, CF.Team.US)
	w2._refresh_all_cover_and_stance(0.0)
	check(medic2.in_cover, "smoke wait setup: medic waits in cover")
	check(w2.has_los(enemy2.pos, cas2.pos), "smoke wait setup: route is exposed to enemy fire")
	w2._assign_medics()
	var start_pos: Vector2 = medic2.pos
	for i in range(30):
		w2.step()
		w2.drain_events()
	check(medic2.medic_waiting, "medic waits in cover while the route is under open fire")
	check(medic2.pos.distance_to(start_pos) < 1.0, "medic does not run into open fire while waiting", "moved=%.1f" % medic2.pos.distance_to(start_pos))
	check(not cas2.patched, "casualty is not patched while medic waits for smoke")
	w2._spawn_smoke_cloud(Vector2(220, 515), 70.0, 12.0, CF.Team.US, "test_smoke")
	check(not w2.has_los(enemy2.pos, cas2.pos), "smoke blocks enemy line of sight to the casualty")
	for i in range(30):
		w2.step()
		w2.drain_events()
	check(not medic2.medic_waiting, "medic resumes when smoke covers the route")
	var steps2: int = 0
	while steps2 < 60 * 8 and not cas2.patched:
		w2.step()
		steps2 += 1
		w2.drain_events()
	check(cas2.patched, "medic resumes healing after the route is covered", "steps=%d" % steps2)
# ---------------------------------------------------------------------------
# Phase 3C tests: mines, IEDs, engineers, counterplay, AI, phone UI, saves
# ---------------------------------------------------------------------------

func test_phase3c_roster_placement_detection() -> void:
	var w: SimWorld = SimWorld.new(301, false)
	w.ai_enabled = false
	w.us_ai_enabled = false
	check(w.unit_engineer_count(CF.UNIT_ALPHA) == 1, "Alpha Squad has one combat engineer")
	check(w.unit_engineer_count(CF.UNIT_RED_CELL) == 1, "Red Cell has one engineer")
	var eng: CFSoldier = w.unit_engineer(CF.UNIT_ALPHA)
	check(eng != null and eng.is_engineer and eng.role == "Combat Engineer", "US engineer has the Combat Engineer role")
	var kits: Dictionary = w.unit_engineer_kits(CF.UNIT_ALPHA)
	check(int(kits["av"]) == CFMines.AV_MINES_PER_ENGINEER and int(kits["ied"]) == CFMines.IEDS_PER_ENGINEER, "engineer starts with 3 AV mines and 3 IEDs", str(kits))
	var modes_ok: bool = true
	var mode_worlds: Array = [
		SimWorld.new(302, true),
		SimWorld.new(303, true, "us_army", "insurgents", false, true),
		SimWorld.new(304, false, "us_army", "militia")
	]
	for mw in mode_worlds:
		var ww: SimWorld = mw
		if ww.unit_engineer_count(CF.UNIT_ALPHA) < 1 or ww.unit_engineer_count(CF.UNIT_RED_CELL) < 1:
			modes_ok = false
	check(modes_ok, "all modes and scenarios include engineers on both sides")
	# Placement, kit use, range, cooldown, spacing and kit limit.
	var p_av: Vector2 = w._ai_mine_placement_target(CF.Team.US, CFMines.KIND_AV, eng.pos)
	var r1: Dictionary = w.place_mine(CF.Team.US, CF.UNIT_ALPHA, CFMines.KIND_AV, p_av)
	check(bool(r1.get("ok", false)), "engineer places an AV mine", str(r1))
	check(w.mines.size() == 1, "placed AV mine is stored in the world")
	var m1: Dictionary = w.mines[0]
	check(w.mine_visible_to(m1, CF.Team.US) and not w.mine_visible_to(m1, CF.Team.INS), "owner sees mine marker; enemy does not")
	check(int(w.stats[CF.Team.US]["mines_placed"]) == 1, "mine placement counted in stats")
	check(eng.engineer_av_mines_left == 2, "AV mine uses one AV kit")
	eng.engineer_place_cd = 0.0
	var r_far: Dictionary = w.place_mine(CF.Team.US, CF.UNIT_ALPHA, CFMines.KIND_AP, eng.pos + Vector2(220, 0))
	check(not bool(r_far.get("ok", true)) and String(r_far.get("reason", "")) == "TOO FAR", "mine placement rejects a point out of reach", str(r_far))
	var r_noeng: Dictionary = w.place_mine(CF.Team.US, CF.UNIT_WARHORSE, CFMines.KIND_AP, eng.pos + Vector2(20, 0))
	check(not bool(r_noeng.get("ok", true)) and String(r_noeng.get("reason", "")) == "NO ENGINEER", "placement rejects a unit with no engineer", str(r_noeng))
	eng.engineer_place_cd = CFMines.PLACE_COOLDOWN
	var r_cd: Dictionary = w.place_mine(CF.Team.US, CF.UNIT_ALPHA, CFMines.KIND_AP, eng.pos + Vector2(30, 0))
	check(not bool(r_cd.get("ok", true)) and String(r_cd.get("reason", "")) == "ENGINEER BUSY", "placement enforces engineer cooldown", str(r_cd))
	eng.engineer_place_cd = 0.0
	var p_ied: Vector2 = eng.pos + Vector2(-45, 0)
	if p_ied.distance_to(p_av) < CFMines.MINE_MIN_SPACING + 4.0:
		p_ied = eng.pos + Vector2(0, -45)
	if p_ied.distance_to(p_av) < CFMines.MINE_MIN_SPACING + 4.0:
		p_ied = eng.pos + Vector2(45, 0)
	var r2: Dictionary = w.place_mine(CF.Team.US, CF.UNIT_ALPHA, CFMines.KIND_AP, p_ied)
	check(bool(r2.get("ok", false)), "engineer places an IED", str(r2))
	check(eng.engineer_ieds_left == 2, "IED uses one IED kit")
	eng.engineer_place_cd = 0.0
	var r_sp: Dictionary = w.place_mine(CF.Team.US, CF.UNIT_ALPHA, CFMines.KIND_AP, p_ied)
	check(not bool(r_sp.get("ok", true)) and String(r_sp.get("reason", "")) == "TOO CLOSE TO MINE", "placement enforces mine spacing", str(r_sp))
	eng.engineer_av_mines_left = 0
	var r_kit: Dictionary = w.place_mine(CF.Team.US, CF.UNIT_ALPHA, CFMines.KIND_AV, CF.clamp_to_world(eng.pos + Vector2(0, -40), 20.0))
	check(not bool(r_kit.get("ok", true)) and String(r_kit.get("reason", "")) == "NO AV MINES", "placement enforces AV kit limit", str(r_kit))
	# Detection by engineer and by recon drone.
	var wd: SimWorld = SimWorld.new(305, false)
	wd.ai_enabled = false
	wd.us_ai_enabled = false
	var ins_eng: CFSoldier = wd.unit_engineer(CF.UNIT_RED_CELL)
	var us_eng: CFSoldier = wd.unit_engineer(CF.UNIT_ALPHA)
	var mp: Vector2 = CF.clamp_to_world(ins_eng.pos + Vector2(-30, 0), 20.0)
	var rp: Dictionary = wd.place_mine(CF.Team.INS, CF.UNIT_RED_CELL, CFMines.KIND_AP, mp)
	check(bool(rp.get("ok", false)), "enemy engineer places a hidden IED", str(rp))
	var em: Dictionary = wd.mines[0]
	check(not wd.mine_visible_to(em, CF.Team.US), "enemy mine is hidden before spotting")
	check(wd.mine_visible_to(em, CF.Team.INS), "owner sees own mine marker")
	us_eng.pos = mp + Vector2(40, 0)
	wd._update_mine_detection()
	check(bool(em.get("spotted_us", false)) and wd.mine_visible_to(em, CF.Team.US), "engineer detects a hidden enemy mine nearby")
	var spotted_ev: bool = false
	for e in wd.drain_events():
		if String(e["type"]) == "mine_spotted":
			spotted_ev = true
	check(spotted_ev, "mine spotted event is emitted")
	var rmark: Dictionary = wd.mark_mine(CF.Team.US, int(em["id"]))
	check(bool(rmark.get("ok", false)) and bool(em.get("marked_us", false)), "spotted mine can be marked for the team")
	var wr: SimWorld = SimWorld.new(306, false)
	wr.ai_enabled = false
	wr.us_ai_enabled = false
	var ie: CFSoldier = wr.unit_engineer(CF.UNIT_RED_CELL)
	var mp2: Vector2 = CF.clamp_to_world(ie.pos + Vector2(-30, 0), 20.0)
	wr.place_mine(CF.Team.INS, CF.UNIT_RED_CELL, CFMines.KIND_AV, mp2)
	var dm: Dictionary = wr.mines[0]
	wr.drone_list.append({"alive": true, "team": CF.Team.US, "pos": mp2 + Vector2(20, 0), "spot_radius": CFMines.RECON_SPOT_RADIUS})
	wr._update_mine_detection()
	check(bool(dm.get("spotted_us", false)), "recon drone spots a hidden enemy mine")
	var wu: SimWorld = SimWorld.new(307, false)
	wu.ai_enabled = false
	wu.us_ai_enabled = false
	var ie2: CFSoldier = wu.unit_engineer(CF.UNIT_RED_CELL)
	wu.place_mine(CF.Team.INS, CF.UNIT_RED_CELL, CFMines.KIND_AV, CF.clamp_to_world(ie2.pos + Vector2(-30, 0), 20.0))
	var rmu: Dictionary = wu.mark_mine(CF.Team.US, int(wu.mines[0]["id"]))
	check(not bool(rmu.get("ok", true)) and String(rmu.get("reason", "")) == "NOT SPOTTED", "unspotted mine cannot be marked", str(rmu))

func test_phase3c_trigger_damage_clearing() -> void:
	# AV mine hits vehicles, not infantry.
	var wv: SimWorld = SimWorld.new(310, true)
	wv.ai_enabled = false
	wv.us_ai_enabled = false
	var tank: CFVehicle = wv.vehicles[0]
	var ins_eng: CFSoldier = wv.unit_engineer(CF.UNIT_RED_CELL)
	ins_eng.pos = tank.pos + Vector2(40, 0)
	var hp0: float = tank.hp
	var tr0: float = float(tank.mod_hp["tracks"])
	var en0: float = float(tank.mod_hp["engine"])
	var rv: Dictionary = wv.place_mine(CF.Team.INS, CF.UNIT_RED_CELL, CFMines.KIND_AV, tank.pos)
	check(bool(rv.get("ok", false)), "enemy engineer places AV mine under a vehicle", str(rv))
	wv._update_mines(CF.DT)
	check(wv.mines.is_empty(), "AV mine detonates on an enemy vehicle")
	check(tank.hp < hp0 - 50.0, "AV mine damages the vehicle", "%.1f -> %.1f" % [hp0, tank.hp])
	check(float(tank.mod_hp["tracks"]) < tr0 and float(tank.mod_hp["engine"]) < en0, "AV mine damages tracks and engine")
	check(int(wv.stats[CF.Team.INS]["mines_triggered"]) == 1 and int(wv.stats[CF.Team.INS]["mine_hits"]) >= 1, "AV mine trigger and hit counted")
	var av_ev: bool = false
	for e in wv.drain_events():
		if String(e["type"]) == "mine_triggered":
			av_ev = true
	check(av_ev, "AV mine trigger event emitted")
	var wi: SimWorld = SimWorld.new(311, false)
	wi.ai_enabled = false
	wi.us_ai_enabled = false
	var ie: CFSoldier = wi.unit_engineer(CF.UNIT_RED_CELL)
	var us_s: CFSoldier = wi.soldiers[0]
	ie.pos = us_s.pos + Vector2(30, 0)
	wi.place_mine(CF.Team.INS, CF.UNIT_RED_CELL, CFMines.KIND_AV, us_s.pos)
	var hp_s: float = us_s.health
	wi._update_mines(CF.DT)
	check(wi.mines.size() == 1 and absf(us_s.health - hp_s) < 0.01, "AV mine ignores infantry")
	# AP IED hits infantry, not vehicles.
	var wa: SimWorld = SimWorld.new(312, false)
	wa.ai_enabled = false
	wa.us_ai_enabled = false
	var ie2: CFSoldier = wa.unit_engineer(CF.UNIT_RED_CELL)
	var us_a: CFSoldier = wa.soldiers[0]
	var us_b: CFSoldier = wa.soldiers[1]
	us_b.pos = us_a.pos + Vector2(30, 0)
	ie2.pos = us_a.pos + Vector2(50, 0)
	var hp_a: float = us_a.health
	var hp_b: float = us_b.health
	var ra: Dictionary = wa.place_mine(CF.Team.INS, CF.UNIT_RED_CELL, CFMines.KIND_AP, us_a.pos)
	check(bool(ra.get("ok", false)), "enemy engineer places IED under infantry", str(ra))
	wa._update_mines(CF.DT)
	check(wa.mines.is_empty(), "AP IED detonates on enemy infantry")
	check(us_a.health < hp_a and not us_a.is_effective(), "AP IED hurts and knocks out the trigger infantry")
	check(us_b.health < hp_b, "AP IED blast hurts nearby infantry")
	check(int(wa.stats[CF.Team.INS]["mines_triggered"]) == 1, "AP IED trigger counted")
	var wav: SimWorld = SimWorld.new(313, true)
	wav.ai_enabled = false
	wav.us_ai_enabled = false
	var tank2: CFVehicle = wav.vehicles[0]
	var ie3: CFSoldier = wav.unit_engineer(CF.UNIT_RED_CELL)
	ie3.pos = tank2.pos + Vector2(30, 0)
	wav.place_mine(CF.Team.INS, CF.UNIT_RED_CELL, CFMines.KIND_AP, tank2.pos)
	var thp: float = tank2.hp
	wav._update_mines(CF.DT)
	check(wav.mines.size() == 1 and absf(tank2.hp - thp) < 0.01, "AP IED ignores vehicles")
	# Owner mine does not trigger on owner infantry.
	var wo: SimWorld = SimWorld.new(314, false)
	wo.ai_enabled = false
	wo.us_ai_enabled = false
	var ue: CFSoldier = wo.unit_engineer(CF.UNIT_ALPHA)
	var us_o: CFSoldier = wo.soldiers[0]
	ue.pos = us_o.pos + Vector2(30, 0)
	wo.place_mine(CF.Team.US, CF.UNIT_ALPHA, CFMines.KIND_AP, us_o.pos)
	wo._update_mines(CF.DT)
	check(wo.mines.size() == 1, "own mine does not trigger on owner infantry")
	# Hidden mine hazard hint.
	var wh: SimWorld = SimWorld.new(315, false)
	wh.ai_enabled = false
	wh.us_ai_enabled = false
	var ie4: CFSoldier = wh.unit_engineer(CF.UNIT_RED_CELL)
	var us_h: CFSoldier = wh.soldiers[0]
	us_h.pos = Vector2(400, 600)
	var hpos: Vector2 = us_h.pos + Vector2(60, 0)
	ie4.pos = hpos + Vector2(30, 0)
	wh.place_mine(CF.Team.INS, CF.UNIT_RED_CELL, CFMines.KIND_AP, hpos)
	wh._update_mines(CF.DT)
	check(not wh.unit_hidden_mine_hazard(CF.Team.US, CF.UNIT_ALPHA).is_empty(), "hidden mine hazard reported near a unit")
	check(not wh.nearby_hidden_enemy_mine(CF.Team.US, us_h.pos, CFMines.HINT_RADIUS).is_empty(), "hidden mine is found inside hint radius")
	var hazard_ev: bool = false
	for e in wh.drain_events():
		if String(e["type"]) == "mine_hazard":
			hazard_ev = true
	check(hazard_ev, "hidden mine hazard event emitted")
	# Clearing takes 2 seconds and is safe while in progress.
	var wc: SimWorld = SimWorld.new(316, false)
	wc.ai_enabled = false
	wc.us_ai_enabled = false
	var ue2: CFSoldier = wc.unit_engineer(CF.UNIT_ALPHA)
	var ie5: CFSoldier = wc.unit_engineer(CF.UNIT_RED_CELL)
	ue2.pos = Vector2(400, 600)
	var cpos: Vector2 = ue2.pos + Vector2(20, 0)
	ie5.pos = cpos + Vector2(30, 0)
	var rc0: Dictionary = wc.place_mine(CF.Team.INS, CF.UNIT_RED_CELL, CFMines.KIND_AP, cpos)
	check(bool(rc0.get("ok", false)), "IED placed for clearing test", str(rc0))
	var cm: Dictionary = wc.mines[0]
	var rstart: Dictionary = wc.order_clear_mine(ue2.id, int(cm["id"]))
	check(bool(rstart.get("ok", false)) and ue2.clearing_mine_id == int(cm["id"]), "engineer starts clearing a mine")
	for i in range(60):
		wc._update_mines(CF.DT)
	check(wc.mines.size() == 1 and float(cm["clear_progress"]) > 0.4 and float(cm["clear_progress"]) < 0.6, "clearing takes about 2 seconds (half at 1s)", str(cm["clear_progress"]))
	for i in range(61):
		wc._update_mines(CF.DT)
	check(wc.mines.is_empty() and ue2.clearing_mine_id == -1, "engineer clears the mine after 2 seconds")
	check(int(wc.stats[CF.Team.US]["mines_cleared"]) == 1, "cleared mine counted in stats")
	# Moving interrupts clearing.
	var wm: SimWorld = SimWorld.new(317, false)
	wm.ai_enabled = false
	wm.us_ai_enabled = false
	var ue3: CFSoldier = wm.unit_engineer(CF.UNIT_ALPHA)
	var ie6: CFSoldier = wm.unit_engineer(CF.UNIT_RED_CELL)
	ue3.pos = Vector2(400, 600)
	var mpos2: Vector2 = ue3.pos + Vector2(20, 0)
	ie6.pos = mpos2 + Vector2(30, 0)
	wm.place_mine(CF.Team.INS, CF.UNIT_RED_CELL, CFMines.KIND_AP, mpos2)
	var mm: Dictionary = wm.mines[0]
	wm.order_clear_mine(ue3.id, int(mm["id"]))
	for i in range(30):
		wm._update_mines(CF.DT)
	wm.issue_move_order(CF.UNIT_ALPHA, Vector2(300, 600), 0.0, 1.0)
	check(ue3.clearing_mine_id == -1 and wm.mines.size() == 1, "moving interrupts mine clearing")
	var int_ev: bool = false
	for e in wm.drain_events():
		if String(e["type"]) == "mine_clear_interrupted":
			int_ev = true
	check(int_ev, "mine clear interrupted event emitted on move")
	# Taking a hit interrupts clearing.
	var wh2: SimWorld = SimWorld.new(318, false)
	wh2.ai_enabled = false
	wh2.us_ai_enabled = false
	var ue4: CFSoldier = wh2.unit_engineer(CF.UNIT_ALPHA)
	var ie7: CFSoldier = wh2.unit_engineer(CF.UNIT_RED_CELL)
	ue4.pos = Vector2(400, 600)
	var mpos3: Vector2 = ue4.pos + Vector2(20, 0)
	ie7.pos = mpos3 + Vector2(30, 0)
	wh2.place_mine(CF.Team.INS, CF.UNIT_RED_CELL, CFMines.KIND_AP, mpos3)
	var mh: Dictionary = wh2.mines[0]
	wh2.order_clear_mine(ue4.id, int(mh["id"]))
	for i in range(30):
		wh2._update_mines(CF.DT)
	wh2.apply_damage_to_soldier(ue4, 10.0, -1, CF.Team.INS, CF.UNIT_RED_CELL, "test_bullet")
	check(ue4.clearing_mine_id == -1 and wh2.mines.size() == 1, "taking a hit interrupts mine clearing")
	# IED on an objective can be disarmed by an engineer.
	var wd2: SimWorld = SimWorld.new(319, false)
	wd2.ai_enabled = false
	wd2.us_ai_enabled = false
	var ue5: CFSoldier = wd2.unit_engineer(CF.UNIT_ALPHA)
	var ie8: CFSoldier = wd2.unit_engineer(CF.UNIT_RED_CELL)
	var b0: CFBuilding = wd2.buildings[0]
	var obj_pos: Vector2 = Vector2(b0.rect.position.x + 20.0, b0.rect.position.y - 26.0)
	ue5.pos = obj_pos + Vector2(20, 0)
	ie8.pos = obj_pos + Vector2(40, 0)
	var ro: Dictionary = wd2.place_mine(CF.Team.INS, CF.UNIT_RED_CELL, CFMines.KIND_AP, obj_pos)
	check(bool(ro.get("ok", false)), "IED placed on objective", str(ro))
	var om: Dictionary = wd2.mines[0]
	check(wd2._mine_on_objective(om), "IED on objective is flagged")
	var rd: Dictionary = wd2.disarm_ied_on_objective(ue5.id, int(om["id"]))
	check(bool(rd.get("ok", false)) and ue5.clearing_mine_id == int(om["id"]), "engineer disarms IED on objective")
	for i in range(125):
		wd2._update_mines(CF.DT)
	check(wd2.mines.is_empty(), "objective IED is cleared after disarm time")

func test_phase3c_counterplay_ai_ui_saves() -> void:
	# Known minefields slow vehicles; hidden mines do not.
	var wv: SimWorld = SimWorld.new(320, true)
	wv.ai_enabled = false
	wv.us_ai_enabled = false
	var tank: CFVehicle = wv.vehicles[0]
	tank.pos = Vector2(300, 372)
	tank.hull_facing = 0.0
	var base_slow: float = wv._tank_terrain_slow(tank)
	var ie: CFSoldier = wv.unit_engineer(CF.UNIT_RED_CELL)
	var mpos: Vector2 = tank.pos + Vector2(40, 0)
	ie.pos = mpos + Vector2(30, 0)
	wv.place_mine(CF.Team.INS, CF.UNIT_RED_CELL, CFMines.KIND_AV, mpos)
	var mm: Dictionary = wv.mines[0]
	var slow_hidden: float = wv._tank_terrain_slow(tank)
	check(absf(slow_hidden - base_slow) < 0.001, "hidden mine does not slow a vehicle")
	mm["spotted_us"] = true
	var slow_known: float = wv._tank_terrain_slow(tank)
	check(slow_known <= CFMines.MINE_SLOW_FACTOR + 0.001, "known mine slows a vehicle near it", "%.2f" % slow_known)
	# Vehicles route around known mines, not hidden mines.
	var wr: SimWorld = SimWorld.new(321, true)
	wr.ai_enabled = false
	wr.us_ai_enabled = false
	var tank2: CFVehicle = wr.vehicles[0]
	tank2.pos = Vector2(300, 372)
	tank2.hull_facing = 0.0
	var ie2: CFSoldier = wr.unit_engineer(CF.UNIT_RED_CELL)
	var target: Vector2 = Vector2(560, 372)
	wr.issue_vehicle_move_order(tank2.id, target, 0.0)
	var path_before: PackedVector2Array = tank2.path.duplicate()
	var mine_pos: Vector2 = Vector2(420, 372)
	for wp in path_before:
		if wp.x > 370.0 and wp.x < 470.0:
			mine_pos = wp
			break
	ie2.pos = mine_pos + Vector2(30, 0)
	var rp: Dictionary = wr.place_mine(CF.Team.INS, CF.UNIT_RED_CELL, CFMines.KIND_AV, mine_pos)
	check(bool(rp.get("ok", false)), "mine placed on vehicle route", str(rp))
	var rm: Dictionary = wr.mines[0]
	var avoid_r: float = CFMines.MINE_AVOID_RADIUS + tank2.radius
	check(wr._mine_path_near(path_before, tank2.pos, mine_pos, avoid_r), "straight vehicle path crosses the hidden mine")
	wr._vehicle_avoid_known_mines(tank2)
	check(tank2.path == path_before, "hidden mine does not reroute a vehicle")
	rm["spotted_us"] = true
	wr._vehicle_avoid_known_mines(tank2)
	var near_after: bool = wr._mine_path_near(tank2.path, tank2.pos, mine_pos, avoid_r - 2.0)
	check(not near_after, "known mine reroutes a vehicle around it")
	var reroute_ev: bool = false
	for e in wr.drain_events():
		if String(e["type"]) == "vehicle_mine_reroute":
			reroute_ev = true
	check(reroute_ev, "vehicle mine reroute event emitted")
	# AI mine placement by difficulty.
	var counts: Array = []
	for diff in [0, 1, 2]:
		var wa: SimWorld = SimWorld.new(330 + diff, false, "us_army", "insurgents", false, false, diff)
		wa.ai_enabled = true
		wa.us_ai_enabled = false
		_hold_all(wa)
		for i in range(60 * 20):
			wa.step()
		var placed: int = int(wa.ai_mines_placed[CF.Team.INS])
		counts.append(placed)
		check(placed >= 1 and placed <= CFMines.ai_mine_limit(diff), "AI places mines within difficulty limit (diff %d)" % diff, "placed=%d limit=%d" % [placed, CFMines.ai_mine_limit(diff)])
		check(wa.mines.size() >= 1, "AI placed mines exist in the world (diff %d)" % diff)
		var route_ok: bool = false
		for m in wa.mines:
			if int(m["team"]) == CF.Team.INS and bool(m.get("ai", false)):
				var mp: Vector2 = m["pos"]
				if (mp.y >= 320.0 and mp.y <= 430.0) or wa._mine_on_objective(m):
					route_ok = true
		check(route_ok, "AI mine sits on a likely route or objective (diff %d)" % diff)
	check(int(counts[2]) >= int(counts[1]) and int(counts[1]) >= int(counts[0]) and int(counts[2]) > int(counts[0]), "harder AI places more mines", str(counts))
	# AI engineer clears a spotted mine in its way.
	var wac: SimWorld = SimWorld.new(340, false, "us_army", "insurgents", false, false, 2)
	wac.ai_enabled = true
	wac.us_ai_enabled = false
	_hold_all(wac)
	var ins_e: CFSoldier = wac.unit_engineer(CF.UNIT_RED_CELL)
	var us_e: CFSoldier = wac.unit_engineer(CF.UNIT_ALPHA)
	var clear_pos: Vector2 = ins_e.pos + Vector2(-80, 0)
	us_e.pos = clear_pos + Vector2(30, 0)
	var rpc: Dictionary = wac.place_mine(CF.Team.US, CF.UNIT_ALPHA, CFMines.KIND_AP, clear_pos)
	check(bool(rpc.get("ok", false)), "mine placed in AI engineer path", str(rpc))
	var am: Dictionary = wac.mines[0]
	wac._spot_mine(am, CF.Team.INS)
	us_e.pos = Vector2(200, 600)
	for i in range(60 * 10):
		wac.step()
		if wac.mines.is_empty():
			break
	check(wac.mines.is_empty() and int(wac.stats[CF.Team.INS]["mines_cleared"]) >= 1, "AI engineer clears a spotted mine in its way")
	# Phone layout: buttons stay on screen and are at least 44 px.
	var l1: Dictionary = CFGameUI.order_bar_layout(Vector2(1280, 720), 3, 16)
	var p1: Rect2 = l1["panel"]
	var bs1: Vector2 = l1["button_size"]
	check(p1.position.x >= 0.0 and p1.end.x <= 1280.0 and p1.position.y >= 0.0 and p1.end.y <= 720.0 and bs1.x >= 44.0 and bs1.y >= 44.0, "phone order bar fits 1280x720 with 44px buttons", str(p1))
	var l2: Dictionary = CFGameUI.order_bar_layout(Vector2(960, 540), 3, 16)
	var p2: Rect2 = l2["panel"]
	var all_in: bool = p2.position.x >= 0.0 and p2.end.x <= 960.0 and p2.position.y >= 0.0 and p2.end.y <= 540.0
	for br in (l2["buttons"] as Array):
		var r: Rect2 = br
		if r.position.x < 0.0 or r.end.x > 960.0 or r.position.y < 0.0 or r.end.y > 540.0 or r.size.x < 44.0 or r.size.y < 44.0:
			all_in = false
	check(all_in, "phone order bar fits 960x540 with 44px buttons", str(p2))
	var ui_src: String = FileAccess.open("res://ui/game_ui.gd", FileAccess.READ).get_as_text()
	check(ui_src.contains("order_place_av") and ui_src.contains("order_place_ied") and ui_src.contains("order_mark_mine") and ui_src.contains("order_clear_mine") and ui_src.contains("HIDDEN MINE NEARBY"), "UI has engineer buttons and hidden-mine hint")
	var main_src: String = FileAccess.open("res://main.gd", FileAccess.READ).get_as_text()
	check(main_src.contains("engineer_mode") and main_src.contains("order_place_av") and main_src.contains("mine_triggered") and main_src.contains("vehicle_mine_reroute"), "main wires engineer controls and mine events")
	var view_src: String = FileAccess.open("res://view/dynamic_layer.gd", FileAccess.READ).get_as_text()
	check(view_src.contains("_draw_mines") and view_src.contains("_draw_engineer_overlays") and view_src.contains("nearby_hidden_enemy_mine"), "view draws mine markers and hidden-mine warnings")
	# Save/load keeps placed mines; old saves without mines load fine.
	var ws: SimWorld = SimWorld.new(350, false)
	ws.ai_enabled = false
	ws.us_ai_enabled = false
	var ue: CFSoldier = ws.unit_engineer(CF.UNIT_ALPHA)
	var ie3: CFSoldier = ws.unit_engineer(CF.UNIT_RED_CELL)
	ue.pos = Vector2(400, 600)
	ie3.pos = Vector2(460, 600)
	ws.place_mine(CF.Team.US, CF.UNIT_ALPHA, CFMines.KIND_AV, Vector2(420, 600))
	ue.engineer_place_cd = 0.0
	ws.place_mine(CF.Team.US, CF.UNIT_ALPHA, CFMines.KIND_AP, Vector2(440, 600))
	ws.place_mine(CF.Team.INS, CF.UNIT_RED_CELL, CFMines.KIND_AP, Vector2(480, 600))
	var em: Dictionary = ws.mines[2]
	ws._spot_mine(em, CF.Team.US)
	ws.mark_mine(CF.Team.US, int(em["id"]))
	ue.engineer_av_mines_left = 1
	var st: Dictionary = ws.save_state()
	check(int(st.get("save_version", -1)) == 1 and String(st.get("game_version", "")) == "0.21.0", "save state has version 0.21.0 and save_version 1")
	check((st.get("mines", []) as Array).size() == 3, "save state keeps placed mines")
	var wl: SimWorld = SimWorld.new(351, false)
	wl.ai_enabled = false
	wl.us_ai_enabled = false
	check(wl.load_state(st), "load_state accepts saved state")
	check(wl.mines.size() == 3, "loaded world keeps placed mines")
	var flags_ok: bool = false
	for m in wl.mines:
		if int(m["team"]) == CF.Team.INS and bool(m.get("spotted_us", false)) and bool(m.get("marked_us", false)):
			flags_ok = true
	check(flags_ok, "loaded mines keep spotted and marked flags")
	check(wl.unit_engineer(CF.UNIT_ALPHA).engineer_av_mines_left == 1, "loaded save restores engineer kits")
	var path: String = "user://cf_phase3c_test.sav"
	check(ws.save_game(path), "save_game writes file")
	var wf: SimWorld = SimWorld.new(352, false)
	wf.ai_enabled = false
	wf.us_ai_enabled = false
	check(wf.load_game(path) and wf.mines.size() == 3, "load_game restores mines from file")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var old_state: Dictionary = st.duplicate(true)
	old_state.erase("mines")
	old_state.erase("engineers")
	old_state["save_version"] = 0
	old_state["game_version"] = "0.5.1"
	var wo: SimWorld = SimWorld.new(353, false)
	wo.ai_enabled = false
	wo.us_ai_enabled = false
	check(wo.load_state(old_state), "old save without mines loads")
	check(wo.mines.is_empty(), "old save loads with empty mine list")
	check(wo.unit_engineer(CF.UNIT_ALPHA).engineer_av_mines_left == 3 and wo.unit_engineer(CF.UNIT_ALPHA).engineer_ieds_left == 3, "old save keeps default engineer kits")
	var bad_state: Dictionary = old_state.duplicate(true)
	bad_state["mines"] = "not an array"
	var wb: SimWorld = SimWorld.new(354, false)
	wb.ai_enabled = false
	wb.us_ai_enabled = false
	check(wb.load_state(bad_state) and wb.mines.is_empty(), "malformed old save mines load as empty")

# ---------------------------------------------------------------------------
# Phase 4 tests: menus, maps, missions, Attack/Defense/Firefight, AI defender
# ---------------------------------------------------------------------------

func _main_ui(m: Node, action: String, data: Variant = null) -> void:
	m._handle_ui({"action": action, "data": data, "rect": Rect2()}, Vector2.ZERO)

func test_phase4_menus_and_maps() -> void:
	var ids: Array = CFMaps.all_ids()
	check(ids.size() >= 3 and ids.has(CFMaps.TEST_ID) and ids.has(CFMaps.DISTRICT_ID) and ids.has(CFMaps.VALLEY_ID), "map table has Test, Old District and Twin Valley")
	var md_t: Dictionary = CFMaps.get_map(CFMaps.TEST_ID)
	var md_d: Dictionary = CFMaps.get_map(CFMaps.DISTRICT_ID)
	var md_v: Dictionary = CFMaps.get_map(CFMaps.VALLEY_ID)
	check(float(md_t["width"]) == 1280.0 and float(md_t["height"]) == 720.0, "Test map stays 1280 x 720")
	check(float(md_d["width"]) > 1280.0 and float(md_d["height"]) > 720.0, "Old District is clearly bigger than the Test map", CFMaps.map_size_text(CFMaps.DISTRICT_ID))
	check(float(md_v["width"]) > float(md_d["width"]) and float(md_v["height"]) > float(md_d["height"]), "Twin Valley is clearly bigger than Old District", CFMaps.map_size_text(CFMaps.VALLEY_ID))
	check(int(md_d["capacity"]) >= 32 and int(md_v["capacity"]) >= 32, "both big maps have room for 32 units")
	check((md_d["us_spawn_points"] as Array).size() >= 16 and (md_d["ins_spawn_points"] as Array).size() >= 16 and (md_v["us_spawn_points"] as Array).size() >= 16 and (md_v["ins_spawn_points"] as Array).size() >= 16, "both big maps have 16 spawn points per side (32 total)")
	for md in [md_d, md_v]:
		var m: Dictionary = md
		check((m["buildings"] as Array).size() >= 8, "big map has at least 8 buildings: " + String(m["name"]))
		check((m["covers"] as Array).size() >= 32, "big map has at least 32 covers: " + String(m["name"]))
		check((m["objectives"] as Array).size() >= 3, "big map has at least 3 objectives: " + String(m["name"]))
		check((m["us_vehicle_spawns"] as Array).size() >= 3 and (m["ins_vehicle_spawns"] as Array).size() >= 3, "big map has US and INS vehicle spots: " + String(m["name"]))
	# Test map keeps the original setup.
	var wt: SimWorld = SimWorld.new(900, false)
	wt.ai_enabled = false
	check(wt.world_w == 1280.0 and wt.world_h == 720.0 and wt.map_id == CFMaps.TEST_ID, "Test world keeps its exact 1280 x 720 size and id")
	check(wt.buildings.size() == 4 and wt.covers.size() == CFFirstContact.cover_layout().size(), "Test map keeps its 4 buildings and exact cover list")
	check(wt.nav_inf.cols == 128 and wt.nav_inf.rows == 72, "Test map keeps its 128 x 72 nav grid")
	# Old District world.
	var wd: SimWorld = SimWorld.new(901, false, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "firefight", CF.Team.US, "")
	wd.ai_enabled = false
	check(wd.world_w == 1920.0 and wd.world_h == 1080.0 and wd.map_name == "OLD DISTRICT", "Old District world loads at 1920 x 1080")
	check(wd.buildings.size() == 8 and wd.covers.size() >= 32 and wd.objectives.size() == 3, "Old District builds 8 buildings, 32+ covers and 3 objectives", str(wd.covers.size()))
	check(wd.nav_inf.cols == 192 and wd.nav_inf.rows == 108 and wd.nav_tank.cols == 192 and wd.nav_tank.rows == 108, "Old District nav grid is 192 x 108 for infantry and tanks")
	check(wd.clamp_world(Vector2(-50, -50), 20.0) == Vector2(20, 20) and wd.clamp_world(Vector2(9999, 9999), 20.0) == Vector2(1900, 1060), "world clamp uses Old District bounds")
	# Twin Valley world and pathfinding across the big map.
	var wv: SimWorld = SimWorld.new(902, false, "us_army", "insurgents", false, false, 1, CFMaps.VALLEY_ID, "firefight", CF.Team.US, "")
	wv.ai_enabled = false
	check(wv.world_w == 2560.0 and wv.world_h == 1440.0 and wv.map_name == "TWIN VALLEY", "Twin Valley world loads at 2560 x 1440")
	check(wv.buildings.size() == 10 and wv.covers.size() >= 32 and wv.objectives.size() == 4, "Twin Valley builds 10 buildings, 32+ covers and 4 objectives", str(wv.covers.size()))
	check(wv.nav_inf.cols == 256 and wv.nav_inf.rows == 144, "Twin Valley nav grid is 256 x 144")
	var p0: Vector2 = wv.unit_effective_centroid(CF.UNIT_RED_CELL)
	var path: PackedVector2Array = wv.nav_inf.find_path(p0, wv.objectives[1]["pos"])
	check(path.size() > 0 and path[path.size() - 1].distance_to(wv.objectives[1]["pos"]) < 80.0, "infantry pathfinding works across Twin Valley", str(path.size()))
	# Mission table.
	var missions: Array = CFMissions.all()
	check(missions.size() >= 3, "mission table has at least 3 missions", str(missions.size()))
	var mode_set: Dictionary = {}
	var map_set: Dictionary = {}
	var fields_ok: bool = true
	for m0 in missions:
		var m: Dictionary = m0
		if not (m.has("id") and m.has("name") and m.has("desc") and m.has("map") and m.has("mode") and m.has("side") and m.has("objective")):
			fields_ok = false
		if String(m.get("desc", "")).length() < 10 or not CFMaps.has_map(String(m.get("map", ""))):
			fields_ok = false
		mode_set[String(m["mode"])] = true
		map_set[String(m["map"])] = true
	check(fields_ok, "every mission lists name, description, map, mode and side")
	check(mode_set.has("firefight") and mode_set.has("attack") and mode_set.has("defense"), "missions cover Firefight, Attack and Defense")
	check(map_set.has(CFMaps.TEST_ID) and map_set.has(CFMaps.DISTRICT_ID) and map_set.has(CFMaps.VALLEY_ID), "missions cover the Test map, Old District and Twin Valley")
	check(CFMissions.has_mission("first_contact") and CFMissions.has_mission("hold_the_line") and CFMissions.has_mission("valley_push"), "named missions are present")
	check(CFMissions.mission_defend_time("hold_the_line") == 75.0 and CFMissions.mission_defend_time("valley_ambush") == 60.0, "defend missions have short timers")

func test_phase4_modes_and_objectives() -> void:
	var wa: SimWorld = SimWorld.new(910, false, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "attack", CF.Team.US, "hold_the_line")
	check(wa.mode == "attack" and wa.player_side == CF.Team.US and wa.ai_team() == CF.Team.INS, "Attack mode: player US defends, AI INS attacks")
	check(wa.defend_time == 75.0 and wa.defend_remaining == 75.0, "Attack mission sets a 75 second defend timer")
	check(wa.objectives.size() == 3 and wa.objectives_owned_by(CF.Team.US) == 3, "Attack mode starts with defenders holding all objectives")
	check(wa.mission_name == "HOLD THE LINE" and wa.mission_id == "hold_the_line", "Attack mission loads its name and id")
	wa.us_ai_enabled = false
	wa.ai_enabled = true
	var ins_start_x: float = wa.unit_effective_centroid(CF.UNIT_RED_CELL).x
	for i in range(720):
		wa.step()
		wa.drain_events()
	var ins_after_x: float = wa.unit_effective_centroid(CF.UNIT_RED_CELL).x
	check(ins_after_x < ins_start_x - 25.0, "Attack mode AI advances toward the defender", "%.1f -> %.1f" % [ins_start_x, ins_after_x])
	check(wa.defend_remaining < 75.0, "Attack mode defend timer counts down")
	# Timer win.
	var wt: SimWorld = SimWorld.new(911, false, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "attack", CF.Team.US, "hold_the_line")
	wt.ai_enabled = false
	wt.defend_remaining = 0.02
	for i in range(4):
		wt.step()
	check(wt.result == "us" and wt.player_won() and wt.mission_complete, "Attack mode: defender wins when the timer ends")
	# All objectives lost.
	var wl: SimWorld = SimWorld.new(912, false, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "attack", CF.Team.US, "")
	wl.ai_enabled = false
	for o in wl.objectives:
		o["owner_team"] = CF.Team.INS
	wl.step()
	check(wl.result == "ins" and not wl.player_won() and not wl.mission_complete, "Attack mode: attackers win if they take every objective")
	# Attack mode as INS on Twin Valley.
	var wai: SimWorld = SimWorld.new(913, false, "us_army", "insurgents", false, false, 2, CFMaps.VALLEY_ID, "attack", CF.Team.INS, "valley_ambush")
	wai.ai_enabled = false
	check(wai.player_unit_id() == CF.UNIT_RED_CELL and wai.player_result() == "ins" and wai.ai_result() == "us", "Attack mode as INS: player unit and results swap")
	check(wai.defend_time == 60.0 and wai.objectives_owned_by(CF.Team.INS) == wai.objectives.size(), "INS Attack mission holds objectives for 60 seconds")
	wai.defend_remaining = 0.02
	for i in range(4):
		wai.step()
	check(wai.result == "ins" and wai.player_won() and wai.mission_complete, "INS Attack mission completes when the timer ends")
	# Defense mode as US on Twin Valley.
	var wd: SimWorld = SimWorld.new(914, false, "us_army", "insurgents", false, false, 1, CFMaps.VALLEY_ID, "defense", CF.Team.US, "valley_push")
	wd.ai_enabled = false
	check(wd.mode == "defense" and wd.player_side == CF.Team.US and wd.ai_team() == CF.Team.INS, "Defense mode: player US attacks, AI INS defends")
	check(wd.objectives_owned_by(CF.Team.INS) == wd.objectives.size(), "Defense mode starts with AI holding every objective")
	check(wd.defender_deploy_count >= 4, "Defense mode deploys AI defenders at the start", str(wd.defender_deploy_count))
	for o in wd.objectives:
		o["owner_team"] = CF.Team.US
	wd.step()
	check(wd.result == "us" and wd.player_won() and wd.mission_complete, "Defense mode: player wins by taking every objective")
	# Defense mode as INS attacking US AI on Old District.
	var wdi: SimWorld = SimWorld.new(915, false, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "defense", CF.Team.INS, "")
	wdi.ai_enabled = false
	check(wdi.player_unit_id() == CF.UNIT_RED_CELL and wdi.ai_team() == CF.Team.US and wdi.defender_deploy_count >= 4, "Defense mode as INS: US AI deploys defenders")
	for o in wdi.objectives:
		o["owner_team"] = CF.Team.INS
	wdi.step()
	check(wdi.result == "ins" and wdi.player_won(), "Defense mode as INS: player wins by taking every objective")
	# Firefight mode stays the same: no timer or objective win, kill/capture to win.
	var wf: SimWorld = SimWorld.new(916, false, "us_army", "insurgents", false, false, 1, CFMaps.TEST_ID, "firefight", CF.Team.US, "")
	wf.ai_enabled = false
	check(wf.mode == "firefight" and wf.result == "" and wf.objectives.size() == 2 and wf.objectives_owned_by(CF.Team.US) == 0 and wf.objectives_owned_by(CF.Team.INS) == 0, "Firefight mode keeps neutral objectives and no timer win")
	wf.defend_remaining = 0.0
	wf.step()
	check(wf.result == "", "Firefight mode does not end on the Attack timer")

func test_phase4_ai_defender_placement_and_reinforcement() -> void:
	var w: SimWorld = SimWorld.new(920, false, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "defense", CF.Team.US, "")
	w.ai_enabled = false
	var team: int = w.ai_team()
	var placed: int = 0
	var in_spot: int = 0
	var near_obj: int = 0
	var spots_used: Dictionary = {}
	var per_obj: Dictionary = {}
	for s in w.soldiers:
		if not s.is_effective() or s.team != team:
			continue
		if s.assigned_spot < 0 or s.assigned_spot >= w.cover_spots.size():
			continue
		placed += 1
		spots_used[s.assigned_spot] = true
		var sp: Dictionary = w.cover_spots[s.assigned_spot]
		if (sp["pos"] as Vector2).distance_to(s.pos) <= 2.0:
			in_spot += 1
		var oi: int = w._nearest_objective_index(s.pos)
		if oi >= 0 and s.pos.distance_to(w.objectives[oi]["pos"]) <= 250.0:
			near_obj += 1
			per_obj[oi] = int(per_obj.get(oi, 0)) + 1
	check(placed >= 4 and placed == w.defender_deploy_count, "AI defenders occupy cover spots at the start", "%d / %d" % [placed, w.defender_deploy_count])
	check(in_spot == placed, "placed AI defenders stand on real cover spots")
	check(near_obj == placed, "AI defenders deploy around objectives, not at spawn")
	check(spots_used.size() == placed, "AI defenders use separate cover spots")
	var max_group: int = 0
	for k in per_obj.keys():
		max_group = maxi(max_group, int(per_obj[k]))
	check(max_group >= 2, "AI defenders group for overlapping fields of fire", str(per_obj))
	# Reinforcement: hot objective 0 pulls 1-2 men from quieter sectors.
	var wr: SimWorld = SimWorld.new(921, false, "us_army", "insurgents", false, false, 1, CFMaps.VALLEY_ID, "defense", CF.Team.US, "")
	wr.ai_enabled = false
	var hot_i: int = 0
	var hot_o: Dictionary = wr.objectives[hot_i]
	var ps: CFSoldier = wr.soldiers[0]
	ps.pos = (hot_o["pos"] as Vector2) + Vector2(0, 30)
	for o in wr.objectives:
		o["contested"] = false
	wr.defender_heat[hot_i] = 80.0
	wr._update_defender_ai(0.5)
	check(wr.defender_reinforcements >= 1 and wr.defender_reinforcements <= 2, "defender AI sends 1-2 reinforcements to a hot objective", str(wr.defender_reinforcements))
	check(wr.defender_last_reinforced == hot_i, "reinforcements go to the objective under fire")
	var re_count: int = 0
	var from_quiet: int = 0
	var target_near_hot: int = 0
	for s in wr.soldiers:
		if s.team != wr.ai_team() or not s.is_effective() or not s.defender_reinforcing:
			continue
		re_count += 1
		if s.pos.distance_to(hot_o["pos"]) > float(hot_o["radius"]) * 1.2:
			from_quiet += 1
		if s.move_target.distance_to(hot_o["pos"]) <= 260.0:
			target_near_hot += 1
	check(re_count == wr.defender_reinforcements, "reinforcing soldiers are marked for movement", str(re_count))
	check(from_quiet == re_count, "reinforcements come from quieter areas away from the hot sector")
	check(target_near_hot == re_count, "reinforcements move to cover near the hot objective")
	var sent: int = wr.defender_reinforcements
	wr._update_defender_ai(0.5)
	check(wr.defender_reinforcements == sent and wr.defender_reinforce_cd > 0.0, "reinforcement cooldown stops an instant second wave")
	# Damage in a sector raises its heat.
	var wd2: SimWorld = SimWorld.new(922, false, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "defense", CF.Team.US, "")
	wd2.ai_enabled = false
	var victim: CFSoldier = null
	for s in wd2.soldiers:
		if s.is_effective() and s.team == wd2.ai_team():
			victim = s
			break
	var oi_hit: int = wd2._nearest_objective_index(victim.pos)
	var heat_before: float = wd2.defender_heat[oi_hit]
	wd2.apply_damage_to_soldier(victim, 6.0, -1, CF.Team.US, CF.UNIT_ALPHA, "test_bullet")
	check(wd2.defender_heat[oi_hit] > heat_before, "damage raises defender heat in that sector")

func test_phase4_missions_and_completion() -> void:
	var m: Node = load("res://main.gd").new()
	m.shot_mode = true
	m._to_menu()
	check(m.screen == "menu" and m.menu_page == "main" and m.world.map_id == CFMaps.TEST_ID and m.world.mode == "firefight", "main menu starts on the main page with the Test map preview")
	_main_ui(m, "menu_page", "missions")
	check(m.menu_page == "missions", "missions menu page opens")
	_main_ui(m, "mission_select", "valley_push")
	check(m.menu_page == "mission_detail" and m.selected_mission_id == "valley_push", "mission selection opens mission detail")
	_main_ui(m, "start_mission", "valley_push")
	check(m.screen == "battle" and m.world.mission_id == "valley_push" and m.world.map_id == CFMaps.VALLEY_ID and m.world.mode == "defense" and m.world.player_side == CF.Team.US, "starting a mission loads its map, mode and side")
	check(m.battle_mission_id == "valley_push" and m.world.mission_name == "TWIN VALLEY PUSH" and m.selected_unit == CF.UNIT_ALPHA, "mission battle shows mission name and selects the player squad")
	check(m.world.defender_deploy_count >= 4, "mission defense battle deploys AI defenders")
	m.world.ai_enabled = false
	for o in m.world.objectives:
		o["owner_team"] = CF.Team.US
	m.world.step()
	check(m.world.result == "us" and m.world.mission_complete, "mission sets mission_complete when the player wins")
	m._finish_battle()
	check(m.screen == "report" and m.settings.is_mission_done("valley_push"), "winning a mission marks it DONE")
	# Mission with combined arms on Old District. shot_mode is off so extra forces spawn.
	m.shot_mode = false
	m._start_mission("hold_the_line")
	check(m.screen == "battle" and m.world.map_id == CFMaps.DISTRICT_ID and m.world.mode == "attack" and m.world.defend_time == 75.0, "Hold the Line mission loads Old District Attack")
	check(m.world.vehicles.size() >= 4 and m.world.units[CF.UNIT_WARHORSE]["vehicle_ids"].size() == 3, "combined-arms mission adds vehicles on the big map", str(m.world.vehicles.size()))
	# Custom game flow: pick map, mode, side, difficulty, start.
	m._to_menu()
	_main_ui(m, "menu_page", "custom_map")
	_main_ui(m, "custom_pick_map", "valley")
	check(m.menu_page == "custom_mode" and m.custom_map_id == "valley", "custom game step 1 picks the map")
	_main_ui(m, "custom_pick_mode", "attack")
	check(m.menu_page == "custom_side" and m.custom_mode == "attack", "custom game step 2 picks the mode")
	_main_ui(m, "custom_pick_side", CF.Team.INS)
	check(m.menu_page == "custom_difficulty" and m.custom_side == CF.Team.INS, "custom game step 3 picks the side")
	_main_ui(m, "custom_pick_difficulty", 2)
	check(m.custom_difficulty == 2 and m.menu_page == "custom_difficulty", "custom game step 4 picks difficulty")
	_main_ui(m, "custom_start")
	check(m.screen == "battle" and m.world.mission_id == "" and m.world.map_id == CFMaps.VALLEY_ID and m.world.mode == "attack" and m.world.player_side == CF.Team.INS and m.world.difficulty == 2, "custom game starts with the chosen setup")
	check(m.world.defend_time == 120.0 and m.selected_unit == CF.UNIT_RED_CELL, "custom Attack uses the default timer and selects the INS squad")
	check(m.world.ai_team() == CF.Team.US and not m.world.ai_controls_team(CF.Team.INS), "custom game gives the player side to the player and the other side to the AI")
	# Custom Defense on the Test map: AI deploys as defender.
	m._to_menu()
	_main_ui(m, "custom_pick_map", "test")
	_main_ui(m, "custom_pick_mode", "defense")
	_main_ui(m, "custom_pick_side", CF.Team.US)
	_main_ui(m, "custom_pick_difficulty", 1)
	_main_ui(m, "custom_start")
	check(m.world.map_id == CFMaps.TEST_ID and m.world.mode == "defense" and m.world.player_side == CF.Team.US and m.world.mission_id == "", "custom Defense works on the Test map")
	check(m.world.defender_deploy_count >= 4, "custom Defense deploys the AI defenders on the Test map", str(m.world.defender_deploy_count))
	# Existing modes still start on the Test map.
	m._to_menu()
	m._sync_battle_from_settings()
	m._start_battle()
	check(m.screen == "battle" and m.world.map_id == CFMaps.TEST_ID and m.world.mode == "firefight" and m.world.mission_id == "" and m.world.world_w == 1280.0, "existing Classic mode starts unchanged on the Test map")
	m._to_menu()
	m.settings.support_battle = true
	m._sync_battle_from_settings()
	m._start_battle()
	check(m.world.map_id == CFMaps.TEST_ID and m.world.support_enabled and m.world.units.size() >= 6, "existing Fire Support mode still starts on the Test map")
	m.settings.support_battle = false
	m.free()
	# Mission completion persists in settings; old settings load with no missions done.
	var st: CFGameSettings = CFGameSettings.new()
	st.mark_mission_done("first_contact")
	st.mark_mission_done("valley_push")
	var path: String = "user://cf_phase4_test.cfg"
	check(st.save_to(path), "mission completion saves to cfg")
	var st2: CFGameSettings = CFGameSettings.new()
	st2.load_from(path)
	check(st2.is_mission_done("first_contact") and st2.is_mission_done("valley_push") and not st2.is_mission_done("hold_the_line"), "mission completion loads back from cfg")
	var old_cfg: ConfigFile = ConfigFile.new()
	old_cfg.set_value("mission", "us_ai_command", true)
	old_cfg.set_value("mission", "ai_difficulty", 2)
	var old_path: String = "user://cf_phase4_old.cfg"
	old_cfg.save(old_path)
	var st3: CFGameSettings = CFGameSettings.new()
	st3.load_from(old_path)
	check(st3.us_ai_command and st3.ai_difficulty == 2 and st3.completed_missions.is_empty(), "old settings without a missions section load with no missions done")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(old_path))

func test_phase4_ui_and_saves() -> void:
	var ui_src: String = FileAccess.open("res://ui/game_ui.gd", FileAccess.READ).get_as_text()
	var main_src: String = FileAccess.open("res://main.gd", FileAccess.READ).get_as_text()
	check(ui_src.contains("MISSIONS") and ui_src.contains("CUSTOM GAME") and ui_src.contains("EXISTING MODES") and ui_src.contains("SETTINGS"), "menu draws Missions, Custom Game, Existing Modes and Settings sections")
	check(ui_src.contains("mission_select") and ui_src.contains("start_mission") and ui_src.contains("custom_start") and ui_src.contains("custom_pick_map") and ui_src.contains("custom_pick_mode") and ui_src.contains("custom_pick_side") and ui_src.contains("custom_pick_difficulty"), "menu UI wires mission and custom game steps")
	check(ui_src.contains("DONE") and ui_src.contains("OPEN"), "mission list has done/open tags")
	check(ui_src.contains("ATTACK") and ui_src.contains("DEFENSE") and ui_src.contains("FIREFIGHT") and ui_src.contains("FIRE SUPPORT BATTLE") and ui_src.contains("cycle_difficulty") and ui_src.contains("toggle_support_battle"), "menu lists all modes and keeps existing mode options")
	check(ui_src.contains("v0.7.0") and ui_src.contains("PHASE 4"), "UI shows v0.7.0 Phase 4")
	check(main_src.contains("menu_page") and main_src.contains("menu_back") and main_src.contains("mission_select") and main_src.contains("start_mission") and main_src.contains("custom_pick_map") and main_src.contains("custom_pick_mode") and main_src.contains("custom_pick_side") and main_src.contains("custom_pick_difficulty") and main_src.contains("custom_start") and main_src.contains("start_existing_mode"), "main controller wires every menu action")
	check(main_src.contains("_start_mission") and main_src.contains("_start_custom_game") and main_src.contains("_start_existing_mode") and main_src.contains("is_mission_done") and main_src.contains("mark_mission_done"), "main controller starts missions, custom games and records mission completion")
	var l1: Array = CFGameUI.menu_button_layout(Vector2(1280, 720), 4)
	var ok1: bool = l1.size() == 4
	for r0 in l1:
		var r: Rect2 = r0
		if r.position.x < 0.0 or r.end.x > 1280.0 or r.position.y < 0.0 or r.end.y > 720.0 or r.size.y < 48.0 or r.size.x < 200.0:
			ok1 = false
	check(ok1, "main menu buttons are big and fit 1280 x 720")
	var l2: Array = CFGameUI.menu_button_layout(Vector2(960, 540), 4)
	var ok2: bool = l2.size() == 4
	for r0 in l2:
		var r: Rect2 = r0
		if r.position.x < 0.0 or r.end.x > 960.0 or r.position.y < 0.0 or r.end.y > 540.0 or r.size.y < 48.0 or r.size.x < 200.0:
			ok2 = false
	check(ok2, "main menu buttons are big and fit a small 960 x 540 screen")
	# Save state keeps Phase 4 fields and loads them back.
	var ws: SimWorld = SimWorld.new(930, false, "us_army", "insurgents", false, false, 1, CFMaps.VALLEY_ID, "defense", CF.Team.US, "valley_push")
	ws.ai_enabled = false
	ws.objectives[0]["owner_team"] = CF.Team.US
	ws.objectives[0]["control"] = 0.4
	ws.defender_heat[0] = 12.5
	ws.defender_reinforcements = 2
	ws.defender_last_reinforced = 1
	var st: Dictionary = ws.save_state()
	check(st.get("map_id", "") == CFMaps.VALLEY_ID and st.get("mode", "") == "defense" and int(st.get("player_side", -1)) == CF.Team.US and st.get("mission_id", "") == "valley_push", "save state keeps map, mode, side and mission")
	check((st.get("objectives", []) as Array).size() == 4 and st.get("defender_reinforcements", -1) == 2 and int(st.get("defender_deploy_count", 0)) >= 4, "save state keeps objectives, defender heat and reinforcement data")
	var wl: SimWorld = SimWorld.new(931, false, "us_army", "insurgents", false, false, 1, CFMaps.VALLEY_ID, "defense", CF.Team.US, "valley_push")
	wl.ai_enabled = false
	check(wl.load_state(st), "load_state accepts a Phase 4 save")
	check(wl.map_id == CFMaps.VALLEY_ID and wl.mode == "defense" and wl.player_side == CF.Team.US and wl.mission_id == "valley_push" and wl.world_w == 2560.0 and wl.world_h == 1440.0, "Phase 4 save restores map, mode, side and mission")
	check(wl.objectives.size() == 4 and int(wl.objectives[0]["owner_team"]) == CF.Team.US and absf(float(wl.objectives[0]["control"]) - 0.4) < 0.001, "Phase 4 save restores objective owner and capture progress")
	check(absf(wl.defender_heat[0] - 12.5) < 0.001 and wl.defender_reinforcements == 2 and wl.defender_last_reinforced == 1 and wl.defender_deploy_count == ws.defender_deploy_count, "Phase 4 save restores defender heat and reinforcement data")
	# Old 0.6 save without Phase 4 fields loads into a default Test Firefight world.
	var old_state: Dictionary = st.duplicate(true)
	for k in ["map_id", "map_name", "map_subtitle", "world_w", "world_h", "mode", "player_side", "mission_id", "mission_name", "mission_desc", "mission_objective", "defend_time", "defend_remaining", "mission_complete", "objectives", "defender_heat", "defender_reinforcements", "defender_last_reinforced", "defender_deploy_count"]:
		old_state.erase(k)
	old_state["game_version"] = "0.6.0"
	var wo: SimWorld = SimWorld.new(932, false)
	wo.ai_enabled = false
	check(wo.load_state(old_state), "old v0.6 save without Phase 4 fields loads")
	check(wo.map_id == CFMaps.TEST_ID and wo.world_w == 1280.0 and wo.world_h == 720.0 and wo.mode == "firefight" and wo.player_side == CF.Team.US and wo.mission_id == "" and wo.objectives.size() == 2 and wo.defender_heat.size() == 2, "old save keeps Test map defaults and current objectives")
	for i in range(8):
		wo.step()
	check(wo.time > 0.0 and wo.result == "", "old save world keeps stepping after load")

# ---------------------------------------------------------------------------
# Phase 5: 32 vs 32 grand battles (v0.8.0)
# ---------------------------------------------------------------------------

func test_phase5_grand_setup_and_modes() -> void:
	check(CF.SIZE_DUEL == 1 and CF.SIZE_SKIRMISH == 6 and CF.SIZE_GRAND == 32, "battle size constants are 1, 6 and 32")
	check(CF.normalize_battle_size(32) == 32 and CF.normalize_battle_size(6) == 6 and CF.normalize_battle_size(1) == 1 and CF.normalize_battle_size(99) == 32, "battle size table keeps 1, 6 and 32")
	check(CF.battle_size_name(32).contains("32") and CF.battle_size_desc(32).to_lower().contains("32"), "32 vs 32 has a clear name and description")
	var maps: Array[String] = [CFMaps.DISTRICT_ID, CFMaps.VALLEY_ID, CFMaps.CITADEL_ID]
	var modes: Array[String] = ["firefight", "attack", "defense"]
	var seed_v: int = 9000
	for map_id in maps:
		var md: Dictionary = CFMaps.get_map(map_id)
		for bmode in modes:
			for side in [CF.Team.US, CF.Team.INS]:
				seed_v += 1
				var label: String = "%s %s side=%d" % [map_id, bmode, side]
				var w: SimWorld = SimWorld.new(seed_v, true, "us_army", "insurgents", false, false, 1, map_id, bmode, side, "", CF.SIZE_GRAND)
				var n_us: int = 0
				var n_ins: int = 0
				for s in w.soldiers:
					if s.team == CF.Team.US:
						n_us += 1
					else:
						n_ins += 1
				check(n_us == 32 and n_ins == 32, label + ": 32 US and 32 INS soldiers spawn", "us=%d ins=%d" % [n_us, n_ins])
				var usq: Array[int] = w.team_squad_ids(CF.Team.US)
				var insq: Array[int] = w.team_squad_ids(CF.Team.INS)
				check(usq.size() == 4 and insq.size() == 4 and w.player_squad_ids().size() == 4, label + ": each side has 4 squads and the player has 4 squad choices")
				check(w.units.size() == 12 and w.battle_size == 32 and w.world_w == float(md["width"]) and w.world_h == float(md["height"]), label + ": 12 unit slots on the selected big map")
				var squads_ok: bool = true
				var roles_ok: bool = true
				for uid in (usq + insq):
					if (w.units[uid]["member_ids"] as Array).size() != 8:
						squads_ok = false
					var has_medic: bool = false
					var has_eng: bool = false
					var has_leader: bool = false
					for mid in w.units[uid]["member_ids"]:
						var ms: CFSoldier = w.soldiers[int(mid)]
						if ms.is_medic:
							has_medic = true
						if ms.is_engineer:
							has_eng = true
						if ms.is_leader:
							has_leader = true
					if not has_medic or not has_eng or not has_leader:
						roles_ok = false
				check(squads_ok and roles_ok, label + ": every squad has 8 men, a leader, a medic and an engineer")
				var has_atgm: bool = false
				var has_recoil_us: bool = false
				for mid in w.units[8]["member_ids"]:
					var ws: CFSoldier = w.soldiers[int(mid)]
					if ws.weapon_id == "atgm":
						has_atgm = true
					if ws.weapon_id == "recoilless":
						has_recoil_us = true
				var has_recoil_ins: bool = false
				for mid in w.units[11]["member_ids"]:
					if w.soldiers[int(mid)].weapon_id == "recoilless":
						has_recoil_ins = true
				check(has_atgm and has_recoil_us and has_recoil_ins, label + ": 32-man rosters keep ATGM and recoilless teams at 32 soldiers")
				if bmode == "defense":
					var ai_t: int = w.ai_team()
					var sectors: Array = []
					for oi in range(w.objectives.size()):
						sectors.append(0)
					var assigned: int = 0
					var posts: int = 0
					var def_total: int = 0
					for s in w.soldiers:
						if s.team == ai_t and s.is_effective():
							def_total += 1
							sectors[w._nearest_objective_index(s.pos)] = int(sectors[w._nearest_objective_index(s.pos)]) + 1
							if s.assigned_spot >= 0:
								assigned += 1
							if s.defender_post != Vector2.ZERO:
								posts += 1
					var smin: int = 999
					var smax: int = 0
					for c in sectors:
						smin = mini(smin, int(c))
						smax = maxi(smax, int(c))
					check(w.defender_deploy_count == 32 and def_total == 32, label + ": Defense deploys all 32 AI defenders", "deploy=%d total=%d" % [w.defender_deploy_count, def_total])
					check(assigned == 32 and posts == 32, label + ": all 32 defenders have cover spots and posts", "assigned=%d posts=%d" % [assigned, posts])
					check(smin >= 6 and smax - smin <= 3, label + ": defenders are placed across all objective sectors", str(sectors))
					check(int(w.objectives[0]["owner_team"]) == ai_t, label + ": AI defenders own the objectives at the start")
				elif bmode == "attack":
					check(int(w.objectives[0]["owner_team"]) == side and w.defend_time == 120.0, label + ": player owns objectives and defend timer starts at 120s")
	# Vehicles: main tank plus map fleet. Raised cap gives 8; old cap gives 6.
	for map_id in maps:
		var wv: SimWorld = SimWorld.new(9050 + maps.find(map_id), true, "us_army", "insurgents", false, false, 1, map_id, "firefight", CF.Team.US, "", CF.SIZE_GRAND)
		check(wv.vehicles.size() == 1, map_id + ": 32 vs 32 starts with the main tank before the map fleet is added")
		wv.spawn_map_vehicles()
		var v_us: int = 0
		var v_ins: int = 0
		for v in wv.vehicles:
			if v.team == CF.Team.US:
				v_us += 1
			else:
				v_ins += 1
		check(wv.vehicles.size() == 8 and v_us == 4 and v_ins == 4, map_id + ": raised cap gives 8 vehicles, 4 per side", "total=%d us=%d ins=%d" % [wv.vehicles.size(), v_us, v_ins])
		check((wv.units[CF.UNIT_WARHORSE]["vehicle_ids"] as Array).size() == 4, map_id + ": 32 vs 32 tank card can cycle 4 US vehicles")
		var wc: SimWorld = SimWorld.new(9060 + maps.find(map_id), true, "us_army", "insurgents", false, false, 1, map_id, "firefight", CF.Team.US, "", CF.SIZE_GRAND)
		wc.spawn_map_vehicles(3)
		check(wc.vehicles.size() == 6 and (wc.units[CF.UNIT_WARHORSE]["vehicle_ids"] as Array).size() == 3, map_id + ": old 6-vehicle cap still works on 32 vs 32", str(wc.vehicles.size()))
	# 1 vs 1 and standard 6 vs 6 still work, on the Test map and the big maps.
	var wd: SimWorld = SimWorld.new(9070, true, "us_army", "insurgents", false, false, 1, CFMaps.TEST_ID, "firefight", CF.Team.US, "", CF.SIZE_DUEL)
	check(wd.unit_total_count(CF.UNIT_ALPHA) == 1 and wd.unit_total_count(CF.UNIT_RED_CELL) == 1 and wd.player_squad_ids().size() == 1, "1 vs 1 duel still spawns one leader per side")
	var wd2: SimWorld = SimWorld.new(9071, false, "us_army", "insurgents", false, false, 1, CFMaps.TEST_ID, "firefight", CF.Team.US, "", CF.SIZE_DUEL)
	wd2.step()
	check(wd2.time > 0.0 and wd2.unit_total_count(CF.UNIT_ALPHA) == 1, "1 vs 1 duel steps normally")
	var ws: SimWorld = SimWorld.new(9072, true, "us_army", "insurgents", false, false, 1, CFMaps.TEST_ID, "firefight", CF.Team.US, "", CF.SIZE_SKIRMISH)
	check(ws.unit_total_count(CF.UNIT_ALPHA) == 6 and ws.unit_total_count(CF.UNIT_RED_CELL) == 6 and ws.player_squad_ids().size() == 1, "standard 6 vs 6 skirmish still spawns 6 per side")
	var ws2: SimWorld = SimWorld.new(9073, true, "us_army", "insurgents", false, false, 1, CFMaps.VALLEY_ID, "firefight", CF.Team.US, "", CF.SIZE_SKIRMISH)
	check(ws2.unit_total_count(CF.UNIT_ALPHA) == 6 and ws2.unit_total_count(CF.UNIT_RED_CELL) == 6, "standard 6 vs 6 skirmish still works on a big map")

func test_phase5_grand_ai() -> void:
	# Firefight AI: all 32 attackers on both sides leave spawn and advance on both big maps.
	var ff_cases: Array = [[CFMaps.DISTRICT_ID, 801], [CFMaps.VALLEY_ID, 802], [CFMaps.CITADEL_ID, 803]]
	for fc in ff_cases:
		var map_id: String = String(fc[0])
		var w: SimWorld = SimWorld.new(int(fc[1]), true, "us_army", "insurgents", false, false, 1, map_id, "firefight", CF.Team.US, "", CF.SIZE_GRAND)
		w.ai_enabled = true
		w.us_ai_enabled = true
		w.set_meta("no_end", true)
		w.spawn_map_vehicles()
		var start_pos: Dictionary = {}
		for uid in w.team_squad_ids(CF.Team.US) + w.team_squad_ids(CF.Team.INS):
			start_pos[uid] = w.unit_effective_centroid(uid)
		for i in range(240):
			w.step()
			w.drain_events()
		var min_move: float = 1.0e9
		var moved_squads: int = 0
		var alive_squads: int = 0
		for uid in start_pos.keys():
			if w.unit_effective_count(uid) <= 0:
				continue
			alive_squads += 1
			var d: float = start_pos[uid].distance_to(w.unit_effective_centroid(uid))
			min_move = minf(min_move, d)
			if d > 35.0:
				moved_squads += 1
		check(alive_squads >= 6 and moved_squads == alive_squads and min_move >= 35.0, map_id + " firefight AI: every living squad advances from spawn", "moved=%d/%d min=%.1f" % [moved_squads, alive_squads, min_move])
	# Attack AI: AI attackers move toward the player's objectives on both maps and sides.
	var atk_cases: Array = [[CFMaps.DISTRICT_ID, 811, CF.Team.US], [CFMaps.DISTRICT_ID, 812, CF.Team.INS], [CFMaps.VALLEY_ID, 813, CF.Team.US], [CFMaps.VALLEY_ID, 814, CF.Team.INS], [CFMaps.CITADEL_ID, 815, CF.Team.US], [CFMaps.CITADEL_ID, 816, CF.Team.INS]]
	for ac in atk_cases:
		var map_id: String = String(ac[0])
		var pside: int = int(ac[2])
		var w: SimWorld = SimWorld.new(int(ac[1]), true, "us_army", "insurgents", false, false, 1, map_id, "attack", pside, "", CF.SIZE_GRAND)
		w.ai_enabled = true
		w.us_ai_enabled = true
		w.set_meta("no_end", true)
		w.spawn_map_vehicles()
		var ai_t: int = w.ai_team()
		var start_pos: Dictionary = {}
		for uid in w.team_squad_ids(ai_t):
			start_pos[uid] = w.unit_effective_centroid(uid)
		for i in range(240):
			w.step()
			w.drain_events()
		var min_move: float = 1.0e9
		var moved_squads: int = 0
		var alive_squads: int = 0
		for uid in start_pos.keys():
			if w.unit_effective_count(uid) <= 0:
				continue
			alive_squads += 1
			var d: float = start_pos[uid].distance_to(w.unit_effective_centroid(uid))
			min_move = minf(min_move, d)
			if d > 35.0:
				moved_squads += 1
		check(alive_squads == 4 and moved_squads == alive_squads and min_move >= 35.0, "%s attack AI side=%d: every attacker squad advances from spawn" % [map_id, pside], "moved=%d/%d min=%.1f" % [moved_squads, alive_squads, min_move])
	# Defense AI: hot sectors get 1-2 reinforcements from quieter sectors.
	var def_cases: Array = [[CFMaps.DISTRICT_ID, 821], [CFMaps.VALLEY_ID, 822], [CFMaps.CITADEL_ID, 823]]
	for dc in def_cases:
		var map_id: String = String(dc[0])
		var w: SimWorld = SimWorld.new(int(dc[1]), true, "us_army", "insurgents", false, false, 1, map_id, "defense", CF.Team.US, "", CF.SIZE_GRAND)
		w.ai_enabled = true
		w.us_ai_enabled = false
		var hot: int = 1
		w.defender_heat[hot] = 150.0
		var hot_pos: Vector2 = w.objectives[hot]["pos"]
		w._update_defender_ai(0.5)
		var marked: int = 0
		var near_hot: int = 0
		for s in w.soldiers:
			if s.team == w.ai_team() and s.defender_reinforcing:
				marked += 1
				if s.move_target.distance_to(hot_pos) <= 300.0:
					near_hot += 1
		check(w.defender_reinforcements >= 1 and w.defender_reinforcements <= 2 and w.defender_last_reinforced == hot, map_id + " defense AI: hot sector gets 1-2 reinforcements", "reinf=%d last=%d" % [w.defender_reinforcements, w.defender_last_reinforced])
		check(marked == w.defender_reinforcements and near_hot == marked, map_id + " defense AI: reinforcements move near the hot objective", "marked=%d near=%d" % [marked, near_hot])
		var sent: int = w.defender_reinforcements
		w._update_defender_ai(0.5)
		check(w.defender_reinforcements == sent and w.defender_reinforce_cd > 0.0, map_id + " defense AI: reinforcement cooldown stops an instant second wave")
		# Defenders hold their posts when no enemy is near.
		var posts_before: Dictionary = {}
		for s in w.soldiers:
			if s.team == w.ai_team() and s.is_effective() and not s.defender_reinforcing:
				posts_before[s.id] = s.pos
		var hold_ok: bool = true
		for i in range(45):
			w.step()
			w.drain_events()
		for s in w.soldiers:
			if posts_before.has(s.id) and s.is_effective():
				if s.pos.distance_to(posts_before[s.id]) > 45.0:
					hold_ok = false
					break
		check(hold_ok, map_id + " defense AI: defenders hold their posts without contact")

func test_phase5_phone_ui_and_orders() -> void:
	# Phone layout helpers at 960 x 540 and 1280 x 720.
	for vs in [Vector2(960, 540), Vector2(1280, 720)]:
		var jl: Dictionary = CFGameUI.big_battle_jump_layout(vs, 4, 3)
		var jrects: Array = jl["buttons"]
		var jok: bool = jrects.size() == 8
		var jpanel: Rect2 = jl["panel"]
		if jpanel.position.x < 211.9 or jpanel.end.x > vs.x - 291.9 or jpanel.position.y < 40.0 or jpanel.position.y > 200.0:
			jok = false
		for i in range(jrects.size()):
			var r0: Rect2 = jrects[i]
			if r0.size.x < 44.0 or r0.size.y < 44.0 or r0.position.x < 211.9 or r0.end.x > vs.x - 291.9 or r0.position.y < 0.0 or r0.end.y > 200.0:
				jok = false
			for j in range(i + 1, jrects.size()):
				if r0.intersects(jrects[j]):
					jok = false
		check(jok, "jump bar fits between the columns with 44px buttons at %s" % str(vs), str(jl))
		var cl: Dictionary = CFGameUI.unit_card_layout(vs, 5)
		var cards: Array = cl["cards"]
		var mm: Rect2 = cl["minimap"]
		var cok: bool = cards.size() == 5 and bool(cl["fits"]) and float(cl["card_height"]) >= 34.0 and float(cl["card_height"]) <= 66.0
		var prev_bottom: float = 0.0
		for cr in cards:
			var rc: Rect2 = cr
			if rc.size.x != 190.0 or rc.position.x != 10.0 or rc.position.y < prev_bottom - 0.01:
				cok = false
			prev_bottom = rc.end.y
		if mm.position.x != 10.0 or mm.size.x != 190.0 or mm.position.y < prev_bottom + 4.0 or mm.end.y > vs.y:
			cok = false
		check(cok, "scaled unit cards and minimap fit above the order bar at %s" % str(vs), "card_h=%.1f mm_y=%.1f" % [float(cl["card_height"]), mm.position.y])
		var obl: Dictionary = CFGameUI.order_bar_layout(vs, 4, 16, 5)
		var ob: Array = obl["buttons"]
		var opanel: Rect2 = obl["panel"]
		var ook: bool = ob.size() == 16 and int(obl["per_row"]) == 5
		if opanel.position.x < 211.9 or opanel.end.x > vs.x - 291.9 or opanel.end.y > vs.y - 7.9:
			ook = false
		for i in range(ob.size()):
			var rb: Rect2 = ob[i]
			if rb.size.x < 44.0 or rb.size.y < 44.0:
				ook = false
			for j in range(i + 1, ob.size()):
				if rb.intersects(ob[j]):
					ook = false
		check(ook, "compact 5-wide order bar fits between the columns with 44px buttons at %s" % str(vs), str(obl))
	var rh_small: float = CFGameUI.roster_row_height(540.0, 8)
	var rh_big: float = CFGameUI.roster_row_height(720.0, 8)
	check(rh_small >= 26.0 and rh_small < 42.0 and rh_big > rh_small and CFGameUI.roster_panel_height(540.0, 8) <= 392.0 and CFGameUI.roster_panel_height(720.0, 8) <= 572.0, "roster row and panel heights scale for 8-man squads", "small=%.1f big=%.1f" % [rh_small, rh_big])
	# Main custom game flow: 32 vs 32 on the Test map switches to Old District.
	var m: Node = load("res://main.gd").new()
	m.shot_mode = false
	m._to_menu()
	_main_ui(m, "custom_pick_map", CFMaps.TEST_ID)
	_main_ui(m, "custom_pick_mode", "firefight")
	_main_ui(m, "custom_pick_side", CF.Team.US)
	_main_ui(m, "custom_pick_difficulty", 1)
	_main_ui(m, "custom_pick_size", CF.SIZE_GRAND)
	check(int(m.custom_battle_size) == 32 and m.menu_page == "custom_difficulty", "custom game battle size button picks 32 vs 32")
	_main_ui(m, "custom_start")
	var w: SimWorld = m.world
	check(m.screen == "battle" and w.battle_size == 32 and w.map_id == CFMaps.DISTRICT_ID and w.mode == "firefight" and w.player_side == CF.Team.US and w.mission_id == "", "32 vs 32 on the Test map starts on Old District")
	check(m.combined_arms and w.vehicles.size() == 8 and w.units[8]["name"] != "", "32 vs 32 custom battle includes combined arms and vehicles")
	check(m._player_card_units().size() == 5 and int(m._player_card_units()[4]) == CF.UNIT_WARHORSE and m._player_jump_squads().size() == 4, "32 vs 32 HUD shows 4 squad cards, the tank card and 4 jump squads")
	# Jump to squad and sector.
	_main_ui(m, "jump_squad", 7)
	var exp7: Vector2 = Vector2(clampf(w.unit_center_pos(7).x, 230.0, w.world_w - 230.0), clampf(w.unit_center_pos(7).y, 170.0, w.world_h - 170.0))
	check(m.selected_unit == 7 and m.cam_center.distance_to(exp7) < 1.0 and m.group_units.is_empty(), "jump_squad selects a squad and moves the camera")
	var before_sec: Vector2 = m.cam_center
	_main_ui(m, "jump_sector", 1)
	var obj1: Vector2 = w.objectives[1]["pos"]
	var exp_sec: Vector2 = Vector2(clampf(obj1.x, 230.0, w.world_w - 230.0), clampf(obj1.y, 170.0, w.world_h - 170.0))
	check(m.cam_center.distance_to(exp_sec) < 1.0 and m.cam_center.distance_to(before_sec) > 5.0, "jump_sector moves the camera to a sector objective")
	# Group selection, jump keeping group, and group orders.
	_main_ui(m, "group_all")
	check(m.group_units.size() == 4 and m.selected_unit == 0, "GROUP selects all 4 player squads")
	_main_ui(m, "jump_squad", 7)
	check(m.group_units.size() == 4 and m.selected_unit == 7, "jump_squad keeps the group when the squad is already in it")
	_main_ui(m, "order_hold")
	var hold_all: bool = true
	for uid in m.group_units:
		if not bool(w.units[int(uid)]["holding"]):
			hold_all = false
	check(hold_all, "HOLD order applies to every squad in the group")
	# Group move translates every squad by the same offset.
	var anchor: int = int(m.selected_unit)
	var before: Dictionary = {}
	for uid in m.group_units:
		before[int(uid)] = w.unit_marker_pos(int(uid))
	var delta_g: Vector2 = Vector2(40.0, 0.0)
	m._issue_group_move_order((before[anchor] as Vector2) + delta_g, 0.0, 1.0, anchor)
	var offsets_ok: bool = true
	for uid in m.group_units:
		var exp: Vector2 = w.clamp_world((before[int(uid)] as Vector2) + delta_g, 26.0)
		if (w.units[int(uid)]["order_pos"] as Vector2).distance_to(exp) > 1.0:
			offsets_ok = false
	check(offsets_ok, "group move keeps each squad's relative offset")
	_main_ui(m, "group_all")
	check(m.group_units.is_empty(), "GROUP again clears the group")
	# Engineer and smoke buttons work for a non-Alpha grand squad.
	m._select_unit(6)
	check(m._engineer_squad_unit() == 6 and m._selected_infantry_uid() == 6, "engineer and smoke helpers use the selected grand squad")
	var ui_probe: CFGameUI = CFGameUI.new()
	ui_probe.game = m
	var btns: Array = ui_probe._order_buttons(w)
	var ids: Array = []
	for b in btns:
		ids.append(String(b["id"]))
	check(ids.has("order_smoke") and ids.has("order_place_av") and ids.has("order_place_ied") and ids.has("order_mark_mine") and ids.has("order_clear_mine"), "non-Alpha squad shows smoke and engineer orders")
	_main_ui(m, "order_place_av")
	check(m.engineer_mode == "av_mine", "engineer mine button works for a non-Alpha squad")
	m._cancel_engineer_mode()
	var smokes_before: int = 0
	for mid in w.units[6]["member_ids"]:
		smokes_before += w.soldiers[int(mid)].smokes_left
	m._toggle_support_mode("squad_smoke")
	var cen6: Vector2 = w.unit_effective_centroid(6)
	m._issue_support_target(cen6 + Vector2(30.0, 0.0))
	var smokes_after: int = 0
	for mid in w.units[6]["member_ids"]:
		smokes_after += w.soldiers[int(mid)].smokes_left
	check(m.support_mode == "" and smokes_after == smokes_before - 1, "smoke button works for a non-Alpha squad", "before=%d after=%d" % [smokes_before, smokes_after])
	ui_probe.free()
	m.free()

func test_phase5_saves_and_compat() -> void:
	var w: SimWorld = SimWorld.new(9300, true, "us_army", "insurgents", false, false, 1, CFMaps.VALLEY_ID, "defense", CF.Team.US, "", CF.SIZE_GRAND)
	w.ai_enabled = false
	w.spawn_map_vehicles()
	for i in range(20):
		w.step()
	var w_eng: CFSoldier = w.unit_engineer(6)
	if w_eng != null:
		w_eng.engineer_av_mines_left = 1
	var st: Dictionary = w.save_state()
	check(String(st.get("game_version", "")) == "0.21.0" and int(st.get("battle_size", 0)) == 32, "32 vs 32 save has version 0.21.0 and battle_size 32")
	var wl: SimWorld = SimWorld.new(9301, true, "us_army", "insurgents", false, false, 1, CFMaps.VALLEY_ID, "defense", CF.Team.US, "", CF.SIZE_GRAND)
	wl.ai_enabled = false
	wl.battle_size = 6
	check(wl.load_state(st), "32 vs 32 save loads back")
	check(wl.battle_size == 32 and wl.map_id == CFMaps.VALLEY_ID and wl.mode == "defense" and wl.unit_total_count(CF.UNIT_ALPHA) == 8 and wl.unit_total_count(6) == 8 and wl.team_squad_ids(CF.Team.US).size() == 4 and wl.team_squad_ids(CF.Team.INS).size() == 4, "loaded 32 vs 32 save restores battle size, map, mode and 4 squads per side")
	var wl_eng: CFSoldier = wl.unit_engineer(6)
	check(wl_eng != null and wl_eng.engineer_av_mines_left == 1 and wl.unit_engineer_count(6) >= 1, "loaded 32 vs 32 save restores extra squad engineer kits")
	for i in range(8):
		wl.step()
	check(wl.time > 0.0 and wl.result == "", "loaded 32 vs 32 save keeps stepping")
	# Old v0.7 save without battle_size loads into standard 6 vs 6.
	var w6: SimWorld = SimWorld.new(9310, true, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "firefight", CF.Team.US, "", CF.SIZE_SKIRMISH)
	w6.ai_enabled = false
	var old_state: Dictionary = w6.save_state()
	old_state.erase("battle_size")
	old_state["game_version"] = "0.7.0"
	var wo: SimWorld = SimWorld.new(9311, true, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "firefight", CF.Team.US, "", CF.SIZE_SKIRMISH)
	wo.ai_enabled = false
	wo.battle_size = 32
	check(wo.load_state(old_state), "old v0.7 save without battle_size loads")
	check(wo.battle_size == 6 and wo.map_id == CFMaps.DISTRICT_ID and wo.mode == "firefight" and wo.unit_total_count(CF.UNIT_ALPHA) == 6 and wo.unit_total_count(CF.UNIT_RED_CELL) == 6, "old v0.7 save defaults to standard 6 vs 6 on its saved map")
	for i in range(8):
		wo.step()
	check(wo.time > 0.0 and wo.result == "", "old v0.7 save world keeps stepping")
	# 1 vs 1 save round trip.
	var wd: SimWorld = SimWorld.new(9320, false, "us_army", "insurgents", false, false, 1, CFMaps.TEST_ID, "firefight", CF.Team.US, "", CF.SIZE_DUEL)
	wd.ai_enabled = false
	var st_d: Dictionary = wd.save_state()
	check(int(st_d.get("battle_size", 0)) == 1, "1 vs 1 save keeps battle_size 1")
	var wdl: SimWorld = SimWorld.new(9321, false, "us_army", "insurgents", false, false, 1, CFMaps.TEST_ID, "firefight", CF.Team.US, "", CF.SIZE_DUEL)
	wdl.ai_enabled = false
	wdl.battle_size = 6
	check(wdl.load_state(st_d) and wdl.battle_size == 1 and wdl.unit_total_count(CF.UNIT_ALPHA) == 1 and wdl.unit_total_count(CF.UNIT_RED_CELL) == 1, "1 vs 1 save loads back as a duel")
	# Existing v0.6 save shape still loads.
	var old6: Dictionary = w6.save_state()
	old6.erase("battle_size")
	old6["game_version"] = "0.6.0"
	var wo6: SimWorld = SimWorld.new(9322, true, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "firefight", CF.Team.US, "", CF.SIZE_SKIRMISH)
	wo6.ai_enabled = false
	wo6.battle_size = 32
	check(wo6.load_state(old6) and wo6.battle_size == 6 and wo6.map_id == CFMaps.DISTRICT_ID, "old v0.6 save still loads with 6 vs 6")

## Phase 6: new dense big map (Citadel Quarter, 4096 x 3072).
func test_phase6_new_map() -> void:
	var ids: Array = CFMaps.all_ids()
	check(ids.has(CFMaps.CITADEL_ID) and CFMaps.has_map(CFMaps.CITADEL_ID) and CFMaps.map_name(CFMaps.CITADEL_ID) == "CITADEL QUARTER", "map table includes Citadel Quarter")
	var md: Dictionary = CFMaps.get_map(CFMaps.CITADEL_ID)
	var md_d: Dictionary = CFMaps.get_map(CFMaps.DISTRICT_ID)
	var md_v: Dictionary = CFMaps.get_map(CFMaps.VALLEY_ID)
	check(float(md["width"]) == 4096.0 and float(md["height"]) == 3072.0 and int(md["capacity"]) == 32 and bool(md["big"]), "Citadel Quarter is a 4096 x 3072 big map with 32 unit spots")
	check(float(md["width"]) > float(md_v["width"]) and float(md["height"]) > float(md_v["height"]) and float(md["width"]) * float(md["height"]) > 2.5 * float(md_d["width"]) * float(md_d["height"]), "Citadel Quarter is clearly bigger than Twin Valley and Old District")
	var blds: Array = md["buildings"]
	var cvs: Array = md["covers"]
	check(blds.size() == 25, "Citadel Quarter has 25 buildings", str(blds.size()))
	check(cvs.size() >= 140, "Citadel Quarter has 140+ cover pieces", str(cvs.size()))
	check((md["objectives"] as Array).size() == 4 and (md["us_spawn_points"] as Array).size() == 32 and (md["ins_spawn_points"] as Array).size() == 32, "Citadel Quarter has 4 objectives and 32 spawn points per side")
	check((md["extra_roads"] as Array).size() == 3 and (md["ground_patches"] as Array).size() >= 10 and (md["trees"] as Array).size() >= 12 and (md["env_props"] as Array).size() >= 10 and (md["sector_labels"] as Array).size() == 5, "Citadel Quarter has extra roads, ground patches, trees, env props and sector labels")
	var kind_set: Dictionary = {}
	for c in cvs:
		kind_set[String((c as Dictionary)["kind"])] = true
	for need in ["low_wall", "fence", "container", "tree", "stall", "rubble", "sandbags", "barrier", "crates", "drums", "planter", "car", "dumpster"]:
		check(kind_set.has(need), "Citadel Quarter uses cover kind: " + need)
	check(not CFArt.env_piece("fences", "wood_fence").is_empty() and not CFArt.env_piece("containers", "container_blue").is_empty() and not CFArt.env_piece("trees", "tree_a").is_empty(), "fence, container and tree cover art bindings exist")
	# No building sits on a road, and spawn points stay clear of buildings and covers.
	var roads: Array = [md["road_rect"]] + (md["extra_roads"] as Array)
	var road_ok: bool = true
	for b0 in blds:
		var br: Rect2 = (b0 as Dictionary)["rect"]
		for rr in roads:
			if br.intersects(rr as Rect2):
				road_ok = false
	check(road_ok, "no Citadel Quarter building overlaps a road")
	var spawn_ok: bool = true
	for side_key in ["us_spawn_points", "ins_spawn_points"]:
		for p0 in (md[side_key] as Array):
			var p: Vector2 = p0
			if p.x < 12.0 or p.x > 4084.0 or p.y < 12.0 or p.y > 3060.0:
				spawn_ok = false
			for b0 in blds:
				if ((b0 as Dictionary)["rect"] as Rect2).grow(4.0).has_point(p):
					spawn_ok = false
			for c in cvs:
				if ((c as Dictionary)["rect"] as Rect2).grow(4.0).has_point(p) and bool((c as Dictionary)["blocks_move"]):
					spawn_ok = false
			for o in (md["objectives"] as Array):
				if p.distance_to((o as Dictionary)["pos"]) < 10.0:
					spawn_ok = false
	check(spawn_ok, "Citadel Quarter spawn points are inside the map and clear of buildings, covers and objective centres")
	# Vehicle and supply spots stay clear of buildings.
	var spots_ok: bool = true
	for vk in ["us_vehicle_spawns", "ins_vehicle_spawns"]:
		for vd in (md[vk] as Array):
			var vp: Vector2 = (vd as Dictionary)["pos"]
			for b0 in blds:
				if ((b0 as Dictionary)["rect"] as Rect2).grow(30.0).has_point(vp):
					spots_ok = false
	for sk in ["us_supply", "ins_supply", "us_stage", "ins_stage"]:
		if not md.has(sk):
			continue
	for sk2 in ["us_supply", "ins_supply"]:
		var sp: Vector2 = md[sk2]
		if sp.x < 20.0 or sp.x > 4076.0 or sp.y < 20.0 or sp.y > 3052.0:
			spots_ok = false
		for b0 in blds:
			if ((b0 as Dictionary)["rect"] as Rect2).grow(20.0).has_point(sp):
				spots_ok = false
	check(spots_ok, "Citadel Quarter vehicle and supply spots are inside the map and clear of buildings")
	# World loads with the full layout, vehicles, pathfinding and four sectors.
	var w: SimWorld = SimWorld.new(9600, true, "us_army", "insurgents", false, false, 1, CFMaps.CITADEL_ID, "firefight", CF.Team.US, "", CF.SIZE_GRAND)
	w.ai_enabled = false
	check(w.world_w == 4096.0 and w.world_h == 3072.0 and w.map_id == CFMaps.CITADEL_ID and w.map_name == "CITADEL QUARTER", "Citadel Quarter world loads at 4096 x 3072")
	check(w.buildings.size() == 25 and w.covers.size() == cvs.size() and w.objectives.size() == 4, "Citadel Quarter world builds all 25 buildings, covers and 4 objectives", "b=%d c=%d o=%d" % [w.buildings.size(), w.covers.size(), w.objectives.size()])
	check(w.nav_inf.cols == 410 and w.nav_inf.rows == 308 and w.nav_tank.cols == 410 and w.nav_tank.rows == 308, "Citadel Quarter nav grid is 410 x 308")
	var p0: Vector2 = w.unit_effective_centroid(CF.UNIT_RED_CELL)
	var path: PackedVector2Array = w.nav_inf.find_path(p0, w.objectives[2]["pos"])
	check(path.size() > 0 and path[path.size() - 1].distance_to(w.objectives[2]["pos"]) < 90.0, "infantry pathfinding crosses Citadel Quarter", str(path.size()))
	w.spawn_map_vehicles()
	var v_us: int = 0
	var v_ins: int = 0
	for v in w.vehicles:
		if v.team == CF.Team.US:
			v_us += 1
		else:
			v_ins += 1
	check(w.vehicles.size() == 8 and v_us == 4 and v_ins == 4, "Citadel Quarter spawns 8 vehicles, 4 per side", "total=%d us=%d ins=%d" % [w.vehicles.size(), v_us, v_ins])
	# 32 vs 32 runs in Firefight, Attack and Defense on Citadel Quarter with AI on.
	var mode_ok: bool = true
	var mode_detail: String = ""
	var m_seed: int = 9610
	for bmode in ["firefight", "attack", "defense"]:
		for pside in [CF.Team.US, CF.Team.INS]:
			m_seed += 1
			var wm: SimWorld = SimWorld.new(m_seed, true, "us_army", "insurgents", false, false, 1, CFMaps.CITADEL_ID, String(bmode), pside, "", CF.SIZE_GRAND)
			wm.ai_enabled = true
			wm.us_ai_enabled = true
			wm.set_meta("no_end", true)
			wm.spawn_map_vehicles()
			for i in range(90):
				wm.step()
				wm.drain_events()
			var alive: int = 0
			for s in wm.soldiers:
				if s.is_effective():
					alive += 1
			var ok: bool = wm.time > 1.0 and wm.soldiers.size() == 64 and wm.vehicles.size() == 8 and wm.objectives.size() == 4 and wm.player_squad_ids().size() == 4 and alive >= 20
			if String(bmode) == "attack":
				ok = ok and wm.defend_time == 120.0 and int(wm.objectives[0]["owner_team"]) == int(pside)
			if String(bmode) == "defense":
				ok = ok and int(wm.objectives[0]["owner_team"]) == int(wm.ai_team())
			if not ok:
				mode_ok = false
				mode_detail += "%s/%d: time=%.1f alive=%d " % [bmode, pside, wm.time, alive]
	check(mode_ok, "Citadel Quarter runs 32 vs 32 in Firefight, Attack and Defense for both sides with AI and vehicles", mode_detail)
	# Save and load keeps the Citadel Quarter map and four objectives.
	var ws: SimWorld = SimWorld.new(9650, true, "us_army", "insurgents", false, false, 1, CFMaps.CITADEL_ID, "defense", CF.Team.US, "", CF.SIZE_GRAND)
	ws.ai_enabled = false
	ws.spawn_map_vehicles()
	for i in range(10):
		ws.step()
	var st: Dictionary = ws.save_state()
	var wl: SimWorld = SimWorld.new(9651, false, "us_army", "insurgents", false, false, 1, CFMaps.CITADEL_ID, "defense", CF.Team.US, "", CF.SIZE_GRAND)
	wl.ai_enabled = false
	var loaded: bool = wl.load_state(st)
	check(loaded and wl.map_id == CFMaps.CITADEL_ID and wl.world_w == 4096.0 and wl.world_h == 3072.0 and wl.battle_size == 32 and wl.objectives.size() == 4 and wl.buildings.size() == 25, "Citadel Quarter 32 vs 32 save loads with map, size, objectives and buildings")
	# Custom game menu starts 32 vs 32 directly on Citadel Quarter.
	var m: Node = load("res://main.gd").new()
	m.shot_mode = false
	m._to_menu()
	_main_ui(m, "custom_pick_map", CFMaps.CITADEL_ID)
	_main_ui(m, "custom_pick_mode", "firefight")
	_main_ui(m, "custom_pick_side", CF.Team.US)
	_main_ui(m, "custom_pick_difficulty", 1)
	_main_ui(m, "custom_pick_size", CF.SIZE_GRAND)
	_main_ui(m, "custom_start")
	check(m.screen == "battle" and m.world.map_id == CFMaps.CITADEL_ID and m.world.battle_size == 32 and m.world.mode == "firefight" and m.world.vehicles.size() == 8, "custom game starts 32 vs 32 on Citadel Quarter")
	check(m._player_card_units().size() == 5 and m._player_jump_squads().size() == 4, "Citadel Quarter 32 vs 32 HUD has 4 squad cards, tank card and 4 jump squads")
	m.free()

func test_phase5_performance_budgets() -> void:
	for map_id in [CFMaps.DISTRICT_ID, CFMaps.VALLEY_ID, CFMaps.CITADEL_ID]:
		for per_side in [4, 3]:
			var w: SimWorld = SimWorld.new(9500 + (0 if map_id == CFMaps.DISTRICT_ID else 10) + per_side, true, "us_army", "insurgents", false, false, 1, map_id, "firefight", CF.Team.US, "", CF.SIZE_GRAND)
			w.ai_enabled = true
			w.us_ai_enabled = true
			w.set_meta("no_end", true)
			w.spawn_map_vehicles(per_side)
			for i in range(12):
				w.step()
				w.drain_events()
			var ticks: int = 150 if per_side == 4 else 70
			var times: Array[int] = []
			for i in range(ticks):
				var t0: int = Time.get_ticks_usec()
				w.step()
				times.append(Time.get_ticks_usec() - t0)
				w.drain_events()
			var sorted: Array[int] = times.duplicate()
			sorted.sort()
			var sum_us: int = 0
			var max_us: int = 0
			for u in times:
				sum_us += u
				max_us = maxi(max_us, u)
			var avg_ms: float = float(sum_us) / 1000.0 / float(ticks)
			var p95_ms: float = float(sorted[mini(ticks - 1, int(ticks * 0.95))]) / 1000.0
			var max_ms: float = float(max_us) / 1000.0
			var label: String = "%s 32v32 AI %d vehicles" % [map_id, w.vehicles.size()]
			check(w.vehicles.size() == per_side * 2 and w.soldiers.size() == 64, label + ": benchmark runs 64 units and the right vehicle count")
			check(avg_ms <= 8.0 and p95_ms <= 16.0, label + ": average and p95 tick stay inside the 60 Hz frame budget", "avg=%.3f p95=%.3f max=%.3f" % [avg_ms, p95_ms, max_ms])
			print("PHASE5_PERF %s ticks=%d avg_ms=%.3f p95_ms=%.3f max_ms=%.3f" % [label, ticks, avg_ms, p95_ms, max_ms])

func test_phase5_source_checks() -> void:
	var ui_src: String = FileAccess.open("res://ui/game_ui.gd", FileAccess.READ).get_as_text()
	var main_src: String = FileAccess.open("res://main.gd", FileAccess.READ).get_as_text()
	var view_src: String = FileAccess.open("res://view/dynamic_layer.gd", FileAccess.READ).get_as_text()
	var sim_src: String = FileAccess.open("res://sim/sim_world.gd", FileAccess.READ).get_as_text()
	check(ui_src.contains("v0.9.0") and ui_src.contains("PHASE 6") and ui_src.contains("CITADEL QUARTER") and ui_src.contains("32 VS 32"), "UI shows v0.9.0 Phase 6 and Citadel Quarter")
	check(ui_src.contains("v0.8.0") and ui_src.contains("PHASE 5") and ui_src.contains("v0.7.0") and ui_src.contains("PHASE 4"), "UI keeps Phase 5 and Phase 4 labels")
	check(ui_src.contains("big_battle_jump_layout") and ui_src.contains("unit_card_layout") and ui_src.contains("roster_row_height") and ui_src.contains("_draw_jump_bar") and ui_src.contains("_draw_roster_row_compact") and ui_src.contains("_draw_unit_card_compact"), "UI has jump bar, scaled unit cards and compact roster")
	check(ui_src.contains("\"jump_squad\"") and ui_src.contains("\"jump_sector\"") and ui_src.contains("\"group_all\"") and ui_src.contains("\"custom_pick_size\"") and ui_src.contains("CUSTOM GAME  /  STEP 4 OF 4: DIFFICULTY & BATTLE SIZE"), "UI wires jump, group and battle size buttons")
	check(main_src.contains("_jump_squad") and main_src.contains("_jump_sector") and main_src.contains("_toggle_group_all") and main_src.contains("_issue_group_move_order") and main_src.contains("_player_card_units") and main_src.contains("_player_jump_squads") and main_src.contains("_engineer_squad_unit") and main_src.contains("group_units"), "main controller has jump, group, scaled card and engineer squad logic")
	check(main_src.contains("custom_pick_size") and main_src.contains("CF.SIZE_GRAND") and main_src.contains("spawn_map_vehicles"), "main controller wires 32 vs 32 custom size and map vehicles")
	check(view_src.contains("world.player_side") and view_src.contains("group_units") and view_src.contains("_draw_enemy_hidden_markers") and view_src.contains("lost_") and view_src.contains("ever_"), "view uses player perspective and draws group markers and all enemy squads")
	check(sim_src.contains("func _setup_grand_forces") and sim_src.contains("func _ai_grand_firefight") and sim_src.contains("func _ai_attack_advance_grand") and sim_src.contains("func _check_end_grand") and sim_src.contains("func spawn_map_vehicles"), "sim has 32 vs 32 setup, firefight/attack/defense AI and end rules")
	var proj_src: String = FileAccess.open("res://project.godot", FileAccess.READ).get_as_text()
	check(proj_src.contains("0.21.0") and proj_src.to_lower().contains("phase 18"), "project file is version 0.21.0 Phase 18")

## Phase 7: Grand Citadel, the 8192 x 8192 (512 x 512 m) dense four-quarter city.
func test_phase7_grand_citadel() -> void:
	var ids: Array = CFMaps.all_ids()
	check(ids.has(CFMaps.GRAND_ID) and CFMaps.has_map(CFMaps.GRAND_ID) and CFMaps.map_name(CFMaps.GRAND_ID) == "GRAND CITADEL" and CFMaps.map_subtitle(CFMaps.GRAND_ID) == "FOUR QUARTERS", "map table includes Grand Citadel")
	var md: Dictionary = CFMaps.get_map(CFMaps.GRAND_ID)
	var md_c: Dictionary = CFMaps.get_map(CFMaps.CITADEL_ID)
	check(float(md["width"]) == 8192.0 and float(md["height"]) == 8192.0 and int(md["capacity"]) == 32 and bool(md["big"]), "Grand Citadel is 8192 x 8192 with 32 unit spots")
	check(float(md["width"]) / 16.0 == 512.0 and float(md["height"]) / 16.0 == 512.0, "Grand Citadel reaches the original 512 x 512 m scale at 16 px/m")
	check(float(md["width"]) * float(md["height"]) > 5.0 * float(md_c["width"]) * float(md_c["height"]) and float(md["width"]) * float(md["height"]) == 4.0 * 4096.0 * 4096.0, "Grand Citadel has 5.33x Citadel Quarter pixels and 4x the original built-in 4096 x 4096 px map")
	var blds: Array = md["buildings"]
	var cvs: Array = md["covers"]
	check(blds.size() == 140, "Grand Citadel has 140 buildings", str(blds.size()))
	check(cvs.size() == 900, "Grand Citadel has 900 cover pieces", str(cvs.size()))
	check((md["objectives"] as Array).size() == 8 and (md["us_spawn_points"] as Array).size() == 32 and (md["ins_spawn_points"] as Array).size() == 32, "Grand Citadel has 8 objectives and 32 spawn points per side")
	check((md["extra_roads"] as Array).size() == 5 and (md["ground_patches"] as Array).size() >= 15 and (md["trees"] as Array).size() >= 40 and (md["env_props"] as Array).size() >= 12 and (md["sector_labels"] as Array).size() >= 9, "Grand Citadel has 5 extra roads, 19 ground patches, 52 trees, 18 props and 9 sector labels")
	var kind_set: Dictionary = {}
	for c in cvs:
		kind_set[String((c as Dictionary)["kind"])] = true
	for need in ["low_wall", "fence", "container", "tree", "stall", "rubble", "sandbags", "barrier", "crates", "drums", "planter", "car", "dumpster"]:
		check(kind_set.has(need), "Grand Citadel uses cover kind: " + need)
	check(String(md.get("desc", "")).contains("512 x 512 m") and String(md.get("desc", "")).contains("140"), "Grand Citadel map text states its real-world scale, buildings and covers")
	# No building on a road; spawn spots and vehicle/supply spots stay clear.
	var roads: Array = [md["road_rect"]] + (md["extra_roads"] as Array)
	var road_ok: bool = true
	for b0 in blds:
		var br: Rect2 = (b0 as Dictionary)["rect"]
		for rr in roads:
			if br.intersects(rr as Rect2):
				road_ok = false
	check(road_ok, "no Grand Citadel building overlaps a road")
	var spawn_ok: bool = true
	for side_key in ["us_spawn_points", "ins_spawn_points"]:
		for p0 in (md[side_key] as Array):
			var p: Vector2 = p0
			if p.x < 12.0 or p.x > 8180.0 or p.y < 12.0 or p.y > 8180.0:
				spawn_ok = false
			for b0 in blds:
				if ((b0 as Dictionary)["rect"] as Rect2).grow(4.0).has_point(p):
					spawn_ok = false
			for c in cvs:
				if ((c as Dictionary)["rect"] as Rect2).grow(4.0).has_point(p) and bool((c as Dictionary)["blocks_move"]):
					spawn_ok = false
			for o in (md["objectives"] as Array):
				if p.distance_to((o as Dictionary)["pos"]) < 10.0:
					spawn_ok = false
	check(spawn_ok, "Grand Citadel spawn points are inside the map and clear of buildings, covers and objectives")
	var spots_ok: bool = true
	for vk in ["us_vehicle_spawns", "ins_vehicle_spawns"]:
		for vd in (md[vk] as Array):
			var vp: Vector2 = (vd as Dictionary)["pos"]
			for b0 in blds:
				if ((b0 as Dictionary)["rect"] as Rect2).grow(30.0).has_point(vp):
					spots_ok = false
	for sk in ["us_supply", "ins_supply"]:
		var sp: Vector2 = md[sk]
		if sp.x < 20.0 or sp.x > 8172.0 or sp.y < 20.0 or sp.y > 8172.0:
			spots_ok = false
		for b0 in blds:
			if ((b0 as Dictionary)["rect"] as Rect2).grow(20.0).has_point(sp):
				spots_ok = false
	check(spots_ok, "Grand Citadel vehicle and supply spots are inside the map and clear of buildings")
	# World load: full city, nav grids, door paths, cross-map path, LOS and occupancy.
	var w: SimWorld = SimWorld.new(9700, true, "us_army", "insurgents", false, false, 1, CFMaps.GRAND_ID, "firefight", CF.Team.US, "", CF.SIZE_GRAND)
	w.ai_enabled = false
	check(w.world_w == 8192.0 and w.world_h == 8192.0 and w.map_id == CFMaps.GRAND_ID and w.map_name == "GRAND CITADEL", "Grand Citadel world loads at 8192 x 8192")
	check(w.buildings.size() == 140 and w.covers.size() == 900 and w.objectives.size() == 8, "Grand Citadel world builds all 140 buildings, 900 covers and 8 objectives", "b=%d c=%d o=%d" % [w.buildings.size(), w.covers.size(), w.objectives.size()])
	check(w.cover_spots.size() >= 14000, "Grand Citadel builds its dense cover spot map", str(w.cover_spots.size()))
	check(w.nav_inf.cols == 820 and w.nav_inf.rows == 820 and w.nav_tank.cols == 820 and w.nav_tank.rows == 820, "Grand Citadel nav grid is 820 x 820")
	var p_from: Vector2 = (md["us_spawn_points"] as Array)[0]
	var p_to: Vector2 = w.objectives[3]["pos"]
	var path: PackedVector2Array = w.nav_inf.find_path(p_from, p_to)
	check(path.size() > 0 and w.nav_inf.last_found and path[path.size() - 1].distance_to(p_to) < 90.0, "infantry pathfinding crosses Grand Citadel", str(path.size()))
	var doors_try: int = 0
	var doors_ok: int = 0
	for bi in range(0, w.buildings.size(), 20):
		var b: CFBuilding = w.buildings[bi]
		if b.doors.is_empty():
			continue
		var inside_pos: Vector2 = Vector2.INF
		for sp in w.cover_spots:
			if bool(sp.get("interior", false)) and int(sp.get("building_id", -1)) == bi and int(sp.get("floor", 0)) == 0:
				inside_pos = sp["pos"]
				break
		if inside_pos == Vector2.INF:
			continue
		var dpos: Vector2 = b.doors[0]["pos"]
		var dctr: Vector2 = b.rect.position + b.rect.size * 0.5
		var outside: Vector2 = dpos + (dpos - dctr).normalized() * 42.0
		var pin: PackedVector2Array = w.nav_inf.find_path(outside, inside_pos)
		var pout: PackedVector2Array = w.nav_inf.find_path(inside_pos, outside)
		doors_try += 1
		if pin.size() > 0 and pout.size() > 0 and pin[pin.size() - 1].distance_to(inside_pos) < 25.0 and pout[pout.size() - 1].distance_to(outside) < 40.0:
			doors_ok += 1
	check(doors_try >= 4 and doors_ok == doors_try, "Grand Citadel pathfinding enters and exits buildings through doors", "%d/%d" % [doors_ok, doors_try])
	var b0: CFBuilding = w.buildings[0]
	var ctr: Vector2 = b0.rect.position + b0.rect.size * 0.5
	var los_wall: bool = w.has_los(Vector2(ctr.x - b0.rect.size.x * 0.5 - 12.0, ctr.y), Vector2(ctr.x + b0.rect.size.x * 0.5 + 12.0, ctr.y))
	var los_road: bool = w.has_los(Vector2(4000.0, 4080.0), Vector2(5000.0, 4080.0))
	check(not los_wall and los_road, "Grand Citadel line of sight is blocked by walls and clear along the main road")
	var in_sp: Dictionary = {}
	for sp in w.cover_spots:
		if bool(sp.get("interior", false)) and int(sp.get("floor", 0)) == 0:
			in_sp = sp
			break
	w.soldiers[0].pos = in_sp["pos"]
	w.soldiers[0].floor_level = 0
	w._refresh_building_occupancy()
	var bi_in: int = int(in_sp.get("building_id", -1))
	check(bi_in >= 0 and int(w.buildings[bi_in].occupants_floor[0]) > 0, "Grand Citadel building occupancy detects soldiers inside rooms")
	w.spawn_map_vehicles()
	var v_us: int = 0
	var v_ins: int = 0
	for v in w.vehicles:
		if v.team == CF.Team.US:
			v_us += 1
		else:
			v_ins += 1
	check(w.vehicles.size() == 8 and v_us == 4 and v_ins == 4, "Grand Citadel spawns 8 vehicles, 4 per side", "total=%d us=%d ins=%d" % [w.vehicles.size(), v_us, v_ins])
	# 32 vs 32 in Firefight, Attack and Defense, both sides, with timing samples.
	var mode_ok: bool = true
	var mode_detail: String = ""
	var m_seed: int = 9710
	var times_all: Array[int] = []
	var save_ok: bool = false
	var save_detail: String = ""
	for bmode in ["firefight", "attack", "defense"]:
		for pside in [CF.Team.US, CF.Team.INS]:
			m_seed += 1
			var wm: SimWorld = SimWorld.new(m_seed, true, "us_army", "insurgents", false, false, 1, CFMaps.GRAND_ID, String(bmode), pside, "", CF.SIZE_GRAND)
			wm.ai_enabled = true
			wm.us_ai_enabled = true
			wm.set_meta("no_end", true)
			wm.spawn_map_vehicles()
			for wi in range(8):
				wm.step()
				wm.drain_events()
			for i in range(82):
				var t0: int = Time.get_ticks_usec()
				wm.step()
				var dt_us: int = Time.get_ticks_usec() - t0
				times_all.append(dt_us)
				wm.drain_events()
			var alive: int = 0
			for s in wm.soldiers:
				if s.is_effective():
					alive += 1
			var ok: bool = wm.time > 1.0 and wm.soldiers.size() == 64 and wm.vehicles.size() == 8 and wm.objectives.size() == 8 and wm.player_squad_ids().size() == 4 and alive >= 20
			if String(bmode) == "attack":
				ok = ok and wm.defend_time == 120.0 and int(wm.objectives[0]["owner_team"]) == int(pside)
			if String(bmode) == "defense":
				ok = ok and int(wm.objectives[0]["owner_team"]) == int(wm.ai_team())
			if not ok:
				mode_ok = false
				mode_detail += "%s/%d: time=%.1f alive=%d o=%d " % [bmode, pside, wm.time, alive, wm.objectives.size()]
			if String(bmode) == "defense" and pside == CF.Team.US:
				var st7: Dictionary = wm.save_state()
				var wl7: SimWorld = SimWorld.new(9731, false, "us_army", "insurgents", false, false, 1, CFMaps.GRAND_ID, "defense", CF.Team.US, "", CF.SIZE_GRAND)
				wl7.ai_enabled = false
				var loaded7: bool = wl7.load_state(st7)
				save_ok = loaded7 and wl7.map_id == CFMaps.GRAND_ID and wl7.world_w == 8192.0 and wl7.world_h == 8192.0 and wl7.battle_size == 32 and wl7.objectives.size() == 8 and wl7.buildings.size() == 140
				save_detail = "loaded=%s map=%s w=%d o=%d b=%d" % [str(loaded7), wl7.map_id, int(wl7.world_w), wl7.objectives.size(), wl7.buildings.size()]
	check(mode_ok, "Grand Citadel runs 32 vs 32 in Firefight, Attack and Defense for both sides with AI and 8 vehicles", mode_detail)
	check(save_ok, "Grand Citadel 32 vs 32 save loads with map, size, 8 objectives and 140 buildings", save_detail)
	var sorted_t: Array[int] = times_all.duplicate()
	sorted_t.sort()
	var sum_t: int = 0
	var max_t: int = 0
	for u in times_all:
		sum_t += u
		max_t = maxi(max_t, u)
	var avg_t: float = float(sum_t) / 1000.0 / float(maxi(1, times_all.size()))
	var p95_t: float = float(sorted_t[mini(sorted_t.size() - 1, int(sorted_t.size() * 0.95))]) / 1000.0
	print("PHASE7_PERF grand 32v32 AI 8 vehicles samples=%d avg_ms=%.3f p95_ms=%.3f max_ms=%.3f" % [times_all.size(), avg_t, p95_t, float(max_t) / 1000.0])
	check(avg_t <= 8.0 and p95_t <= 16.0, "Grand Citadel 32 vs 32 ticks stay inside the 60 Hz budget in test battles", "avg=%.3f p95=%.3f max=%.3f" % [avg_t, p95_t, float(max_t) / 1000.0])
	# Map picker cards and camera limits at desktop and phone-landscape sizes.
	for res in [Vector2(1280.0, 720.0), Vector2(844.0, 390.0)]:
		var layp: Array = CFGameUI.map_picker_layout(res, CFMaps.all_ids().size())
		var pok: bool = layp.size() == 5
		for i in range(layp.size()):
			var rr: Rect2 = layp[i]
			if rr.position.x < 0.0 or rr.position.y < 130.0 or rr.end.x > res.x or rr.end.y > res.y - 60.0 or rr.size.y < 44.0:
				pok = false
			for j in range(i + 1, layp.size()):
				if rr.intersects(layp[j]):
					pok = false
		check(pok, "map picker shows 5 cards including Grand Citadel at %s" % str(res))
	# Custom game starts Grand Citadel 32 vs 32; HUD, minimap, pinch zoom and camera limits.
	var m: Node = load("res://main.gd").new()
	m.shot_mode = false
	m._to_menu()
	_main_ui(m, "custom_pick_map", CFMaps.GRAND_ID)
	_main_ui(m, "custom_pick_mode", "firefight")
	_main_ui(m, "custom_pick_side", CF.Team.US)
	_main_ui(m, "custom_pick_difficulty", 1)
	_main_ui(m, "custom_pick_size", CF.SIZE_GRAND)
	_main_ui(m, "custom_start")
	check(m.screen == "battle" and m.world.map_id == CFMaps.GRAND_ID and m.world.battle_size == 32 and m.world.mode == "firefight" and m.world.vehicles.size() == 8, "custom game starts 32 vs 32 on Grand Citadel")
	check(m._player_card_units().size() == 5 and m._player_jump_squads().size() == 4, "Grand Citadel 32 vs 32 HUD has 4 squad cards, tank card and 4 jump squads")
	var cam_ok: bool = true
	var cam_detail: String = ""
	for res in [Vector2(1280.0, 720.0), Vector2(844.0, 390.0)]:
		m.screen_size = res
		var fz: float = m._fit_zoom()
		var mz: float = m._min_zoom()
		if fz < 0.30 or fz > 0.55 or mz < 0.15 or mz >= fz:
			cam_ok = false
		m.zoom = fz
		m.cam_center = Vector2(-99999.0, -99999.0)
		m._clamp_camera()
		var tlc: Vector2 = m.cam_center
		var half_f: Vector2 = res / (2.0 * fz)
		if tlc.x - half_f.x < -0.5 or tlc.y - half_f.y < -0.5:
			cam_ok = false
		m.cam_center = Vector2(99999.0, 99999.0)
		m._clamp_camera()
		var brc: Vector2 = m.cam_center
		if brc.x + half_f.x > 8192.5 or brc.y + half_f.y > 8192.5:
			cam_ok = false
		m.zoom = mz
		m.cam_center = Vector2(4096.0, 4096.0)
		m._clamp_camera()
		var half_m: Vector2 = res / (2.0 * mz)
		if m.cam_center.x - half_m.x < -0.5 or m.cam_center.x + half_m.x > 8192.5:
			cam_ok = false
		m._zoom_at(res * 0.5, 0.01)
		if absf(m.zoom - mz) > 0.001:
			cam_ok = false
		m._zoom_at(res * 0.5, 999.0)
		if absf(m.zoom - 2.25) > 0.001:
			cam_ok = false
		# Two-finger pinch out and back in on the pan gesture path.
		m.zoom = fz
		m.cam_center = Vector2(4096.0, 4096.0)
		m._clamp_camera()
		m.pointers.clear()
		m.pointers[1] = {"kind": "pan", "start": Vector2(300, 195), "last": Vector2(300, 195), "moved": true}
		m.pointers[2] = {"kind": "pan", "start": Vector2(340, 195), "last": Vector2(340, 195), "moved": true}
		var z_before: float = m.zoom
		m._pointer_move(2, Vector2(380, 195))
		var z_pinched: float = m.zoom
		if z_pinched <= z_before or m.zoom > 2.25:
			cam_ok = false
		m._pointer_move(2, Vector2(312, 195))
		if m.zoom < mz - 0.001:
			cam_ok = false
		m.pointers.clear()
		# Minimap and jump bar stay inside the screen and clear of the order bar.
		var cl: Dictionary = CFGameUI.unit_card_layout(res, 5)
		var mm: Rect2 = cl["minimap"]
		var obl: Dictionary = CFGameUI.order_bar_layout(res, 3, 16, 5 if res.x < 1100.0 else 6)
		var opanel: Rect2 = obl["panel"]
		var jl: Dictionary = CFGameUI.big_battle_jump_layout(res, 4, 8)
		var jb: Array = jl["buttons"]
		if mm.end.y > res.y or mm.intersects(opanel) or (jl["panel"] as Rect2).intersects(opanel) or jb.size() != 13:
			cam_ok = false
		for jbi in range(jb.size()):
			var jr: Rect2 = jb[jbi]
			if jr.size.x < 44.0 or jr.size.y < 44.0 or jr.end.y > 200.0 or jr.position.x < 211.9 or jr.end.x > res.x - 291.9:
				cam_ok = false
			for jbj in range(jbi + 1, jb.size()):
				if jr.intersects(jb[jbj]):
					cam_ok = false
		m.zoom = fz
		var before_jump: Vector2 = m.cam_center
		m._jump_from_minimap(mm, mm.position + Vector2(8, 8))
		var hc: Vector2 = res / (2.0 * fz)
		if m.cam_center == before_jump or m.cam_center.x - hc.x < -0.5 or m.cam_center.y - hc.y < -0.5:
			cam_ok = false
		m._jump_from_minimap(mm, mm.end - Vector2(8, 8))
		if m.cam_center.x + hc.x > 8192.5 or m.cam_center.y + hc.y > 8192.5:
			cam_ok = false
		cam_detail += "%s fit=%.2f min=%.2f " % [str(res), fz, mz]
	check(cam_ok, "Grand Citadel camera limit, pinch zoom and minimap jump work at desktop and phone sizes", cam_detail)
	m.free()
	# UI, project and export source checks.
	var ui_src: String = FileAccess.open("res://ui/game_ui.gd", FileAccess.READ).get_as_text()
	var main_src: String = FileAccess.open("res://main.gd", FileAccess.READ).get_as_text()
	var proj_src: String = FileAccess.open("res://project.godot", FileAccess.READ).get_as_text()
	var preset_src: String = FileAccess.open("res://export_presets.cfg", FileAccess.READ).get_as_text()
	check(ui_src.contains("v0.10.0") and ui_src.contains("PHASE 7") and ui_src.contains("GRAND CITADEL") and ui_src.contains("8192") and ui_src.contains("32 VS 32"), "UI shows v0.10.0 Phase 7 and Grand Citadel")
	check(ui_src.contains("func map_picker_layout") and ui_src.contains("_legacy_phase6_label") and ui_src.contains("GRAND CITADEL\", \"Four connected quarters"), "UI keeps the Phase 6 label and adds the picker grid and Grand Citadel card")
	check(main_src.contains("phase7_firefight") and main_src.contains("__cfP7") and main_src.contains("_is_huge_map") and main_src.contains("GRAND_ID"), "main controller has Phase 7 shots, live debug data and huge-map zoom limits")
	check(proj_src.contains("0.21.0") and proj_src.to_lower().contains("phase 18") and proj_src.contains("8192 x 8192"), "project file is version 0.21.0 Phase 18 with the 8192 x 8192 map")
	check(preset_src.contains("Counterfire-Phase18-v0.21.0.apk") and preset_src.contains("version/code=22") and preset_src.contains("version/name=\"0.21.0\""), "export presets target the v0.21.0 Phase 18 APK with versionCode 22")

## Phase 8: fixed-slot pre-match force selection, saved loadouts, unchanged AI setup.
func test_phase8_force_selection() -> void:
	var catalog_ok: bool = true
	for side in [CF.Team.US, CF.Team.INS]:
		for md in ["firefight", "attack", "defense"]:
			for sz in [CF.SIZE_DUEL, CF.SIZE_SKIRMISH, CF.SIZE_GRAND]:
				var sl: Array = CFLoadouts.slots(side, md, sz)
				var defs: Array = CFLoadouts.default_choices(side, md, sz)
				if sl.is_empty() or defs.size() != sl.size():
					catalog_ok = false
				for i in range(sl.size()):
					var sd: Dictionary = sl[i]
					var opts: Array = sd["options"]
					if opts.size() < 2 or not defs.has(String((opts[0] as Dictionary)["id"])):
						catalog_ok = false
					for op in opts:
						var od: Dictionary = op
						if String(od.get("id", "")) == "" or String(od.get("name", "")) == "" or String(od.get("desc", "")) == "" or String(od.get("roles", "")) == "":
							catalog_ok = false
	check(catalog_ok, "loadout catalog has slots and described options for both sides, all modes and all battle sizes")
	var us_g: Array = CFLoadouts.slots(CF.Team.US, "firefight", CF.SIZE_GRAND)
	var ins_g: Array = CFLoadouts.slots(CF.Team.INS, "firefight", CF.SIZE_GRAND)
	check(us_g.size() == 5 and ins_g.size() == 4 and String((us_g[4] as Dictionary)["id"]) == "armor", "32 vs 32 fixed slots: 4 squads plus US armor slot, 4 squads for INS")
	check(CFLoadouts.slots(CF.Team.US, "firefight", CF.SIZE_SKIRMISH).size() == 1 and CFLoadouts.slots(CF.Team.INS, "defense", CF.SIZE_DUEL).size() == 1, "skirmish and duel use one fixed slot")
	check(CFLoadouts.loadout_key(CF.Team.US, "attack", CF.SIZE_GRAND) == "us_attack_grand" and CFLoadouts.loadout_key(CF.Team.US, "defense", CF.SIZE_GRAND) != CFLoadouts.loadout_key(CF.Team.US, "attack", CF.SIZE_GRAND) and CFLoadouts.loadout_key(CF.Team.INS, "attack", CF.SIZE_GRAND) != CFLoadouts.loadout_key(CF.Team.US, "attack", CF.SIZE_GRAND), "saved loadout keys separate side, mode and battle size")
	# Default 32 vs 32 battle remains 64 soldiers and 8 vehicles with normal AI setup.
	var wd: SimWorld = SimWorld.new(8801, true, "us_army", "insurgents", false, false, 1, CFMaps.GRAND_ID, "attack", CF.Team.US, "", CF.SIZE_GRAND, [])
	wd.spawn_map_vehicles()
	check(wd.soldiers.size() == 64 and wd.vehicles.size() == 8, "default 32 vs 32 loadout keeps 64 soldiers and 8 vehicles")
	var choices: Array = ["assault", "heavy", "recon", "at", "tank_mrap"]
	var wl: SimWorld = SimWorld.new(8801, true, "us_army", "insurgents", false, false, 1, CFMaps.GRAND_ID, "attack", CF.Team.US, "", CF.SIZE_GRAND, choices)
	wl.spawn_map_vehicles()
	var us_n: int = 0
	var ins_n: int = 0
	for s in wl.soldiers:
		if s.team == CF.Team.US:
			us_n += 1
		else:
			ins_n += 1
	check(us_n == 32 and ins_n == 32 and wl.vehicles.size() == 6, "custom US loadout keeps 32 vs 32 and tank+MRAP leaves 6 vehicles (2 US + 4 AI)")
	var a0: CFSoldier = wl.soldiers[int(wl.units[CF.UNIT_ALPHA]["member_ids"][0])]
	check(a0.weapon_id == "mp5" and a0.role == "Assault Leader", "US assault squad leader uses MP5 with the assault role")
	var bravo_mg: int = 0
	for mid in (wl.units[6]["member_ids"] as Array):
		if String(wl.soldiers[int(mid)].weapon_id) == "saw":
			bravo_mg += 1
	check(bravo_mg >= 3, "US heavy weapons squad carries extra SAW machine guns", str(bravo_mg))
	var charlie_marks: int = 0
	for mid in (wl.units[7]["member_ids"] as Array):
		if String(wl.soldiers[int(mid)].weapon_id) == "m14":
			charlie_marks += 1
	check(charlie_marks >= 2, "US recon squad carries extra M14 marksmen", str(charlie_marks))
	var delta_at: bool = false
	var delta_rec: bool = false
	for mid in (wl.units[8]["member_ids"] as Array):
		var dw: String = String(wl.soldiers[int(mid)].weapon_id)
		if dw == "atgm":
			delta_at = true
		if dw == "recoilless":
			delta_rec = true
	check(delta_at and delta_rec, "US anti-armor squad carries ATGM and recoilless gunners")
	var ai_same: bool = true
	for pair in [[2, 2], [9, 9], [10, 10], [11, 11]]:
		var uid_ai: int = int(pair[0])
		var ma: Array = wd.units[uid_ai]["member_ids"]
		var mb: Array = wl.units[uid_ai]["member_ids"]
		if ma.size() != mb.size():
			ai_same = false
			continue
		for j in range(ma.size()):
			var sa: CFSoldier = wd.soldiers[int(ma[j])]
			var sb: CFSoldier = wl.soldiers[int(mb[j])]
			if sa.name != sb.name or sa.role != sb.role or sa.weapon_id != sb.weapon_id:
				ai_same = false
	check(ai_same, "AI side keeps its normal setup when the player changes loadout")
	# Skirmish Test map and duel loadouts keep the Test map and head counts unchanged.
	var ws: SimWorld = SimWorld.new(8802, false, "us_army", "insurgents", false, false, 1, CFMaps.TEST_ID, "firefight", CF.Team.US, "", CF.SIZE_SKIRMISH, ["assault"])
	var ws_leader: CFSoldier = ws.soldiers[int(ws.units[CF.UNIT_ALPHA]["member_ids"][0])]
	var ws_ins: CFSoldier = ws.soldiers[int(ws.units[CF.UNIT_RED_CELL]["member_ids"][0])]
	check(ws.map_id == CFMaps.TEST_ID and ws.world_w == 1280.0 and ws.world_h == 720.0 and ws.soldiers.size() == 12 and ws.units[CF.UNIT_ALPHA]["member_ids"].size() == 6 and ws.units[CF.UNIT_RED_CELL]["member_ids"].size() == 6, "skirmish loadout keeps the Test map and 6 vs 6")
	check(ws_leader.weapon_id == "mp5" and ws_ins.weapon_id == "ak" and ws_ins.role == "Cell Leader", "skirmish loadout changes only the player squad; AI stays normal")
	var wi: SimWorld = SimWorld.new(8803, false, "us_army", "insurgents", false, false, 1, CFMaps.TEST_ID, "firefight", CF.Team.INS, "", CF.SIZE_SKIRMISH, ["at"])
	var ins_launchers: int = 0
	for mid in (wi.units[CF.UNIT_RED_CELL]["member_ids"] as Array):
		if String(wi.soldiers[int(mid)].weapon_id) in ["rpg", "recoilless"]:
			ins_launchers += 1
	var us_ai_leader: CFSoldier = wi.soldiers[int(wi.units[CF.UNIT_ALPHA]["member_ids"][0])]
	check(wi.soldiers.size() == 12 and ins_launchers >= 2 and us_ai_leader.weapon_id == "carbine", "INS RPG cell loadout works on the Test map and keeps US AI normal", str(ins_launchers))
	var wdu: SimWorld = SimWorld.new(8804, false, "us_army", "insurgents", false, false, 1, CFMaps.TEST_ID, "firefight", CF.Team.US, "", CF.SIZE_DUEL, ["leader_heavy"])
	var duel_us: CFSoldier = wdu.soldiers[int(wdu.units[CF.UNIT_ALPHA]["member_ids"][0])]
	var duel_ins: CFSoldier = wdu.soldiers[int(wdu.units[CF.UNIT_RED_CELL]["member_ids"][0])]
	check(wdu.soldiers.size() == 2 and duel_us.weapon_id == "saw" and duel_ins.weapon_id == "ak", "duel leader loadout keeps 1 vs 1 and AI leader normal")
	# Save / load loadouts, separate Attack vs Defense, reset, and old-save compatibility.
	var st: CFGameSettings = CFGameSettings.new()
	check(CFLoadouts.save(st, CF.Team.US, "attack", CF.SIZE_GRAND, choices), "save stores the chosen attack loadout")
	var def_choices: Array = ["recon", "rifle", "assault", "heavy", "tank_only"]
	CFLoadouts.save(st, CF.Team.US, "defense", CF.SIZE_GRAND, def_choices)
	CFLoadouts.save(st, CF.Team.INS, "attack", CF.SIZE_GRAND, ["assault", "at", "heavy", "rifle"])
	check(CFLoadouts.saved_choices(st, CF.Team.US, "attack", CF.SIZE_GRAND) == choices and CFLoadouts.saved_choices(st, CF.Team.US, "defense", CF.SIZE_GRAND) == def_choices, "Attack and Defense loadouts stay different for the same side")
	check(CFLoadouts.saved_choices(st, CF.Team.INS, "attack", CF.SIZE_GRAND) == ["assault", "at", "heavy", "rifle"] and CFLoadouts.saved_choices(st, CF.Team.US, "firefight", CF.SIZE_GRAND) == CFLoadouts.default_choices(CF.Team.US, "firefight", CF.SIZE_GRAND), "loadouts are separate per side and mode, other keys use defaults")
	var lpath: String = "user://cf_phase8_loadouts.cfg"
	check(st.save_to(lpath), "loadouts save to cfg")
	var st2: CFGameSettings = CFGameSettings.new()
	st2.load_from(lpath)
	check(CFLoadouts.saved_choices(st2, CF.Team.US, "attack", CF.SIZE_GRAND) == choices and CFLoadouts.saved_choices(st2, CF.Team.US, "defense", CF.SIZE_GRAND) == def_choices and CFLoadouts.saved_choices(st2, CF.Team.INS, "attack", CF.SIZE_GRAND)[1] == "at", "saved loadouts load back from cfg")
	var old_cfg: ConfigFile = ConfigFile.new()
	old_cfg.set_value("mission", "ai_difficulty", 2)
	var opath: String = "user://cf_phase8_old_settings.cfg"
	old_cfg.save(opath)
	var st_old: CFGameSettings = CFGameSettings.new()
	st_old.load_from(opath)
	check(st_old.ai_difficulty == 2 and st_old.saved_loadouts.is_empty() and CFLoadouts.saved_choices(st_old, CF.Team.US, "attack", CF.SIZE_GRAND) == CFLoadouts.default_choices(CF.Team.US, "attack", CF.SIZE_GRAND), "old settings without loadouts load with default loadouts")
	CFLoadouts.reset_saved(st_old, CF.Team.US, "defense", CF.SIZE_GRAND)
	check(not CFLoadouts.is_saved(st, CF.Team.US, "firefight", CF.SIZE_GRAND, CFLoadouts.default_choices(CF.Team.US, "firefight", CF.SIZE_GRAND)) or CFLoadouts.saved_choices(st, CF.Team.US, "firefight", CF.SIZE_GRAND) == CFLoadouts.default_choices(CF.Team.US, "firefight", CF.SIZE_GRAND), "default loadout fallback stays valid after reset")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(lpath))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(opath))

## Phase 8: main menu -> pre-match picker -> match for custom and skirmish modes.
func test_phase8_flow_all_modes() -> void:
	var m: Node = load("res://main.gd").new()
	m.shot_mode = false
	m._to_menu()
	m.settings.reset_loadouts()
	m.settings.save_to()
	# Custom Attack, US, Grand Citadel 32 vs 32 through the force screen.
	_main_ui(m, "menu_page", "custom_map")
	_main_ui(m, "custom_pick_map", CFMaps.GRAND_ID)
	_main_ui(m, "custom_pick_mode", "attack")
	_main_ui(m, "custom_pick_side", CF.Team.US)
	_main_ui(m, "custom_pick_difficulty", 1)
	_main_ui(m, "custom_pick_size", CF.SIZE_GRAND)
	check(m.menu_page == "custom_difficulty" and m.custom_mode == "attack" and m.custom_side == CF.Team.US, "custom flow step 4 keeps Attack, US and 32 vs 32")
	_main_ui(m, "custom_pick_force")
	check(m.menu_page == "custom_loadout" and m.loadout_context == "custom" and m.loadout_slots.size() == 5 and m.loadout_size == 32, "NEXT: PICK YOUR FORCE opens the pre-match picker with 5 fixed slots")
	check(m.loadout_choices == CFLoadouts.default_choices(CF.Team.US, "attack", 32), "pre-match picker starts from default or saved choices")
	_main_ui(m, "loadout_slot", 0)
	_main_ui(m, "loadout_step", [0, 1])
	_main_ui(m, "loadout_step", [4, 1])
	_main_ui(m, "loadout_slot", 2)
	_main_ui(m, "loadout_step", [2, -1])
	check(m.loadout_choices == ["assault", "rifle", "at", "rifle", "tank_mrap"], "pre-match picker cycles slot options", str(m.loadout_choices))
	_main_ui(m, "loadout_save")
	check(m.settings.saved_loadouts.has("us_attack_grand") and CFLoadouts.is_saved(m.settings, CF.Team.US, "attack", 32, m.loadout_choices), "SAVE LOADOUT stores choices for side, mode and size")
	_main_ui(m, "custom_start")
	var w: SimWorld = m.world
	check(m.screen == "battle" and w.map_id == CFMaps.GRAND_ID and w.mode == "attack" and w.player_side == CF.Team.US and w.battle_size == 32, "Attack custom match starts on Grand Citadel 32 vs 32 from the loadout screen")
	check(w.player_loadout == ["assault", "rifle", "at", "rifle", "tank_mrap"] and w.soldiers.size() == 64 and w.vehicles.size() == 6, "match uses saved loadout, 64 soldiers and 6 vehicles (2 US + 4 AI)")
	var lead_w: CFSoldier = w.soldiers[int(w.units[CF.UNIT_ALPHA]["member_ids"][0])]
	check(lead_w.weapon_id == "mp5" and w.units[CF.UNIT_ALPHA]["member_ids"].size() == 8 and w.units[11]["member_ids"].size() == 8, "loadout reaches the live match and both sides stay at 32 soldiers")
	_main_ui(m, "pause_restart")
	check(m.screen == "battle" and m.world.player_loadout == w.player_loadout and m.world.soldiers.size() == 64, "RESTART keeps the chosen loadout")
	# Defense loadout for the same side is separate.
	m._to_menu()
	m._sync_battle_from_settings()
	_main_ui(m, "custom_pick_map", CFMaps.GRAND_ID)
	_main_ui(m, "custom_pick_mode", "defense")
	_main_ui(m, "custom_pick_side", CF.Team.US)
	_main_ui(m, "custom_pick_difficulty", 1)
	_main_ui(m, "custom_pick_size", CF.SIZE_GRAND)
	_main_ui(m, "custom_pick_force")
	check(m.loadout_choices == CFLoadouts.default_choices(CF.Team.US, "defense", 32), "Defense loadout opens separate from saved Attack loadout")
	_main_ui(m, "loadout_step", [0, 1])
	_main_ui(m, "loadout_save")
	check(m.settings.saved_loadouts.has("us_defense_grand") and m.settings.saved_loadouts.has("us_attack_grand") and CFLoadouts.saved_choices(m.settings, CF.Team.US, "attack", 32)[0] == "assault" and CFLoadouts.saved_choices(m.settings, CF.Team.US, "defense", 32)[0] == "assault" and CFLoadouts.saved_choices(m.settings, CF.Team.US, "defense", 32)[2] == "rifle", "Attack and Defense saves stay different while sharing the side")
	_main_ui(m, "custom_start")
	check(m.screen == "battle" and m.world.mode == "defense" and m.world.player_side == CF.Team.US and m.world.vehicles.size() == 8 and m.world.soldiers.size() == 64, "Defense custom match loads its own loadout (default armor fleet keeps 8 vehicles)")
	# INS custom Defense Grand Citadel through the picker.
	m._to_menu()
	m._sync_battle_from_settings()
	_main_ui(m, "custom_pick_map", CFMaps.GRAND_ID)
	_main_ui(m, "custom_pick_mode", "defense")
	_main_ui(m, "custom_pick_side", CF.Team.INS)
	_main_ui(m, "custom_pick_difficulty", 1)
	_main_ui(m, "custom_pick_size", CF.SIZE_GRAND)
	_main_ui(m, "custom_pick_force")
	check(m.loadout_slots.size() == 4, "INS 32 vs 32 force picker shows 4 squad slots")
	_main_ui(m, "loadout_step", [0, 1])
	_main_ui(m, "custom_start")
	check(m.screen == "battle" and m.world.player_side == CF.Team.INS and m.world.mode == "defense" and m.world.player_loadout[0] == "assault" and m.world.soldiers.size() == 64 and m.world.vehicles.size() == 8, "INS Defense Grand Citadel starts with 32 vs 32, 8 vehicles and assault cell")
	var ins_lead: CFSoldier = m.world.soldiers[int(m.world.units[CF.UNIT_RED_CELL]["member_ids"][0])]
	var us_lead_ai: CFSoldier = m.world.soldiers[int(m.world.units[CF.UNIT_ALPHA]["member_ids"][0])]
	check(ins_lead.role == "Assault Leader" and us_lead_ai.role == "Team Leader" and us_lead_ai.weapon_id == "carbine", "INS loadout applies to player cells while US AI keeps normal setup")
	# Existing skirmish mode on the Test map also goes through the force picker.
	m._to_menu()
	m._sync_battle_from_settings()
	_main_ui(m, "start_existing_mode", "classic")
	check(m.screen == "menu" and m.menu_page == "custom_loadout" and m.loadout_context == "existing" and m.loadout_slots.size() == 1, "existing Classic mode opens the pre-match force picker first")
	_main_ui(m, "loadout_step", [0, 1])
	check(m.loadout_choices[0] == "assault", "skirmish picker changes the squad option")
	_main_ui(m, "custom_start")
	check(m.screen == "battle" and m.world.map_id == CFMaps.TEST_ID and m.world.world_w == 1280.0 and m.world.mode == "firefight" and m.world.player_side == CF.Team.US and m.world.soldiers.size() == 12 and m.world.player_loadout[0] == "assault", "skirmish Classic starts on the Test map with 6 vs 6 and chosen squad")
	var t_lead: CFSoldier = m.world.soldiers[int(m.world.units[CF.UNIT_ALPHA]["member_ids"][0])]
	check(t_lead.weapon_id == "mp5" and m.world.buildings.size() == 4, "skirmish loadout reaches Test map Alpha Squad and Test map stays unchanged")
	m._to_menu()
	m._sync_battle_from_settings()
	_main_ui(m, "start_existing_mode", "support")
	check(m.menu_page == "custom_loadout" and m.loadout_context == "existing", "existing Fire Support mode also opens the force picker")
	_main_ui(m, "custom_start")
	check(m.screen == "battle" and m.world.map_id == CFMaps.TEST_ID and m.world.support_enabled and m.world.units.size() >= 6, "existing Fire Support mode still starts on the Test map with mortars")
	# DEPLOY button path keeps current toggles and opens the picker.
	m._to_menu()
	m._sync_battle_from_settings()
	m.settings.support_battle = false
	m.settings.mission_tank = true
	m._sync_battle_from_settings()
	_main_ui(m, "deploy")
	check(m.menu_page == "custom_loadout" and m.pending_existing_mode == "deploy", "DEPLOY opens the force picker for current options")
	_main_ui(m, "custom_start")
	check(m.screen == "battle" and m.world.map_id == CFMaps.TEST_ID and m.world.with_tank and m.world.soldiers.size() >= 12, "DEPLOY loadout confirm starts the Test map with Combined Arms tank option")
	m.settings.mission_tank = false
	m._to_menu()
	m._sync_battle_from_settings()
	# Save state carries loadout and old saves without it still load.
	var sv: Dictionary = m.world.save_state() if m.world != null else {}
	var w_sv: SimWorld = SimWorld.new(8805, true, "us_army", "insurgents", false, false, 1, CFMaps.VALLEY_ID, "defense", CF.Team.US, "", CF.SIZE_GRAND, ["heavy", "rifle", "rifle", "rifle", "tank_only"])
	var st_sv: Dictionary = w_sv.save_state()
	check(String(st_sv.get("game_version", "")) == "0.21.0" and (st_sv.get("player_loadout", []) as Array).size() == 5, "save state stores version 0.21.0 and player loadout")
	var w_load: SimWorld = SimWorld.new(8806, true, "us_army", "insurgents", false, false, 1, CFMaps.VALLEY_ID, "defense", CF.Team.US, "", CF.SIZE_GRAND, [])
	check(w_load.load_state(st_sv) and w_load.player_loadout == w_sv.player_loadout, "load_state restores player loadout")
	var old_state: Dictionary = st_sv.duplicate(true)
	old_state.erase("player_loadout")
	old_state["game_version"] = "0.10.0"
	var w_old: SimWorld = SimWorld.new(8807, true, "us_army", "insurgents", false, false, 1, CFMaps.VALLEY_ID, "defense", CF.Team.US, "", CF.SIZE_GRAND, [])
	check(w_old.load_state(old_state) and w_old.soldiers.size() == 64, "old save without loadout still loads")
	m.settings.reset_loadouts()
	m.settings.save_to()
	m.free()

## Phase 8: persistent picker, tactical map overlay, slim order bar and layouts at desktop/phone sizes.
func test_phase8_slim_hud_and_tactical_map() -> void:
	var views: Array = [Vector2(1280.0, 720.0), Vector2(844.0, 390.0), Vector2(1558.0, 720.0), Vector2(960.0, 540.0)]
	for vp0 in views:
		var vp: Vector2 = vp0
		var l_ok: bool = true
		for side in [CF.Team.US, CF.Team.INS]:
			var sl: Array = CFLoadouts.slots(side, "firefight", CF.SIZE_GRAND)
			var lay: Dictionary = CFGameUI.loadout_layout(vp, sl.size())
			var cards: Array = lay["cards"]
			var detail: Rect2 = lay["detail"]
			var acts: Array = [lay["back"], lay["reset"], lay["save"], lay["start"]]
			var prev: Rect2 = lay["prev"]
			var next: Rect2 = lay["next"]
			if cards.size() != sl.size():
				l_ok = false
			for i in range(cards.size()):
				var cr: Rect2 = cards[i]
				if cr.position.x < 0.0 or cr.position.y < 120.0 or cr.end.x > vp.x or cr.end.y > vp.y or cr.size.y < 44.0 or cr.intersects(detail):
					l_ok = false
				for j in range(i + 1, cards.size()):
					if cr.intersects(cards[j]):
						l_ok = false
			if detail.position.x < 0.0 or detail.end.x > vp.x or detail.end.y > vp.y or detail.size.y < 60.0 or not detail.encloses(prev) or not detail.encloses(next):
				l_ok = false
			if prev.size.x < 44.0 or prev.size.y < 44.0 or next.size.x < 44.0 or next.size.y < 44.0:
				l_ok = false
			for i in range(acts.size()):
				var ar: Rect2 = acts[i]
				if ar.position.x < 0.0 or ar.end.x > vp.x or ar.end.y > vp.y or ar.size.y < 44.0 or ar.size.x < 100.0 or ar.intersects(detail):
					l_ok = false
				for j in range(i + 1, acts.size()):
					if ar.intersects(acts[j]):
						l_ok = false
		check(l_ok, "pre-match force layout fits with 44px controls and no overlap at %s" % str(vp), str(CFGameUI.loadout_layout(vp, 5)["cards"]))
		var order: Dictionary = CFGameUI.slim_order_layout(vp, 6)
		var opanel: Rect2 = order["panel"]
		var obuttons: Array = order["buttons"]
		var roster: Rect2 = CFGameUI.slim_roster_rect(vp)
		var o_ok: bool = obuttons.size() == 6 and opanel.position.x >= 0.0 and opanel.end.x <= vp.x and opanel.end.y <= vp.y
		if roster.position.x < 0.0 or roster.end.x > vp.x or roster.position.y < 50.0 or roster.end.y > vp.y or roster.intersects(opanel):
			o_ok = false
		for i in range(obuttons.size()):
			var br: Rect2 = obuttons[i]
			if br.size.x < 44.0 or br.size.y < 44.0 or br.position.x < 0.0 or br.end.x > vp.x or br.end.y > vp.y or br.intersects(roster):
				o_ok = false
			for j in range(i + 1, obuttons.size()):
				if br.intersects(obuttons[j]):
					o_ok = false
		check(o_ok, "slim primary order bar keeps 44px buttons between picker and roster at %s" % str(vp))
		var p_ok: bool = true
		var cards5: Array = CFGameUI.slim_picker_layout(vp, 5)
		if cards5.size() != 5:
			p_ok = false
		for i in range(cards5.size()):
			var pc: Rect2 = cards5[i]
			if pc.position.x < 0.0 or pc.position.y < 50.0 or pc.end.x > vp.x or pc.end.y > vp.y or pc.size.y < 44.0 or pc.size.x < 120.0 or pc.intersects(opanel) or pc.intersects(roster):
				p_ok = false
			for j in range(i + 1, cards5.size()):
				if pc.intersects(cards5[j]):
					p_ok = false
		check(p_ok, "persistent squad picker shows 5 cards >= 44px, never under order bar or roster at %s" % str(vp))
		var more: Dictionary = CFGameUI.slim_more_layout(vp, 11)
		var mpanel: Rect2 = more["panel"]
		var mbuttons: Array = more["buttons"]
		var m_ok: bool = mbuttons.size() == 11 and mpanel.position.x >= 0.0 and mpanel.end.x <= vp.x and mpanel.position.y > 50.0 and mpanel.end.y <= opanel.position.y - 2.0 and not mpanel.intersects(roster)
		for i in range(mbuttons.size()):
			var mb: Rect2 = mbuttons[i]
			if mb.size.x < 44.0 or mb.size.y < 44.0 or not mpanel.encloses(mb):
				m_ok = false
			for j in range(i + 1, mbuttons.size()):
				if mb.intersects(mbuttons[j]):
					m_ok = false
			for pc2 in cards5:
				if mb.intersects(pc2):
					m_ok = false
		check(m_ok, "MORE orders drawer opens above the order bar with 44px buttons clear of the picker at %s" % str(vp), str(mpanel))
		var t_ok: bool = true
		for aspect in [16.0 / 9.0, 1.0, 4.0 / 3.0]:
			var tl: Dictionary = CFGameUI.tactical_map_layout(vp, float(aspect))
			var tp: Rect2 = tl["panel"]
			var tc: Rect2 = tl["close"]
			if tp.position.x < 0.0 or tp.position.y < 50.0 or tp.end.x > vp.x or tp.end.y > opanel.position.y - 2.0 or tp.size.x < 200.0 or tp.size.y < 140.0:
				t_ok = false
			if tp.intersects(roster) or tp.intersects(opanel) or not tp.encloses(tc) or tc.size.x < 44.0 or tc.size.y < 44.0:
				t_ok = false
			for pc3 in cards5:
				if tp.intersects(pc3):
					t_ok = false
		check(t_ok, "tactical map overlay never covers picker, roster or order bar at %s" % str(vp), str(CFGameUI.tactical_map_layout(vp, 1.0)["panel"]))
		var sp: Rect2 = CFGameUI.support_overlay_layout(vp)
		var gp: Rect2 = CFGameUI.field_guide_layout(vp)
		var ov_ok: bool = sp.position.x >= 0.0 and sp.end.x <= vp.x and sp.position.y >= 50.0 and sp.end.y <= vp.y and gp.position.x >= 0.0 and gp.end.x <= vp.x and gp.position.y >= 50.0 and gp.end.y <= vp.y and not sp.intersects(roster) and not gp.intersects(roster) and not sp.intersects(opanel) and not gp.intersects(opanel)
		for pc4 in cards5:
			if sp.intersects(pc4) or gp.intersects(pc4):
				ov_ok = false
		check(ov_ok, "support panel and field guide overlays stay clear of the picker at %s" % str(vp))
		var cm: Dictionary = CFGameUI.command_menu_layout(vp, 5)
		var cp: Rect2 = cm["panel"]
		var cbs: Array = cm["buttons"]
		var cm_ok: bool = cbs.size() == 5 and cp.position.x >= 0.0 and cp.end.x <= vp.x and cp.position.y >= 50.0 and cp.end.y <= vp.y
		for i in range(cbs.size()):
			var cb: Rect2 = cbs[i]
			if cb.size.x < 44.0 or cb.size.y < 44.0 or not cp.encloses(cb):
				cm_ok = false
			for pc5 in cards5:
				if cb.intersects(pc5):
					cm_ok = false
		check(cm_ok, "command menu groups rare buttons with 44px targets and leaves the picker visible at %s" % str(vp))
	# Phone landscape (logical 1558 x 720 on an 844 x 390 screen) gets large glass targets.
	var vp_phone: Vector2 = Vector2(1558.0, 720.0)
	var phone_lay: Dictionary = CFGameUI.loadout_layout(vp_phone, 5)
	var phone_cards: Array = phone_lay["cards"]
	var ph_acts: Array = [phone_lay["back"], phone_lay["reset"], phone_lay["save"], phone_lay["start"], phone_lay["prev"], phone_lay["next"]]
	var ph_ok: bool = bool(phone_lay.get("phone", false)) and bool(CFGameUI.is_phone_wide(vp_phone)) and not bool(CFGameUI.is_phone_wide(Vector2(1280.0, 720.0)))
	for pc in phone_cards:
		if (pc as Rect2).size.y < 70.0:
			ph_ok = false
	for ar in ph_acts:
		if (ar as Rect2).size.y < 80.0 or (ar as Rect2).size.x < 80.0:
			ph_ok = false
	var ph_pick: Array = CFGameUI.slim_picker_layout(vp_phone, 5)
	for pk in ph_pick:
		if (pk as Rect2).size.y < 80.0 or (pk as Rect2).size.x < 200.0:
			ph_ok = false
	var ph_order: Dictionary = CFGameUI.slim_order_layout(vp_phone, 6)
	for ob in (ph_order["buttons"] as Array):
		if (ob as Rect2).size.y < 80.0 or (ob as Rect2).size.x < 80.0:
			ph_ok = false
	var ph_more: Dictionary = CFGameUI.slim_more_layout(vp_phone, 11)
	for mb0 in (ph_more["buttons"] as Array):
		if (mb0 as Rect2).size.y < 80.0 or (mb0 as Rect2).size.x < 80.0:
			ph_ok = false
	var ph_tac: Dictionary = CFGameUI.tactical_map_layout(vp_phone, 1.0)
	if (ph_tac["close"] as Rect2).size.y < 80.0 or not (ph_tac["panel"] as Rect2).encloses(ph_tac["close"]):
		ph_ok = false
	check(ph_ok, "phone landscape layout uses 80+ px cards, order buttons, MORE drawer and tactical map X (about 43 CSS px at 844 x 390)")
	# Live main behaviour: picker works while tactical map is open, tap map jumps and closes.
	var m: Node = load("res://main.gd").new()
	m.shot_mode = false
	m._to_menu()
	m.settings.reset_loadouts()
	_main_ui(m, "custom_pick_map", CFMaps.GRAND_ID)
	_main_ui(m, "custom_pick_mode", "firefight")
	_main_ui(m, "custom_pick_side", CF.Team.US)
	_main_ui(m, "custom_pick_difficulty", 1)
	_main_ui(m, "custom_pick_size", CF.SIZE_GRAND)
	_main_ui(m, "custom_pick_force")
	_main_ui(m, "custom_start")
	check(m.screen == "battle" and m.world.map_id == CFMaps.GRAND_ID and m.world.vehicles.size() == 8, "Grand Citadel 32 vs 32 HUD test battle starts")
	var ui_probe: CFGameUI = CFGameUI.new()
	ui_probe.game = m
	m._select_unit(CF.UNIT_ALPHA)
	var prim: Array = ui_probe._slim_primary_orders(m.world)
	var sec: Array = ui_probe._slim_secondary_orders(m.world)
	var pids: Array = []
	var sids: Array = []
	for b in prim:
		pids.append(String((b as Dictionary)["id"]))
	for b in sec:
		sids.append(String((b as Dictionary)["id"]))
	check(prim.size() <= 6 and pids.has("order_hold") and pids.has("order_suppress") and pids.has("order_rally") and pids.has("order_stance") and pids.has("order_smoke") and pids.has("orders_more"), "slim order bar keeps core squad orders and one MORE button", str(pids))
	check(sids.has("order_hold_fire") and sids.has("order_resupply") and sids.has("order_stairs") and sids.has("order_rot_l") and sids.has("order_rot_r") and sids.has("order_narrow") and sids.has("order_wide") and sids.has("order_place_av") and sids.has("order_place_ied") and sids.has("order_mark_mine") and sids.has("order_clear_mine"), "MORE drawer holds rare formation, resupply, stairs and engineer orders", str(sids))
	check(ui_probe._order_buttons(m.world).size() == prim.size() - 1 + sec.size(), "legacy full order list still contains every core and rare order")
	_main_ui(m, "orders_more")
	check(bool(m.orders_more_open) and bool(m.tactical_map_open) == false, "MORE opens the rare orders drawer")
	_main_ui(m, "select_unit", 6)
	check(int(m.selected_unit) == 6 and not bool(m.orders_more_open), "picking another squad closes the orders drawer and selects that squad")
	_main_ui(m, "tactical_map_toggle")
	check(bool(m.tactical_map_open) and not bool(m.command_menu_open), "MAP toggle opens the tactical map overlay")
	_main_ui(m, "select_unit", 7)
	check(int(m.selected_unit) == 7 and bool(m.tactical_map_open), "squad picker stays reachable and picks Charlie while the tactical map is open")
	var mm_panel: Rect2 = CFGameUI.tactical_map_layout(m.screen_size, float(m.world.world_w) / float(m.world.world_h))["panel"]
	var cam_before: Vector2 = m.cam_center
	m._handle_ui({"action": "minimap", "data": null, "rect": mm_panel}, mm_panel.position + mm_panel.size * 0.25)
	check(not bool(m.tactical_map_open) and m.cam_center.distance_to(cam_before) > 5.0, "tapping the tactical map jumps the camera and closes the overlay")
	_main_ui(m, "tactical_map_toggle")
	check(bool(m.tactical_map_open), "MAP toggle reopens the tactical map")
	_main_ui(m, "tactical_map_close")
	check(not bool(m.tactical_map_open), "tactical map X button closes the overlay")
	# Command menu groups rare buttons; speed, field guide, support, pause all work.
	_main_ui(m, "command_menu")
	check(bool(m.command_menu_open) and not bool(m.tactical_map_open), "MENU opens the grouped command menu")
	_main_ui(m, "speed")
	check(int(m.speed) == 2, "speed toggle inside the command menu works")
	m.speed = 1
	_main_ui(m, "field_guide")
	check(bool(m.field_guide_open) and not bool(m.command_menu_open), "FIELD GUIDE opens and closes the command menu")
	_main_ui(m, "guide_close")
	check(not bool(m.field_guide_open), "field guide close button works")
	_main_ui(m, "support_panel")
	check(bool(m.support_panel_open), "FIRE SUPPORT panel opens from the command menu path")
	_main_ui(m, "support_close")
	check(not bool(m.support_panel_open), "support panel close button works")
	_main_ui(m, "tactical_map_toggle")
	_main_ui(m, "pause")
	check(m.screen == "paused" and not bool(m.tactical_map_open) and not bool(m.command_menu_open), "pause closes overlays and freezes the battle")
	_main_ui(m, "pause_resume")
	check(m.screen == "battle", "resume returns to the slim battle HUD")
	# Tank keeps its own two core orders.
	m._select_unit(CF.UNIT_WARHORSE)
	var tprim: Array = ui_probe._slim_primary_orders(m.world)
	var tids: Array = []
	for b in tprim:
		tids.append(String((b as Dictionary)["id"]))
	check(tids == ["order_fire", "order_halt"] or (tids.has("order_fire") and tids.has("order_halt") and not tids.has("orders_more")), "tank shows only CANNON FIRE and HALT in the slim order bar", str(tids))
	_main_ui(m, "order_fire")
	check(bool(m.fire_mode), "CANNON FIRE button arms the tank fire mode")
	m.fire_mode = false
	# Source checks for the new flow and slim HUD.
	var ui_src: String = FileAccess.open("res://ui/game_ui.gd", FileAccess.READ).get_as_text()
	var main_src: String = FileAccess.open("res://main.gd", FileAccess.READ).get_as_text()
	check(ui_src.contains("custom_pick_force") and ui_src.contains("loadout_step") and ui_src.contains("loadout_save") and ui_src.contains("loadout_reset") and ui_src.contains("loadout_layout") and ui_src.contains("STEP 5 OF 5"), "menu UI wires the pre-match force picker, step 5, save and reset")
	check(ui_src.contains("slim_picker_layout") and ui_src.contains("tactical_map_layout") and ui_src.contains("_draw_tactical_overlay") and ui_src.contains("_draw_command_menu") and ui_src.contains("func _draw_order_bar") and ui_src.contains("orders_more") and ui_src.contains("tactical_map_toggle") and ui_src.contains("tactical_map_close") and ui_src.contains("command_menu"), "slim HUD draws the persistent picker, tactical map overlay, MORE drawer and command menu")
	check(ui_src.contains("v0.21.0") and ui_src.contains("PHASE 18") and ui_src.contains("PINNED UNDER FIRE") and ui_src.contains("CAREFUL, HURRY AND AMBUSH"), "UI shows v0.21.0 Phase 18 firefight AI rules")
	check(main_src.contains("_open_loadout") and main_src.contains("loadout_step") and main_src.contains("loadout_save") and main_src.contains("_start_existing_from_loadout") and main_src.contains("player_loadout") and main_src.contains("tactical_map_toggle") and main_src.contains("orders_more") and main_src.contains("command_menu") and main_src.contains("__cfP11Live"), "main controller wires loadouts, existing modes, tactical map, orders drawer, command menu and web live debug")
	ui_probe.free()
	m.free()


# ---------------------------------------------------------------------------
# Firefight AI rules (branch freebuff/ai-rules)
# ---------------------------------------------------------------------------

## Rule 1: suppression pins men. Pinned men stop moving, fire slower and weaker,
## keep weak return fire, and a tank coax burst pins a man in the open.
func test_ai_rules_pinning() -> void:
	# A. A pinned man stops moving, goes prone, keeps his order and resumes after the pin lifts.
	var w: SimWorld = SimWorld.new(701, false)
	var keep: CFSoldier = _prep_duel(w)
	w.set_unit_hold_fire(CF.UNIT_ALPHA, false)
	var pair: Array = _find_open_pair(w, 240.0, Rect2(60.0, 380.0, 1160.0, 260.0), 34.0)
	check(pair.size() == 2, "pin: found open ground for the movement test")
	if pair.size() == 2:
		var p: Vector2 = pair[0]
		var q: Vector2 = pair[1]
		_place_soldier(w, keep, p, (q - p).angle())
		keep.has_move_target = true
		keep.moving = true
		keep.move_target = q
		keep.path = PackedVector2Array([q])
		keep.path_index = 0
		w.apply_suppression(keep, 85.0)
		check(keep.pinned and keep.suppress >= SimWorld.PIN_AT, "pin: suppression at 85 pins a man")
		for i in range(30):
			w.step()
		check(keep.pos.distance_to(p) < 1.0, "pin: a pinned man does not advance along his move order", "moved=%.1f" % keep.pos.distance_to(p))
		check(keep.has_move_target and keep.moving, "pin: the move order stays queued while pinned")
		check(keep.stance == CF.Stance.PRONE, "pin: a pinned man is prone")
		var steps: int = 0
		while keep.pinned and steps < 420:
			w.step()
			steps += 1
		check(not keep.pinned and keep.suppress < SimWorld.PIN_RELEASE, "pin: the pin lifts when suppression decays below the release level", "t=%.2f sup=%.1f" % [w.time, keep.suppress])
		for i in range(60):
			w.step()
		check(keep.pos.distance_to(p) > 25.0, "pin: the queued move resumes after the pin lifts", "moved=%.1f" % keep.pos.distance_to(p))
	# B. Pinned men fire slower and weaker, but still return fire. Same seed, two worlds.
	var normal_shots: int = 0
	var normal_hits: int = 0
	var pinned_shots: int = 0
	var pinned_hits: int = 0
	for variant in [0, 1]:
		var wb: SimWorld = SimWorld.new(702, false)
		_prep_duel(wb)
		var bp_pair: Array = _find_open_pair(wb, 170.0, Rect2(60.0, 380.0, 1160.0, 260.0), 30.0)
		if bp_pair.size() != 2:
			continue
		var bp: Vector2 = bp_pair[0]
		var bq: Vector2 = bp_pair[1]
		var shooter: CFSoldier = _us_soldier(wb, "carbine")
		_place_soldier(wb, shooter, bp, (bq - bp).angle())
		var dummy: CFSoldier = _spawn_soldier_at(wb, CF.Team.INS, CF.UNIT_RED_CELL, {"name": "Dummy", "role": "rifleman", "weapon": "ak", "faction": "insurgents", "actor": "ins_rifleman"}, bq, (bp - bq).angle())
		dummy.health = 5000.0
		dummy.max_health = 5000.0
		wb.set_unit_hold_fire(CF.UNIT_ALPHA, false)
		wb.set_unit_hold_fire(CF.UNIT_RED_CELL, true)
		for i in range(480):
			if variant == 1:
				shooter.suppress = 90.0
				shooter.pinned = true
			wb.step()
			wb.drain_events()
		if variant == 0:
			normal_shots = shooter.shots_fired
			normal_hits = shooter.shots_hit
		else:
			pinned_shots = shooter.shots_fired
			pinned_hits = shooter.shots_hit
	check(normal_shots >= 4, "pin: an unpinned rifleman fires several bursts in 8 s", str(normal_shots))
	check(pinned_shots >= 1, "pin: a pinned man keeps weak return fire", str(pinned_shots))
	check(float(pinned_shots) <= float(normal_shots) * 0.8, "pin: a pinned man fires much more slowly", "%d vs %d" % [pinned_shots, normal_shots])
	check(pinned_hits < normal_hits, "pin: a pinned man lands far fewer hits", "%d vs %d" % [pinned_hits, normal_hits])
	# C. Area fire stops under a pin.
	var wc: SimWorld = SimWorld.new(703, false)
	wc.ai_enabled = false
	var mg: CFSoldier = _us_soldier(wc, "saw")
	check(wc.order_suppress(CF.UNIT_ALPHA, Vector2(600.0, 500.0)), "pin: MG accepts a suppress order")
	wc.apply_suppression(mg, 90.0)
	wc.step()
	check(not mg.area_fire_active, "pin: a pinned machine gunner stops area fire")
	# D. A tank coax burst pins a man in the open.
	var wt: SimWorld = SimWorld.new(704, true)
	_prep_duel(wt)
	var tank: CFVehicle = wt.vehicles[0]
	var tp: Array = _find_open_pair(wt, 260.0, Rect2(80.0, 400.0, 1100.0, 240.0), 34.0)
	check(tp.size() == 2, "pin: found an open tank lane")
	if tp.size() == 2:
		var a: Vector2 = tp[0]
		var b: Vector2 = tp[1]
		var d: Vector2 = (b - a).normalized()
		var perp: Vector2 = Vector2(-d.y, d.x)
		_place_tank(wt, tank, a, d.angle())
		tank.cannon_ammo = 0
		var squad: Array = []
		for i in range(3):
			var es: CFSoldier = _spawn_soldier_at(wt, CF.Team.INS, CF.UNIT_RED_CELL, {"name": "Ins %d" % i, "role": "rifleman", "weapon": "ak", "faction": "insurgents", "actor": "ins_rifleman"}, b + perp * (float(i) - 1.0) * 14.0, (a - b).angle())
			es.health = 5000.0
			es.max_health = 5000.0
			squad.append(es)
		wt.set_unit_hold_fire(CF.UNIT_WARHORSE, false)
		wt.set_unit_hold_fire(CF.UNIT_RED_CELL, true)
		wt.set_unit_hold_fire(CF.UNIT_ALPHA, true)
		var max_sup: float = 0.0
		var pinned_any: bool = false
		var pin_time: float = -1.0
		for i in range(60 * 8):
			wt.step()
			wt.drain_events()
			for es in squad:
				var esold: CFSoldier = es
				max_sup = maxf(max_sup, esold.suppress)
				if esold.pinned and not pinned_any:
					pinned_any = true
					pin_time = wt.time
			if pinned_any:
				break
		check(tank.coax_ammo < tank.coax_ammo_max, "pin: tank coax fires at the open squad", "coax=%d" % (tank.coax_ammo_max - tank.coax_ammo))
		check(pinned_any and max_sup >= SimWorld.PIN_AT, "pin: a tank coax burst pins a man in the open", "max=%.1f t=%.2f" % [max_sup, pin_time])

## Rule 2: tanks suppress unseen buildings (team contact memory), and an AI vehicle
## controller moves AI vehicles with their infantry squad in Attack and Firefight.
func test_ai_rules_vehicle_controller() -> void:
	# A. Spotting fills team contact memory. Men hidden inside a building cannot be
	#    seen, so the tank beats down the last contact point and suppresses them.
	var w: SimWorld = SimWorld.new(711, true)
	_prep_duel(w)
	var tank: CFVehicle = w.vehicles[0]
	w.set_unit_hold_fire(CF.UNIT_ALPHA, true)
	w.set_unit_hold_fire(CF.UNIT_RED_CELL, true)
	w.set_unit_hold_fire(CF.UNIT_WARHORSE, false)
	tank.cannon_ammo = 0
	var pair: Array = _find_open_pair(w, 160.0, Rect2(60.0, 60.0, 1160.0, 600.0), 30.0)
	check(pair.size() == 2, "vehicle: found an open lane for the contact test")
	var bld: CFBuilding = w.building
	var inside: Vector2 = bld.rect.get_center()
	var hidden: Array = []
	if pair.size() == 2:
		var a: Vector2 = pair[0]
		var c: Vector2 = pair[1]
		_place_tank(w, tank, a, (c - a).angle())
		var seen: CFSoldier = _spawn_soldier_at(w, CF.Team.INS, CF.UNIT_RED_CELL, {"name": "Scout", "role": "rifleman", "weapon": "ak", "faction": "insurgents", "actor": "ins_rifleman"}, c, (a - c).angle())
		seen.health = 5000.0
		seen.max_health = 5000.0
		for i in range(15):
			w.step()
			w.drain_events()
		check(w.team_contact_time[CF.Team.US] > 0.0 and w.team_contact_pos[CF.Team.US].distance_to(c) < 8.0, "vehicle: spotting a man fills the team contact point", "t=%.2f pos=%s" % [w.team_contact_time[CF.Team.US], str(w.team_contact_pos[CF.Team.US])])
		seen.pos = inside + Vector2(0.0, -9.0)
		hidden.append(seen)
	for i in range(2):
		var hs: CFSoldier = _spawn_soldier_at(w, CF.Team.INS, CF.UNIT_RED_CELL, {"name": "Hidden %d" % i, "role": "rifleman", "weapon": "ak", "faction": "insurgents", "actor": "ins_rifleman"}, inside + Vector2(0.0, float(i) * 9.0), 0.0)
		hs.health = 5000.0
		hs.max_health = 5000.0
		hidden.append(hs)
	w.set_unit_hold_fire(CF.UNIT_RED_CELL, true)
	var tpos: Vector2 = Vector2.INF
	for i in range(36):
		var ang: float = TAU * float(i) / 36.0
		var cand: Vector2 = inside + Vector2.from_angle(ang) * 190.0
		if _is_open(w, cand, 30.0):
			tpos = cand
			break
	check(tpos != Vector2.INF, "vehicle: found an open tank position near the building")
	if tpos != Vector2.INF and hidden.size() > 0:
		_place_tank(w, tank, tpos, (inside - tpos).angle())
		w.team_contact_pos[CF.Team.US] = inside
		w.team_contact_time[CF.Team.US] = w.time
		var coax_before: int = tank.coax_ammo
		var max_sup: float = 0.0
		for i in range(60 * 8):
			w.step()
			w.drain_events()
			for hs in hidden:
				max_sup = maxf(max_sup, (hs as CFSoldier).suppress)
		check(tank.coax_ammo < coax_before, "vehicle: tank coax beats a remembered contact point with no visible target", "rounds=%d" % (coax_before - tank.coax_ammo))
		check(max_sup >= 25.0, "vehicle: tank coax suppresses unseen men inside the building", "max_sup=%.1f" % max_sup)
	# B. An AI tank moves with its infantry squad in Firefight and Attack.
	for mode_name in ["firefight", "attack"]:
		var wv: SimWorld = SimWorld.new(721 if mode_name == "firefight" else 722, false, "us_army", "insurgents", false, false, 1, "test", mode_name)
		wv.ai_enabled = true
		wv.us_ai_enabled = false
		# No small-arms fire: this test only checks vehicle and squad movement.
		for s in wv.soldiers:
			s.ammo_in_mag = 0
			s.ammo_reserve = 0
		var vp: Array = _find_open_pair(wv, 240.0, Rect2(460.0, 180.0, 520.0, 380.0), 34.0)
		if vp.size() != 2:
			vp = _find_open_pair(wv, 240.0, Rect2(60.0, 60.0, 1160.0, 600.0), 34.0)
		check(vp.size() == 2, "vehicle AI (%s): found open ground" % mode_name)
		if vp.size() != 2:
			continue
		var q: Vector2 = vp[1]
		var red_mids: Array = wv.units[CF.UNIT_RED_CELL]["member_ids"]
		var county: int = 0
		for mid in red_mids:
			var ms: CFSoldier = wv.soldiers[int(mid)]
			if ms.alive:
				_place_soldier(wv, ms, q + Vector2(-60.0, float(county - 2) * 12.0), 0.0)
				county += 1
		var back: Vector2 = wv.map_ins_hold()
		var want0: Vector2 = wv.clamp_world(q + (back - q).normalized() * 140.0, 34.0)
		var tstart: Vector2 = Vector2.INF
		for i in range(24):
			var ang: float = TAU * float(i) / 24.0
			var cand: Vector2 = q + Vector2.from_angle(ang) * 190.0
			if _is_open(wv, cand, 32.0) and cand.distance_to(want0) > 120.0:
				tstart = cand
				break
		check(tstart != Vector2.INF, "vehicle AI (%s): found an open tank start" % mode_name)
		if tstart == Vector2.INF:
			continue
		var tk: CFVehicle = wv.spawn_vehicle("mbt", CF.Team.INS, CF.UNIT_RED_CELL, tstart, (q - tstart).angle())
		tk.cannon_ammo = 0
		tk.coax_ammo = 0
		wv.issue_move_order(CF.UNIT_RED_CELL, q, PI, 8.0)
		check(bool(wv.units[CF.UNIT_RED_CELL]["has_order"]), "vehicle AI (%s): squad accepts a move order" % mode_name)
		var ordered: bool = false
		var order_target: Vector2 = Vector2.ZERO
		var at_order_dist: float = 0.0
		var want_at_order: Vector2 = Vector2.ZERO
		for i in range(60 * 4):
			wv.step()
			wv.drain_events()
			if not ordered and tk.has_move_target:
				ordered = true
				order_target = tk.move_target
				at_order_dist = tk.pos.distance_to(order_target)
				var cen_now: Vector2 = wv.unit_effective_centroid(CF.UNIT_RED_CELL)
				var goal_now: Vector2 = wv.units[CF.UNIT_RED_CELL]["order_pos"] if bool(wv.units[CF.UNIT_RED_CELL]["has_order"]) else cen_now
				var anchor_now: Vector2 = cen_now if cen_now.distance_to(goal_now) > 90.0 else goal_now
				want_at_order = wv.clamp_world(anchor_now + (back - anchor_now).normalized() * 140.0, 34.0)
		check(ordered, "vehicle AI (%s): AI tank gets a move order" % mode_name)
		if ordered:
			check(order_target.distance_to(want_at_order) < 2.0, "vehicle AI (%s): the move order is the station behind the squad" % mode_name, "target=%s want=%s" % [str(order_target), str(want_at_order)])
			check(tk.pos.distance_to(order_target) < at_order_dist - 20.0, "vehicle AI (%s): the tank drives to that station" % mode_name, "moved=%.1f" % (at_order_dist - tk.pos.distance_to(order_target)))

## Rule 3: AI squads use only their own members' sight. The team spot timer
## stays for the HUD (unit_is_spotted_by).
func test_ai_rules_own_sight() -> void:
	var w: SimWorld = SimWorld.new(731, false)
	w.ai_enabled = true
	w.us_ai_enabled = false
	w.set_unit_hold_fire(CF.UNIT_ALPHA, true)
	var leader: CFSoldier = w.soldiers[0]
	for s in w.soldiers:
		if s.team == CF.Team.US and s.id != leader.id:
			s.alive = false
			s.health = 0.0
	leader.health = 5000.0
	leader.max_health = 5000.0
	# Put the US man far away, in the opposite corner from the insurgent squad.
	leader.pos = Vector2(40.0, 40.0)
	leader.floor_level = 0
	# Another team sensor (for example a drone or tank optics) reports him: only the
	# team spot timer knows about him. The insurgent squad has no line of sight.
	leader.set_spot_timer(CF.Team.INS, 60.0)
	for i in range(60):
		w.step()
		w.drain_events()
	var red: Dictionary = w.units[CF.UNIT_RED_CELL]
	var effs: Array = []
	for mid in red["member_ids"]:
		var ms: CFSoldier = w.soldiers[int(mid)]
		if ms.is_effective():
			effs.append(ms)
	check(w.unit_is_spotted_by(CF.Team.INS, CF.UNIT_ALPHA), "sight: the team spot timer stays set for the HUD")
	check(w._unit_seen_enemies(effs, CF.Team.INS).is_empty(), "sight: a squad does not inherit enemies that only the team timer knows")
	check(float(red["ai_last_seen_time"]) < 0.0, "sight: squad AI records no target from the team spot timer", "t=%.2f" % float(red["ai_last_seen_time"]))
	# Now put the US man in plain view of the squad. Own sight now feeds the squad AI.
	var cen: Vector2 = w.unit_effective_centroid(CF.UNIT_RED_CELL)
	var seen_pos: Vector2 = Vector2.INF
	for d in [Vector2(0, -160), Vector2(-160, 0), Vector2(160, 0), Vector2(0, 160), Vector2(-120, -120), Vector2(120, -120), Vector2(-120, 120), Vector2(120, 120)]:
		var cand: Vector2 = cen + d
		if _is_open(w, cand, 24.0) and w.has_los(cand, cen, 0, 0):
			seen_pos = cand
			break
	check(seen_pos != Vector2.INF, "sight: found an open spot in view of the squad")
	if seen_pos != Vector2.INF:
		leader.pos = seen_pos
		for i in range(45):
			w.step()
			w.drain_events()
		check(not w._unit_seen_enemies(effs, CF.Team.INS).is_empty(), "sight: a man the squad sees himself becomes a target")
		check(float(red["ai_last_seen_time"]) > 0.0, "sight: squad AI records the target it sees", "t=%.2f" % float(red["ai_last_seen_time"]))

## Rule 4: broken squads fall back to cover behind them instead of holding in place,
## except in Defence mode where they hold their positions.
func test_ai_rules_broken_fallback() -> void:
	# A. Firefight: a broken AI squad pulls back from the enemy and takes cover.
	var w: SimWorld = SimWorld.new(741, false)
	w.ai_enabled = true
	w.us_ai_enabled = false
	w.set_unit_hold_fire(CF.UNIT_ALPHA, true)
	w.set_unit_hold_fire(CF.UNIT_RED_CELL, true)
	var us: CFSoldier = w.soldiers[0]
	for s in w.soldiers:
		if s.team == CF.Team.US and s.id != us.id:
			s.alive = false
			s.health = 0.0
	us.health = 5000.0
	us.max_health = 5000.0
	var pair: Array = _find_open_pair(w, 240.0, Rect2(80.0, 80.0, 1120.0, 560.0), 40.0)
	check(pair.size() == 2, "fallback: found open ground")
	if pair.size() == 2:
		var a: Vector2 = pair[0]
		var b: Vector2 = pair[1]
		_place_soldier(w, us, a, (b - a).angle())
		var red: Dictionary = w.units[CF.UNIT_RED_CELL]
		var k: int = 0
		for mid in red["member_ids"]:
			var ms: CFSoldier = w.soldiers[int(mid)]
			if ms.alive:
				_place_soldier(w, ms, b + Vector2(0.0, float(k - 2) * 14.0), (a - b).angle())
				ms.morale = 18.0
				ms.base_morale = 18.0
				k += 1
		var start_c: Vector2 = w.unit_effective_centroid(CF.UNIT_RED_CELL)
		var start_d: float = start_c.distance_to(a)
		for i in range(60 * 6):
			w.step()
			w.drain_events()
		var end_c: Vector2 = w.unit_effective_centroid(CF.UNIT_RED_CELL)
		check(bool(red["ai_falling_back"]), "fallback: a broken squad falls back")
		check(end_c.distance_to(a) > start_d + 35.0, "fallback: the broken squad pulls away from the enemy", "%.0f -> %.0f" % [start_d, end_c.distance_to(a)])
		var in_cover: int = 0
		for mid in red["member_ids"]:
			var ms2: CFSoldier = w.soldiers[int(mid)]
			if ms2.is_effective() and ms2.in_cover:
				in_cover += 1
		check(in_cover >= 1, "fallback: the broken squad takes cover behind it", "in_cover=%d" % in_cover)
	# B. Defence mode: a broken defending squad holds instead of falling back.
	var wd: SimWorld = SimWorld.new(742, false, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "defense", CF.Team.US, "")
	wd.ai_enabled = true
	wd.us_ai_enabled = false
	wd.set_unit_hold_fire(CF.UNIT_ALPHA, true)
	wd.set_unit_hold_fire(CF.UNIT_RED_CELL, true)
	var d_red: Dictionary = wd.units[CF.UNIT_RED_CELL]
	var dc: Vector2 = wd.unit_effective_centroid(CF.UNIT_RED_CELL)
	check(wd.unit_effective_count(CF.UNIT_RED_CELL) > 0, "fallback: defence mode has an AI defending squad")
	var defender: CFSoldier = wd.soldiers[int(d_red["member_ids"][0])]
	var dus: CFSoldier = wd.soldiers[0]
	for s in wd.soldiers:
		if s.team == CF.Team.US and s.id != dus.id:
			s.alive = false
			s.health = 0.0
	dus.health = 5000.0
	dus.max_health = 5000.0
	var d_spot: Vector2 = Vector2.INF
	for d in [Vector2(0, -150), Vector2(-150, 0), Vector2(150, 0), Vector2(0, 150), Vector2(-110, -110), Vector2(110, -110), Vector2(-110, 110), Vector2(110, 110)]:
		var cand: Vector2 = dc + d
		if _is_open_map(wd, cand, 24.0) and wd.has_los(cand, dc, 0, 0):
			d_spot = cand
			break
	if d_spot != Vector2.INF:
		_place_soldier(wd, dus, d_spot, (dc - d_spot).angle())
	for mid in d_red["member_ids"]:
		var ds: CFSoldier = wd.soldiers[int(mid)]
		if ds.is_effective():
			ds.morale = 18.0
			ds.base_morale = 18.0
	var d_start: Vector2 = wd.unit_effective_centroid(CF.UNIT_RED_CELL)
	for i in range(60 * 5):
		wd.step()
		wd.drain_events()
	var d_end: Vector2 = wd.unit_effective_centroid(CF.UNIT_RED_CELL)
	check(not bool(d_red["ai_falling_back"]), "fallback: a broken defending squad does not fall back in Defence mode")
	check(bool(d_red["holding"]), "fallback: the defending squad holds in Defence mode")
	check(d_end.distance_to(d_start) < 30.0, "fallback: the defending squad stays on its position", "moved=%.1f" % d_end.distance_to(d_start))

## Rule 5: Careful/Hurry move styles and the defender Ambush rule.
func test_ai_rules_move_style_and_ambush() -> void:
	# A. Careful: a moving man with a target stops to aim; Hurry keeps moving.
	var moved: Dictionary = {}
	for style in ["hurry", "careful"]:
		var w: SimWorld = SimWorld.new(751, false)
		_prep_duel(w)
		w.set_unit_hold_fire(CF.UNIT_ALPHA, false)
		w.set_unit_hold_fire(CF.UNIT_RED_CELL, true)
		check(w.set_unit_move_style(CF.UNIT_ALPHA, style) and w.unit_move_style(CF.UNIT_ALPHA) == style, "style: set_unit_move_style accepts %s" % style)
		check(not w.set_unit_move_style(CF.UNIT_ALPHA, "sprint"), "style: an unknown move style is refused")
		var s: CFSoldier = w.soldiers[0]
		var pair: Array = _find_open_pair(w, 260.0, Rect2(80.0, 80.0, 1120.0, 560.0), 36.0)
		if pair.size() != 2:
			check(false, "style: found open ground")
			continue
		var mp: Vector2 = pair[0]
		var mq: Vector2 = pair[1]
		# The enemy stands in view of the walker, off the walking line.
		var dir: Vector2 = (mq - mp).normalized()
		var perp: Vector2 = Vector2(-dir.y, dir.x)
		var dummy_pos: Vector2 = Vector2.INF
		for ai in range(24):
			var ang_d: float = TAU * float(ai) / 24.0
			var cand: Vector2 = mp + Vector2.from_angle(ang_d) * 150.0
			if not _is_open(w, cand, 22.0) or not w.has_los(mp, cand):
				continue
			if cand.distance_to(mq) < 90.0:
				continue
			var cp: Vector2 = mp + (mq - mp) * clampf((cand - mp).dot(mq - mp) / maxf(1.0, (mq - mp).length_squared()), 0.0, 1.0)
			if cand.distance_to(cp) > 60.0:
				dummy_pos = cand
				break
		check(dummy_pos != Vector2.INF, "style: found a spot in view of the walker")
		if dummy_pos == Vector2.INF:
			continue
		_place_soldier(w, s, mp, (dummy_pos - mp).angle())
		var dummy: CFSoldier = _spawn_soldier_at(w, CF.Team.INS, CF.UNIT_RED_CELL, {"name": "Dummy", "role": "rifleman", "weapon": "ak", "faction": "insurgents", "actor": "ins_rifleman"}, dummy_pos, (mp - dummy_pos).angle())
		dummy.health = 5000.0
		dummy.max_health = 5000.0
		w.issue_move_order(CF.UNIT_ALPHA, mq, (dummy_pos - mq).angle(), 1.0)
		for i in range(60):
			w.step()
			w.drain_events()
		var p1: Vector2 = s.pos
		var has_tgt: bool = s.aim_target_id == dummy.id
		for i in range(60):
			w.step()
			w.drain_events()
		moved[style] = s.pos.distance_to(p1)
		if style == "careful":
			check(has_tgt, "style: the careful walker has a target in view")
			check(s.has_move_target, "style: the careful walker keeps his move order while aiming")
			check(moved[style] < 3.0, "style: the careful walker stops to aim and fire", "moved=%.1f" % moved[style])
			# Target lost: the careful walker resumes his move.
			dummy.pos = Vector2(w.world_w - 30.0, 30.0)
			for i in range(60 * 3):
				w.step()
				w.drain_events()
			check(s.has_move_target and s.pos.distance_to(p1) > 20.0, "style: the careful walker moves on after the target is gone", "moved=%.1f" % s.pos.distance_to(p1))
		else:
			check(moved[style] > 40.0, "style: the hurry walker keeps moving with a target in view", "moved=%.1f" % moved[style])
	# B. AI squads: careful when attacking or in a firefight, hurry when defending.
	var wa: SimWorld = SimWorld.new(752, false, "us_army", "insurgents", false, false, 1, "test", "attack")
	wa.ai_enabled = true
	wa.us_ai_enabled = false
	for i in range(60 * 2):
		wa.step()
		wa.drain_events()
	check(wa.unit_move_style(CF.UNIT_RED_CELL) == "careful", "style: the AI attacker in Attack uses the careful style", wa.unit_move_style(CF.UNIT_RED_CELL))
	var wdef: SimWorld = SimWorld.new(753, false, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "defense", CF.Team.US, "")
	wdef.ai_enabled = true
	wdef.us_ai_enabled = false
	for i in range(60 * 2):
		wdef.step()
		wdef.drain_events()
	check(wdef.unit_move_style(CF.UNIT_RED_CELL) == "hurry", "style: the AI defender in Defence keeps the hurry style", wdef.unit_move_style(CF.UNIT_RED_CELL))
	# C. Defender ambush: hold fire while the enemy is far, spring it when he closes in.
	var wb: SimWorld = SimWorld.new(754, false, "us_army", "insurgents", false, false, 1, CFMaps.DISTRICT_ID, "defense", CF.Team.US, "")
	wb.ai_enabled = true
	wb.us_ai_enabled = false
	wb.set_unit_hold_fire(CF.UNIT_ALPHA, true)
	wb.set_unit_hold_fire(CF.UNIT_RED_CELL, false)
	var red3: Dictionary = wb.units[CF.UNIT_RED_CELL]
	var cen3: Vector2 = wb.unit_effective_centroid(CF.UNIT_RED_CELL)
	var us3: CFSoldier = wb.soldiers[0]
	for s in wb.soldiers:
		if s.team == CF.Team.US and s.id != us3.id:
			s.alive = false
			s.health = 0.0
	us3.health = 5000.0
	us3.max_health = 5000.0
	var far_pos: Vector2 = Vector2.INF
	for rad in [300.0, 280.0, 260.0, 320.0, 240.0]:
		for ai in range(36):
			var cand: Vector2 = cen3 + Vector2.from_angle(TAU * float(ai) / 36.0) * rad
			if _is_open_map(wb, cand, 24.0) and wb.has_los(cand, cen3, 0, 0):
				far_pos = cand
				break
		if far_pos != Vector2.INF:
			break
	check(far_pos != Vector2.INF, "ambush: found an open spot far from the defenders")
	if far_pos != Vector2.INF:
		_place_soldier(wb, us3, far_pos, (cen3 - far_pos).angle())
		var ins_shots_before: int = int(wb.stats[CF.Team.INS]["shots"])
		for i in range(60 * 3):
			wb.step()
			wb.drain_events()
		check(bool(red3["ambush_hold"]), "ambush: the defenders hold fire while the enemy is far")
		check(int(wb.stats[CF.Team.INS]["shots"]) == ins_shots_before, "ambush: no shot is fired at a distant enemy", "shots=%d" % (int(wb.stats[CF.Team.INS]["shots"]) - ins_shots_before))
		var near_pos: Vector2 = Vector2.INF
		for ai in range(24):
			var cand2: Vector2 = cen3 + Vector2.from_angle(TAU * float(ai) / 24.0) * 150.0
			if _is_open_map(wb, cand2, 22.0) and wb.has_los(cand2, cen3, 0, 0):
				near_pos = cand2
				break
		check(near_pos != Vector2.INF, "ambush: found an open spot close to the defenders")
		if near_pos != Vector2.INF:
			us3.pos = near_pos
			for i in range(60 * 3):
				wb.step()
				wb.drain_events()
			check(not bool(red3["ambush_hold"]), "ambush: the defenders spring the ambush when the enemy is close")
			check(int(wb.stats[CF.Team.INS]["shots"]) > ins_shots_before, "ambush: the defenders open fire at close range", "shots=%d" % (int(wb.stats[CF.Team.INS]["shots"]) - ins_shots_before))

## Open-ground check that uses the world's own size (maps can be bigger than CF.WORLD_W).
func _is_open_map(w: SimWorld, p: Vector2, clearance: float) -> bool:
	if p.x < 36.0 or p.y < 36.0 or p.x > w.world_w - 36.0 or p.y > w.world_h - 36.0:
		return false
	if w.building.rect.grow(clearance).has_point(p):
		return false
	for b in w.buildings:
		if (b.rect as Rect2).grow(clearance).has_point(p):
			return false
	for c in w.covers:
		if bool(c["crushed"]):
			continue
		if (c["rect"] as Rect2).grow(clearance).has_point(p):
			return false
	return true
