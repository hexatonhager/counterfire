extends SceneTree
## Composes the civilian warning band and the failure stamp at 1280x720 and
## 1080x608 from the real art/cfcivwarn sheets and the real CFCivWarn rects, so
## the room can see where each piece lands before a pad run. Headless, so there
## is no text: this shows the band, both states, the mark, the rule, the hatch
## and the turned stamp only. Preview tool, not shipped code.

const DIR: String = "res://art/cfcivwarn/"
const OUT: String = "res://docs/art-previews/cfcivwarn/"


func nine_slice(dst: Image, src: Image, rect: Rect2i, m: int) -> void:
	var sw: int = src.get_width()
	var sh: int = src.get_height()
	var xs: Array = [0, m, sw - m, sw]
	var ys: Array = [0, m, sh - m, sh]
	var dx: Array = [rect.position.x, rect.position.x + m, rect.end.x - m, rect.end.x]
	var dy: Array = [rect.position.y, rect.position.y + m, rect.end.y - m, rect.end.y]
	for iy in range(3):
		for ix in range(3):
			var pw: int = xs[ix + 1] - xs[ix]
			var ph: int = ys[iy + 1] - ys[iy]
			var w: int = dx[ix + 1] - dx[ix]
			var h: int = dy[iy + 1] - dy[iy]
			if w <= 0 or h <= 0 or pw <= 0 or ph <= 0:
				continue
			var piece: Image = src.get_region(Rect2i(xs[ix], ys[iy], pw, ph))
			if piece.get_width() != w or piece.get_height() != h:
				piece.resize(w, h, Image.INTERPOLATE_BILINEAR)
			dst.blit_rect(piece, Rect2i(0, 0, w, h), Vector2i(dx[ix], dy[iy]))


func load_img(name: String) -> Image:
	var img: Image = Image.new()
	img.load(DIR + name)
	return img


func tile(dst: Image, src: Image, rect: Rect2i, alpha: float) -> void:
	var step: int = src.get_width()
	var x: int = rect.position.x
	while x < rect.end.x:
		var y: int = rect.position.y
		while y < rect.end.y:
			var cell: Image = src.duplicate() as Image
			cell.convert(Image.FORMAT_RGBA8)
			cell.resize(mini(step, rect.end.x - x), mini(step, rect.end.y - y), Image.INTERPOLATE_NEAREST)
			for cy in range(cell.get_height()):
				for cx in range(cell.get_width()):
					var c: Color = cell.get_pixel(cx, cy)
					if c.a > 0.0:
						cell.set_pixel(cx, cy, Color(c.r, c.g, c.b, c.a * alpha))
			dst.blend_rect(cell, Rect2i(0, 0, cell.get_width(), cell.get_height()), Vector2i(x, y))
			y += step
		x += step


## Turns an image by these degrees into a new image big enough to hold it, so
## the stamp lands off square the way the game turns it.
func turned(src: Image, degrees: float) -> Image:
	var rad: float = deg_to_rad(degrees)
	var c: float = cos(rad)
	var s: float = sin(rad)
	var w: int = src.get_width()
	var h: int = src.get_height()
	var out_w: int = int(ceil(absf(float(w) * c) + absf(float(h) * s)))
	var out_h: int = int(ceil(absf(float(w) * s) + absf(float(h) * c)))
	var out: Image = Image.create(out_w, out_h, false, Image.FORMAT_RGBA8)
	var cx: float = float(w) * 0.5
	var cy: float = float(h) * 0.5
	var ox: float = float(out_w) * 0.5
	var oy: float = float(out_h) * 0.5
	for y in range(out_h):
		for x in range(out_w):
			var dx: float = float(x) - ox
			var dy: float = float(y) - oy
			var sx: int = int(floor(dx * c + dy * s + cx))
			var sy: int = int(floor(-dx * s + dy * c + cy))
			if sx < 0 or sy < 0 or sx >= w or sy >= h:
				continue
			out.set_pixel(x, y, src.get_pixel(sx, sy))
	return out


func plate(vp: Vector2) -> Image:
	var img: Image = Image.create(int(vp.x), int(vp.y), false, Image.FORMAT_RGBA8)
	img.fill(Color(0.145, 0.165, 0.13, 1.0))
	# A few quiet map blocks, so the band and the stamp read against ground.
	var block: Color = Color(0.22, 0.20, 0.17, 1.0)
	var x: int = 0
	while x < int(vp.x):
		var y: int = 98
		while y < int(vp.y):
			img.fill_rect(Rect2i(x + 6, y + 6, 74, 54), block)
			y += 96
		x += 120
	return img


func band_shot(vp: Vector2, state: String, tag: String) -> void:
	var scale: float = CFCivHud.font_scale(vp)
	var bar_h: float = CFCivHud.BAR_H_130 if scale >= 1.3 else CFCivHud.BAR_H_100
	var img: Image = plate(vp)
	if state == CFCivWarn.STATE_LIMIT:
		tile(img, load_img(CFCivWarn.HATCH), Rect2i(0, int(bar_h), int(vp.x), int(vp.y) - int(bar_h)), CFCivWarn.HATCH_ALPHA)
	var rect: Rect2 = CFCivWarn.band_rect(vp, bar_h)
	var r: Rect2i = Rect2i(int(rect.position.x), int(rect.position.y), int(rect.size.x), int(rect.size.y))
	nine_slice(img, load_img(CFCivWarn.band_name(state)), r, int(CFCivWarn.M_BAND))
	var mp: int = int(CFCivWarn.mark_px(scale))
	var mname: String = CFCivWarn.mark_name(state, 64)
	var mark: Image = load_img(mname)
	mark.resize(mp, mp, Image.INTERPOLATE_BILINEAR)
	img.blend_rect(mark, Rect2i(0, 0, mp, mp), Vector2i(r.position.x + int(CFCivWarn.MARK_INSET), r.position.y + (r.size.y - mp) / 2))
	var rule: Image = load_img(CFCivWarn.RULE)
	img.blit_rect(rule, Rect2i(0, 0, rule.get_width(), rule.get_height()), Vector2i(r.position.x, r.end.y + 3))
	img.save_png(OUT + "wire_%s_%s.png" % [tag, state])
	print("wrote ", OUT + "wire_%s_%s.png" % [tag, state])


func stamp_shot(vp: Vector2, tag: String) -> void:
	var img: Image = plate(vp)
	var rect: Rect2 = CFCivWarn.stamp_rect(vp)
	var sw: int = int(rect.size.x)
	var sh: int = int(rect.size.y)
	var stamp: Image = Image.create(sw, sh, false, Image.FORMAT_RGBA8)
	nine_slice(stamp, load_img(CFCivWarn.STAMP), Rect2i(0, 0, sw, sh), int(CFCivWarn.M_STAMP))
	var rot: Image = turned(stamp, CFCivWarn.STAMP_TURN_DEG)
	var at: Vector2i = Vector2i(int(rect.position.x + rect.size.x * 0.5) - rot.get_width() / 2, int(rect.position.y + rect.size.y * 0.5) - rot.get_height() / 2)
	img.blend_rect(rot, Rect2i(0, 0, rot.get_width(), rot.get_height()), at)
	img.save_png(OUT + "wire_%s_stamp.png" % tag)
	print("wrote ", OUT + "wire_%s_stamp.png" % tag)


func _init() -> void:
	for vp in [Vector2(1280, 720), Vector2(1080, 608)]:
		var tag: String = "%dx%d" % [int(vp.x), int(vp.y)]
		band_shot(vp, CFCivWarn.STATE_LOST, tag)
		band_shot(vp, CFCivWarn.STATE_LIMIT, tag)
		stamp_shot(vp, tag)
	quit(0)
