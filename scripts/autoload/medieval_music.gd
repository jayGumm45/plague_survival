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
		"music_night_almaliq": return _night_almaliq()
		"music_dread_almaliq": return _dread_almaliq()
		"music_menu": return _menu()
		"drone_dread": return _plague_drone()
		"drone_dread_almaliq": return _plague_drone_almaliq()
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


## Foreboding night music: a tritone drone underneath, a far bell that tolls
## at no fixed interval, a melody that keeps landing on the tritone and the
## minor second instead of anything consonant, and a slow pulse that skips
## like a heartbeat losing its rhythm.
func _night() -> PackedFloat32Array:
	_start(1.05, 32)
	_drone([33, 39, 45], 0.065)
	# A low, far-off bell, struck unevenly -- never on the beat you expect.
	for beat in [1.0, 9.0, 9.6, 18.0, 26.0, 26.7]:
		_pipe(beat, 45, 2.6, 0.05)
	# A thin melodic line that never resolves.
	for note in [[3, 64, 2], [8, 70, 1.5], [13, 63, 2], [20, 69, 1], [21.5, 70, 2], [28, 62, 3]]:
		_pipe(note[0], note[1], note[2], 0.055)
	# A pulse that skips, like a heartbeat losing count.
	for beat in [0, 4, 4.6, 11, 17, 17.5, 24, 30]:
		_drum(beat, 0.15)
	for note in [[0, 45], [7, 51], [15, 44], [16, 50], [23, 45], [29, 52]]:
		_lute(note[0], note[1], 0.16)
	return _out


## A harsher `_night()` for Almaliq, the abandoned, plague-gutted Silk Road
## capital: the drone drops a further octave and gains a close clashing
## second, the far bell is replaced by a flatter, cracked tone struck even
## less predictably, the pulse grows more irregular still -- as if the
## city's own heartbeat is failing along with everyone left in it -- and the
## melody leans on a Hijaz-flavoured augmented second (the steppe/Persian
## modal skip between the flattened second and the natural third) rather
## than the tritone, so it reads as this caravan city's own mode gone sour
## instead of a transposed copy of the other levels' dread.
func _night_almaliq() -> PackedFloat32Array:
	_start(1.1, 32)
	_drone([21, 27, 33, 34], 0.07)
	for beat in [1.5, 7.0, 7.4, 16.0, 16.9, 24.0, 31.0]:
		_pipe(beat, 33, 3.2, 0.06)
	for note in [[2, 58, 2.5], [6.5, 61, 1.2], [12, 56, 2.5], [19, 57, 1], [20.5, 61, 2.5], [27, 55, 3.5]]:
		_pipe(note[0], note[1], note[2], 0.06)
	for beat in [0, 3.4, 4.0, 10, 10.6, 17, 23, 23.9, 29]:
		_drum(beat, 0.17)
	for note in [[0, 33], [5, 39], [13, 32], [14, 38], [21, 33], [28, 40]]:
		_lute(note[0], note[1], 0.14)
	return _out


## A harsher `_dread()` for Almaliq's final days: the drone drops lower still
## and gains a grinding close interval, the drum count loses its even
## footing, and the falling pipe line bottoms out lower and lingers longer,
## again leaning on the Hijaz-flavoured augmented second from `_night_almaliq()`
## for a couple of its steps -- the last days of a caravan capital the
## plague has already finished with.
func _dread_almaliq() -> PackedFloat32Array:
	_start(0.68, 32)
	_drone([21, 28, 29, 34], 0.06)
	for i in 16:
		_drum(i * 2.0, 0.34)
		_drum(i * 2.0 + 0.4, 0.2)
		if i % 3 == 0:
			_drum(i * 2.0 + 1.3, 0.12)
	for note in [[0, 57, 3], [4, 61, 3], [8, 57, 2], [10, 55, 2], [12, 53, 4], [16, 52, 3], [20, 61, 3], [24, 57, 8]]:
		_pipe(note[0], note[1], note[2], 0.07)
	for at in [3, 7, 15, 19, 27, 30]:
		_lute(at, 45 if at < 16 else 46, 0.22)
	return _out


## Slow and modal: the apprehension of choosing which village to walk into.
## A low, patient drone under a pipe line that keeps pausing before each
## phrase, as if thinking better of it, and a scattering of plucked notes
## that never quite settle on the root.
func _menu() -> PackedFloat32Array:
	_start(1.3, 24)
	_drone([31, 36, 43], 0.05)
	for note in [[2, 62, 3], [7, 65, 2], [11, 60, 4], [17, 63, 2.5], [21, 58, 3]]:
		_pipe(note[0], note[1], note[2], 0.06)
	for note in [[0, 43], [6, 48], [14, 41], [19, 46]]:
		_lute(note[0], note[1], 0.18)
	for beat in [0, 9, 18]:
		_drum(beat, 0.1)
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


## A heavier layer meant to sit under `_plague_drone()`, not replace it, for
## Almaliq specifically: lower still, with a close dissonant interval, and a
## slow, broken pipe standing in for a distant structural creak over empty
## streets -- the sound of a caravan capital nobody is left to keep up.
func _plague_drone_almaliq() -> PackedFloat32Array:
	_start(1.0, 24)
	_drone([21, 22, 28], 0.055)
	for note in [[1, 50, 7], [10, 51, 6], [17, 48, 6]]:
		_pipe(note[0], note[1], note[2], 0.035)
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
