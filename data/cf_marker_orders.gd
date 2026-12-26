class_name CFMarkerOrders
extends RefCounted
## The unit lists a battle shows and jumps between: marker units, unit cards,
## jump squads and their per tick cache, the group order, and the tap candidate
## under a finger.
##
## Audit item C3 moved this out of main.gd. The behaviour is the same and main.gd
## keeps thin wrappers with the old names. Every function takes the main node and
## reads its battle state through it.

static func _player_marker_units(main) -> Array:
	var out: Array = []
	if main.world == null:
		return out
	if main.world.battle_size >= CF.SIZE_GRAND:
		for uid in main.world.player_squad_ids():
			out.append(uid)
		if main.world.player_side == CF.Team.US and main.world.vehicles.size() > 0:
			out.append(CF.UNIT_WARHORSE)
		return out
	var pu: int = main.world.player_unit_id()
	if pu >= 0:
		out.append(pu)
	if main.world.player_side == CF.Team.US:
		out.append(CF.UNIT_WARHORSE)
		if main.world.units.size() > CF.UNIT_MORTAR:
			out.append(CF.UNIT_MORTAR)
	elif main.world.units.size() > CF.UNIT_HORNET:
		out.append(CF.UNIT_HORNET)
	return out

## Unit cards shown on the left column. Grand battles show every player squad
## plus the tank; small and standard battles keep the original card list.
static func _player_card_units(main) -> Array:
	var out: Array = []
	if main.world == null:
		return out
	if main.world.battle_size >= CF.SIZE_GRAND:
		for uid in main.world.player_squad_ids():
			out.append(uid)
		if main.world.player_side == CF.Team.US and main.world.vehicles.size() > 0:
			out.append(CF.UNIT_WARHORSE)
		return out
	out.append(main.world.player_unit_id())
	if main.world.vehicles.size() > 0 and main.world.player_side == CF.Team.US:
		out.append(CF.UNIT_WARHORSE)
	if main.world.units.size() > CF.UNIT_MORTAR and main.world.unit_is_alive(CF.UNIT_MORTAR) and main.world.player_side == CF.Team.US:
		out.append(CF.UNIT_MORTAR)
	if main.world.player_side == CF.Team.INS and main.world.units.size() > CF.UNIT_HORNET and main.world.unit_is_alive(CF.UNIT_HORNET):
		out.append(CF.UNIT_HORNET)
	return out

static func _player_jump_squads(main) -> Array[int]:
	var out: Array[int] = []
	if main.world == null:
		return out
	for uid in main.world.player_squad_ids():
		# A squad held back as a wave keeps its card and its jump button. It is
		# alive and on the roster, it just is not on the field yet.
		if main.world.unit_total_count(uid) > 0 and (main.world.unit_is_alive(uid) or CFWorldWaves.unit_held(main.world, uid) > 0):
			out.append(uid)
	if out.is_empty():
		var pu: int = main.world.player_unit_id()
		if pu >= 0:
			out.append(pu)
	return out

## The same list, built once per sim tick. The jump bar asks for it on every
## frame it draws, and a frame can draw many times between two ticks. The list
## only changes when the sim steps or the battle swaps in a new world, so the
## cache is keyed on both. Treat what comes back as read only; the bar only
## reads it.
static func player_jump_squads_cached(main) -> Array[int]:
	if main.world == null:
		main._jump_cache_world = 0
		main._jump_cache_tick = -1
		return []
	var wid: int = int(main.world.get_instance_id())
	if main._jump_cache_tick == main.world.tick and main._jump_cache_world == wid:
		return main._jump_cache
	main._jump_cache = CFMarkerOrders._player_jump_squads(main)
	main._jump_cache_tick = main.world.tick
	main._jump_cache_world = wid
	main.jump_cache_builds += 1
	return main._jump_cache

static func _jump_squad(main, uid: int) -> void:
	if main.screen != "battle" or main.world == null or uid < 0 or uid >= main.world.units.size():
		return
	# A squad held back as a wave keeps its jump button. It is on the roster and
	# its card shows, so the camera goes to the reserve.
	if not main.world.unit_is_alive(uid) and CFWorldWaves.unit_held(main.world, uid) <= 0:
		return
	main._cancel_support_mode()
	CFSupportOrders._cancel_engineer_mode(main)
	if main.world.battle_size < CF.SIZE_GRAND or not main.group_units.has(uid):
		main._select_unit(uid)
	else:
		main.selected_unit = uid
		if String(main.world.units[uid]["kind"]) == "infantry":
			main.selected_man = -1
			for mid in main.world.units[uid]["member_ids"]:
				var js: CFSoldier = main.world.soldiers[int(mid)]
				if js.alive:
					main.selected_man = js.id
					break
	main.cam_center = main.world.unit_center_pos(uid)
	main._clamp_camera()
	main.play_ui_sound()

static func _jump_sector(main, index: int) -> void:
	if main.screen != "battle" or main.world == null or index < 0 or index >= main.world.objectives.size():
		return
	main.cam_center = main.world.objectives[index]["pos"]
	main._clamp_camera()
	main.play_ui_sound()

static func _toggle_group_all(main) -> void:
	if main.screen != "battle" or main.world == null:
		return
	if main.world.battle_size < CF.SIZE_GRAND:
		return
	var squads: Array[int] = CFMarkerOrders._player_jump_squads(main)
	if squads.size() <= 1:
		main.group_units.clear()
		main.play_ui_sound()
		return
	var already: bool = main.group_units.size() == squads.size()
	if already:
		for uid in squads:
			if not main.group_units.has(uid):
				already = false
				break
	if already:
		main.group_units.clear()
		main._show_banner("GROUP CLEARED", CFTheme.COL_AMBER, 1.4)
	else:
		main.group_units = squads.duplicate()
		main.selected_unit = squads[0]
		main.selected_man = -1
		for mid in main.world.units[main.selected_unit]["member_ids"]:
			var gs: CFSoldier = main.world.soldiers[int(mid)]
			if gs.alive:
				main.selected_man = gs.id
				break
		main._show_banner("GROUP READY  ·  %d SQUADS" % squads.size(), CFTheme.COL_US, 1.8)
	main.play_ui_sound("ui_confirm" if main.group_units.size() > 1 else "ui")

static func _issue_group_move_order(main, target_pos: Vector2, facing: float, frontage: float, anchor_uid: int) -> void:
	if main.group_units.size() > 1 and main.group_units.has(anchor_uid):
		var anchor_now: Vector2 = main.world.unit_marker_pos(anchor_uid)
		var delta: Vector2 = target_pos - anchor_now
		for uid in main.group_units:
			if uid < 0 or uid >= main.world.units.size():
				continue
			if not main.world.unit_is_alive(uid):
				# A squad held as a wave takes the same offset as the rest of the
				# group, without leaving its waiting point.
				if CFWorldWaves.unit_held(main.world, uid) > 0:
					main.world.units[uid]["order_pos"] = main.world.clamp_world(main.world.unit_marker_pos(uid) + delta, 26.0)
				continue
			if uid == CF.UNIT_WARHORSE and main.world.vehicles.is_empty():
				continue
			var p: Vector2 = main.world.clamp_world(main.world.unit_marker_pos(uid) + delta, 26.0)
			main.world.issue_move_order(uid, p, facing, frontage, true)
	else:
		main.world.issue_move_order(anchor_uid, target_pos, facing, frontage, true)

static func _pick_candidate(main, wp: Vector2, spos: Vector2) -> Dictionary:
	# Friendly soldiers first.
	var best_man: CFSoldier = null
	var best_d: float = 22.0
	for s in main.world.soldiers:
		if not s.alive or s.team != main.world.player_side:
			continue
		var d: float = main._world_to_screen(s.pos).distance_to(spos)
		if d < best_d:
			best_d = d
			best_man = s
	if best_man != null:
		return {"type": "soldier", "unit": best_man.unit_id, "man": best_man.id}
	# Friendly tank (combined-arms variant only).
	if main.world.player_side == CF.Team.US and main.world.vehicles.size() > 0 and main.world.unit_is_alive(CF.UNIT_WARHORSE):
		var best_v: CFVehicle = null
		var best_vd: float = 32.0
		for v in main.world.vehicles:
			if not v.alive or v.team != CF.Team.US:
				continue
			var vd: float = main._world_to_screen(v.pos).distance_to(spos)
			if vd < best_vd:
				best_vd = vd
				best_v = v
		if best_v != null:
			return {"type": "tank"}
	# Buildings: pick the nearest one whose footprint contains the tap.
	if not CFMarkerOrders._point_hits_marker_screen(main, spos):
		var best_bi: int = -1
		var best_area: float = 1.0e20
		for bi in range(main.world.buildings.size()):
			var bld: CFBuilding = main.world.buildings[bi]
			if bld.rect.grow(6.0).has_point(wp):
				var area: float = bld.rect.size.x * bld.rect.size.y
				if area < best_area:
					best_area = area
					best_bi = bi
		if best_bi >= 0:
			return {"type": "building", "index": best_bi}
	return {}

static func _point_hits_marker_screen(main, spos: Vector2) -> bool:
	for uid in CFMarkerOrders._player_marker_units(main):
		if uid < main.world.units.size() and main.world.unit_is_alive(uid) and main._world_to_screen(main.world.unit_marker_pos(uid)).distance_to(spos) <= 36.0:
			return true
	return false
