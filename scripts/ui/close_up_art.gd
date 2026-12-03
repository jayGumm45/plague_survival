extends Control
## The drawings shown by the close-up view, on a 650 x 540 canvas. `subject`
## is an object id; `night` changes the light (and puts out the oven).

const INK := Color(0.1, 0.06, 0.03)
const WOOD := Color(0.38, 0.23, 0.12)
const WOOD_LIGHT := Color(0.55, 0.38, 0.2)
const LEATHER := Color(0.28, 0.17, 0.1)
const PAPER := Color(0.88, 0.8, 0.62)
const LINEN := Color(0.82, 0.78, 0.68)
const IRON := Color(0.17, 0.16, 0.17)
const BRICK := Color(0.55, 0.27, 0.17)
const BREAD := Color(0.76, 0.5, 0.22)
const LEAF := Color(0.3, 0.45, 0.22)
const SEED := Color(0.62, 0.47, 0.24)
const GOLD := Color(0.84, 0.65, 0.24)

var subject: String = ""
var night: bool = false


func _ready() -> void:
	clip_contents = true


func _draw() -> void:
	_backdrop()
	match subject:
		"oven": _oven()
		"delivery_slate": _slate()
		"caraway_sack": _sack()
		"beaked_mask": _mask()
		"edgar_bench": _bench()
		"brazier": _brazier()
		"mira_ledger": _mira()
		"bread_doorstep": _loaf()
		"library_ledger": _library()
	if night:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.08, 0.22, 0.42))


func _poly(points: Array, color: Color) -> void:
	var packed := PackedVector2Array(points)
	draw_colored_polygon(packed, color)
	packed.append(points[0])
	draw_polyline(packed, INK, 2.0, true)


func _box(x: float, y: float, w: float, h: float, color: Color) -> void:
	_poly([Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h)], color)


func _oval(center: Vector2, rx: float, ry: float, color: Color) -> void:
	var points: Array = []
	for i in 28:
		var a := TAU * i / 28.0
		points.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	_poly(points, color)


func _stroke(a: Vector2, b: Vector2, color: Color = INK, width: float = 2.0) -> void:
	draw_line(a, b, color, width, true)


## Rows of squiggled handwriting.
func _writing(x: float, y: float, width: float, rows: int, gap: float, color: Color = INK) -> void:
	for row in rows:
		var points := PackedVector2Array()
		var end := width * (0.95 - 0.35 * absf(sin(row * 2.3)))
		var at := 0.0
		while at < end:
			points.append(Vector2(x + at, y + row * gap + sin(at * 0.9 + row) * 3.0 * absf(sin(at * 0.13))))
			at += 4.0
		draw_polyline(points, color, 1.6, true)


func _sprig(from: Vector2, to: Vector2) -> void:
	_stroke(from, to, LEAF.darkened(0.3), 3.0)
	var side := (to - from).orthogonal().normalized()
	for i in range(1, 9):
		var p := from.lerp(to, i / 9.0)
		var ahead := (to - from).normalized() * 14.0
		_stroke(p, p + side * 15.0 + ahead, LEAF, 4.0)
		_stroke(p, p - side * 15.0 + ahead, LEAF, 4.0)


func _backdrop() -> void:
	var wall := Color(0.34, 0.27, 0.19)
	draw_rect(Rect2(Vector2.ZERO, size), wall)
	for i in 160:
		var p := Vector2(fposmod(i * 197.3, size.x), fposmod(i * 83.9, size.y))
		draw_circle(p, 2.0 + fposmod(i * 7.7, 14.0), Color(0, 0, 0, 0.05))
	draw_rect(Rect2(0, 470, size.x, 70), wall.darkened(0.35))
	_stroke(Vector2(0, 470), Vector2(size.x, 470))
	# Light pooling on whatever is being examined.
	for i in 8:
		draw_circle(Vector2(325, 270), 340.0 - i * 36.0, Color(1.0, 0.78, 0.45, 0.022))


func _oven() -> void:
	var dome: Array = [Vector2(110, 470)]
	for i in 21:
		var a := PI + PI * i / 20.0
		dome.append(Vector2(325 + cos(a) * 215, 300 + sin(a) * 220))
	dome.append(Vector2(540, 470))
	_poly(dome, BRICK)
	for row in 7:
		var y := 130.0 + row * 48.0
		_stroke(Vector2(150, y), Vector2(500, y), Color(0.75, 0.62, 0.48, 0.45))
		for k in 6:
			_stroke(Vector2(170 + k * 62 + (row % 2) * 31, y), Vector2(170 + k * 62 + (row % 2) * 31, y + 48), Color(0.75, 0.62, 0.48, 0.45))
	var mouth: Array = [Vector2(225, 380)]
	for i in 13:
		var a := PI + PI * i / 12.0
		mouth.append(Vector2(325 + cos(a) * 100, 285 + sin(a) * 90))
	mouth.append(Vector2(425, 380))
	_poly(mouth, Color(0.07, 0.05, 0.04))
	if night:
		for i in 14:
			draw_circle(Vector2(250 + i * 11.5, 370 - (i % 3) * 4), 8, Color(0.4, 0.4, 0.42))
	else:
		for i in 9:
			var x := 250.0 + i * 19.0
			_poly([Vector2(x - 14, 376), Vector2(x, 296 + (i % 3) * 22), Vector2(x + 14, 376)], Color(0.95, 0.45 + (i % 2) * 0.2, 0.1))
	_box(205, 380, 240, 22, Color(0.55, 0.5, 0.42))
	_stroke(Vector2(560, 150), Vector2(505, 440), WOOD_LIGHT, 11.0)
	_oval(Vector2(500, 450), 38, 20, WOOD_LIGHT)
	for i in 6:
		var at := Vector2(85 + (i % 3) * 46 + (i / 3) * 22, 450 - (i / 3) * 36)
		_oval(at, 23, 21, WOOD)
		draw_circle(at, 10, WOOD_LIGHT)


func _slate() -> void:
	_stroke(Vector2(180, 120), Vector2(325, 60), WOOD_LIGHT, 4.0)
	_stroke(Vector2(470, 120), Vector2(325, 60), WOOD_LIGHT, 4.0)
	draw_circle(Vector2(325, 60), 8, IRON)
	_box(130, 110, 390, 300, WOOD)
	_box(150, 130, 350, 260, Color(0.14, 0.17, 0.18))
	var chalk := Color(0.85, 0.87, 0.84, 0.9)
	_writing(205, 165, 250, 1, 1, chalk)
	_stroke(Vector2(200, 180), Vector2(450, 180), chalk)
	for row in 4:
		var y := 220.0 + row * 42.0
		_writing(180, y, 110, 1, 1, chalk)
		for dot in 9:
			draw_circle(Vector2(300 + dot * 12, y + 4), 1.5, chalk)
		_writing(415, y, 65, 1, 1, chalk)
	_box(110, 430, 430, 14, WOOD_LIGHT)
	_box(450, 436, 46, 10, Color(0.93, 0.93, 0.9))


func _sack() -> void:
	_poly([Vector2(250, 150), Vector2(400, 150), Vector2(465, 250), Vector2(490, 420), Vector2(440, 480), Vector2(210, 480), Vector2(160, 420), Vector2(185, 250)], Color(0.66, 0.54, 0.35))
	_oval(Vector2(325, 148), 92, 34, Color(0.5, 0.4, 0.25))
	_oval(Vector2(325, 145), 72, 22, SEED.darkened(0.25))
	for i in 90:
		var p := Vector2(262 + fposmod(i * 47.0, 126.0), 132 + fposmod(i * 13.0, 26.0))
		_stroke(p, p + Vector2(7, 2 - (i % 5)), SEED.lightened(0.2), 3.0)
	_box(225, 275, 200, 95, Color(0.76, 0.66, 0.46))
	_writing(245, 300, 160, 1, 1, Color(0.35, 0.08, 0.05))
	_writing(245, 322, 160, 1, 1, Color(0.35, 0.08, 0.05))
	_writing(285, 348, 90, 1, 1, Color(0.35, 0.08, 0.05))
	for i in 60:
		var p := Vector2(460 + fposmod(i * 31.0, 110.0), 440 + fposmod(i * 17.0, 36.0))
		_stroke(p, p + Vector2(6, 3 - (i % 6)), SEED, 3.0)


func _mask() -> void:
	draw_circle(Vector2(260, 70), 9, IRON)
	_stroke(Vector2(260, 70), Vector2(255, 130), LEATHER, 6.0)
	_stroke(Vector2(190, 200), Vector2(90, 150), LEATHER, 16.0)
	_stroke(Vector2(195, 290), Vector2(100, 380), LEATHER, 16.0)
	_box(130, 155, 30, 28, GOLD.darkened(0.35))
	_poly([Vector2(180, 140), Vector2(300, 115), Vector2(385, 180), Vector2(450, 280), Vector2(560, 440), Vector2(430, 410), Vector2(340, 345), Vector2(230, 350), Vector2(165, 260)], LEATHER.lightened(0.12))
	_stroke(Vector2(300, 190), Vector2(550, 432), LEATHER.darkened(0.3), 3.0)
	for lens in [Vector2(250, 220), Vector2(350, 215)]:
		draw_circle(lens, 40, GOLD.darkened(0.4))
		draw_circle(lens, 31, Color(0.45, 0.55, 0.55))
		draw_circle(lens + Vector2(-10, -10), 8, Color(0.9, 0.95, 0.95, 0.5))
	draw_polyline(PackedVector2Array([Vector2(224, 205), Vector2(244, 222), Vector2(250, 214), Vector2(278, 240)]), INK, 2.5, true)
	_sprig(Vector2(505, 420), Vector2(590, 455))
	for i in 45:
		var p := Vector2(455 + fposmod(i * 29.0, 75.0), 385 + fposmod(i * 19.0, 42.0))
		_stroke(p, p + Vector2(5, 3), SEED.lightened(0.15), 2.5)


func _bench() -> void:
	_box(50, 420, 550, 30, WOOD)
	_box(80, 450, 24, 80, WOOD.darkened(0.2))
	_box(545, 450, 24, 80, WOOD.darkened(0.2))
	var liquids := [Color(0.3, 0.5, 0.25), Color(0.5, 0.2, 0.4), Color(0.6, 0.45, 0.15)]
	for i in 3:
		var x := 90.0 + i * 62.0
		var neck := 180.0 + (i % 2) * 45.0
		_box(x + 11, neck, 18, 90, Color(0.6, 0.7, 0.68, 0.8))
		_oval(Vector2(x + 20, 365), 30, 52, Color(0.6, 0.7, 0.68, 0.8))
		_oval(Vector2(x + 20, 385), 25, 29, liquids[i])
		_box(x + 9, neck - 14, 22, 14, WOOD_LIGHT)
	_stroke(Vector2(545, 215), Vector2(520, 320), WOOD_LIGHT, 13.0)
	_poly([Vector2(480, 300), Vector2(590, 300), Vector2(570, 415), Vector2(500, 415)], Color(0.5, 0.48, 0.42))
	_oval(Vector2(535, 300), 55, 15, LEAF.darkened(0.15))
	_poly([Vector2(300, 345), Vector2(505, 335), Vector2(520, 418), Vector2(290, 420)], PAPER)
	_writing(325, 362, 160, 5, 12)
	for i in 4:
		var c := Vector2(487, 372 + i * 12)
		_stroke(c - Vector2(0, 5), c + Vector2(0, 5), Color(0.4, 0.05, 0.03))
		_stroke(c - Vector2(4, 1), c + Vector2(4, -1), Color(0.4, 0.05, 0.03))


func _brazier() -> void:
	for x in [220.0, 430.0]:
		_stroke(Vector2(x, 340), Vector2(x + (x - 325) * 0.4, 480), IRON, 16.0)
	_stroke(Vector2(325, 360), Vector2(325, 480), IRON, 16.0)
	_oval(Vector2(325, 240), 170, 52, IRON.lightened(0.1))
	_oval(Vector2(325, 240), 145, 40, Color(0.36, 0.35, 0.34))
	for i in 60:
		draw_circle(Vector2(200 + fposmod(i * 53.0, 250.0), 220 + fposmod(i * 23.0, 38.0)), 3.0 + i % 6, Color(0.55, 0.54, 0.52).darkened((i % 4) * 0.15))
	_poly([Vector2(340, 170), Vector2(435, 185), Vector2(420, 255), Vector2(398, 238), Vector2(378, 262), Vector2(355, 240), Vector2(325, 250)], Color(0.55, 0.43, 0.25))
	_writing(352, 195, 65, 3, 13)
	draw_polyline(PackedVector2Array([Vector2(325, 250), Vector2(355, 240), Vector2(378, 262), Vector2(398, 238), Vector2(420, 255)]), INK, 7.0, true)
	var rim: Array = []
	for i in 17:
		var a := PI - PI * i / 16.0
		rim.append(Vector2(325 + cos(a) * 170, 240 + sin(a) * 52))
	rim.append_array([Vector2(474, 372), Vector2(176, 372)])
	_poly(rim, IRON)
	for i in 7:
		_stroke(Vector2(210 + i * 38, 300), Vector2(220 + i * 35, 365), IRON.lightened(0.25), 5.0)


## An open account book, for the two ledgers.
func _open_book(y: float) -> void:
	_box(85, y - 15, 480, 270, LEATHER)
	_poly([Vector2(105, y), Vector2(322, y + 18), Vector2(322, y + 235), Vector2(105, y + 220)], PAPER)
	_poly([Vector2(328, y + 18), Vector2(545, y), Vector2(545, y + 220), Vector2(328, y + 235)], PAPER.lightened(0.05))
	_writing(130, y + 45, 165, 8, 22, INK.lightened(0.25))
	_writing(352, y + 45, 130, 8, 22)


func _mira() -> void:
	_stroke(Vector2(30, 40), Vector2(620, 40), WOOD, 12.0)
	for i in 7:
		var x := 60.0 + i * 88.0
		if i < 3 or i > 4:
			_stroke(Vector2(x, 45), Vector2(x, 70), LINEN, 2.0)
			_sprig(Vector2(x, 68), Vector2(x + 8, 150 + (i % 3) * 14))
	_open_book(180)
	for i in 5:
		_oval(Vector2(540, 485 - i * 8), 26, 9, Color(0.72, 0.68, 0.56))


func _library() -> void:
	for i in 14:
		var x := 40.0 + i * 33.0
		_box(x, 20 + (i * 13) % 30, 28, 110 - (i * 13) % 30, [LEATHER, BRICK, Color(0.16, 0.26, 0.4), LEAF.darkened(0.2)][i % 4])
	_box(25, 130, 485, 14, WOOD)
	_open_book(180)
	var ink := Color(0.35, 0.08, 0.05)
	_stroke(Vector2(505, 235), Vector2(505, 253), ink, 2.5)
	_stroke(Vector2(497, 241), Vector2(513, 241), ink, 2.5)
	_oval(Vector2(505, 280), 12, 6, LEAF)
	for row in 3:
		var base := Vector2(505, 335 + row * 24)
		for k in [-1, 0, 1]:
			_stroke(base, base + Vector2(k * 9, -17), ink, 2.0)
			draw_circle(base + Vector2(k * 9, -17), 3.0, ink)
		_stroke(base + Vector2(-5, -6), base + Vector2(5, -6), ink, 2.5)
	_oval(Vector2(565, 160), 24, 30, IRON)
	_poly([Vector2(558, 135), Vector2(535, 80), Vector2(528, 35), Vector2(558, 66), Vector2(572, 135)], LINEN)


func _loaf() -> void:
	_box(60, 410, 530, 60, Color(0.5, 0.47, 0.42))
	_poly([Vector2(130, 390), Vector2(260, 365), Vector2(420, 370), Vector2(560, 400), Vector2(500, 430), Vector2(180, 430)], LINEN.darkened(0.08))
	_oval(Vector2(325, 320), 175, 100, BREAD)
	_oval(Vector2(290, 292), 105, 45, BREAD.lightened(0.14))
	for i in 3:
		_stroke(Vector2(200 + i * 48, 330), Vector2(225 + i * 48, 270), BREAD.darkened(0.35), 6.0)
	_poly([Vector2(165, 340), Vector2(325, 360), Vector2(490, 335), Vector2(500, 395), Vector2(325, 425), Vector2(160, 395)], LINEN)
	_poly([Vector2(300, 220), Vector2(350, 220), Vector2(368, 420), Vector2(285, 420)], LINEN.lightened(0.05))
	_oval(Vector2(325, 220), 34, 22, LINEN)
	_poly([Vector2(318, 210), Vector2(270, 160), Vector2(300, 150)], LINEN)
	_poly([Vector2(334, 210), Vector2(386, 165), Vector2(355, 150)], LINEN)
	_sprig(Vector2(335, 232), Vector2(405, 125))
