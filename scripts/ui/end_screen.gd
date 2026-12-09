extends Control

const VictoryScreen := preload("res://scripts/ui/victory_fx.gd")
const DeathFx := preload("res://scripts/ui/death_fx.gd")

@onready var backdrop: ColorRect = $Backdrop
@onready var center: CenterContainer = $Center
@onready var title_label: Label = $Center/Panel/Margin/VBox/TitleLabel
@onready var subtitle_label: Label = $Center/Panel/Margin/VBox/SubtitleLabel
@onready var restart_button: Button = $Center/Panel/Margin/VBox/RestartButton
@onready var change_level_button: Button = $Center/Panel/Margin/VBox/ChangeLevelButton

var _victory: Control
var _death_fx: Control


func _ready() -> void:
	restart_button.pressed.connect(_on_restart_pressed)
	change_level_button.pressed.connect(_on_change_level_pressed)


func show_result(won: bool) -> void:
	if is_instance_valid(_victory):
		_victory.queue_free()
	_victory = null
	if is_instance_valid(_death_fx):
		_death_fx.queue_free()
	_death_fx = null
	backdrop.color = Color(0.0, 0.0, 0.0, 0.8)
	title_label.modulate = Color(1, 1, 1, 1)
	subtitle_label.modulate = Color(1, 1, 1, 1)
	restart_button.modulate = Color(1, 1, 1, 1)
	backdrop.visible = not won
	center.visible = not won
	var found := JournalManager.get_discovered_clue_ids().size()
	var total := JournalManager.get_total_clue_count()
	var wrong := JournalManager.get_total_failed_accusations()
	if not won:
		title_label.text = "The Plague Claims You"
		subtitle_label.text = ("The third night ends. You never learned who walked behind the beaked mask, and the fever does not wait for answers.\n\n" +
			"Clues found: %d of %d     Wrong accusations: %d") % [found, total, wrong]
		_play_death_sequence()
		return
	_victory = VictoryScreen.new()
	add_child(_victory)
	_victory.restart_requested.connect(_on_restart_pressed)
	_victory.present(GameManager.cured_by, mini(GameManager.get_current_day(), GameManager.TOTAL_DAYS),
		GameManager.get_clock_string(), found, total, wrong, roundi(GameManager.get_hours_remaining()))


## Plays out the moment of death: the backdrop flares fever-red before
## settling to black, the dread overlay (vignette, failing heartbeat, rising
## motes) fades in, the verdict text and button reveal themselves one by
## one, and a dissonant death toll sounds alongside the plain bell the UI
## manager already rings.
func _play_death_sequence() -> void:
	_death_fx = DeathFx.new()
	add_child(_death_fx)

	var settled_backdrop := Color(0.0, 0.0, 0.0, 0.8)
	backdrop.color = Color(0.45, 0.02, 0.02, 0.55)
	title_label.modulate = Color(1, 1, 1, 0)
	subtitle_label.modulate = Color(1, 1, 1, 0)
	restart_button.modulate = Color(1, 1, 1, 0)

	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(backdrop, "color", settled_backdrop, 2.2).set_trans(Tween.TRANS_SINE)
	tween.tween_property(title_label, "modulate", Color(1, 1, 1, 1), 1.4).set_delay(0.6)
	tween.tween_property(subtitle_label, "modulate", Color(1, 1, 1, 1), 1.6).set_delay(1.4)
	tween.tween_property(restart_button, "modulate", Color(1, 1, 1, 1), 1.0).set_delay(2.6)

	AudioManager.play("death_toll", 1.0, -2.0)


func _on_restart_pressed() -> void:
	GameManager.reset()
	JournalManager.reset()
	UIManager.reset_ui()
	get_tree().reload_current_scene()


func _on_change_level_pressed() -> void:
	UIManager.hold_for_level_select()
	GameManager.reset()
	JournalManager.reset()
	UIManager.reset_ui()
	get_tree().change_scene_to_file("res://scenes/ui/LevelSelect.tscn")
