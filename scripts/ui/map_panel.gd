extends Control
## Full-screen parchment map of the village (toggle with M). North is up.
## Landmarks are fixed; the player's position and facing are read live from
## the active 3D camera. Pure drawing, no textures.

const WORLD_MIN := Vector2(-64, -64)
const WORLD_MAX := Vector2(64, 64)

## [label, world x, world z, building width, building depth]
const PLACES: Array = [
	["Church", 2, -32, 10, 16],
	["Graveyard", 0, -46, 22, 14],
	["Gravedigger's Shed", 18, -38, 5, 4.5],
	["Library", 22, -16, 8, 10],
	["Manor House", 46, -2, 11, 15],
	["Herbalist's Hut", -22, 8, 6, 5.5],
	["Bakery", -12, -8, 6.5, 5.5],
	["Tavern", -30, -8, 9, 7],
	["Apothecary", -46, -34, 6.5, 6],
	["Smithy", 14, 28, 7, 6],
	["Stables", -18, 30, 10, 6],
	["Great Barn", 24, 40, 13, 9],
	["Mill", -30, 46, 9, 8],
	["Crossed Houses", -4, 26, 14, 8],
]

var _font: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_font = ThemeDB.fallback_font


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


func _to_screen(world_xz: Vector2, rect: Rect2) -> Vector2:
	var t := (world_xz - WORLD_MIN) / (WORLD_MAX - WORLD_MIN)
	return rect.position + t * rect.size


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.8))
	var side := minf(size.x, size.y) - 120.0
	var rect := Rect2((size - Vector2(side, side)) * 0.5 + Vector2(0, 14), Vector2(side, side))
	var scale_px := side / (WORLD_MAX.x - WORLD_MIN.x)

	# Parchment and border
	draw_rect(rect.grow(10), Color(0.35, 0.26, 0.15))
	draw_rect(rect, Color(0.82, 0.73, 0.55))
	draw_rect(rect.grow(-6), Color(0.78, 0.68, 0.5), false, 1.0)

	# Roads out from the square
	var road := Color(0.65, 0.55, 0.38)
	var c := _to_screen(Vector2.ZERO, rect)
	for end in [Vector2(2, -46), Vector2(46, -2), Vector2(-46, -8), Vector2(-4, 26), Vector2(22, -16), Vector2(-44, -30)]:
		draw_line(c, _to_screen(end, rect), road, 5.0 * scale_px / 6.0 + 2.0)
	draw_circle(c, 9.0 * scale_px / 1.0 * 0.5, road)
	draw_circle(c, 2.0 * scale_px, Color(0.45, 0.6, 0.65))
	_label("Market Square & Well", c + Vector2(0, 14.0 + 6.0 * scale_px), 12, Color(0.25, 0.17, 0.08))

	# Buildings
	for p in PLACES:
		var pos := _to_screen(Vector2(p[1], p[2]), rect)
		var sz := Vector2(p[3], p[4]) * scale_px
		var is_yard: bool = p[0] == "Graveyard"
		var fill := Color(0.55, 0.62, 0.45, 0.6) if is_yard else Color(0.5, 0.36, 0.24)
		var r := Rect2(pos - sz * 0.5, sz)
		draw_rect(r, fill)
		draw_rect(r, Color(0.25, 0.17, 0.1), false, 2.0)
		_label(p[0], pos + Vector2(0, -sz.y * 0.5 - 6.0), 12, Color(0.2, 0.12, 0.06))

	# Compass
	var rose := rect.position + Vector2(rect.size.x - 40, 44)
	draw_line(rose + Vector2(0, 22), rose + Vector2(0, -22), Color(0.3, 0.2, 0.1), 2.0)
	draw_colored_polygon(PackedVector2Array([rose + Vector2(0, -26), rose + Vector2(-6, -12), rose + Vector2(6, -12)]), Color(0.6, 0.1, 0.1))
	_label("N", rose + Vector2(0, -34), 16, Color(0.3, 0.1, 0.1))

	# Player marker
	var cam := get_viewport().get_camera_3d()
	if cam:
		var gp := cam.global_position
		var pp := _to_screen(Vector2(gp.x, gp.z), rect)
		pp = pp.clamp(rect.position, rect.end)
		var f := -cam.global_basis.z
		var dir := Vector2(f.x, f.z).normalized()
		var perp := Vector2(-dir.y, dir.x)
		draw_circle(pp, 11.0, Color(1, 1, 1, 0.35))
		draw_colored_polygon(PackedVector2Array([pp + dir * 12.0, pp - dir * 7.0 + perp * 7.0, pp - dir * 7.0 - perp * 7.0]), Color(0.75, 0.1, 0.1))
		_label("You", pp + Vector2(0, 26), 13, Color(0.55, 0.05, 0.05))

	_label("The Village  --  [M] close", Vector2(size.x * 0.5, rect.position.y - 22), 22, Color(0.95, 0.85, 0.6))


func _label(text: String, center: Vector2, font_size: int, color: Color) -> void:
	var w := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var pos := center - Vector2(w * 0.5, 0)
	draw_string_outline(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 3, Color(0.82, 0.73, 0.55, 0.8))
	draw_string(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
