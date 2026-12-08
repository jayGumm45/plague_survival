extends Control
## The lose screen's dread overlay: a red-black vignette that tightens like
## the fever closing in, a failing heartbeat that slows and finally stops,
## and dark motes drifting up like smoke off fevered skin.
##
## Purely a draw-based overlay (no layout containers touched), so it can sit
## on top of the existing backdrop/panel without fighting their sizing.

var _t: float = 0.0
var _motes: Array = []

const MOTES := 34


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rng := RandomNumberGenerator.new()
	rng.seed = 13
	for i in MOTES:
		_motes.append({
			"x": rng.randf(), "y": rng.randf_range(0.0, 1.0),
			"speed": rng.randf_range(0.015, 0.05), "sway": rng.randf_range(0.01, 0.035),
			"phase": rng.randf() * TAU, "size": rng.randf_range(2.0, 5.0),
		})


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	queue_redraw()


## 0 at the start, 1 once the fever has fully taken hold (a few seconds in).
func _settle() -> float:
	return clampf(_t / 5.0, 0.0, 1.0)


func _draw() -> void:
	var settle := _settle()
	# A failing heartbeat: quick at first, then slower, then still.
	var pulse_rate := lerpf(1.3, 0.2, settle)
	var pulse := 0.5 + 0.5 * sin(_t * TAU * pulse_rate) if settle < 1.0 else 0.0
	var dark := lerpf(0.0, 0.82, settle) + pulse * 0.06 * (1.0 - settle)
	var red := lerpf(0.04, 0.2, settle) + pulse * 0.08

	var center := size * 0.5
	var max_r := size.length() * 0.5
	for i in 9:
		var k := float(i) / 9.0
		var r := max_r * (1.0 - k * 0.6)
		var a := dark * (0.1 + 0.06 * k)
		draw_circle(center, r, Color(red, 0.0, 0.0, a))
	# A hard sheet of black closing from the edges.
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.0, 0.0, dark * 0.45))

	# Dark motes rising, as if the fever smokes off the skin.
	for m in _motes:
		var y: float = fposmod(m.y - _t * m.speed, 1.0) * (size.y + 60.0) - 30.0
		var x: float = (m.x + sin(_t * 0.6 + m.phase) * m.sway) * size.x
		var a: float = 0.5 * settle
		draw_circle(Vector2(x, y), m.size, Color(0.04, 0.01, 0.01, a))
