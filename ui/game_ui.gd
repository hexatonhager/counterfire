class_name CFGameUI
extends Control
## Custom-drawn HUD, title screen, pause sheet and after-action report.
## Layout is in logical viewport pixels (height 720, variable width for wide phones).

signal action(id: String, data: Variant)

var game: Node = null
var _hits: Array = []
var _hits_start: int = 0
## Civilian count chip: the count comes from the sim every frame, and the lost
## hold is the chip's own 4 s timer.
var civ_hud: CFCivHud = CFCivHud.new()
## Jump bar layout cache, audit item C2. The layout depends on the viewport and
## on how many squads and sectors there are, so it is built once for each set of
## those and reused every frame until one of them changes.
var _jump_vp: Vector2 = Vector2.ZERO
var _jump_squads: int = -1
var _jump_sectors: int = -1
var _jump_cache: Dictionary = {}
var jump_layout_builds: int = 0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(true)

func _process(delta: float) -> void:
	if game != null and game.world != null:
		var w: RefCounted = game.world
		civ_hud.update(int(w.civilian_total), int(w.civilian_dead), delta, int(w.get("civilian_limit")))
	queue_redraw()

func hit_test(pos: Vector2) -> Dictionary:
	var start: int = 0
	if game != null and bool(game.settings_open):
		start = _hits_start
	for i in range(_hits.size() - 1, start - 1, -1):
		var h: Dictionary = _hits[i]
		if (h["rect"] as Rect2).has_point(pos):
			return h
	return {}

func _hit(rect: Rect2, id: String, data: Variant = null, interactive: bool = true) -> void:
	if interactive:
		_hits.append({"rect": rect, "action": id, "data": data})

# ---------------------------------------------------------------------------
# Art helpers (real icons, emblems, rings, frames from CFArt)
# ---------------------------------------------------------------------------

func _bcol(state: int) -> Color:
	match state:
		CF.BuildingState.INTACT:
			return CFTheme.COL_GOOD
		CF.BuildingState.SCARRED:
			return Color(0.86, 0.80, 0.42)
		CF.BuildingState.DAMAGED:
			return Color(0.95, 0.66, 0.28)
		CF.BuildingState.PARTIALLY_COLLAPSED:
			return Color(1.0, 0.48, 0.24)
		CF.BuildingState.RUINED:
			return CFTheme.COL_BAD
	return Color(0.68, 0.66, 0.62)

func _icon(sheet_id: String, key: String, center: Vector2, size: float, tint: Color = Color.WHITE) -> bool:
	var ic: Dictionary = CFArt.ui_icon(sheet_id, key)
	if ic.is_empty():
		return false
	var cell: Vector2 = ic["cell"]
	var sc: float = size / maxf(cell.x, cell.y)
	draw_set_transform(center, 0.0, Vector2(sc, sc))
	draw_texture_rect_region(ic["texture"], Rect2(-cell * 0.5, cell), ic["region"], tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return true

func _icon_rect(sheet_id: String, key: String, rect: Rect2, tint: Color = Color.WHITE) -> bool:
	var ic: Dictionary = CFArt.ui_icon(sheet_id, key)
	if ic.is_empty():
		return false
	draw_texture_rect_region(ic["texture"], rect, ic["region"], tint)
	return true

func _emblem(faction: String, rect: Rect2, tint: Color = Color.WHITE) -> bool:
	var tex: Texture2D = CFArt.emblem(faction)
	if tex == null:
		return false
	draw_texture_rect(tex, rect, false, tint)
	return true

func _ring(piece_key: String, center: Vector2, size: float, tint: Color = Color.WHITE) -> bool:
	var p: Dictionary = CFArt.ui_runtime(piece_key, "selection_rings")
	if p.is_empty() or not p.has("texture"):
		return false
	var cell: Vector2 = p["cell"]
	var sc: float = size / maxf(cell.x, cell.y)
	draw_set_transform(center, 0.0, Vector2(sc, sc))
	draw_texture_rect_region(p["texture"], Rect2(-CFArt.ui_anchor(p), cell), p["region"], tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return true

func _rank_key(rank: String) -> String:
	match rank.to_upper():
		"SGT", "SERGEANT":
			return "sergeant"
		"CPL", "CORPORAL":
			return "corporal"
		"SSG", "STAFF SERGEANT":
			return "staff_sergeant"
		"SPC", "SPECIALIST":
			return "corporal"
		"PFC", "PRIVATE":
			return "private"
		"EMIR", "CAPTAIN", "MAJOR", "COLONEL", "OFFICER":
			return "officer"
	return ""

func _draw() -> void:
	_hits.clear()
	var w: float = size.x
	var h: float = size.y
	if game == null or game.world == null:
		return
	var screen: String = String(game.screen)
	if screen == "menu":
		_draw_menu(w, h)
	elif screen == "battle":
		_draw_hud(w, h, true)
		_draw_civ_warn(Vector2(w, h))
		_draw_banner(w, h)
		_draw_civ_fail_plate(w, h)
		_draw_civ_safe_plate(w, h)
	elif screen == "paused":
		_draw_hud(w, h, false)
		_draw_pause(w, h)
	elif screen == "report":
		_draw_report(w, h)
	elif screen == "civ_fail":
		_draw_civ_fail(w, h)
	elif screen == "debrief":
		_draw_debrief(w, h)
	_hits_start = _hits.size()
	if bool(game.settings_open):
		_draw_settings(w, h)

# ---------------------------------------------------------------------------
# Title / briefing
# ---------------------------------------------------------------------------

## Big phone-friendly menu buttons. Every button fits on screen and is at least 48 px tall.
static func menu_button_layout(viewport: Vector2, count: int, top: float = 190.0, bottom_pad: float = 56.0, max_w: float = 470.0) -> Array:
	var avail: float = maxf(60.0, viewport.y - top - bottom_pad)
	var gap: float = 10.0
	var bh: float = clampf((avail - gap * float(maxi(0, count - 1))) / float(maxi(1, count)), 48.0, 78.0)
	var total: float = bh * float(count) + gap * float(maxi(0, count - 1))
	var x: float = clampf(46.0, 16.0, maxf(16.0, viewport.x - 16.0))
	var bw: float = minf(max_w, viewport.x - x - 16.0)
	var y: float = top + maxf(0.0, (avail - total) * 0.5)
	var rects: Array = []
	for i in range(count):
		rects.append(Rect2(x, y + float(i) * (bh + gap), bw, bh))
	return rects

## The main menu rows. With a save record, a phone gets five rows in two
## columns, because five full width rows do not fit above the footer. A tall
## screen keeps one column, and no record keeps the four rows as they were.
static func main_menu_layout(viewport: Vector2, top: float, has_continue: bool) -> Array:
	if not has_continue:
		return menu_button_layout(viewport, 4, top + 6.0, 62.0, 470.0)
	var rs: Array = []
	if viewport.y < 640.0:
		var gw: float = maxf(140.0, (viewport.x - 92.0 - 10.0) * 0.5)
		var gh: float = 54.0
		for j in range(5):
			rs.append(Rect2(46.0 + float(j % 2) * (gw + 10.0), top + 6.0 + float(int(j / 2)) * (gh + 8.0), gw, gh))
		return rs
	return menu_button_layout(viewport, 5, top + 6.0, 62.0, 470.0)

func _menu_compact(h: float) -> bool:
	return CFMenuDraw._menu_compact(self, h)
func _menu_content_top(h: float) -> float:
	return CFMenuDraw._menu_content_top(self, h)
func _draw_menu_backdrop(w: float, h: float) -> void:
	CFMenuDraw._draw_menu_backdrop(self, w, h)
func _draw_menu_back(w: float, h: float) -> void:
	CFMenuDraw._draw_menu_back(self, w, h)
func _draw_big_menu_button(r: Rect2, label: String, sub: String, id: String, data: Variant = null, primary: bool = false, tag: String = "") -> void:
	CFMenuDraw._draw_big_menu_button(self, r, label, sub, id, data, primary, tag)
func _draw_menu_side_card(w: float, h: float, title: String, lines: Array) -> void:
	CFMenuDraw._draw_menu_side_card(self, w, h, title, lines)
func _draw_menu(w: float, h: float) -> void:
	CFMenuDraw._draw_menu(self, w, h)
func _draw_menu_main(w: float, h: float, top: float) -> void:
	CFMenuDraw._draw_menu_main(self, w, h, top)
func _draw_menu_missions(w: float, h: float, top: float) -> void:
	CFMenuDraw._draw_menu_missions(self, w, h, top)
func _draw_menu_mission_detail(w: float, h: float, top: float) -> void:
	CFMenuDraw._draw_menu_mission_detail(self, w, h, top)
static func map_picker_layout(viewport: Vector2, count: int) -> Array:
	var top: float = 146.0 if viewport.y < 640.0 else 180.0
	if count > 4 and viewport.y < 640.0:
		var x0: float = 46.0
		var total_w: float = minf(700.0, viewport.x - 76.0)
		var col_gap: float = 8.0
		var row_gap: float = 6.0
		var rows: int = int(ceil(float(count) / 2.0))
		var grid_top: float = top + 4.0
		var grid_bottom: float = viewport.y - 68.0
		var bh: float = clampf((grid_bottom - grid_top - row_gap * float(rows - 1)) / float(rows), 44.0, 66.0)
		var bw: float = (total_w - col_gap) * 0.5
		var out: Array = []
		for i in range(count):
			var col: int = i % 2
			var row: int = i / 2
			out.append(Rect2(x0 + float(col) * (bw + col_gap), grid_top + float(row) * (bh + row_gap), bw, bh))
		return out
	return menu_button_layout(Vector2(viewport.x, viewport.y - 46.0), count, top + 4.0, 70.0, 600.0)

func _draw_menu_custom_map(w: float, h: float, top: float) -> void:
	CFMenuDraw._draw_menu_custom_map(self, w, h, top)
func _draw_menu_custom_mode(w: float, h: float, top: float) -> void:
	CFMenuDraw._draw_menu_custom_mode(self, w, h, top)
func _draw_menu_custom_side(w: float, h: float, top: float) -> void:
	CFMenuDraw._draw_menu_custom_side(self, w, h, top)
func _draw_size_pick_button(r: Rect2, label: String, sub: String, active: bool, size_value: int) -> void:
	CFMenuDraw._draw_size_pick_button(self, r, label, sub, active, size_value)
func _draw_menu_custom_difficulty(w: float, h: float, top: float) -> void:
	CFMenuDraw._draw_menu_custom_difficulty(self, w, h, top)
static func briefing_layout(viewport: Vector2) -> Dictionary:
	var compact: bool = viewport.y < 640.0
	var top: float = 146.0 if compact else 180.0
	var x: float = 46.0
	var bw: float = minf(600.0, viewport.x - 76.0)
	var card_w: float = minf(192.0 if compact else 256.0, bw)
	var card_h: float = 120.0 if compact else 160.0
	var card: Rect2 = Rect2(x, top, card_w, card_h)
	var text_h: float = 16.0 if compact else 20.0
	var head: Rect2 = Rect2(x, card.end.y + 6.0, bw, text_h)
	var row_h: float = 20.0 if compact else 24.0
	var icon: int = 16 if compact else 32
	var obj_top: float = head.end.y + 4.0
	var budget: Rect2 = Rect2(x, obj_top + row_h * float(CFBriefing.ORDER.size()) + 2.0, bw, 24.0)
	var start_h: float = 52.0 if compact else 56.0
	var lowest: float = viewport.y - (104.0 if compact else 70.0) - start_h
	var start: Rect2 = Rect2(x, minf(budget.end.y + 8.0, lowest), bw, start_h)
	return {
		"compact": compact, "card": card, "head": head, "row_h": row_h,
		"icon": icon, "obj_top": obj_top, "budget": budget, "start": start,
	}

func _draw_menu_custom_briefing(w: float, h: float, top: float) -> void:
	CFMenuDraw._draw_menu_custom_briefing(self, w, h, top)
static func loadout_slot_men(slot: Dictionary) -> int:
	var s: String = String(slot.get("subtitle", "")).strip_edges()
	var digits: String = ""
	for i in range(s.length()):
		var ch: String = s.substr(i, 1)
		if ch >= "0" and ch <= "9":
			digits += ch
		elif digits != "":
			break
	return int(digits) if digits != "" else 0

static func loadout_row_min_height(viewport: Vector2) -> float:
	if is_phone_wide(viewport):
		return 70.0
	return 53.0 if viewport.x <= 1100.0 else 44.0

## How many picker rows fit the list at this canvas, at the smallest row height
## the list uses. The short screen shows the chips side by side, so it never
## scrolls and every chip stays on screen.
static func loadout_visible_rows(viewport: Vector2) -> int:
	if is_phone_wide(viewport):
		return CFLoadoutNav.visible_rows(204.0, viewport.y - 104.0, 6.0, 70.0)
	if viewport.y < 600.0:
		# The short screen shows the chips in one row. The row takes as many as
		# keep a 44 px touch width, so a grand list of 12 still shows whole and a
		# field army scrolls the rest instead of squeezing 33 chips into 17 px.
		var total_w: float = minf(1100.0, viewport.x - 92.0)
		var gap_w: float = 6.0
		return maxi(1, int(floor((total_w + gap_w) / (44.0 + gap_w))))
	var top: float = 180.0 + 10.0
	return CFLoadoutNav.visible_rows(top, viewport.y - 72.0, 6.0, loadout_row_min_height(viewport))

## The scroll track and thumb for the row list, drawn in the gap between the rows
## and the detail panel so nothing to the right moves. Only shown when the
## battle holds more rows than the list can show.
static func loadout_scroll_track(viewport: Vector2, slot_count: int, focus: int) -> Dictionary:
	var vis: int = mini(maxi(1, slot_count), loadout_visible_rows(viewport))
	if slot_count <= vis or slot_count <= 0:
		return {"show": false, "track": Rect2(), "thumb": Rect2(), "first": 0, "visible": vis}
	var lay: Dictionary = loadout_layout(viewport, slot_count)
	var cards: Array = lay["cards"]
	if cards.is_empty():
		return {"show": false, "track": Rect2(), "thumb": Rect2(), "first": 0, "visible": vis}
	var first_card: Rect2 = cards[0]
	var last_card: Rect2 = cards[cards.size() - 1]
	var first: int = CFLoadoutNav.window_first(focus, vis, slot_count)
	var span: float = maxf(1.0, float(slot_count - vis))
	if bool(lay.get("compact", false)):
		# The chips sit in one row, so its rail runs under them, left to right.
		var htrack: Rect2 = Rect2(first_card.position.x, last_card.end.y + 4.0, last_card.end.x - first_card.position.x, 4.0)
		var hthumb_w: float = maxf(24.0, htrack.size.x * float(vis) / float(slot_count))
		var hthumb_x: float = htrack.position.x + (htrack.size.x - hthumb_w) * float(first) / span
		return {"show": true, "track": htrack, "thumb": Rect2(hthumb_x, htrack.position.y, hthumb_w, htrack.size.y), "first": first, "visible": vis}
	var track: Rect2 = Rect2(first_card.end.x + 7.0, first_card.position.y, 4.0, last_card.end.y - first_card.position.y)
	var thumb_h: float = maxf(24.0, track.size.y * float(vis) / float(slot_count))
	var thumb_y: float = track.position.y + (track.size.y - thumb_h) * float(first) / span
	return {"show": true, "track": track, "thumb": Rect2(track.position.x, thumb_y, track.size.x, thumb_h), "first": first, "visible": vis}

## Pre-match force layout. Desktop and phone-web use a left slot list + right
## detail panel. Short logical screens (under 600 px tall) use a five-chip row
## and a compact detail panel so the picker still fits 844 x 390.
static func loadout_layout(viewport: Vector2, slot_count: int) -> Dictionary:
	var count: int = maxi(1, slot_count)
	# Only the rows the list can show get a rect. A battle that holds more squads
	# than that scrolls the list, and the detail panel and the buttons stay put.
	var n: int = mini(count, loadout_visible_rows(viewport))
	var compact: bool = viewport.y < 600.0
	var phone: bool = is_phone_wide(viewport)
	if phone:
		var gap3: float = 6.0
		var cards_top3: float = 204.0
		var cards_w3: float = 640.0
		var ch3: float = clampf((viewport.y - 104.0 - cards_top3 - gap3 * float(n - 1)) / float(n), 70.0, 80.0)
		var cards3: Array = []
		for i in range(n):
			cards3.append(Rect2(46.0, cards_top3 + float(i) * (ch3 + gap3), cards_w3, ch3))
		var dx3: float = 46.0 + cards_w3 + 18.0
		var detail3: Rect2 = Rect2(dx3, cards_top3, viewport.x - 46.0 - dx3, viewport.y - 104.0 - cards_top3)
		var back3: Rect2 = Rect2(46.0, viewport.y - 96.0, 220.0, 84.0)
		var start_w3: float = 480.0
		var start3: Rect2 = Rect2(viewport.x - 46.0 - start_w3, viewport.y - 96.0, start_w3, 84.0)
		var save3: Rect2 = Rect2(start3.position.x - 10.0 - 250.0, viewport.y - 96.0, 250.0, 84.0)
		var reset3: Rect2 = Rect2(save3.position.x - 8.0 - 200.0, viewport.y - 96.0, 200.0, 84.0)
		return {"compact": false, "phone": true, "count": count, "visible": n, "cards": cards3, "detail": detail3, "prev": Rect2(detail3.end.x - 190.0, detail3.position.y + 12.0, 80.0, 80.0), "next": Rect2(detail3.end.x - 100.0, detail3.position.y + 12.0, 80.0, 80.0), "back": back3, "reset": reset3, "save": save3, "start": start3}
	var top: float = 146.0 if compact else 180.0
	var back: Rect2 = Rect2(46.0, viewport.y - 58.0, 160.0, 44.0)
	var start_w: float = clampf(viewport.x * 0.30, 250.0, 380.0)
	var start: Rect2 = Rect2(viewport.x - 46.0 - start_w, viewport.y - 58.0, start_w, 44.0)
	var save: Rect2 = Rect2(start.position.x - 8.0 - 140.0, viewport.y - 58.0, 140.0, 44.0)
	var reset: Rect2 = Rect2(save.position.x - 6.0 - 104.0, viewport.y - 58.0, 104.0, 44.0)
	var cards: Array = []
	var detail: Rect2
	if compact:
		var gap: float = 6.0
		var x0: float = 46.0
		var total_w: float = minf(1100.0, viewport.x - 92.0)
		var cw: float = (total_w - gap * float(n - 1)) / float(n)
		for i in range(n):
			cards.append(Rect2(x0 + float(i) * (cw + gap), top + 6.0, cw, 48.0))
		var detail_top: float = top + 60.0
		var detail_bottom: float = viewport.y - 66.0
		detail = Rect2(x0, detail_top, total_w, maxf(70.0, detail_bottom - detail_top))
	else:
		var gap2: float = 6.0
		var x1: float = 46.0
		# The row must hold the squad name, the men count and the one-line effect
		# whole, so it never goes under the fitted width the sheets measured.
		var cards_w: float = minf(600.0, viewport.x * 0.46)
		var row_need: float = loadout_row_min_width(CFCivHud.font_scale(viewport), CFArtHooks.MARK_TEXT_INSET)
		var cards_room: float = maxf(240.0, viewport.x - 46.0 - 18.0 - 260.0)
		cards_w = minf(maxf(cards_w, row_need), cards_room)
		var cards_top: float = top + 10.0
		var cards_bottom: float = viewport.y - 72.0
		var ch: float = clampf((cards_bottom - cards_top - gap2 * float(n - 1)) / float(n), loadout_row_min_height(viewport), 82.0)
		for i in range(n):
			cards.append(Rect2(x1, cards_top + float(i) * (ch + gap2), cards_w, ch))
		var dx: float = x1 + cards_w + 18.0
		detail = Rect2(dx, cards_top, maxf(260.0, viewport.x - 46.0 - dx), maxf(150.0, cards_bottom - cards_top))
	var prev: Rect2 = Rect2(detail.end.x - 208.0, detail.position.y + 10.0, 44.0, 44.0)
	var next: Rect2 = Rect2(detail.end.x - 56.0, detail.position.y + 10.0, 44.0, 44.0)
	return {"compact": compact, "phone": false, "count": count, "visible": n, "cards": cards, "detail": detail, "prev": prev, "next": next, "back": back, "reset": reset, "save": save, "start": start}

## The attachment panel: the slots of one squad kind, every choice and its plain
## effect line, and the back word to the picker. The panel is small and centred,
## and it never covers the head line or the bottom button row. On a short canvas
## the choice rows shrink to their floor before the panel is allowed to spill.
const ATTACH_PAD: float = 14.0
const ATTACH_HEAD: float = 26.0
const ATTACH_LABEL: float = 18.0
const ATTACH_CHOICE_MIN: float = 17.0
const ATTACH_CHOICE_MAX: float = 27.0
const ATTACH_BACK: float = 30.0
const ATTACH_GAP: float = 4.0

static func attach_panel_layout(viewport: Vector2, panel_rows: Array) -> Dictionary:
	var slots_n: int = panel_rows.size()
	var choices_n: int = 0
	for r in panel_rows:
		choices_n += ((r as Dictionary).get("choices", []) as Array).size()
	# Keep the panel clear of the head line and the bottom button row.
	var top_room: float = 74.0
	var bottom_room: float = 66.0
	var avail: float = maxf(120.0, viewport.y - top_room - bottom_room)
	var fixed: float = ATTACH_PAD * 2.0 + ATTACH_HEAD + float(slots_n) * ATTACH_LABEL + ATTACH_BACK + ATTACH_GAP * float(maxi(0, slots_n - 1)) + ATTACH_GAP * float(choices_n)
	var choice_h: float = ATTACH_CHOICE_MAX
	if fixed + float(choices_n) * choice_h > avail:
		choice_h = clampf((avail - fixed) / float(maxi(1, choices_n)), ATTACH_CHOICE_MIN, ATTACH_CHOICE_MAX)
	var ph: float = fixed + float(choices_n) * choice_h
	var pw: float = clampf(viewport.x * 0.52, 300.0, 560.0)
	pw = minf(pw, maxf(260.0, viewport.x - 92.0))
	var px: float = (viewport.x - pw) * 0.5
	var py: float = clampf((viewport.y - ph) * 0.5, top_room, maxf(top_room, viewport.y - bottom_room - ph))
	var panel: Rect2 = Rect2(px, py, pw, ph)
	var inner_x: float = panel.position.x + ATTACH_PAD
	var inner_w: float = panel.size.x - ATTACH_PAD * 2.0
	var cy: float = panel.position.y + ATTACH_PAD + ATTACH_HEAD
	var out_slots: Array = []
	for r in panel_rows:
		var rd: Dictionary = r
		var label_rect: Rect2 = Rect2(inner_x, cy, inner_w, ATTACH_LABEL)
		cy += ATTACH_LABEL
		var chips: Array = []
		for c in (rd.get("choices", []) as Array):
			var cr: Rect2 = Rect2(inner_x, cy, inner_w, choice_h)
			chips.append({"id": String((c as Dictionary).get("id", "")), "rect": cr})
			cy += choice_h + ATTACH_GAP
		out_slots.append({"slot": String(rd.get("slot", "")), "label": String(rd.get("label", "")), "label_rect": label_rect, "choices": chips})
	var back: Rect2 = Rect2(panel.end.x - ATTACH_PAD - 116.0, panel.end.y - ATTACH_PAD - ATTACH_BACK, 116.0, ATTACH_BACK)
	return {
		"panel": panel, "inner_x": inner_x, "inner_w": inner_w, "choice_h": choice_h,
		"slots": out_slots, "back": back, "fits": ph <= avail + 0.5,
		"title_y": panel.position.y + ATTACH_PAD + 2.0,
	}

## The room the three row lines need, in row pixels, from the artist row sheets:
## 247 at font 1.0 and 301 at font 1.3. The row never goes under this width.
const ROW_TEXT_MIN_100: float = 247.0
const ROW_TEXT_MIN_130: float = 301.0
## Row padding at each side and the gap between the men count and the squad name.
const ROW_PAD: float = 14.0
const ROW_COUNT_GAP: float = 10.0
## Floor sizes, so a row never shrinks text below the readable size.
const ROW_FLOOR_TITLE: int = 10
const ROW_FLOOR_NAME: int = 12
const ROW_FLOOR_EFFECT: int = 8
const ROW_FLOOR_COUNT: int = 8

## The narrowest row that holds the three lines at this font scale, with the mark
## well inset left of the text.
static func loadout_row_min_width(font_scale: float, mark_inset: float) -> float:
	var need: float = ROW_TEXT_MIN_130 if font_scale >= 1.3 else ROW_TEXT_MIN_100
	return need + ROW_PAD * 2.0 + mark_inset

static func _text_w(font: Font, text: String, px: int) -> float:
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x

static func _fit_px(font: Font, text: String, px: int, room: float, floor_px: int) -> int:
	var out: int = maxi(floor_px, px)
	while out > floor_px and _text_w(font, text, out) > room:
		out -= 1
	return out

## The deploy picker row at one font scale. Line 1 is the squad name with the men
## count on its right, line 2 the picked option name, line 3 the one-line effect.
## Every line is measured and shrunk only as far as its floor, so the returned
## "cut" flag says whether anything still overruns its room.
static func loadout_row_measure(card: Rect2, font_scale: float, mark_inset: float, squad_name: String, option_name: String, men_txt: String, effect: String) -> Dictionary:
	var fs: float = maxf(0.6, font_scale)
	var pad: float = ROW_PAD
	var text_x: float = card.position.x + pad + mark_inset
	var text_w: float = maxf(60.0, card.size.x - pad * 2.0 - mark_inset)
	var title_px0: int = maxi(ROW_FLOOR_TITLE, int(round(14.0 * fs)))
	var name_px0: int = maxi(ROW_FLOOR_NAME, int(round((20.0 if card.size.y >= 60.0 else 16.0) * fs)))
	var effect_px0: int = maxi(ROW_FLOOR_EFFECT, int(round(11.0 * fs)))
	var count_px0: int = maxi(ROW_FLOOR_COUNT, int(round(11.0 * fs)))
	var count_px: int = _fit_px(CFTheme.F_COND_SEMI, men_txt, count_px0, text_w * 0.45, ROW_FLOOR_COUNT)
	var count_w: float = _text_w(CFTheme.F_COND_SEMI, men_txt, count_px)
	var title_room: float = maxf(60.0, text_w - count_w - ROW_COUNT_GAP)
	var title_px: int = _fit_px(CFTheme.F_COND_SEMI, squad_name, title_px0, title_room, ROW_FLOOR_TITLE)
	var name_px: int = _fit_px(CFTheme.F_COND_BOLD, option_name, name_px0, text_w, ROW_FLOOR_NAME)
	var effect_px: int = _fit_px(CFTheme.F_COND, effect, effect_px0, text_w, ROW_FLOOR_EFFECT)
	var title_w: float = _text_w(CFTheme.F_COND_SEMI, squad_name, title_px)
	var name_w: float = _text_w(CFTheme.F_COND_BOLD, option_name, name_px)
	var effect_w: float = _text_w(CFTheme.F_COND, effect, effect_px)
	var th: float = CFTheme.F_COND_SEMI.get_height(title_px)
	var nh: float = CFTheme.F_COND_BOLD.get_height(name_px)
	var eh: float = CFTheme.F_COND.get_height(effect_px)
	var ch: float = CFTheme.F_COND_SEMI.get_height(count_px)
	var gap1: float = 4.0
	var gap2: float = 3.0
	var line1: float = maxf(th, ch)
	var total: float = line1 + gap1 + nh + gap2 + eh
	# A short row (a 64 px row at font 1.3) closes its gaps first, then the name
	# and the effect step down to their floors, so the three lines always fit.
	var avail: float = card.size.y - 8.0
	if total > avail:
		gap1 = 2.0
		gap2 = 1.0
		total = line1 + gap1 + nh + gap2 + eh
	while total > avail:
		if effect_px > ROW_FLOOR_EFFECT:
			effect_px -= 1
		elif name_px > ROW_FLOOR_NAME:
			name_px -= 1
		else:
			break
		nh = CFTheme.F_COND_BOLD.get_height(name_px)
		eh = CFTheme.F_COND.get_height(effect_px)
		total = line1 + gap1 + nh + gap2 + eh
	name_w = _text_w(CFTheme.F_COND_BOLD, option_name, name_px)
	effect_w = _text_w(CFTheme.F_COND, effect, effect_px)
	var top: float = card.position.y + maxf(4.0, (card.size.y - total) * 0.5)
	var title_cut: bool = title_w > title_room + 0.5
	var effect_cut: bool = effect_w > text_w + 0.5
	var margins: Array = [title_room - title_w, text_w - name_w, text_w - effect_w, text_w - count_w]
	var tightest: float = float(margins[0])
	for m in margins:
		tightest = minf(tightest, float(m))
	return {
		"text_x": text_x, "text_w": text_w, "title_room": title_room,
		"title_px": title_px, "count_px": count_px, "name_px": name_px, "effect_px": effect_px,
		"title_w": title_w, "count_w": count_w, "effect_w": effect_w,
		"title_y": top + (line1 - th) * 0.5, "count_y": top + (line1 - ch) * 0.5,
		"name_y": top + line1 + gap1, "effect_y": top + line1 + gap1 + nh + gap2,
		"cut": title_cut or effect_cut or name_w > text_w + 0.5, "tightest": tightest,
	}

func _loadout_option(slot: Dictionary, option_id: String) -> Dictionary:
	return CFMenuDraw._loadout_option(self, slot, option_id)
func _draw_menu_action_button(r: Rect2, label: String, id: String, primary: bool = false, tag: String = "") -> void:
	CFMenuDraw._draw_menu_action_button(self, r, label, id, primary, tag)
func _draw_menu_custom_loadout(w: float, h: float, top: float) -> void:
	CFMenuDraw._draw_menu_custom_loadout(self, w, h, top)
func _draw_loadout_attach_panel(viewport: Vector2, slots: Array, choices: Array, attaches: Array, row_i: int, interactive: bool) -> void:
	CFMenuDraw._draw_loadout_attach_panel(self, viewport, slots, choices, attaches, row_i, interactive)
func _draw_menu_existing(w: float, h: float, top: float) -> void:
	CFMenuDraw._draw_menu_existing(self, w, h, top)
static func is_phone_wide(viewport: Vector2) -> bool:
	return viewport.x >= 1400.0 and viewport.y <= 760.0 and viewport.x / maxf(viewport.y, 1.0) >= 1.95

## Left squad picker width. The picker always stays visible and is never
## covered by the tactical map, support panel, field guide or command menu.
static func slim_left_width(viewport: Vector2) -> float:
	if is_phone_wide(viewport):
		return 220.0
	return clampf(viewport.x * 0.15, 128.0, 208.0)

static func slim_right_width(viewport: Vector2) -> float:
	if is_phone_wide(viewport):
		return 320.0
	return clampf(viewport.x * 0.20, 198.0, 286.0)

## Persistent squad picker cards. 44-64 px tall on desktop and 80-92 px tall
## on phone landscape so taps stay easy on glass.
static func slim_picker_layout(viewport: Vector2, count: int) -> Array:
	var c: int = maxi(1, count)
	var lw: float = slim_left_width(viewport)
	if is_phone_wide(viewport):
		var top_p: float = 104.0
		var bottom_p: float = viewport.y - 124.0
		var gap_p: float = 8.0
		var ch_p: float = clampf((bottom_p - top_p - gap_p * float(c - 1)) / float(c), 80.0, 92.0)
		var out_p: Array = []
		for i in range(c):
			out_p.append(Rect2(10.0, top_p + float(i) * (ch_p + gap_p), lw, ch_p))
		return out_p
	var top: float = 72.0
	var bottom: float = viewport.y - 76.0
	var gap: float = 4.0 if viewport.y >= 640.0 else 3.0
	var avail: float = maxf(44.0 * float(c) + gap * float(c - 1), bottom - top)
	var ch: float = clampf((avail - gap * float(c - 1)) / float(c), 44.0, 64.0)
	var out: Array = []
	for i in range(c):
		out.append(Rect2(10.0, top + float(i) * (ch + gap), lw, ch))
	return out

## Selected-unit panel on the right. Tall enough for 8-man squad rows on
## desktop and phone-web (logical 720 height), compact on direct short screens.
static func slim_roster_rect(viewport: Vector2) -> Rect2:
	var rw: float = slim_right_width(viewport)
	if is_phone_wide(viewport):
		return Rect2(viewport.x - rw - 10.0, 96.0, rw, 500.0)
	var top: float = 56.0
	var bottom: float = viewport.y - 76.0
	var hh: float = clampf(bottom - top, 120.0, 450.0)
	return Rect2(viewport.x - rw - 10.0, top, rw, hh)

static func slim_order_area(viewport: Vector2) -> Dictionary:
	var left: float = 10.0 + slim_left_width(viewport) + 8.0
	var right: float = viewport.x - 10.0 - slim_right_width(viewport) - 8.0
	return {"x": left, "w": maxf(240.0, right - left)}

## One-row primary order bar. Every button is 44 px tall on desktop and
## 80 px tall on phone landscape, between the picker and selected-unit panel.
static func slim_order_layout(viewport: Vector2, count: int) -> Dictionary:
	var area: Dictionary = slim_order_area(viewport)
	var area_x: float = float(area["x"])
	var area_w: float = float(area["w"])
	var n: int = maxi(1, count)
	if is_phone_wide(viewport):
		var bp_p: float = 10.0
		var gap_p: float = 6.0
		var bw_p: float = clampf((area_w - bp_p * 2.0 - gap_p * float(n - 1)) / float(n), 80.0, 260.0)
		var panel_wp: float = bw_p * float(n) + gap_p * float(n - 1) + bp_p * 2.0
		var panel_xp: float = area_x + (area_w - panel_wp) * 0.5
		var panel_p: Rect2 = Rect2(panel_xp, viewport.y - 116.0, panel_wp, 104.0)
		var rects_p: Array = []
		for i in range(n):
			rects_p.append(Rect2(panel_p.position.x + bp_p + float(i) * (bw_p + gap_p), panel_p.position.y + 12.0, bw_p, 80.0))
		return {"panel": panel_p, "buttons": rects_p, "button_size": Vector2(bw_p, 80.0)}
	var bp: float = 8.0
	var gap: float = 5.0
	var max_w: float = minf(area_w, 860.0)
	var bw: float = clampf((max_w - bp * 2.0 - gap * float(n - 1)) / float(n), 44.0, 132.0)
	var panel_w: float = bw * float(n) + gap * float(n - 1) + bp * 2.0
	if panel_w > area_w:
		bw = maxf(44.0, (area_w - bp * 2.0 - gap * float(n - 1)) / float(n))
		panel_w = bw * float(n) + gap * float(n - 1) + bp * 2.0
	var panel_x: float = area_x + (area_w - panel_w) * 0.5
	var panel: Rect2 = Rect2(panel_x, viewport.y - 68.0, panel_w, 60.0)
	var rects: Array = []
	for i in range(n):
		rects.append(Rect2(panel.position.x + bp + float(i) * (bw + gap), panel.position.y + 8.0, bw, 44.0))
	return {"panel": panel, "buttons": rects, "button_size": Vector2(bw, 44.0)}

## Rare orders drawer above the primary bar. 44 px buttons on desktop and
## 80 px buttons on phone landscape, one or two rows.
static func slim_more_layout(viewport: Vector2, count: int) -> Dictionary:
	var area: Dictionary = slim_order_area(viewport)
	var area_x: float = float(area["x"])
	var area_w: float = float(area["w"])
	var n: int = maxi(1, count)
	if is_phone_wide(viewport):
		var bp_p: float = 10.0
		var gap_p: float = 6.0
		var max_wp: float = area_w
		var per_row_p: int = maxi(1, mini(n, int(floor((max_wp - bp_p * 2.0 + gap_p) / (160.0 + gap_p)))))
		if n <= 6:
			per_row_p = n
		var rows_p: int = int(ceil(float(n) / float(per_row_p)))
		var bw_p: float = clampf((max_wp - bp_p * 2.0 - gap_p * float(per_row_p - 1)) / float(per_row_p), 80.0, 260.0)
		var row_wp: float = bw_p * float(per_row_p) + gap_p * float(per_row_p - 1) + bp_p * 2.0
		var panel_hp: float = bp_p * 2.0 + float(rows_p) * 80.0 + float(rows_p - 1) * gap_p
		var panel_up: Rect2 = Rect2(area_x + (area_w - row_wp) * 0.5, viewport.y - 128.0 - panel_hp, row_wp, panel_hp)
		var rects_up: Array = []
		for i in range(n):
			var row_p: int = i / per_row_p
			var col_p: int = i % per_row_p
			var row_np: int = mini(per_row_p, n - row_p * per_row_p)
			var row_spanp: float = bw_p * float(row_np) + gap_p * float(row_np - 1)
			var rxp: float = panel_up.position.x + (panel_up.size.x - row_spanp) * 0.5 + float(col_p) * (bw_p + gap_p)
			rects_up.append(Rect2(rxp, panel_up.position.y + bp_p + float(row_p) * (80.0 + gap_p), bw_p, 80.0))
		return {"panel": panel_up, "buttons": rects_up, "button_size": Vector2(bw_p, 80.0), "rows": rows_p, "per_row": per_row_p}
	var bp: float = 8.0
	var gap: float = 4.0
	var max_w: float = minf(area_w, 860.0)
	var per_row: int = maxi(1, mini(n, int(floor((max_w - bp * 2.0 + gap) / (56.0 + gap)))))
	if n <= 6:
		per_row = n
	var rows: int = int(ceil(float(n) / float(per_row)))
	var bw: float = clampf((max_w - bp * 2.0 - gap * float(per_row - 1)) / float(per_row), 44.0, 106.0)
	if bw * float(per_row) + gap * float(per_row - 1) + bp * 2.0 > area_w:
		bw = maxf(44.0, (area_w - bp * 2.0 - gap * float(per_row - 1)) / float(per_row))
	var row_w: float = bw * float(per_row) + gap * float(per_row - 1) + bp * 2.0
	var panel_h: float = bp * 2.0 + float(rows) * 44.0 + float(rows - 1) * gap
	var panel: Rect2 = Rect2(area_x + (area_w - row_w) * 0.5, viewport.y - 74.0 - panel_h, row_w, panel_h)
	var rects: Array = []
	for i in range(n):
		var row: int = i / per_row
		var col: int = i % per_row
		var row_n: int = mini(per_row, n - row * per_row)
		var row_span: float = bw * float(row_n) + gap * float(row_n - 1)
		var rx: float = panel.position.x + (panel.size.x - row_span) * 0.5 + float(col) * (bw + gap)
		rects.append(Rect2(rx, panel.position.y + bp + float(row) * (44.0 + gap), bw, 44.0))
	return {"panel": panel, "buttons": rects, "button_size": Vector2(bw, 44.0), "rows": rows, "per_row": per_row}

## Tactical map overlay. It sits in the centre play area between the persistent
## picker and the right panel, so it can never cover the picker or roster.
static func tactical_map_layout(viewport: Vector2, world_aspect: float = 16.0 / 9.0) -> Dictionary:
	var left: float = 10.0 + slim_left_width(viewport) + (12.0 if is_phone_wide(viewport) else 10.0)
	var right: float = viewport.x - 10.0 - slim_right_width(viewport) - (12.0 if is_phone_wide(viewport) else 10.0)
	var top: float = 100.0 if is_phone_wide(viewport) else 56.0
	var bottom: float = viewport.y - (124.0 if is_phone_wide(viewport) else 76.0)
	var cw: float = maxf(280.0, right - left)
	var ch: float = maxf(160.0, bottom - top)
	var aspect: float = clampf(world_aspect, 0.5, 3.0)
	var pw: float = clampf(cw * 0.74, 300.0, 680.0)
	pw = minf(pw, cw)
	var ph: float = pw / aspect + 12.0
	if ph > ch:
		ph = ch
		pw = clampf((ph - 12.0) * aspect, 240.0, minf(680.0, cw))
	ph = clampf(ph, 150.0, ch)
	var panel: Rect2 = Rect2(left + (cw - pw) * 0.5, top + (ch - ph) * 0.5, pw, ph)
	if is_phone_wide(viewport):
		return {"panel": panel, "map": panel, "close": Rect2(panel.end.x - 92.0, panel.position.y + 8.0, 80.0, 80.0)}
	var close_r: Rect2 = Rect2(panel.end.x - 48.0, panel.position.y + 4.0, 44.0, 44.0)
	return {"panel": panel, "map": panel, "close": close_r}

static func support_overlay_layout(viewport: Vector2) -> Rect2:
	var phone: bool = is_phone_wide(viewport)
	var left: float = 10.0 + slim_left_width(viewport) + (12.0 if phone else 10.0)
	var right: float = viewport.x - 10.0 - slim_right_width(viewport) - (12.0 if phone else 10.0)
	var top: float = 100.0 if phone else 56.0
	var bottom: float = viewport.y - (124.0 if phone else 76.0)
	var cw: float = maxf(260.0, right - left)
	var ch: float = maxf(150.0, bottom - top)
	var pw: float = minf(cw, clampf(cw * 0.56, 460.0 if phone else 300.0, 520.0 if phone else 430.0))
	var ph: float = minf(ch, 490.0 if phone else 548.0)
	return Rect2(left + (cw - pw) * 0.5, top + (ch - ph) * 0.5, pw, ph)

static func field_guide_layout(viewport: Vector2) -> Rect2:
	var phone: bool = is_phone_wide(viewport)
	var left: float = 10.0 + slim_left_width(viewport) + (12.0 if phone else 10.0)
	var right: float = viewport.x - 10.0 - slim_right_width(viewport) - (12.0 if phone else 10.0)
	var top: float = 100.0 if phone else 56.0
	var bottom: float = viewport.y - (124.0 if phone else 76.0)
	var cw: float = maxf(260.0, right - left)
	var ch: float = maxf(150.0, bottom - top)
	var pw: float = minf(cw, clampf(cw * 0.68, 520.0 if phone else 320.0, 640.0 if phone else 580.0))
	var ph: float = minf(ch, 470.0 if phone else 460.0)
	return Rect2(left + (cw - pw) * 0.5, top + (ch - ph) * 0.5, pw, ph)

## Command menu drops down from the MENU button. It groups rare buttons:
## pause, speed, support, building info and the field guide.
static func command_menu_layout(viewport: Vector2, count: int) -> Dictionary:
	var n: int = maxi(1, count)
	var phone: bool = is_phone_wide(viewport)
	var pw: float = 340.0 if phone else clampf(viewport.x * 0.18, 228.0, 288.0)
	var bp: float = 10.0 if phone else 8.0
	var header: float = 56.0 if phone else 32.0
	var gap: float = 8.0 if phone else 5.0
	var bh: float = 80.0 if phone else 44.0
	var ph: float = bp * 2.0 + header + float(n) * bh + float(n - 1) * gap
	var py: float = 96.0 if phone else 54.0
	if py + ph > viewport.y - (12.0 if phone else 4.0):
		py = maxf(2.0, viewport.y - (12.0 if phone else 4.0) - ph)
	var panel: Rect2 = Rect2(viewport.x - pw - 8.0, py, pw, ph)
	var rects: Array = []
	for i in range(n):
		rects.append(Rect2(panel.position.x + bp, panel.position.y + bp + header + float(i) * (bh + gap), pw - bp * 2.0, bh))
	return {"panel": panel, "buttons": rects, "header": header, "phone": phone}

func _draw_hud_button(r: Rect2, label: String, active: bool, interactive: bool, id: String) -> void:
	CFBattleDraw._draw_hud_button(self, r, label, active, interactive, id)
func _draw_civ_chip(vp: Vector2, interactive: bool = true) -> void:
	CFHudDraw._draw_civ_chip(self, vp, interactive)
func _draw_civ_detail(vp: Vector2, interactive: bool = true) -> void:
	CFHudDraw._draw_civ_detail(self, vp, interactive)
func _draw_hud(w: float, h: float, interactive: bool) -> void:
	CFHudDraw._draw_hud(self, w, h, interactive)
func _primary_order_ids(world: RefCounted) -> Array[String]:
	return CFHudDraw._primary_order_ids(self, world)
func _slim_primary_orders(world: RefCounted) -> Array:
	return CFHudDraw._slim_primary_orders(self, world)
func _slim_secondary_orders(world: RefCounted) -> Array:
	return CFHudDraw._slim_secondary_orders(self, world)
func _draw_order_button(br: Rect2, b: Dictionary, bw: float, bh: float, interactive: bool) -> void:
	CFHudDraw._draw_order_button(self, br, b, bw, bh, interactive)
func _draw_order_bar(world: RefCounted, w: float, h: float, interactive: bool) -> void:
	CFHudDraw._draw_order_bar(self, world, w, h, interactive)
func _draw_tactical_overlay(world: RefCounted, w: float, h: float, interactive: bool) -> void:
	CFHudDraw._draw_tactical_overlay(self, world, w, h, interactive)
func _draw_command_menu(world: RefCounted, w: float, h: float, interactive: bool) -> void:
	CFHudDraw._draw_command_menu(self, world, w, h, interactive)
func _draw_support_overlay(world: RefCounted, w: float, h: float, interactive: bool) -> void:
	CFHudDraw._draw_support_overlay(self, world, w, h, interactive)
func _draw_field_guide(world: RefCounted, w: float, h: float, interactive: bool) -> void:
	CFHudDraw._draw_field_guide(self, world, w, h, interactive)
func _draw_hud_legacy(w: float, h: float, interactive: bool) -> void:
	CFHudDraw._draw_hud_legacy(self, w, h, interactive)
func _draw_jump_bar(world: RefCounted, w: float, h: float, interactive: bool) -> void:
	CFHudDraw._draw_jump_bar(self, world, w, h, interactive)
func _draw_text_button(rect: Rect2, label: String, size: int, active: bool, interactive: bool, id: String, data: Variant = null) -> void:
	CFBattleDraw._draw_text_button(self, rect, label, size, active, interactive, id, data)
func _draw_building_chip(world: RefCounted, r: Rect2, interactive: bool) -> void:
	CFBattleDraw._draw_building_chip(self, world, r, interactive)
func _draw_unit_card(world: RefCounted, uid: int, r: Rect2, interactive: bool) -> void:
	CFBattleDraw._draw_unit_card(self, world, uid, r, interactive)
func _draw_unit_card_phone(world: RefCounted, uid: int, r: Rect2, interactive: bool) -> void:
	CFBattleDraw._draw_unit_card_phone(self, world, uid, r, interactive)
func _draw_unit_card_compact(world: RefCounted, uid: int, r: Rect2, interactive: bool) -> void:
	CFBattleDraw._draw_unit_card_compact(self, world, uid, r, interactive)
func _draw_minimap(world: RefCounted, r: Rect2, interactive: bool) -> void:
	CFBattleDraw._draw_minimap(self, world, r, interactive)
func _order_buttons(world: RefCounted) -> Array:
	return CFBattleDraw._order_buttons(self, world)
func jump_layout(viewport: Vector2, squad_count: int, sector_count: int = 0) -> Dictionary:
	if _jump_squads == squad_count and _jump_sectors == sector_count and _jump_vp == viewport:
		return _jump_cache
	_jump_vp = viewport
	_jump_squads = squad_count
	_jump_sectors = sector_count
	_jump_cache = big_battle_jump_layout(viewport, squad_count, sector_count)
	jump_layout_builds += 1
	return _jump_cache

## Phone-friendly jump bar for 32 vs 32 battles: one button per squad, one per
## sector and one GROUP button, in rows under the top bar between the left cards
## and the right column. Every button is at least 44 px tall.
static func big_battle_jump_layout(viewport: Vector2, squad_count: int, sector_count: int = 0) -> Dictionary:
	var count: int = maxi(1, squad_count + sector_count + 1)
	var area_x: float = 212.0
	var area_right: float = maxf(area_x + 180.0, viewport.x - 292.0)
	var area_w: float = area_right - area_x
	var bh: float = 44.0
	var gap: float = 4.0
	var min_bw: float = 64.0
	if viewport.y < 480.0:
		# Phone landscape (844 x 390): 13 buttons (4 squads, 8 sectors, GROUP)
		# fit in two rows of ~45 px buttons above the order bar.
		min_bw = 44.0
	var per_row: int = maxi(1, int(floor((area_w + gap) / (min_bw + gap))))
	per_row = mini(per_row, count)
	var bw: float = clampf((area_w - gap * float(per_row - 1)) / float(maxi(1, per_row)), 44.0, 112.0)
	var rows: int = int(ceil(float(count) / float(per_row)))
	var rects: Array = []
	for i in range(count):
		var row: int = i / per_row
		var col: int = i % per_row
		rects.append(Rect2(area_x + float(col) * (bw + gap), 48.0 + float(row) * (bh + gap), bw, bh))
	var used_w: float = float(per_row) * bw + float(per_row - 1) * gap
	var panel: Rect2 = Rect2(area_x, 48.0, used_w, float(rows) * bh + float(rows - 1) * gap)
	return {"panel": panel, "buttons": rects, "button_size": Vector2(bw, bh), "rows": rows, "per_row": per_row}

## Scaled unit card column for 32 vs 32 battles. Cards shrink to fit above the
## minimap, and the minimap stays above the order bar on small screens.
## The left unit column. It shows only the cards that fit above the minimap and
## scrolls the rest, so 32 squads in a field army do not run off the screen.
## focus is the index of the selected card; the window moves to keep it in view.
static func unit_card_layout(viewport: Vector2, count: int, focus: int = -1) -> Dictionary:
	var compact: bool = viewport.y < 640.0
	var top: float = 52.0
	var gap: float = 3.0 if compact else 4.0
	var mm_h: float = 80.0 if compact else 108.0
	var bottom_reserve: float = 216.0 if compact else 162.0
	var n: int = maxi(1, count)
	var room: float = maxf(34.0, viewport.y - top - bottom_reserve - mm_h - 6.0)
	var vis: int = clampi(int(floor((room + gap) / (34.0 + gap))), 1, n)
	var first: int = CFLoadoutNav.window_first(focus, vis, n) if focus >= 0 else 0
	var avail: float = maxf(34.0 * float(vis) + gap * float(vis - 1), minf(room, viewport.y - top - bottom_reserve - mm_h - 6.0))
	var max_ch: float = 52.0 if compact else 66.0
	var ch: float = clampf((room - gap * float(vis - 1)) / float(vis), 34.0, max_ch)
	if vis >= n and avail > 34.0 * float(vis) + gap * float(vis - 1):
		ch = maxf(ch, clampf((avail - gap * float(vis - 1)) / float(vis), 34.0, max_ch))
	var cards: Array = []
	for i in range(vis):
		cards.append(Rect2(10.0, top + float(i) * (ch + gap), 190.0, ch))
	var mm_y: float = top + float(vis) * ch + gap * float(maxi(0, vis - 1)) + 6.0
	var mm: Rect2 = Rect2(10.0, mm_y, 190.0, mm_h)
	var limit: float = viewport.y - bottom_reserve + 0.5
	var rail: Rect2 = Rect2()
	var thumb: Rect2 = Rect2()
	if vis < n:
		var track: Rect2 = Rect2(cards[vis - 1].end.x + 5.0, top, 4.0, float(vis) * ch + gap * float(vis - 1))
		rail = track
		var span: float = maxf(1.0, float(n - vis))
		var thumb_h: float = maxf(24.0, track.size.y * float(vis) / float(n))
		var thumb_y: float = track.position.y + (track.size.y - thumb_h) * float(first) / span
		thumb = Rect2(track.position.x, thumb_y, track.size.x, thumb_h)
	return {"cards": cards, "minimap": mm, "card_height": ch, "fits": mm.end.y <= limit, "compact": compact, "first": first, "visible": vis, "rail": rail, "thumb": thumb}

## Scaled roster row height for squads with more men (32 vs 32 squads have 8).
static func roster_row_height(viewport_h: float, count: int) -> float:
	var panel_max: float = maxf(280.0, viewport_h - 148.0)
	var rows_room: float = maxf(26.0 * float(maxi(1, count)), panel_max - 54.0 - 70.0)
	return clampf(rows_room / float(maxi(1, count)), 26.0, 46.5)

## The roster panel ends above the hint panel: 76 px tall, 8 px of gap, and the
## card starts at y 52. A 12 man squad therefore loses height on a phone, which
## roster_grid makes up for with a second column.
static func roster_panel_height(viewport_h: float, count: int) -> float:
	var rh: float = roster_row_height(viewport_h, count)
	var limit: float = minf(viewport_h - 148.0, viewport_h - 136.0)
	return clampf(54.0 + rh * float(maxi(1, count)) + 70.0, 220.0, maxf(220.0, limit))

## How the men of one squad fill the roster panel. One column while the rows can
## keep a 22 px touch height, else two columns, so a 12 man squad stays inside a
## short panel instead of running under the hint.
static func roster_grid(panel_h: float, head_h: float, count: int) -> Dictionary:
	var n: int = maxi(1, count)
	var cols: int = 1
	var rows: int = n
	var avail: float = maxf(44.0, panel_h - head_h - 10.0)
	if count > 1 and avail / float(n) < 22.0:
		cols = 2
		rows = int(ceil(float(n) / 2.0))
	var row_h: float = clampf(avail / float(maxi(1, rows)), 22.0, 46.5)
	return {"cols": cols, "rows": rows, "row_h": row_h}

## Phone-friendly order bar layout. Every button is at least 44 px tall and stays on screen.
static func order_bar_layout(viewport: Vector2, rows: int, count: int, per_row: int = 6) -> Dictionary:
	var bh: float = 44.0
	var gap: float = 6.0
	var row_gap: float = 5.0
	var used_rows: int = maxi(rows, int(ceil(float(count) / float(maxi(1, per_row)))))
	var bw: float = 86.0
	var panel_w: float = float(per_row) * bw + float(per_row - 1) * gap + 16.0
	var panel_x: float = viewport.x * 0.5 - panel_w * 0.5
	if viewport.x < 1100.0:
		var area_x: float = 212.0
		var area_right: float = maxf(area_x + 160.0, viewport.x - 292.0)
		var max_w: float = area_right - area_x
		if panel_w > max_w:
			bw = maxf(44.0, (max_w - 16.0 - float(per_row - 1) * gap) / float(maxi(1, per_row)))
			panel_w = float(per_row) * bw + float(per_row - 1) * gap + 16.0
		panel_x = area_x + maxf(0.0, (max_w - panel_w) * 0.5)
	var panel_h: float = 8.0 + bh * float(used_rows) + row_gap * float(maxi(0, used_rows - 1)) + 8.0
	var panel: Rect2 = Rect2(panel_x, viewport.y - panel_h - 8.0, panel_w, panel_h)
	var rects: Array = []
	for i in range(count):
		var row: int = i / per_row
		var col: int = i % per_row
		rects.append(Rect2(panel.position.x + 8.0 + float(col) * (bw + gap), panel.position.y + 8.0 + float(row) * (bh + row_gap), bw, bh))
	return {"panel": panel, "buttons": rects, "button_size": Vector2(bw, bh), "rows": used_rows, "per_row": per_row}

func _draw_order_bar_legacy(world: RefCounted, w: float, h: float, interactive: bool) -> void:
	CFBattleDraw._draw_order_bar_legacy(self, world, w, h, interactive)
func _draw_right_column(world: RefCounted, x: float, h: float, interactive: bool) -> void:
	CFBattleDraw._draw_right_column(self, world, x, h, interactive)
func _is_roster_unit(world: RefCounted, uid: int) -> bool:
	return CFBattleDraw._is_roster_unit(self, world, uid)
func _hint_text() -> String:
	return CFBattleDraw._hint_text(self)
func _support_label(mode: String) -> String:
	return CFBattleDraw._support_label(self, mode)
func _support_mode_on(mode: String) -> bool:
	return CFBattleDraw._support_mode_on(self, mode)
func _draw_support_panel(world: RefCounted, r: Rect2, interactive: bool) -> void:
	CFBattleDraw._draw_support_panel(self, world, r, interactive)
func _draw_roster(world: RefCounted, r: Rect2, interactive: bool) -> void:
	CFRosterDraw._draw_roster(self, world, r, interactive)
func _draw_roster_row_compact(world: RefCounted, s: CFSoldier, rr: Rect2, sel: bool, idx: int, interactive: bool = true) -> void:
	CFRosterDraw._draw_roster_row_compact(self, world, s, rr, sel, idx, interactive)
func _draw_roster_row_narrow(world: RefCounted, s: CFSoldier, rr: Rect2, sel: bool, idx: int, interactive: bool = true) -> void:
	CFRosterDraw._draw_roster_row_narrow(self, world, s, rr, sel, idx, interactive)
func _icon_stance(c: Vector2, stance: int, col: Color) -> void:
	CFRosterDraw._icon_stance(self, c, stance, col)
func _draw_bar(r: Rect2, frac: float, override_col: Color = Color(0, 0, 0, 0)) -> void:
	CFRosterDraw._draw_bar(self, r, frac, override_col)
func _draw_building_card(world: RefCounted, r: Rect2) -> void:
	CFRosterDraw._draw_building_card(self, world, r)
func _draw_tank_card(world: RefCounted, r: Rect2, interactive: bool = true) -> void:
	CFRosterDraw._draw_tank_card(self, world, r, interactive)
func _draw_banner(w: float, h: float) -> void:
	CFRosterDraw._draw_banner(self, w, h)
func _draw_civ_warn(vp: Vector2) -> void:
	CFBattleDraw._draw_civ_warn(self, vp)
func _draw_civ_fail_plate(w: float, h: float) -> void:
	CFBattleDraw._draw_civ_fail_plate(self, w, h)
func _draw_civ_safe_plate(w: float, h: float) -> void:
	CFBattleDraw._draw_civ_safe_plate(self, w, h)
func _draw_civ_fail(w: float, h: float) -> void:
	CFBattleDraw._draw_civ_fail(self, w, h)
func _draw_pause(w: float, h: float) -> void:
	CFScreenDraw._draw_pause(self, w, h)
func _desktop_hint() -> String:
	return CFScreenDraw._desktop_hint(self)
func _draw_menu_button(rect: Rect2, label: String, primary: bool, id: String) -> void:
	CFScreenDraw._draw_menu_button(self, rect, label, primary, id)
const SETTINGS_TABS: Array = [
	{"id": "audio", "label": "AUDIO"},
	{"id": "mission", "label": "MISSION"},
	{"id": "controls", "label": "CONTROLS"},
	{"id": "keys", "label": "KEYS"},
]
const SETTINGS_EDGE: float = 36.0
const SETTINGS_TAB_H: float = 40.0
const SETTINGS_FOOT_H: float = 44.0
const SETTINGS_MISSION_ROWS: Array = [
	{"id": "toggle_ai_command", "label": "LET AI COMMAND ALPHA", "short": "AI ALPHA", "desc": "US AI issues Alpha orders. Off: you command Alpha.", "kind": "toggle", "flag": "us_ai_command"},
	{"id": "toggle_mission_tank", "label": "COMBINED ARMS  ·  ARMOR + AT TEAMS", "short": "COMBINED ARMS", "desc": "Adds Warhorse MBT, MRAP, APC, ATGM and recoilless teams against scout car and technicals. Off by default; applies on restart.", "kind": "toggle", "flag": "mission_tank"},
	{"id": "toggle_destruction_test", "label": "DESTRUCTION TEST MAP", "short": "DESTRUCTION MAP", "desc": "Test map with the tank on and four destructible buildings. Applies next battle.", "kind": "toggle", "flag": "destruction_test"},
	{"id": "toggle_support_battle", "label": "FIRE SUPPORT BATTLE  ·  MORTAR + ARTILLERY", "short": "FIRE SUPPORT", "desc": "Mortar teams, artillery, smoke, drone, one air pass. Applies next battle.", "kind": "toggle", "flag": "support_battle"},
	{"id": "cycle_difficulty", "label": "ENEMY AI DIFFICULTY", "short": "AI DIFFICULTY", "desc": "EASY, NORMAL or HARD. Higher difficulty calls more artillery, mortars and smoke.", "kind": "cycle", "flag": ""},
]

## The panel, the tab row and the content box, from the viewport alone, so a test
## can measure a tab without a screen. The content box always ends above the
## footer, whatever the screen height.
static func settings_frame(viewport: Vector2) -> Dictionary:
	var w: float = viewport.x
	var h: float = viewport.y
	var pw: float = minf(560.0, w - 50.0)
	var ph: float = minf(704.0, h - 24.0)
	var r: Rect2 = Rect2(w * 0.5 - pw * 0.5, h * 0.5 - ph * 0.5, pw, ph)
	var x0: float = r.position.x + SETTINGS_EDGE
	var bw: float = pw - SETTINGS_EDGE * 2.0
	var tab_y: float = r.position.y + 62.0
	var content_top: float = tab_y + SETTINGS_TAB_H + 10.0
	var foot_y: float = r.end.y - 14.0 - SETTINGS_FOOT_H
	return {
		"panel": r,
		"x0": x0,
		"bw": bw,
		"tab_y": tab_y,
		"content": Rect2(x0, content_top, bw, maxf(40.0, foot_y - 12.0 - content_top)),
		"foot_y": foot_y,
	}

## The three tab rects, in row order, inside the panel.
static func settings_tab_area(viewport: Vector2) -> Array:
	var f: Dictionary = settings_frame(viewport)
	var tab_y: float = float(f["tab_y"])
	var x0: float = float(f["x0"])
	var bw: float = float(f["bw"])
	var gap: float = 8.0
	var tw: float = (bw - gap * float(SETTINGS_TABS.size() - 1)) / float(SETTINGS_TABS.size())
	var out: Array = []
	for i in range(SETTINGS_TABS.size()):
		out.append({
			"id": String((SETTINGS_TABS[i] as Dictionary)["id"]),
			"label": String((SETTINGS_TABS[i] as Dictionary)["label"]),
			"rect": Rect2(x0 + float(i) * (tw + gap), tab_y, tw, SETTINGS_TAB_H),
		})
	return out

## How many rows fit in a box and how tall each one is. Rows go to more columns
## before they get shorter than min_h, so a phone keeps every row tappable.
static func settings_grid(count: int, area: Rect2, ideal_h: float, min_h: float, gap: float) -> Dictionary:
	if count <= 0:
		return {"cols": 1, "per_col": 0, "row_h": ideal_h, "col_w": area.size.x}
	var cols: int = 1
	for c in [1, 2, 3]:
		var per: int = int(ceil(float(count) / float(c)))
		var hh: float = minf(ideal_h, (area.size.y - gap * float(per - 1)) / float(per))
		cols = c
		if hh >= min_h:
			break
	var per_col: int = int(ceil(float(count) / float(cols)))
	var row_h: float = clampf((area.size.y - gap * float(per_col - 1)) / float(per_col), 8.0, ideal_h)
	var col_w: float = (area.size.x - gap * float(cols - 1)) / float(cols)
	return {"cols": cols, "per_col": per_col, "row_h": row_h, "col_w": col_w}

## One tab of the sheet. The open tab reads amber.
func _draw_tab(rect: Rect2, label: String, on: bool, id: String) -> void:
	CFScreenDraw._draw_tab(self, rect, label, on, id)
func _draw_settings(w: float, h: float) -> void:
	CFScreenDraw._draw_settings(self, w, h)
func _draw_settings_audio(f: Dictionary) -> void:
	CFScreenDraw._draw_settings_audio(self, f)
func _draw_settings_mission(f: Dictionary) -> void:
	CFScreenDraw._draw_settings_mission(self, f)
func _draw_settings_pad(f: Dictionary) -> void:
	CFScreenDraw._draw_settings_pad(self, f)
func _draw_settings_keys(f: Dictionary) -> void:
	CFScreenDraw._draw_settings_keys(self, f)
func _key_short(id: String, full: String) -> String:
	return CFScreenDraw._key_short(self, id, full)
func _draw_toggle(rect: Rect2, label: String, on: bool, id: String) -> void:
	CFScreenDraw._draw_toggle(self, rect, label, on, id)
func _draw_mission_toggle(rect: Rect2, title: String, on: bool, id: String, interactive: bool = true) -> void:
	CFScreenDraw._draw_mission_toggle(self, rect, title, on, id, interactive)
func _draw_difficulty_toggle(rect: Rect2, title: String, value: String, id: String, interactive: bool = true) -> void:
	CFScreenDraw._draw_difficulty_toggle(self, rect, title, value, id, interactive)
func _draw_report(w: float, h: float) -> void:
	CFScreenDraw._draw_report(self, w, h)
func _draw_stat_column(world: RefCounted, team: int, title: String, pos: Vector2, width: float) -> void:
	CFScreenDraw._draw_stat_column(self, world, team, title, pos, width)
static func debrief_layout(viewport: Vector2) -> Dictionary:
	var compact: bool = viewport.y < 640.0
	var pw: float = 480.0 if compact else 640.0
	var ph: float = pw * 0.625
	var pad: float = 14.0 if compact else 18.0
	var panel: Rect2 = Rect2((viewport.x - pw) * 0.5, 34.0 if compact else 56.0, pw, ph)
	var bar_h: float = round(ph * 0.11)
	var title_y: float = panel.position.y + bar_h + (8.0 if compact else 10.0)
	var title_h: float = 22.0 if compact else 28.0
	var reason_y: float = title_y + title_h
	var reason_step: float = 15.0 if compact else 18.0
	var col_top: float = reason_y + reason_step * 2.0 + (6.0 if compact else 8.0)
	var col_w: float = (pw - pad * 2.0 - 14.0) * 0.5
	var obj_x: float = panel.position.x + pad
	var stat_x: float = obj_x + col_w + 14.0
	var obj_row_h: float = 15.0 if compact else 20.0
	var stat_row_h: float = 18.0 if compact else 24.0
	var btn_h: float = 48.0 if compact else 54.0
	var btn_w: float = 168.0 if compact else 200.0
	# The two buttons sit under the panel, and inside the screen when the panel
	# reaches for the bottom edge on a phone.
	var btn_y: float = minf(panel.end.y + 10.0, viewport.y - btn_h - 6.0)
	var cont: Rect2 = Rect2(panel.end.x - btn_w, btn_y, btn_w, btn_h)
	var back: Rect2 = Rect2(panel.position.x, btn_y, btn_w, btn_h)
	return {
		"compact": compact, "panel": panel, "pad": pad, "bar_h": bar_h,
		"title_y": title_y, "title_h": title_h, "reason_y": reason_y,
		"reason_step": reason_step, "col_top": col_top, "col_w": col_w,
		"obj_x": obj_x, "stat_x": stat_x, "obj_row_h": obj_row_h,
		"stat_row_h": stat_row_h, "continue": cont, "back": back,
	}

func _draw_debrief(w: float, h: float) -> void:
	CFScreenDraw._draw_debrief(self, w, h)