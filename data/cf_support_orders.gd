class_name CFSupportOrders
extends RefCounted
## Engineer and support order entry: the modes the player picks from the order menu,
## the friendly-fire warning, and the one call each mode makes into the world.
##
## Audit item C3 moved this out of main.gd. The behaviour is the same and main.gd
## keeps thin wrappers with the old names. Every function takes the main node and
## reads its battle state, banner and sound calls through it.

static func _cancel_engineer_mode(main) -> void:
	main.engineer_mode = ""

static func _selected_infantry_uid(main) -> int:
	if main.world == null:
		return -1
	if main.selected_unit >= 0 and main.selected_unit < main.world.units.size():
		var u: Dictionary = main.world.units[main.selected_unit]
		if int(u["team"]) == main.world.player_side and String(u["kind"]) == "infantry" and main.world.unit_effective_count(main.selected_unit) > 0:
			return main.selected_unit
	return main.world.player_unit_id()

## Grand battles give every squad an engineer. Use the selected squad if it has
## one, else fall back to the first player squad with a living engineer.
static func _engineer_squad_unit(main) -> int:
	if main.world == null:
		return -1
	if main.selected_unit >= 0 and main.selected_unit < main.world.units.size():
		var u: Dictionary = main.world.units[main.selected_unit]
		if int(u["team"]) == main.world.player_side and String(u["kind"]) == "infantry" and main.world.unit_engineer_count(main.selected_unit) > 0:
			return main.selected_unit
	for uid in main.world.player_squad_ids():
		if main.world.unit_is_alive(uid) and main.world.unit_engineer_count(uid) > 0:
			return uid
	return -1

static func _toggle_engineer_mode(main, mode: String) -> void:
	if main.screen != "battle":
		return
	main.orders_more_open = false
	main.command_menu_open = false
	var puid: int = CFSupportOrders._engineer_squad_unit(main)
	if puid < 0 or main.world.unit_engineer_count(puid) <= 0:
		main._show_banner("NO ENGINEER IN YOUR SQUAD", CFTheme.COL_WARN, 2.0)
		main.play_ui_sound("ui")
		return
	if main.engineer_mode == mode:
		CFSupportOrders._cancel_engineer_mode(main)
		main.play_ui_sound()
		return
	main.fire_mode = false
	main._cancel_support_mode()
	CFPointerOrders._cancel_drag(main)
	main.support_panel_open = false
	main.engineer_mode = mode
	main.play_ui_sound("ui_confirm")

static func _engineer_mark_nearest(main) -> void:
	var puid: int = CFSupportOrders._engineer_squad_unit(main)
	if puid < 0 or main.world.unit_engineer_count(puid) <= 0:
		main._show_banner("NO ENGINEER IN YOUR SQUAD", CFTheme.COL_WARN, 2.0)
		main.play_ui_sound("ui")
		return
	var eng: CFSoldier = main.world.unit_engineer(puid)
	var from_pos: Vector2 = eng.pos if eng != null else main.world.unit_effective_centroid(puid)
	var rm: Dictionary = main.world.mark_nearest_spotted_mine(main.world.player_side, from_pos, 560.0)
	if bool(rm.get("ok", false)):
		main._show_banner("MINE MARKED FOR TEAM", CFTheme.COL_US, 1.8)
		main.play_ui_sound("ui_confirm")
	else:
		main._show_banner(String(rm.get("reason", "NO SPOTTED MINE")), CFTheme.COL_WARN, 1.8)
		main.play_ui_sound("ui")

static func _issue_engineer_target(main, wp: Vector2) -> void:
	if main.engineer_mode == "":
		return
	var puid: int = CFSupportOrders._engineer_squad_unit(main)
	if puid < 0 or main.world.unit_engineer_count(puid) <= 0:
		CFSupportOrders._cancel_engineer_mode(main)
		main._show_banner("NO ENGINEER IN YOUR SQUAD", CFTheme.COL_WARN, 2.0)
		return
	if main.engineer_mode == "av_mine" or main.engineer_mode == "ap_ied":
		var kind: String = main.engineer_mode
		var rp: Dictionary = main.world.place_mine(main.world.player_side, puid, kind, wp)
		if bool(rp.get("ok", false)):
			main.engineer_mode = ""
			var kits: Dictionary = main.world.unit_engineer_kits(puid)
			main._show_banner("%s PLACED  ·  AV %d  IED %d" % [CFMines.kind_short(kind), int(kits["av"]), int(kits["ied"])], CFTheme.COL_US, 2.0)
			main.play_ui_sound("ui_confirm")
		else:
			main._show_banner(String(rp.get("reason", "CANNOT PLACE MINE")), CFTheme.COL_WARN, 2.0)
			main.play_ui_sound("ui")
		return
	if main.engineer_mode == "clear":
		var eng: CFSoldier = main.world._nearest_engineer(main.world.player_side, puid, wp)
		if eng == null:
			CFSupportOrders._cancel_engineer_mode(main)
			main._show_banner("NO ENGINEER IN YOUR SQUAD", CFTheme.COL_WARN, 2.0)
			return
		var m: Dictionary = main.world.mine_near(main.world.player_side, wp, 48.0)
		if m.is_empty():
			m = main.world.mine_near(main.world.player_side, eng.pos, CFMines.ENGINEER_CLEAR_RADIUS + 8.0)
		if m.is_empty():
			main._show_banner("NO SPOTTED MINE NEAR ENGINEER", CFTheme.COL_WARN, 2.0)
			main.play_ui_sound("ui")
			return
		var rc: Dictionary = main.world.order_clear_mine(eng.id, int(m["id"]))
		if bool(rc.get("ok", false)):
			main.engineer_mode = ""
			main._show_banner("CLEARING MINE - 2.0s - HOLD POSITION", CFTheme.COL_AMBER, 2.0)
			main.play_ui_sound("ui_confirm")
		else:
			main._show_banner(String(rc.get("reason", "CANNOT CLEAR MINE")), CFTheme.COL_WARN, 2.0)
			main.play_ui_sound("ui")

static func _support_mode_radius(main, mode: String) -> float:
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

static func _support_mode_hurts(main, mode: String) -> bool:
	return mode == "arty_he" or mode == "air" or mode == "mortar_he"

static func _support_mode_label(main, mode: String) -> String:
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

static func _toggle_support_mode(main, mode: String) -> void:
	if main.screen != "battle":
		return
	main.orders_more_open = false
	main.command_menu_open = false
	if main.support_mode == mode:
		main._cancel_support_mode()
		main.play_ui_sound()
		return
	main.fire_mode = false
	CFSupportOrders._cancel_engineer_mode(main)
	CFPointerOrders._cancel_drag(main)
	main.support_pending = {}
	main.support_mode = mode
	main.support_hover = main.world.clamp_world(main.cam_center, 20.0)
	if mode.begins_with("mortar") or mode == "squad_smoke":
		main.selected_building = false
		main.selected_building_index = -1
	if mode.begins_with("mortar"):
		main.support_panel_open = true
	CFSupportOrders._refresh_support_hover(main, )
	main.play_ui_sound("ui_confirm")

static func _refresh_support_hover(main, pos: Vector2 = Vector2.INF) -> void:
	if main.support_mode == "" or main.screen != "battle":
		return
	if pos != Vector2.INF:
		main.support_hover = main.world.clamp_world(main._screen_to_world(pos), 18.0)
	var rad: float = CFSupportOrders._support_mode_radius(main, main.support_mode)
	if CFSupportOrders._support_mode_hurts(main, main.support_mode):
		main.support_hover_own = main.world.friendly_in_area(CF.Team.US, main.support_hover, rad + 10.0)
	else:
		main.support_hover_own = main.world.friendly_in_area(CF.Team.US, main.support_hover, rad)

static func _issue_support_target(main, wp: Vector2) -> void:
	var mode: String = main.support_mode
	if mode == "":
		return
	wp = main.world.clamp_world(wp, 18.0)
	main.support_hover = wp
	CFSupportOrders._refresh_support_hover(main, )
	# Friendly-fire warning: if own units are in a lethal target area, first tap only warns.
	if CFSupportOrders._support_mode_hurts(main, mode):
		var rad: float = CFSupportOrders._support_mode_radius(main, mode)
		var own: int = main.world.friendly_in_area(CF.Team.US, wp, rad + 10.0)
		if own > 0 and (main.support_pending.is_empty() or float(Time.get_ticks_msec()) / 1000.0 - float(main.support_pending.get("time", 0.0)) > 6.0):
			main.support_pending = {"mode": mode, "target": wp, "time": Time.get_ticks_msec() / 1000.0}
			main._show_banner("FRIENDLY UNITS IN TARGET AREA - TAP AGAIN TO CONFIRM", CFTheme.COL_BAD, 3.0)
			main.play_ui_sound("alert")
			return
		main.support_pending = {}
	match mode:
		"squad_smoke":
			var sm_uid: int = CFSupportOrders._selected_infantry_uid(main)
			var rs: Dictionary = main.world.throw_smoke_grenade(sm_uid, wp)
			if bool(rs.get("ok", false)):
				main.support_mode = ""
				main._show_banner("SMOKE GRENADE OUT", CFTheme.COL_US, 1.8)
				main.play_ui_sound("ui_confirm")
			else:
				main._show_banner(String(rs.get("reason", "NO SMOKE")), CFTheme.COL_WARN, 2.0)
				main.play_ui_sound("ui")
		"mortar_he", "mortar_smoke":
			var kind: String = "he" if mode == "mortar_he" else "smoke"
			var rm: Dictionary = main.world.call_mortar(CF.Team.US, CF.UNIT_MORTAR, wp, kind)
			if bool(rm.get("ok", false)):
				main.support_mode = ""
				main._show_banner("MORTAR %s AWAY - %.1fs FLIGHT" % ["HE" if kind == "he" else "SMOKE", float(rm["delay"])], CFTheme.COL_AMBER, 2.2)
				main.play_ui_sound("ui_confirm")
			else:
				main._show_banner(String(rm.get("reason", "MORTAR CANNOT FIRE")), CFTheme.COL_WARN, 2.2)
				main.play_ui_sound("ui")
		"arty_he", "arty_smoke":
			var akind: String = "he" if mode == "arty_he" else "smoke"
			var ra: Dictionary = main.world.request_artillery(CF.Team.US, wp, akind)
			if bool(ra.get("ok", false)):
				main.support_mode = ""
				main._show_banner("%s FIRE MISSION - SHELLS INBOUND %.1fs" % ["HE" if akind == "he" else "SMOKE", float(ra["delay"])], CFTheme.COL_AMBER, 2.4)
				main.play_ui_sound("ui_confirm")
			else:
				main._show_banner(String(ra.get("reason", "ARTILLERY UNAVAILABLE")), CFTheme.COL_WARN, 2.2)
				main.play_ui_sound("ui")
		"air":
			var rai: Dictionary = main.world.request_air_strike(CF.Team.US, wp)
			if bool(rai.get("ok", false)):
				main.support_mode = ""
				main._show_banner("AIR STRIKE INBOUND - %.1fs TO ONE PASS" % float(rai["delay"]), CFTheme.COL_BAD, 2.6)
				main.play_ui_sound("ui_confirm")
			else:
				main._show_banner(String(rai.get("reason", "AIR UNAVAILABLE")), CFTheme.COL_WARN, 2.2)
				main.play_ui_sound("ui")
		"drone":
			var rd: Dictionary = main.world.request_drone(CF.Team.US, wp)
			if bool(rd.get("ok", false)):
				main.support_mode = ""
				main._show_banner("DRONE PATROL MOVED" if bool(rd.get("relocated", false)) else "RECON DRONE LAUNCHED", CFTheme.COL_US, 2.0)
				main.play_ui_sound("ui_confirm")
			else:
				main._show_banner(String(rd.get("reason", "NO DRONE")), CFTheme.COL_WARN, 2.0)
				main.play_ui_sound("ui")
