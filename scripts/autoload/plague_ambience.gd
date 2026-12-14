extends Node
## Autoload singleton: low plague-dread ambience layered on top of the
## existing soundscape without touching AudioManager -- a near-inaudible
## infection drone that swells and quickens as the fever worsens, and
## sparse, deep funeral-bell tolls at night that come faster as the days
## pass. The bell reuses AudioManager's public play() API; the drone is
## synthesised here with MedievalMusic so the mix stays procedural like
## everything else in the game.

const MedievalMusic := preload("res://scripts/autoload/medieval_music.gd")
const RATE := 22050
const SILENT_DB := -80.0

var _drone: AudioStreamPlayer
## An extra, lower layer heard only in Almaliq ("secret"), the last and
## hardest level -- see `MedievalMusic._plague_drone_almaliq()`. It plays
## under `_drone` at all times but only ever leaves `SILENT_DB` when
## `LevelManager.current_level_id == "secret"`, so the fever-linked drone
## above is untouched and the other two levels never hear it.
var _drone_almaliq: AudioStreamPlayer
var _toll_timer: float = 25.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	var composer := MedievalMusic.new()
	var samples: PackedFloat32Array = composer.compose("drone_dread", RATE)
	_drone = AudioStreamPlayer.new()
	_drone.stream = _wav(samples)
	_drone.bus = "Master"
	_drone.volume_db = SILENT_DB
	add_child(_drone)
	_drone.play()

	var samples_almaliq: PackedFloat32Array = composer.compose("drone_dread_almaliq", RATE)
	_drone_almaliq = AudioStreamPlayer.new()
	_drone_almaliq.stream = _wav(samples_almaliq)
	_drone_almaliq.bus = "Master"
	_drone_almaliq.volume_db = SILENT_DB
	add_child(_drone_almaliq)
	_drone_almaliq.play()


func _process(delta: float) -> void:
	var active := GameManager.state == GameManager.State.PLAYING and get_viewport().get_camera_3d() != null
	if not active:
		_drone.volume_db = move_toward(_drone.volume_db, SILENT_DB, 20.0 * delta)
		_drone_almaliq.volume_db = move_toward(_drone_almaliq.volume_db, SILENT_DB, 20.0 * delta)
		return

	var fever := GameManager.get_fever()
	var target_db := lerpf(SILENT_DB, -16.0, smoothstep(0.15, 0.9, fever))
	_drone.volume_db = move_toward(_drone.volume_db, target_db, 6.0 * delta)
	_drone.pitch_scale = lerpf(0.85, 1.18, fever)

	var almaliq_target_db := SILENT_DB
	if LevelManager.current_level_id == "secret":
		almaliq_target_db = lerpf(SILENT_DB, -14.0, smoothstep(0.1, 0.85, fever))
	_drone_almaliq.volume_db = move_toward(_drone_almaliq.volume_db, almaliq_target_db, 6.0 * delta)
	_drone_almaliq.pitch_scale = lerpf(0.82, 1.1, fever)

	if not GameManager.is_night():
		return
	_toll_timer -= delta
	if _toll_timer <= 0.0:
		var day := maxf(float(GameManager.get_current_day()), 1.0)
		_toll_timer = _rng.randf_range(22.0, 50.0) / day
		AudioManager.play("bell", 0.72 + _rng.randf_range(-0.03, 0.03), -22.0 + 5.0 * fever)


func _wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32767.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.data = bytes
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = samples.size()
	return s
