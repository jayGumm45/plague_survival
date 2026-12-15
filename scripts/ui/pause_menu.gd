extends Control
## The pause screen: Esc from free play. Resume, or quit to the level select
## (Q). Built in code like the other overlays.

signal resume_requested
signal quit_requested

const PARCHMENT := Color(0.86, 0.78, 0.6, 1.0)


func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.01, 0.01, 0.82)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(320, 0)
	column.add_theme_constant_override("separation", 14)
	center.add_child(column)

	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Lucida Calligraphy", "Segoe Script", "Apple Chancery", "Palatino Linotype", "serif"])
	var title := Label.new()
	title.text = "Paused"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", font)
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", PARCHMENT)
	column.add_child(title)

	var resume := Button.new()
	resume.text = "Resume  (Esc)"
	resume.custom_minimum_size = Vector2(0, 42)
	resume.pressed.connect(func() -> void: resume_requested.emit())
	column.add_child(resume)

	var quit := Button.new()
	quit.text = "Quit to Menu  (Q)"
	quit.custom_minimum_size = Vector2(0, 42)
	quit.pressed.connect(func() -> void: quit_requested.emit())
	column.add_child(quit)

	var note := Label.new()
	note.text = "The run will be lost."
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.add_theme_font_size_override("font_size", 12)
	note.add_theme_color_override("font_color", Color(0.7, 0.6, 0.5))
	column.add_child(note)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		resume_requested.emit()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_Q:
		quit_requested.emit()
		get_viewport().set_input_as_handled()
