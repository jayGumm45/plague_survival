extends RefCounted
## Writes the placeholder score: three short loops in old church modes, for a
## plucked lute, a wooden pipe, a drone and a frame drum. Notes are MIDI
## numbers; times are in beats.

var _rate: int = 22050
var _out: PackedFloat32Array
var _beat: float = 0.5
var _rng := RandomNumberGenerator.new()


func compose(track: String, rate: int) -> PackedFloat32Array:
	_rate = rate
	_rng.seed = 1348
	match track:
		"music_night": return _night()
		"music_dread": return _dread()
		"drone_dread": return _plague_drone()
	return _day()


## D dorian: an unhurried dance tune over an open fifth.
func _day() -> PackedFloat32Array:
	_start(0.46, 48)
	_drone([38, 45], 0.045)
	var tune := [
		[62, 1], [65, 1], [67, 1], [69, 2], [67, 1], [65, 1], [64, 1], [62, 2], [60, 1], [62, 3],
		[69, 1], [71, 1], [72, 1], [74, 2], [72, 1], [71, 1], [69, 1], [67, 2], [64, 1], [69, 3],
	]
	var at := 0.0
	for note in tune:
		_lute(at, note[0], 0.3)
		at += note[1]
	# A bass note at the head of every bar, and a light off-beat.
	var roots := [50, 50, 48, 50, 50, 55, 48, 50, 50, 53, 55, 50, 48, 55, 57, 50]
	for bar in roots.size():
		_lute(bar * 3.0, roots[bar], 0.22)
		_lute(bar * 3.0 + 2.0, roots[bar] + 7, 0.1)
		_drum(bar * 3.0, 0.1)
	return _out


## Aeolian, slow and sparse: a lone pipe and a few strings.
func _night() -> PackedFloat32Array:
	_start(0.9, 28)
	_drone([33, 40], 0.06)
	for note in [[2, 69, 4], [7, 72, 2], [9, 71, 3], [14, 67, 2], [16, 69, 5], [23, 64, 3]]:
		_pipe(note[0], note[1], note[2], 0.07)
	for note in [[0, 45], [6, 52], [12, 48], [13, 55], [20, 43], [22, 50], [26, 45]]:
		_lute(note[0], note[1], 0.2)
	return _out


## Phrygian: a heartbeat of a drum, a grinding drone and a falling line.
func _dread() -> PackedFloat32Array:
	_start(0.6, 32)
	_drone([28, 35, 41], 0.05)
	for i in 16:
		_drum(i * 2.0, 0.32)
		_drum(i * 2.0 + 0.55, 0.16)
	for note in [[0, 64, 3], [4, 65, 3], [8, 64, 2], [10, 62, 2], [12, 60, 4], [16, 59, 3], [20, 65, 3], [24, 64, 7]]:
		_pipe(note[0], note[1], note[2], 0.065)
	for at in [3, 7, 15, 19, 27, 30]:
		_lute(at, 52 if at < 16 else 53, 0.2)
	return _out


## A queasy, breath-slow loop for the infection itself: two close,
## slightly-detuned low tones that beat against each other underneath a
## far-off, broken pipe line. Meant to sit almost under hearing and only
## announce itself as the fever rises.
func _plague_drone() -> PackedFloat32Array:
	_start(1.0, 24)
	_drone([33, 34], 0.05)
	for note in [[2, 57, 6], [11, 58, 5], [18, 55, 5]]:
		_pipe(note[0], note[1], note[2], 0.03)
	return _out


# ------------------------------------------------------------- instruments

func _start(beat_seconds: float, beats: int) -> void:
	_beat = beat_seconds
	_out = PackedFloat32Array()
	_out.resize(int(beats * beat_seconds * _rate))


func _freq(note: float) -> float:
	return 440.0 * pow(2.0, (note - 69.0) / 12.0)


## Notes that ring past the end wrap round to the start, so loops are clean.
func _add(index: int, value: float) -> void:
	_out[index % _out.size()] += value


## A held drone. Pitches are nudged so each completes whole cycles in the
## loop and the join cannot click.
func _drone(notes: Array, amp: float) -> void:
	var seconds := float(_out.size()) / _rate
	var swells := maxf(1.0, roundf(seconds / 6.0))
	for note in notes:
		var f := roundf(_freq(note) * seconds) / seconds
		var step := TAU * f / _rate
		var swell := TAU * swells / _out.size()
		for i in _out.size():
			var p := step * i
			_out[i] += (sin(p) + 0.45 * sin(p * 2.0) + 0.2 * sin(p * 3.0)) * amp * (0.82 + 0.18 * sin(swell * i))


## Karplus-Strong plucked string.
func _lute(beat: float, note: int, amp: float) -> void:
	var period := int(round(_rate / _freq(note)))
	var line := PackedFloat32Array()
	line.resize(period)
	var last := 0.0
	for i in period:
		last = lerpf(_rng.randf_range(-1.0, 1.0), last, 0.45)
		line[i] = last
	var first := int(beat * _beat * _rate)
	var count := int(1.6 * _rate)
	var head := 0
	for i in count:
		var value := line[head]
		var following := (head + 1) % period
		line[head] = (value + line[following]) * 0.4975
		head = following
		_add(first + i, value * amp * minf(float(count - i) / 800.0, 1.0))


## A breathy wooden pipe with a slow vibrato.
func _pipe(beat: float, note: int, beats: float, amp: float) -> void:
	var first := int(beat * _beat * _rate)
	var length := beats * _beat
	var count := int(length * _rate)
	var f := _freq(note)
	var phase := 0.0
	var breath := 0.0
	for i in count:
		var t := float(i) / _rate
		phase += TAU * f * (1.0 + 0.006 * sin(TAU * 4.6 * t) * minf(t, 1.0)) / _rate
		breath = lerpf(_rng.randf_range(-1.0, 1.0), breath, 0.8)
		var env := minf(t / 0.18, 1.0) * minf((length - t) / 0.35, 1.0)
		_add(first + i, (sin(phase) + 0.18 * sin(phase * 2.0) + 0.08 * sin(phase * 3.0) + breath * 0.18) * amp * env)


func _drum(beat: float, amp: float) -> void:
	var first := int(beat * _beat * _rate)
	var phase := 0.0
	var skin := 0.0
	for i in int(0.3 * _rate):
		var t := float(i) / _rate
		phase += TAU * lerpf(95.0, 55.0, t / 0.3) / _rate
		skin = lerpf(_rng.randf_range(-1.0, 1.0), skin, 0.85)
		_add(first + i, (sin(phase) + skin * 0.8) * amp * exp(-t * 16.0) * minf(t / 0.004, 1.0))
