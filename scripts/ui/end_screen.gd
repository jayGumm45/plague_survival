extends Control

const VictoryScreen := preload("res://scripts/ui/victory_fx.gd")

@onready var backdrop: ColorRect = $Backdrop
@onready var center: CenterContainer = $Center
@onready var title_label: Label = $Center/Panel/Margin/VBox/TitleLabel
@onready var subtitle_label: Label = $Center/Panel/Margin/VBox/SubtitleLabel
@onready var restart_button: Button = $Center/Panel/Margin/VBox/RestartButton

var _victory: Control


func _ready() -> void:
	restart_button.pressed.connect(_on_restart_pressed)


func show_result(won: bool) -> void:
	if is_instance_valid(_victory):
		_victory.queue_free()
	_victory = null
	backdrop.visible = not won
	center.visible = not won
	var found := JournalManager.get_discovered_clue_ids().size()
	var total := JournalManager.get_total_clue_count()
	var wrong := JournalManager.get_total_failed_accusations()
	if not won:
		title_label.text = "The Plague Claims You"
		subtitle_label.text = ("The third night ends. You never learned who walked behind the beaked mask, and the fever does not wait for answers.\n\n" +
			"Clues found: %d of %d     Wrong accusations: %d") % [found, total, wrong]
		return
	_victory = VictoryScreen.new()
	add_child(_victory)
	_victory.restart_requested.connect(_on_restart_pressed)
	_victory.present(GameManager.cured_by, mini(GameManager.get_current_day(), GameManager.TOTAL_DAYS),
		GameManager.get_clock_string(), found, total, wrong, roundi(GameManager.get_hours_remaining()))


func _on_restart_pressed() -> void:
	GameManager.reset()
	JournalManager.reset()
	UIManager.reset_ui()
	get_tree().reload_current_scene()
