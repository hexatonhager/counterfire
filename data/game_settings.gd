class_name CFGameSettings
extends RefCounted
## Player settings. Sound and radio can be toggled separately; volume steps 0..100.
## Mission options: "Let AI command Alpha" is off by default (the player commands
## Alpha Squad); the mission tank is off by default (pure 6v6 infantry battle).
## "Destruction test" turns the tank on and places extra destructible houses so
## Phase 2 breaching, fires, collapse and tank ramming can be tried quickly.
## Saved with ConfigFile so the toggles survive an app restart.

const DEFAULT_PATH: String = "user://counterfire_settings.cfg"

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

func load_from(path: String = DEFAULT_PATH) -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(path) != OK:
		return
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

func save_to(path: String = DEFAULT_PATH) -> bool:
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
	return cfg.save(path) == OK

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
