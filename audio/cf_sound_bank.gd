class_name CFSoundBank
extends Node
## Sound bank: the UI and radio players, the positional world pool and the
## player vehicle's engine hum. Audit item C3 moved this out of main.gd; the
## behaviour is the same and main.gd keeps thin wrappers with the old names.

const SOUND_NAMES: Array[String] = [
	"ui", "ui_confirm", "shot_rifle", "shot_smg", "shot_lmg", "shot_dmr", "rpg", "cannon",
	"ricochet", "ricochet2", "reload", "hit", "explosion", "collapse", "wounded", "wounded2",
	"radio", "radio_ack", "alert", "aid", "ammo", "mortar_fire", "incoming_whistle",
	"smoke_pop", "drone_buzz", "jet_pass",
]
const RADIO_SOUNDS: Array[String] = ["radio", "radio_ack", "alert"]

var unlocked: bool = true
var settings: CFGameSettings = CFGameSettings.new()
var world_view: Node = null

var _audio_streams: Dictionary = {}
var _audio_players: Array = []
var _audio_next: int = 0
var _pos_streams: Dictionary = {}
var _pos_players: Array = []
var _engine_player: AudioStreamPlayer2D = null
var _pos_next: int = 0
var _sound_last_ms: Dictionary = {}
var _sound_seq: int = 0

## Build the pools. `view` takes the positional and engine players so world
## positions pan and attenuate; `sink` takes the flat UI players.
func setup(view: Node, sink: Node, settings_in: CFGameSettings) -> void:
	settings = settings_in
	world_view = view
	_audio_streams.clear()
	_pos_streams.clear()
	_audio_players.clear()
	_pos_players.clear()
	for sname in SOUND_NAMES:
		var path: String = "res://assets/sounds/%s.wav" % sname
		if ResourceLoader.exists(path):
			var res: Resource = load(path)
			if res != null:
				_audio_streams[sname] = res
				_pos_streams[sname] = res
	# Non-positional players for UI and radio beeps.
	for i in range(10):
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.bus = "Master"
		sink.add_child(p)
		_audio_players.append(p)
	# Positional 2D players parented to the world view.
	for i in range(16):
		var p2: AudioStreamPlayer2D = AudioStreamPlayer2D.new()
		p2.bus = "Master"
		p2.max_distance = 950.0
		p2.attenuation = 1.35
		p2.panning_strength = 0.85
		p2.volume_db = 0.0
		view.add_child(p2)
		_pos_players.append(p2)
	# Looping engine hum for the player's vehicle, driven by gear and revs.
	var epath: String = "res://assets/sounds/engine_loop.wav"
	if ResourceLoader.exists(epath):
		var eres: Resource = load(epath)
		if eres is AudioStreamWAV:
			var eloop: AudioStreamWAV = (eres as AudioStreamWAV).duplicate()
			eloop.loop_mode = AudioStreamWAV.LOOP_FORWARD
			eloop.loop_begin = 0
			eloop.loop_end = int(eloop.get_length() * float(eloop.mix_rate))
			_engine_player = AudioStreamPlayer2D.new()
			_engine_player.bus = "Master"
			_engine_player.stream = eloop
			_engine_player.max_distance = 900.0
			_engine_player.attenuation = 1.2
			_engine_player.volume_db = -80.0
			view.add_child(_engine_player)

## Engine hum follows the player's vehicle. `in_battle` is the owner's screen.
func update_engine(world: SimWorld, in_battle: bool) -> void:
	if _engine_player == null:
		return
	var ready_audio: bool = unlocked and settings != null and settings.sound_enabled and settings.volume > 0.001 and in_battle and world != null and world.result == ""
	if not ready_audio or world == null:
		if _engine_player.playing:
			_engine_player.stop()
		return
	var pv: CFVehicle = null
	for v in world.vehicles:
		if v.alive and v.team == CF.Team.US and v.unit_id == CF.UNIT_WARHORSE:
			pv = v
			break
	if pv == null:
		for v in world.vehicles:
			if v.alive and v.team == CF.Team.US:
				pv = v
				break
	if pv == null or pv.module_dead("engine"):
		if _engine_player.playing:
			_engine_player.stop()
		return
	if not _engine_player.playing:
		_engine_player.play()
	_engine_player.position = pv.pos
	var rev: float = clampf(pv.rpm, 0.0, 1.0)
	var gear_boost: float = 0.06 * float(maxi(1, pv.gear)) if pv.gear > 0 else 0.0
	_engine_player.pitch_scale = clampf(0.62 + rev * 0.72 + gear_boost, 0.55, 1.75)
	var vol: float = -24.0 + rev * 11.0 + (4.0 if pv.speed > 3.0 or pv.pivoting else 0.0)
	_engine_player.volume_db = master_db(vol)

func sound_gap_ms(sname: String) -> int:
	match sname:
		"shot_smg": return 42
		"shot_rifle": return 36
		"shot_lmg": return 52
		"shot_dmr": return 70
		"rpg", "cannon": return 120
		"ricochet", "ricochet2": return 70
		"reload": return 180
		"wounded", "wounded2": return 240
		"radio", "radio_ack": return 260
		"aid", "ammo": return 180
		"hit": return 50
		"explosion": return 90
		"collapse": return 160
		"alert": return 400
		"ui", "ui_confirm": return 35
		"mortar_fire": return 160
		"incoming_whistle": return 160
		"smoke_pop": return 140
		"drone_buzz": return 2600
		"jet_pass": return 2500
	return 30

func pitch_jitter() -> float:
	_sound_seq += 1
	var so: float = sin(float(_sound_seq) * 12.9898) * 43758.5453
	so = so - floor(so)
	return (so - 0.5) * 0.14

func volume_ok(sname: String) -> bool:
	if not unlocked:
		return false
	if RADIO_SOUNDS.has(sname):
		if not settings.radio_enabled:
			return false
	elif not settings.sound_enabled:
		return false
	if settings.volume <= 0.001:
		return false
	if not _audio_streams.has(sname):
		return false
	var now: int = Time.get_ticks_msec()
	var gap: int = sound_gap_ms(sname)
	if _sound_last_ms.has(sname) and now - int(_sound_last_ms[sname]) < gap:
		return false
	_sound_last_ms[sname] = now
	return true

func master_db(extra_db: float) -> float:
	return extra_db + (settings.volume_db() if settings != null else 0.0)

## Positional world sound (gunfire, ricochets, reloads, cries, effects).
func play_world(sname: String, world_pos: Vector2, volume_db: float = 0.0, jitter: float = 0.0) -> void:
	if not volume_ok(sname):
		return
	if _pos_players.is_empty():
		return
	var player: AudioStreamPlayer2D = _pos_players[_pos_next]
	_pos_next = (_pos_next + 1) % _pos_players.size()
	player.stream = _pos_streams[sname]
	player.position = world_pos
	player.volume_db = master_db(volume_db - 4.0)
	player.pitch_scale = clampf(1.0 + pitch_jitter() + jitter, 0.8, 1.25)
	player.play()

func play_ui(sname: String = "ui", volume_db: float = 0.0, jitter: float = 0.0) -> void:
	if not volume_ok(sname):
		return
	if _audio_players.is_empty():
		return
	var player: AudioStreamPlayer = _audio_players[_audio_next]
	_audio_next = (_audio_next + 1) % _audio_players.size()
	player.stream = _audio_streams[sname]
	player.volume_db = master_db(volume_db)
	if sname == "ui" or sname == "ui_confirm":
		player.pitch_scale = 1.0 + pitch_jitter() * 0.4
	else:
		player.pitch_scale = clampf(1.0 + pitch_jitter() + jitter, 0.8, 1.25)
	player.play()

## Non-positional radio beeps and contact alerts, controlled by the radio toggle.
func play_radio(sname: String, volume_db: float = 0.0) -> void:
	if not RADIO_SOUNDS.has(sname):
		return
	play_ui(sname, volume_db)
