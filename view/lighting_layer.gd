class_name CFLightingLayer
extends Control
## Screen-space lighting pass above the world and below the HUD.
## Soft directional light, animated grain, darkened edges and vignette.
## All textures come from the art layer (textures/vignette, textures/grain).

var anim_t: float = 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)

func refresh(viewport_size: Vector2, p_anim_t: float) -> void:
	anim_t = p_anim_t
	if size != viewport_size:
		size = viewport_size
		position = Vector2.ZERO
	queue_redraw()

func _draw() -> void:
	var w: float = maxf(1.0, size.x)
	var h: float = maxf(1.0, size.y)
	# Soft directional key light from the upper left. Very low alpha warm wash.
	draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w * 0.78, 0), Vector2(w * 0.48, h), Vector2(0, h)]), Color(1.0, 0.86, 0.62, 0.045))
	draw_colored_polygon(PackedVector2Array([Vector2(w * 0.10, 0), Vector2(w * 0.30, 0), Vector2(w * 0.06, h), Vector2(0, h)]), Color(1.0, 0.90, 0.70, 0.035))
	# Cooler shadow on the opposite side.
	draw_colored_polygon(PackedVector2Array([Vector2(w * 0.78, 0), Vector2(w, 0), Vector2(w, h), Vector2(w * 0.48, h)]), Color(0.03, 0.05, 0.08, 0.10))
	# Top and bottom frame darkening.
	for i in range(8):
		var t: float = float(i) / 8.0
		draw_rect(Rect2(0, 0, w, 6.0 + t * 1.0), Color(0.015, 0.02, 0.025, 0.05 * (1.0 - t) + 0.015))
		draw_rect(Rect2(0, h - 7.0 - t, w, 7.0), Color(0.015, 0.02, 0.025, 0.05 * (1.0 - t) + 0.015))
	# Tiled, animated film grain.
	var grain: Texture2D = CFArt.texture("textures", "grain")
	if grain != null:
		var ox: float = -fmod(anim_t * 19.0, 256.0)
		var oy: float = -fmod(anim_t * 11.0, 256.0)
		draw_set_transform(Vector2(ox, oy), 0.0, Vector2.ONE)
		draw_texture_rect(grain, Rect2(0, 0, w + 256.0, h + 256.0), true, Color(1, 1, 1, 0.50))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Edge vignette.
	var vig: Texture2D = CFArt.texture("textures", "vignette")
	if vig != null:
		draw_texture_rect(vig, Rect2(-2, -2, w + 4, h + 4), false, Color(1, 1, 1, 0.92))
	else:
		# Fallback: four dark edge gradients.
		for i in range(10):
			var a: float = 0.035 * float(10 - i) / 10.0
			var m: float = float(i) * 4.0
			draw_rect(Rect2(0, m, w, 4), Color(0.02, 0.025, 0.03, a))
			draw_rect(Rect2(0, h - m - 4, w, 4), Color(0.02, 0.025, 0.03, a))
			draw_rect(Rect2(m, 0, 4, h), Color(0.02, 0.025, 0.03, a))
			draw_rect(Rect2(w - m - 4, 0, 4, h), Color(0.02, 0.025, 0.03, a))
