extends Control
## One leaf of an illuminated manuscript: a parchment page with a ruled gold
## border, a miniature painting across the top, a blackletter heading and a
## chronicle-style body with a red drop capital. Used by the story intro and
## the victory screen. Everything is drawn in code.

const PAGE := Vector2(880, 610)
const MINIATURE := Rect2(60, 40, 760, 210)

const PARCHMENT := Color(0.87, 0.78, 0.59)
const INK := Color(0.17, 0.1, 0.05)
const RUBRIC := Color(0.55, 0.1, 0.07)
const GOLD := Color(0.83, 0.64, 0.2)
const LAPIS := Color(0.13, 0.2, 0.46)
const VERDIGRIS := Color(0.24, 0.38, 0.24)

const Miniature := preload("res://scripts/ui/miniature.gd")

var miniature: Control
var _heading: Label
var _body: RichTextLabel
var _footer: Label
var _spots: Array = []


## A blackletter face if the system has one, else an old-style serif.
static func blackletter() -> Font:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Old English Text MT", "UnifrakturMaguntia", "Luminari", "Book Antiqua", "serif"])
	return f


static func serif() -> Font:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Palatino Linotype", "Book Antiqua", "Palatino", "Garamond", "serif"])
	return f


func _init() -> void:
	size = PAGE
	custom_minimum_size = PAGE
	pivot_offset = PAGE * 0.5
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1348
	for i in 70:
		_spots.append([Vector2(rng.randf_range(10, PAGE.x - 10), rng.randf_range(10, PAGE.y - 10)),
			rng.randf_range(2.0, 26.0), rng.randf_range(0.02, 0.07)])

	miniature = Miniature.new()
	miniature.position = MINIATURE.position
	miniature.size = MINIATURE.size
	add_child(miniature)

	_heading = Label.new()
	_heading.position = Vector2(60, 262)
	_heading.size = Vector2(760, 56)
	_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_heading.add_theme_font_override("font", blackletter())
	_heading.add_theme_font_size_override("font_size", 40)
	_heading.add_theme_color_override("font_color", RUBRIC)
	add_child(_heading)

	_body = RichTextLabel.new()
	_body.position = Vector2(80, 326)
	_body.size = Vector2(720, 220)
	_body.bbcode_enabled = true
	_body.scroll_active = false
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_theme_font_override("normal_font", serif())
	_body.add_theme_font_size_override("normal_font_size", 19)
	_body.add_theme_color_override("default_color", INK)
	add_child(_body)

	_footer = Label.new()
	_footer.position = Vector2(60, 560)
	_footer.size = Vector2(760, 24)
	_footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_footer.add_theme_font_override("font", serif())
	_footer.add_theme_font_size_override("font_size", 14)
	_footer.add_theme_color_override("font_color", Color(0.45, 0.28, 0.14))
	add_child(_footer)


## `body` may use BBCode. Its first letter becomes the red drop capital.
func set_page(picture: String, heading: String, body: String, footer: String = "") -> void:
	miniature.picture = picture
	miniature.queue_redraw()
	_heading.text = heading
	_body.text = "[dropcap font_size=62 color=#8c1a12 margins=0,0,8,-8]%s[/dropcap]%s" % [body.substr(0, 1), body.substr(1)]
	_footer.text = footer


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, PAGE)
	draw_rect(Rect2(Vector2(10, 14), PAGE), Color(0, 0, 0, 0.45))
	draw_rect(r, PARCHMENT)
	for s in _spots:
		draw_circle(s[0], s[1], Color(0.45, 0.28, 0.1, s[2]))
	# Age darkening towards the edges.
	for i in 14:
		draw_rect(r.grow(-i * 2.0), Color(0.36, 0.2, 0.06, 0.2 * (1.0 - i / 14.0)), false, 2.0)
	draw_rect(r.grow(-22), GOLD, false, 4.0)
	draw_rect(r.grow(-30), RUBRIC, false, 1.5)
	draw_rect(MINIATURE.grow(7), GOLD)
	draw_rect(MINIATURE.grow(3), LAPIS)
	_vine(Vector2(38, 270), Vector2(38, PAGE.y - 44))
	_vine(Vector2(PAGE.x - 38, 270), Vector2(PAGE.x - 38, PAGE.y - 44))
	for corner in [Vector2(26, 26), Vector2(PAGE.x - 26, 26), Vector2(26, PAGE.y - 26), Vector2(PAGE.x - 26, PAGE.y - 26)]:
		draw_circle(corner, 14.0, GOLD)
		draw_circle(corner, 9.0, LAPIS)
		draw_circle(corner, 4.0, RUBRIC)


## A painted marginal vine with alternating leaves and berries.
func _vine(from: Vector2, to: Vector2) -> void:
	var points := PackedVector2Array()
	var steps := 40
	for i in steps + 1:
		var t := float(i) / steps
		points.append(from.lerp(to, t) + Vector2(sin(t * TAU * 3.0) * 7.0, 0))
	draw_polyline(points, VERDIGRIS, 2.0, true)
	for i in range(2, steps, 4):
		var p := points[i]
		var side := 1.0 if (i / 4) % 2 == 0 else -1.0
		draw_colored_polygon(PackedVector2Array([p, p + Vector2(side * 7, -7), p + Vector2(side * 15, -5), p + Vector2(side * 8, 1)]), VERDIGRIS)
		draw_circle(p + Vector2(-side * 8, 3), 3.0, RUBRIC if i % 8 == 2 else GOLD)
