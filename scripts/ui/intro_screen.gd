extends Control
## The opening: a few leaves of a chronicle that set the scene before the
## player rises. Click, Space or E turns the page; Esc skips. The owner
## holds the clock while this is up.

signal finished

const Manuscript := preload("res://scripts/ui/manuscript.gd")

## Three settings share the same leaves and the same mechanics, each lit by
## its own dread. Picture ids are reused as-is (they're painted in a flat,
## iconographic style with no single real place in mind, so the same ship
## or the same candle-leaf can stand for any of the three without lying
## about what's drawn) -- see scripts/ui/miniature.gd for what each renders.
const PAGES_ORIGINAL: Array = [
	{
		"picture": "ship",
		"heading": "In the Year of Our Lord 1348",
		"body": "In the summer of that year the Great Mortality came ashore. It rode in the holds of merchant ships, and from the harbours it walked inland, town by town, along every road a pedlar knew, outpacing every rider sent to give warning.\n\nPriests called it the scourge of God. The learned doctors of Paris blamed an ill meeting of the planets, and a corruption of the air. Neither prayer nor learning stopped it, and nothing anyone tried had stopped it yet.",
	},
	{
		"picture": "village",
		"heading": "How It Came to the Village",
		"body": "At harvest time it reached us. First the rats lay dead in the lanes, more each morning than the dogs could find. Then the miller's boy took the fever, and did not rise again.\n\nNow red crosses mark the doors, the bell is tolled so often that the sexton's hands bleed, and Old Tomas digs by lantern light because there is no time left for daylight burials. The lord has barred his gate. No help is coming from beyond the fields, and none of us truly believed it would.",
	},
	{
		"picture": "physician",
		"heading": "Of the Beaked Healer",
		"body": "Yet some who should have died have lived. They speak, when they dare and never above a whisper, of a figure in a bird's mask that comes after dark, and leaves them mending by morning.\n\nTo physic the sick without licence is to invite the rope, or the pyre, should any cry witchcraft. So the healer hides, and the village watches its own shadows, and each neighbour has begun to wonder about another.",
	},
	{
		"picture": "candles",
		"heading": "Three Days",
		"body": "This morning you woke with the swelling beneath your arm. You have seen what follows, in others, too many times to count. You have three days, and you will not see a fourth dawn.\n\nFind the healer before the village finds them first, and the cure is lost with them. Gather what proof you can, from tongues, from rooms and from books. Then name them to their face, and beg for the cure.\n\n[color=#8c1a12]E[/color] speak and examine      [color=#8c1a12]J[/color] journal      [color=#8c1a12]M[/color] map",
	},
]

const PAGES_MESSINA: Array = [
	{
		"picture": "ship",
		"heading": "October, 1347",
		"body": "A dozen Genoese galleys put in at the harbour, limping home from the Black Sea with half their oars unmanned. The crews that could still stand would not meet anyone's eye.\n\nBy the second night, those crews were dying where they lay in the holds, and the ones who went down to help them began dying too. The harbourmaster ordered the ships back out to sea. It was already far too late for that to matter.",
	},
	{
		"picture": "village",
		"heading": "How It Came to the Harbour",
		"body": "Within the week the sickness had climbed up from the quay into the warehouses, the fish market, and the close-packed lanes behind the customs house, where sailors, stevedores and refugees from a dozen ports all slept within arm's reach of one another.\n\nThe archbishop has forbidden any ship to land. Half the town has fled inland already, carrying the plague with them to every village on the road to Catania. Those who stayed board up their shutters and listen for the cart.",
	},
	{
		"picture": "physician",
		"heading": "Of the Hidden Medico",
		"body": "And yet, among the dying, a few do not die. They speak of someone moving through the dark of the warehouses after the watch has passed -- a steady hand, a vial, a face they are told, afterward, not to describe to anyone.\n\nMessina's own physicians fled with the first ships that could outrun the port closure. Whoever is left to heal here does so without licence, without a guild, and without a name worth saying aloud -- because the harbour is already looking for someone to blame for what the sea brought in.",
	},
	{
		"picture": "candles",
		"heading": "Three Days",
		"body": "The swelling rose beneath your arm this morning, in a town that has already buried a tenth of its people. You know, better than most who have ever woken to this, exactly how little time that leaves. Three days, and no fourth dawn over this harbour.\n\nFind the healer before the quay empties further still. Gather what proof you can, from tongues, from rooms and from books. Then name them to their face, and beg for the cure.\n\n[color=#8c1a12]E[/color] speak and examine      [color=#8c1a12]J[/color] journal      [color=#8c1a12]M[/color] map",
	},
]

const PAGES_CAIRO: Array = [
	{
		"picture": "ship",
		"heading": "Winter, 1347",
		"body": "It came up from Alexandria the way bad news always comes up from Alexandria -- by ship, then by river barge, then by the mouths of men who had seen the ports behind them empty out.\n\nBy the time word reached the palace, the caravans from the Delta were already arriving with their drivers dead on the camels' backs. No decree, no quarantine at the city gates, no prayer offered in the great mosques, could call the ships back or the dead to account.",
	},
	{
		"picture": "village",
		"heading": "How It Came to the Quarter",
		"body": "It is winter, and the dying has not slowed the way winter dying should. The qadis cannot keep pace with the burials, nor the muezzins with the names to be remembered in the Friday prayer. In this quarter alone, whole households have gone silent behind their courtyard doors within the same week.\n\nThe Sultan has long since fled north to Siryaqus, and taken his court with him. What governance is left here belongs to the quarter itself -- to its elders, its qadis, and whoever still has the nerve to walk its alleys after dark.",
	},
	{
		"picture": "physician",
		"heading": "Of the Hidden Hakim",
		"body": "Even here, a few who should be dead are not. They speak of a hakim who will not give a name, who comes by a side door or sends word through a child, and who seems to know things the trained physicians of the madrasas do not.\n\nTo practice medicine without a master's blessing, in a quarter this frightened, is to risk being named a charlatan at best and a sorcerer at worst. So the hakim hides inside some far more ordinary trade, and the quarter trades rumour for rumour, each person certain it is someone else's neighbour.",
	},
	{
		"picture": "candles",
		"heading": "Three Days",
		"body": "The swelling rose beneath your arm this morning, in a quarter that has already lost a third of its people this winter. You have watched enough of your neighbours go the same way to know precisely what comes next. You have three days, and this city will not grant you a fourth.\n\nFind the hakim before the quarter's suspicion finds them first. Gather what proof you can, from tongues, from rooms and from books. Then name them to their face, and beg for the cure.\n\n[color=#8c1a12]E[/color] speak and examine      [color=#8c1a12]J[/color] journal      [color=#8c1a12]M[/color] map",
	},
]

const PAGES_BY_LEVEL := {
	"original": PAGES_ORIGINAL,
	"hard": PAGES_MESSINA,
	"secret": PAGES_CAIRO,
}

var PAGES: Array = PAGES_ORIGINAL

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
	PAGES = PAGES_BY_LEVEL.get(LevelManager.current_level_id, PAGES_ORIGINAL)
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
