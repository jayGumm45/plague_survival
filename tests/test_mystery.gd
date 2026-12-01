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

	await _test_clock_and_stamina(village)

	# Death at dawn of day 4
	GameManager.reset(); JournalManager.reset()
	GameManager.advance_time(GameManager.END_HOURS - GameManager.START_HOURS - 0.1)
	check(GameManager.state == GameManager.State.PLAYING and GameManager.get_current_day() == 3, "alive just before dawn of day 4")
	GameManager.advance_time(0.2)
	check(GameManager.state == GameManager.State.LOST, "dead at dawn of day 4")

	print("RESULT failures=%d" % failures)
	get_tree().quit(1 if failures else 0)


## The clock keeps running during menus; stamina is spent by actions and
## refilled by rests that always skip at least four hours.
func _test_clock_and_stamina(village: Node) -> void:
	GameManager.reset(); JournalManager.reset(); UIManager.reset_ui()
	await get_tree().process_frame

	# -- the clock never pauses for menus/dialogue ------------------------
	var t0 := GameManager.game_hours
	GameManager.set_input_locked(true)
	GameManager._process(2.5)
	check(is_equal_approx(GameManager.game_hours - t0, 2.5 / GameManager.REAL_SECONDS_PER_GAME_HOUR), "clock runs while input is locked (dialogue/journal open)")
	GameManager.set_input_locked(false)
	t0 = GameManager.game_hours
	GameManager.clock_paused = true
	GameManager._process(5.0)
	check(GameManager.game_hours == t0, "clock holds only while the rest fade runs")
	GameManager.clock_paused = false

	# -- stamina: spend, refuse, restore ---------------------------------
	check(GameManager.stamina == GameManager.MAX_STAMINA, "starts with full stamina")
	check(GameManager.spend_stamina(GameManager.COST_TALK) and GameManager.stamina == GameManager.MAX_STAMINA - GameManager.COST_TALK, "spending stamina")
	GameManager.spend_stamina(GameManager.stamina - 3.0)
	check(not GameManager.spend_stamina(5.0) and is_equal_approx(GameManager.stamina, 3.0), "can't spend more than you have (nothing is taken)")
	check(not UIManager.try_spend_stamina(GameManager.COST_TALK), "exhausted: action refused")

	# talking to someone costs stamina and is refused when exhausted
	var beatrice = village.get_node("NPCs/Beatrice")
	var cot = village.get_node("RestSpots/TavernCot")
	beatrice.interact(null)
	check(not UIManager.dialogue_panel.visible, "exhausted: can't start a conversation")
	check(cot.get_stamina_cost() == 0.0 and village.get_node("RestSpots/ChurchPew").get_stamina_cost() == 0.0, "rest spots are free to use")
	GameManager.restore_stamina(GameManager.MIN_REST_HOURS)
	check(GameManager.stamina == GameManager.MAX_STAMINA, "four hours of rest fully restores stamina")
	beatrice.interact(null)
	check(UIManager.dialogue_panel.visible and is_equal_approx(GameManager.stamina, GameManager.MAX_STAMINA - GameManager.COST_TALK), "talking opens the dialogue and costs stamina")
	check(UIManager.is_talking_with(beatrice), "NPC knows it is being talked to")
	UIManager.close_dialogue()

	# -- resting always skips at least four hours -------------------------
	var panel = UIManager.dialogue_panel
	check(panel._choice_available({"action": "rest_until", "hours": 20.0}), "'sleep until nightfall' offered when it's far off")
	GameManager.advance_time(GameManager.hours_until(17.0))
	check(not panel._choice_available({"action": "rest_until", "hours": 20.0}), "'sleep until nightfall' hidden when under four hours away")
	GameManager.spend_stamina(60.0)
	t0 = GameManager.game_hours
	UIManager.rest_for(1.0)  # asks for one hour; must give four
	while UIManager._resting:
		await get_tree().process_frame
	# (a frame or so of normal clock time may follow the rest -- hence the tolerance)
	check(absf((GameManager.game_hours - t0) - GameManager.MIN_REST_HOURS) < 0.05, "a short rest still skips at least four hours")
	check(GameManager.stamina == GameManager.MAX_STAMINA, "rest restores stamina")
	check(not GameManager.clock_paused, "clock resumes after resting")

	# -- every villager has a body, every building a sign + floating label
	for npc in get_tree().get_nodes_in_group("npc"):
		check(npc.get_node_or_null("Rig") != null, "character rig for " + npc.npc_id)
	var decor = village.get_node("Decor")
	check(decor._float_labels.size() >= 21 and decor._swingers.size() >= 12, "floating labels and swinging signs built (%d / %d)" % [decor._float_labels.size(), decor._swingers.size()])
	for b in ["Church", "Bakery", "Tavern", "Library", "Smithy"]:
		check(decor.get_node(b).find_children("*", "Label3D", true, false).size() >= 4, "%s has lintel, sign and label text" % b)

	GameManager.reset(); UIManager.reset_ui()
