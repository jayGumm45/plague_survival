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

var _stamina_bar: ProgressBar
var _stamina_text: Label
var _stamina_fill: StyleBoxFlat
var _stamina_tween: Tween
var _stamina_shown: float = GameManager.MAX_STAMINA
var _flash: float = 0.0

var _menu_button: Button
var _menu_button_hovered: bool = false


func _ready() -> void:
	toast_label.visible = false
	interact_label.text = ""
	interact_label.visible = false
	toast_timer.timeout.connect(_on_toast_timer_timeout)
	var dial := SkyDial.new()
	top_box.add_child(dial)
	top_box.move_child(dial, 1)
	_build_stamina_bar()
	_build_menu_button()
	GameManager.stamina_changed.connect(_on_stamina_changed)
	_on_stamina_changed(GameManager.stamina, GameManager.MAX_STAMINA)


func _process(delta: float) -> void:
	# Low stamina pulses; running out of it (a refused action) flashes red.
	_flash = maxf(_flash - delta * 2.0, 0.0)
	var low := _stamina_shown <= GameManager.MAX_STAMINA * 0.2
	var pulse := 0.0
	if low:
		pulse = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008)
	_stamina_bar.modulate = Color(1, 1, 1).lerp(Color(1.6, 0.6, 0.6), maxf(pulse * 0.6, _flash))
	# Only reachable during actual gameplay -- hidden the instant any other
	# panel (journal, map, dialogue, end screen, intro) takes over input.
	_menu_button.visible = not GameManager.input_locked
	if not _menu_button.visible and _menu_button_hovered:
		_on_menu_button_mouse_exited()


## A small, unobtrusive "quit to menu" label tucked in the top-right corner,
## built here (like the stamina bar) so the HUD scene stays untouched. Low
## opacity until hovered so it never competes with the gameplay HUD.
func _build_menu_button() -> void:
	_menu_button = Button.new()
	_menu_button.text = "☰ Return to Main Menu"
	_menu_button.flat = true
	_menu_button.focus_mode = Control.FOCUS_NONE
	_menu_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_menu_button.offset_left = -208.0
	_menu_button.offset_top = 14.0
	_menu_button.offset_right = -14.0
	_menu_button.offset_bottom = 42.0
	_menu_button.add_theme_font_size_override("font_size", 13)
	_menu_button.add_theme_color_override("font_color", Color(0.9, 0.85, 0.75))
	_menu_button.modulate.a = 0.35
	add_child(_menu_button)
	_menu_button.mouse_entered.connect(_on_menu_button_mouse_entered)
	_menu_button.mouse_exited.connect(_on_menu_button_mouse_exited)
	_menu_button.pressed.connect(_on_menu_button_pressed)


## The player's camera look relies on the mouse staying captured, so a click
## would otherwise just spin the view. Release capture for as long as the
## pointer is actually over the button, and restore it the moment it isn't
## (mirrors how the journal/map panels already swap mouse mode in
## UIManager._update_lock).
func _on_menu_button_mouse_entered() -> void:
	_menu_button_hovered = true
	_menu_button.modulate.a = 1.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _on_menu_button_mouse_exited() -> void:
	_menu_button_hovered = false
	_menu_button.modulate.a = 0.35
	if not GameManager.input_locked:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_menu_button_pressed() -> void:
	UIManager.return_to_level_select()


## A small "Stamina" readout under the sky dial: label + number on one
## row, a bar below. Built here so the HUD scene stays untouched.
func _build_stamina_bar() -> void:
	var title := HBoxContainer.new()
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var name_label := Label.new()
	name_label.text = "Stamina"
	name_label.add_theme_font_size_override("font_size", 13)
	name_label.add_theme_color_override("font_color", Color(0.85, 0.8, 0.7))
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_child(name_label)
	_stamina_text = Label.new()
	_stamina_text.add_theme_font_size_override("font_size", 13)
	title.add_child(_stamina_text)
	top_box.add_child(title)

	_stamina_bar = ProgressBar.new()
	_stamina_bar.min_value = 0.0
	_stamina_bar.max_value = GameManager.MAX_STAMINA
	_stamina_bar.show_percentage = false
	_stamina_bar.custom_minimum_size = Vector2(0, 12)
	_stamina_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.08, 0.07, 0.06, 0.9)
	back.border_color = Color(0.45, 0.36, 0.22)
	back.set_border_width_all(1)
	back.set_corner_radius_all(3)
	_stamina_fill = StyleBoxFlat.new()
	_stamina_fill.bg_color = Color(0.45, 0.75, 0.35)
	_stamina_fill.set_corner_radius_all(3)
	_stamina_bar.add_theme_stylebox_override("background", back)
	_stamina_bar.add_theme_stylebox_override("fill", _stamina_fill)
	top_box.add_child(_stamina_bar)


func _on_stamina_changed(value: float, max_value: float) -> void:
	_stamina_text.text = "%d / %d" % [roundi(value), roundi(max_value)]
	if _stamina_tween:
		_stamina_tween.kill()
	_stamina_tween = create_tween()
	_stamina_tween.tween_method(_set_stamina_shown, _stamina_shown, value, 0.35)


func _set_stamina_shown(v: float) -> void:
	_stamina_shown = v
	_stamina_bar.value = v
	var frac := v / GameManager.MAX_STAMINA
	# green -> amber -> red as it drains
	if frac > 0.5:
		_stamina_fill.bg_color = Color(0.85, 0.72, 0.25).lerp(Color(0.45, 0.75, 0.35), (frac - 0.5) * 2.0)
	else:
		_stamina_fill.bg_color = Color(0.8, 0.2, 0.15).lerp(Color(0.85, 0.72, 0.25), frac * 2.0)


## Called when the player tries something they're too tired for.
func flash_stamina() -> void:
	_flash = 1.0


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


## The crosshair and interact prompt step aside while a menu is open.
func set_aim_visible(shown: bool) -> void:
	$Crosshair.visible = shown
	interact_label.modulate.a = 1.0 if shown else 0.0


func set_interact_prompt(text: String) -> void:
	interact_label.text = ("[E] " + text) if text != "" else ""
	interact_label.visible = text != ""


func show_toast(text: String) -> void:
	if toast_label.visible and toast_label.text.contains(text):
		pass  # already showing -- just keep it up a while longer
	elif toast_label.visible and toast_label.text != "":
		toast_label.text += "\n" + text
	else:
		toast_label.text = text
	toast_label.visible = true
	toast_timer.start()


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
