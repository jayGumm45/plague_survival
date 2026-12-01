extends Control
## Shows one dialogue/object tree from DialogueDatabase at a time, and runs
## the three-round accusation "confrontation" where the player presents
## evidence from their journal.

@onready var name_label: Label = $Center/Panel/Margin/VBox/NameLabel
@onready var text_label: Label = $Center/Panel/Margin/VBox/TextLabel
@onready var scroll: ScrollContainer = $Center/Panel/Margin/VBox/Scroll
@onready var choices_box: VBoxContainer = $Center/Panel/Margin/VBox/Scroll/ChoicesBox

var _tree: Dictionary = {}
var _npc_ref: Node = null
var _npc_display_name: String = ""
var _start_node: String = "start"
var _confront_picks: Array[String] = []


func open(npc_name: String, tree: Dictionary, npc_ref: Node) -> void:
	_tree = tree
	_npc_ref = npc_ref
	_npc_display_name = npc_name
	_start_node = "night" if GameManager.is_night() and tree.has("night") else "start"
	_show_node(_start_node)


func get_npc_ref() -> Node:
	return _npc_ref


func close() -> void:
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
	_show_confront_round()


func _show_confront_round() -> void:
	var round_index := _confront_picks.size()
	var prompts := DialogueDatabase.CONFRONT_PROMPTS
	if round_index >= prompts.size():
		_resolve_confrontation()
		return

	var npc_id := str(_npc_ref.get("npc_id")) if _npc_ref != null else ""
	var pertinent := JournalManager.get_discovered_pertinent_to(npc_id)
	var header := "Accusation -- proof %d of %d" % [round_index + 1, prompts.size()]
	var body: String = prompts[round_index]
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
	_add_button("Back down -- withdraw the accusation", _show_node.bind("start"))


func _on_evidence_presented(clue_id: String) -> void:
	_confront_picks.append(clue_id)
	_show_confront_round()


func _resolve_confrontation() -> void:
	var success: bool = _npc_ref != null and _npc_ref.get("is_doctor") == true
	if success:
		var npc_id: String = str(_npc_ref.get("npc_id"))
		var proof := DialogueDatabase.get_doctor_proof(npc_id)
		for i in range(mini(proof.size(), _confront_picks.size())):
			if not (proof[i] as Array).has(_confront_picks[i]):
				success = false
				break

	if success:
		_show_node("confess")
		return

	if _npc_ref != null:
		JournalManager.record_failed_accusation(str(_npc_ref.get("npc_id")))
	_show_node("accuse_fail")
	UIManager.show_toast("Word of your accusation spreads. The watch puts you in the stocks -- %d hours lost." % int(GameManager.WRONG_ACCUSATION_PENALTY_HOURS))
	GameManager.advance_time(GameManager.WRONG_ACCUSATION_PENALTY_HOURS)
