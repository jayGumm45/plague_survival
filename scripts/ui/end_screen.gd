extends Control

const VictoryFx := preload("res://scripts/ui/victory_fx.gd")

@onready var backdrop: ColorRect = $Backdrop
@onready var panel: PanelContainer = $Center/Panel
@onready var vbox: VBoxContainer = $Center/Panel/Margin/VBox
@onready var title_label: Label = $Center/Panel/Margin/VBox/TitleLabel
@onready var subtitle_label: Label = $Center/Panel/Margin/VBox/SubtitleLabel
@onready var restart_button: Button = $Center/Panel/Margin/VBox/RestartButton

var _fx: Control
var _banner: Label
var _stats: Label
var _tween: Tween
var _pulse: Tween


func _ready() -> void:
	restart_button.pressed.connect(_on_restart_pressed)


func _clear_victory() -> void:
	for t in [_tween, _pulse]:
		if t:
			t.kill()
	for n in [_fx, _banner, _stats]:
		if is_instance_valid(n):
			n.queue_free()
	_fx = null
	_banner = null
	_stats = null
	panel.remove_theme_stylebox_override("panel")
	title_label.remove_theme_font_size_override("font_size")
	title_label.remove_theme_color_override("font_color")
	subtitle_label.remove_theme_color_override("font_color")
	title_label.scale = Vector2.ONE
	panel.modulate = Color.WHITE
	panel.scale = Vector2.ONE
	backdrop.visible = true
	restart_button.text = "Try Again"


func show_result(won: bool) -> void:
	_clear_victory()
	var found := JournalManager.get_discovered_clue_ids().size()
	var total := JournalManager.get_total_clue_count()
	var wrong := JournalManager.get_total_failed_accusations()
	if not won:
		title_label.text = "The Plague Claims You"
		subtitle_label.text = ("The third night ends. You never learned who walked behind the beaked mask, and the fever does not wait for answers.\n\n" +
			"Clues found: %d of %d     Wrong accusations: %d") % [found, total, wrong]
		return
	_show_victory(found, total, wrong)


func _show_victory(found: int, total: int, wrong: int) -> void:
	backdrop.visible = false
	_fx = VictoryFx.new()
	_fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_fx)
	move_child(_fx, 0)

	var gold := Color(1.0, 0.84, 0.35)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.12, 0.07, 0.16, 0.93)
	style.border_color = gold
	style.set_border_width_all(4)
	style.set_corner_radius_all(14)
	style.shadow_color = Color(1.0, 0.75, 0.2, 0.45)
	style.shadow_size = 28
	panel.add_theme_stylebox_override("panel", style)

	_banner = Label.new()
	_banner.text = "*  VICTORY  *"
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.add_theme_font_size_override("font_size", 22)
	_banner.add_theme_color_override("font_color", Color(1.0, 0.95, 0.75))
	vbox.add_child(_banner)
	vbox.move_child(_banner, 0)

	title_label.text = "YOU ARE CURED!"
	title_label.add_theme_font_size_override("font_size", 52)
	title_label.add_theme_color_override("font_color", gold)
	subtitle_label.add_theme_color_override("font_color", Color(0.96, 0.92, 0.84))
	subtitle_label.text = ("%s presses a stoppered vial into your hands. It tastes of bitter root and, faintly, of bread.\n\n" +
		"By dawn the fever has broken. You unmasked the plague doctor in time -- and you will keep their secret.") % GameManager.cured_by

	var day := mini(GameManager.get_current_day(), GameManager.TOTAL_DAYS)
	var rating := "A flawless investigation!"
	if wrong >= 3:
		rating = "Hard-won, but you made it."
	elif wrong > 0:
		rating = "Justice, with a few missteps."
	_stats = Label.new()
	_stats.text = "Solved on Day %d at %s   -   %s\nClues found: %d of %d     Wrong accusations: %d\nYou beat the plague with %d hours to spare" % [
		day, GameManager.get_clock_string(), rating, found, total, wrong, roundi(GameManager.get_hours_remaining())]
	_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stats.add_theme_color_override("font_color", Color(1.0, 0.9, 0.6))
	vbox.add_child(_stats)
	vbox.move_child(_stats, restart_button.get_index())
	restart_button.text = "Play Again"

	# Pop in with a bounce, then gently pulse the title.
	await get_tree().process_frame
	panel.pivot_offset = panel.size * 0.5
	panel.scale = Vector2(0.4, 0.4)
	panel.modulate.a = 0.0
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(panel, "scale", Vector2.ONE, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(panel, "modulate:a", 1.0, 0.5)
	title_label.pivot_offset = title_label.size * 0.5
	_pulse = create_tween().set_loops()
	_pulse.tween_property(title_label, "scale", Vector2(1.04, 1.04), 0.9).set_trans(Tween.TRANS_SINE)
	_pulse.tween_property(title_label, "scale", Vector2.ONE, 0.9).set_trans(Tween.TRANS_SINE)


func _on_restart_pressed() -> void:
	GameManager.reset()
	JournalManager.reset()
	UIManager.reset_ui()
	get_tree().reload_current_scene()
