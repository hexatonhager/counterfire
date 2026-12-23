extends SceneTree
## Composes the end of mission card at 1280x720 and 1080x608 from the real
## art/cfendcard sheets and the real CFGameUI.debrief_layout() rects, so the
## room can see where the card lands before a pad run. Headless, so there is no
## text: this shows the card, the bands, the badge, the rule, the well and the
## two buttons only. Preview tool, not shipped code.

const DIR: String = "res://art/cfendcard/"
const OUT: String = "res://docs/art-previews/cfendcard/"


func nine_slice(dst: Image, src: Image, rect: Rect2i, m: int) -> void:
	var sw: int = src.get_width()
	var sh: int = src.get_height()
	var xs: Array = [0, m, sw - m, sw]
	var ys: Array = [0, m, sh - m, sh]
	var dx: Array = [rect.position.x, rect.position.x + m, rect.end.x - m, rect.end.x]
	var dy: Array = [rect.position.y, rect.position.y + m, rect.end.y - m, rect.end.y]
	for iy in range(3):
		for ix in range(3):
			var piece: Image = src.get_region(Rect2i(xs[ix], ys[iy], xs[ix + 1] - xs[ix], ys[iy + 1] - ys[iy]))
			var w: int = dx[ix + 1] - dx[ix]
			var h: int = dy[iy + 1] - dy[iy]
			if w <= 0 or h <= 0:
				continue
			if piece.get_width() != w or piece.get_height() != h:
				piece.resize(w, h, Image.INTERPOLATE_BILINEAR)
			dst.blit_rect(piece, Rect2i(0, 0, w, h), Vector2i(dx[ix], dy[iy]))


func load_img(name: String) -> Image:
	var img: Image = Image.new()
	img.load(DIR + name)
	return img


func layout(vp: Vector2) -> Dictionary:
	var compact: bool = vp.y < 640.0
	var pw: float = 480.0 if compact else 640.0
	var ph: float = pw * 0.625
	var pad: float = 14.0 if compact else 18.0
	var panel: Rect2 = Rect2((vp.x - pw) * 0.5, 34.0 if compact else 56.0, pw, ph)
	var bar_h: float = round(ph * 0.11)
	var title_y: float = panel.position.y + bar_h + (8.0 if compact else 10.0)
	var title_h: float = 22.0 if compact else 28.0
	var reason_y: float = title_y + title_h
	var reason_step: float = 15.0 if compact else 18.0
	var btn_h: float = 48.0 if compact else 54.0
	var btn_w: float = 168.0 if compact else 200.0
	var btn_y: float = panel.end.y + 10.0
	return {
		"pad": pad, "panel": panel, "bar_h": bar_h, "reason_y": reason_y,
		"reason_step": reason_step,
		"continue": Rect2(panel.end.x - btn_w, btn_y, btn_w, btn_h),
		"back": Rect2(panel.position.x, btn_y, btn_w, btn_h),
	}


func shot(vp: Vector2, won: bool, tag: String) -> void:
	var lay: Dictionary = layout(vp)
	var panel: Rect2 = lay["panel"]
	var w: int = int(vp.x)
	var h: int = int(vp.y)
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.02, 0.03, 0.045, 0.86))
	var pad: float = float(lay["pad"])
	var r: Rect2i = Rect2i(int(panel.position.x), int(panel.position.y), int(panel.size.x), int(panel.size.y))
	nine_slice(img, load_img("endcard_panel_9slice_384x384.png"), r, 40)
	var band: Rect2i = Rect2i(r.position.x + 12, r.position.y + 10, r.size.x - 24, int(lay["bar_h"]))
	nine_slice(img, load_img("endcard_band_win_9slice_640x96.png" if won else "endcard_band_fail_9slice_640x96.png"), band, 28)
	var badge: Image = load_img("endcard_badge_%s_64.png" % ("win" if won else "fail"))
	var bsz: int = mini(64, band.size.y - 8)
	badge.resize(bsz, bsz, Image.INTERPOLATE_BILINEAR)
	img.blend_rect(badge, Rect2i(0, 0, bsz, bsz), Vector2i(band.end.x - bsz - 10, band.position.y + (band.size.y - bsz) / 2))
	var rule: Image = load_img("endcard_rule_512x8.png")
	var rule_y: int = band.end.y + 6
	img.blit_rect(rule, Rect2i(0, 0, rule.get_width(), rule.get_height()), Vector2i(r.position.x + int(pad), rule_y))
	var step: float = float(lay["reason_step"])
	var well: Rect2i = Rect2i(r.position.x + int(pad) - 6, int(lay["reason_y"]) - 6, r.size.x - int(pad) * 2 + 12, int(step * 2.0) + 12)
	nine_slice(img, load_img("endcard_reason_9slice_512x112.png"), well, 20)
	for which in [["back", false], ["continue", true]]:
		var rect: Rect2 = lay[String(which[0])]
		var name: String = "endcard_button_9slice_256x72.png" if bool(which[1]) else "endcard_button_secondary_9slice_256x72.png"
		nine_slice(img, load_img(name), Rect2i(int(rect.position.x), int(rect.position.y), int(rect.size.x), int(rect.size.y)), 16)
	img.save_png(OUT + "wire_%s_%s.png" % [tag, "win" if won else "fail"])
	print("wrote ", OUT + "wire_%s_%s.png" % [tag, "win" if won else "fail"])


func _init() -> void:
	shot(Vector2(1280, 720), true, "1280x720")
	shot(Vector2(1280, 720), false, "1280x720")
	shot(Vector2(1080, 608), true, "1080x608")
	shot(Vector2(1080, 608), false, "1080x608")
	quit(0)
