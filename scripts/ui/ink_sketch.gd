extends Control
## Little pen sketches in the journal's margins: a likeness of each villager,
## or a mark for the kind of entry. `subject` is a suspect id, or one of
## "evidence", "testimony", "book".

const INK := Color(0.2, 0.12, 0.07)
const WASH := Color(0.45, 0.28, 0.13, 0.16)

var subject: String = "":
	set(value):
		subject = value
		queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(110, 110)
	size = custom_minimum_size


func _line(points: Array, width: float = 2.0) -> void:
	draw_polyline(PackedVector2Array(points), INK, width, true)


func _ring(center: Vector2, radius: float, width: float = 2.0) -> void:
	draw_arc(center, radius, 0, TAU, 32, INK, width, true)


func _draw() -> void:
	if subject == "":
		return
	draw_circle(Vector2(55, 57), 50, WASH)
	match subject:
		"evidence":
			_ring(Vector2(47, 46), 26, 3.0)
			_line([Vector2(66, 65), Vector2(92, 92)], 7.0)
			draw_arc(Vector2(47, 46), 18, PI, PI * 1.5, 10, INK, 1.0, true)
		"testimony":
			_line([Vector2(18, 28), Vector2(92, 28), Vector2(92, 72), Vector2(52, 72), Vector2(32, 92), Vector2(36, 72), Vector2(18, 72), Vector2(18, 28)])
			for i in 3:
				_line([Vector2(28, 40 + i * 11), Vector2(82 - i * 8, 40 + i * 11)], 1.2)
		"book":
			_line([Vector2(55, 34), Vector2(38, 26), Vector2(14, 30), Vector2(14, 82), Vector2(38, 78), Vector2(55, 86),
				Vector2(72, 78), Vector2(96, 82), Vector2(96, 30), Vector2(72, 26), Vector2(55, 34), Vector2(55, 86)])
			for i in 4:
				_line([Vector2(22, 41 + i * 9), Vector2(46, 43 + i * 9)], 1.0)
				_line([Vector2(64, 43 + i * 9), Vector2(88, 41 + i * 9)], 1.0)
		_:
			_draw_person()


func _draw_person() -> void:
	# Head, face and shoulders are shared; each villager adds their own touch.
	_ring(Vector2(55, 45), 19)
	draw_circle(Vector2(48, 43), 2.0, INK)
	draw_circle(Vector2(62, 43), 2.0, INK)
	_line([Vector2(55, 45), Vector2(53, 52), Vector2(57, 52)], 1.2)
	_line([Vector2(49, 57), Vector2(61, 57)], 1.2)
	_line([Vector2(18, 103), Vector2(26, 76), Vector2(44, 66), Vector2(66, 66), Vector2(84, 76), Vector2(92, 103)])
	match subject:
		"aldric":
			draw_arc(Vector2(55, 45), 22, PI * 0.8, PI * 1.25, 10, INK, 5.0, true)
			draw_arc(Vector2(55, 45), 22, PI * 1.75, PI * 2.2, 10, INK, 5.0, true)
			_line([Vector2(55, 74), Vector2(55, 96)], 3.0)
			_line([Vector2(47, 81), Vector2(63, 81)], 3.0)
		"mira":
			_line([Vector2(30, 66), Vector2(32, 32), Vector2(55, 18), Vector2(78, 32), Vector2(80, 66)])
			_line([Vector2(82, 98), Vector2(96, 74)])
			for p in [Vector2(86, 90), Vector2(91, 82), Vector2(96, 74)]:
				_ring(p + Vector2(-6, -3), 4, 1.2)
		"tomas":
			_line([Vector2(24, 33), Vector2(86, 31)], 3.0)
			_line([Vector2(40, 31), Vector2(44, 16), Vector2(68, 16), Vector2(71, 31)])
			draw_arc(Vector2(55, 55), 14, 0.2, PI - 0.2, 10, INK, 3.0, true)
			_line([Vector2(95, 40), Vector2(95, 100)], 3.0)
			_line([Vector2(87, 26), Vector2(103, 26), Vector2(101, 42), Vector2(95, 46), Vector2(89, 42), Vector2(87, 26)])
		"beatrice":
			_line([Vector2(34, 40), Vector2(40, 24), Vector2(55, 19), Vector2(70, 24), Vector2(76, 40), Vector2(34, 40)])
			_line([Vector2(76, 38), Vector2(88, 52), Vector2(74, 50)])
			draw_arc(Vector2(55, 94), 17, PI, TAU, 14, INK, 2.0, true)
			_line([Vector2(38, 94), Vector2(72, 94)])
		"edgar":
			_line([Vector2(37, 32), Vector2(41, 8), Vector2(69, 8), Vector2(73, 32), Vector2(37, 32)])
			draw_arc(Vector2(55, 60), 8, 0.3, PI - 0.3, 8, INK, 1.5, true)
			_line([Vector2(87, 66), Vector2(87, 78), Vector2(78, 96), Vector2(104, 96), Vector2(95, 78), Vector2(95, 66)])
		"anselm":
			draw_arc(Vector2(55, 45), 27, PI * 0.75, PI * 2.25, 24, INK, 3.0, true)
			_ring(Vector2(48, 43), 6, 1.2)
			_ring(Vector2(62, 43), 6, 1.2)
			_line([Vector2(40, 80), Vector2(70, 80), Vector2(70, 100), Vector2(40, 100), Vector2(40, 80)])
			_line([Vector2(46, 80), Vector2(46, 100)])
		"hal":
			_line([Vector2(40, 55), Vector2(48, 52), Vector2(55, 55), Vector2(62, 52), Vector2(70, 55)], 3.0)
			draw_arc(Vector2(55, 37), 17, PI * 1.15, PI * 1.85, 10, INK, 4.0, true)
			_line([Vector2(76, 74), Vector2(76, 98), Vector2(94, 98), Vector2(94, 74), Vector2(76, 74)])
			draw_arc(Vector2(94, 85), 8, -PI * 0.5, PI * 0.5, 10, INK, 2.0, true)
