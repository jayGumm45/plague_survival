extends Control
## The very first thing the player sees: pick which village to play. Built
## entirely in code (same approach as IntroScreen/ManuScript) so it needs
## no external art.
##
## Holds `UIManager` off showing the story intro (see
## `UIManager.hold_for_level_select`) until a choice is made, then hands off
## to `UIManager.begin_level()`, which swaps to the chosen scene and starts
## the usual story-pages-then-play flow.

const BG := Color(0.05, 0.03, 0.02, 1.0)
const PARCHMENT := Color(0.86, 0.78, 0.6, 1.0)
const INK := Color(0.19, 0.11, 0.06)
const RUBRIC := Color(0.55, 0.1, 0.07)
const GOLD := Color(0.72, 0.58, 0.28)

var _hand: Font
var _serif: Font


func _ready() -> void:
	# Tell UIManager (an always-present autoload) not to pop the story pages
	# up over this screen -- see the guard in UIManager._show_intro().
	UIManager.hold_for_level_select()
	AudioManager.play_menu_music()

	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	var hand := SystemFont.new()
	hand.font_names = PackedStringArray(["Lucida Calligraphy", "Segoe Script", "Apple Chancery", "Palatino Linotype", "serif"])
	_hand = hand
	var serif := SystemFont.new()
	serif.font_names = PackedStringArray(["Palatino Linotype", "Georgia", "Times New Roman", "serif"])
	_serif = serif

	var backdrop := ColorRect.new()
	backdrop.color = BG
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)

	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(scroll)

	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.custom_minimum_size = Vector2(0, 760)
	scroll.add_child(center)

	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(620, 0)
	column.add_theme_constant_override("separation", 22)
	center.add_child(column)

	var title := Label.new()
	title.text = "Choose Your Village"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", _hand)
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", PARCHMENT)
	column.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "You have three days and the fever. Somewhere among them is the one who can cure you."
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.add_theme_font_override("font", _serif)
	subtitle.add_theme_font_size_override("font_size", 15)
	subtitle.add_theme_color_override("font_color", Color(0.78, 0.7, 0.58))
	column.add_child(subtitle)

	for level in LevelDatabase.LEVELS:
		column.add_child(_build_card(level))


func _build_card(level: Dictionary) -> Control:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.16, 0.12, 0.08, 0.9)
	style.border_color = GOLD if level.get("is_default", false) else Color(0.4, 0.33, 0.22)
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", style)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)

	var head := HBoxContainer.new()
	box.add_child(head)
	var title := Label.new()
	title.text = str(level.get("title", level.get("id")))
	title.add_theme_font_override("font", _hand)
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", RUBRIC)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	if level.get("is_default", false):
		var badge := Label.new()
		badge.text = "DEFAULT"
		badge.add_theme_font_override("font", _serif)
		badge.add_theme_font_size_override("font_size", 11)
		badge.add_theme_color_override("font_color", GOLD)
		head.add_child(badge)

	var subtitle := Label.new()
	subtitle.text = str(level.get("subtitle", ""))
	subtitle.add_theme_font_override("font", _serif)
	subtitle.add_theme_font_size_override("font_size", 13)
	subtitle.add_theme_color_override("font_color", Color(0.72, 0.6, 0.45))
	box.add_child(subtitle)

	var desc := Label.new()
	desc.text = str(level.get("description", ""))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_override("font", _serif)
	desc.add_theme_font_size_override("font_size", 14)
	desc.add_theme_color_override("font_color", PARCHMENT)
	box.add_child(desc)

	var button := Button.new()
	button.text = "Play " + str(level.get("title", level.get("id")))
	button.custom_minimum_size = Vector2(0, 40)
	button.pressed.connect(_on_level_chosen.bind(level))
	box.add_child(button)

	return panel


func _on_level_chosen(level: Dictionary) -> void:
	AudioManager.stop_menu_music()
	LevelManager.set_current(str(level.get("id", "original")))
	UIManager.begin_level(str(level.get("scene_path", "res://scenes/levels/Village.tscn")))


## Defensive: make sure the theme never keeps playing under the in-game
## music if this screen is ever removed by some path other than the button
## above (e.g. a future in-level "return to level select" that re-enters it).
func _exit_tree() -> void:
	AudioManager.stop_menu_music()
