extends Control
## Heads-up display: the day/time readout with a little sun/moon dial,
## the interact prompt, clue toasts, and big title cards for dawn/nightfall.

const SkyDial := preload("res://scripts/ui/sky_dial.gd")

@onready var day_label: Label = $TopPanel/TopBox/DayLabel
@onready var time_label: Label = $TopPanel/TopBox/TimeLabel
@onready var remain_label: Label = $TopPanel/TopBox/RemainLabel
@onready var top_box: VBoxContainer = $TopPanel/TopBox
@onready var interact_label: Label = $InteractLabel
@onready var toast_label: Label = $ToastLabel
@onready var toast_timer: Timer = $ToastTimer
@onready var fade_overlay: ColorRect = $FadeOverlay
@onready var title_card: Control = $TitleCard
@onready var title_label: Label = $TitleCard/TitleLabel
@onready var subtitle_label: Label = $TitleCard/SubtitleLabel

var _title_tween: Tween


func _ready() -> void:
	toast_label.visible = false
	interact_label.text = ""
	interact_label.visible = false
	toast_timer.timeout.connect(_on_toast_timer_timeout)
	var dial := SkyDial.new()
	top_box.add_child(dial)
	top_box.move_child(dial, 1)


func update_time(_game_hours: float = 0.0) -> void:
	var day := mini(GameManager.get_current_day(), GameManager.TOTAL_DAYS)
	day_label.text = "Day %d of %d" % [day, GameManager.TOTAL_DAYS]
	time_label.text = "%s · %s" % [GameManager.get_clock_string(), GameManager.get_period_name()]
	var nights_left := clampi(GameManager.TOTAL_DAYS - day + 1, 0, GameManager.TOTAL_DAYS)
	if GameManager.is_night():
		if day >= GameManager.TOTAL_DAYS:
			remain_label.text = "The last night"
		else:
			remain_label.text = "Night %d of %d" % [day, GameManager.TOTAL_DAYS]
	elif nights_left <= 1:
		remain_label.text = "Last day -- 1 night remains"
	else:
		remain_label.text = "%d nights remain" % nights_left


func set_interact_prompt(text: String) -> void:
	interact_label.text = ("[E] " + text) if text != "" else ""
	interact_label.visible = text != ""


func show_toast(text: String) -> void:
	if toast_label.visible and toast_label.text != "":
		toast_label.text += "\n" + text
	else:
		toast_label.text = text
	toast_label.visible = true
	toast_timer.start()


func show_clue_toast(title: String) -> void:
	show_toast("New journal entry: %s  (J)" % title)


func show_title_card(title: String, subtitle: String, hold: float = 3.0) -> void:
	title_label.text = title
	subtitle_label.text = subtitle
	if _title_tween:
		_title_tween.kill()
	title_card.modulate.a = 0.0
	_title_tween = create_tween()
	_title_tween.tween_property(title_card, "modulate:a", 1.0, 0.8)
	_title_tween.tween_interval(hold)
	_title_tween.tween_property(title_card, "modulate:a", 0.0, 1.2)


func hide_title_card() -> void:
	if _title_tween:
		_title_tween.kill()
	title_card.modulate.a = 0.0


func _on_toast_timer_timeout() -> void:
	toast_label.visible = false
	toast_label.text = ""
