extends Node2D
## Counterfire - Phase 2 "Buildings & Destruction" (v0.3.0). Main controller: screens, camera,
## touch/mouse input, order marker dragging, fixed-step simulation loop, positional audio,
## settings, lighting pass, screenshot scenarios and benchmark hook.


var world: SimWorld = null
var view: CFWorldView = null
var ui: CFGameUI = null
var lighting: CFLightingLayer = null
var layer: CanvasLayer = null
var light_canvas: CanvasLayer = null
var settings: CFGameSettings = CFGameSettings.new()
var settings_open: bool = false
## The tab of the settings sheet that is on screen: audio, mission, controls or
## keys. The UI reads it so one place says which page is up.
func settings_page() -> String:
	if settings_keys_page:
		return "keys"
	if settings_pad_page:
		return "controls"
	return "mission" if settings_mission_page else "audio"

## The CONTROLLER page of the settings sheet, and the action that waits for the
## next pad button to be pressed.
var settings_pad_page: bool = false
var pad_awaiting: String = ""
## The KEYBOARD page of the settings sheet, and the action that waits for the
## next key to be pressed.
var settings_keys_page: bool = false
var key_awaiting: String = ""
## The MISSION tab of the settings sheet. The sheet reads its tab from here, so
## one name always says which page is on screen.
var settings_mission_page: bool = false
var combined_arms: bool = false

# Phase 4 menu pages, custom game choices and active battle configuration.
var menu_page: String = "main"
var custom_map_id: String = CFMaps.TEST_ID
var custom_mode: String = "firefight"
var custom_side: int = CF.Team.US
var custom_difficulty: int = 1
var custom_battle_size: int = CF.SIZE_SKIRMISH
var battle_size: int = CF.SIZE_SKIRMISH
var group_units: Array[int] = []
var selected_mission_id: String = ""
var battle_map_id: String = CFMaps.TEST_ID
var battle_mode: String = "firefight"
var battle_side: int = CF.Team.US
var battle_mission_id: String = ""
## True while a custom game is the battle in play, so its end opens the debrief.
var battle_custom: bool = false
var battle_difficulty: int = 1
var battle_combined_arms: bool = false
var battle_support: bool = false
var battle_destruction: bool = false

# Beta save: one record written when a mission ends, and the CONTINUE button on
# the main menu that reads it back. No mid fight save.
var continue_available: bool = false
var continue_sub: String = ""

# Phase 8: pre-match force selection, saved loadouts and slim HUD overlays.
var loadout_context: String = "custom"
var loadout_side: int = CF.Team.US
var loadout_mode: String = "firefight"
var loadout_size: int = CF.SIZE_SKIRMISH
var loadout_slots: Array = []
var loadout_choices: Array = []
var loadout_slot_index: int = 0
## The picker remembers its row and its unsaved picks for this pre-match
## session, so opening it again returns to the same squad.
var loadout_last_index: int = 0
var loadout_key_now: String = ""
var loadout_dirty: bool = false
## Scopes and gear picked per squad, one entry per loadout slot. Each entry is a
## small dict of the slot entries the squad kind offers, and off means nothing
## fitted. They cost no budget points.
var loadout_attachments: Array = []
## True when the picker opened on the last force taken to this map.
var loadout_recall_restored: bool = false
## The small attachment panel for one squad row, over the picker.
var loadout_attach_open: bool = false
var loadout_attach_slot: int = 0
## The attachments that go into the battle with the force.
var battle_attachments: Array = []
## The left stick gives one step per push, not one per frame.
var _stick_armed: bool = true
## One battle start only: the picker confirm and the START button can both land
## in the same frame. The guard is armed again by _open_loadout().
var battle_start_guard: CFBattleStartGuard = CFBattleStartGuard.new()
var pending_existing_mode: String = "classic"
var battle_loadout: Array = []
var tactical_map_open: bool = false
## The small civilian panel under the top bar chip. Plain boxes and text.
var civ_detail_open: bool = false
## The battle focus the panel opened over. Closing the panel puts it back.
var civ_detail_focus_unit: int = -1
var command_menu_open: bool = false
var orders_more_open: bool = false
var field_guide_open: bool = false

var screen: String = "menu"
var selected_unit: int = 0
## Cache behind player_jump_squads_cached(), and the count of times the list was
## actually built, so a test can show one build per tick and not one per frame.
var _jump_cache: Array[int] = []
var _jump_cache_tick: int = -1
var _jump_cache_world: int = 0
var jump_cache_builds: int = 0
var selected_man: int = -1
var selected_building: bool = false
var selected_building_index: int = -1
var shot_freeze: bool = false
var shot_mode: bool = false

var drag_active: bool = false
var drag_unit_id: int = -1
var drag_pointer_id: int = -1
var drag_moved: bool = false
var drag_custom_facing: bool = false
var drag_target: Vector2 = Vector2.ZERO
var drag_facing: float = 0.0
var drag_frontage: float = 1.0
var rotate_pointer_id: int = -1

var fire_mode: bool = false
var civ_fail_banner_shown: bool = false
var civ_fail_banner_count: int = 0
## The civilian fail end runs once per battle: the plate takes the screen, the
## battle ends there and nothing runs a second time.
var civ_fail_ended: bool = false
var civ_fail_end_count: int = 0
var support_mode: String = ""
var engineer_mode: String = ""
var support_panel_open: bool = false
var support_pending: Dictionary = {}
var support_hover: Vector2 = Vector2.ZERO
var support_hover_own: int = 0
# Suicide bomber target pick: the square is the cell and the circle is the blast.
var bomber_pick_open: bool = false
var bomber_pick_unit: int = -1
var bomber_pick_cell: Rect2 = Rect2()
var bomber_pick_pos: Vector2 = Vector2.ZERO
var _jet_sound_played: bool = false
var _last_warn_banner_ms: int = 0
var pointers: Dictionary = {}

var cam_center: Vector2 = Vector2(640, 360)
var zoom: float = 1.0
var speed: int = 1
var tick_accum: float = 0.0
var anim_t: float = 0.0
var screen_size: Vector2 = Vector2(1280, 720)
var end_delay: float = -1.0

var banner_text: String = ""
var banner_time: float = 0.0
var banner_color: Color = CFTheme.COL_AMBER
var show_perf: bool = false
var fps_display: float = 60.0
var frame_ms_display: float = 16.7
var sim_ms_display: float = 0.0

var _sim_accum_ms: float = 0.0
var _sim_tick_count: int = 0
var _sim_report_timer: float = 0.0
var _last_empty_tap_time: float = -10.0
var _last_empty_tap_pos: Vector2 = Vector2.ZERO
var _unit_alive_prev: Array = [true, true, true, true, true, true]

## Sound banks and pools, audit item C3. The wrappers below keep the old names.
var sound: CFSoundBank = CFSoundBank.new()

var _benchmark_mode: bool = false
var _benchmark_elapsed: float = 0.0
var _benchmark_frames: int = 0
var _benchmark_fps_samples: Array = []
var _benchmark_frame_times: Array = []
var _benchmark_last_usec: int = 0
var _benchmark_step: int = 0
var _benchmark_acc: float = 0.0
var _benchmark_min_fps: float = 999.0
var _benchmark_done: bool = false
var _cursor_mode: String = ""
var _live_counter: int = 0

func _ready() -> void:
	if OS.has_feature("android") or OS.has_feature("ios"):
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_SENSOR_LANDSCAPE)
	screen_size = get_viewport().get_visible_rect().size
	settings.load_from()
	_sync_battle_from_settings()
	combined_arms = battle_combined_arms
	view = CFWorldView.new()
	view.name = "WorldView"
	add_child(view)
	# Screen-space lighting pass (light, grain, vignette) between world and HUD.
	light_canvas = CanvasLayer.new()
	light_canvas.name = "LightingLayer"
	light_canvas.layer = 1
	add_child(light_canvas)
	lighting = CFLightingLayer.new()
	lighting.name = "Lighting"
	light_canvas.add_child(lighting)
	lighting.size = screen_size
	layer = CanvasLayer.new()
	layer.name = "UILayer"
	layer.layer = 2
	add_child(layer)
	ui = CFGameUI.new()
	ui.name = "GameUI"
	ui.game = self
	layer.add_child(ui)
	ui.size = screen_size
	ui.position = Vector2.ZERO
	sound.name = "SoundBank"
	add_child(sound)
	sound.unlocked = not OS.has_feature("web")
	_setup_audio()
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if "--perf" in args and debug_switches_allowed():
		show_perf = true
	var want_benchmark: bool = "--benchmark" in args
	if OS.has_feature("web"):
		var query: String = str(JavaScriptBridge.eval("window.location.search", true))
		if query.contains("benchmark"):
			want_benchmark = true
	_to_menu()
	if want_benchmark:
		_benchmark_mode = true
		_start_battle()
		world.us_ai_enabled = true
		_benchmark_last_usec = Time.get_ticks_usec()
	else:
		var shot: String = ""
		if debug_switches_allowed():
			for a in args:
				if a.begins_with("--shot="):
					shot = a.substr(7)
		if OS.has_feature("web") and debug_switches_allowed():
			var q: String = str(JavaScriptBridge.eval("window.location.search", true))
			var qi: int = q.find("shot=")
			if qi >= 0:
				shot = q.substr(qi + 5)
				var amp: int = shot.find("&")
				if amp >= 0:
					shot = shot.substr(0, amp)
		if shot != "":
			_setup_shot(shot)

# ---------------------------------------------------------------------------
# Screen management
# ---------------------------------------------------------------------------

func _sync_battle_from_settings() -> void:
	battle_loadout = []
	battle_attachments = []
	battle_map_id = CFMaps.TEST_ID
	battle_mode = "firefight"
	battle_side = CF.Team.US
	battle_mission_id = ""
	battle_custom = false
	battle_size = CF.SIZE_SKIRMISH
	battle_difficulty = settings.ai_difficulty
	battle_combined_arms = settings.tank_enabled()
	battle_support = settings.support_battle
	battle_destruction = settings.destruction_test
	combined_arms = battle_combined_arms

func _new_world() -> void:
	combined_arms = battle_combined_arms
	world = SimWorld.new(20261216, battle_combined_arms, "us_army", "insurgents", battle_destruction, battle_support, battle_difficulty, battle_map_id, battle_mode, battle_side, battle_mission_id, battle_size, battle_loadout, battle_attachments)
	if battle_mode == "firefight" and battle_side == CF.Team.US:
		world.us_ai_enabled = settings.us_ai_command
	else:
		world.us_ai_enabled = world.ai_team() == CF.Team.US
	_sync_notifications()

func _to_menu() -> void:
	screen = "menu"
	# A fresh menu visit clears the start guard, so the next battle can start.
	battle_start_guard.arm()
	settings_open = false
	menu_page = "main"
	_sync_battle_from_settings()
	_new_world()
	selected_unit = 0
	selected_man = -1
	selected_building = false
	selected_building_index = -1
	_cancel_drag()
	fire_mode = false
	_cancel_support_mode()
	_cancel_engineer_mode()
	support_panel_open = false
	group_units.clear()
	speed = 1
	tick_accum = 0.0
	end_delay = -1.0
	banner_text = ""
	banner_time = 0.0
	civ_fail_ended = false
	civ_fail_end_count = 0
	shot_freeze = false
	tactical_map_open = false
	command_menu_open = false
	orders_more_open = false
	field_guide_open = false
	loadout_choices = []
	loadout_slots = []
	pointers.clear()
	zoom = _fit_zoom()
	cam_center = Vector2(world.world_w * 0.5, world.world_h * 0.5) if world != null else Vector2(640, 360)
	_refresh_continue()
	play_ui_sound()

func _start_mission(mission_id: String) -> void:
	var m: Dictionary = CFMissions.get_mission(mission_id)
	if m.is_empty():
		return
	battle_mission_id = mission_id
	battle_custom = false
	battle_map_id = String(m["map"])
	battle_mode = String(m["mode"])
	battle_side = int(m["side"])
	battle_difficulty = int(m["difficulty"])
	battle_size = CF.SIZE_SKIRMISH
	battle_combined_arms = bool(m.get("combined_arms", false))
	battle_support = bool(m.get("support", false))
	battle_destruction = bool(m.get("destruction", false))
	battle_loadout = []
	combined_arms = battle_combined_arms
	_start_battle()

## Open the pre-match force screen. Context is "custom" for custom games or
## "existing" for Test-map skirmish modes. Fixed slots follow side, mode and size.
## The map this pre-match force is fought on. Existing modes run on the Test
## map; a custom game uses its chosen map, or Old District when a grand battle
## is moved off the Test map.
func _loadout_map() -> String:
	var map_id: String = CFMaps.TEST_ID
	if loadout_context != "existing":
		map_id = custom_map_id
		if CF.normalize_battle_size(loadout_size) >= CF.SIZE_GRAND and map_id == CFMaps.TEST_ID:
			map_id = CFMaps.DISTRICT_ID
	return map_id

func _open_loadout(context: String) -> void:
	loadout_context = context
	if context == "existing":
		loadout_side = CF.Team.US
		loadout_mode = "firefight"
		loadout_size = CF.SIZE_SKIRMISH
	else:
		loadout_side = clampi(custom_side, 0, 1)
		loadout_mode = custom_mode if custom_mode in ["firefight", "attack", "defense"] else "firefight"
		loadout_size = CF.normalize_battle_size(custom_battle_size)
	var key: String = CFLoadouts.loadout_key(loadout_side, loadout_mode, loadout_size)
	# Coming back to the same force in the same pre-match session keeps the picks
	# made here and the row they were made on. A new force starts from the saved
	# loadout on row one.
	var keep: bool = loadout_dirty and key == loadout_key_now and not loadout_choices.is_empty()
	loadout_attach_open = false
	loadout_attach_slot = 0
	loadout_slots = CFLoadouts.slots(loadout_side, loadout_mode, loadout_size)
	if keep:
		loadout_choices = CFLoadouts.validate_choices(loadout_slots, loadout_choices, CFLoadouts.default_choices(loadout_side, loadout_mode, loadout_size))
	else:
		loadout_choices = CFLoadouts.saved_choices(settings, loadout_side, loadout_mode, loadout_size)
		loadout_dirty = false
		loadout_last_index = 0
	loadout_key_now = key
	# Attachments follow the picks: a kind with no scope keeps the off entry, and
	# a kept set that the kind no longer offers reads as off.
	loadout_attachments = CFSquadAttachments.validate_all(loadout_slots, loadout_choices, loadout_attachments)
	loadout_recall_restored = false
	# A fresh picker open on a map the player has fought before comes back with
	# the last force taken there: the squads, the scopes and gear, and the spend.
	if not keep and CFLoadoutRecall.should_restore(settings, _loadout_map(), settings.saved_loadouts.has(key)):
		var defaults_now: Array = CFLoadouts.default_choices(loadout_side, loadout_mode, loadout_size)
		var recall: Dictionary = CFLoadoutRecall.restore(settings, _loadout_map(), loadout_slots, defaults_now, key)
		if bool(recall.get("restored", false)):
			loadout_choices = recall["choices"]
			loadout_attachments = recall["attachments"]
			loadout_recall_restored = true
	loadout_slot_index = clampi(loadout_last_index, 0, maxi(0, loadout_slots.size() - 1))
	# A fresh picker open clears the start guard, so the next battle can start.
	battle_start_guard.arm()
	menu_page = "custom_loadout"
	tactical_map_open = false
	command_menu_open = false
	orders_more_open = false
	field_guide_open = false

## Point budget of the map this pre-match force fights on. Existing modes run on
## the Test map; a custom game uses its chosen map, or Old District when a grand
## battle is moved off the Test map, which is the same swap _start_custom_game
## makes before the battle loads.
## The picks of one loadout row, read as this row's kind offers them.
func _attachments_for(slot_index: int) -> Dictionary:
	if slot_index < 0 or slot_index >= loadout_slots.size():
		return {}
	var kind_id: String = String(loadout_choices[slot_index]) if slot_index < loadout_choices.size() else ""
	var raw: Variant = loadout_attachments[slot_index] if slot_index < loadout_attachments.size() else null
	return CFSquadAttachments.validate(kind_id, raw)

## The picks of every row, in row order, ready for the picker, the save and the
## battle.
func _loadout_attachments_now() -> Array:
	return CFSquadAttachments.validate_all(loadout_slots, loadout_choices, loadout_attachments)

func _loadout_budget() -> int:
	return CFSquadBudget.budget_for_map(_loadout_map())

func _start_custom_game() -> void:
	battle_mission_id = ""
	battle_custom = true
	battle_size = CF.normalize_battle_size(custom_battle_size)
	battle_map_id = custom_map_id
	if battle_size >= CF.SIZE_GRAND and battle_map_id == CFMaps.TEST_ID:
		# 32 vs 32 needs a big map; the Test map stays for small and standard games.
		battle_map_id = CFMaps.DISTRICT_ID
	battle_mode = custom_mode
	battle_side = custom_side
	battle_difficulty = custom_difficulty
	battle_combined_arms = battle_size >= CF.SIZE_GRAND
	battle_support = false
	battle_destruction = false
	var chosen: Array = []
	var slots_now: Array = CFLoadouts.slots(battle_side, battle_mode, battle_size)
	var defaults: Array = CFLoadouts.default_choices(battle_side, battle_mode, battle_size)
	if menu_page == "custom_loadout" and loadout_context == "custom" and loadout_side == battle_side and loadout_mode == battle_mode and loadout_size == battle_size:
		chosen = CFLoadouts.validate_choices(slots_now, loadout_choices, defaults)
		battle_attachments = CFSquadAttachments.validate_all(slots_now, chosen, _loadout_attachments_now())
		# The force taken into a battle is the one this map remembers.
		CFLoadoutRecall.save(settings, battle_map_id, chosen, battle_attachments, CFLoadouts.loadout_key(battle_side, battle_mode, battle_size))
	else:
		chosen = CFLoadouts.saved_choices(settings, battle_side, battle_mode, battle_size)
		battle_attachments = CFSquadAttachments.validate_all(slots_now, chosen, [])
	battle_loadout = chosen
	combined_arms = battle_combined_arms
	_start_battle()

func _start_existing_mode(mode_name: String) -> void:
	match mode_name:
		"combined":
			settings.mission_tank = true
			settings.destruction_test = false
			settings.support_battle = false
		"destruction":
			settings.mission_tank = false
			settings.destruction_test = true
			settings.support_battle = false
		"support":
			settings.mission_tank = false
			settings.destruction_test = false
			settings.support_battle = true
		_:
			settings.mission_tank = false
			settings.destruction_test = false
			settings.support_battle = false
	settings.save_to()
	_sync_battle_from_settings()
	battle_mission_id = ""
	battle_custom = false
	battle_loadout = CFLoadouts.saved_choices(settings, CF.Team.US, "firefight", CF.SIZE_SKIRMISH)
	battle_attachments = CFSquadAttachments.validate_all(CFLoadouts.slots(CF.Team.US, "firefight", CF.SIZE_SKIRMISH), battle_loadout, [])
	_start_battle()

func _start_existing_from_loadout() -> void:
	battle_mission_id = ""
	battle_custom = false
	var slots_now: Array = CFLoadouts.slots(CF.Team.US, "firefight", CF.SIZE_SKIRMISH)
	var chosen: Array = CFLoadouts.validate_choices(slots_now, loadout_choices, CFLoadouts.default_choices(CF.Team.US, "firefight", CF.SIZE_SKIRMISH))
	var picks: Array = CFSquadAttachments.validate_all(slots_now, chosen, _loadout_attachments_now())
	if pending_existing_mode == "deploy":
		_sync_battle_from_settings()
		battle_loadout = chosen
		battle_attachments = picks
		CFLoadoutRecall.save(settings, CFMaps.TEST_ID, chosen, picks, CFLoadouts.loadout_key(CF.Team.US, "firefight", CF.SIZE_SKIRMISH))
		_start_battle()
		return
	match pending_existing_mode:
		"combined":
			settings.mission_tank = true
			settings.destruction_test = false
			settings.support_battle = false
		"destruction":
			settings.mission_tank = false
			settings.destruction_test = true
			settings.support_battle = false
		"support":
			settings.mission_tank = false
			settings.destruction_test = false
			settings.support_battle = true
		_:
			settings.mission_tank = false
			settings.destruction_test = false
			settings.support_battle = false
	settings.save_to()
	_sync_battle_from_settings()
	battle_loadout = chosen
	battle_attachments = picks
	CFLoadoutRecall.save(settings, CFMaps.TEST_ID, chosen, picks, CFLoadouts.loadout_key(CF.Team.US, "firefight", CF.SIZE_SKIRMISH))
	_start_battle()

func _start_battle() -> void:
	screen = "battle"
	settings_open = false
	_new_world()
	if combined_arms and not shot_mode:
		_add_phase3_forces()
	if battle_mode == "firefight" and battle_side == CF.Team.US:
		world.us_ai_enabled = settings.us_ai_command or _benchmark_mode
	elif battle_mode == "firefight" and battle_side == CF.Team.INS:
		world.us_ai_enabled = true
	else:
		world.us_ai_enabled = (world.ai_team() == CF.Team.US) or _benchmark_mode
	group_units.clear()
	selected_unit = world.player_unit_id()
	selected_man = -1
	if selected_unit >= 0 and selected_unit < world.units.size() and world.units[selected_unit]["member_ids"].size() > 0:
		selected_man = int(world.units[selected_unit]["member_ids"][0])
	selected_building = false
	selected_building_index = -1
	_cancel_drag()
	fire_mode = false
	_cancel_support_mode()
	_cancel_engineer_mode()
	support_panel_open = false
	civ_fail_banner_shown = false
	civ_fail_banner_count = 0
	civ_fail_ended = false
	civ_fail_end_count = 0
	_jet_sound_played = false
	speed = 1
	tick_accum = 0.0
	end_delay = -1.0
	tactical_map_open = false
	command_menu_open = false
	orders_more_open = false
	field_guide_open = false
	pointers.clear()
	zoom = _fit_zoom()
	cam_center = Vector2(world.world_w * 0.5, world.world_h * 0.5)
	if battle_mission_id != "":
		_show_banner("%s  ·  %s" % [world.mission_name, CFMaps.mode_name(battle_mode)], CFTheme.COL_AMBER, 3.0)
	elif world.battle_size >= CF.SIZE_GRAND:
		_show_banner("32 VS 32  ·  %s  ·  %s  ·  %s" % [CFMaps.mode_name(battle_mode), world.map_name, CFMaps.side_name(battle_side)], CFTheme.COL_AMBER, 3.2)
	elif battle_mode != "firefight":
		_show_banner("%s  ·  %s  ·  %s" % [CFMaps.mode_name(battle_mode), world.map_name, CFMaps.side_name(battle_side)], CFTheme.COL_AMBER, 3.0)
	elif settings.support_battle and battle_map_id == CFMaps.TEST_ID:
		_show_banner("FIRE SUPPORT BATTLE  ·  MORTARS + ARTILLERY + DRONE", CFTheme.COL_AMBER, 3.0)
	elif settings.destruction_test and battle_map_id == CFMaps.TEST_ID:
		_show_banner("DESTRUCTION TEST  ·  TANK ON  ·  BREACH THE BLOCK", CFTheme.COL_AMBER, 3.0)
	elif battle_map_id == CFMaps.TEST_ID:
		_show_banner("CLEAR THE AL-SALAM BLOCK", CFTheme.COL_AMBER, 2.8)
	else:
		_show_banner("CLEAR THE %s" % world.map_name, CFTheme.COL_AMBER, 2.8)
	play_ui_sound("ui_confirm")

func _add_phase3_forces() -> void:
	if world == null or world.vehicles.is_empty():
		return
	if world.map_id != CFMaps.TEST_ID:
		var md: Dictionary = CFMaps.get_map(world.map_id)
		world.spawn_map_vehicles()
		if world.battle_size >= CF.SIZE_GRAND:
			# The 32-man rosters already embed the ATGM and recoilless teams
			# (Delta Squad and Cell 4), so each side stays at exactly 32 soldiers.
			world._refresh_all_cover_and_stance(0.0)
			world._refresh_spotting()
			return
		var atgm_pos: Vector2 = md["us_supply"] + Vector2(36.0, -70.0)
		var rec_pos: Vector2 = md["us_supply"] + Vector2(72.0, -52.0)
		var ins_rec_pos: Vector2 = md["ins_supply"] + Vector2(-40.0, -70.0)
		var atgm: CFSoldier = world._spawn_soldier(CF.Team.US, CF.UNIT_ALPHA, {"name": "Mira Chen", "rank": "SPC", "role": "ATGM Gunner", "weapon": "atgm", "faction": "us_army", "actor": "psf_at_gunner"}, atgm_pos, 0.0)
		world.units[CF.UNIT_ALPHA]["member_ids"].append(atgm.id)
		var rec: CFSoldier = world._spawn_soldier(CF.Team.US, CF.UNIT_ALPHA, {"name": "Dante Brooks", "rank": "PFC", "role": "Recoilless Gunner", "weapon": "recoilless", "faction": "us_army", "actor": "psf_at_gunner"}, rec_pos, 0.0)
		world.units[CF.UNIT_ALPHA]["member_ids"].append(rec.id)
		var ins_rec: CFSoldier = world._spawn_soldier(CF.Team.INS, CF.UNIT_RED_CELL, {"name": "Bashir Qasim", "rank": "", "role": "Recoilless Gunner", "weapon": "recoilless", "faction": "insurgents", "actor": "ins_rpg_leader"}, ins_rec_pos, PI)
		world.units[CF.UNIT_RED_CELL]["member_ids"].append(ins_rec.id)
		world._refresh_all_cover_and_stance(0.0)
		world._refresh_spotting()
		return
	world.spawn_vehicle("mrap", CF.Team.US, CF.UNIT_WARHORSE, Vector2(240.0, 398.0), -0.08, "Cougar")
	world.spawn_vehicle("apc", CF.Team.US, CF.UNIT_WARHORSE, Vector2(212.0, 474.0), -0.15, "Mule")
	world.spawn_vehicle("technical_mg", CF.Team.INS, CF.UNIT_RED_CELL, Vector2(1092.0, 392.0), PI)
	world.spawn_vehicle("technical_rocket", CF.Team.INS, CF.UNIT_RED_CELL, Vector2(1148.0, 470.0), PI)
	world.spawn_vehicle("armored_car", CF.Team.INS, CF.UNIT_RED_CELL, Vector2(1070.0, 646.0), -2.95)
	var atgm: CFSoldier = world._spawn_soldier(CF.Team.US, CF.UNIT_ALPHA, {"name": "Mira Chen", "rank": "SPC", "role": "ATGM Gunner", "weapon": "atgm", "faction": "us_army", "actor": "psf_at_gunner"}, Vector2(306.0, 652.0), -0.4)
	world.units[CF.UNIT_ALPHA]["member_ids"].append(atgm.id)
	var rec: CFSoldier = world._spawn_soldier(CF.Team.US, CF.UNIT_ALPHA, {"name": "Dante Brooks", "rank": "PFC", "role": "Recoilless Gunner", "weapon": "recoilless", "faction": "us_army", "actor": "psf_at_gunner"}, Vector2(280.0, 684.0), -0.2)
	world.units[CF.UNIT_ALPHA]["member_ids"].append(rec.id)
	var ins_rec: CFSoldier = world._spawn_soldier(CF.Team.INS, CF.UNIT_RED_CELL, {"name": "Bashir Qasim", "rank": "", "role": "Recoilless Gunner", "weapon": "recoilless", "faction": "insurgents", "actor": "ins_rpg_leader"}, Vector2(896.0, 370.0), PI)
	world.units[CF.UNIT_RED_CELL]["member_ids"].append(ins_rec.id)
	world._refresh_all_cover_and_stance(0.0)
	world._refresh_spotting()

func _cycle_active_vehicle(dir: int) -> void:
	var unit: Dictionary = world.units[CF.UNIT_WARHORSE]
	var ids: Array = world.warhorse_vehicle_ids()
	if ids.size() <= 1:
		return
	var cur: int = ids.find(int(unit["vehicle_id"]))
	if cur < 0:
		cur = 0
	for step in range(1, ids.size() + 1):
		var ni: int = (cur + dir * step + ids.size() * 4) % ids.size()
		var vid: int = int(ids[ni])
		if vid >= 0 and vid < world.vehicles.size() and world.vehicles[vid].alive:
			unit["vehicle_id"] = vid
			unit["has_order"] = false
			fire_mode = false
			play_ui_sound()
			return

func _finish_battle() -> void:
	# A mission failed on civilian losses ends on the fail plate, never on the
	# after-action report: no stars, no stats, no reward.
	if CFCivFail.is_fail(world):
		_finish_civ_fail()
		return
	screen = "report"
	settings_open = false
	_cancel_drag()
	fire_mode = false
	_cancel_support_mode()
	_cancel_engineer_mode()
	support_panel_open = false
	tactical_map_open = false
	command_menu_open = false
	orders_more_open = false
	field_guide_open = false
	pointers.clear()
	if world != null and world.mission_complete and world.mission_id != "":
		if not settings.is_mission_done(world.mission_id):
			settings.mark_mission_done(world.mission_id)
			if not shot_mode:
				settings.save_to()
	# Beta save: the mission record is written here, when the mission ends, so
	# CONTINUE on the main menu opens this same end card. Nothing is saved mid
	# fight, and the record holds the mission end state only.
	if world != null and world.mission_id != "" and not shot_mode:
		CFSave.save_continue(world)
		_refresh_continue()
	# A campaign mission and a custom game end on the short debrief. The other
	# battles keep the after-action report.
	if world != null and (world.mission_id != "" or battle_custom):
		screen = "debrief"
	play_ui_sound("alert")
	if _benchmark_mode and not _benchmark_done:
		_benchmark_finish()

## The civilian fail holds on the map, on the fail plate, until the player
## leaves for the menu.
func _finish_civ_fail() -> void:
	if civ_fail_ended:
		# The end already ran. Keep the plate up and change nothing.
		screen = "civ_fail"
		return
	civ_fail_ended = true
	civ_fail_end_count += 1
	screen = "civ_fail"
	settings_open = false
	_cancel_drag()
	fire_mode = false
	_cancel_support_mode()
	_cancel_engineer_mode()
	support_panel_open = false
	tactical_map_open = false
	command_menu_open = false
	orders_more_open = false
	field_guide_open = false
	pointers.clear()
	play_ui_sound("alert")

## CONTINUE on the debrief: the next mission of the campaign opens its brief.
## After the last mission, or after a custom game, the mission list opens.
func _debrief_continue() -> void:
	var next_id: String = ""
	if world != null and String(world.mission_id) != "":
		next_id = CFDebrief.next_mission_id(String(world.mission_id))
	_to_menu()
	if next_id != "":
		selected_mission_id = next_id
		menu_page = "mission_detail"
	else:
		menu_page = "missions"
	play_ui_sound("ui_confirm")

## Read the beta save record once, and say on the main menu what CONTINUE will
## do. Called when the menu opens and after a mission end writes a record.
func _refresh_continue() -> void:
	var rec: Dictionary = CFSave.read()
	var status: String = String(rec.get("status", "missing"))
	if status == "ok":
		continue_available = true
		continue_sub = CFSave.summary(rec["state"])
		return
	continue_available = false
	# A refused record keeps its plain line on the menu, so the player learns why
	# CONTINUE is not there. A missing record says nothing extra.
	continue_sub = String(rec.get("message", "")) if status != "missing" else ""

## CONTINUE on the main menu: read the record back and open the end card it was
## written on. A record from another version or a damaged one is refused whole
## and the reason is shown on the menu.
func _continue_save() -> void:
	var rec: Dictionary = CFSave.read()
	if String(rec.get("status", "broken")) != "ok":
		_refresh_continue()
		play_ui_sound("alert")
		return
	var st: Dictionary = rec["state"]
	var mid: String = String(st.get("mission_id", ""))
	var m: Dictionary = CFMissions.get_mission(mid) if mid != "" else {}
	if m.is_empty():
		# The record names a mission this build does not have. Refuse it the way
		# a version mismatch is refused, and say so.
		continue_available = false
		continue_sub = CFSave.MSG_VERSION
		play_ui_sound("alert")
		return
	battle_mission_id = mid
	battle_custom = false
	battle_map_id = String(m["map"])
	battle_mode = String(m["mode"])
	battle_side = int(m["side"])
	battle_difficulty = int(st.get("difficulty", m["difficulty"]))
	battle_size = CF.normalize_battle_size(int(st.get("battle_size", CF.SIZE_SKIRMISH)))
	battle_combined_arms = bool(m.get("combined_arms", false))
	battle_support = bool(m.get("support", false))
	battle_destruction = bool(m.get("destruction", false))
	var raw_loadout: Variant = st.get("player_loadout", [])
	battle_loadout = []
	if raw_loadout is Array:
		for lv in (raw_loadout as Array):
			battle_loadout.append(String(lv))
	var raw_attach: Variant = st.get("player_attachments", [])
	battle_attachments = (raw_attach as Array).duplicate(true) if raw_attach is Array else []
	# The world is built from the record's mission setup, then the record is
	# applied on top of it, so the end card reads the same numbers it did before.
	_start_battle()
	if world == null:
		_to_menu()
		play_ui_sound("alert")
		return
	if not world.load_state(st):
		_to_menu()
		_refresh_continue()
		play_ui_sound("alert")
		return
	speed = 1
	tick_accum = 0.0
	end_delay = -1.0
	banner_text = ""
	banner_time = 0.0
	screen = "debrief" if mid != "" else "report"
	play_ui_sound("ui_confirm")

func _is_huge_map() -> bool:
	return world != null and world.map_id == CFMaps.GRAND_ID

func _fit_zoom() -> float:
	if _is_huge_map():
		# Grand Citadel: frame about 2300 px of the 8192 px city on any screen.
		# Desktop 1280 x 720 lands on 0.52; phone landscape 844 x 390 on 0.367.
		return clampf(minf(screen_size.x / 2300.0, screen_size.y / 950.0), 0.30, 0.52)
	var ww: float = world.world_w if world != null else CF.WORLD_W
	var wh: float = world.world_h if world != null else CF.WORLD_H
	return maxf(0.68, minf(screen_size.x / ww, screen_size.y / wh))

func _min_zoom() -> float:
	if _is_huge_map():
		# Pinch out to about half the city width on a phone, while keeping men visible.
		return maxf(0.16, _fit_zoom() * 0.55)
	return maxf(0.62, _fit_zoom() * 0.88)

func _toggle_pause() -> void:
	if screen == "battle":
		screen = "paused"
		settings_open = false
		tactical_map_open = false
		command_menu_open = false
		orders_more_open = false
		field_guide_open = false
		_cancel_drag()
		pointers.clear()
		play_ui_sound()
	elif screen == "paused":
		if settings_open:
			settings_open = false
			play_ui_sound()
			return
		screen = "battle"
		play_ui_sound()

func _sync_notifications() -> void:
	if world == null:
		return
	var n: int = maxi(6, world.units.size())
	_unit_alive_prev.resize(n)
	for uid in range(n):
		_unit_alive_prev[uid] = world.unit_is_alive(uid) if uid < world.units.size() else false

func _check_notifications() -> void:
	if world == null:
		return
	for uid in range(world.units.size()):
		if uid >= _unit_alive_prev.size():
			_unit_alive_prev.append(world.unit_is_alive(uid))
		var alive_now: bool = world.unit_is_alive(uid)
		var was: bool = bool(_unit_alive_prev[uid])
		if was and not alive_now:
			var short_nm: String = String(world.units[uid].get("short", "UNIT"))
			var nm: String = String(world.units[uid].get("name", short_nm))
			var is_player_team: bool = int(world.units[uid]["team"]) == world.player_side
			var word: String = "SURRENDERS" if bool(world.units[uid].get("surrendered", false)) else "IS DOWN"
			if world.battle_size >= CF.SIZE_GRAND:
				if is_player_team:
					_show_banner("%s %s" % [nm.to_upper(), word], CFTheme.COL_BAD, 2.8)
				else:
					_show_banner("%s %s" % [short_nm.to_upper(), word], CFTheme.COL_GOOD, 2.8)
			elif is_player_team:
				match uid:
					CF.UNIT_RED_CELL:
						_show_banner("RED CELL SURRENDERS" if bool(world.units[CF.UNIT_RED_CELL]["surrendered"]) else "RED CELL IS DOWN", CFTheme.COL_BAD, 3.0)
					CF.UNIT_HORNET:
						_show_banner("HORNET SQUAD IS DOWN", CFTheme.COL_BAD, 3.0)
					CF.UNIT_MORTAR_INS:
						_show_banner("INSURGENT MORTAR TEAM IS DOWN", CFTheme.COL_BAD, 3.0)
					CF.UNIT_ALPHA:
						_show_banner("ALPHA SQUAD BROKEN", CFTheme.COL_GOOD, 3.0)
					CF.UNIT_WARHORSE:
						_show_banner("WARHORSE DESTROYED", CFTheme.COL_GOOD, 3.0)
					CF.UNIT_MORTAR:
						_show_banner("US MORTAR TEAM SILENCED", CFTheme.COL_GOOD, 3.0)
			else:
				match uid:
					CF.UNIT_ALPHA:
						if bool(world.units[CF.UNIT_ALPHA]["surrendered"]):
							_show_banner("ALPHA SQUAD SURRENDERED", CFTheme.COL_BAD, 3.2)
						else:
							_show_banner("ALPHA SQUAD IS DOWN", CFTheme.COL_BAD, 3.0)
					CF.UNIT_WARHORSE:
						_show_banner("WARHORSE DESTROYED", CFTheme.COL_BAD, 3.0)
					CF.UNIT_RED_CELL:
						if bool(world.units[CF.UNIT_RED_CELL]["surrendered"]):
							_show_banner("INSURGENT CELL SURRENDERS", CFTheme.COL_GOOD, 3.0)
						else:
							_show_banner("INSURGENT CELL BROKEN", CFTheme.COL_GOOD, 2.8)
					CF.UNIT_HORNET:
						_show_banner("HORNET ASSAULT SQUAD BROKEN", CFTheme.COL_GOOD, 2.6)
					CF.UNIT_MORTAR:
						_show_banner("US MORTAR TEAM IS DOWN", CFTheme.COL_BAD, 3.0)
					CF.UNIT_MORTAR_INS:
						_show_banner("ENEMY MORTAR TEAM SILENCED", CFTheme.COL_GOOD, 2.6)
		_unit_alive_prev[uid] = alive_now

func _show_banner(txt: String, col: Color, duration: float = 2.4) -> void:
	banner_text = txt
	banner_color = col
	banner_time = duration

# ---------------------------------------------------------------------------
# Frame update
# ---------------------------------------------------------------------------

func _process(delta: float) -> void:
	anim_t += delta
	banner_time = maxf(0.0, banner_time - delta)
	# Keep logical UI size correct if the window changes shape.
	var vp: Vector2 = get_viewport().get_visible_rect().size
	if vp != screen_size:
		screen_size = vp
		ui.size = screen_size
		zoom = clampf(zoom, _min_zoom(), 2.25)
		_clamp_camera()
	# The civilian panel only lives on the battle screen.
	if screen != "battle" and civ_detail_open:
		_civ_detail_close()
	if screen == "battle":
		var t0: int = Time.get_ticks_usec()
		tick_accum += minf(delta, 0.08) * float(speed)
		var steps: int = 0
		# A field army steps at 30 Hz, so its interval is twice a normal tick.
		var interval: float = world.step_dt if world != null else CF.DT
		var max_steps: int = 5 * speed
		while tick_accum >= interval and steps < max_steps and not shot_freeze and world.result == "":
			world.step()
			tick_accum -= interval
			steps += 1
		if shot_freeze:
			tick_accum = 0.0
		if tick_accum > interval * 6.0:
			tick_accum = 0.0
		var elapsed_ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
		_sim_accum_ms += elapsed_ms
		_sim_tick_count += steps
		_sim_report_timer += delta
		if _sim_report_timer >= 0.5:
			_sim_report_timer = 0.0
			if _sim_tick_count > 0:
				sim_ms_display = _sim_accum_ms / float(_sim_tick_count)
			_sim_accum_ms = 0.0
			_sim_tick_count = 0
		_handle_events(world.drain_events())
		_update_engine_audio()
		if bool(world.aircraft.get("active", false)) and not _jet_sound_played:
			_jet_sound_played = true
			play_ui_sound("jet_pass", 1.0)
		if world.support_enabled:
			for d in world.drone_list:
				if bool(d["alive"]) and int(d["team"]) == CF.Team.US:
					play_world_sound("drone_buzz", d["pos"], -12.0)
					break
		_check_notifications()
		# The civilian fail says so once, with the count, the limit and the reason.
		if CFCivFail.is_fail(world) and not civ_fail_banner_shown:
			civ_fail_banner_shown = true
			civ_fail_banner_count += 1
			_show_banner(CFCivFail.banner_text(int(world.civilian_dead), int(world.civilian_limit)), CFTheme.COL_BAD, 3.4)
		if world.result != "":
			if end_delay < 0.0:
				end_delay = 1.4
			end_delay -= delta
			if end_delay <= 0.0:
				_finish_battle()
		if _benchmark_mode:
			_benchmark_tick(delta)
	# Smooth FPS readout.
	var inst_fps: float = 1.0 / maxf(delta, 0.0001)
	fps_display = lerpf(fps_display, inst_fps, 0.08)
	frame_ms_display = lerpf(frame_ms_display, delta * 1000.0, 0.08)
	_refresh_view()
	_refresh_lighting()
	_update_cursor()
	if OS.has_feature("web"):
		_live_counter += 1
		if shot_mode or _live_counter % 2 == 0:
			var p_uids: Array = _player_card_units() if screen == "battle" and world != null else []
			var p_rects: Array = []
			var p_arr: Array = []
			var roster_arr: Array = []
			var overlay_arr: Array = []
			var overlap_picker: bool = false
			var overlap_roster: bool = false
			var overlap_order: bool = false
			if screen == "battle" and world != null:
				var prs: Array = CFGameUI.slim_picker_layout(screen_size, p_uids.size())
				for pr0 in prs:
					var pr: Rect2 = pr0
					p_rects.append(pr)
					p_arr.append([pr.position.x, pr.position.y, pr.size.x, pr.size.y])
				var roster_r: Rect2 = CFGameUI.slim_roster_rect(screen_size)
				roster_arr = [roster_r.position.x, roster_r.position.y, roster_r.size.x, roster_r.size.y]
				if tactical_map_open:
					var tl: Dictionary = CFGameUI.tactical_map_layout(screen_size, float(world.world_w) / maxf(1.0, world.world_h))
					var tp: Rect2 = tl["panel"]
					var tc: Rect2 = tl["close"]
					overlay_arr = [tp.position.x, tp.position.y, tp.size.x, tp.size.y, tc.position.x, tc.position.y, tc.size.x, tc.size.y]
					for pr2 in p_rects:
						if tp.intersects(pr2):
							overlap_picker = true
					if tp.intersects(roster_r):
						overlap_roster = true
					var order_r: Rect2 = CFGameUI.slim_order_layout(screen_size, 6)["panel"]
					if tp.intersects(order_r):
						overlap_order = true
			var hit_list: Array = []
			var raw_hits: Variant = ui.get("_hits")
			if raw_hits is Array:
				for h0 in (raw_hits as Array):
					var hd: Dictionary = h0
					var hr: Rect2 = hd["rect"]
					hit_list.append({"a": String(hd["action"]), "d": hd.get("data", null), "x": hr.position.x, "y": hr.position.y, "w": hr.size.x, "h": hr.size.y})
			var live11: Dictionary = {
				"screen": screen, "menu_page": menu_page, "screen_w": screen_size.x, "screen_h": screen_size.y,
				"loadout_context": loadout_context, "loadout_side": loadout_side, "loadout_mode": loadout_mode, "loadout_size": loadout_size,
				"loadout_key": CFLoadouts.loadout_key(loadout_side, loadout_mode, loadout_size),
				"loadout_choices": loadout_choices.duplicate(), "loadout_slot_index": loadout_slot_index,
				"loadout_saved": CFLoadouts.is_saved(settings, loadout_side, loadout_mode, loadout_size, loadout_choices),
				"loadout_budget": _loadout_budget(), "loadout_spend": CFSquadBudget.spend(loadout_slots, loadout_choices),
				"loadout_attachments": _loadout_attachments_now(), "loadout_attach_open": loadout_attach_open, "loadout_attach_slot": loadout_attach_slot,
				"loadout_recall": CFLoadoutRecall.has(settings, _loadout_map()), "loadout_recall_restored": loadout_recall_restored,
				"loadout_recall_spend": CFSquadBudget.spend_choices(loadout_choices),
				"loadout_can_start": CFSquadBudget.start_ready(_loadout_budget(), loadout_slots, loadout_choices),
				"tactical_map_open": tactical_map_open, "command_menu_open": command_menu_open, "orders_more_open": orders_more_open,
				"field_guide_open": field_guide_open, "support_panel_open": support_panel_open,
				"picker_rects": p_arr, "roster_rect": roster_arr, "tactical_panel": overlay_arr,
				"overlap_picker": overlap_picker, "overlap_roster": overlap_roster, "overlap_order": overlap_order,
				"selected_unit": selected_unit, "selected_building": selected_building,
				"map_id": world.map_id if world != null else "", "mode": world.mode if world != null else "",
				"battle_size": world.battle_size if world != null else 0, "player_side": world.player_side if world != null else -1,
				"soldiers": world.soldiers.size() if world != null else 0, "vehicles": world.vehicles.size() if world != null else 0, "speed": speed,
				"civilian_total": world.civilian_total if world != null else 0, "civilian_dead": world.civilian_dead if world != null else 0,
				"civilian_limit": world.civilian_limit if world != null else 0, "civilian_failed": world.civilian_failed if world != null else false,
				"world_loadout": world.player_loadout.duplicate() if world != null else [],
				"world_attachments": world.player_attachments.duplicate(true) if world != null else [],
				"fit_zoom": _fit_zoom() if world != null else 1.0, "zoom": zoom, "min_zoom": _min_zoom() if world != null else 1.0,
				"hits": hit_list
			}
			JavaScriptBridge.eval("window.__cfP11Live = %s;" % JSON.stringify(live11), true)
	if OS.has_feature("web") and screen == "battle" and world != null:
		if shot_mode or _live_counter % 12 == 0:
			var half_l: Vector2 = screen_size / (2.0 * maxf(zoom, 0.001))
			var live: Dictionary = {
				"map_id": world.map_id, "mode": world.mode, "zoom": zoom,
				"fit_zoom": _fit_zoom(), "min_zoom": _min_zoom(), "max_zoom": 2.25,
				"cam_x": cam_center.x, "cam_y": cam_center.y,
				"screen_w": screen_size.x, "screen_h": screen_size.y,
				"view_w": screen_size.x / maxf(zoom, 0.001), "view_h": screen_size.y / maxf(zoom, 0.001),
				"world_w": world.world_w, "world_h": world.world_h,
				"view_inside": cam_center.x - half_l.x >= -1.0 and cam_center.y - half_l.y >= -1.0 and cam_center.x + half_l.x <= world.world_w + 1.0 and cam_center.y + half_l.y <= world.world_h + 1.0
			}
			JavaScriptBridge.eval("window.__cfP7Live = %s;" % JSON.stringify(live), true)

func _update_cursor() -> void:
	var mode: String = "default"
	if screen == "battle":
		if fire_mode or support_mode != "" or engineer_mode != "" or bomber_pick_open:
			mode = "attack"
		elif drag_active:
			mode = "move"
	if mode == _cursor_mode:
		return
	_cursor_mode = mode
	var piece_key: String = "cursor_" + mode
	var p: Dictionary = CFArt.ui_runtime(piece_key, "cursors")
	if p.is_empty():
		return
	var atlas: AtlasTexture = AtlasTexture.new()
	atlas.atlas = p["texture"]
	atlas.region = p["region"]
	var hotspot: Vector2 = Vector2(8, 8)
	if mode == "move":
		hotspot = Vector2(32, 10)
	elif mode == "attack":
		hotspot = Vector2(32, 32)
	Input.set_custom_mouse_cursor(atlas, Input.CURSOR_ARROW, hotspot)

func _refresh_lighting() -> void:
	if lighting != null:
		lighting.refresh(screen_size, anim_t)

func _overlay() -> Dictionary:
	return {
		"selected_unit": selected_unit,
		"selected_man": selected_man,
		"selected_building": selected_building,
		"selected_building_index": selected_building_index,
		"drag_active": drag_active,
		"drag_unit": drag_unit_id,
		"drag_target": drag_target,
		"drag_facing": drag_facing,
		"drag_frontage": drag_frontage,
		"group_units": group_units,
		"fire_mode": fire_mode,
		"support_mode": support_mode,
		"engineer_mode": engineer_mode,
		"bomber_pick_open": bomber_pick_open,
		"bomber_pick_cell": bomber_pick_cell,
		"bomber_pick_pos": bomber_pick_pos,
		"bomber_pick_blast": CFBomberTarget.blast_radius(),
		"support_hover": support_hover,
		"support_hover_own": support_hover_own,
		"support_panel_open": support_panel_open,
		"reveal_all": screen == "report",
		"menu_mode": screen == "menu",
		"us_ai_command": settings.us_ai_command
	}

func _refresh_view() -> void:
	if world == null:
		return
	view.refresh(world, _overlay(), screen_size, cam_center, zoom, anim_t)

func _clamp_camera() -> void:
	var ww: float = world.world_w if world != null else CF.WORLD_W
	var wh: float = world.world_h if world != null else CF.WORLD_H
	if _is_huge_map():
		# Keep the whole Grand Citadel viewport inside the map at every zoom.
		var half: Vector2 = screen_size / (2.0 * maxf(zoom, 0.001))
		var mx: float = minf(ww * 0.5, half.x)
		var my: float = minf(wh * 0.5, half.y)
		cam_center.x = clampf(cam_center.x, mx, ww - mx)
		cam_center.y = clampf(cam_center.y, my, wh - my)
		return
	cam_center.x = clampf(cam_center.x, minf(230.0, ww * 0.5), maxf(ww - 230.0, ww * 0.5))
	cam_center.y = clampf(cam_center.y, minf(170.0, wh * 0.5), maxf(wh - 170.0, wh * 0.5))

func _screen_to_world(pos: Vector2) -> Vector2:
	return cam_center + (pos - screen_size * 0.5) / zoom

func _world_to_screen(pos: Vector2) -> Vector2:
	return (pos - cam_center) * zoom + screen_size * 0.5

func _zoom_at(pos: Vector2, factor: float) -> void:
	var w_before: Vector2 = _screen_to_world(pos)
	zoom = clampf(zoom * factor, _min_zoom(), 2.25)
	var w_after: Vector2 = _screen_to_world(pos)
	cam_center += w_before - w_after
	_clamp_camera()

# ---------------------------------------------------------------------------
# UI actions
# ---------------------------------------------------------------------------

func _handle_ui(hit: Dictionary, pos: Vector2) -> void:
	var id: String = String(hit["action"])
	var data: Variant = hit["data"]
	var rect: Rect2 = hit["rect"]
	match id:
		"deploy":
			pending_existing_mode = "deploy"
			_open_loadout("existing")
			play_ui_sound()
		"menu_page":
			menu_page = String(data) if data != null else "main"
			play_ui_sound()
		"menu_back":
			if menu_page == "custom_loadout" and loadout_attach_open:
				loadout_attach_open = false
			elif menu_page == "custom_briefing":
				menu_page = "custom_map"
			elif menu_page == "custom_loadout":
				menu_page = "custom_briefing" if loadout_context == "custom" else "existing"
			else:
				menu_page = "main"
			play_ui_sound()
		"mission_select":
			selected_mission_id = String(data) if data != null else ""
			menu_page = "mission_detail"
			play_ui_sound()
		"start_mission":
			_start_mission(String(data) if data != null and String(data) != "" else selected_mission_id)
		"custom_pick_map":
			custom_map_id = String(data) if data != null else CFMaps.TEST_ID
			menu_page = "custom_mode"
			play_ui_sound("ui_confirm")
		"custom_pick_mode":
			custom_mode = String(data) if data != null else "firefight"
			menu_page = "custom_side"
			play_ui_sound("ui_confirm")
		"custom_pick_side":
			custom_side = clampi(int(data) if data != null else 0, 0, 1)
			menu_page = "custom_difficulty"
			play_ui_sound("ui_confirm")
		"custom_pick_difficulty":
			custom_difficulty = clampi(int(data) if data != null else 1, 0, 2)
			play_ui_sound("ui_confirm")
		"custom_pick_size":
			custom_battle_size = CF.normalize_battle_size(int(data) if data != null else CF.SIZE_SKIRMISH)
			menu_page = "custom_difficulty"
			play_ui_sound("ui_confirm")
		"custom_pick_force":
			# The mission opens on a short briefing first, like Firefight. No
			# battle starts from here, and the picker opens from its START word.
			menu_page = "custom_briefing"
			play_ui_sound("ui_confirm")
		"briefing_start":
			if menu_page == "custom_briefing":
				_open_loadout("custom")
				play_ui_sound("ui_confirm")
		"briefing_back":
			menu_page = "custom_map"
			play_ui_sound()
		"loadout_slot":
			# A tap on a row selects it. A second tap on the row already selected
			# opens its attachment panel, when its squad kind carries any.
			var tap_i: int = clampi(int(data) if data != null else 0, 0, maxi(0, loadout_slots.size() - 1))
			var tap_kind: String = String(loadout_choices[tap_i]) if tap_i < loadout_choices.size() else ""
			if tap_i == loadout_slot_index and loadout_attach_open:
				loadout_attach_open = false
			elif tap_i == loadout_slot_index and CFSquadAttachments.has_attachments(tap_kind):
				loadout_attach_slot = tap_i
				loadout_attach_open = true
			else:
				loadout_attach_open = false
			loadout_slot_index = tap_i
			loadout_last_index = loadout_slot_index
			play_ui_sound()
		"loadout_attach_open":
			var open_i: int = clampi(loadout_slot_index, 0, maxi(0, loadout_slots.size() - 1))
			var open_kind: String = String(loadout_choices[open_i]) if open_i < loadout_choices.size() else ""
			if loadout_slots.is_empty() or not CFSquadAttachments.has_attachments(open_kind):
				play_ui_sound()
				return
			loadout_attach_slot = open_i
			loadout_attach_open = true
			play_ui_sound("ui_confirm")
		"loadout_attach_set":
			# data is [slot name, choice id]: fit that choice on the open row.
			if data is Array and (data as Array).size() >= 2:
				var set_row: int = clampi(loadout_attach_slot, 0, maxi(0, loadout_slots.size() - 1))
				var set_kind: String = String(loadout_choices[set_row]) if set_row < loadout_choices.size() else ""
				var set_slot: String = String((data as Array)[0])
				var set_id: String = String((data as Array)[1])
				if not CFSquadAttachments.is_choice(set_kind, set_slot, set_id):
					play_ui_sound()
					return
				var set_picks: Dictionary = _attachments_for(set_row)
				set_picks[set_slot] = set_id
				while loadout_attachments.size() < loadout_slots.size():
					loadout_attachments.append({})
				loadout_attachments[set_row] = set_picks
				loadout_attach_slot = set_row
				loadout_slot_index = set_row
				loadout_last_index = set_row
				loadout_dirty = true
				play_ui_sound()
		"loadout_attach_close":
			loadout_attach_open = false
			play_ui_sound()
		"loadout_attach_pick":
			# data is [slot name, step]: the next choice on that slot of the open row.
			if data is Array and (data as Array).size() >= 2:
				var pick_row: int = clampi(loadout_attach_slot, 0, maxi(0, loadout_slots.size() - 1))
				var pick_kind: String = String(loadout_choices[pick_row]) if pick_row < loadout_choices.size() else ""
				var pick_slot: String = String((data as Array)[0])
				var picks: Dictionary = _attachments_for(pick_row)
				var cur_pick: String = String(picks.get(pick_slot, CFSquadAttachments.OFF))
				var next_pick: String = CFSquadAttachments.step(pick_kind, pick_slot, cur_pick, int((data as Array)[1]))
				if not CFSquadAttachments.is_choice(pick_kind, pick_slot, next_pick):
					play_ui_sound()
					return
				picks[pick_slot] = next_pick
				while loadout_attachments.size() < loadout_slots.size():
					loadout_attachments.append({})
				loadout_attachments[pick_row] = picks
				loadout_attach_slot = pick_row
				loadout_slot_index = pick_row
				loadout_last_index = pick_row
				loadout_dirty = true
				play_ui_sound()
		"loadout_step":
			if data is Array and (data as Array).size() >= 2 and not loadout_slots.is_empty():
				var si: int = clampi(int((data as Array)[0]), 0, loadout_slots.size() - 1)
				var opts: Array = (loadout_slots[si] as Dictionary)["options"]
				var cur_id: String = String(loadout_choices[si]) if si < loadout_choices.size() else ""
				var ci: int = 0
				for oi in range(opts.size()):
					if String((opts[oi] as Dictionary)["id"]) == cur_id:
						ci = oi
						break
				# A squad the force cannot pay for is greyed out and skipped, so one
				# tap never takes the spend over the map's budget.
				var next_id: String = CFSquadBudget.step_choice(_loadout_budget(), loadout_slots, loadout_choices, si, int((data as Array)[1]))
				if si < loadout_choices.size() and next_id != "" and next_id != cur_id:
					loadout_choices[si] = next_id
					# A new squad kind keeps only the entries its own set offers, so a
					# rifle scope is never left on a squad that cannot fit it.
					var next_picks: Dictionary = CFSquadAttachments.validate(next_id, _attachments_for(si))
					while loadout_attachments.size() < loadout_slots.size():
						loadout_attachments.append({})
					loadout_attachments[si] = next_picks
					loadout_dirty = true
				loadout_slot_index = si
				loadout_last_index = si
				play_ui_sound()
		"loadout_save":
			if not loadout_slots.is_empty():
				CFLoadouts.save(settings, loadout_side, loadout_mode, loadout_size, loadout_choices)
				play_ui_sound("ui_confirm")
		"loadout_recall_clear":
			# CLEAR puts the default force back and forgets this map's own force.
			CFLoadoutRecall.clear(settings, _loadout_map())
			loadout_choices = CFLoadouts.default_choices(loadout_side, loadout_mode, loadout_size)
			loadout_attachments = CFSquadAttachments.validate_all(loadout_slots, loadout_choices, [])
			loadout_recall_restored = false
			loadout_attach_open = false
			loadout_slot_index = 0
			loadout_last_index = 0
			loadout_dirty = true
			play_ui_sound()
		"loadout_reset":
			CFLoadouts.reset_saved(settings, loadout_side, loadout_mode, loadout_size)
			settings.save_to()
			loadout_choices = CFLoadouts.default_choices(loadout_side, loadout_mode, loadout_size)
			loadout_attachments = CFSquadAttachments.validate_all(loadout_slots, loadout_choices, [])
			loadout_attach_open = false
			loadout_slot_index = 0
			loadout_last_index = 0
			loadout_dirty = true
			play_ui_sound()
		"custom_start":
			# The start button stays off until a squad is picked and the spend fits
			# the map's budget, so no force deploys over budget.
			if menu_page == "custom_loadout" and not CFSquadBudget.start_ready(_loadout_budget(), loadout_slots, loadout_choices):
				play_ui_sound()
				return
			if battle_start_guard.take():
				if menu_page == "custom_loadout":
					if loadout_context == "existing":
						_start_existing_from_loadout()
					else:
						_start_custom_game()
				else:
					_start_custom_game()
		"start_existing_mode":
			pending_existing_mode = String(data) if data != null else "classic"
			_open_loadout("existing")
			play_ui_sound("ui_confirm")
		"civ_detail_toggle":
			if screen == "battle":
				if civ_detail_open:
					_civ_detail_close()
				else:
					_civ_detail_open_panel()
		"civ_detail_body":
			# A tap on the panel does nothing, so it never reaches the battle.
			pass
		"tactical_map_toggle":
			if screen == "battle":
				tactical_map_open = not tactical_map_open
				if tactical_map_open:
					command_menu_open = false
					orders_more_open = false
					field_guide_open = false
					support_panel_open = false
				play_ui_sound()
		"tactical_map_close":
			tactical_map_open = false
			play_ui_sound()
		"command_menu":
			if screen == "battle":
				command_menu_open = not command_menu_open
				if command_menu_open:
					tactical_map_open = false
					orders_more_open = false
					field_guide_open = false
					support_panel_open = false
				play_ui_sound()
		"command_close":
			command_menu_open = false
			play_ui_sound()
		"orders_more":
			if screen == "battle":
				orders_more_open = not orders_more_open
				if orders_more_open:
					command_menu_open = false
					tactical_map_open = false
					field_guide_open = false
				play_ui_sound()
		"field_guide":
			if screen == "battle":
				field_guide_open = true
				command_menu_open = false
				tactical_map_open = false
				orders_more_open = false
				play_ui_sound()
		"guide_close":
			field_guide_open = false
			play_ui_sound()
		"order_bomber_target":
			if screen == "battle":
				if bomber_pick_open:
					_cancel_bomber_pick()
					play_ui_sound()
				else:
					_open_bomber_pick()
		"cancel_order_mode":
			if screen == "battle":
				fire_mode = false
				_cancel_support_mode()
				_cancel_engineer_mode()
				_cancel_bomber_pick()
				play_ui_sound()
		"pause":
			_toggle_pause()
		"settings_open":
			settings_open = true
			settings_pad_page = false
			settings_keys_page = false
			settings_mission_page = false
			pad_awaiting = ""
			key_awaiting = ""
			play_ui_sound()
		"settings_tab":
			var tab: String = String(data) if data != null else "audio"
			settings_pad_page = tab == "controls" or tab == "keys"
			settings_keys_page = tab == "keys"
			settings_mission_page = tab == "mission"
			pad_awaiting = ""
			key_awaiting = ""
			play_ui_sound()
		"settings_pad_open":
			settings_pad_page = true
			settings_keys_page = false
			settings_mission_page = false
			pad_awaiting = ""
			key_awaiting = ""
			play_ui_sound()
		"settings_pad_back":
			settings_pad_page = false
			settings_keys_page = false
			settings_mission_page = false
			pad_awaiting = ""
			key_awaiting = ""
			play_ui_sound()
		"pad_rebind":
			pad_awaiting = String(data) if data != null else ""
			key_awaiting = ""
			play_ui_sound()
		"pad_reset":
			settings.pad_bindings = CFControls.defaults()
			settings.save_to()
			pad_awaiting = ""
			play_ui_sound("ui_confirm")
		"settings_keys_open":
			settings_pad_page = true
			settings_keys_page = true
			pad_awaiting = ""
			key_awaiting = ""
			play_ui_sound()
		"settings_keys_back":
			settings_keys_page = false
			key_awaiting = ""
			play_ui_sound()
		"key_rebind":
			key_awaiting = String(data) if data != null else ""
			pad_awaiting = ""
			play_ui_sound()
		"key_reset":
			settings.key_bindings = CFControls.key_defaults()
			settings.save_to()
			key_awaiting = ""
			play_ui_sound("ui_confirm")
		"settings_close":
			settings_open = false
			settings_pad_page = false
			settings_keys_page = false
			settings_mission_page = false
			pad_awaiting = ""
			key_awaiting = ""
			play_ui_sound()
		"toggle_sound":
			settings.toggle_sound()
			settings.save_to()
			play_ui_sound("ui_confirm")
		"toggle_radio":
			settings.toggle_radio()
			settings.save_to()
			play_ui_sound("ui_confirm")
		"vol_down":
			settings.change_volume(-0.1)
			settings.save_to()
			play_ui_sound("ui_confirm")
		"vol_up":
			settings.change_volume(0.1)
			settings.save_to()
			play_ui_sound("ui_confirm")
		"settings_reset":
			settings.sound_enabled = true
			settings.radio_enabled = true
			settings.volume = 0.8
			settings.us_ai_command = false
			settings.mission_tank = false
			settings.destruction_test = false
			settings.support_battle = false
			settings.ai_difficulty = 1
			settings.reset_loadouts()
			settings.pad_bindings = CFControls.defaults()
			settings.key_bindings = CFControls.key_defaults()
			combined_arms = false
			settings.save_to()
			if screen == "menu":
				_sync_battle_from_settings()
				_new_world()
			elif screen == "battle" or screen == "paused":
				world.us_ai_enabled = _benchmark_mode
			play_ui_sound("ui_confirm")
		"toggle_ai_command":
			settings.us_ai_command = not settings.us_ai_command
			settings.save_to()
			if (screen == "battle" or screen == "paused") and battle_mode == "firefight" and battle_side == CF.Team.US:
				world.us_ai_enabled = settings.us_ai_command or _benchmark_mode
			play_ui_sound("ui_confirm")
		"toggle_mission_tank":
			settings.mission_tank = not settings.mission_tank
			combined_arms = settings.tank_enabled()
			settings.save_to()
			if screen == "menu":
				_sync_battle_from_settings()
				_new_world()
			elif screen == "battle" or screen == "paused":
				_show_banner("TANK OPTION APPLIES ON RESTART", CFTheme.COL_AMBER, 2.2)
			play_ui_sound("ui_confirm")
		"toggle_support_battle":
			settings.support_battle = not settings.support_battle
			combined_arms = settings.tank_enabled()
			settings.save_to()
			if screen == "menu":
				_sync_battle_from_settings()
				_new_world()
				_show_banner("FIRE SUPPORT BATTLE ARMED" if settings.support_battle else "FIRE SUPPORT BATTLE OFF", CFTheme.COL_AMBER, 2.0)
			elif screen == "battle" or screen == "paused":
				_show_banner("FIRE SUPPORT OPTION APPLIES ON RESTART", CFTheme.COL_AMBER, 2.2)
			play_ui_sound("ui_confirm")
		"cycle_difficulty":
			settings.cycle_difficulty()
			settings.save_to()
			battle_difficulty = settings.ai_difficulty
			if world != null:
				world.difficulty = settings.ai_difficulty
			if screen == "battle" or screen == "paused":
				_show_banner("ENEMY DIFFICULTY: %s" % CFSupport.diff_name(settings.ai_difficulty), CFTheme.COL_AMBER, 1.8)
			play_ui_sound("ui_confirm")
		"support_panel":
			if screen == "battle":
				support_panel_open = not support_panel_open
				if support_panel_open:
					command_menu_open = false
					tactical_map_open = false
					orders_more_open = false
					field_guide_open = false
				_cancel_support_mode()
				play_ui_sound()
		"support_close":
			support_panel_open = false
			_cancel_support_mode()
			play_ui_sound()
		"support_action":
			if screen == "battle":
				_toggle_support_mode(String(data))
		"order_mortar_he":
			if screen == "battle":
				_toggle_support_mode("mortar_he")
		"order_mortar_smoke":
			if screen == "battle":
				_toggle_support_mode("mortar_smoke")
		"order_smoke":
			if screen == "battle":
				_toggle_support_mode("squad_smoke")
		"order_place_av":
			if screen == "battle":
				_toggle_engineer_mode("av_mine")
		"order_place_ied":
			if screen == "battle":
				_toggle_engineer_mode("ap_ied")
		"order_mark_mine":
			if screen == "battle":
				_engineer_mark_nearest()
		"order_clear_mine":
			if screen == "battle":
				_toggle_engineer_mode("clear")
		"toggle_destruction_test":
			settings.destruction_test = not settings.destruction_test
			combined_arms = settings.tank_enabled()
			settings.save_to()
			if screen == "menu":
				_sync_battle_from_settings()
				_new_world()
				_show_banner("DESTRUCTION TEST MAP ARMED" if settings.destruction_test else "DESTRUCTION TEST MAP OFF", CFTheme.COL_AMBER, 2.0)
			elif screen == "battle" or screen == "paused":
				_show_banner("DESTRUCTION TEST OPTION APPLIES ON RESTART", CFTheme.COL_AMBER, 2.2)
			play_ui_sound("ui_confirm")
		"order_stairs":
			_order_stairs()
		"order_hold":
			_order_hold()
		"order_suppress":
			_order_suppress()
		"order_rally":
			_order_rally()
		"order_resupply":
			_order_resupply()
		"speed":
			if screen == "battle":
				speed = 2 if speed == 1 else 1
				play_ui_sound()
		"select_unit":
			_cancel_support_mode()
			_cancel_engineer_mode()
			command_menu_open = false
			orders_more_open = false
			_select_unit(int(data))
			if int(data) != world.player_unit_id() and int(data) != CF.UNIT_MORTAR:
				support_panel_open = false
		"jump_squad":
			_jump_squad(int(data))
		"jump_sector":
			_jump_sector(int(data))
		"group_all":
			_toggle_group_all()
		"tank_prev":
			_cycle_active_vehicle(-1)
		"tank_next":
			_cycle_active_vehicle(1)
		"select_man":
			_select_unit(world.player_unit_id())
			selected_man = int(data)
			play_ui_sound()
		"select_building":
			if screen == "battle":
				command_menu_open = false
				field_guide_open = false
				var want_idx: int = int(data) if data != null else 0
				if selected_building and selected_building_index == want_idx:
					selected_building = false
					selected_building_index = -1
					selected_unit = world.player_unit_id()
				else:
					selected_building = true
					selected_building_index = clampi(want_idx, 0, maxi(0, world.buildings.size() - 1))
					selected_unit = -1
					group_units.clear()
				selected_man = -1
				fire_mode = false
				_cancel_engineer_mode()
				play_ui_sound()
		"minimap":
			if screen == "battle":
				_jump_from_minimap(rect, pos)
				if tactical_map_open:
					tactical_map_open = false
		"order_stance":
			_toggle_prone()
		"order_hold_fire":
			_toggle_hold_fire()
		"order_rot_l":
			_rotate_order(-deg_to_rad(15.0))
		"order_rot_r":
			_rotate_order(deg_to_rad(15.0))
		"order_narrow":
			_change_frontage(-0.10)
		"order_wide":
			_change_frontage(0.10)
		"order_fire":
			_toggle_fire_mode()
		"order_halt":
			_halt_tank()
		"pause_resume":
			screen = "battle"
			tactical_map_open = false
			command_menu_open = false
			orders_more_open = false
			field_guide_open = false
			play_ui_sound()
		"pause_restart":
			_start_battle()
		"pause_menu":
			_to_menu()
		"report_again":
			_start_battle()
		"report_menu":
			_to_menu()
		"continue_save":
			_continue_save()
		"debrief_continue":
			_debrief_continue()
		"debrief_back":
			_to_menu()
			menu_page = "missions"
			play_ui_sound()

func _jump_from_minimap(r: Rect2, pos: Vector2) -> void:
	var pad: float = 5.0
	var map_r: Rect2 = Rect2(r.position.x + pad, r.position.y + pad, r.size.x - pad * 2.0, r.size.y - pad * 2.0)
	var ww: float = world.world_w if world != null else CF.WORLD_W
	var wh: float = world.world_h if world != null else CF.WORLD_H
	var sc: float = minf(map_r.size.x / ww, map_r.size.y / wh)
	var off: Vector2 = map_r.position + (map_r.size - Vector2(ww, wh) * sc) * 0.5
	var wp: Vector2 = (pos - off) / sc
	cam_center = wp
	_clamp_camera()
	play_ui_sound()

func _select_unit(uid: int) -> void:
	if uid < 0 or uid >= world.units.size():
		return
	orders_more_open = false
	command_menu_open = false
	if uid == CF.UNIT_WARHORSE and world.vehicles.is_empty():
		return
	var ukind: String = String(world.units[uid]["kind"])
	if (ukind == "infantry" or ukind == "mortar") and int(world.units[uid]["member_ids"].size()) == 0:
		return
	if not group_units.has(uid):
		group_units.clear()
	selected_unit = uid
	selected_building = false
	selected_building_index = -1
	fire_mode = false
	if uid != world.player_unit_id():
		_cancel_engineer_mode()
	if ukind == "mortar":
		support_panel_open = true
		tactical_map_open = false
		field_guide_open = false
	if ukind == "infantry" or ukind == "mortar":
		selected_man = -1
		for mid in world.units[uid]["member_ids"]:
			var s: CFSoldier = world.soldiers[mid]
			if s.alive:
				selected_man = s.id
				break
	else:
		selected_man = -1
	# A bomber with no picked target cannot be sent, so the pick opens with him.
	if bomber_pick_open and bomber_pick_unit != uid:
		bomber_pick_open = false
		bomber_pick_unit = -1
		bomber_pick_cell = Rect2()
	if screen == "battle" and world.unit_bomber_waiting(uid):
		bomber_pick_open = true
		bomber_pick_unit = uid
		bomber_pick_pos = world.unit_effective_centroid(uid)
		_snap_bomber_pick()
	play_ui_sound()

func _toggle_prone() -> void:
	if selected_building or selected_unit < 0:
		return
	var unit: Dictionary = world.units[selected_unit]
	if unit["kind"] != "infantry" or not world.unit_is_alive(selected_unit):
		return
	var want: bool = not bool(unit["force_prone"])
	for uid in _order_unit_ids():
		if String(world.units[uid]["kind"]) == "infantry" and world.unit_is_alive(uid):
			world.set_unit_prone(uid, want)
	play_ui_sound()

func _toggle_hold_fire() -> void:
	if selected_building or selected_unit < 0 or not world.unit_is_alive(selected_unit):
		return
	var unit: Dictionary = world.units[selected_unit]
	var want: bool = not bool(unit["hold_fire"])
	for uid in _order_unit_ids():
		if world.unit_is_alive(uid):
			world.set_unit_hold_fire(uid, want)
	fire_mode = false
	play_ui_sound()

func _toggle_fire_mode() -> void:
	_cancel_engineer_mode()
	if selected_building or world.player_side != CF.Team.US or selected_unit != CF.UNIT_WARHORSE or world.vehicles.is_empty():
		return
	if not world.unit_is_alive(CF.UNIT_WARHORSE):
		return
	_cancel_support_mode()
	fire_mode = not fire_mode
	play_ui_sound()

func _order_unit_ids() -> Array[int]:
	var out: Array[int] = []
	if selected_unit >= 0 and group_units.size() > 1 and group_units.has(selected_unit):
		for uid in group_units:
			if uid >= 0 and uid < world.units.size() and world.unit_is_alive(uid):
				out.append(uid)
	if out.is_empty() and selected_unit >= 0 and selected_unit < world.units.size():
		out.append(selected_unit)
	return out

func _order_hold() -> void:
	if selected_building or selected_unit < 0 or not world.unit_is_alive(selected_unit):
		return
	var ok: bool = false
	for uid in _order_unit_ids():
		var kind: String = String(world.units[uid]["kind"])
		if kind != "infantry" and kind != "mortar":
			continue
		if world.issue_hold_order(uid):
			ok = true
	if not ok:
		return
	_cancel_support_mode()
	play_ui_sound("ui_confirm")

func _order_suppress() -> void:
	if selected_building or selected_unit < 0 or not world.unit_is_alive(selected_unit):
		return
	var any_ok: bool = false
	var enemy_unit: int = world.enemy_unit_id()
	for uid in _order_unit_ids():
		if String(world.units[uid]["kind"]) != "infantry":
			continue
		var unit: Dictionary = world.units[uid]
		var target: Vector2 = Vector2.INF
		if world.unit_is_spotted_by(world.player_side, enemy_unit):
			target = world.unit_effective_centroid(enemy_unit)
		elif world.unit_effective_count(enemy_unit) > 0 and uid == selected_unit:
			target = world.unit_effective_centroid(uid) + Vector2.from_angle(float(unit["order_facing"])) * 260.0
		if target == Vector2.INF or uid != selected_unit:
			target = world.unit_effective_centroid(uid) + Vector2.from_angle(float(unit["order_facing"])) * 260.0
		target = world.clamp_world(target, 24.0)
		if world.order_suppress(uid, target):
			any_ok = true
	if any_ok:
		play_ui_sound("ui_confirm")
		_show_banner("SUPPRESSING FIRE", CFTheme.COL_AMBER, 1.6)
	else:
		play_ui_sound("ui")
		_show_banner("NO MACHINE GUN OR NO AMMO", CFTheme.COL_WARN, 1.8)

func _order_rally() -> void:
	if selected_building or selected_unit < 0 or not world.unit_is_alive(selected_unit):
		return
	var any_ok: bool = false
	for uid in _order_unit_ids():
		if String(world.units[uid]["kind"]) == "infantry" and world.order_rally(uid):
			any_ok = true
	if any_ok:
		play_ui_sound("ui_confirm")
	else:
		_show_banner("RALLY NOT READY", CFTheme.COL_WARN, 1.5)
		play_ui_sound("ui")

func _order_resupply() -> void:
	if selected_building or selected_unit < 0 or not world.unit_is_alive(selected_unit):
		return
	var any_ok: bool = false
	for uid in _order_unit_ids():
		if String(world.units[uid]["kind"]) == "infantry" and world.order_resupply(uid):
			any_ok = true
	if any_ok:
		play_ui_sound("ui_confirm")
		_show_banner("MOVING TO SUPPLY POINT", CFTheme.COL_US, 1.6)
	else:
		_show_banner("SUPPLY POINT EMPTY", CFTheme.COL_WARN, 1.6)
		play_ui_sound("ui")

func _order_stairs() -> void:
	if selected_building or selected_unit < 0 or not world.unit_is_alive(selected_unit):
		return
	var any_ok: bool = false
	for uid in _order_unit_ids():
		if String(world.units[uid]["kind"]) == "infantry" and world.order_stairs(uid):
			any_ok = true
	if any_ok:
		play_ui_sound("ui_confirm")
		_show_banner("STAIRS ORDER - CHANGING FLOOR", CFTheme.COL_AMBER, 1.6)
	else:
		play_ui_sound("ui")
		_show_banner("MOVE SQUAD TO A BUILDING WITH STAIRS", CFTheme.COL_WARN, 1.8)

func _halt_tank() -> void:
	if selected_unit != CF.UNIT_WARHORSE or not world.unit_is_alive(CF.UNIT_WARHORSE) or world.vehicles.is_empty():
		return
	var v: CFVehicle = world.vehicles[clampi(int(world.units[CF.UNIT_WARHORSE].get("vehicle_id", 0)), 0, world.vehicles.size() - 1)]
	v.has_move_target = false
	v.manual_fire_active = false
	v.path = PackedVector2Array()
	world.units[CF.UNIT_WARHORSE]["order_pos"] = v.pos
	world.units[CF.UNIT_WARHORSE]["has_order"] = false
	fire_mode = false
	play_ui_sound()

func _rotate_order(delta_ang: float) -> void:
	if drag_active:
		drag_facing = wrapf(drag_facing + delta_ang, -PI, PI)
		drag_custom_facing = true
		play_ui_sound()
		return
	if selected_building or selected_unit < 0 or not world.unit_is_alive(selected_unit):
		return
	var unit: Dictionary = world.units[selected_unit]
	var new_facing: float = wrapf(float(unit["order_facing"]) + delta_ang, -PI, PI)
	world.issue_move_order(selected_unit, unit["order_pos"], new_facing, float(unit["order_frontage"]))
	play_ui_sound()

func _change_frontage(delta_f: float) -> void:
	if drag_active:
		drag_frontage = clampf(drag_frontage + delta_f, 0.70, 1.40)
		play_ui_sound()
		return
	if selected_building or selected_unit < 0 or not world.unit_is_alive(selected_unit):
		return
	var unit: Dictionary = world.units[selected_unit]
	if unit["kind"] != "infantry":
		return
	var new_f: float = clampf(float(unit["order_frontage"]) + delta_f, 0.70, 1.40)
	if absf(new_f - float(unit["order_frontage"])) > 0.001:
		world.issue_move_order(selected_unit, unit["order_pos"], float(unit["order_facing"]), new_f)
		play_ui_sound()

# ---------------------------------------------------------------------------
# Civilian panel open and close
# ---------------------------------------------------------------------------

## The chip opens the panel, and the panel remembers the battle focus it covers.
func _civ_detail_open_panel() -> void:
	civ_detail_open = true
	civ_detail_focus_unit = selected_unit
	play_ui_sound("ui_confirm")

## The panel rect as it is drawn this frame, so a tap can be told from a tap on
## the battle behind it.
func _civ_detail_panel_rect() -> Rect2:
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var total: int = int(world.get("civilian_total")) if world != null else 0
	var dead: int = int(world.get("civilian_dead")) if world != null else 0
	var limit: int = int(world.get("civilian_limit")) if world != null else 0
	var chip: Rect2 = CFCivHud.chip_rect_limited(vp, total, dead, limit, CFCivHud.font_scale(vp))
	return CFCivDetail.panel_rect(vp, chip, 4, CFCivDetail.scale_for(vp))

## Closing the panel puts the battle focus back where it was, so the tap or key
## that closed it never moves the player's selection.
func _civ_detail_close() -> void:
	civ_detail_open = false
	if world != null and civ_detail_focus_unit >= 0 and civ_detail_focus_unit < world.units.size() and world.unit_is_alive(civ_detail_focus_unit):
		selected_unit = civ_detail_focus_unit
		selected_building = false
		selected_building_index = -1
		var ids: Array = world.units[selected_unit]["member_ids"]
		selected_man = int(ids[0]) if ids.size() > 0 else -1
	civ_detail_focus_unit = -1
	play_ui_sound()

# ---------------------------------------------------------------------------
# World pointer input (touch and mouse)
# ---------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	# A controller row that waits for a button takes the next pad press. Escape or
	# a tap anywhere else cancels, so a player is never stuck on the page.
	if pad_awaiting != "":
		if event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed:
			settings.pad_bindings = CFControls.rebind(settings.pad_bindings, pad_awaiting, (event as InputEventJoypadButton).button_index)
			settings.save_to()
			pad_awaiting = ""
			play_ui_sound("ui_confirm")
			if get_viewport() != null:
				get_viewport().set_input_as_handled()
			return
		if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo and (event as InputEventKey).keycode == KEY_ESCAPE:
			pad_awaiting = ""
			if get_viewport() != null:
				get_viewport().set_input_as_handled()
			return
	# While the civilian panel is open every pad button goes to the panel: B
	# closes it, any other button does nothing, and none reaches the battle.
	if civ_detail_open and event is InputEventJoypadButton:
		var jb: InputEventJoypadButton = event
		# B sits on BACK in the default layout and on CLOSE PANEL beside it, and
		# the table reads the first match, so the panel takes either id.
		var pad_act: String = CFControls.action_for_button(settings.pad_bindings, jb.button_index)
		if jb.pressed and (pad_act == "close" or pad_act == "back"):
			_civ_detail_close()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_pointer_down(event.index, event.position)
		else:
			_pointer_up(event.index, event.position)
	elif event is InputEventScreenDrag:
		_pointer_move(event.index, event.position)
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_pointer_down(1000, event.position)
			else:
				_pointer_up(1000, event.position)
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed and screen == "battle":
			_zoom_at(event.position, 1.10)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed and screen == "battle":
			_zoom_at(event.position, 1.0 / 1.10)
		elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed and screen == "battle":
			_right_click(event.position)
	elif event is InputEventMouseMotion:
		if pointers.has(1000):
			_pointer_move(1000, event.position)
	elif event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion:
		# The pre-match force picker works with no mouse.
		if _picker_input(event):
			get_viewport().set_input_as_handled()

func _picker_input(event: InputEvent) -> bool:
	return CFPickerInput.input(self, event)

## Thin wrapper: the picker body is in ui/cf_picker_input.gd since audit item C3.
func picker_action(action: String) -> bool:
	return CFPickerInput.action(self, action)

func _pointer_down(id: int, pos: Vector2) -> void:
	sound.unlocked = true
	# A tap on the civilian fail panel goes back to the menu.
	if screen == "civ_fail":
		pointers.clear()
		_to_menu()
		return
	if screen == "menu" or screen == "paused" or screen == "report":
		var hit: Dictionary = ui.hit_test(pos)
		if not hit.is_empty():
			pointers[id] = {"kind": "ui", "start": pos, "last": pos, "moved": false}
			_handle_ui(hit, pos)
		return
	if screen != "battle":
		return
	# A tap on the civilian panel is kept by the panel, and a tap outside it
	# closes the panel. Neither one becomes a battle order.
	if civ_detail_open:
		if CFCivDetail.tap_result(pos, _civ_detail_panel_rect()) == CFCivDetail.RESULT_CLOSE:
			_civ_detail_close()
		pointers[id] = {"kind": "ui", "start": pos, "last": pos, "moved": false}
		return
	var hit2: Dictionary = ui.hit_test(pos)
	if not hit2.is_empty():
		pointers[id] = {"kind": "ui", "start": pos, "last": pos, "moved": false}
		_handle_ui(hit2, pos)
		return
	var wp: Vector2 = _screen_to_world(pos)
	if bomber_pick_open:
		_confirm_bomber_pick(wp)
		pointers[id] = {"kind": "ui", "start": pos, "last": pos, "moved": false}
		return
	if support_mode != "":
		_refresh_support_hover(pos)
		_issue_support_target(wp)
		pointers[id] = {"kind": "ui", "start": pos, "last": pos, "moved": false}
		return
	if engineer_mode != "":
		_issue_engineer_target(wp)
		pointers[id] = {"kind": "ui", "start": pos, "last": pos, "moved": false}
		return
	if fire_mode:
		_issue_tank_fire(wp)
		pointers[id] = {"kind": "ui", "start": pos, "last": pos, "moved": false}
		return
	if drag_active:
		var handle: Vector2 = drag_target + Vector2.from_angle(drag_facing) * 74.0
		if pos.distance_to(_world_to_screen(handle)) <= 34.0:
			rotate_pointer_id = id
			pointers[id] = {"kind": "rotate", "start": pos, "last": pos, "moved": false}
		else:
			pointers[id] = {"kind": "ignore", "start": pos, "last": pos, "moved": false}
		return
	# Marker drag takes priority over tapping the men under it.
	var marker_uid: int = -1
	for uid in _player_marker_units():
		if uid >= world.units.size() or not world.unit_is_alive(uid):
			continue
		if uid == CF.UNIT_WARHORSE and world.vehicles.is_empty():
			continue
		var ms: Vector2 = _world_to_screen(world.unit_marker_pos(uid))
		var rad: float = 36.0 if uid == selected_unit else 29.0
		if ms.distance_to(pos) <= rad:
			marker_uid = uid
			break
	if marker_uid != -1:
		_select_unit(marker_uid)
		_begin_drag(marker_uid, id, pos)
		return
	var candidate: Dictionary = _pick_candidate(wp, pos)
	if candidate.is_empty():
		pointers[id] = {"kind": "pan_pending", "start": pos, "last": pos, "moved": false, "candidate": {}}
	else:
		pointers[id] = {"kind": "pending", "start": pos, "last": pos, "moved": false, "candidate": candidate}

func _begin_drag(uid: int, id: int, pos: Vector2) -> void:
	var unit: Dictionary = world.units[uid]
	drag_active = true
	drag_unit_id = uid
	drag_pointer_id = id
	drag_moved = false
	drag_custom_facing = false
	drag_target = world.unit_marker_pos(uid)
	drag_facing = float(unit["order_facing"])
	drag_frontage = float(unit["order_frontage"])
	rotate_pointer_id = -1
	pointers[id] = {"kind": "drag", "start": pos, "last": pos, "moved": false}

func _cancel_drag() -> void:
	drag_active = false
	drag_unit_id = -1
	drag_pointer_id = -1
	drag_moved = false
	drag_custom_facing = false
	rotate_pointer_id = -1

func _player_marker_units() -> Array:
	var out: Array = []
	if world == null:
		return out
	if world.battle_size >= CF.SIZE_GRAND:
		for uid in world.player_squad_ids():
			out.append(uid)
		if world.player_side == CF.Team.US and world.vehicles.size() > 0:
			out.append(CF.UNIT_WARHORSE)
		return out
	var pu: int = world.player_unit_id()
	if pu >= 0:
		out.append(pu)
	if world.player_side == CF.Team.US:
		out.append(CF.UNIT_WARHORSE)
		if world.units.size() > CF.UNIT_MORTAR:
			out.append(CF.UNIT_MORTAR)
	elif world.units.size() > CF.UNIT_HORNET:
		out.append(CF.UNIT_HORNET)
	return out

## Unit cards shown on the left column. Grand battles show every player squad
## plus the tank; small and standard battles keep the original card list.
func _player_card_units() -> Array:
	var out: Array = []
	if world == null:
		return out
	if world.battle_size >= CF.SIZE_GRAND:
		for uid in world.player_squad_ids():
			out.append(uid)
		if world.player_side == CF.Team.US and world.vehicles.size() > 0:
			out.append(CF.UNIT_WARHORSE)
		return out
	out.append(world.player_unit_id())
	if world.vehicles.size() > 0 and world.player_side == CF.Team.US:
		out.append(CF.UNIT_WARHORSE)
	if world.units.size() > CF.UNIT_MORTAR and world.unit_is_alive(CF.UNIT_MORTAR) and world.player_side == CF.Team.US:
		out.append(CF.UNIT_MORTAR)
	if world.player_side == CF.Team.INS and world.units.size() > CF.UNIT_HORNET and world.unit_is_alive(CF.UNIT_HORNET):
		out.append(CF.UNIT_HORNET)
	return out

func _player_jump_squads() -> Array[int]:
	var out: Array[int] = []
	if world == null:
		return out
	for uid in world.player_squad_ids():
		if world.unit_total_count(uid) > 0 and world.unit_is_alive(uid):
			out.append(uid)
	if out.is_empty():
		var pu: int = world.player_unit_id()
		if pu >= 0:
			out.append(pu)
	return out

## The same list, built once per sim tick. The jump bar asks for it on every
## frame it draws, and a frame can draw many times between two ticks. The list
## only changes when the sim steps or the battle swaps in a new world, so the
## cache is keyed on both. Treat what comes back as read only; the bar only
## reads it.
func player_jump_squads_cached() -> Array[int]:
	if world == null:
		_jump_cache_world = 0
		_jump_cache_tick = -1
		return []
	var wid: int = int(world.get_instance_id())
	if _jump_cache_tick == world.tick and _jump_cache_world == wid:
		return _jump_cache
	_jump_cache = _player_jump_squads()
	_jump_cache_tick = world.tick
	_jump_cache_world = wid
	jump_cache_builds += 1
	return _jump_cache

func _jump_squad(uid: int) -> void:
	if screen != "battle" or world == null or uid < 0 or uid >= world.units.size():
		return
	if not world.unit_is_alive(uid):
		return
	_cancel_support_mode()
	_cancel_engineer_mode()
	if world.battle_size < CF.SIZE_GRAND or not group_units.has(uid):
		_select_unit(uid)
	else:
		selected_unit = uid
		if String(world.units[uid]["kind"]) == "infantry":
			selected_man = -1
			for mid in world.units[uid]["member_ids"]:
				var js: CFSoldier = world.soldiers[int(mid)]
				if js.alive:
					selected_man = js.id
					break
	cam_center = world.unit_center_pos(uid)
	_clamp_camera()
	play_ui_sound()

func _jump_sector(index: int) -> void:
	if screen != "battle" or world == null or index < 0 or index >= world.objectives.size():
		return
	cam_center = world.objectives[index]["pos"]
	_clamp_camera()
	play_ui_sound()

func _toggle_group_all() -> void:
	if screen != "battle" or world == null:
		return
	if world.battle_size < CF.SIZE_GRAND:
		return
	var squads: Array[int] = _player_jump_squads()
	if squads.size() <= 1:
		group_units.clear()
		play_ui_sound()
		return
	var already: bool = group_units.size() == squads.size()
	if already:
		for uid in squads:
			if not group_units.has(uid):
				already = false
				break
	if already:
		group_units.clear()
		_show_banner("GROUP CLEARED", CFTheme.COL_AMBER, 1.4)
	else:
		group_units = squads.duplicate()
		selected_unit = squads[0]
		selected_man = -1
		for mid in world.units[selected_unit]["member_ids"]:
			var gs: CFSoldier = world.soldiers[int(mid)]
			if gs.alive:
				selected_man = gs.id
				break
		_show_banner("GROUP READY  ·  %d SQUADS" % squads.size(), CFTheme.COL_US, 1.8)
	play_ui_sound("ui_confirm" if group_units.size() > 1 else "ui")

func _issue_group_move_order(target_pos: Vector2, facing: float, frontage: float, anchor_uid: int) -> void:
	if group_units.size() > 1 and group_units.has(anchor_uid):
		var anchor_now: Vector2 = world.unit_marker_pos(anchor_uid)
		var delta: Vector2 = target_pos - anchor_now
		for uid in group_units:
			if uid < 0 or uid >= world.units.size() or not world.unit_is_alive(uid):
				continue
			if uid == CF.UNIT_WARHORSE and world.vehicles.is_empty():
				continue
			var p: Vector2 = world.clamp_world(world.unit_marker_pos(uid) + delta, 26.0)
			world.issue_move_order(uid, p, facing, frontage)
	else:
		world.issue_move_order(anchor_uid, target_pos, facing, frontage)

func _pick_candidate(wp: Vector2, spos: Vector2) -> Dictionary:
	# Friendly soldiers first.
	var best_man: CFSoldier = null
	var best_d: float = 22.0
	for s in world.soldiers:
		if not s.alive or s.team != world.player_side:
			continue
		var d: float = _world_to_screen(s.pos).distance_to(spos)
		if d < best_d:
			best_d = d
			best_man = s
	if best_man != null:
		return {"type": "soldier", "unit": best_man.unit_id, "man": best_man.id}
	# Friendly tank (combined-arms variant only).
	if world.player_side == CF.Team.US and world.vehicles.size() > 0 and world.unit_is_alive(CF.UNIT_WARHORSE):
		var best_v: CFVehicle = null
		var best_vd: float = 32.0
		for v in world.vehicles:
			if not v.alive or v.team != CF.Team.US:
				continue
			var vd: float = _world_to_screen(v.pos).distance_to(spos)
			if vd < best_vd:
				best_vd = vd
				best_v = v
		if best_v != null:
			return {"type": "tank"}
	# Buildings: pick the nearest one whose footprint contains the tap.
	if not _point_hits_marker_screen(spos):
		var best_bi: int = -1
		var best_area: float = 1.0e20
		for bi in range(world.buildings.size()):
			var bld: CFBuilding = world.buildings[bi]
			if bld.rect.grow(6.0).has_point(wp):
				var area: float = bld.rect.size.x * bld.rect.size.y
				if area < best_area:
					best_area = area
					best_bi = bi
		if best_bi >= 0:
			return {"type": "building", "index": best_bi}
	return {}

func _point_hits_marker_screen(spos: Vector2) -> bool:
	for uid in _player_marker_units():
		if uid < world.units.size() and world.unit_is_alive(uid) and _world_to_screen(world.unit_marker_pos(uid)).distance_to(spos) <= 36.0:
			return true
	return false

func _pointer_move(id: int, pos: Vector2) -> void:
	if support_mode != "" and screen == "battle":
		_refresh_support_hover(pos)
	if bomber_pick_open and screen == "battle":
		_refresh_bomber_pick(pos)
	if not pointers.has(id):
		return
	var p: Dictionary = pointers[id]
	var kind: String = String(p["kind"])
	match kind:
		"drag":
			if pos.distance_to(p["start"]) > 3.0:
				drag_moved = true
				p["moved"] = true
			if drag_moved:
				var wp: Vector2 = world.clamp_world(_screen_to_world(pos), 26.0)
				drag_target = wp
				if not drag_custom_facing:
					var c: Vector2 = world.unit_center_pos(drag_unit_id)
					if c.distance_to(drag_target) > 28.0:
						drag_facing = (drag_target - c).angle()
			p["last"] = pos
		"rotate":
			var wp2: Vector2 = _screen_to_world(pos)
			drag_facing = (wp2 - drag_target).angle()
			drag_custom_facing = true
			p["last"] = pos
		"pending", "pan_pending":
			if pos.distance_to(p["start"]) > 7.0:
				p["kind"] = "pan"
				p["moved"] = true
				p["last"] = pos
		"pan":
			var other_id: int = _other_pan_pointer(id)
			if other_id != -1:
				var other: Dictionary = pointers[other_id]
				var old_a: Vector2 = p["last"]
				var old_b: Vector2 = other["last"]
				var old_mid: Vector2 = (old_a + old_b) * 0.5
				var new_mid: Vector2 = (pos + old_b) * 0.5
				var old_dist: float = old_a.distance_to(old_b)
				var new_dist: float = pos.distance_to(old_b)
				if old_dist > 8.0 and new_dist > 8.0:
					var world_mid: Vector2 = _screen_to_world(old_mid)
					zoom = clampf(zoom * (new_dist / old_dist), _min_zoom(), 2.25)
					cam_center = world_mid - (new_mid - screen_size * 0.5) / zoom
					_clamp_camera()
				p["last"] = pos
			else:
				var delta: Vector2 = pos - (p["last"] as Vector2)
				cam_center -= delta / zoom
				_clamp_camera()
				p["last"] = pos
		_:
			p["last"] = pos

func _other_pan_pointer(id: int) -> int:
	for k in pointers.keys():
		if int(k) != id and String(pointers[k]["kind"]) == "pan":
			return int(k)
	return -1

func _pointer_up(id: int, pos: Vector2) -> void:
	if not pointers.has(id):
		return
	var p: Dictionary = pointers[id]
	var kind: String = String(p["kind"])
	pointers.erase(id)
	if screen != "battle":
		return
	match kind:
		"drag":
			if id == drag_pointer_id:
				if drag_moved:
					_issue_group_move_order(drag_target, drag_facing, drag_frontage, drag_unit_id)
					play_ui_sound("ui_confirm")
				_cancel_drag()
				# Release any second-thumb pointers that belonged to the drag gesture.
				for k in pointers.keys():
					var kk: String = String(pointers[k]["kind"])
					if kk == "rotate" or kk == "ignore":
						pointers.erase(k)
		"rotate":
			rotate_pointer_id = -1
		"pending":
			if not bool(p["moved"]) and pos.distance_to(p["start"]) < 9.0:
				var cand: Dictionary = p["candidate"]
				match String(cand.get("type", "")):
					"soldier":
						_select_unit(int(cand["unit"]))
						selected_man = int(cand["man"])
						play_ui_sound()
					"tank":
						_select_unit(CF.UNIT_WARHORSE)
					"building":
						selected_building = true
						selected_building_index = int(cand.get("index", 0))
						selected_unit = -1
						selected_man = -1
						fire_mode = false
						play_ui_sound()
		"pan_pending":
			if not bool(p["moved"]) and pos.distance_to(p["start"]) < 9.0:
				_empty_tap(pos)
		_:
			pass

func _empty_tap(pos: Vector2) -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	if selected_building:
		selected_building = false
		selected_building_index = -1
		if selected_unit < 0:
			_select_unit(world.player_unit_id())
	# Keep the current unit selected. A double tap jumps the camera to the tapped ground.
	if now - _last_empty_tap_time < 0.34 and pos.distance_to(_last_empty_tap_pos) < 44.0:
		var wp: Vector2 = _screen_to_world(pos)
		cam_center = wp
		_clamp_camera()
		_last_empty_tap_time = -10.0
	else:
		_last_empty_tap_time = now
		_last_empty_tap_pos = pos

func _issue_tank_fire(wp: Vector2) -> void:
	if not world.unit_is_alive(CF.UNIT_WARHORSE):
		return
	world.issue_fire_order(CF.UNIT_WARHORSE, wp)
	fire_mode = false
	play_ui_sound("ui_confirm")

# ---------------------------------------------------------------------------
# Phase 3B support targeting (mortar, artillery, smoke, drone, air)
# ---------------------------------------------------------------------------

func _cancel_support_mode() -> void:
	support_mode = ""
	support_pending = {}

# ---------------------------------------------------------------------------
# Suicide bomber target pick
# ---------------------------------------------------------------------------

## Open the target pick for the selected squad. A player bomber stands where he
## started until this pick lands, so the pick comes before he is sent anywhere.
func _open_bomber_pick() -> void:
	if screen != "battle" or world == null:
		return
	if not world.unit_bomber_ready(selected_unit):
		_show_banner("NO BOMBER IN THIS SQUAD", CFTheme.COL_WARN, 2.0)
		play_ui_sound("ui")
		return
	fire_mode = false
	_cancel_support_mode()
	_cancel_engineer_mode()
	_cancel_drag()
	support_panel_open = false
	bomber_pick_open = true
	bomber_pick_unit = selected_unit
	bomber_pick_pos = world.unit_effective_centroid(selected_unit)
	_snap_bomber_pick()
	play_ui_sound("ui_confirm")

## Snap the aim to the whole cell the point falls in.
func _snap_bomber_pick() -> void:
	if world == null:
		return
	var ws: Vector2 = Vector2(world.world_w, world.world_h)
	bomber_pick_cell = CFBomberTarget.cell_rect(bomber_pick_pos, ws)
	bomber_pick_pos = CFBomberTarget.cell_center(bomber_pick_pos, ws)

## Move the aim to a screen point while the pick is open.
func _refresh_bomber_pick(pos: Vector2 = Vector2.INF) -> void:
	if not bomber_pick_open or world == null:
		return
	if pos != Vector2.INF:
		bomber_pick_pos = world.clamp_world(_screen_to_world(pos), 12.0)
	_snap_bomber_pick()

## Escape, right click or a second tap on TARGET: the pick closes and no order
## goes to the squad.
func _cancel_bomber_pick() -> void:
	bomber_pick_open = false
	bomber_pick_unit = -1
	bomber_pick_cell = Rect2()

## Send the picked cell to the bomber. The cell centre is the spot he walks to.
func _confirm_bomber_pick(wp: Vector2) -> void:
	if not bomber_pick_open or world == null:
		return
	bomber_pick_pos = world.clamp_world(wp, 12.0)
	_snap_bomber_pick()
	var r: Dictionary = world.order_bomber_target(bomber_pick_unit, bomber_pick_pos)
	if bool(r.get("ok", false)):
		bomber_pick_open = false
		bomber_pick_unit = -1
		var c: Vector2i = CFBomberTarget.cell_index(bomber_pick_pos, Vector2(world.world_w, world.world_h))
		bomber_pick_cell = Rect2()
		_show_banner(CFBomberTarget.set_text(c), CFTheme.COL_AMBER, 2.4)
		play_ui_sound("ui_confirm")
	else:
		_show_banner(String(r.get("reason", "NO BOMBER IN THIS SQUAD")), CFTheme.COL_WARN, 2.0)
		play_ui_sound("ui")

# ---------------------------------------------------------------------------
# Phase 3C engineer targeting (place AV mine, place IED, mark, clear)
# ---------------------------------------------------------------------------

func _cancel_engineer_mode() -> void:
	engineer_mode = ""

func _selected_infantry_uid() -> int:
	if world == null:
		return -1
	if selected_unit >= 0 and selected_unit < world.units.size():
		var u: Dictionary = world.units[selected_unit]
		if int(u["team"]) == world.player_side and String(u["kind"]) == "infantry" and world.unit_effective_count(selected_unit) > 0:
			return selected_unit
	return world.player_unit_id()

## Grand battles give every squad an engineer. Use the selected squad if it has
## one, else fall back to the first player squad with a living engineer.
func _engineer_squad_unit() -> int:
	if world == null:
		return -1
	if selected_unit >= 0 and selected_unit < world.units.size():
		var u: Dictionary = world.units[selected_unit]
		if int(u["team"]) == world.player_side and String(u["kind"]) == "infantry" and world.unit_engineer_count(selected_unit) > 0:
			return selected_unit
	for uid in world.player_squad_ids():
		if world.unit_is_alive(uid) and world.unit_engineer_count(uid) > 0:
			return uid
	return -1

func _toggle_engineer_mode(mode: String) -> void:
	if screen != "battle":
		return
	orders_more_open = false
	command_menu_open = false
	var puid: int = _engineer_squad_unit()
	if puid < 0 or world.unit_engineer_count(puid) <= 0:
		_show_banner("NO ENGINEER IN YOUR SQUAD", CFTheme.COL_WARN, 2.0)
		play_ui_sound("ui")
		return
	if engineer_mode == mode:
		_cancel_engineer_mode()
		play_ui_sound()
		return
	fire_mode = false
	_cancel_support_mode()
	_cancel_drag()
	support_panel_open = false
	engineer_mode = mode
	play_ui_sound("ui_confirm")

func _engineer_mark_nearest() -> void:
	var puid: int = _engineer_squad_unit()
	if puid < 0 or world.unit_engineer_count(puid) <= 0:
		_show_banner("NO ENGINEER IN YOUR SQUAD", CFTheme.COL_WARN, 2.0)
		play_ui_sound("ui")
		return
	var eng: CFSoldier = world.unit_engineer(puid)
	var from_pos: Vector2 = eng.pos if eng != null else world.unit_effective_centroid(puid)
	var rm: Dictionary = world.mark_nearest_spotted_mine(world.player_side, from_pos, 560.0)
	if bool(rm.get("ok", false)):
		_show_banner("MINE MARKED FOR TEAM", CFTheme.COL_US, 1.8)
		play_ui_sound("ui_confirm")
	else:
		_show_banner(String(rm.get("reason", "NO SPOTTED MINE")), CFTheme.COL_WARN, 1.8)
		play_ui_sound("ui")

func _issue_engineer_target(wp: Vector2) -> void:
	if engineer_mode == "":
		return
	var puid: int = _engineer_squad_unit()
	if puid < 0 or world.unit_engineer_count(puid) <= 0:
		_cancel_engineer_mode()
		_show_banner("NO ENGINEER IN YOUR SQUAD", CFTheme.COL_WARN, 2.0)
		return
	if engineer_mode == "av_mine" or engineer_mode == "ap_ied":
		var kind: String = engineer_mode
		var rp: Dictionary = world.place_mine(world.player_side, puid, kind, wp)
		if bool(rp.get("ok", false)):
			engineer_mode = ""
			var kits: Dictionary = world.unit_engineer_kits(puid)
			_show_banner("%s PLACED  ·  AV %d  IED %d" % [CFMines.kind_short(kind), int(kits["av"]), int(kits["ied"])], CFTheme.COL_US, 2.0)
			play_ui_sound("ui_confirm")
		else:
			_show_banner(String(rp.get("reason", "CANNOT PLACE MINE")), CFTheme.COL_WARN, 2.0)
			play_ui_sound("ui")
		return
	if engineer_mode == "clear":
		var eng: CFSoldier = world._nearest_engineer(world.player_side, puid, wp)
		if eng == null:
			_cancel_engineer_mode()
			_show_banner("NO ENGINEER IN YOUR SQUAD", CFTheme.COL_WARN, 2.0)
			return
		var m: Dictionary = world.mine_near(world.player_side, wp, 48.0)
		if m.is_empty():
			m = world.mine_near(world.player_side, eng.pos, CFMines.ENGINEER_CLEAR_RADIUS + 8.0)
		if m.is_empty():
			_show_banner("NO SPOTTED MINE NEAR ENGINEER", CFTheme.COL_WARN, 2.0)
			play_ui_sound("ui")
			return
		var rc: Dictionary = world.order_clear_mine(eng.id, int(m["id"]))
		if bool(rc.get("ok", false)):
			engineer_mode = ""
			_show_banner("CLEARING MINE - 2.0s - HOLD POSITION", CFTheme.COL_AMBER, 2.0)
			play_ui_sound("ui_confirm")
		else:
			_show_banner(String(rc.get("reason", "CANNOT CLEAR MINE")), CFTheme.COL_WARN, 2.0)
			play_ui_sound("ui")

func _support_mode_radius(mode: String) -> float:
	match mode:
		"arty_he": return CFSupport.ARTY_HE_RADIUS
		"arty_smoke": return CFSupport.ARTY_SMOKE_RADIUS
		"air": return CFSupport.AIR_IMPACT_RADIUS
		"mortar_he": return CFSupport.MORTAR_HE_RADIUS
		"mortar_smoke": return CFSupport.MORTAR_SMOKE_RADIUS
		"squad_smoke": return CFSupport.SMOKE_GRENADE_RADIUS
		"drone": return CFSupport.DRONE_PATROL_RADIUS
		_: return 0.0
	return 0.0

func _support_mode_hurts(mode: String) -> bool:
	return mode == "arty_he" or mode == "air" or mode == "mortar_he"

func _support_mode_label(mode: String) -> String:
	match mode:
		"arty_he": return "ARTILLERY HE"
		"arty_smoke": return "ARTILLERY SMOKE"
		"air": return "AIR STRIKE"
		"mortar_he": return "MORTAR HE"
		"mortar_smoke": return "MORTAR SMOKE"
		"squad_smoke": return "SMOKE GRENADE"
		"drone": return "RECON DRONE PATROL"
		_: return "SUPPORT"
	return "SUPPORT"

func _toggle_support_mode(mode: String) -> void:
	if screen != "battle":
		return
	orders_more_open = false
	command_menu_open = false
	if support_mode == mode:
		_cancel_support_mode()
		play_ui_sound()
		return
	fire_mode = false
	_cancel_engineer_mode()
	_cancel_drag()
	support_pending = {}
	support_mode = mode
	support_hover = world.clamp_world(cam_center, 20.0)
	if mode.begins_with("mortar") or mode == "squad_smoke":
		selected_building = false
		selected_building_index = -1
	if mode.begins_with("mortar"):
		support_panel_open = true
	_refresh_support_hover()
	play_ui_sound("ui_confirm")

func _refresh_support_hover(pos: Vector2 = Vector2.INF) -> void:
	if support_mode == "" or screen != "battle":
		return
	if pos != Vector2.INF:
		support_hover = world.clamp_world(_screen_to_world(pos), 18.0)
	var rad: float = _support_mode_radius(support_mode)
	if _support_mode_hurts(support_mode):
		support_hover_own = world.friendly_in_area(CF.Team.US, support_hover, rad + 10.0)
	else:
		support_hover_own = world.friendly_in_area(CF.Team.US, support_hover, rad)

func _issue_support_target(wp: Vector2) -> void:
	var mode: String = support_mode
	if mode == "":
		return
	wp = world.clamp_world(wp, 18.0)
	support_hover = wp
	_refresh_support_hover()
	# Friendly-fire warning: if own units are in a lethal target area, first tap only warns.
	if _support_mode_hurts(mode):
		var rad: float = _support_mode_radius(mode)
		var own: int = world.friendly_in_area(CF.Team.US, wp, rad + 10.0)
		if own > 0 and (support_pending.is_empty() or float(Time.get_ticks_msec()) / 1000.0 - float(support_pending.get("time", 0.0)) > 6.0):
			support_pending = {"mode": mode, "target": wp, "time": Time.get_ticks_msec() / 1000.0}
			_show_banner("FRIENDLY UNITS IN TARGET AREA - TAP AGAIN TO CONFIRM", CFTheme.COL_BAD, 3.0)
			play_ui_sound("alert")
			return
		support_pending = {}
	match mode:
		"squad_smoke":
			var sm_uid: int = _selected_infantry_uid()
			var rs: Dictionary = world.throw_smoke_grenade(sm_uid, wp)
			if bool(rs.get("ok", false)):
				support_mode = ""
				_show_banner("SMOKE GRENADE OUT", CFTheme.COL_US, 1.8)
				play_ui_sound("ui_confirm")
			else:
				_show_banner(String(rs.get("reason", "NO SMOKE")), CFTheme.COL_WARN, 2.0)
				play_ui_sound("ui")
		"mortar_he", "mortar_smoke":
			var kind: String = "he" if mode == "mortar_he" else "smoke"
			var rm: Dictionary = world.call_mortar(CF.Team.US, CF.UNIT_MORTAR, wp, kind)
			if bool(rm.get("ok", false)):
				support_mode = ""
				_show_banner("MORTAR %s AWAY - %.1fs FLIGHT" % ["HE" if kind == "he" else "SMOKE", float(rm["delay"])], CFTheme.COL_AMBER, 2.2)
				play_ui_sound("ui_confirm")
			else:
				_show_banner(String(rm.get("reason", "MORTAR CANNOT FIRE")), CFTheme.COL_WARN, 2.2)
				play_ui_sound("ui")
		"arty_he", "arty_smoke":
			var akind: String = "he" if mode == "arty_he" else "smoke"
			var ra: Dictionary = world.request_artillery(CF.Team.US, wp, akind)
			if bool(ra.get("ok", false)):
				support_mode = ""
				_show_banner("%s FIRE MISSION - SHELLS INBOUND %.1fs" % ["HE" if akind == "he" else "SMOKE", float(ra["delay"])], CFTheme.COL_AMBER, 2.4)
				play_ui_sound("ui_confirm")
			else:
				_show_banner(String(ra.get("reason", "ARTILLERY UNAVAILABLE")), CFTheme.COL_WARN, 2.2)
				play_ui_sound("ui")
		"air":
			var rai: Dictionary = world.request_air_strike(CF.Team.US, wp)
			if bool(rai.get("ok", false)):
				support_mode = ""
				_show_banner("AIR STRIKE INBOUND - %.1fs TO ONE PASS" % float(rai["delay"]), CFTheme.COL_BAD, 2.6)
				play_ui_sound("ui_confirm")
			else:
				_show_banner(String(rai.get("reason", "AIR UNAVAILABLE")), CFTheme.COL_WARN, 2.2)
				play_ui_sound("ui")
		"drone":
			var rd: Dictionary = world.request_drone(CF.Team.US, wp)
			if bool(rd.get("ok", false)):
				support_mode = ""
				_show_banner("DRONE PATROL MOVED" if bool(rd.get("relocated", false)) else "RECON DRONE LAUNCHED", CFTheme.COL_US, 2.0)
				play_ui_sound("ui_confirm")
			else:
				_show_banner(String(rd.get("reason", "NO DRONE")), CFTheme.COL_WARN, 2.0)
				play_ui_sound("ui")

func _right_click(pos: Vector2) -> void:
	if bomber_pick_open:
		_cancel_bomber_pick()
		return
	if engineer_mode != "":
		_cancel_engineer_mode()
		return
	if support_mode != "" or not support_pending.is_empty():
		_cancel_support_mode()
		return
	if fire_mode:
		fire_mode = false
		return
	if selected_unit == CF.UNIT_WARHORSE and not selected_building and world.unit_is_alive(CF.UNIT_WARHORSE):
		_issue_tank_fire(_screen_to_world(pos))

# ---------------------------------------------------------------------------
# Desktop keyboard
# ---------------------------------------------------------------------------

## Run one remapped keyboard action in the battle. Every action the key table
## names is here, so a key press and a rebind both end in the same call.
func _run_key_action(action: String) -> bool:
	match action:
		"pause":
			_toggle_pause()
		"suppress":
			_order_suppress()
		"rally":
			_order_rally()
		"resupply":
			_order_resupply()
		"hold":
			_order_hold()
		"prone":
			_toggle_prone()
		"hold_fire":
			_toggle_hold_fire()
		"fire_mode":
			_toggle_fire_mode()
		"support":
			if world.player_side == CF.Team.US:
				support_panel_open = not support_panel_open
			_cancel_support_mode()
			_cancel_engineer_mode()
			play_ui_sound()
		"mine":
			_toggle_engineer_mode("av_mine")
		"ied":
			_toggle_engineer_mode("ap_ied")
		"clear":
			_toggle_engineer_mode("clear")
		_:
			return false
	return true

func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	sound.unlocked = true
	var key: int = event.keycode
	if key == KEY_F3 and debug_switches_allowed():
		show_perf = not show_perf
		return
	# A KEYBOARD row that waits for a key takes the next key press. Escape
	# cancels and keeps the old key, so a player is never stuck on the page.
	if key_awaiting != "":
		if key == KEY_ESCAPE:
			key_awaiting = ""
			play_ui_sound()
			return
		settings.key_bindings = CFControls.key_rebind(settings.key_bindings, key_awaiting, key)
		settings.save_to()
		key_awaiting = ""
		play_ui_sound("ui_confirm")
		return
	if settings_open:
		if key == KEY_ESCAPE or key == KEY_ENTER or key == KEY_KP_ENTER:
			settings_open = false
			play_ui_sound()
		return
	# While the civilian panel is open no key reaches the battle.
	if civ_detail_open:
		if CFCivDetail.key_result(key) == CFCivDetail.RESULT_CLOSE:
			_civ_detail_close()
		return
	match screen:
		"menu":
			if key == KEY_ENTER or key == KEY_KP_ENTER or key == KEY_SPACE:
				if menu_page == "main":
					_start_battle()
				elif menu_page == "mission_detail" and selected_mission_id != "":
					_start_mission(selected_mission_id)
				elif menu_page == "custom_difficulty":
					_open_loadout("custom")
					play_ui_sound("ui_confirm")
				elif menu_page == "custom_loadout":
					if loadout_context == "existing":
						_start_existing_from_loadout()
					else:
						_start_custom_game()
		"paused":
			# The key the player put PAUSE on also lifts the pause.
			var pause_key: int = CFControls.key_for(CFControls.clean_keys(settings.key_bindings), "pause")
			if key == pause_key or key == KEY_ENTER or key == KEY_ESCAPE:
				screen = "battle"
				play_ui_sound()
			elif key == KEY_R and CFControls.key_action_for(CFControls.clean_keys(settings.key_bindings), key) == "":
				_start_battle()
		"report":
			if key == KEY_ENTER or key == KEY_KP_ENTER:
				_start_battle()
			elif key == KEY_ESCAPE:
				_to_menu()
		"civ_fail":
			if key == KEY_ENTER or key == KEY_KP_ENTER or key == KEY_ESCAPE or key == KEY_SPACE:
				_to_menu()
		"debrief":
			if key == KEY_ENTER or key == KEY_KP_ENTER:
				_debrief_continue()
			elif key == KEY_ESCAPE:
				_to_menu()
				menu_page = "missions"
		"battle":
			# The remapped battle keys come first, so a key the player moved acts on
			# its own action and never on the one it used to hold.
			var battle_key: String = CFControls.key_action_for(CFControls.clean_keys(settings.key_bindings), key)
			if battle_key != "":
				_run_key_action(battle_key)
				return
			match key:
				KEY_ESCAPE:
					if bomber_pick_open:
						_cancel_bomber_pick()
					elif tactical_map_open:
						tactical_map_open = false
					elif command_menu_open:
						command_menu_open = false
					elif orders_more_open:
						orders_more_open = false
					elif field_guide_open:
						field_guide_open = false
					elif drag_active:
						_cancel_drag()
						pointers.clear()
					elif engineer_mode != "":
						_cancel_engineer_mode()
					elif support_mode != "" or not support_pending.is_empty():
						_cancel_support_mode()
					elif support_panel_open:
						support_panel_open = false
					elif fire_mode:
						fire_mode = false
					elif selected_building:
						selected_building = false
						selected_building_index = -1
						_select_unit(world.player_unit_id())
					else:
						_toggle_pause()
				KEY_1:
					_select_unit(world.player_unit_id())
				KEY_2:
					if world.player_side == CF.Team.US:
						_select_unit(CF.UNIT_WARHORSE)
				KEY_3:
					if world.units.size() > CF.UNIT_MORTAR:
						_select_unit(CF.UNIT_MORTAR)
				KEY_G:
					if selected_unit == world.player_unit_id() and world.player_side == CF.Team.US:
						_toggle_support_mode("squad_smoke")
				KEY_K:
					_engineer_mark_nearest()
				KEY_B:
					selected_building = not selected_building
					selected_building_index = 0 if selected_building else -1
					selected_unit = -1 if selected_building else world.player_unit_id()
					selected_man = -1
					fire_mode = false
					play_ui_sound()
				KEY_T:
					_order_stairs()
				KEY_Q:
					_rotate_order(-deg_to_rad(15.0))
				KEY_E:
					_rotate_order(deg_to_rad(15.0))
				KEY_Z:
					_change_frontage(-0.10)
				KEY_X:
					_change_frontage(0.10)
				KEY_EQUAL, KEY_KP_ADD:
					_zoom_at(screen_size * 0.5, 1.12)
				KEY_MINUS, KEY_KP_SUBTRACT:
					_zoom_at(screen_size * 0.5, 1.0 / 1.12)
				KEY_F1:
					if debug_switches_allowed():
						show_perf = not show_perf

# ---------------------------------------------------------------------------
# Notification hooks
# ---------------------------------------------------------------------------

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if screen == "battle":
			_toggle_pause()
		elif screen == "paused":
			screen = "battle"
		elif screen == "report":
			_to_menu()
		else:
			get_tree().quit()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if screen == "battle" and not _benchmark_mode:
			_toggle_pause()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		get_tree().quit()

# ---------------------------------------------------------------------------
# Events, feedback and original synthesized audio
# ---------------------------------------------------------------------------

func _handle_events(events: Array) -> void:
	for e in events:
		var t: String = String(e["type"])
		var pos: Vector2 = e.get("pos", Vector2(640, 360))
		match t:
			"shot":
				var snd: String = String(e.get("sound", "shot_rifle"))
				var sclass: String = String(e.get("weapon_class", "rifle"))
				var vol: float = -5.0
				if sclass == "smg":
					vol = -7.5
				elif sclass == "lmg":
					vol = -3.5
				elif sclass == "dmr":
					vol = -2.0
				elif sclass == "launcher" or sclass == "atgm" or String(e.get("weapon", "")) == "rocket_pod":
					vol = 0.0
				if bool(e.get("low", false)):
					vol = -10.0
				play_world_sound(snd, pos, vol)
			"ricochet":
				play_world_sound("ricochet" if int(e.get("surface", 0)) != 0 or (int(world.tick) % 2 == 0) else "ricochet2", pos, -9.0)
			"reload":
				play_world_sound("reload", pos, -8.0)
			"wounded":
				play_world_sound("wounded" if int(e.get("team", 0)) == CF.Team.US else "wounded2", pos, -4.0)
				if int(e.get("team", 0)) == CF.Team.US:
					_show_banner("MAN DOWN - MEDIC MOVING", CFTheme.COL_WARN, 2.2)
					play_radio_sound("radio", -3.0)
			"death":
				if int(e.get("team", 0)) == CF.Team.US:
					_show_banner("%s KILLED" % String(e.get("name", "SOLDIER")).to_upper(), CFTheme.COL_BAD, 2.2)
			"aid_start":
				play_world_sound("aid", pos, -5.0)
			"aid":
				play_world_sound("aid", pos, -2.0)
				_show_banner("%s PATCHED UP" % String(e.get("name", "SOLDIER")).to_upper(), CFTheme.COL_GOOD, 2.2)
			"resupply":
				play_world_sound("ammo", pos, -5.0)
			"radio":
				var kind: String = String(e.get("kind", ""))
				if kind != "man_down":
					play_radio_sound("radio", -4.0)
			"radio_ack":
				play_radio_sound("radio_ack", -5.0)
			"rally":
				play_radio_sound("radio", -2.0)
				if int(e.get("team", 0)) == CF.Team.US:
					_show_banner("SQUAD RALLIED", CFTheme.COL_GOOD, 1.8)
			"tool_fire":
				pass
			"mine_placed":
				if int(e.get("team", 1)) == CF.Team.US:
					_show_banner("%s PLACED" % CFMines.kind_short(String(e.get("kind", CFMines.KIND_AV))), CFTheme.COL_US, 1.8)
					play_world_sound("ui_confirm", pos, -8.0)
			"mine_spotted":
				var sp_team: int = int(e.get("team", 0))
				if sp_team == CF.Team.US:
					_show_banner("MINE SPOTTED - %s" % CFMines.kind_short(String(e.get("kind", CFMines.KIND_AV))), CFTheme.COL_WARN, 2.2)
					play_radio_sound("radio", -4.0)
				else:
					_show_banner("ENEMY SPOTTED YOUR MINE", CFTheme.COL_WARN, 2.0)
					play_radio_sound("radio", -5.0)
			"mine_marked":
				if int(e.get("team", 1)) == CF.Team.US:
					_show_banner("MINE MARKED FOR TEAM", CFTheme.COL_US, 1.8)
			"mine_triggered":
				var vt: int = int(e.get("victim_team", -1))
				var vkind: String = String(e.get("kind", CFMines.KIND_AV))
				if vt == CF.Team.US:
					_show_banner("VEHICLE HIT A MINE" if String(e.get("victim", "")) == "vehicle" else "IED TRIGGERED - MAN DOWN", CFTheme.COL_BAD, 2.8)
				elif vt == CF.Team.INS:
					_show_banner("ENEMY HIT A %s" % CFMines.kind_short(vkind), CFTheme.COL_GOOD, 2.2)
				play_world_sound("explosion", pos, 1.0)
			"mine_cleared":
				if int(e.get("by_team", 1)) == CF.Team.US:
					_show_banner("MINE CLEARED", CFTheme.COL_GOOD, 2.0)
				else:
					_show_banner("ENEMY CLEARED A MINE", CFTheme.COL_WARN, 2.0)
				play_world_sound("ui_confirm", pos, -6.0)
			"mine_clear_start":
				if int(e.get("team", 1)) == CF.Team.US:
					_show_banner("CLEARING MINE - HOLD POSITION", CFTheme.COL_AMBER, 2.0)
				else:
					_show_banner("ENEMY ENGINEER CLEARING A MINE", CFTheme.COL_WARN, 2.0)
			"mine_clear_interrupted":
				if int(e.get("team", 1)) == CF.Team.US:
					_show_banner("MINE CLEAR INTERRUPTED", CFTheme.COL_WARN, 1.8)
			"mine_hazard":
				if int(e.get("team", 1)) == CF.Team.US:
					_show_banner("HIDDEN MINE NEARBY - WATCH YOUR STEP", CFTheme.COL_BAD, 2.4)
					play_radio_sound("alert", -5.0)
			"vehicle_mine_reroute":
				if int(e.get("team", 1)) == CF.Team.US:
					_show_banner("VEHICLE REROUTING AROUND MINEFIELD", CFTheme.COL_AMBER, 2.0)
				else:
					_show_banner("ENEMY VEHICLE AVOIDING MINEFIELD", CFTheme.COL_GOOD, 2.0)
			"contact":
				var team: int = int(e["team"])
				var unit_id: int = int(e["unit"])
				if team == CF.Team.US:
					if unit_id == CF.UNIT_RED_CELL:
						_show_banner("CONTACT! INSURGENT CELL SPOTTED", CFTheme.COL_WARN, 2.6)
						play_radio_sound("radio", -4.0)
					elif unit_id == CF.UNIT_HORNET:
						_show_banner("CONTACT! ROCKET TEAM SPOTTED", CFTheme.COL_WARN, 2.6)
						play_radio_sound("radio", -4.0)
				elif unit_id == CF.UNIT_ALPHA:
					_show_banner("CONTACT! ALPHA SQUAD IN THE FIGHT", CFTheme.COL_WARN, 2.4)
					play_radio_sound("radio", -5.0)
			"surrender":
				var st_team: int = int(e.get("team", 0))
				if st_team == CF.Team.INS:
					_show_banner("ENEMY SQUAD SURRENDERS - %d CAPTURED" % int(e.get("count", 0)), CFTheme.COL_GOOD, 3.0)
				else:
					_show_banner("ALPHA SQUAD SURRENDERS", CFTheme.COL_BAD, 3.0)
				play_radio_sound("radio", -2.0)
				if world.result != "" and (end_delay < 0.0 or end_delay > 0.5):
					end_delay = 0.5
			"explosion":
				play_world_sound("explosion", pos, 0.0 if bool(e.get("shell", false)) else -2.0)
			"mortar_fired":
				play_world_sound("mortar_fire", pos, 1.0)
				var mteam: int = int(e.get("team", 0))
				_show_banner("MORTAR %s AWAY - %.1fs FLIGHT" % ["HE" if String(e.get("kind", "he")) == "he" else "SMOKE", float(e.get("flight", 2.0))] if mteam == CF.Team.US else "ENEMY MORTAR FIRE - INBOUND", CFTheme.COL_AMBER if mteam == CF.Team.US else CFTheme.COL_WARN, 2.2 if mteam == CF.Team.US else 2.6)
				play_radio_sound("radio", -5.0)
			"support_called":
				var stype: String = String(e.get("support_type", "artillery"))
				var skind: String = String(e.get("kind", "he"))
				var steam: int = int(e.get("team", 0))
				var sdelay: float = float(e.get("delay", 0.0))
				if stype == "air":
					_show_banner("AIR STRIKE INBOUND - %.1fs TO ONE PASS" % sdelay if steam == CF.Team.US else "ENEMY AIR STRIKE INBOUND - TAKE COVER", CFTheme.COL_BAD, 3.0)
				elif steam == CF.Team.US:
					var tag: String = "SPOTTER ON TARGET" if bool(e.get("spotted", false)) else "NO SPOTTER - WIDE LADDER"
					_show_banner("%s FIRE MISSION - %.1fs - %s" % ["HE" if skind == "he" else "SMOKE", sdelay, tag], CFTheme.COL_AMBER, 2.6)
				else:
					_show_banner("ENEMY %s FIRE MISSION - INBOUND %.1fs" % ["HE" if skind == "he" else "SMOKE", sdelay], CFTheme.COL_WARN, 2.8)
				if int(e.get("own_in_area", 0)) > 0 and _support_mode_hurts(("arty_" + skind) if stype == "artillery" else "air"):
					_show_banner("WARNING - OWN UNITS IN TARGET AREA", CFTheme.COL_BAD, 3.0)
				play_radio_sound("radio", -4.0)
				play_radio_sound("radio_ack", -6.0)
			"incoming_warning":
				var now_ms: int = Time.get_ticks_msec()
				var wkind: String = String(e.get("kind", ""))
				play_world_sound("incoming_whistle", pos, -2.0 if wkind.begins_with("arty") or wkind == "air" else -6.0)
				if now_ms - _last_warn_banner_ms > 450:
					_last_warn_banner_ms = now_ms
					_show_banner("SHELL INBOUND - %.1fs - TAKE COVER" % float(e.get("time", 0.0)), CFTheme.COL_BAD, 1.2)
			"support_impact":
				if int(e.get("hits", 0)) > 0 and (String(e.get("kind", "")) == "arty_he" or String(e.get("kind", "")) == "air"):
					_show_banner("SHELLS ON TARGET - %d HIT" % int(e.get("hits", 0)), CFTheme.COL_AMBER, 1.6)
			"smoke_landed":
				play_world_sound("smoke_pop", pos, -1.0)
				if int(e.get("team", 0)) == CF.Team.US:
					_show_banner("SMOKE SCREEN RISING - SIGHT BLOCKED", CFTheme.COL_US, 1.8)
				else:
					_show_banner("ENEMY SMOKE SCREEN", CFTheme.COL_WARN, 1.8)
			"smoke_grenade_thrown":
				play_world_sound("ui_confirm", pos, -8.0)
			"drone_launched":
				play_world_sound("drone_buzz", pos, -1.0)
				_show_banner("RECON DRONE LAUNCHED" if int(e.get("team", 0)) == CF.Team.US else "ENEMY RECON DRONE LAUNCHED", CFTheme.COL_US if int(e.get("team", 0)) == CF.Team.US else CFTheme.COL_WARN, 2.0)
			"drone_moved":
				_show_banner("DRONE MOVING TO NEW PATROL POINT", CFTheme.COL_US, 1.8)
			"drone_hit":
				play_world_sound("ricochet", pos, -8.0)
			"drone_down":
				play_world_sound("hit", pos, 0.0)
				_show_banner("DRONE SHOT DOWN" if int(e.get("team", 0)) == CF.Team.US else "ENEMY DRONE SHOT DOWN", CFTheme.COL_BAD if int(e.get("team", 0)) == CF.Team.US else CFTheme.COL_GOOD, 2.4)
			"drone_returned":
				_show_banner("DRONE RETURNED - READY TO RELAUNCH", CFTheme.COL_US, 1.8)
			"support_wasted":
				if int(e.get("team", 1)) == CF.Team.INS:
					_show_banner("ENEMY SHELLS WASTED ON EMPTY GROUND", CFTheme.COL_GOOD, 2.0)
			"tank_hit":
				var hit_team: int = int(e.get("team", CF.Team.US))
				if bool(e.get("throwable", false)):
					_show_banner("ENEMY VEHICLE HIT BY THROWN WEAPON" if hit_team == CF.Team.INS else "VEHICLE HIT BY THROWN WEAPON", CFTheme.COL_WARN, 2.2)
				elif hit_team == CF.Team.US:
					_show_banner("WARHORSE HIT - %s ARMOUR" % String(e["side"]).to_upper(), CFTheme.COL_BAD, 2.6)
				else:
					_show_banner("ENEMY VEHICLE HIT - %s ARMOUR" % String(e["side"]).to_upper(), CFTheme.COL_GOOD, 2.0)
				play_world_sound("hit", pos, 3.0)
			"tank_destroyed", "vehicle_destroyed":
				var dkind: String = String(e.get("kind", "mbt"))
				var dteam: int = int(e.get("team", CF.Team.US))
				var dname: String = CFVehicles.name_for(dkind).to_upper()
				if dteam == CF.Team.US:
					_show_banner("%s DESTROYED" % dname, CFTheme.COL_BAD, 3.0)
				else:
					_show_banner("ENEMY %s DESTROYED" % dname, CFTheme.COL_GOOD, 2.6)
				play_world_sound("tank", pos, 2.0)
			"vehicle_immobilized":
				var iteam: int = int(e.get("team", CF.Team.US))
				var why: String = String(e.get("reason", "tracks")).to_upper()
				_show_banner(("WARHORSE IMMOBILIZED - %s" if iteam == CF.Team.US else "ENEMY VEHICLE IMMOBILIZED - %s") % why, CFTheme.COL_BAD if iteam == CF.Team.US else CFTheme.COL_GOOD, 2.6)
				play_world_sound("hit", pos, 0.0)
			"vehicle_optics_lost":
				var oteam: int = int(e.get("team", CF.Team.US))
				_show_banner("WARHORSE OPTICS LOST - NEARLY BLIND" if oteam == CF.Team.US else "ENEMY VEHICLE OPTICS LOST", CFTheme.COL_BAD if oteam == CF.Team.US else CFTheme.COL_GOOD, 2.8)
			"vehicle_brew":
				var bteam: int = int(e.get("team", CF.Team.US))
				_show_banner("AMMO RACK FIRE - CREW BAILING OUT!" if bteam == CF.Team.INS else "WARHORSE AMMO RACK FIRE - BAIL OUT!", CFTheme.COL_WARN, 2.8)
				play_world_sound("alert", pos, -6.0)
			"vehicle_module":
				var mteam: int = int(e.get("team", CF.Team.US))
				if bool(e.get("dead", false)) and mteam == CF.Team.US:
					pass
			"vehicle_jolt":
				if float(e.get("intensity", 0.0)) > 0.75 and int(world.tick) % 5 == 0:
					play_world_sound("hit", pos, -16.0)
			"vehicle_throw_deflect":
				_show_banner("THROWN WEAPON BOUNCED OFF ARMOUR", CFTheme.COL_MUTED, 1.8)
			"vehicle_penetrated", "vehicle_fire", "vehicle_brew_up":
				pass
			"building_state":
				var st: int = int(e["state"])
				var bname: String = String(e.get("name", "BUILDING"))
				if bname.length() > 18:
					bname = bname.substr(0, 18)
				match st:
					CF.BuildingState.SCARRED:
						_show_banner("%s SCARRED" % bname, CFTheme.COL_AMBER, 2.2)
					CF.BuildingState.DAMAGED:
						_show_banner("%s DAMAGED - WALL BREACHED" % bname, CFTheme.COL_WARN, 2.8)
					CF.BuildingState.PARTIALLY_COLLAPSED:
						_show_banner("%s PARTIALLY COLLAPSED" % bname, CFTheme.COL_WARN, 3.0)
					CF.BuildingState.RUINED:
						_show_banner("%s RUINED" % bname, CFTheme.COL_BAD, 3.0)
					CF.BuildingState.GROUND_CLEARED:
						_show_banner("%s GROUND CLEARED" % bname, CFTheme.COL_GOOD, 3.0)
				play_world_sound("collapse", pos, 0.0)
			"ground_cleared":
				play_world_sound("collapse", pos, -4.0)
			"breach":
				if not bool(e.get("inner", false)):
					play_world_sound("collapse", pos, -8.0)
			"fire_started":
				_show_banner("FIRE IN BUILDING - MEN RUN OUT UNLESS PINNED", CFTheme.COL_WARN, 2.6)
			"fire_spread":
				pass
			"window_break":
				play_world_sound("ricochet", pos, -10.0)
			"stairs_order":
				pass
			"crush":
				play_world_sound("collapse", pos, -8.0)
			"hit":
				play_world_sound("hit", pos, -12.0)
			"civilian_killed":
				# A civilian death is news in plain words. Past the mission limit the
				# sim ends the battle and its reason is the line the player reads.
				var civ_dead: int = int(e.get("dead", 0))
				var civ_limit: int = int(e.get("limit", 0))
				play_radio_sound("radio", -6.0)
				if civ_limit > 0 and civ_dead > civ_limit:
					var why: String = world.result_reason if world != null and world.result_reason != "" else CFCivilians.fail_text(civ_dead, civ_limit)
					_show_banner(why.to_upper(), CFTheme.COL_BAD, 3.4)
				else:
					_show_banner("CIVILIAN KILLED  ·  %d OF %d ALLOWED" % [civ_dead, civ_limit], CFTheme.COL_WARN, 2.6)
			"battle_end":
				pass

func _update_engine_audio() -> void:
	sound.settings = settings
	sound.update_engine(world, screen == "battle")

func _setup_audio() -> void:
	sound.setup(view, self, settings)

## Positional world sound (gunfire, ricochets, reloads, cries, effects).
func play_world_sound(sname: String, world_pos: Vector2, volume_db: float = 0.0, pitch_jitter: float = 0.0) -> void:
	sound.settings = settings
	sound.play_world(sname, world_pos, volume_db, pitch_jitter)

func play_ui_sound(sname: String = "ui", volume_db: float = 0.0, pitch_jitter: float = 0.0) -> void:
	sound.settings = settings
	sound.play_ui(sname, volume_db, pitch_jitter)

## Non-positional radio beeps and contact alerts, controlled by the radio toggle.
func play_radio_sound(sname: String, volume_db: float = 0.0) -> void:
	sound.settings = settings
	sound.play_radio(sname, volume_db)

## F3, F1, --perf and --shot / ?shot= are for a debug build only, so a release
## APK cannot switch the FPS overlay on or start a screenshot scenario.
## debug_switches_override is for tests: -1 asks the build, 0 off, 1 on.
var debug_switches_override: int = -1

func debug_switches_allowed() -> bool:
	if debug_switches_override >= 0:
		return debug_switches_override == 1
	return OS.is_debug_build()

# ---------------------------------------------------------------------------
# Screenshot scenarios (run with -- --shot=<name> or ?shot=<name> on web)
# ---------------------------------------------------------------------------

func _setup_shot(shot_name: String) -> void:
	shot_mode = true
	if shot_name == "phase7_maps":
		_to_menu()
		menu_page = "custom_map"
		custom_map_id = CFMaps.GRAND_ID
		shot_freeze = true
		_refresh_view()
		if OS.has_feature("web"):
			var ids7: Array = CFMaps.all_ids()
			var lay7: Array = CFGameUI.map_picker_layout(screen_size, ids7.size())
			var cards7: Array = []
			for rr in lay7:
				var r7: Rect2 = rr
				cards7.append([r7.position.x, r7.position.y, r7.size.x, r7.size.y])
			var pinfo: Dictionary = {
				"map_count": ids7.size(), "ids": ids7, "screen_w": screen_size.x, "screen_h": screen_size.y,
				"cards": cards7, "selected": String(custom_map_id), "selected_name": CFMaps.map_name(String(custom_map_id)),
				"grand_width": float(CFMaps.get_map(CFMaps.GRAND_ID)["width"]), "grand_height": float(CFMaps.get_map(CFMaps.GRAND_ID)["height"])
			}
			JavaScriptBridge.eval("window.__cfP7Picker = %s;" % JSON.stringify(pinfo), true)
			JavaScriptBridge.eval("window.__cfShotReady = true;", true)
		return
	if shot_name == "phase6_maps":
		_to_menu()
		menu_page = "custom_map"
		custom_map_id = CFMaps.CITADEL_ID
		shot_freeze = true
		_refresh_view()
		if OS.has_feature("web"):
			JavaScriptBridge.eval("window.__cfShotReady = true;", true)
		return
	if shot_name == "phase8_loadout" or shot_name == "phase8_loadout_skirmish":
		_to_menu()
		menu_page = "custom_loadout"
		custom_map_id = CFMaps.GRAND_ID
		loadout_context = "custom"
		loadout_side = CF.Team.US
		if shot_name == "phase8_loadout_skirmish":
			loadout_mode = "firefight"
			loadout_size = CF.SIZE_SKIRMISH
			loadout_choices = ["assault"]
			loadout_slot_index = 0
		else:
			loadout_mode = "attack"
			loadout_size = CF.SIZE_GRAND
			loadout_choices = ["assault", "heavy", "recon", "at", "tank_mrap"]
			loadout_slot_index = 1
		loadout_slots = CFLoadouts.slots(loadout_side, loadout_mode, loadout_size)
		settings.saved_loadouts[CFLoadouts.loadout_key(loadout_side, loadout_mode, loadout_size)] = loadout_choices.duplicate()
		shot_freeze = true
		_refresh_view()
		if OS.has_feature("web"):
			JavaScriptBridge.eval("window.__cfShotReady = true;", true)
		return
	var is_p6: bool = shot_name.begins_with("phase6")
	var is_p7: bool = shot_name.begins_with("phase7")
	var is_p8: bool = shot_name.begins_with("phase8")
	if is_p8:
		combined_arms = true
		battle_map_id = CFMaps.GRAND_ID
		battle_size = CF.SIZE_GRAND
		battle_combined_arms = true
		battle_support = false
		battle_destruction = false
		battle_mission_id = ""
		battle_side = CF.Team.US
		battle_difficulty = 1
		battle_mode = "firefight"
		if shot_name == "phase8_attack":
			battle_mode = "attack"
		elif shot_name == "phase8_defense":
			battle_mode = "defense"
		battle_loadout = ["assault", "heavy", "recon", "at", "tank_mrap"]
		battle_attachments = []
	elif is_p7:
		combined_arms = true
		battle_map_id = CFMaps.GRAND_ID
		battle_size = CF.SIZE_GRAND
		battle_combined_arms = true
		battle_support = false
		battle_destruction = false
		battle_mission_id = ""
		battle_side = CF.Team.US
		battle_difficulty = 1
		battle_mode = "firefight"
		if shot_name == "phase7_attack":
			battle_mode = "attack"
		elif shot_name == "phase7_defense":
			battle_mode = "defense"
	elif is_p6:
		combined_arms = true
		battle_map_id = CFMaps.CITADEL_ID
		battle_size = CF.SIZE_GRAND
		battle_combined_arms = true
		battle_support = false
		battle_destruction = false
		battle_mission_id = ""
		battle_side = CF.Team.US
		battle_difficulty = 1
		battle_mode = "firefight"
		if shot_name == "phase6_attack":
			battle_mode = "attack"
		elif shot_name == "phase6_defense":
			battle_mode = "defense"
	var is_3b: bool = shot_name.begins_with("phase3b")
	var is_v051: bool = shot_name.begins_with("v051")
	if shot_name == "v051_surrender":
		settings.support_battle = true
		settings.destruction_test = false
		combined_arms = true
	elif shot_name == "v051_medic":
		settings.support_battle = false
		settings.destruction_test = false
		combined_arms = false
	elif is_3b:
		settings.support_battle = true
		settings.destruction_test = false
		combined_arms = true
	elif is_p8:
		combined_arms = true
	else:
		combined_arms = settings.tank_enabled() or shot_name == "tank_shell" or shot_name.begins_with("phase3")
	shot_freeze = false
	_start_battle()
	world.ai_enabled = false
	world.us_ai_enabled = false
	for uid in range(world.units.size()):
		world.set_unit_hold_fire(uid, true)
	if is_3b and shot_name == "phase3b_battle":
		_add_phase3_forces()
		for uid in range(world.units.size()):
			world.set_unit_hold_fire(uid, true)
	if is_p6 or is_p7 or is_p8:
		world.spawn_map_vehicles()
		for uid in range(world.units.size()):
			world.set_unit_hold_fire(uid, false)
		world.ai_enabled = true
		world.us_ai_enabled = true
		world.set_meta("no_end", true)
	banner_text = ""
	banner_time = 0.0
	var b: CFBuilding = world.buildings[0]
	var shell_spot: Vector2 = Vector2(550.0, 122.0)
	cam_center = b.rect.position + b.rect.size * 0.5 + Vector2(0.0, 24.0)
	match shot_name:
		"intact":
			pass
		"scarred":
			var guard: int = 0
			while b.state < CF.BuildingState.SCARRED and guard < 300:
				world._on_local_damage(b, b.apply_small_arms_hit(shell_spot, "rifle"), shell_spot, CF.Team.INS)
				guard += 1
			b.add_scar(Vector2(500.0, 130.0))
			b.add_scar(Vector2(690.0, 132.0))
			b.add_scar(Vector2(478.0, 220.0))
			b.add_scar(Vector2(708.0, 238.0))
			b.add_scar(Vector2(590.0, 128.0))
		"damaged", "breach":
			world._damage_building(shell_spot, b, null, {"kind": "shell", "force_fire": false})
			b.add_scar(Vector2(500.0, 130.0))
			b.add_scar(Vector2(690.0, 132.0))
			b.add_scar(Vector2(566.0, 122.0))
		"partially_collapsed":
			world._damage_building(shell_spot, b, null, {"kind": "shell", "force_fire": false})
			world._damage_building(shell_spot + Vector2(18.0, 0.0), b, null, {"kind": "shell", "force_fire": false})
		"ruined":
			world._damage_building(shell_spot, b, null, {"kind": "shell", "force_fire": false})
			world._damage_building(shell_spot + Vector2(18.0, 0.0), b, null, {"kind": "shell", "force_fire": false})
			world._damage_building(shell_spot + Vector2(-16.0, 0.0), b, null, {"kind": "shell", "force_fire": false})
		"ground_cleared":
			world._damage_building(shell_spot, b, null, {"kind": "shell", "force_fire": false})
			world._damage_building(shell_spot + Vector2(18.0, 0.0), b, null, {"kind": "shell", "force_fire": false})
			world._damage_building(shell_spot + Vector2(-16.0, 0.0), b, null, {"kind": "shell", "force_fire": false})
			b.fires.clear()
			world._finish_ground_cleared(b, 0)
		"fire":
			world._damage_building(shell_spot, b, null, {"kind": "shell", "force_fire": true})
			b.ignite_fire(Vector2(512.0, 232.0), 0)
			b.ignite_fire(Vector2(650.0, 168.0), 0)
			world._fire_epoch += 1
			world._invalidate_los()
			for i in range(80):
				world.step()
			world.drain_events()
		"inside":
			var spots: Array = [
				[Vector2(590.0, 170.0), 0], [Vector2(512.0, 168.0), 0], [Vector2(512.0, 232.0), 0],
				[Vector2(655.0, 168.0), 0], [Vector2(655.0, 232.0), 0], [Vector2(590.0, 196.0), 0]
			]
			var mids: Array = world.units[CF.UNIT_ALPHA]["member_ids"]
			for i in range(mids.size()):
				var s: CFSoldier = world.soldiers[int(mids[i])]
				if i < spots.size():
					s.pos = spots[i][0]
					s.floor_level = int(spots[i][1])
				s.has_move_target = false
				s.moving = false
				s.assigned_spot = -1
				s.facing = PI * 0.5
			world.step()
			world.step()
			world.drain_events()
			selected_unit = CF.UNIT_ALPHA
			selected_building = false
			selected_building_index = -1
		"tank_shell":
			if world.vehicles.size() > 0:
				var v: CFVehicle = world.vehicles[0]
				v.pos = Vector2(600.0, 396.0)
				v.hull_facing = -PI * 0.5
				v.turret_facing = -PI * 0.5
				v.has_move_target = false
				v.speed = 0.0
				world.issue_fire_order(CF.UNIT_WARHORSE, Vector2(550.0, 250.0))
				var guard2: int = 0
				while world.building_hits == 0 and guard2 < 240:
					world.step()
					guard2 += 1
				world.step()
				world.step()
				world.drain_events()
		"phase3_vehicles":
			var tank: CFVehicle = world.vehicles[0]
			tank.pos = Vector2(424.0, 594.0)
			tank.hull_facing = -0.45
			tank.turret_facing = -0.2
			tank.final_facing = -0.45
			tank.hp = 88.0
			world.damage_vehicle_module(tank, "tracks", 26.0, "side")
			world.spawn_vehicle("mrap", CF.Team.US, CF.UNIT_WARHORSE, Vector2(508.0, 636.0), -0.2, "Cougar 1")
			world.spawn_vehicle("apc", CF.Team.US, CF.UNIT_WARHORSE, Vector2(372.0, 650.0), 0.02, "Mule 2")
			var ecar: CFVehicle = world.spawn_vehicle("armored_car", CF.Team.INS, CF.UNIT_RED_CELL, Vector2(786.0, 498.0), PI + 0.12)
			ecar.hp = 36.0
			world.damage_vehicle_module(ecar, "optics", 999.0, "top")
			world.damage_vehicle_module(ecar, "tracks", float(ecar.mod_max["tracks"]) * 0.62, "side")
			ecar.spot_us = 99.0
			var et1: CFVehicle = world.spawn_vehicle("technical_mg", CF.Team.INS, CF.UNIT_RED_CELL, Vector2(714.0, 592.0), PI)
			et1.spot_us = 99.0
			var et2: CFVehicle = world.spawn_vehicle("technical_rocket", CF.Team.INS, CF.UNIT_RED_CELL, Vector2(806.0, 592.0), PI + 0.08)
			et2.spot_us = 99.0
			var wrecker: CFVehicle = world.spawn_vehicle("technical_mg", CF.Team.INS, CF.UNIT_RED_CELL, Vector2(664.0, 648.0), 0.45)
			wrecker.spot_us = 99.0
			world._destroy_vehicle(wrecker, null, "destroyed")
			var atg: CFSoldier = _shot_add_soldier(CF.Team.US, CF.UNIT_ALPHA, {"name": "Vega", "role": "atgm", "weapon": "atgm", "faction": "us_army", "actor": "psf_at_gunner"}, Vector2(590.0, 560.0), -0.5)
			atg.setup_ready = true
			var rec: CFSoldier = _shot_add_soldier(CF.Team.INS, CF.UNIT_RED_CELL, {"name": "Rami", "role": "recoilless", "weapon": "recoilless", "faction": "insurgents", "actor": "ins_rpg_leader"}, Vector2(830.0, 545.0), PI)
			rec.spot_us = 99.0
			world.set_unit_hold_fire(CF.UNIT_WARHORSE, true)
			world.set_unit_hold_fire(CF.UNIT_ALPHA, true)
			world.set_unit_hold_fire(CF.UNIT_RED_CELL, true)
			world._refresh_all_cover_and_stance(0.0)
			world._refresh_spotting()
			for vx in world.vehicles:
				if vx.team == CF.Team.INS:
					vx.spot_us = 99.0
			for sx in world.soldiers:
				if sx.team == CF.Team.INS:
					sx.spot_us = 99.0
			world.drain_events()
		"phase3_atgm":
			var utank: CFVehicle = world.vehicles[0]
			utank.pos = Vector2(456.0, 628.0)
			utank.hull_facing = -0.6
			utank.turret_facing = -0.5
			utank.final_facing = -0.6
			var etank: CFVehicle = world.spawn_vehicle("mbt", CF.Team.INS, CF.UNIT_RED_CELL, Vector2(746.0, 492.0), PI * 0.86)
			etank.hp = 26.0
			etank.last_hit_side = "top"
			etank.hit_flash = 0.16
			etank.spot_us = 99.0
			world.damage_vehicle_module(etank, "ammo_rack", 999.0, "top")
			var atg2: CFSoldier = _shot_add_soldier(CF.Team.US, CF.UNIT_ALPHA, {"name": "Vega", "role": "atgm", "weapon": "atgm", "faction": "us_army", "actor": "psf_at_gunner"}, Vector2(578.0, 606.0), -0.62)
			atg2.setup_ready = true
			var rec2: CFSoldier = _shot_add_soldier(CF.Team.INS, CF.UNIT_RED_CELL, {"name": "Rami", "role": "recoilless", "weapon": "recoilless", "faction": "insurgents", "actor": "ins_rpg_leader"}, Vector2(806.0, 584.0), PI)
			rec2.spot_us = 99.0
			for sx2 in world.soldiers:
				if sx2.team == CF.Team.INS:
					sx2.spot_us = 99.0
			var pdir: Vector2 = (etank.pos - Vector2(652.0, 552.0)).normalized()
			var atp: CFProjectile = world._make_projectile("atgm", CF.Team.US, Vector2(652.0, 552.0), pdir.angle(), 260.0, 760.0, 76.0, 84.0, "atgm", -1, CF.UNIT_ALPHA, -1, false)
			atp.target_vehicle_id = etank.id
			atp.target_pos = etank.pos
			atp.has_target_pos = true
			atp.homing = true
			atp.top_attack = true
			atp.fire_and_forget = true
			world._add_effect({"type": "explosion", "pos": etank.pos + Vector2(-14.0, 16.0), "vel": Vector2.ZERO, "life": 0.30, "max_life": 0.55, "radius": 58.0, "seed": 4401})
			world._add_effect({"type": "fire", "pos": etank.pos + Vector2(4.0, -4.0), "vel": Vector2(0, -18.0), "life": 0.5, "max_life": 0.5, "radius": 13.0, "seed": 4402})
			world._add_effect({"type": "smoke", "pos": etank.pos + Vector2(-8.0, -10.0), "vel": Vector2(0, -16.0), "life": 2.4, "max_life": 2.6, "radius": 24.0, "seed": 4403})
			world._add_decal({"type": "scorch", "pos": etank.pos + Vector2(-10.0, 14.0), "life": 999.0, "radius": 26.0})
			world.set_unit_hold_fire(CF.UNIT_WARHORSE, true)
			world.set_unit_hold_fire(CF.UNIT_ALPHA, true)
			world.set_unit_hold_fire(CF.UNIT_RED_CELL, true)
			world._refresh_all_cover_and_stance(0.0)
			world.drain_events()
		"phase3b_support":
			_shot_advance(130)
			selected_unit = CF.UNIT_ALPHA
			support_panel_open = true
			cam_center = Vector2(660.0, 460.0)
			zoom = 1.05
		"phase3b_mortar":
			_shot_advance(130)
			var mtarget: Vector2 = Vector2(430.0, 470.0)
			world.call_mortar(CF.Team.US, CF.UNIT_MORTAR, mtarget, "he")
			_shot_advance(72)
			var morigin: Vector2 = world.unit_effective_centroid(CF.UNIT_MORTAR)
			world._add_effect({"type": "smoke", "pos": morigin + Vector2(18.0, -8.0), "vel": Vector2(26.0, -16.0), "life": 0.7, "max_life": 0.7, "radius": 16.0, "seed": 9101})
			world._add_effect({"type": "fire", "pos": morigin + Vector2(24.0, -6.0), "vel": Vector2(0.0, -8.0), "life": 0.12, "max_life": 0.12, "radius": 10.0, "seed": 9102})
			selected_unit = CF.UNIT_MORTAR
			support_panel_open = true
			cam_center = Vector2(262.0, 500.0)
			zoom = 1.5
		"phase3b_smoke":
			_shot_advance(30)
			world._spawn_smoke_cloud(Vector2(560.0, 430.0), 86.0, 14.0, CF.Team.US, "arty_smoke")
			world._spawn_smoke_cloud(Vector2(640.0, 396.0), 74.0, 13.0, CF.Team.US, "arty_smoke")
			world._spawn_smoke_cloud(Vector2(478.0, 470.0), 66.0, 12.0, CF.Team.US, "smoke_grenade")
			world._spawn_smoke_cloud(Vector2(704.0, 452.0), 80.0, 13.0, CF.Team.US, "arty_smoke")
			_shot_advance(40)
			world._add_effect({"type": "smoke", "pos": Vector2(560.0, 430.0), "vel": Vector2(4.0, -12.0), "life": 1.4, "max_life": 1.4, "radius": 30.0, "seed": 9201})
			world._add_effect({"type": "smoke", "pos": Vector2(630.0, 450.0), "vel": Vector2(6.0, -14.0), "life": 1.2, "max_life": 1.2, "radius": 26.0, "seed": 9202})
			selected_unit = CF.UNIT_ALPHA
			support_panel_open = false
			cam_center = Vector2(598.0, 424.0)
			zoom = 1.32
		"phase3b_arty_ranging":
			_shot_advance(20)
			world.request_artillery(CF.Team.US, Vector2(640.0, 430.0), "he")
			_shot_advance(310)
			selected_unit = CF.UNIT_ALPHA
			support_panel_open = true
			cam_center = Vector2(640.0, 430.0)
			zoom = 1.35
		"phase3b_arty_impact":
			_shot_advance(20)
			world.request_artillery(CF.Team.US, Vector2(588.0, 196.0), "he")
			_shot_advance(462)
			selected_unit = CF.UNIT_ALPHA
			support_panel_open = true
			cam_center = Vector2(588.0, 268.0)
			zoom = 1.38
		"phase3b_drone":
			_shot_advance(20)
			world.request_drone(CF.Team.US, Vector2(850.0, 382.0))
			if not world.drone_list.is_empty():
				var dr: Dictionary = world.drone_list[0]
				dr["pos"] = Vector2(806.0, 356.0)
				dr["life"] = 87.0
			_shot_advance(12)
			var d0: Dictionary = world.drone_list[0]
			d0["pos"] = Vector2(806.0, 356.0)
			world._refresh_spotting()
			selected_unit = CF.UNIT_ALPHA
			support_panel_open = true
			cam_center = Vector2(806.0, 372.0)
			zoom = 1.55
		"phase3b_battle":
			_shot_advance(130)
			world.call_mortar(CF.Team.US, CF.UNIT_MORTAR, Vector2(500.0, 470.0), "he")
			world.throw_smoke_grenade(CF.UNIT_ALPHA, Vector2(360.0, 500.0))
			world.request_artillery(CF.Team.US, Vector2(560.0, 470.0), "smoke")
			world.request_artillery(CF.Team.INS, Vector2(380.0, 560.0), "he")
			world.request_drone(CF.Team.US, Vector2(832.0, 410.0))
			_shot_advance(205)
			if not world.drone_list.is_empty():
				world.drone_list[0]["pos"] = Vector2(820.0, 392.0)
			world._refresh_spotting()
			selected_unit = CF.UNIT_ALPHA
			support_panel_open = true
			cam_center = Vector2(640.0, 480.0)
			zoom = 1.05
		"phase8_firefight", "phase8_attack", "phase8_defense", "phase8_tactical", "phase8_orders":
			# Let the 32 vs 32 battle run for 5 seconds, then frame the first objective.
			_shot_advance(300)
			selected_unit = world.player_unit_id()
			selected_man = -1
			selected_building = false
			selected_building_index = -1
			var focus8: Vector2 = world.objectives[0]["pos"] if world.objectives.size() > 0 else Vector2(4096.0, 4096.0)
			cam_center = focus8
			zoom = _fit_zoom()
			tactical_map_open = shot_name == "phase8_tactical"
			orders_more_open = shot_name == "phase8_orders"
			command_menu_open = false
			field_guide_open = false
			support_panel_open = false
			if shot_name == "phase8_tactical" and world.units.size() > 7:
				selected_unit = 7
				selected_man = -1
			_clamp_camera()
		"phase7_firefight", "phase7_attack", "phase7_defense":
			# Let the 32 vs 32 Grand Citadel battle run for 5 seconds, then frame Grand Bazaar.
			_shot_advance(300)
			selected_unit = world.player_unit_id()
			selected_man = -1
			selected_building = false
			selected_building_index = -1
			var alive7: int = 0
			for s7 in world.soldiers:
				if s7.is_effective():
					alive7 += 1
			var owners7: Array = []
			for o7 in world.objectives:
				owners7.append(int(o7["owner_team"]))
			var focus7: Vector2 = world.objectives[0]["pos"] if world.objectives.size() > 0 else Vector2(4096.0, 4096.0)
			cam_center = focus7
			zoom = _fit_zoom()
			_clamp_camera()
			var half7: Vector2 = screen_size / (2.0 * maxf(zoom, 0.001))
			var info7: Dictionary = {
				"map_id": world.map_id, "map_name": world.map_name, "mode": world.mode,
				"battle_size": world.battle_size, "soldiers": world.soldiers.size(),
				"squads_us": world.team_squad_ids(CF.Team.US).size(), "squads_ins": world.team_squad_ids(CF.Team.INS).size(),
				"vehicles": world.vehicles.size(), "alive": alive7, "time": snappedf(world.time, 0.01),
				"shots": int(world.stats[0]["shots"]) + int(world.stats[1]["shots"]),
				"defend_time": world.defend_time, "obj_owners": owners7, "objectives": world.objectives.size(),
				"buildings": world.buildings.size(), "covers": world.covers.size(), "cover_spots": world.cover_spots.size(),
				"ai_enabled": world.ai_enabled, "us_ai_enabled": world.us_ai_enabled,
				"world_w": world.world_w, "world_h": world.world_h,
				"zoom": zoom, "fit_zoom": _fit_zoom(), "min_zoom": _min_zoom(), "max_zoom": 2.25,
				"cam_x": cam_center.x, "cam_y": cam_center.y, "screen_w": screen_size.x, "screen_h": screen_size.y,
				"view_w": screen_size.x / zoom, "view_h": screen_size.y / zoom,
				"view_inside": cam_center.x - half7.x >= -1.0 and cam_center.y - half7.y >= -1.0 and cam_center.x + half7.x <= world.world_w + 1.0 and cam_center.y + half7.y <= world.world_h + 1.0
			}
			if OS.has_feature("web"):
				JavaScriptBridge.eval("window.__cfP7 = %s;" % JSON.stringify(info7), true)
				JavaScriptBridge.eval("window.__cfP7Live = %s;" % JSON.stringify(info7), true)
		"phase6_firefight", "phase6_attack", "phase6_defense":
			# Let the 32 vs 32 battle run for 5 seconds, then hold the camera on the old souq.
			_shot_advance(300)
			selected_unit = world.player_unit_id()
			selected_man = -1
			selected_building = false
			selected_building_index = -1
			var alive6: int = 0
			for s6 in world.soldiers:
				if s6.is_effective():
					alive6 += 1
			var owners6: Array = []
			for o6 in world.objectives:
				owners6.append(int(o6["owner_team"]))
			var info6: Dictionary = {
				"map_id": world.map_id, "map_name": world.map_name, "mode": world.mode,
				"battle_size": world.battle_size, "soldiers": world.soldiers.size(),
				"squads_us": world.team_squad_ids(CF.Team.US).size(), "squads_ins": world.team_squad_ids(CF.Team.INS).size(),
				"vehicles": world.vehicles.size(), "alive": alive6, "time": snappedf(world.time, 0.01),
				"shots": int(world.stats[0]["shots"]) + int(world.stats[1]["shots"]),
				"defend_time": world.defend_time, "obj_owners": owners6,
				"ai_enabled": world.ai_enabled, "us_ai_enabled": world.us_ai_enabled,
				"world_w": world.world_w, "world_h": world.world_h
			}
			if OS.has_feature("web"):
				JavaScriptBridge.eval("window.__cfP6 = %s;" % JSON.stringify(info6), true)
			cam_center = Vector2(1120.0, 1900.0)
			zoom = 0.68
		"v051_surrender":
			# Let a short firefight run, then force the enemy cell to surrender.
			world.ai_enabled = true
			world.us_ai_enabled = true
			for uid in range(world.units.size()):
				world.set_unit_hold_fire(uid, false)
			_shot_advance(240)
			world.ai_enabled = false
			world.us_ai_enabled = false
			for uid in range(world.units.size()):
				world.set_unit_hold_fire(uid, true)
			if world.result == "":
				var rc_leader: CFSoldier = null
				for mid in world.units[CF.UNIT_RED_CELL]["member_ids"]:
					var rs: CFSoldier = world.soldiers[mid]
					if rs.is_leader:
						rc_leader = rs
						break
				if rc_leader != null and rc_leader.alive and not rc_leader.downed:
					for i in range(3):
						world.apply_damage_to_soldier(rc_leader, 45.0, -1, CF.Team.US, CF.UNIT_ALPHA, "test_bullet")
				for mid in world.units[CF.UNIT_RED_CELL]["member_ids"]:
					var rs2: CFSoldier = world.soldiers[mid]
					if rs2.is_effective():
						rs2.morale = 8.0
						world.apply_suppression(rs2, 92.0)
				for i in range(40):
					world.step()
					if world.result != "":
						break
			world.drain_events()
			_finish_battle()
			cam_center = Vector2(640.0, 360.0)
			zoom = 1.0
		"v051_medic":
			# US medic paths around the west sandbags to a downed man behind them.
			var medic: CFSoldier = null
			var cas: CFSoldier = null
			for s in world.soldiers:
				if s.team == CF.Team.US and s.is_medic:
					medic = s
				elif s.team == CF.Team.US and cas == null and not s.is_medic:
					cas = s
			for s in world.soldiers:
				if s != medic and s != cas:
					s.pos = Vector2(1040.0 + float(s.id) * 8.0, 80.0)
					s.has_move_target = false
					s.moving = false
					s.assigned_spot = -1
					s.in_cover = false
			if medic != null and cas != null:
				medic.pos = Vector2(220.0, 670.0)
				medic.has_move_target = false
				medic.moving = false
				medic.assigned_spot = -1
				medic.in_cover = false
				world._medic_reset_motion(medic)
				cas.pos = Vector2(220.0, 585.0)
				cas.has_move_target = false
				cas.moving = false
				cas.assigned_spot = -1
				cas.in_cover = false
				for i in range(3):
					world.apply_damage_to_soldier(cas, 45.0, -1, CF.Team.INS, CF.UNIT_RED_CELL, "test_bullet")
				world._assign_medics()
				_shot_advance(120)
			selected_unit = CF.UNIT_ALPHA
			selected_building = false
			selected_building_index = -1
			selected_man = -1
			cam_center = Vector2(185.0, 612.0)
			zoom = 2.05
	_clear_building_selection_or_select(shot_name, b)
	if is_3b or is_v051:
		banner_text = ""
		banner_time = 0.0
	if not is_3b and not is_p6 and not is_p7 and not is_p8:
		match shot_name:
			"tank_shell":
				cam_center = Vector2(590.0, 282.0)
				zoom = 1.55
			"fire":
				zoom = 1.7
			"breach":
				zoom = 1.9
			"inside":
				zoom = 1.75
			"phase3_vehicles":
				cam_center = Vector2(640.0, 505.0)
				zoom = 1.1
			"phase3_atgm":
				cam_center = Vector2(655.0, 512.0)
				zoom = 1.32
			"scarred", "intact":
				zoom = 1.7
			_:
				zoom = 1.6
	_clamp_camera()
	shot_freeze = true
	_refresh_view()
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.__cfShotReady = true;", true)

func _shot_advance(ticks: int) -> void:
	for i in range(ticks):
		world.step()
	world.drain_events()

func _shot_add_soldier(team: int, uid: int, entry: Dictionary, pos: Vector2, facing: float) -> CFSoldier:
	var s: CFSoldier = world._spawn_soldier(team, uid, entry, pos, facing)
	world.units[uid]["member_ids"].append(s.id)
	return s

func _clear_building_selection_or_select(shot_name: String, _b: CFBuilding) -> void:
	if shot_name.begins_with("phase3b") or shot_name.begins_with("v051") or shot_name.begins_with("phase6") or shot_name.begins_with("phase7") or shot_name.begins_with("phase8"):
		selected_building = false
		selected_building_index = -1
		selected_man = -1
		selected_unit = int(selected_unit)
		return
	if shot_name == "phase3_vehicles" or shot_name == "phase3_atgm":
		selected_unit = CF.UNIT_WARHORSE
		selected_building = false
		selected_building_index = -1
		selected_man = -1
		return
	if shot_name == "inside":
		selected_unit = CF.UNIT_ALPHA
		selected_building = false
		selected_building_index = -1
		return
	if shot_name == "tank_shell":
		selected_unit = CF.UNIT_WARHORSE
		selected_building = false
		selected_building_index = -1
		selected_man = -1
		return
	selected_building = true
	selected_building_index = 0
	selected_unit = -1
	selected_man = -1
	return

# ---------------------------------------------------------------------------
# Frame-rate benchmark hook (run with -- --benchmark, or ?benchmark=1 on web)
# ---------------------------------------------------------------------------

func _benchmark_tick(delta: float) -> void:
	if _benchmark_done:
		return
	var now_usec: int = Time.get_ticks_usec()
	var frame_usec: int = now_usec - _benchmark_last_usec
	_benchmark_last_usec = now_usec
	_benchmark_elapsed += delta
	_benchmark_frames += 1
	if _benchmark_elapsed > 0.8:
		var ft_ms: float = float(frame_usec) / 1000.0
		_benchmark_frame_times.append(ft_ms)
		var inst_fps: float = 1000000.0 / float(maxi(frame_usec, 1))
		_benchmark_min_fps = minf(_benchmark_min_fps, inst_fps)
	# The benchmark runs the real 6v6 AI battle (us_ai_enabled is set in _start_battle).
	_benchmark_acc += delta
	if _benchmark_elapsed >= 16.0 and _benchmark_frames > 60:
		_benchmark_done = true
		_benchmark_finish()

func _benchmark_finish() -> void:
	var n: int = _benchmark_frame_times.size()
	var sum_ms: float = 0.0
	var over_20: int = 0
	var over_33: int = 0
	var worst: float = 0.0
	for v in _benchmark_frame_times:
		var ms: float = float(v)
		sum_ms += ms
		worst = maxf(worst, ms)
		if ms > 20.0:
			over_20 += 1
		if ms > 33.4:
			over_33 += 1
	var avg_ms: float = sum_ms / float(maxi(n, 1))
	var avg_fps: float = 1000.0 / maxf(avg_ms, 0.001)
	var pct_over: float = float(over_20) / float(maxi(n, 1)) * 100.0
	var profile_name: String = ("web_browser_gl_compat_logical_%dx%d" if OS.has_feature("web") else "native_gl_compat_logical_%dx%d") % [int(screen_size.x), int(screen_size.y)]
	var result: Dictionary = {
		"profile": profile_name,
		"viewport": "%dx%d" % [int(screen_size.x), int(screen_size.y)],
		"frames": _benchmark_frames, "measured_frames": n,
		"duration_s": snappedf(_benchmark_elapsed, 0.01),
		"avg_frame_ms": snappedf(avg_ms, 0.01), "avg_fps": snappedf(avg_fps, 0.1),
		"worst_frame_ms": snappedf(worst, 0.01), "min_fps": snappedf(_benchmark_min_fps, 0.1),
		"frames_over_20ms": over_20, "frames_over_33ms": over_33, "pct_over_20ms": snappedf(pct_over, 0.1),
		"sim_ms_per_tick": snappedf(sim_ms_display, 0.005),
		"battle_time_s": snappedf(world.time, 0.01),
		"result": world.result,
		"shots": world.stats[0]["shots"] + world.stats[1]["shots"],
		"renderer": str(ProjectSettings.get_setting("rendering/renderer/rendering_method", "gl_compatibility")),
		"engine": Engine.get_version_info().get("string", "4.8")
	}
	var js: String = JSON.stringify(result)
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.__cfBenchmark = %s;" % js, true)
	print("BENCHMARK_JSON ", js)
	_benchmark_done = true
	get_tree().quit(0)
