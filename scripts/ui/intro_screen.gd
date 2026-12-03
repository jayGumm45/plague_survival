extends Control
## The opening: a few leaves of a chronicle that set the scene before the
## player rises. Click, Space or E turns the page; Esc skips. The owner
## holds the clock while this is up.

signal finished

const Manuscript := preload("res://scripts/ui/manuscript.gd")

const PAGES: Array = [
	{
		"picture": "ship",
		"heading": "In the Year of Our Lord 1348",
		"body": "In the summer of that year the Great Mortality came ashore. It rode in the holds of merchant ships, and from the harbours it walked inland, town by town, along every road a pedlar knew.\n\nPriests called it the scourge of God. The learned doctors of Paris blamed an ill meeting of the planets, and a corruption of the air. Neither prayer nor learning stopped it.",
	},
	{
		"picture": "village",
		"heading": "How It Came to the Village",
		"body": "At harvest time it reached us. First the rats lay dead in the lanes. Then the miller's boy took the fever.\n\nNow red crosses mark the doors, the bell is tolled so often that the sexton's hands bleed, and Old Tomas digs by lantern light. The lord has barred his gate. No help is coming from beyond the fields.",
	},
	{
		"picture": "physician",
		"heading": "Of the Beaked Healer",
		"body": "Yet some who should have died have lived. They speak, when they dare, of a figure in a bird's mask that comes after dark, and leaves them mending.\n\nTo physic the sick without licence is to invite the rope, or the pyre, should any cry witchcraft. So the healer hides, and the village whispers, and each neighbour points at another.",
	},
	{
		"picture": "candles",
		"heading": "Three Days",
		"body": "This morning you woke with the swelling beneath your arm. You have seen what follows. You have three days, and you will not see a fourth dawn.\n\nFind the healer. Gather what proof you can, from tongues, from rooms and from books. Then name them to their face, and beg for the cure.\n\n[color=#8c1a12]E[/color] speak and examine      [color=#8c1a12]J[/color] journal      [color=#8c1a12]M[/color] map",
	},
]

var _page: Control
var _index: int = 0
var _age: float = 0.0
var _tween: Tween
var _closing: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_page = Manuscript.new()
	add_child(_page)
	visible = false


func begin() -> void:
	visible = true
	modulate.a = 1.0
	_closing = false
	_index = 0
	_show_page()


func skip() -> void:
	if _tween:
		_tween.kill()
	visible = false
	_closing = false


func _show_page() -> void:
	var data: Dictionary = PAGES[_index]
	var last := _index == PAGES.size() - 1
	var turn := "Click or Space to rise from your sickbed" if last else "Click or Space to turn the leaf     -     Esc to skip"
	_page.set_page(data.picture, data.heading, data.body, "%d of %d     -     %s" % [_index + 1, PAGES.size(), turn])
	_age = 0.0
	AudioManager.play("quill", 0.8, -8.0)
	_page.modulate.a = 0.0
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_page, "modulate:a", 1.0, 0.6)


func _process(delta: float) -> void:
	if not visible:
		return
	_age += delta
	_page.position = ((size - _page.size) * 0.5).floor()
	var fit := minf(1.0, minf(size.x / (_page.size.x + 20.0), size.y / (_page.size.y + 20.0)))
	_page.scale = Vector2(fit, fit)
	queue_redraw()


## Candle-lit dark behind the page.
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.03, 0.02))
	var flicker := 1.0 + 0.04 * sin(Time.get_ticks_msec() * 0.011) + 0.03 * sin(Time.get_ticks_msec() * 0.0047)
	for i in 8:
		draw_circle(size * 0.5, size.x * 0.62 * (1.0 - i / 9.0) * flicker, Color(0.8, 0.42, 0.1, 0.028))


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventMouseMotion:
		return
	# Swallow every key and click, so nothing reaches the game underneath.
	get_viewport().set_input_as_handled()
	if _closing or not event.is_pressed() or event.is_echo():
		return
	if event.is_action_pressed("ui_cancel"):
		_finish()
		return
	var click: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT
	if (click or event.is_action_pressed("jump") or event.is_action_pressed("interact") or event.is_action_pressed("ui_accept")) and _age > 0.35:
		advance()


func advance() -> void:
	if _index < PAGES.size() - 1:
		_index += 1
		_show_page()
	else:
		_finish()


func _finish() -> void:
	_closing = true
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 0.0, 0.7)
	_tween.tween_callback(func():
		visible = false
		_closing = false
		finished.emit())
