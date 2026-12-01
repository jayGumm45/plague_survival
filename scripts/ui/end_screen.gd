extends Control

@onready var title_label: Label = $Center/Panel/Margin/VBox/TitleLabel
@onready var subtitle_label: Label = $Center/Panel/Margin/VBox/SubtitleLabel
@onready var restart_button: Button = $Center/Panel/Margin/VBox/RestartButton


func _ready() -> void:
	restart_button.pressed.connect(_on_restart_pressed)


func show_result(won: bool) -> void:
	var found := JournalManager.get_discovered_clue_ids().size()
	var total := JournalManager.get_total_clue_count()
	var wrong := JournalManager.get_total_failed_accusations()
	var stats := "\n\nClues found: %d of %d     Wrong accusations: %d" % [found, total, wrong]
	if won:
		title_label.text = "Cured"
		subtitle_label.text = ("%s presses a stoppered vial into your hands. It tastes of bitter root and, faintly, of bread. " +
			"By the next dawn your fever has broken. You found the plague doctor in time -- and you will keep their secret.") % GameManager.cured_by
		subtitle_label.text += "\n\nDay %d, %s" % [mini(GameManager.get_current_day(), GameManager.TOTAL_DAYS), GameManager.get_clock_string()] + stats
	else:
		title_label.text = "The Plague Claims You"
		subtitle_label.text = "The third night ends. You never learned who walked behind the beaked mask, and the fever does not wait for answers." + stats


func _on_restart_pressed() -> void:
	GameManager.reset()
	JournalManager.reset()
	UIManager.reset_ui()
	get_tree().reload_current_scene()
