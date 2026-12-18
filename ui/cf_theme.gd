class_name CFTheme
extends RefCounted
## Shared look for HUD, menus and original vector art.

const F_REG: Font = preload("res://assets/fonts/Barlow-Regular.ttf")
const F_SEMI: Font = preload("res://assets/fonts/Barlow-SemiBold.ttf")
const F_COND: Font = preload("res://assets/fonts/BarlowCondensed-Regular.ttf")
const F_COND_SEMI: Font = preload("res://assets/fonts/BarlowCondensed-SemiBold.ttf")
const F_COND_BOLD: Font = preload("res://assets/fonts/BarlowCondensed-Bold.ttf")

## Muted field palette: dark charcoal, olive steel, brass, bone and rust.
const COL_BG: Color = Color("#0c0e0d")
const COL_PANEL: Color = Color(0.050, 0.058, 0.050, 0.93)
const COL_PANEL_SOFT: Color = Color(0.062, 0.070, 0.058, 0.86)
const COL_PANEL_LIGHT: Color = Color(0.105, 0.115, 0.095, 0.96)
const COL_BORDER: Color = Color(0.43, 0.42, 0.34, 0.45)
const COL_BORDER_BRIGHT: Color = Color(0.66, 0.63, 0.52, 0.65)
const COL_AMBER: Color = Color("#c9a25a")
const COL_AMBER_DARK: Color = Color("#77602f")
const COL_AMBER_SOFT: Color = Color(0.79, 0.64, 0.35, 0.16)
const COL_TEXT: Color = Color("#e2dccb")
const COL_MUTED: Color = Color("#948f7e")
const COL_DIM: Color = Color("#5e5d53")
const COL_US: Color = Color("#7e9da6")
const COL_US_DARK: Color = Color("#2c4650")
const COL_INS: Color = Color("#b3644f")
const COL_INS_DARK: Color = Color("#5c2c25")
const COL_GOOD: Color = Color("#8aa37a")
const COL_WARN: Color = Color("#c9a25a")
const COL_BAD: Color = Color("#b8564a")

static func text(ci: CanvasItem, font: Font, pos: Vector2, txt: String, size: int, color: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0, outline: bool = false, outline_color: Color = Color(0.0, 0.0, 0.0, 0.7), outline_size: int = 4) -> void:
	var p: Vector2 = Vector2(pos.x, pos.y + font.get_ascent(size))
	if outline:
		ci.draw_string_outline(font, p, txt, align, width, size, outline_size, outline_color)
	ci.draw_string(font, p, txt, align, width, size, color)

static func text_w(font: Font, txt: String, size: int) -> float:
	return font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x

static func panel(ci: CanvasItem, r: Rect2, fill: Color = COL_PANEL, border: Color = COL_BORDER, accent: Color = Color(0, 0, 0, 0)) -> void:
	# Real 9-slice UI frame from the art library when present; flat rect fallback otherwise.
	var sb: StyleBoxTexture = CFArt.ui_frame_style("panel_dark")
	if sb != null:
		ci.draw_style_box(sb, r)
		ci.draw_rect(r.grow(-5.0), Color(fill.r, fill.g, fill.b, minf(fill.a, 0.62)), true)
		if accent.a > 0.0:
			ci.draw_rect(Rect2(r.position + Vector2(8.0, 2.0), Vector2(r.size.x - 16.0, 2.0)), accent, true)
		return
	ci.draw_rect(r, fill, true)
	ci.draw_rect(r, border, false, 1.0)
	if accent.a > 0.0:
		ci.draw_rect(Rect2(r.position, Vector2(r.size.x, 2.0)), accent, true)

static func draw_wrapped(ci: CanvasItem, font: Font, txt: String, pos: Vector2, size: int, color: Color, max_width: float, line_height: float, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> float:
	var words: PackedStringArray = txt.split(" ")
	var line: String = ""
	var y: float = pos.y
	for w in words:
		var test: String = w if line == "" else line + " " + w
		if text_w(font, test, size) > max_width and line != "":
			text(ci, font, Vector2(pos.x, y), line, size, color, align, max_width)
			y += line_height
			line = w
		else:
			line = test
	if line != "":
		text(ci, font, Vector2(pos.x, y), line, size, color, align, max_width)
		y += line_height
	return y

static func draw_star(ci: CanvasItem, center: Vector2, r: float, color: Color, filled: bool) -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	for i in range(10):
		var ang: float = -PI * 0.5 + float(i) * PI / 5.0
		var rad: float = r if i % 2 == 0 else r * 0.44
		pts.append(center + Vector2(cos(ang), sin(ang)) * rad)
	if filled:
		ci.draw_colored_polygon(pts, color)
	else:
		pts.append(pts[0])
		ci.draw_polyline(pts, color, 1.8, true)

static func draw_chevron(ci: CanvasItem, center: Vector2, size: float, angle: float, color: Color, width: float = 2.5) -> void:
	var dir: Vector2 = Vector2.from_angle(angle)
	var perp: Vector2 = Vector2(-dir.y, dir.x)
	var a: Vector2 = center - dir * size * 0.4 + perp * size * 0.65
	var b: Vector2 = center + dir * size * 0.45
	var c: Vector2 = center - dir * size * 0.4 - perp * size * 0.65
	ci.draw_polyline(PackedVector2Array([a, b, c]), color, width, true)

static func draw_diamond(ci: CanvasItem, center: Vector2, size: float, fill: Color, border: Color, border_w: float = 1.5) -> void:
	var pts: PackedVector2Array = PackedVector2Array([center + Vector2(0, -size), center + Vector2(size, 0), center + Vector2(0, size), center + Vector2(-size, 0)])
	ci.draw_colored_polygon(pts, fill)
	pts.append(pts[0])
	ci.draw_polyline(pts, border, border_w, true)

static func draw_crosshair(ci: CanvasItem, center: Vector2, r: float, color: Color, width: float = 2.0) -> void:
	ci.draw_arc(center, r, 0.0, TAU, 28, color, width, true)
	for i in range(4):
		var d: Vector2 = Vector2.from_angle(float(i) * PI * 0.5)
		ci.draw_line(center + d * (r * 0.45), center + d * (r * 1.35), color, width, true)
