extends Control
## Celebration backdrop for the win screen: a warm golden dawn, slowly
## turning sunrays from the middle of the screen, falling confetti and
## twinkling sparkles. Pure drawing.

const CONFETTI_COUNT := 90
const SPARKLE_COUNT := 28
const COLORS := [Color(1.0, 0.82, 0.3), Color(0.95, 0.45, 0.3), Color(0.98, 0.95, 0.8), Color(0.45, 0.75, 0.95), Color(0.6, 0.85, 0.5)]

var _t := 0.0
var _confetti: Array = []
var _sparkles: Array = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in CONFETTI_COUNT:
		_confetti.append({
			"x": rng.randf(), "y": rng.randf(), "speed": rng.randf_range(0.08, 0.22),
			"sway": rng.randf_range(0.01, 0.04), "phase": rng.randf() * TAU,
			"spin": rng.randf_range(2.0, 6.0), "color": COLORS[rng.randi() % COLORS.size()],
			"size": rng.randf_range(6.0, 12.0)})
	for i in SPARKLE_COUNT:
		_sparkles.append({"x": rng.randf_range(0.1, 0.9), "y": rng.randf_range(0.1, 0.9),
			"phase": rng.randf() * TAU, "rate": rng.randf_range(1.5, 3.5), "size": rng.randf_range(6.0, 16.0)})


func _process(delta: float) -> void:
	if visible:
		_t += delta
		queue_redraw()


func _draw() -> void:
	var center := Vector2(size.x * 0.5, size.y * 0.42)
	var reach := size.length()
	# Dawn gradient: deep plum at the edges to gold in the middle.
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.1, 0.05, 0.16, 0.92))
	for i in 7:
		var f := float(i) / 6.0
		draw_circle(center, reach * 0.5 * (1.0 - f), Color(1.0, 0.65, 0.2, 0.07 + 0.03 * f))

	# Rotating sunrays
	var rays := 16
	for i in rays:
		var a := _t * 0.12 + TAU * i / rays
		var w := TAU / rays * 0.32
		draw_colored_polygon(PackedVector2Array([
			center, center + Vector2(cos(a - w), sin(a - w)) * reach,
			center + Vector2(cos(a + w), sin(a + w)) * reach]), Color(1.0, 0.85, 0.4, 0.09))

	# Sparkles
	for s in _sparkles:
		var k: float = 0.5 + 0.5 * sin(_t * s.rate + s.phase)
		var p := Vector2(s.x * size.x, s.y * size.y)
		var r: float = s.size * k
		var col := Color(1.0, 0.96, 0.75, k)
		draw_line(p - Vector2(r, 0), p + Vector2(r, 0), col, 2.0)
		draw_line(p - Vector2(0, r), p + Vector2(0, r), col, 2.0)
		draw_circle(p, r * 0.25, col)

	# Confetti
	for c in _confetti:
		var y: float = fposmod(c.y + _t * c.speed, 1.0) * (size.y + 40.0) - 20.0
		var x: float = (c.x + sin(_t * 1.3 + c.phase) * c.sway) * size.x
		var squash: float = absf(cos(_t * c.spin + c.phase))
		var hw: float = c.size * 0.5
		var hh: float = c.size * 0.3 * squash + 1.0
		draw_rect(Rect2(x - hw, y - hh, hw * 2.0, hh * 2.0), c.color)
