extends SceneTree
## The civilian warning wire-up: every sheet the band and the stamp draw loads,
## the state picks the right band and mark, the band and the stamp stay inside
## the play area at both layouts, and the screen keeps its old alert path as the
## fallback. The previews at both layouts are on the branch too.

var checks: int = 0
var failures: int = 0


# The split draw files pass the CFGameUI node as their first argument, so a
# set call can read self, v or ui there. Same call, same node.
func _warn_call(src: String, name: String, rest: String) -> bool:
	for recv in ["self, ", "v, ", "ui, "]:
		if src.contains("CFCivWarn." + name + "(" + recv + rest):
			return true
	return false

func check(ok: bool, what: String) -> void:
	checks += 1
	if ok:
		print("PASS  ", what)
	else:
		failures += 1
		print("FAIL  ", what)


func _init() -> void:
	check(CFCivWarn.texture(CFCivWarn.BAND_LOST) != null, "the lost band loads")
	check(CFCivWarn.texture(CFCivWarn.BAND_LIMIT) != null, "the limit band loads")
	check(CFCivWarn.texture(CFCivWarn.STAMP) != null, "the failure stamp loads")
	check(CFCivWarn.texture(CFCivWarn.HATCH) != null, "the danger hatch loads")
	check(CFCivWarn.texture(CFCivWarn.RULE) != null, "the rule loads")
	for size in [64, 96, 128]:
		check(CFCivWarn.texture(CFCivWarn.mark_name(CFCivWarn.STATE_LOST, size)) != null, "the lost mark loads at %d" % size)
		check(CFCivWarn.texture(CFCivWarn.mark_name(CFCivWarn.STATE_LIMIT, size)) != null, "the limit mark loads at %d" % size)
	check(CFCivWarn.band_name(CFCivWarn.STATE_LOST) == CFCivWarn.BAND_LOST, "the lost state takes the lost band")
	check(CFCivWarn.band_name(CFCivWarn.STATE_LIMIT) == CFCivWarn.BAND_LIMIT, "the limit state takes the limit band")
	check(CFCivWarn.mark_name(CFCivWarn.STATE_LOST, 64).ends_with("_lost_64.png"), "the lost state takes the lost mark")
	check(CFCivWarn.mark_name(CFCivWarn.STATE_LIMIT, 64).ends_with("_limit_64.png"), "the limit state takes the limit mark")
	check(CFCivWarn.mark_name(CFCivWarn.STATE_LOST, 32).ends_with("_lost_64.png"), "a size the set does not carry falls back to 64")
	# States.
	check(CFCivWarn.band_state(0, 0, 3, 0.0) == CFCivWarn.STATE_OFF, "a battle with no civilians shows no band")
	check(CFCivWarn.band_state(6, 1, 3, 2.0) == CFCivWarn.STATE_LOST, "a lost civilian starts the lost band")
	check(CFCivWarn.band_state(6, 1, 3, 0.0) == CFCivWarn.STATE_OFF, "the lost band ends when the hold ends")
	check(CFCivWarn.band_state(6, 2, 3, 0.0) == CFCivWarn.STATE_LIMIT, "one loss below the limit holds the limit band")
	check(CFCivWarn.band_state(6, 2, 3, 1.5) == CFCivWarn.STATE_LOST, "a fresh loss wins over the limit band")
	check(CFCivWarn.band_state(6, 3, 3, 2.0, true) == CFCivWarn.STATE_OFF, "a passed limit hands over to the plate and the stamp")
	check(CFCivWarn.band_state(6, 0, 0, 2.0) == CFCivWarn.STATE_LOST, "a mission with no limit still shows a lost band")
	check(CFCivWarn.band_state(6, 1, 0, 0.0) == CFCivWarn.STATE_OFF, "a mission with no limit has no limit band")
	check(CFCivWarn.HOLD_S == 4.0, "the lost band holds four seconds, the same as the chip")
	check(CFCivWarn.band_text(CFCivWarn.STATE_LOST, 2, 3).contains("2 OF 3"), "the lost band carries the count and the limit")
	check(CFCivWarn.band_text(CFCivWarn.STATE_LIMIT, 2, 3).contains("2 OF 3"), "the limit band carries the count and the limit")
	check(CFCivWarn.band_text(CFCivWarn.STATE_LIMIT, 2, 3) != CFCivWarn.band_text(CFCivWarn.STATE_LOST, 2, 3), "the two band states say different things")
	# Geometry.
	check(CFCivWarn.mark_px(1.0) == 32.0, "the mark is 32 at 1280x720")
	check(CFCivWarn.mark_px(1.3) == 40.0, "the mark is 40 at 1080x608 font 1.3")
	check(CFCivWarn.M_BAND == 24.0 and CFCivWarn.M_STAMP == 32.0, "the 9-slice borders match the art set")
	var big: Rect2 = CFCivWarn.band_rect(Vector2(1280, 720), 50.0)
	var small: Rect2 = CFCivWarn.band_rect(Vector2(1080, 608), 86.0)
	check(big.size.x == 640.0 and big.size.y == 72.0, "the band is 640 by 72 at 1280x720")
	check(big.position.x == 24.0, "the band sits 24 px from the left edge")
	check(big.position.y >= 104.0 and small.position.y >= 104.0, "the band clears the banner strip at both layouts")
	check(big.end.y <= 720.0 and small.end.y <= 608.0, "the band stays inside the play area")
	check(big.size.x <= 1280.0 - 48.0 and small.size.x <= 1080.0 - 48.0, "the band never runs past the right edge")
	check(CFCivWarn.text_x(big, 1.0) >= big.position.x + CFCivWarn.MARK_INSET + 32.0 + CFCivWarn.TEXT_GAP, "the words clear the band mark")
	check(CFCivWarn.text_x(big, 1.3) > CFCivWarn.text_x(big, 1.0), "the words start further in at font 1.3")
	var st_big: Rect2 = CFCivWarn.stamp_rect(Vector2(1280, 720))
	var st_small: Rect2 = CFCivWarn.stamp_rect(Vector2(1080, 608))
	check(st_big.size.x == 512.0 and st_big.size.y == 160.0, "the stamp is 512 by 160 at 1280x720")
	check(absf(st_big.get_center().x - 640.0) < 1.0, "the stamp sits in the middle of the play area")
	check(st_big.position.x >= 0.0 and st_big.end.x <= 1280.0, "the stamp stays inside 1280x720")
	check(st_small.position.x >= 0.0 and st_small.end.x <= 1080.0, "the stamp stays inside 1080x608")
	check(st_big.position.y > 0.0 and st_big.end.y < 720.0, "the stamp leaves the map edge clear")
	check(CFCivWarn.STAMP_TURN_DEG >= 3.0 and CFCivWarn.STAMP_TURN_DEG <= 5.0, "the stamp turns 3 to 5 degrees")
	check(CFCivWarn.STAMP_INSET >= 40.0, "the stamp word keeps its 40 px inset")
	# The word inside the stamp.
	check(CFCivWarn.stamp_word() == "FAILED", "the stamp takes the fail word of the game's own title")
	CFCivWarn.word_override = "DENIED"
	check(CFCivWarn.stamp_word() == "DENIED", "a mission can put its own word in the stamp")
	CFCivWarn.word_override = ""
	check(CFCivWarn.stamp_word() != "", "the stamp always has a word")
	# Switches and the screen.
	check(CFCivWarn.use_art, "both band states are on by default")
	check(CFCivWarn.art_stamp, "the stamp is on by default")
	var sb: StyleBoxTexture = CFCivWarn.nine(CFCivWarn.BAND_LOST, CFCivWarn.M_BAND)
	check(sb != null and sb.texture_margin_left == 24.0, "the band cuts at its 24 px border")
	var stamp_box: StyleBoxTexture = CFCivWarn.nine(CFCivWarn.STAMP, CFCivWarn.M_STAMP)
	check(stamp_box != null and stamp_box.texture_margin_left == 32.0, "the stamp cuts at its 32 px border")
	var ui_src: String = CFUiSource.text()
	check(ui_src.contains("_draw_civ_warn(self, Vector2(w, h))") or ui_src.contains("_draw_civ_warn(v, Vector2(w, h))") or ui_src.contains("_draw_civ_warn(Vector2(w, h))"), "the battle screen draws the band")
	check(_warn_call(ui_src, "draw_band", "vp, state, bar_h"), "the band comes from the set")
	check(_warn_call(ui_src, "draw_hatch", "Rect2(0, bar_h, vp.x, vp.y - bar_h)"), "the hatch covers the play area while the limit holds")
	check(_warn_call(ui_src, "draw_stamp", "Vector2(w, h), CFCivWarn.stamp_word()"), "the stamp presses over the map")
	check(ui_src.contains("CFArtHooks.draw_fail_plate"), "the old fail plate stays as the fallback")
	check(ui_src.contains("civ_hud.lost_left"), "the band reads the chip's own lost hold, so the two alerts match")
	# Previews on both layouts.
	for tag in ["1280x720", "1080x608"]:
		for state in ["lost", "limit", "stamp"]:
			var path: String = "res://docs/art-previews/cfcivwarn/wire_%s_%s.png" % [tag, state]
			check(FileAccess.file_exists(path), "the wire preview is on the branch: wire_%s_%s.png" % [tag, state])
	# The wire doc.
	var doc: String = FileAccess.get_file_as_string("res://docs/cf-civwarn-wire.md")
	check(doc.length() > 600, "the wire doc is on the branch")
	check(doc.contains("CFCivWarn.use_art"), "the doc names the band flag")
	check(doc.contains("CFCivWarn.art_stamp"), "the doc names the stamp flag")
	check(doc.to_lower().contains("pad"), "the doc says a pad run is the proof")
	print("CHECKS: %d FAILURES: %d" % [checks, failures])
	quit(1 if failures > 0 else 0)
