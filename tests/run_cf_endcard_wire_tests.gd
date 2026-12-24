extends SceneTree
## The end of mission card wire-up: every sheet the card draws loads, the band
## and the badge pick the right state, and the screen still keeps its old plate
## and its old vector buttons as the fallback path.

var checks: int = 0
var failures: int = 0


func check(ok: bool, what: String) -> void:
	checks += 1
	if ok:
		print("PASS  ", what)
	else:
		failures += 1
		print("FAIL  ", what)


func _init() -> void:
	check(CFEndcard.texture(CFEndcard.PANEL) != null, "the panel sheet loads")
	check(CFEndcard.texture(CFEndcard.BAND_WIN) != null, "the win band loads")
	check(CFEndcard.texture(CFEndcard.BAND_FAIL) != null, "the fail band loads")
	check(CFEndcard.texture(CFEndcard.RULE) != null, "the rule loads")
	check(CFEndcard.texture(CFEndcard.REASON) != null, "the reason well loads")
	check(CFEndcard.texture(CFEndcard.PAY) != null, "the pay row loads")
	check(CFEndcard.texture(CFEndcard.BTN) != null and CFEndcard.texture(CFEndcard.BTN_HOVER) != null, "the primary button and its hover sheet load")
	check(CFEndcard.texture(CFEndcard.BTN2) != null and CFEndcard.texture(CFEndcard.BTN2_HOVER) != null, "the secondary button and its hover sheet load")
	for size in [128, 96, 64]:
		check(CFEndcard.texture(CFEndcard.badge_name(true, "win", size)) != null, "the win mark loads at %d" % size)
		check(CFEndcard.texture(CFEndcard.badge_name(false, "loss", size)) != null, "the fail mark loads at %d" % size)
	check(CFEndcard.band_name(true, "win") == CFEndcard.BAND_WIN, "a win takes the win band")
	check(CFEndcard.band_name(false, "loss") == CFEndcard.BAND_FAIL, "a loss takes the fail band")
	check(CFEndcard.band_name(true, "civ_fail") == CFEndcard.BAND_FAIL, "a civilian fail takes the fail band even with a win flag")
	check(CFEndcard.band_name(false, "civ_fail") == CFEndcard.BAND_FAIL, "a civilian fail takes the fail band")
	check(CFEndcard.badge_name(true, "win", 64).ends_with("_win_64.png"), "the win mark is the win one")
	check(CFEndcard.badge_name(true, "civ_fail", 64).ends_with("_fail_64.png"), "a civilian fail takes the fail mark")
	check(CFEndcard.reason_inset(true) == 24.0, "the reason line clears the well bar when the card is on")
	check(CFEndcard.reason_inset(false) == 0.0, "the old plate keeps the reason line where it was")
	check(CFEndcard.M_PANEL == 40.0 and CFEndcard.M_BAND == 28.0 and CFEndcard.M_REASON == 20.0 and CFEndcard.M_BTN == 16.0, "the 9-slice borders match the art set")
	check(CFEndcard.use_art, "the card is on by default")
	check(CFEndcard.art_buttons, "the button sheets are on by default")
	var sb: StyleBoxTexture = CFEndcard.nine(CFEndcard.PANEL, CFEndcard.M_PANEL)
	check(sb != null and sb.texture_margin_left == 40.0, "the panel cuts at its 40 px border")
	var ui_src: String = CFUiSource.text()
	check(ui_src.contains("CFEndcard.draw_card(v, panel, lay, won, state)"), "the debrief screen draws the card")
	check(ui_src.contains("CFArtHooks.load_debrief_art(frame_name)"), "the old frame stays as the fallback")
	check(ui_src.contains("_draw_menu_button(v, lay[\"back\"]") or ui_src.contains("_draw_menu_button(lay[\"back\"]"), "the old vector buttons stay as the fallback")
	check(ui_src.contains("CFEndcard.draw_buttons(v, lay, v.get_local_mouse_position())"), "the sheet buttons take hover from the pointer")
	check(ui_src.contains("_hit(lay[\"back\"], \"debrief_back\")"), "BACK keeps its hit box on the card path")
	check(ui_src.contains("_hit(lay[\"continue\"], \"debrief_continue\")"), "CONTINUE keeps its hit box on the card path")
	var doc: String = FileAccess.get_file_as_string("res://docs/cf-endcard-wire.md")
	check(doc.length() > 400, "the wire doc is on the branch")
	check(doc.contains("art_buttons"), "the doc names the button flag")
	check(doc.contains("pay"), "the doc says what the pay row does")
	print("CHECKS: %d FAILURES: %d" % [checks, failures])
	quit(1 if failures > 0 else 0)
