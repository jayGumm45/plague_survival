extends Control
## Shows one dialogue/object tree from DialogueDatabase at a time, and runs
## the three-round accusation "confrontation" where the player presents
## evidence from their journal.

@onready var name_label: Label = $Center/Panel/Margin/VBox/NameLabel
@onready var text_label: Label = $Center/Panel/Margin/VBox/TextLabel
@onready var scroll: ScrollContainer = $Center/Panel/Margin/VBox/Scroll
@onready var choices_box: VBoxContainer = $Center/Panel/Margin/VBox/Scroll/ChoicesBox

const ConfrontFx := preload("res://scripts/ui/confront_fx.gd")

const CHARS_PER_SECOND := 55.0
const CHARS_PER_BLIP := 3
## Height of the choice list: shorter during an accusation, to leave room
## above the box for the evidence card.
const CHOICES_HEIGHT := 190.0
const CHOICES_HEIGHT_CONFRONT := 130.0
## Voice pitch per villager; anything not listed (books, objects) is silent.
const VOICE_PITCH: Dictionary = {
	"aldric": 0.72, "mira": 1.45, "tomas": 0.6, "beatrice": 1.28, "edgar": 0.95,
	"anselm": 0.82, "hal": 1.08, "agnes": 1.6, "masked_figure": 0.45,
}
## Reactions after each proof. Chosen by round only, so they never hint at
## whether the pick was a good one.
const REACTIONS: Array[String] = [
	"Their eyes rest on it a long moment. Their face gives nothing away.",
	"A murmur runs through the onlookers. They fold their arms and wait.",
]

## Seconds of silence before the verdict. 0 resolves instantly (tests).
var verdict_delay: float = 2.4

var _confront_fx: Control
var _verdict_tween: Tween
var _awaiting_verdict: bool = false
var _reaction: String = ""
var _reveal: float = 0.0
var _typing: bool = false
var _last_blip: int = 0
var _shake: float = 0.0

var _tree: Dictionary = {}
var _npc_ref: Node = null
var _npc_display_name: String = ""
var _start_node: String = "start"
var _confront_picks: Array[String] = []


func _ready() -> void:
	text_label.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	_confront_fx = ConfrontFx.new()
	add_child(_confront_fx)
	move_child(_confront_fx, $Center.get_index())


func _process(delta: float) -> void:
	# The box hugs the bottom of the screen, leaving the speaker's face clear.
	# The choice list is only as tall as it needs to be, up to a limit.
	var limit := CHOICES_HEIGHT_CONFRONT if _confront_fx.visible else CHOICES_HEIGHT
	scroll.custom_minimum_size.y = minf(choices_box.get_combined_minimum_size().y, limit)
	$Center/Panel.reset_size()
	$Center.offset_top = -($Center/Panel.size.y + 16.0)
	var talking_to_person: bool = _npc_ref != null and _npc_ref.has_method("get_face_position")
	$Backdrop.color.a = 0.18 if talking_to_person else 0.45
	if _shake > 0.0:
		_shake = maxf(_shake - delta * 2.5, 0.0)
		$Center.position.x = randf_range(-14.0, 14.0) * _shake
	if not _typing or not visible:
		return
	_reveal += delta * CHARS_PER_SECOND
	var total := text_label.get_total_character_count()
	var shown := mini(int(_reveal), total)
	text_label.visible_characters = shown
	if shown - _last_blip >= CHARS_PER_BLIP:
		_last_blip = shown
		var pitch := _voice_pitch()
		if pitch > 0.0:
			AudioManager.play("blip", pitch * randf_range(0.94, 1.06), -9.0)
	if shown >= total:
		_finish_typing()


## A click, E or Space shows the whole line at once.
func _input(event: InputEvent) -> void:
	if not _typing or not is_visible_in_tree():
		return
	var click: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	if click or event.is_action_pressed("interact") or event.is_action_pressed("jump"):
		_finish_typing()


func _finish_typing() -> void:
	_typing = false
	text_label.visible_characters = -1


func _voice_pitch() -> float:
	if _npc_ref == null or _npc_ref.get("npc_id") == null:
		return 0.0
	return VOICE_PITCH.get(str(_npc_ref.get("npc_id")), 1.0)


func is_awaiting_verdict() -> bool:
	return _awaiting_verdict


func open(npc_name: String, tree: Dictionary, npc_ref: Node) -> void:
	_tree = tree
	_npc_ref = npc_ref
	_npc_display_name = npc_name
	_start_node = "start"
	if GameManager.is_night():
		# A greeting written for this particular night wins, then the generic night one.
		var per_night := "night%d" % GameManager.get_night_number()
		if tree.has(per_night):
			_start_node = per_night
		elif tree.has("night"):
			_start_node = "night"
	_show_node(_start_node)


func get_npc_ref() -> Node:
	return _npc_ref


func close() -> void:
	_end_confrontation()
	_finish_typing()
	_tree = {}
	_npc_ref = null
	_confront_picks.clear()
	_clear_choices()


func _show_node(node_id: String) -> void:
	if node_id == "start":
		node_id = _start_node
	if not _tree.has(node_id):
		UIManager.close_dialogue()
		return

	var node_data: Dictionary = _tree[node_id]
	if node_data.has("give_clue"):
		JournalManager.add_clue(node_data["give_clue"])
	_set_content(node_data.get("speaker", _npc_display_name), node_data.get("text", ""))

	_clear_choices()
	var shown_any := false
	for choice in node_data.get("choices", []):
		if not _choice_available(choice):
			continue
		shown_any = true
		_add_button(choice.get("text", "..."), _on_choice_selected.bind(choice))

	if not shown_any:
		_add_button("(Leave)", UIManager.close_dialogue)


func _set_content(speaker: String, text: String) -> void:
	name_label.text = speaker
	text_label.text = text
	text_label.visible_characters = 0
	_reveal = 0.0
	_last_blip = 0
	_typing = true
	scroll.scroll_vertical = 0


func _clear_choices() -> void:
	for child in choices_box.get_children():
		choices_box.remove_child(child)
		child.queue_free()


func _add_button(text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.pressed.connect(callback)
	choices_box.add_child(button)
	return button


func _choice_available(choice: Dictionary) -> bool:
	if choice.has("requires_clue"):
		var req = choice["requires_clue"]
		var ids: Array = req if req is Array else [req]
		for id in ids:
			if not JournalManager.has_clue(id):
				return false
	if choice.has("requires_any_clue"):
		var any_found := false
		for id in choice["requires_any_clue"]:
			if JournalManager.has_clue(id):
				any_found = true
				break
		if not any_found:
			return false
	if choice.has("requires_not_clue") and JournalManager.has_clue(choice["requires_not_clue"]):
		return false
	if choice.get("requires_night", false) and not GameManager.is_night():
		return false
	if choice.get("requires_day", false) and GameManager.is_night():
		return false
	# Every rest lasts at least MIN_REST_HOURS, so "sleep until X" is only
	# offered when X is at least that far away.
	if choice.get("action", "") == "rest_until" \
			and GameManager.hours_until(float(choice.get("hours", 6.0))) < GameManager.MIN_REST_HOURS:
		return false
	return true


func _on_choice_selected(choice: Dictionary) -> void:
	if choice.has("give_clue"):
		JournalManager.add_clue(choice["give_clue"])

	match choice.get("action", ""):
		"end":
			UIManager.close_dialogue()
			return
		"accuse":
			_start_confrontation()
			return
		"cure":
			UIManager.close_dialogue()
			GameManager.cure_player(_npc_display_name)
			return
		"vanish":
			var npc := _npc_ref
			UIManager.close_dialogue()
			if npc and npc.has_method("vanish"):
				npc.vanish()
			return
		"rest_until":
			UIManager.close_dialogue()
			UIManager.rest_for(GameManager.hours_until(float(choice.get("hours", 6.0))))
			return
		"rest_for":
			UIManager.close_dialogue()
			UIManager.rest_for(float(choice.get("hours", 1.0)))
			return

	var next_id: String = choice.get("next", "")
	if next_id == "":
		UIManager.close_dialogue()
	else:
		_show_node(next_id)


# ---------------------------------------------------------------------------
# Accusation: three rounds, one piece of evidence per round. The verdict is
# only revealed after all three, so a wrong pick never tells the player
# which round they got wrong.
# ---------------------------------------------------------------------------

func _start_confrontation() -> void:
	_confront_picks.clear()
	_reaction = ""
	_confront_fx.begin(_npc_display_name)
	AudioManager.start_heartbeat(0)
	_show_confront_round()


func _withdraw() -> void:
	_end_confrontation()
	_confront_picks.clear()
	_show_node("start")


func _end_confrontation() -> void:
	if _verdict_tween:
		_verdict_tween.kill()
		_verdict_tween = null
	if _awaiting_verdict:
		_awaiting_verdict = false
		GameManager.clock_paused = false
	_confront_fx.end()
	AudioManager.stop_heartbeat()
	_shake = 0.0
	$Center.position.x = 0.0


func _show_confront_round() -> void:
	var round_index := _confront_picks.size()
	var prompts := DialogueDatabase.CONFRONT_PROMPTS
	if round_index >= prompts.size():
		_await_verdict()
		return

	var npc_id := str(_npc_ref.get("npc_id")) if _npc_ref != null else ""
	var pertinent := JournalManager.get_discovered_pertinent_to(npc_id)
	var header := "Accusation -- proof %d of %d" % [round_index + 1, prompts.size()]
	var body: String = prompts[round_index]
	if _reaction != "":
		body = _reaction + "\n\n" + body
	var options: Array[String] = []
	for kind in [JournalManager.Kind.EVIDENCE, JournalManager.Kind.TESTIMONY, JournalManager.Kind.BOOK]:
		for id in pertinent:
			if int(JournalManager.get_clue_data(id).get("kind", 0)) == kind and not _confront_picks.has(id):
				options.append(id)
	if options.is_empty():
		body += "

You have nothing in your journal that bears on %s. Gather more evidence first." % _npc_display_name
	else:
		body += "

Present one piece of evidence concerning %s:" % _npc_display_name
	if round_index > 0:
		body += "

Proof so far: " + ", ".join(_confront_picks.map(func(i): return JournalManager.get_clue_data(i).get("title", i)))
	_set_content("%s  (%s)" % [_npc_display_name, header], body)

	_clear_choices()
	for id in options:
		var data := JournalManager.get_clue_data(id)
		var kind_name: String = JournalManager.KIND_NAMES[int(data.get("kind", 0))]
		var button := _add_button("[%s] %s" % [kind_name, data.get("title", id)], _on_evidence_presented.bind(id))
		button.tooltip_text = data.get("text", "")
	_add_button("Back down -- withdraw the accusation", _withdraw)


func _on_evidence_presented(clue_id: String) -> void:
	_confront_picks.append(clue_id)
	var count := _confront_picks.size()
	_reaction = REACTIONS[count - 1] if count <= REACTIONS.size() else ""
	_confront_fx.set_proofs(count)
	_confront_fx.slam(JournalManager.get_clue_data(clue_id).get("title", clue_id), _on_slam_impact)
	AudioManager.start_heartbeat(mini(count, 2))
	_show_confront_round()


func _on_slam_impact() -> void:
	_shake = 1.0
	AudioManager.play("slam", 1.0, -11.0)


## The held breath between the third proof and the verdict. The clock is
## held too, and the accusation can no longer be backed out of.
func _await_verdict() -> void:
	if verdict_delay <= 0.0:
		_resolve_confrontation()
		return
	_awaiting_verdict = true
	GameManager.clock_paused = true
	_set_content(_npc_display_name, "...")
	_clear_choices()
	_verdict_tween = create_tween()
	_verdict_tween.tween_interval(0.9)
	_verdict_tween.tween_callback(func():
		AudioManager.stop_heartbeat()
		_confront_fx.silence())
	_verdict_tween.tween_interval(verdict_delay)
	_verdict_tween.tween_callback(_resolve_confrontation)


func _resolve_confrontation() -> void:
	var success: bool = _npc_ref != null and _npc_ref.get("is_doctor") == true
	if success:
		var npc_id: String = str(_npc_ref.get("npc_id"))
		var proof := DialogueDatabase.get_doctor_proof(npc_id)
		for i in range(mini(proof.size(), _confront_picks.size())):
			if not (proof[i] as Array).has(_confront_picks[i]):
				success = false
				break

	_end_confrontation()
	if success:
		# No fanfare here: the music belongs to the victory screen, after
		# the confession has been heard out.
		_show_node("confess")
		return
	AudioManager.play("bell", 0.75, -3.0)

	if _npc_ref != null:
		JournalManager.record_failed_accusation(str(_npc_ref.get("npc_id")))
	_show_node("accuse_fail")
	UIManager.show_toast("Word of your accusation spreads. The watch puts you in the stocks -- %d hours lost." % int(GameManager.WRONG_ACCUSATION_PENALTY_HOURS))
	GameManager.advance_time(GameManager.WRONG_ACCUSATION_PENALTY_HOURS)
