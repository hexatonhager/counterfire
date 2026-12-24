class_name CFPointerOrders
extends RefCounted
## The touch, mouse and pad pointer gesture state machine of a battle: what a
## press starts, what a move turns it into (drag, rotate, pan), what a release
## lands (a pick, a group move order, an empty tap), and the two finger pinch.
##
## Audit item C3 moved this out of main.gd. The behaviour is the same and main.gd
## keeps thin wrappers with the old names. Every function takes the main node and
## reads its battle state through it. The pointer table, the drag fields and the
## camera stay on main.

static func _pointer_down(m, id: int, pos: Vector2) -> void:
	m.sound.unlocked = true
	# A tap on the civilian fail panel goes back to the menu.
	if m.screen == "civ_fail":
		m.pointers.clear()
		m._to_menu()
		return
	if m.screen == "menu" or m.screen == "paused" or m.screen == "report":
		var hit: Dictionary = m.ui.hit_test(pos)
		if not hit.is_empty():
			m.pointers[id] = {"kind": "ui", "start": pos, "last": pos, "moved": false}
			m._handle_ui(hit, pos)
		return
	if m.screen != "battle":
		return
	# A tap on the civilian panel is kept by the panel, and a tap outside it
	# closes the panel. Neither one becomes a battle order.
	if m.civ_detail_open:
		if CFCivDetail.tap_result(pos, m._civ_detail_panel_rect()) == CFCivDetail.RESULT_CLOSE:
			m._civ_detail_close()
		m.pointers[id] = {"kind": "ui", "start": pos, "last": pos, "moved": false}
		return
	var hit2: Dictionary = m.ui.hit_test(pos)
	if not hit2.is_empty():
		m.pointers[id] = {"kind": "ui", "start": pos, "last": pos, "moved": false}
		m._handle_ui(hit2, pos)
		return
	var wp: Vector2 = m._screen_to_world(pos)
	if m.bomber_pick_open:
		m._confirm_bomber_pick(wp)
		m.pointers[id] = {"kind": "ui", "start": pos, "last": pos, "moved": false}
		return
	if m.support_mode != "":
		CFSupportOrders._refresh_support_hover(m, pos)
		CFSupportOrders._issue_support_target(m, wp)
		m.pointers[id] = {"kind": "ui", "start": pos, "last": pos, "moved": false}
		return
	if m.engineer_mode != "":
		CFSupportOrders._issue_engineer_target(m, wp)
		m.pointers[id] = {"kind": "ui", "start": pos, "last": pos, "moved": false}
		return
	if m.fire_mode:
		m._issue_tank_fire(wp)
		m.pointers[id] = {"kind": "ui", "start": pos, "last": pos, "moved": false}
		return
	if m.drag_active:
		var handle: Vector2 = m.drag_target + Vector2.from_angle(m.drag_facing) * 74.0
		if pos.distance_to(m._world_to_screen(handle)) <= 34.0:
			m.rotate_pointer_id = id
			m.pointers[id] = {"kind": "rotate", "start": pos, "last": pos, "moved": false}
		else:
			m.pointers[id] = {"kind": "ignore", "start": pos, "last": pos, "moved": false}
		return
	# Marker drag takes priority over tapping the men under it.
	var marker_uid: int = -1
	for uid in CFMarkerOrders._player_marker_units(m):
		if uid >= m.world.units.size() or not m.world.unit_is_alive(uid):
			continue
		if uid == CF.UNIT_WARHORSE and m.world.vehicles.is_empty():
			continue
		var ms: Vector2 = m._world_to_screen(m.world.unit_marker_pos(uid))
		var rad: float = 36.0 if uid == m.selected_unit else 29.0
		if ms.distance_to(pos) <= rad:
			marker_uid = uid
			break
	if marker_uid != -1:
		m._select_unit(marker_uid)
		CFPointerOrders._begin_drag(m, marker_uid, id, pos)
		return
	var candidate: Dictionary = CFMarkerOrders._pick_candidate(m, wp, pos)
	if candidate.is_empty():
		m.pointers[id] = {"kind": "pan_pending", "start": pos, "last": pos, "moved": false, "candidate": {}}
	else:
		m.pointers[id] = {"kind": "pending", "start": pos, "last": pos, "moved": false, "candidate": candidate}

static func _begin_drag(m, uid: int, id: int, pos: Vector2) -> void:
	var unit: Dictionary = m.world.units[uid]
	m.drag_active = true
	m.drag_unit_id = uid
	m.drag_pointer_id = id
	m.drag_moved = false
	m.drag_custom_facing = false
	m.drag_target = m.world.unit_marker_pos(uid)
	m.drag_facing = float(unit["order_facing"])
	m.drag_frontage = float(unit["order_frontage"])
	m.rotate_pointer_id = -1
	m.pointers[id] = {"kind": "drag", "start": pos, "last": pos, "moved": false}

static func _cancel_drag(m) -> void:
	m.drag_active = false
	m.drag_unit_id = -1
	m.drag_pointer_id = -1
	m.drag_moved = false
	m.drag_custom_facing = false
	m.rotate_pointer_id = -1

static func _pointer_move(m, id: int, pos: Vector2) -> void:
	if m.support_mode != "" and m.screen == "battle":
		CFSupportOrders._refresh_support_hover(m, pos)
	if m.bomber_pick_open and m.screen == "battle":
		m._refresh_bomber_pick(pos)
	if not m.pointers.has(id):
		return
	var p: Dictionary = m.pointers[id]
	var kind: String = String(p["kind"])
	match kind:
		"drag":
			if pos.distance_to(p["start"]) > 3.0:
				m.drag_moved = true
				p["moved"] = true
			if m.drag_moved:
				var wp: Vector2 = m.world.clamp_world(m._screen_to_world(pos), 26.0)
				m.drag_target = wp
				if not m.drag_custom_facing:
					var c: Vector2 = m.world.unit_center_pos(m.drag_unit_id)
					if c.distance_to(m.drag_target) > 28.0:
						m.drag_facing = (m.drag_target - c).angle()
			p["last"] = pos
		"rotate":
			var wp2: Vector2 = m._screen_to_world(pos)
			m.drag_facing = (wp2 - m.drag_target).angle()
			m.drag_custom_facing = true
			p["last"] = pos
		"pending", "pan_pending":
			if pos.distance_to(p["start"]) > 7.0:
				p["kind"] = "pan"
				p["moved"] = true
				p["last"] = pos
		"pan":
			var other_id: int = CFPointerOrders._other_pan_pointer(m, id)
			if other_id != -1:
				var other: Dictionary = m.pointers[other_id]
				var old_a: Vector2 = p["last"]
				var old_b: Vector2 = other["last"]
				var old_mid: Vector2 = (old_a + old_b) * 0.5
				var new_mid: Vector2 = (pos + old_b) * 0.5
				var old_dist: float = old_a.distance_to(old_b)
				var new_dist: float = pos.distance_to(old_b)
				if old_dist > 8.0 and new_dist > 8.0:
					var world_mid: Vector2 = m._screen_to_world(old_mid)
					m.zoom = clampf(m.zoom * (new_dist / old_dist), m._min_zoom(), 2.25)
					m.cam_center = world_mid - (new_mid - m.screen_size * 0.5) / m.zoom
					m._clamp_camera()
				p["last"] = pos
			else:
				var delta: Vector2 = pos - (p["last"] as Vector2)
				m.cam_center -= delta / m.zoom
				m._clamp_camera()
				p["last"] = pos
		_:
			p["last"] = pos

static func _other_pan_pointer(m, id: int) -> int:
	for k in m.pointers.keys():
		if int(k) != id and String(m.pointers[k]["kind"]) == "pan":
			return int(k)
	return -1

static func _pointer_up(m, id: int, pos: Vector2) -> void:
	if not m.pointers.has(id):
		return
	var p: Dictionary = m.pointers[id]
	var kind: String = String(p["kind"])
	m.pointers.erase(id)
	if m.screen != "battle":
		return
	match kind:
		"drag":
			if id == m.drag_pointer_id:
				if m.drag_moved:
					CFMarkerOrders._issue_group_move_order(m, m.drag_target, m.drag_facing, m.drag_frontage, m.drag_unit_id)
					m.play_ui_sound("ui_confirm")
				CFPointerOrders._cancel_drag(m)
				# Release any second-thumb pointers that belonged to the drag gesture.
				for k in m.pointers.keys():
					var kk: String = String(m.pointers[k]["kind"])
					if kk == "rotate" or kk == "ignore":
						m.pointers.erase(k)
		"rotate":
			m.rotate_pointer_id = -1
		"pending":
			if not bool(p["moved"]) and pos.distance_to(p["start"]) < 9.0:
				var cand: Dictionary = p["candidate"]
				match String(cand.get("type", "")):
					"soldier":
						m._select_unit(int(cand["unit"]))
						m.selected_man = int(cand["man"])
						m.play_ui_sound()
					"tank":
						m._select_unit(CF.UNIT_WARHORSE)
					"building":
						m.selected_building = true
						m.selected_building_index = int(cand.get("index", 0))
						m.selected_unit = -1
						m.selected_man = -1
						m.fire_mode = false
						m.play_ui_sound()
		"pan_pending":
			if not bool(p["moved"]) and pos.distance_to(p["start"]) < 9.0:
				CFPointerOrders._empty_tap(m, pos)
		_:
			pass

static func _empty_tap(m, pos: Vector2) -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	if m.selected_building:
		m.selected_building = false
		m.selected_building_index = -1
		if m.selected_unit < 0:
			m._select_unit(m.world.player_unit_id())
	# Keep the current unit selected. A double tap jumps the camera to the tapped ground.
	if now - m._last_empty_tap_time < 0.34 and pos.distance_to(m._last_empty_tap_pos) < 44.0:
		var wp: Vector2 = m._screen_to_world(pos)
		m.cam_center = wp
		m._clamp_camera()
		m._last_empty_tap_time = -10.0
	else:
		m._last_empty_tap_time = now
		m._last_empty_tap_pos = pos
