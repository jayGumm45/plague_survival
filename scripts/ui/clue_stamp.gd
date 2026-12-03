extends Control
## "New clue!" moment: a parchment card slides in from the right with a quill
## scratch, then a red wax seal thumps down on it. Several clues queue up.

const CARD_SIZE := Vector2(330, 96)
const TOP := 150.0

var _queue: Array[String] = []
var _card: Panel
var _kind: Label
var _title: Label
var _seal: Panel
var _tween: Tween


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_card = Panel.new()
	_card.size = CARD_SIZE
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.visible = false
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color(0.85, 0.76, 0.57, 0.97)
	paper.border_color = Color(0.38, 0.25, 0.12)
	paper.set_border_width_all(3)
	paper.set_corner_radius_all(4)
	paper.shadow_color = Color(0, 0, 0, 0.55)
	paper.shadow_size = 10
	_card.add_theme_stylebox_override("panel", paper)
	add_child(_card)

	_kind = _label(13, Color(0.5, 0.2, 0.1), Vector2(14, 8), Vector2(240, 20))
	_title = _label(18, Color(0.16, 0.09, 0.03), Vector2(14, 28), Vector2(238, 48))
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var hint := _label(11, Color(0.35, 0.25, 0.15), Vector2(14, 76), Vector2(240, 16))
	hint.text = "Written in your journal  [J]"

	_seal = Panel.new()
	_seal.size = Vector2(54, 54)
	_seal.position = Vector2(CARD_SIZE.x - 66, 22)
	_seal.pivot_offset = _seal.size * 0.5
	_seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var wax := StyleBoxFlat.new()
	wax.bg_color = Color(0.6, 0.08, 0.07)
	wax.border_color = Color(0.38, 0.03, 0.03)
	wax.set_border_width_all(5)
	wax.set_corner_radius_all(27)
	_seal.add_theme_stylebox_override("panel", wax)
	_card.add_child(_seal)
	var mark := Label.new()
	mark.text = "!"
	mark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mark.add_theme_font_size_override("font_size", 26)
	mark.add_theme_color_override("font_color", Color(1.0, 0.82, 0.65))
	_seal.add_child(mark)


func _label(font_size: int, color: Color, pos: Vector2, box: Vector2) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = box
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	_card.add_child(l)
	return l


func push(clue_id: String) -> void:
	_queue.append(clue_id)
	if not _card.visible:
		_show_next()


func clear() -> void:
	_queue.clear()
	if _tween:
		_tween.kill()
	_card.visible = false


func _show_next() -> void:
	if _queue.is_empty():
		_card.visible = false
		return
	var data := JournalManager.get_clue_data(_queue.pop_front())
	_kind.text = "NEW CLUE  -  %s" % JournalManager.KIND_NAMES.get(int(data.get("kind", 0)), "")
	_title.text = data.get("title", "New Clue")
	var shown_x := size.x - CARD_SIZE.x - 18.0
	_card.position = Vector2(size.x + 20.0, TOP)
	_card.visible = true
	_seal.visible = false
	AudioManager.play("quill", randf_range(0.95, 1.05), -6.0)
	# Hurry along if more are waiting.
	var hold := 1.2 if not _queue.is_empty() else 2.6
	_tween = create_tween()
	_tween.tween_property(_card, "position:x", shown_x, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_interval(0.15)
	_tween.tween_callback(func():
		_seal.visible = true
		_seal.scale = Vector2(2.8, 2.8))
	_tween.tween_property(_seal, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_callback(func(): AudioManager.play("stamp", 1.0, -4.0))
	_tween.tween_property(_card, "position:y", TOP + 7.0, 0.05)
	_tween.tween_property(_card, "position:y", TOP, 0.1)
	_tween.tween_interval(hold)
	_tween.tween_property(_card, "position:x", size.x + 20.0, 0.3).set_ease(Tween.EASE_IN)
	_tween.tween_callback(_show_next)
