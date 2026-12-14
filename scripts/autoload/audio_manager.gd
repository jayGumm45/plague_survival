extends Node
## Autoload singleton: every sound in the game. Each sound is synthesised in
## code as a placeholder, but a file at res://audio/<name>.ogg|wav|mp3 is
## used instead if one exists -- so real audio can be dropped in one file at
## a time with no code changes.
##
## Also runs the ambience (wind, birds, tavern chatter, dawn/dusk bells) and
## the player's cough, and muffles the outdoors as the fever worsens.

signal coughed

const RATE := 22050
const AMBIENT_BUS := "Ambient"
const TAVERN_POS := Vector3(-30, 1, -8)
const TAVERN_RANGE := 18.0
const MUSIC_TRACKS: Array[String] = ["music_day", "music_night", "music_dread", "music_night_almaliq", "music_dread_almaliq"]
const MUSIC_DB := -7.0
const STEP_DB: Dictionary = {"stone": -13.0, "wood": -11.0, "cobble": -13.0, "dirt": -14.0, "grass": -17.0}
const MedievalMusic := preload("res://scripts/autoload/medieval_music.gd")

var _streams: Dictionary = {}
var _voices: Array[AudioStreamPlayer] = []
var _next_voice: int = 0
## Dialogue blips get a voice of their own, so a fast stream of them never
## cuts off a bell or a fanfare.
var _speech: AudioStreamPlayer
var _feet: AudioStreamPlayer
var _music: Dictionary = {}
## N toggles the music.
var music_enabled: bool = true
var _wind: AudioStreamPlayer
var _murmur: AudioStreamPlayer
var _heart: AudioStreamPlayer
## The level-select theme. Kept apart from the gameplay crossfade in
## `MUSIC_TRACKS`/`_update_music()` -- it has nothing to do with the day/
## night/camera state that drives that logic -- and just fades in or out on
## request from `play_menu_music()`/`stop_menu_music()`.
var _menu_music: AudioStreamPlayer
var _menu_music_wanted: bool = false
var _lowpass: AudioEffectLowPassFilter
var _rng := RandomNumberGenerator.new()
var _bird_timer: float = 6.0
var _cough_timer: float = 40.0


func _ready() -> void:
	_rng.randomize()
	AudioServer.add_bus()
	var bus := AudioServer.bus_count - 1
	AudioServer.set_bus_name(bus, AMBIENT_BUS)
	AudioServer.set_bus_send(bus, "Master")
	_lowpass = AudioEffectLowPassFilter.new()
	_lowpass.cutoff_hz = 16000.0
	AudioServer.add_bus_effect(bus, _lowpass)

	_build_streams()
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_voices.append(p)
	_speech = AudioStreamPlayer.new()
	add_child(_speech)
	_feet = AudioStreamPlayer.new()
	add_child(_feet)
	for track in MUSIC_TRACKS:
		_music[track] = _make_loop(track, "Master")
	_wind = _make_loop("wind", AMBIENT_BUS)
	_murmur = _make_loop("murmur", AMBIENT_BUS)
	_heart = _make_loop("heartbeat", "Master")
	_menu_music = _make_loop("music_menu", "Master")
	_wind.play()
	_murmur.play()
	GameManager.period_changed.connect(_on_period_changed)


func _make_loop(sound: String, bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = _streams[sound]
	p.bus = bus
	p.volume_db = -60.0
	add_child(p)
	return p


func play(sound: String, pitch: float = 1.0, volume_db: float = 0.0, bus: String = "Master") -> void:
	if not _streams.has(sound):
		push_warning("AudioManager: unknown sound '%s'" % sound)
		return
	var p := _speech
	if sound != "blip":
		p = _voices[_next_voice]
		_next_voice = (_next_voice + 1) % _voices.size()
	p.stream = _streams[sound]
	p.pitch_scale = pitch
	p.volume_db = volume_db
	p.bus = bus
	p.play()


func step(surface: String, extra_db: float = 0.0) -> void:
	_feet.stream = _streams.get("step_" + surface, _streams["step_dirt"])
	_feet.pitch_scale = _rng.randf_range(0.86, 1.14)
	_feet.volume_db = STEP_DB.get(surface, -14.0) + extra_db + _rng.randf_range(-2.0, 1.0)
	_feet.play()


## The tune that suits the hour: dread on the last day, a hush after dark
## (and over the opening story), the lute by daylight. "" for silence.
## Almaliq ("secret"), the last and hardest level, gets its own darker night
## and dread variants in place of the shared ones -- see
## `MedievalMusic._night_almaliq()`/`_dread_almaliq()` -- so it never sounds
## identical to the other two levels' climactic hours. The other two levels'
## resolved track names are unchanged by this check.
func wanted_track() -> String:
	if get_viewport().get_camera_3d() == null or GameManager.state != GameManager.State.PLAYING:
		return ""
	var almaliq := LevelManager.current_level_id == "secret"
	if GameManager.get_current_day() >= GameManager.TOTAL_DAYS:
		return "music_dread_almaliq" if almaliq else "music_dread"
	if UIManager.intro_screen.visible or GameManager.is_night():
		return "music_night_almaliq" if almaliq else "music_night"
	return "music_day"


## Start/stop the level-select theme. It fades in and out rather than
## cutting, same as the gameplay tracks, so call `stop_menu_music()` as soon
## as a level is chosen -- see `LevelSelectScreen._on_level_chosen()`.
func play_menu_music() -> void:
	_menu_music_wanted = true


func stop_menu_music() -> void:
	_menu_music_wanted = false


func _update_menu_music(delta: float) -> void:
	var target := MUSIC_DB if (_menu_music_wanted and music_enabled) else -60.0
	_menu_music.volume_db = move_toward(_menu_music.volume_db, target, (50.0 if target < _menu_music.volume_db else 24.0) * delta)
	if _menu_music.volume_db > -59.0 and not _menu_music.playing:
		_menu_music.play()
	elif _menu_music.volume_db <= -59.0 and _menu_music.playing:
		_menu_music.stop()


func _update_music(delta: float) -> void:
	var want := wanted_track()
	var level := MUSIC_DB
	if UIManager.dialogue_panel.visible:
		level -= 6.0
	# An accusation belongs to the heartbeat and the silence.
	if _heart.playing or UIManager.dialogue_panel.is_awaiting_verdict() or not music_enabled:
		want = ""
	for track in MUSIC_TRACKS:
		var p: AudioStreamPlayer = _music[track]
		var target := level if track == want else -60.0
		p.volume_db = move_toward(p.volume_db, target, (50.0 if target < p.volume_db else 24.0) * delta)
		if p.volume_db > -59.0 and not p.playing:
			p.play()
		elif p.volume_db <= -59.0 and p.playing:
			p.stop()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and event.physical_keycode == KEY_N:
		music_enabled = not music_enabled
		UIManager.show_toast("Music on." if music_enabled else "Music off.  (N)")


func start_heartbeat(intensity: int) -> void:
	_heart.pitch_scale = 1.0 + 0.18 * intensity
	_heart.volume_db = -6.0 + 2.0 * intensity
	if not _heart.playing:
		_heart.play()


func stop_heartbeat() -> void:
	_heart.stop()


func _process(delta: float) -> void:
	_update_music(delta)
	_update_menu_music(delta)
	var camera := get_viewport().get_camera_3d()
	var playing := camera != null and GameManager.state == GameManager.State.PLAYING
	var night := GameManager.is_night()
	var wind_db := -60.0
	var murmur_db := -60.0
	if playing:
		wind_db = -17.0 if night else -22.0
		var near := clampf(1.0 - camera.global_position.distance_to(TAVERN_POS) / TAVERN_RANGE, 0.0, 1.0)
		if near > 0.0:
			murmur_db = linear_to_db(near) - (12.0 if night else 18.0)
	_wind.volume_db = move_toward(_wind.volume_db, wind_db, 30.0 * delta)
	_murmur.volume_db = move_toward(_murmur.volume_db, murmur_db, 60.0 * delta)

	var fever := GameManager.get_fever()
	_lowpass.cutoff_hz = lerpf(16000.0, 1400.0, fever * fever)
	# No birds or coughing while the story, a rest or a verdict holds time.
	if not playing or GameManager.clock_paused:
		return

	_bird_timer -= delta
	if _bird_timer <= 0.0:
		_bird_timer = _rng.randf_range(9.0, 22.0)
		play("owl" if night else "crow", _rng.randf_range(0.9, 1.1), _rng.randf_range(-20.0, -12.0), AMBIENT_BUS)

	_cough_timer -= delta
	if _cough_timer <= 0.0:
		_cough_timer = _rng.randf_range(0.7, 1.3) * lerpf(75.0, 14.0, fever)
		play("cough", _rng.randf_range(0.9, 1.08), lerpf(-14.0, -5.0, fever))
		coughed.emit()


func _on_period_changed(_is_night: bool) -> void:
	play("bell", 1.0, -8.0)


## Back to a fresh run.
func reset() -> void:
	stop_heartbeat()
	_cough_timer = 40.0
	_bird_timer = 6.0


# ---------------------------------------------------------------------------
# Synthesis. Everything below only makes the placeholder sounds.
# ---------------------------------------------------------------------------

func _build_streams() -> void:
	var builders: Dictionary = {
		"blip": _synth_blip, "quill": _synth_quill, "stamp": _synth_stamp,
		"slam": _synth_slam, "heartbeat": _synth_heartbeat, "bell": _synth_bell,
		"fanfare": _synth_fanfare, "death_toll": _synth_death_toll, "cough": _synth_cough, "wind": _synth_wind,
		"murmur": _synth_murmur, "crow": _synth_crow, "owl": _synth_owl,
		"page": _synth_page,
	}
	for sound in builders:
		var file := _load_file(sound)
		_streams[sound] = file if file else builders[sound].call()
	for surface in STEP_DB:
		var step_name: String = "step_" + surface
		var file := _load_file(step_name)
		_streams[step_name] = file if file else _synth_step(surface)
	var composer := MedievalMusic.new()
	for track in MUSIC_TRACKS:
		var file := _load_file(track)
		if file and "loop" in file:
			file.loop = true
		_streams[track] = file if file else _wav(composer.compose(track, RATE), true)
	# The level-select theme: composed the same way, but not part of
	# MUSIC_TRACKS -- see `_menu_music`/`play_menu_music()`.
	var menu_file := _load_file("music_menu")
	if menu_file and "loop" in menu_file:
		menu_file.loop = true
	_streams["music_menu"] = menu_file if menu_file else _wav(composer.compose("music_menu", RATE), true)


func _load_file(sound: String) -> AudioStream:
	for ext in ["ogg", "wav", "mp3"]:
		var path := "res://audio/%s.%s" % [sound, ext]
		if ResourceLoader.exists(path):
			return load(path)
	return null


func _buffer(seconds: float) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(seconds * RATE))
	return b


func _wav(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32767.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.data = bytes
	if loop:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = samples.size()
	return s


## Adds a decaying tone, optionally gliding from `freq` to `end_freq`.
func _tone(b: PackedFloat32Array, start: float, length: float, freq: float, amp: float, decay: float, end_freq: float = -1.0, attack: float = 0.005) -> void:
	var first := int(start * RATE)
	var count := mini(int(length * RATE), b.size() - first)
	var phase := 0.0
	for i in count:
		var t := float(i) / RATE
		var f := freq if end_freq < 0.0 else lerpf(freq, end_freq, t / length)
		phase += TAU * f / RATE
		var env := minf(t / attack, 1.0) * exp(-t * decay) * minf((length - t) / 0.01, 1.0)
		b[first + i] += sin(phase) * amp * env


## Adds a burst of low-passed noise. `smooth` 0..1: higher is duller.
func _noise(b: PackedFloat32Array, start: float, length: float, amp: float, decay: float, smooth: float, attack: float = 0.003) -> void:
	var first := int(start * RATE)
	var count := mini(int(length * RATE), b.size() - first)
	var last := 0.0
	var gain := 1.0 + smooth * 3.0
	for i in count:
		var t := float(i) / RATE
		last = lerpf(_rng.randf_range(-1.0, 1.0), last, smooth)
		var env := minf(t / attack, 1.0) * exp(-t * decay) * minf((length - t) / 0.01, 1.0)
		b[first + i] += last * amp * gain * env


## Blends the tail back into the head so a loop has no click.
func _seamless(b: PackedFloat32Array, fade: float) -> PackedFloat32Array:
	var n := int(fade * RATE)
	var out := b.slice(0, b.size() - n)
	for i in n:
		var k := float(i) / n
		out[i] = b[i] * k + b[b.size() - n + i] * (1.0 - k)
	return out


func _synth_blip() -> AudioStreamWAV:
	var b := _buffer(0.06)
	_tone(b, 0.0, 0.06, 220.0, 0.22, 40.0)
	_tone(b, 0.0, 0.06, 440.0, 0.08, 55.0)
	return _wav(b)


func _synth_quill() -> AudioStreamWAV:
	var b := _buffer(0.5)
	for i in 6:
		_noise(b, i * 0.075, 0.06, 0.12, 30.0, 0.15, 0.015)
	return _wav(b)


## A footfall: a scuff of noise over a low knock, shaped per surface.
func _synth_step(surface: String) -> AudioStreamWAV:
	var b := _buffer(0.22)
	match surface:
		"stone":
			_noise(b, 0.0, 0.05, 0.45, 80.0, 0.25)
			_tone(b, 0.0, 0.09, 190.0, 0.3, 50.0, 120.0)
			_noise(b, 0.03, 0.18, 0.05, 20.0, 0.5)
		"wood":
			_tone(b, 0.0, 0.16, 125.0, 0.55, 30.0, 85.0)
			_tone(b, 0.0, 0.1, 270.0, 0.15, 45.0)
			_noise(b, 0.0, 0.04, 0.2, 90.0, 0.5)
		"cobble":
			_noise(b, 0.0, 0.06, 0.4, 60.0, 0.45)
			_noise(b, 0.035, 0.05, 0.25, 70.0, 0.2)
			_tone(b, 0.0, 0.08, 150.0, 0.25, 50.0, 90.0)
		"dirt":
			_noise(b, 0.0, 0.16, 0.3, 28.0, 0.78, 0.008)
			_tone(b, 0.0, 0.1, 85.0, 0.35, 40.0, 60.0)
		_:
			_noise(b, 0.0, 0.2, 0.22, 20.0, 0.55, 0.035)
			_noise(b, 0.05, 0.14, 0.12, 26.0, 0.2, 0.02)
	return _wav(b)


func _synth_page() -> AudioStreamWAV:
	var b := _buffer(0.35)
	_noise(b, 0.0, 0.22, 0.1, 9.0, 0.3, 0.09)
	_noise(b, 0.16, 0.16, 0.14, 24.0, 0.5, 0.02)
	return _wav(b)


func _synth_stamp() -> AudioStreamWAV:
	var b := _buffer(0.4)
	_tone(b, 0.0, 0.35, 130.0, 0.6, 16.0, 60.0)
	_noise(b, 0.0, 0.08, 0.25, 55.0, 0.6)
	return _wav(b)


func _synth_slam() -> AudioStreamWAV:
	var b := _buffer(0.8)
	_tone(b, 0.0, 0.7, 95.0, 0.75, 8.0, 38.0)
	_noise(b, 0.0, 0.2, 0.4, 24.0, 0.45)
	_noise(b, 0.02, 0.7, 0.08, 6.0, 0.9)
	return _wav(b)


func _synth_heartbeat() -> AudioStreamWAV:
	var b := _buffer(0.95)
	_tone(b, 0.0, 0.2, 62.0, 0.9, 22.0, 45.0)
	_tone(b, 0.24, 0.2, 55.0, 0.65, 24.0, 40.0)
	return _wav(b, true)


func _synth_bell() -> AudioStreamWAV:
	var b := _buffer(3.5)
	for strike in [0.0, 1.4]:
		for partial in [[196.0, 0.28, 1.6], [392.0, 0.16, 2.0], [466.0, 0.1, 2.4], [587.0, 0.08, 3.0], [988.0, 0.05, 4.5]]:
			_tone(b, strike, 2.1, partial[0], partial[1], partial[2])
	return _wav(b)


func _synth_fanfare() -> AudioStreamWAV:
	var b := _buffer(2.6)
	var notes := [[0.0, 392.0, 0.18], [0.18, 523.25, 0.18], [0.36, 659.25, 0.18], [0.54, 783.99, 2.0],
		[0.54, 523.25, 2.0], [0.54, 659.25, 2.0]]
	for n in notes:
		for h in [[1.0, 0.16], [2.0, 0.07], [3.0, 0.035]]:
			_tone(b, n[0], n[2], n[1] * h[0], h[1], 1.4, -1.0, 0.02)
	return _wav(b)


## A dissonant death toll for the moment the plague wins: a bell struck
## slightly out of tune with itself (two close partials beating against each
## other for a wrong, sickly ring), a long low glide down into the dark as
## the fever finally breaks the body, and a last ragged breath of noise.
func _synth_death_toll() -> AudioStreamWAV:
	var b := _buffer(3.2)
	for partial in [[174.0, 0.3, 1.5], [180.0, 0.22, 1.7], [349.0, 0.12, 2.2], [360.0, 0.08, 2.6]]:
		_tone(b, 0.0, 2.6, partial[0], partial[1], partial[2])
	_tone(b, 0.15, 2.4, 260.0, 0.3, 1.1, 48.0, 0.08)
	_noise(b, 0.0, 0.5, 0.22, 10.0, 0.8, 0.02)
	_noise(b, 1.8, 1.0, 0.1, 3.0, 0.9, 0.3)
	return _wav(b)


func _synth_cough() -> AudioStreamWAV:
	var b := _buffer(0.8)
	for c in [[0.0, 0.5], [0.24, 0.4], [0.48, 0.25]]:
		_noise(b, c[0], 0.17, c[1] * 0.6, 20.0, 0.7, 0.012)
		_tone(b, c[0], 0.15, 170.0, c[1] * 0.4, 24.0, 95.0, 0.012)
	return _wav(b)


func _synth_wind() -> AudioStreamWAV:
	var b := _buffer(7.0)
	var low := 0.0
	var lower := 0.0
	for i in b.size():
		var t := float(i) / RATE
		low = lerpf(_rng.randf_range(-1.0, 1.0), low, 0.94)
		lower = lerpf(low, lower, 0.9)
		var gust := 0.65 + 0.25 * sin(TAU * t / 6.0) + 0.1 * sin(TAU * t / 2.0)
		b[i] = lower * 2.4 * gust
	return _wav(_seamless(b, 1.0), true)


## A crowd of overlapping wordless syllables.
func _synth_murmur() -> AudioStreamWAV:
	var b := _buffer(6.0)
	for i in 140:
		var start := _rng.randf_range(0.0, 5.75)
		var f := _rng.randf_range(110.0, 330.0)
		_tone(b, start, _rng.randf_range(0.08, 0.22), f, 0.07, 5.0, f * _rng.randf_range(0.8, 1.25), 0.03)
		_noise(b, start, 0.06, 0.015, 20.0, 0.75, 0.02)
	return _wav(_seamless(b, 0.5), true)


func _synth_crow() -> AudioStreamWAV:
	var b := _buffer(0.8)
	for start in [0.0, 0.36]:
		_tone(b, start, 0.24, 720.0, 0.22, 7.0, 520.0, 0.02)
		_tone(b, start, 0.24, 1090.0, 0.16, 9.0, 790.0, 0.02)
		_noise(b, start, 0.22, 0.12, 9.0, 0.35, 0.02)
	return _wav(b)


func _synth_owl() -> AudioStreamWAV:
	var b := _buffer(1.4)
	_tone(b, 0.0, 0.35, 390.0, 0.3, 3.0, 370.0, 0.08)
	_tone(b, 0.55, 0.75, 380.0, 0.3, 2.2, 330.0, 0.08)
	return _wav(b)
