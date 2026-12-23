extends SceneTree
## C3 suite, step 1: the sound bank that used to sit inside main.gd. The bank
## owns the players, the gap table and the radio rule; main.gd keeps wrappers
## with the old names, so every call site is unchanged.
## Run: godot --headless --path . -s res://tests/run_cf_c3_sound_bank_tests.gd

var passed: int = 0
var failed: int = 0
var failures: Array = []

func check(cond: bool, name: String, detail: String = "") -> void:
	if cond:
		passed += 1
		print("PASS  ", name)
	else:
		failed += 1
		failures.append(name)
		print("FAIL  ", name, ("  [" + detail + "]") if detail != "" else "")

func _initialize() -> void:
	print("=== Counterfire sound bank tests, C3 step 1 ===")
	var bank: CFSoundBank = CFSoundBank.new()
	var view: Node2D = Node2D.new()
	var sink: Node = Node.new()
	var st: CFGameSettings = CFGameSettings.new()
	bank.setup(view, sink, st)

	# The pools are built where they were before.
	check(bank._audio_players.size() == 10, "ten flat UI players", str(bank._audio_players.size()))
	check(bank._pos_players.size() == 16, "sixteen positional players", str(bank._pos_players.size()))
	var positional: bool = true
	for p in bank._pos_players:
		if not (p is AudioStreamPlayer2D) or p.max_distance != 950.0 or p.get_parent() != view:
			positional = false
	check(positional, "positional players are 2D, parented to the view, 950 px reach")
	var flat: bool = true
	for p in bank._audio_players:
		if not (p is AudioStreamPlayer) or p.get_parent() != sink:
			flat = false
	check(flat, "flat players are parented to the sink")

	# The sound table is the same and the radio rule holds.
	check(bank.sound_gap_ms("shot_rifle") == 36 and bank.sound_gap_ms("alert") == 400, "the gap table is the same")
	check(bank.sound_gap_ms("unknown_sound") == 30, "an unknown sound keeps the 30 ms default")
	check(CFSoundBank.RADIO_SOUNDS.size() == 3 and CFSoundBank.RADIO_SOUNDS.has("alert"), "the radio list is the same three")

	# Volume gating.
	st.sound_enabled = true
	st.radio_enabled = false
	st.volume = 0.8
	bank._audio_streams["ui"] = AudioStreamWAV.new()
	bank._audio_streams["alert"] = AudioStreamWAV.new()
	check(bank.volume_ok("ui"), "a sound plays with sound on")
	check(not bank.volume_ok("alert"), "a radio sound stays quiet with radio off")
	st.radio_enabled = true
	check(bank.volume_ok("alert"), "a radio sound plays with radio on")
	st.volume = 0.0
	check(not bank.volume_ok("ui"), "volume zero stays quiet")
	st.volume = 0.8
	bank.unlocked = false
	check(not bank.volume_ok("ui"), "a locked bank stays quiet")
	bank.unlocked = true

	# The gap stops a repeat and lets a later one through.
	bank._audio_streams["shot_rifle"] = AudioStreamWAV.new()
	bank._sound_last_ms.clear()
	check(bank.volume_ok("shot_rifle"), "a rifle shot goes on a clear gap table")
	check(not bank.volume_ok("shot_rifle"), "the next rifle shot in the same millisecond is dropped")

	# Playing a sound with no stream is a no-op, never a crash.
	bank.play_ui("no_such_sound")
	bank.play_world("no_such_sound", Vector2(10, 10))
	bank.play_radio("no_such_sound")
	check(true, "a missing stream is a quiet no-op")

	# main.gd keeps the names the game and the tests call.
	var main_txt: String = FileAccess.get_file_as_string("res://main.gd")
	for fname in ["func play_world_sound(", "func play_ui_sound(", "func play_radio_sound(", "func _setup_audio(", "func _update_engine_audio("]:
		check(main_txt.contains(fname), "main.gd still has " + fname.substr(5, fname.length() - 6))
	check(main_txt.contains("var sound: CFSoundBank = CFSoundBank.new()"), "main.gd owns one sound bank")
	check(not main_txt.contains("AudioStreamPlayer2D.new()"), "main.gd no longer makes its own players")
	check(not main_txt.contains("func _sound_gap_ms("), "the gap table lives in the bank")
	var lines: int = main_txt.split("\n").size()
	print("MAIN: ", lines, " lines")
	check(lines < 3780, "main.gd is under 3,780 lines after the cut", str(lines))

	bank.free()
	sink.free()
	view.free()
	print("=== RESULT: ", passed, " passed, ", failed, " failed ===")
	if failed > 0:
		print("FAILED: ", failures)
	quit(0 if failed == 0 else 1)
