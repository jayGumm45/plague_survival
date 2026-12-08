extends Control
## The theatre around an accusation: the screen darkens, the accused's name
## looms, three seals track the proofs, and each piece of evidence flies in
## and slams down. Everything here looks the same for right and wrong
## picks -- it must never leak the verdict.

const ROUNDS := 3

var _title: Label
var _name: Label
var _pips: Label
var _card: PanelContainer
var _card_label: Label
var _flash: ColorRect
var _card_tween: Tween
var _fade_tween: Tween


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

	var dark := ColorRect.new()
	dark.color = Color(0.08, 0.0, 0.01, 0.72)
	_full(dark)

	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	box.offset_top = 18.0
	add_child(box)
	_title = _label(box, 18, Color(0.85, 0.7, 0.55))
	_name = _label(box, 40, Color(0.95, 0.25, 0.2))
	_pips = _label(box, 20, Color(0.95, 0.8, 0.5))

	_card = PanelContainer.new()
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.custom_minimum_size = Vector2(380, 54)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.86, 0.77, 0.58)
	style.border_color = Color(0.35, 0.22, 0.1)
	style.set_border_width_all(3)
	style.set_content_margin_all(10)
	style.shadow_color = Color(0, 0, 0, 0.6)
	style.shadow_size = 12
	_card.add_theme_stylebox_override("panel", style)
	add_child(_card)
	_card_label = _label(_card, 18, Color(0.18, 0.1, 0.04))
	_card_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card_label.custom_minimum_size = Vector2(350, 0)
	_card_label.add_theme_constant_override("outline_size", 0)

	_flash = ColorRect.new()
	_flash.color = Color(1, 0.9, 0.8, 0)
	_full(_flash)


func _full(node: Control) -> void:
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(node)


func _label(parent: Node, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 6)
	parent.add_child(l)
	return l


func begin(accused: String) -> void:
	visible = true
	modulate.a = 0.0
	_title.text = "YOU ACCUSE"
	_name.text = accused.to_upper()
	_card.visible = false
	set_proofs(0)
	if _fade_tween:
		_fade_tween.kill()
	_fade_tween = create_tween()
	_fade_tween.tween_property(self, "modulate:a", 1.0, 0.5)


func set_proofs(count: int) -> void:
	var seals: PackedStringArray = []
	for i in ROUNDS:
		seals.append("[X]" if i < count else "[  ]")
	_pips.text = "Proofs laid down:  " + "  ".join(seals)


## Flies a card of evidence up onto the "table", then calls `on_impact`.
func slam(evidence_title: String, on_impact: Callable) -> void:
	if _card_tween:
		_card_tween.kill()
	_card_label.text = evidence_title
	_card.visible = true
	_card.reset_size()
	var rest := Vector2((size.x - _card.size.x) * 0.5, 156.0)
	_card.pivot_offset = _card.size * 0.5
	_card.position = Vector2(rest.x, size.y)
	_card.scale = Vector2(1.8, 1.8)
	_card.rotation = -0.35
	_card_tween = create_tween().set_parallel(true)
	_card_tween.tween_property(_card, "position", rest, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_card_tween.tween_property(_card, "scale", Vector2.ONE, 0.28).set_ease(Tween.EASE_IN)
	_card_tween.tween_property(_card, "rotation", randf_range(-0.05, 0.05), 0.28)
	_card_tween.chain().tween_callback(func():
		_flash.color.a = 0.35
		on_impact.call())
	_card_tween.chain().tween_property(_flash, "color:a", 0.0, 0.3)


func silence() -> void:
	_title.text = "THE VILLAGE HOLDS ITS BREATH..."
	_card.visible = false


func end() -> void:
	if _card_tween:
		_card_tween.kill()
	if _fade_tween:
		_fade_tween.kill()
	_flash.color.a = 0.0
	visible = false
