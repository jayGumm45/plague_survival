extends Control
## Close-up examination of a piece of evidence: a large drawing of the thing
## with ringed details to click. Looking costs nothing extra; only the
## telling detail writes the clue, taken from the object's tree in
## DialogueDatabase so the facts live in one place.

signal closed

const Manuscript := preload("res://scripts/ui/manuscript.gd")
const CloseUpArt := preload("res://scripts/ui/close_up_art.gd")

const FRAME := Vector2(1100, 580)
const ART := Rect2(430, 20, 650, 540)
const SPOT_RADIUS := 30.0

## object id -> { title, intro, spots: [{at, name, text}] }
## A spot with "key": true shows the tree's own text and grants its clue.
## "night" overrides apply after dark.
const VIEWS: Dictionary = {
	"oven": {
		"title": "The Bread Oven",
		"intro": "The great domed oven of the bakery.",
		"spots": [
			{"at": Vector2(325, 300), "name": "The oven mouth", "key": true},
			{"at": Vector2(520, 410), "name": "The peel", "text": "A long wooden paddle for drawing loaves, worn pale at the grip."},
			{"at": Vector2(130, 430), "name": "The woodpile", "text": "Split beech, stacked dry and ready."},
		],
	},
	"delivery_slate": {
		"title": "The Chalk Slate",
		"intro": "A slate hung on the bakery wall, crowded with chalk.",
		"spots": [
			{"at": Vector2(325, 250), "name": "The list of names", "key": true},
			{"at": Vector2(470, 440), "name": "The chalk", "text": "A stub of chalk worn nearly to nothing."},
			{"at": Vector2(325, 75), "name": "The cord", "text": "Twisted hemp over an iron nail. The slate is often taken down."},
		],
	},
	"caraway_sack": {
		"title": "A Sack of Seed",
		"intro": "A plump sack slumped by the bakery wall.",
		"spots": [
			{"at": Vector2(325, 320), "name": "The stencil", "key": true},
			{"at": Vector2(325, 130), "name": "The open neck", "text": "Small ridged seeds, with a sharp, sweet smell."},
			{"at": Vector2(500, 450), "name": "The spill", "text": "A trail of seed across the floor, trodden flat."},
		],
	},
	"beaked_mask": {
		"title": "The Beaked Mask",
		"intro": "A leather mask on a nail, staring at nothing.",
		"spots": [
			{"at": Vector2(470, 370), "name": "The stuffed beak", "key": true},
			{"at": Vector2(250, 220), "name": "The cracked lens", "text": "A round pane of glass, split across from rim to rim."},
			{"at": Vector2(150, 170), "name": "The straps", "text": "Cracked leather and a tarnished buckle."},
		],
	},
	"edgar_bench": {
		"title": "Edgar's Workbench",
		"intro": "A cluttered bench that reeks of something bitter.",
		"spots": [
			{"at": Vector2(420, 380), "name": "The notes", "key": true},
			{"at": Vector2(150, 250), "name": "The flasks", "text": "Cloudy glass, each with a skin of dark residue."},
			{"at": Vector2(530, 280), "name": "The mortar", "text": "Crusted green. Nobody has scoured it in weeks."},
		],
	},
	"brazier": {
		"title": "The Iron Brazier",
		"intro": "A brazier near the altar, long gone cold.",
		"spots": [
			{"at": Vector2(380, 215), "name": "The charred corner", "key": true},
			{"at": Vector2(230, 230), "name": "The ashes", "text": "Soft grey flakes. Some still hold the shape of pages."},
			{"at": Vector2(325, 440), "name": "The iron legs", "text": "Black iron, furred with old soot."},
		],
	},
	"mira_ledger": {
		"title": "Mira's Ledger",
		"intro": "An account book left open among drying herbs.",
		"spots": [
			{"at": Vector2(420, 300), "name": "The entries", "key": true},
			{"at": Vector2(130, 100), "name": "The hanging herbs", "text": "Bunches tied head-down to dry. The air is thick with them."},
			{"at": Vector2(540, 470), "name": "The coins", "text": "A few clipped pennies, counted into a short stack."},
		],
	},
	"bread_doorstep": {
		"title": "The Loaf on the Step",
		"intro": "Something left on the step of a crossed house.",
		"spots": [
			{"at": Vector2(325, 200), "name": "The knot", "key": true},
			{"at": Vector2(200, 330), "name": "The crust", "text": "Golden and split along the top. Still warm to the touch."},
			{"at": Vector2(480, 380), "name": "The cloth", "text": "Plain linen, washed thin and very clean."},
		],
	},
	"library_ledger": {
		"title": "The Lending Ledger",
		"intro": "The library's record of who has borrowed what.",
		"spots": [
			{"at": Vector2(430, 290), "name": "The borrowers' marks", "key": true},
			{"at": Vector2(220, 290), "name": "The older leaf", "text": "Months of loans in fading ink, most signed with a simple mark."},
			{"at": Vector2(545, 90), "name": "The quill", "text": "A goose quill, freshly cut, standing in its horn of ink."},
		],
	},
}

var _id: String = ""
var _node_id: String = "start"
var _frame: Control
var _art: Control
var _title: Label
var _body: Label
var _found: Label
var _scroll: ScrollContainer
var _seen: Dictionary = {}
var _hover: int = -1


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.02, 0.01, 0.82)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_frame = Control.new()
	_frame.size = FRAME
	_frame.pivot_offset = FRAME * 0.5
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.draw.connect(_draw_frame)
	add_child(_frame)

	_art = CloseUpArt.new()
	_art.position = ART.position
	_art.size = ART.size
	_art.mouse_filter = Control.MOUSE_FILTER_STOP
	_art.gui_input.connect(_on_art_input)
	_frame.add_child(_art)
	var rings := Control.new()
	rings.name = "Rings"
	rings.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rings.size = ART.size
	rings.draw.connect(_draw_rings.bind(rings))
	_art.add_child(rings)

	_title = _label(Rect2(34, 30, 350, 90), 32, Manuscript.RUBRIC, Manuscript.blackletter())
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.position = Vector2(34, 128)
	_scroll.size = Vector2(350, 330)
	_frame.add_child(_scroll)
	_body = Label.new()
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_font_override("font", Manuscript.serif())
	_body.add_theme_font_size_override("font_size", 17)
	_body.add_theme_color_override("font_color", Manuscript.INK)
	_scroll.add_child(_body)
	_found = _label(Rect2(34, 464, 350, 40), 13, Color(0.45, 0.28, 0.14), Manuscript.serif())

	var back := Button.new()
	back.text = "Step back  (Esc)"
	back.position = Vector2(34, 512)
	back.size = Vector2(350, 40)
	back.focus_mode = Control.FOCUS_NONE
	back.add_theme_font_override("font", Manuscript.serif())
	for state in ["normal", "hover", "pressed"]:
		var wax := StyleBoxFlat.new()
		wax.bg_color = Color(0.68, 0.12, 0.09) if state == "hover" else Color(0.5, 0.08, 0.06)
		wax.set_corner_radius_all(8)
		back.add_theme_stylebox_override(state, wax)
	back.pressed.connect(func(): closed.emit())
	_frame.add_child(back)


func _label(rect: Rect2, font_size: int, color: Color, font: Font) -> Label:
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	_frame.add_child(l)
	l.position = rect.position
	l.size = rect.size
	return l


func has_view(object_id: String) -> bool:
	return VIEWS.has(object_id)


func spot_count() -> int:
	return VIEWS[_id].spots.size() if VIEWS.has(_id) else 0


func open(object_id: String) -> void:
	_id = object_id
	var tree := DialogueDatabase.get_object_tree(object_id)
	_node_id = "night" if GameManager.is_night() and tree.has("night") else "start"
	_seen.clear()
	_hover = -1
	_art.subject = object_id
	_art.night = GameManager.is_night()
	_art.queue_redraw()
	_title.text = VIEWS[object_id].title
	_body.text = VIEWS[object_id].intro + "\n\nClick a ringed detail to look closer."
	_found.text = ""
	visible = true
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.25)
	AudioManager.play("page", 0.8, -8.0)


## Looks closely at one detail.
func examine(index: int) -> void:
	if index < 0 or index >= spot_count():
		return
	var spot: Dictionary = VIEWS[_id].spots[index]
	_seen[index] = true
	_scroll.scroll_vertical = 0
	var text: String = spot.get("text", "")
	_found.text = ""
	if spot.get("key", false):
		var node: Dictionary = DialogueDatabase.get_object_tree(_id)[_node_id]
		text = node.get("text", "")
		# A record that runs over the page is shown whole.
		var tree := DialogueDatabase.get_object_tree(_id)
		if tree.has("p2"):
			text += "\n\n" + tree.p2.text
		if node.has("give_clue"):
			var fresh := JournalManager.add_clue(node["give_clue"])
			_found.text = "Written in your journal." if fresh else "Already written in your journal."
	_body.text = "%s\n\n%s" % [spot.name, text]
	AudioManager.play("quill", 1.2, -14.0)


func _spot_at(point: Vector2) -> int:
	for i in spot_count():
		if point.distance_to(VIEWS[_id].spots[i].at) <= SPOT_RADIUS + 8.0:
			return i
	return -1


func _on_art_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_hover = _spot_at(event.position)
		_art.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _hover >= 0 else Control.CURSOR_ARROW
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		examine(_spot_at(event.position))


func _process(_delta: float) -> void:
	if not visible:
		return
	_frame.position = ((size - FRAME) * 0.5).floor()
	var fit := minf(1.0, minf(size.x / (FRAME.x + 20.0), size.y / (FRAME.y + 20.0)))
	_frame.scale = Vector2(fit, fit)
	_art.get_node("Rings").queue_redraw()


func _draw_frame() -> void:
	var r := Rect2(Vector2.ZERO, FRAME)
	_frame.draw_rect(Rect2(Vector2(8, 12), FRAME), Color(0, 0, 0, 0.45))
	_frame.draw_rect(r, Manuscript.PARCHMENT)
	_frame.draw_rect(r.grow(-8), Manuscript.GOLD, false, 3.0)
	_frame.draw_rect(r.grow(-14), Manuscript.RUBRIC, false, 1.0)
	_frame.draw_rect(ART.grow(5), Manuscript.GOLD)
	_frame.draw_rect(ART.grow(2), Manuscript.INK)


func _draw_rings(rings: Control) -> void:
	var t := Time.get_ticks_msec() * 0.004
	for i in spot_count():
		var spot: Dictionary = VIEWS[_id].spots[i]
		var seen: bool = _seen.has(i)
		var pulse := 0.0 if seen else 3.0 * sin(t + i * 1.7)
		var color := Color(0.75, 0.75, 0.7, 0.45) if seen else Color(1.0, 0.86, 0.42, 0.95)
		if i == _hover:
			color = Color(1.0, 0.97, 0.8)
			var font := Manuscript.serif()
			var width := font.get_string_size(spot.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
			var at := Vector2(clampf(spot.at.x - width * 0.5, 8.0, ART.size.x - width - 8.0), spot.at.y - SPOT_RADIUS - 16.0)
			rings.draw_rect(Rect2(at + Vector2(-6, -17), Vector2(width + 12, 23)), Color(0.08, 0.05, 0.02, 0.85))
			rings.draw_string(font, at, spot.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, color)
		rings.draw_arc(spot.at, SPOT_RADIUS + pulse, 0, TAU, 40, Color(0, 0, 0, 0.5), 5.0, true)
		rings.draw_arc(spot.at, SPOT_RADIUS + pulse, 0, TAU, 40, color, 2.5, true)
