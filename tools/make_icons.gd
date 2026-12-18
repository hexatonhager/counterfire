extends SceneTree
## Renders launcher icon PNGs from the original icon.svg.

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/icons"))
	var tex: Texture2D = load("res://icon.svg")
	if tex == null:
		print("ICON_FAIL: could not load icon.svg")
		quit(1)
		return
	var src: Image = tex.get_image()
	src.convert(Image.FORMAT_RGBA8)
	if src.get_width() != 512:
		src.resize(512, 512, Image.INTERPOLATE_LANCZOS)
	# Main launcher icon.
	var main: Image = src.duplicate()
	main.resize(192, 192, Image.INTERPOLATE_LANCZOS)
	main.save_png("res://assets/icons/icon_192.png")
	var big: Image = src.duplicate()
	big.resize(256, 256, Image.INTERPOLATE_LANCZOS)
	big.save_png("res://assets/icons/icon_256.png")
	# Adaptive foreground: icon scaled into the safe centre of a transparent 432 canvas.
	var fg: Image = Image.create(432, 432, false, Image.FORMAT_RGBA8)
	fg.fill(Color(0, 0, 0, 0))
	var scaled: Image = src.duplicate()
	scaled.resize(280, 280, Image.INTERPOLATE_LANCZOS)
	fg.blit_rect(scaled, Rect2i(0, 0, 280, 280), Vector2i(76, 76))
	fg.save_png("res://assets/icons/icon_foreground_432.png")
	# Adaptive background solid brand colour.
	var bg: Image = Image.create(432, 432, false, Image.FORMAT_RGBA8)
	bg.fill(Color("#0d161e"))
	bg.save_png("res://assets/icons/icon_background_432.png")
	print("ICONS_OK 192x192 256x256 432x432")
	quit(0)
