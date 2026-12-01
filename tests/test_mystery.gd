extends Node
## Headless smoke test: loads the village, walks the clock, and runs
## accusations through the real DialoguePanel.

var failures := 0

func check(cond: bool, msg: String) -> void:
	if cond:
		print("PASS ", msg)
	else:
		failures += 1
		printerr("FAIL ", msg)

func _ready() -> void:
	var village: Node = load("res://scenes/levels/Village.tscn").instantiate()
	add_child(village)
	await get_tree().process_frame
	await get_tree().process_frame

	# Every clue referenced from trees exists, every object tree used by a node exists.
	for npc in get_tree().get_nodes_in_group("npc"):
		check(not DialogueDatabase.get_tree(npc.npc_id).is_empty(), "tree for " + npc.npc_id)
	for node in village.find_children("*", "StaticBody3D", true, false):
		if node.get("tree_id") != null:
			check(not DialogueDatabase.get_object_tree(node.tree_id).is_empty(), "object tree " + node.tree_id)
	var referenced := {}
	for src in [DialogueDatabase._TREES, DialogueDatabase._OBJECTS]:
		for tid in src:
			for nid in src[tid]:
				var n: Dictionary = src[tid][nid]
				if n.has("give_clue"): referenced[n.give_clue] = true
				for c in n.get("choices", []):
					if c.has("give_clue"): referenced[c.give_clue] = true
					for key in ["requires_clue", "requires_any_clue", "requires_not_clue"]:
						if c.has(key):
							var v = c[key]
							for id in (v if v is Array else [v]):
								check(JournalManager.CLUE_DB.has(id), "required clue exists: " + id)
					if c.has("next"):
						check(src[tid].has(c.next) or c.next == "start", "next node %s/%s" % [tid, c.next])
	for id in referenced:
		check(JournalManager.CLUE_DB.has(id), "granted clue exists: " + id)
	for round in DialogueDatabase.DOCTOR_PROOF["beatrice"]:
		for id in round:
			check(JournalManager.CLUE_DB.has(id), "proof clue exists: " + id)
	# Every clue is obtainable somewhere (ring comes from a ClueItem).
	for id in JournalManager.CLUE_DB:
		check(referenced.has(id) or id == "signet_ring", "clue obtainable: " + id)

	var beatrice = village.get_node("NPCs/Beatrice")
	var masked = village.get_node("NPCs/MaskedFigure")
	var edgar = village.get_node("NPCs/Edgar")
	check(beatrice.visible and not masked.visible, "day: Beatrice present, masked figure hidden")
	var edgar_day: Vector3 = edgar.position

	GameManager.advance_time(GameManager.hours_until(21.0))
	await get_tree().process_frame
	check(GameManager.is_night(), "night after advancing to 21:00")
	check(not beatrice.visible and masked.visible, "night: Beatrice gone, masked figure out")
	check(edgar.position != edgar_day, "night: Edgar moved")

	var panel = UIManager.dialogue_panel
	# Masked figure vanishes
	UIManager.start_dialogue(masked.display_name, DialogueDatabase.get_tree("masked_figure"), masked)
	panel._show_node("flee")
	panel._on_choice_selected({"action": "vanish"})
	check(not masked.visible and JournalManager.has_clue("masked_figure"), "masked figure vanished + clue")

	GameManager.advance_time(GameManager.hours_until(8.0))
	await get_tree().process_frame
	check(beatrice.visible and GameManager.get_current_day() == 2, "day 2 morning, Beatrice back")

	# Wrong suspect: Edgar with anything -> penalty
	var t0 := GameManager.game_hours
	UIManager.start_dialogue(edgar.display_name, DialogueDatabase.get_tree("edgar"), edgar)
	panel._start_confrontation()
	for i in 3: panel._on_evidence_presented("masked_figure")
	check(is_equal_approx(GameManager.game_hours - t0, GameManager.WRONG_ACCUSATION_PENALTY_HOURS), "wrong accusation costs time")
	check(GameManager.state == GameManager.State.PLAYING, "still playing after wrong accusation")
	UIManager.close_dialogue()

	# Right suspect, wrong proof -> fail
	UIManager.start_dialogue(beatrice.display_name, DialogueDatabase.get_tree("beatrice"), beatrice)
	panel._start_confrontation()
	panel._on_evidence_presented("library_ledger")
	panel._on_evidence_presented("tomas_burials")
	panel._on_evidence_presented("beaked_mask")
	check(GameManager.state == GameManager.State.PLAYING, "Beatrice with bad proof fails")
	check(JournalManager.get_failed_accusations("beatrice") == 1, "failed accusation recorded")
	UIManager.close_dialogue()

	# Right suspect, right proof -> win
	UIManager.start_dialogue(beatrice.display_name, DialogueDatabase.get_tree("beatrice"), beatrice)
	panel._start_confrontation()
	panel._on_evidence_presented("library_ledger")
	panel._on_evidence_presented("delivery_slate")
	panel._on_evidence_presented("cold_oven")
	check(panel.name_label.text == "Beatrice", "confession shown")
	panel._show_node("confess2")
	panel._on_choice_selected({"action": "cure"})
	check(GameManager.state == GameManager.State.WON, "won with correct proof")

	# Death at dawn of day 4
	GameManager.reset(); JournalManager.reset()
	GameManager.advance_time(GameManager.END_HOURS - GameManager.START_HOURS - 0.1)
	check(GameManager.state == GameManager.State.PLAYING and GameManager.get_current_day() == 3, "alive just before dawn of day 4")
	GameManager.advance_time(0.2)
	check(GameManager.state == GameManager.State.LOST, "dead at dawn of day 4")

	print("RESULT failures=%d" % failures)
	get_tree().quit(1 if failures else 0)
