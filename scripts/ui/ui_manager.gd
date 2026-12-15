extends Node
## Autoload singleton (as a scene): owns the persistent UI layer -- HUD,
## journal, dialogue box and the win/lose screen -- and mediates between
## them and the gameplay autoloads. Any NPC or object can call into this
## directly by its global name, UIManager.

const DAWN_CARDS: Dictionary = {
	2: ["Day Two", "The fever has deepened overnight. Two nights remain."],
	3: ["Day Three", "Your hands shake and your vision swims. This is your last day."],
}
const NIGHT_CARDS: Dictionary = {
	1: ["Night Falls", "The curfew bell rings. The village keeps different company after dark."],
	2: ["The Second Night", "Lanterns gutter in the crossed houses. Somewhere, the bird is walking."],
	3: ["The Last Night", "If you have not found the healer by dawn, you will not see another."],
}

@onready var hud: Control = $CanvasLayer/HUD
@onready var journal_panel: Control = $CanvasLayer/JournalPanel
@onready var dialogue_panel: Control = $CanvasLayer/DialoguePanel
@onready var end_screen: Control = $CanvasLayer/EndScreen

const ClueStamp := preload("res://scripts/ui/clue_stamp.gd")
const FeverFx := preload("res://scripts/ui/fever_fx.gd")
const IntroScreen := preload("res://scripts/ui/intro_screen.gd")
const CloseUp := preload("res://scripts/ui/close_up.gd")
const PauseMenu := preload("res://scripts/ui/pause_menu.gd")

var map_panel: Control
var clue_stamp: Control
var intro_screen: Control
var close_up: Control
var pause_menu: Control
## Whether the clock was already stopped when the pause menu opened.
var _clock_was_paused: bool = false
## Show the story pages before play. Tests turn this off.
var show_story_intro: bool = true
## Set by the level-select screen before its own `_ready()` returns, so the
## deferred `_show_intro()` call below doesn't pop the story pages up over
## the level picker at boot. Cleared again once a level is actually chosen.
var _level_select_active: bool = false
var _journal_open: bool = false
var _resting: bool = false
var _rest_tween: Tween


func _ready() -> void:
	journal_panel.visible = false
	dialogue_panel.visible = false
	end_screen.visible = false
	map_panel = preload("res://scripts/ui/map_panel.gd").new()
	map_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	map_panel.visible = false
	$CanvasLayer.add_child(map_panel)
	$CanvasLayer.move_child(map_panel, journal_panel.get_index())

	# The fever sits under all the UI, so text stays sharp; new-clue cards
	# sit above the menus but below the end screen.
	var fever := FeverFx.new()
	$CanvasLayer.add_child(fever)
	$CanvasLayer.move_child(fever, 0)
	close_up = CloseUp.new()
	$CanvasLayer.add_child(close_up)
	$CanvasLayer.move_child(close_up, journal_panel.get_index())
	close_up.closed.connect(close_close_up)
	clue_stamp = ClueStamp.new()
	$CanvasLayer.add_child(clue_stamp)
	$CanvasLayer.move_child(clue_stamp, end_screen.get_index())

	pause_menu = PauseMenu.new()
	$CanvasLayer.add_child(pause_menu)
	pause_menu.resume_requested.connect(_close_pause)
	pause_menu.quit_requested.connect(func() -> void: return_to_level_select())

	intro_screen = IntroScreen.new()
	$CanvasLayer.add_child(intro_screen)
	intro_screen.finished.connect(_on_intro_finished)

	GameManager.time_changed.connect(hud.update_time)
	GameManager.day_changed.connect(_on_day_changed)
	GameManager.period_changed.connect(_on_period_changed)
	GameManager.game_won.connect(_on_game_won)
	GameManager.game_lost.connect(_on_game_lost)
	JournalManager.clue_discovered.connect(_on_clue_discovered)

	hud.update_time()
	_show_intro.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if _level_select_active or end_screen.visible or intro_screen.visible or _resting or pause_menu.visible:
		return
	if close_up.visible:
		if event.is_action_pressed("ui_cancel"):
			close_close_up()
		return
	if event.is_action_pressed("toggle_map") and not dialogue_panel.visible and not journal_panel.visible:
		map_panel.visible = not map_panel.visible
		_update_lock()
	elif event.is_action_pressed("toggle_journal") and not dialogue_panel.visible and not map_panel.visible:
		_toggle_journal()
	elif event.is_action_pressed("ui_cancel"):
		if dialogue_panel.is_awaiting_verdict():
			return
		if map_panel.visible:
			map_panel.visible = false
			_update_lock()
		elif dialogue_panel.visible:
			close_dialogue()
		elif journal_panel.visible:
			_toggle_journal()
		else:
			_open_pause()


func _open_pause() -> void:
	_clock_was_paused = GameManager.clock_paused
	GameManager.clock_paused = true
	pause_menu.visible = true
	_update_lock()


func _close_pause() -> void:
	pause_menu.visible = false
	GameManager.clock_paused = _clock_was_paused
	_update_lock()


## Called by the level-select screen, before anything else runs, to hold
## off the deferred `_show_intro()` below until a level has been chosen.
func hold_for_level_select() -> void:
	_level_select_active = true
	# GameManager is an autoload, already ticking by default (state starts
	# PLAYING) before any level has even loaded -- without this the in-game
	# clock ran straight through the level-select screen.
	GameManager.clock_paused = true
	# The HUD belongs to a level, not to the menu.
	hud.visible = false


## Leaves a finished run: wipes its state and shows the level select.
func return_to_level_select() -> void:
	pause_menu.visible = false
	hold_for_level_select()
	GameManager.reset()
	JournalManager.reset()
	reset_ui()
	hold_for_level_select()  # the resets above restart the clock
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file("res://scenes/ui/LevelSelect.tscn")


## Switches to `scene_path` (one of the level scenes) and then shows the
## story intro for the freshly-loaded level.
func begin_level(scene_path: String) -> void:
	_level_select_active = false
	hud.visible = true
	get_tree().change_scene_to_file(scene_path)
	call_deferred("_show_intro")


## Opens the story pages, holding the clock until the player has read them.
func _show_intro() -> void:
	if _level_select_active:
		return
	if not show_story_intro:
		GameManager.clock_paused = false
		_show_first_card()
		return
	hud.hide_title_card()
	intro_screen.begin()
	GameManager.clock_paused = true
	_update_lock()


## Ends the story pages at once, without waiting for the player.
func skip_intro() -> void:
	if intro_screen.visible:
		intro_screen.skip()
		_on_intro_finished()


func _on_intro_finished() -> void:
	GameManager.clock_paused = false
	_update_lock()
	AudioManager.play("bell", 1.0, -8.0)
	_show_first_card()


func _show_first_card() -> void:
	hud.show_title_card("Day One", "[E] interact     [J] journal     [M] map", 3.0)


func _toggle_journal() -> void:
	_journal_open = not _journal_open
	journal_panel.visible = _journal_open
	if _journal_open:
		journal_panel.refresh()
	_update_lock()


func start_dialogue(npc_name: String, tree: Dictionary, npc_ref: Node) -> void:
	if _resting or end_screen.visible or intro_screen.visible:
		return
	dialogue_panel.visible = true
	dialogue_panel.open(npc_name, tree, npc_ref)
	_update_lock()
	var player := get_tree().get_first_node_in_group("player")
	if player and npc_ref and npc_ref.has_method("get_face_position"):
		player.focus_on(npc_ref.get_face_position())


func close_dialogue() -> void:
	dialogue_panel.visible = false
	dialogue_panel.close()
	_release_view()
	_update_lock()


func _release_view() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player:
		player.clear_focus()


## Opens the close-up view of an object, if it has one. Returns false so the
## caller can fall back to the dialogue box.
func try_close_up(object_id: String) -> bool:
	if _resting or end_screen.visible or intro_screen.visible or not close_up.has_view(object_id):
		return false
	close_up.open(object_id)
	_update_lock()
	return true


func close_close_up() -> void:
	close_up.visible = false
	_update_lock()


func set_interact_prompt(text: String) -> void:
	hud.set_interact_prompt(text)


func show_toast(text: String) -> void:
	hud.show_toast(text)


## Spends stamina for an action (talking, examining, picking something up).
## Returns false -- after telling the player why -- when they are too tired.
## Callers should simply skip the action when this returns false.
func try_spend_stamina(cost: float) -> bool:
	if GameManager.spend_stamina(cost):
		return true
	show_toast("You are too exhausted. Rest on the tavern cot or a church pew to recover.")
	hud.flash_stamina()
	return false


## True while `npc` is the one the open dialogue box is talking to.
func is_talking_with(npc: Node) -> bool:
	return dialogue_panel.visible and dialogue_panel.get_npc_ref() == npc


## Fades to black, skips game time, fades back in. Any rest lasts at least
## GameManager.MIN_REST_HOURS, and restores stamina in proportion.
func rest_for(hours: float) -> void:
	if _resting or hours <= 0.0:
		return
	hours = maxf(hours, GameManager.MIN_REST_HOURS)
	_resting = true
	GameManager.clock_paused = true
	_update_lock()
	if _rest_tween:
		_rest_tween.kill()
	_rest_tween = create_tween()
	_rest_tween.tween_property(hud.fade_overlay, "color:a", 1.0, 0.8)
	_rest_tween.tween_callback(func():
		GameManager.restore_stamina(hours)
		GameManager.advance_time(hours))
	_rest_tween.tween_interval(0.7)
	_rest_tween.tween_property(hud.fade_overlay, "color:a", 0.0, 0.9)
	_rest_tween.tween_callback(_finish_rest.bind(hours))


func _finish_rest(hours: float) -> void:
	_resting = false
	GameManager.clock_paused = false
	_update_lock()
	if GameManager.state == GameManager.State.PLAYING:
		show_toast("You rested for %d hours and feel restored. It is now %s." % [roundi(hours), GameManager.get_clock_string()])


func reset_ui() -> void:
	_journal_open = false
	_resting = false
	clue_stamp.clear()
	AudioManager.reset()
	dialogue_panel.close()
	GameManager.clock_paused = false
	if _rest_tween:
		_rest_tween.kill()
	hud.fade_overlay.color.a = 0.0
	dialogue_panel.visible = false
	dialogue_panel.close()
	journal_panel.visible = false
	map_panel.visible = false
	end_screen.visible = false
	intro_screen.skip()
	close_up.visible = false
	pause_menu.visible = false
	_release_view()
	hud.set_interact_prompt("")
	hud.update_time()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	GameManager.set_input_locked(false)
	_show_intro()


func _update_lock() -> void:
	var menu_open := dialogue_panel.visible or journal_panel.visible or map_panel.visible or end_screen.visible or intro_screen.visible \
		or close_up.visible or pause_menu.visible
	hud.set_aim_visible(not menu_open)
	GameManager.set_input_locked(menu_open or _resting)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if menu_open else Input.MOUSE_MODE_CAPTURED


func _on_clue_discovered(clue_id: String) -> void:
	clue_stamp.push(clue_id)


func _on_day_changed(day: int) -> void:
	if DAWN_CARDS.has(day):
		hud.show_title_card(DAWN_CARDS[day][0], DAWN_CARDS[day][1])


func _on_period_changed(is_night: bool) -> void:
	if not is_night:
		return
	var day := GameManager.get_current_day()
	if NIGHT_CARDS.has(day):
		hud.show_title_card(NIGHT_CARDS[day][0], NIGHT_CARDS[day][1])


func _on_game_won() -> void:
	_show_end(true)


func _on_game_lost() -> void:
	_show_end(false)


func _show_end(won: bool) -> void:
	dialogue_panel.visible = false
	dialogue_panel.close()
	journal_panel.visible = false
	map_panel.visible = false
	intro_screen.skip()
	close_up.visible = false
	_release_view()
	clue_stamp.clear()
	AudioManager.play("fanfare" if won else "bell", 1.0 if won else 0.6, -4.0)
	hud.hide_title_card()
	end_screen.visible = true
	end_screen.show_result(won)
	_update_lock()
