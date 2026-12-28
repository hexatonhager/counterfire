class_name CFGameSettings
extends RefCounted
## Player settings. Sound and radio can be toggled separately; volume steps 0..100.
## Mission options: "Let AI command Alpha" is off by default (the player commands
## Alpha Squad); the mission tank is off by default (pure 6v6 infantry battle).
## "Destruction test" turns the tank on and places extra destructible houses so
## Phase 2 breaching, fires, collapse and tank ramming can be tried quickly.
## Saved with ConfigFile so the toggles survive an app restart.

const DEFAULT_PATH: String = "user://counterfire_settings.cfg"
## A save writes path + TMP_SUFFIX first, then renames it over path, and keeps
## the file it replaced as path + BAK_SUFFIX.
const TMP_SUFFIX: String = ".tmp"
const BAK_SUFFIX: String = ".bak"

## The file this settings object reads and writes. load_from() and save_to()
## take the path of the file in hand, so a test can use its own file.
var save_path: String = DEFAULT_PATH

var sound_enabled: bool = true
var radio_enabled: bool = true
var volume: float = 0.8
var us_ai_command: bool = false
var mission_tank: bool = false
var destruction_test: bool = false
var support_battle: bool = false
var ai_difficulty: int = 1
## Phase 4: mission ids completed by the player. Old settings files load with an empty list.
var completed_missions: Array[String] = []
## Phase 8: saved pre-match force loadouts, keyed by side + mode + battle size.
## Old settings files load with an empty dictionary and use the default loadouts.
var saved_loadouts: Dictionary = {}
## The last force taken into a battle on each map: squads, scopes and gear, and
## the points they spent. An old settings file has no entry and loads empty, so
## the picker opens on the default force.
var map_loadouts: Dictionary = {}
## Controller remap: action id to pad button (CFControls). An old settings file
## has no entry and loads with the default layout.
var pad_bindings: Dictionary = {}
## Keyboard remap: action id to KEY_* value (CFControls). An old settings file
## has no entry and loads with the default layout.
var key_bindings: Dictionary = {}

## Read the file in hand. If it is missing or bad, read the .bak copy the last
## save left behind. If that is bad too, go back to the defaults, so a broken
## file never leaves half old values in the game.
func load_from(path: String = "") -> void:
	if path != "":
		save_path = path
	if _read_file(save_path):
		return
	if _read_file(save_path + BAK_SUFFIX):
		return
	# Both files are bad: go back to the plain defaults, but keep the campaign
	# progress and the saved loadouts already in memory, so one broken file
	# cannot wipe what the player has done.
	reset_plain_defaults()

## Plain settings and the default controls, as a new game starts with them.
## Campaign progress and saved loadouts stay as they are.
func reset_plain_defaults() -> void:
	sound_enabled = true
	radio_enabled = true
	volume = 0.8
	us_ai_command = false
	mission_tank = false
	destruction_test = false
	support_battle = false
	ai_difficulty = 1
	pad_bindings = CFControls.defaults()
	key_bindings = CFControls.key_defaults()

## Plain settings, as a new game starts with them. This also clears the
## campaign progress and the saved loadouts.
func reset_to_defaults() -> void:
	reset_plain_defaults()
	completed_missions.clear()
	saved_loadouts.clear()
	map_loadouts.clear()

## Read one file into this object. False when the file is missing or bad.
func _read_file(path: String) -> bool:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(path) != OK:
		return false
	# ConfigFile accepts text with no sections at all, which is what a cut short
	# or overwritten file looks like. Treat that as bad so the .bak is used.
	if cfg.get_sections().is_empty():
		return false
	sound_enabled = bool(cfg.get_value("audio", "sound_enabled", sound_enabled))
	radio_enabled = bool(cfg.get_value("audio", "radio_enabled", radio_enabled))
	volume = clampf(float(cfg.get_value("audio", "volume", volume)), 0.0, 1.0)
	us_ai_command = bool(cfg.get_value("mission", "us_ai_command", us_ai_command))
	mission_tank = bool(cfg.get_value("mission", "mission_tank", mission_tank))
	destruction_test = bool(cfg.get_value("mission", "destruction_test", destruction_test))
	support_battle = bool(cfg.get_value("mission", "support_battle", support_battle))
	ai_difficulty = clampi(int(cfg.get_value("mission", "ai_difficulty", ai_difficulty)), 0, 2)
	completed_missions.clear()
	var raw_done: Variant = cfg.get_value("missions", "completed", [])
	if raw_done is Array:
		for mid in (raw_done as Array):
			var s: String = String(mid)
			if s != "" and not completed_missions.has(s):
				completed_missions.append(s)
	saved_loadouts.clear()
	var raw_loadouts: Variant = cfg.get_value("loadouts", "saved", {})
	if raw_loadouts is Dictionary:
		for lk in (raw_loadouts as Dictionary).keys():
			var lv: Variant = (raw_loadouts as Dictionary)[lk]
			if lv is Array:
				var clean: Array = []
				for item in (lv as Array):
					clean.append(String(item))
				saved_loadouts[String(lk)] = clean
	pad_bindings = CFControls.clean(cfg.get_value("controls", "pad", {}))
	key_bindings = CFControls.clean_keys(cfg.get_value("controls", "keys", {}))
	map_loadouts.clear()
	var raw_maps: Variant = cfg.get_value("loadouts", "maps", {})
	if raw_maps is Dictionary:
		for mk in (raw_maps as Dictionary).keys():
			var mv: Variant = (raw_maps as Dictionary)[mk]
			if mv is Dictionary:
				map_loadouts[String(mk)] = _clean_map_loadout(mv)
	return true

## Write to a temp file, keep the last good file as .bak, then rename the temp
## into place. A crash or a kill leaves either the old file or the new one, never
## a half written file.
func save_to(path: String = "") -> bool:
	if path != "":
		save_path = path
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("audio", "sound_enabled", sound_enabled)
	cfg.set_value("audio", "radio_enabled", radio_enabled)
	cfg.set_value("audio", "volume", volume)
	cfg.set_value("mission", "us_ai_command", us_ai_command)
	cfg.set_value("mission", "mission_tank", mission_tank)
	cfg.set_value("mission", "destruction_test", destruction_test)
	cfg.set_value("mission", "support_battle", support_battle)
	cfg.set_value("mission", "ai_difficulty", ai_difficulty)
	cfg.set_value("missions", "completed", completed_missions)
	cfg.set_value("loadouts", "saved", saved_loadouts)
	cfg.set_value("loadouts", "maps", map_loadouts)
	cfg.set_value("controls", "pad", pad_bindings)
	cfg.set_value("controls", "keys", key_bindings)
	var tmp_path: String = save_path + TMP_SUFFIX
	var bak_path: String = save_path + BAK_SUFFIX
	var tmp_abs: String = _abs(tmp_path)
	var real_abs: String = _abs(save_path)
	var bak_abs: String = _abs(bak_path)
	# A temp file from an earlier killed save is no use to anyone.
	if FileAccess.file_exists(tmp_path):
		DirAccess.remove_absolute(tmp_abs)
	if cfg.save(tmp_path) != OK:
		return false
	if FileAccess.file_exists(save_path):
		if FileAccess.file_exists(bak_path):
			DirAccess.remove_absolute(bak_abs)
		DirAccess.rename_absolute(real_abs, bak_abs)
	if DirAccess.rename_absolute(tmp_abs, real_abs) != OK:
		# Put the player's old file back rather than lose it.
		if FileAccess.file_exists(bak_path) and not FileAccess.file_exists(save_path):
			DirAccess.rename_absolute(bak_abs, real_abs)
		return false
	return true

## Absolute path for the file system calls. user:// and res:// both work.
static func _abs(path: String) -> String:
	return ProjectSettings.globalize_path(path)

## One map's stored force, read from the file as plain strings and numbers, so a
## hand edited or older file can never put a bad value in the picker.
func _clean_map_loadout(raw: Dictionary) -> Dictionary:
	var choices: Array = []
	var raw_choices: Variant = raw.get("choices", [])
	if raw_choices is Array:
		for id in (raw_choices as Array):
			choices.append(String(id))
	var attachments: Array = []
	var raw_att: Variant = raw.get("attachments", [])
	if raw_att is Array:
		for row in (raw_att as Array):
			var clean: Dictionary = {}
			if row is Dictionary:
				for slot in (row as Dictionary).keys():
					clean[String(slot)] = String((row as Dictionary)[slot])
			attachments.append(clean)
	return {"choices": choices, "attachments": attachments, "spend": int(raw.get("spend", 0)), "key": String(raw.get("key", ""))}

func tank_enabled() -> bool:
	return mission_tank or destruction_test or support_battle

func cycle_difficulty() -> void:
	ai_difficulty = (ai_difficulty + 1) % 3

func toggle_sound() -> void:
	sound_enabled = not sound_enabled

func toggle_radio() -> void:
	radio_enabled = not radio_enabled

func change_volume(delta: float) -> void:
	volume = clampf(snappedf(volume + delta, 0.05), 0.0, 1.0)

func volume_db() -> float:
	if volume <= 0.001:
		return -80.0
	return linear_to_db(volume)

func is_mission_done(id: String) -> bool:
	return completed_missions.has(id)

func mark_mission_done(id: String) -> void:
	if id != "" and not completed_missions.has(id):
		completed_missions.append(id)

func reset_loadouts() -> void:
	saved_loadouts.clear()
	map_loadouts.clear()
