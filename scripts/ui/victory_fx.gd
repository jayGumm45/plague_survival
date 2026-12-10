extends Control
## The win screen: a leaf of the chronicle unrolled by candlelight, with a
## dawn miniature, a wax seal to begin again, and flecks of gold leaf and
## petals drifting down.

signal level_select_requested

const Manuscript := preload("res://scripts/ui/manuscript.gd")

const FLECKS := 80

var _page: Control
var _seal: Button
var _drift: Control
var _flecks: Array = []
var _t: float = 0.0
var _unroll: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in FLECKS:
		_flecks.append({"x": rng.randf(), "y": rng.randf(), "speed": rng.randf_range(0.04, 0.12),
			"sway": rng.randf_range(0.01, 0.04), "phase": rng.randf() * TAU, "spin": rng.randf_range(1.5, 5.0),
			"petal": rng.randf() < 0.3, "size": rng.randf_range(4.0, 9.0)})

	_page = Manuscript.new()
	add_child(_page)

	_seal = Button.new()
	_seal.text = "Return to Level Select"
	_seal.position = Vector2(315, 506)
	_seal.size = Vector2(250, 46)
	_seal.add_theme_font_override("font", Manuscript.blackletter())
	_seal.add_theme_font_size_override("font_size", 22)
	_seal.add_theme_color_override("font_color", Color(0.98, 0.86, 0.55))
	_seal.add_theme_color_override("font_hover_color", Color(1.0, 0.97, 0.82))
	for state in ["normal", "hover", "pressed", "focus"]:
		var wax := StyleBoxFlat.new()
		wax.bg_color = Color(0.68, 0.12, 0.09) if state == "hover" else Color(0.52, 0.08, 0.06)
		wax.border_color = Manuscript.GOLD
		wax.set_border_width_all(2)
		wax.set_corner_radius_all(22)
		wax.shadow_color = Color(0, 0, 0, 0.35)
		wax.shadow_size = 5
		_seal.add_theme_stylebox_override(state, wax)
	_seal.pressed.connect(func(): level_select_requested.emit())
	_page.add_child(_seal)

	# Drawn above the page.
	_drift = Control.new()
	_drift.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_drift)
	_drift.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_drift.draw.connect(_draw_drift)


func present(healer: String, day: int, hour_text: String, found: int, total: int, wrong: int, hours_left: int) -> void:
	var verdict := "never once accusing an innocent soul"
	if wrong == 1:
		verdict = "though once you named the innocent"
	elif wrong > 1:
		verdict = "though you named the innocent %s times" % _roman(wrong)
	var body := ("Here it is set down that %s pressed into your hands a stoppered vial, tasting of bitter root and, faintly, of bread. Before the bells of prime the fever broke.\n\n" +
		"You had found the healer, and you swore upon your life to keep the secret.\n\n" +
		"[center][color=#8c1a12]Solved on the %s day, at %s, with %s hours to spare\n%s of %s testimonies gathered, %s[/color][/center]") % [
		healer, ["first", "second", "third"][clampi(day - 1, 0, 2)], hour_text, _roman(hours_left), _roman(found), _roman(total), verdict]
	_page.set_page("dawn", "Deo Gratias! Thou Art Delivered", body)
	_unroll = 0.0


static func _roman(n: int) -> String:
	if n <= 0:
		return "no"
	var out := ""
	for pair in [[100, "C"], [90, "XC"], [50, "L"], [40, "XL"], [10, "X"], [9, "IX"], [5, "V"], [4, "IV"], [1, "I"]]:
		while n >= pair[0]:
			out += pair[1]
			n -= pair[0]
	return out


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	_unroll = minf(_unroll + delta / 1.4, 1.0)
	var fit := minf(1.0, minf(size.x / (_page.size.x + 20.0), size.y / (_page.size.y + 20.0)))
	var open := 1.0 - pow(1.0 - _unroll, 3.0)
	_page.position = ((size - _page.size) * 0.5).floor()
	_page.scale = Vector2(fit, fit * maxf(open, 0.02))
	queue_redraw()
	_drift.queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.1, 0.055, 0.025))
	var flicker := 1.0 + 0.04 * sin(_t * 11.0) + 0.03 * sin(_t * 4.7)
	for i in 9:
		draw_circle(size * 0.5, size.x * 0.65 * (1.0 - i / 10.0) * flicker, Color(1.0, 0.66, 0.2, 0.04))


func _draw_drift() -> void:
	for f in _flecks:
		var y: float = fposmod(f.y + _t * f.speed, 1.0) * (size.y + 40.0) - 20.0
		var x: float = (f.x + sin(_t * 0.9 + f.phase) * f.sway) * size.x
		var turn: float = absf(cos(_t * f.spin + f.phase))
		var s: float = f.size
		var color := Color(0.72, 0.16, 0.14, 0.85) if f.petal else Color(1.0, 0.8, 0.3, 0.45 + 0.5 * turn)
		_drift.draw_colored_polygon(PackedVector2Array([Vector2(x, y - s * 0.7), Vector2(x + s * (0.15 + 0.5 * turn), y),
			Vector2(x, y + s * 0.7), Vector2(x - s * (0.15 + 0.5 * turn), y)]), color)
