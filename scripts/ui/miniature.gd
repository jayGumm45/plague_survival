extends Control
## The painted miniatures on the manuscript pages, in the flat style of the
## period: banded skies, gold stars, no perspective to speak of.
## `picture` is one of "ship", "village", "physician", "candles", "dawn".

const GOLD := Color(0.86, 0.68, 0.22)
const INK := Color(0.12, 0.07, 0.04)
const RED := Color(0.6, 0.13, 0.09)
const LAPIS := Color(0.13, 0.2, 0.46)
const NIGHT := Color(0.07, 0.1, 0.24)
const GREEN := Color(0.27, 0.38, 0.2)
const SEA := Color(0.12, 0.3, 0.38)
const PLASTER := Color(0.85, 0.76, 0.58)
const STONE := Color(0.6, 0.56, 0.48)

var picture: String = "village"
var _t: float = 0.0


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_t += delta
		queue_redraw()


func _draw() -> void:
	match picture:
		"ship": _draw_ship()
		"physician": _draw_physician()
		"candles": _draw_candles()
		"dawn": _draw_dawn()
		_: _draw_village()


func _poly(points: Array, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array(points), color)
	var outline := PackedVector2Array(points)
	outline.append(points[0])
	draw_polyline(outline, INK, 1.2, true)


func _box(x: float, y: float, w: float, h: float, color: Color) -> void:
	_poly([Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h)], color)


func _sky(top: Color, bottom: Color) -> void:
	for i in 12:
		draw_rect(Rect2(0, i * size.y / 12.0, size.x, size.y / 12.0 + 1.0), top.lerp(bottom, i / 11.0))


func _stars(count: int) -> void:
	for i in count:
		var p := Vector2(fposmod(i * 137.5, size.x), fposmod(i * 61.8, size.y * 0.55) + 6.0)
		var k := 2.5 + 1.2 * sin(_t * 1.5 + i)
		draw_line(p - Vector2(k, 0), p + Vector2(k, 0), GOLD, 1.4)
		draw_line(p - Vector2(0, k), p + Vector2(0, k), GOLD, 1.4)


func _hill(cx: float, base: float, w: float, h: float, color: Color) -> void:
	var pts: Array = []
	for i in 21:
		var t := i / 20.0
		pts.append(Vector2(cx - w * 0.5 + w * t, base - sin(t * PI) * h))
	pts.append(Vector2(cx + w * 0.5, size.y + 2))
	pts.append(Vector2(cx - w * 0.5, size.y + 2))
	_poly(pts, color)


func _house(x: float, ground: float, w: float, h: float, cross: bool = false) -> void:
	_box(x, ground - h, w, h, PLASTER)
	draw_line(Vector2(x, ground - h), Vector2(x + w, ground), INK, 1.5)
	_poly([Vector2(x - 6, ground - h), Vector2(x + w * 0.5, ground - h - w * 0.55), Vector2(x + w + 6, ground - h)], RED.darkened(0.15))
	_box(x + w * 0.38, ground - h * 0.62, w * 0.26, h * 0.62, INK.lightened(0.15))
	if cross:
		var c := Vector2(x + w * 0.51, ground - h * 0.32)
		draw_line(c - Vector2(0, 11), c + Vector2(0, 11), RED, 4.0)
		draw_line(c - Vector2(8, 3), c + Vector2(8, -3), RED, 4.0)


func _church(x: float, ground: float) -> void:
	_box(x, ground - 62, 76, 62, STONE)
	_poly([Vector2(x - 5, ground - 62), Vector2(x + 38, ground - 96), Vector2(x + 81, ground - 62)], LAPIS)
	_box(x + 76, ground - 108, 30, 108, STONE)
	_poly([Vector2(x + 72, ground - 108), Vector2(x + 91, ground - 158), Vector2(x + 110, ground - 108)], LAPIS)
	draw_line(Vector2(x + 91, ground - 174), Vector2(x + 91, ground - 156), GOLD, 3.0)
	draw_line(Vector2(x + 85, ground - 168), Vector2(x + 97, ground - 168), GOLD, 3.0)
	draw_circle(Vector2(x + 38, ground - 40), 9, GOLD)


## The beaked physician: broad hat, long waxed coat, staff.
func _physician(foot: Vector2, s: float) -> void:
	var p := func(x: float, y: float) -> Vector2: return foot + Vector2(x, y) * s
	draw_line(p.call(34, 0), p.call(24, -112), Color(0.36, 0.22, 0.1), 4.0 * s)
	_poly([p.call(-34, 0), p.call(-18, -88), p.call(16, -90), p.call(30, 0)], Color(0.08, 0.06, 0.06))
	draw_circle(p.call(0, -100), 17 * s, Color(0.1, 0.07, 0.06))
	_poly([p.call(8, -108), p.call(56, -88), p.call(40, -86), p.call(8, -90)], Color(0.76, 0.66, 0.46))
	draw_circle(p.call(6, -104), 5 * s, GOLD)
	draw_circle(p.call(6, -104), 2.5 * s, INK)
	_poly([p.call(-32, -112), p.call(30, -116), p.call(28, -109), p.call(-30, -105)], INK)
	_poly([p.call(-15, -112), p.call(-12, -132), p.call(12, -133), p.call(15, -114)], INK)


func _rat(p: Vector2, dir: float) -> void:
	draw_circle(p, 7, INK)
	draw_circle(p + Vector2(8 * dir, -2), 4.5, INK)
	draw_circle(p + Vector2(9 * dir, -7), 2.2, INK)
	draw_arc(p + Vector2(-13 * dir, -1), 8, 0.2, PI - 0.2, 10, INK, 1.5)


func _draw_ship() -> void:
	_sky(Color(0.36, 0.24, 0.2), Color(0.75, 0.52, 0.28))
	draw_circle(Vector2(640, 62), 30, Color(0.62, 0.2, 0.1))
	_hill(710, 168, 300, 46, GREEN.darkened(0.25))
	var bob := sin(_t * 1.2) * 3.0
	var o := Vector2(250, 150 + bob)
	draw_line(o + Vector2(0, 0), o + Vector2(0, -125), INK, 5.0)
	_poly([o + Vector2(-70, -108), o + Vector2(64, -108), o + Vector2(78, -48), o + Vector2(-56, -40)], PLASTER.darkened(0.12))
	draw_line(o + Vector2(0, -102), o + Vector2(4, -50), RED, 9.0)
	draw_line(o + Vector2(-40, -78), o + Vector2(46, -80), RED, 9.0)
	_poly([o + Vector2(0, -125), o + Vector2(34, -119), o + Vector2(0, -112)], INK)
	_poly([o + Vector2(-125, -22), o + Vector2(-92, -22), o + Vector2(-86, -4), o + Vector2(92, -4), o + Vector2(104, -30),
		o + Vector2(136, -30), o + Vector2(92, 28), o + Vector2(-82, 28)], Color(0.34, 0.2, 0.1))
	for row in 4:
		var y := 163.0 + row * 14.0
		draw_rect(Rect2(0, y, size.x, size.y - y), SEA.darkened(row * 0.12))
		for i in 22:
			draw_arc(Vector2(i * 38.0 + row * 17.0 + sin(_t + row) * 6.0, y + 5), 11, PI, TAU, 10, PLASTER.darkened(0.2), 1.4)
	for i in 3:
		_rat(Vector2(430 + i * 52 + sin(_t * 2.0 + i) * 8.0, 158 + i * 4), 1.0)


func _draw_village() -> void:
	_sky(Color(0.2, 0.2, 0.36), Color(0.68, 0.44, 0.3))
	_stars(14)
	_hill(180, 160, 520, 55, GREEN.darkened(0.15))
	_hill(620, 165, 560, 70, GREEN.darkened(0.28))
	draw_rect(Rect2(0, 172, size.x, 38), Color(0.34, 0.25, 0.14))
	_church(330, 176)
	_house(60, 186, 78, 54, true)
	_house(180, 178, 64, 46)
	_house(500, 182, 70, 50, true)
	_house(615, 192, 90, 60, true)
	for i in 5:
		var gx := 262.0 + i * 12.0
		draw_line(Vector2(gx, 202 - i % 2 * 5), Vector2(gx, 188 - i % 2 * 5), INK, 2.5)
		draw_line(Vector2(gx - 4, 192 - i % 2 * 5), Vector2(gx + 4, 192 - i % 2 * 5), INK, 2.5)
	_rat(Vector2(fposmod(_t * 40.0, size.x + 60.0) - 30.0, 202), 1.0)


func _draw_physician() -> void:
	_sky(NIGHT.darkened(0.2), LAPIS)
	_stars(26)
	draw_circle(Vector2(610, 58), 32, PLASTER)
	draw_circle(Vector2(625, 50), 28, NIGHT)
	draw_rect(Rect2(0, 180, size.x, 30), Color(0.16, 0.13, 0.1))
	_house(80, 182, 110, 80, true)
	_house(540, 182, 100, 66)
	var glow := 0.16 + 0.04 * sin(_t * 7.0)
	draw_circle(Vector2(428, 138), 46, Color(1.0, 0.7, 0.2, glow))
	_physician(Vector2(345, 202), 1.2)
	draw_circle(Vector2(428, 138), 9, GOLD)


func _draw_candles() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), RED.darkened(0.45))
	# A diapered backdrop, as behind many painted figures.
	for ix in 20:
		for iy in 6:
			var c := Vector2(ix * 42.0 + (iy % 2) * 21.0, iy * 40.0)
			draw_polyline(PackedVector2Array([c + Vector2(0, -12), c + Vector2(12, 0), c + Vector2(0, 12), c + Vector2(-12, 0), c + Vector2(0, -12)]), Color(0.86, 0.68, 0.22, 0.25), 1.0)
	draw_rect(Rect2(0, 178, size.x, 32), Color(0.28, 0.17, 0.09))
	for i in 3:
		var x := 270.0 + i * 110.0
		var h := 108.0 - i * 24.0
		_box(x - 13, 178 - h, 26, h, PLASTER)
		draw_circle(Vector2(x, 160 - h), 26 + sin(_t * 6.0 + i) * 2.0, Color(1.0, 0.65, 0.2, 0.2))
		var lean := sin(_t * 5.0 + i * 2.0) * 3.0
		_poly([Vector2(x - 8, 172 - h), Vector2(x + lean, 140 - h), Vector2(x + 8, 172 - h), Vector2(x, 178 - h)], GOLD)
	# Hourglass.
	var o := Vector2(120, 178)
	_box(o.x - 34, o.y - 112, 68, 9, GOLD)
	_box(o.x - 34, o.y - 9, 68, 9, GOLD)
	_poly([o + Vector2(-26, -103), o + Vector2(26, -103), o + Vector2(3, -56), o + Vector2(-3, -56)], PLASTER)
	_poly([o + Vector2(-3, -56), o + Vector2(3, -56), o + Vector2(26, -9), o + Vector2(-26, -9)], PLASTER)
	_poly([o + Vector2(-22, -9), o + Vector2(0, -34), o + Vector2(22, -9)], GOLD.darkened(0.1))
	draw_line(o + Vector2(0, -56), o + Vector2(0, -32), GOLD, 1.5)
	# Skull.
	var s := Vector2(645, 142)
	draw_circle(s, 30, PLASTER)
	_box(s.x - 16, s.y + 18, 32, 18, PLASTER)
	draw_circle(s + Vector2(-11, 2), 8, INK)
	draw_circle(s + Vector2(11, 2), 8, INK)
	_poly([s + Vector2(0, 10), s + Vector2(5, 18), s + Vector2(-5, 18)], INK)
	for i in 4:
		draw_line(s + Vector2(-9 + i * 6, 26), s + Vector2(-9 + i * 6, 36), INK, 1.5)


func _draw_dawn() -> void:
	# A burnished gold-leaf sky.
	_sky(Color(0.78, 0.55, 0.16), Color(0.96, 0.82, 0.42))
	var sun := Vector2(size.x * 0.5, 150)
	for i in 24:
		var a := TAU * i / 24.0 + _t * 0.08
		var reach := 520.0 if i % 2 == 0 else 300.0
		draw_colored_polygon(PackedVector2Array([sun, sun + Vector2(cos(a - 0.05), sin(a - 0.05)) * reach,
			sun + Vector2(cos(a + 0.05), sin(a + 0.05)) * reach]), Color(1.0, 0.95, 0.7, 0.45))
	draw_circle(sun, 52, RED)
	draw_circle(sun, 45, GOLD.lightened(0.25))
	_hill(150, 158, 520, 50, GREEN)
	_hill(630, 162, 520, 62, GREEN.darkened(0.12))
	draw_rect(Rect2(0, 178, size.x, 32), GREEN.darkened(0.3))
	_church(40, 182)
	_house(190, 190, 66, 46)
	_house(590, 184, 70, 50)
	_house(680, 196, 62, 44)
	# The healer, and you, risen from the sickbed with arms lifted.
	_physician(Vector2(305, 206), 0.95)
	var me := Vector2(465, 206)
	_poly([me + Vector2(-22, 0), me + Vector2(-10, -62), me + Vector2(10, -62), me + Vector2(22, 0)], LAPIS)
	draw_line(me + Vector2(-8, -56), me + Vector2(-32, -88), LAPIS, 7.0)
	draw_line(me + Vector2(8, -56), me + Vector2(32, -88), LAPIS, 7.0)
	draw_circle(me + Vector2(0, -75), 13, PLASTER.darkened(0.05))
	draw_arc(me + Vector2(0, -75), 13, PI * 0.9, PI * 2.1, 12, Color(0.35, 0.2, 0.1), 5.0)
	# Doves.
	for i in 3:
		var d := Vector2(250 + i * 150, 38 + (i % 2) * 22 + sin(_t * 2.0 + i) * 4.0)
		var flap := sin(_t * 6.0 + i) * 6.0
		_poly([d, d + Vector2(-20, -8 - flap), d + Vector2(-5, 3)], Color(0.97, 0.95, 0.9))
		_poly([d, d + Vector2(20, -8 - flap), d + Vector2(5, 3)], Color(0.97, 0.95, 0.9))
		draw_circle(d + Vector2(0, 2), 5, Color(0.97, 0.95, 0.9))
