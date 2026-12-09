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
	# The story pages first: they hold the clock until read or skipped.
	await get_tree().process_frame
	check(UIManager.intro_screen.visible and GameManager.clock_paused, "story intro opens and holds the clock")
	for i in UIManager.intro_screen.PAGES.size():
		UIManager.intro_screen.advance()
	await get_tree().create_timer(1.2).timeout
	check(not UIManager.intro_screen.visible and not GameManager.clock_paused and not GameManager.input_locked, "turning every leaf starts the game")
	UIManager.reset_ui()
	check(UIManager.intro_screen.visible, "a new run shows the story again")
	UIManager.skip_intro()
	check(not UIManager.intro_screen.visible and not GameManager.clock_paused, "story can be skipped")
	UIManager.show_story_intro = false
	GameManager.reset()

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
	# Every clue is obtainable somewhere. A few clues are granted outside any
	# dialogue/object tree's give_clue, so this static scan can't see them:
	# signet_ring, genoa_signet and signet_ring_cairo are picked up via a
	# ClueItem.clue_id placed directly in a level scene; secret_passage is
	# granted by SecretDoor.interact() in level variants that place one.
	for id in JournalManager.CLUE_DB:
		check(referenced.has(id) or id in ["signet_ring", "genoa_signet", "signet_ring_cairo", "secret_passage"], "clue obtainable: " + id)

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
	panel.verdict_delay = 0.0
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


## Footsteps, music, the conversation zoom and the close-up views.
func _test_juice(village: Node) -> void:
	GameManager.reset(); JournalManager.reset(); UIManager.reset_ui()
	var decor = village.get_node("Decor")
	check(decor.surface_at(Vector3(2, 0, 2)) == "cobble", "cobbles in the market square")
	check(decor.surface_at(Vector3(2, 0, -32)) == "stone", "flagstones in the church")
	check(decor.surface_at(Vector3(-30, 0, -8)) == "wood", "boards in the tavern")
	check(decor.surface_at(Vector3(70, 0, 70)) == "grass", "grass beyond the village")
	check(AudioManager.wanted_track() == "music_day", "lute by day")
	GameManager.advance_time(GameManager.hours_until(22.0))
	check(AudioManager.wanted_track() == "music_night", "night music after dark")
	GameManager.advance_time(36.0)
	check(AudioManager.wanted_track() == "music_dread", "dread on the third day")
	GameManager.reset(); UIManager.reset_ui()
	await get_tree().process_frame

	var player = village.get_node("Player")
	var hal = village.get_node("NPCs/Hal")
	var fov: float = player.camera.fov
	hal.interact(player)
	await get_tree().create_timer(0.6).timeout
	check(player.camera.fov < fov - 10.0, "view closes in on a speaker")
	UIManager.close_dialogue()
	await get_tree().create_timer(0.8).timeout
	check(absf(player.camera.fov - fov) < 3.0, "view eases back out")

	# Every close-up grants exactly what its dialogue tree would.
	var view = UIManager.close_up
	for id in view.VIEWS:
		for node_id in ["start", "night"]:
			if node_id == "night" and not DialogueDatabase.get_object_tree(id).has("night"):
				continue
			GameManager.reset(); JournalManager.reset(); UIManager.reset_ui()
			if node_id == "night":
				GameManager.advance_time(GameManager.hours_until(23.0))
			check(UIManager.try_close_up(id) and GameManager.input_locked, "close-up opens: %s (%s)" % [id, node_id])
			var wanted: String = DialogueDatabase.get_object_tree(id)[node_id].get("give_clue", "")
			check(JournalManager.get_discovered_clue_ids().is_empty(), "nothing learned just by looking: " + id)
			for i in view.spot_count():
				view.examine(i)
			check(JournalManager.get_discovered_clue_ids() == ([wanted] if wanted != "" else []), "close-up clue matches: %s (%s)" % [id, node_id])
			UIManager.close_close_up()
	var slate = village.get_node("Clues/DeliverySlate")
	GameManager.reset(); JournalManager.reset(); UIManager.reset_ui()
	slate.interact(player)
	check(view.visible and not UIManager.dialogue_panel.visible, "examining the slate opens the close-up")
	UIManager.close_close_up()
	check(not GameManager.input_locked, "stepping back frees the player")


## The book: sections, unread marks, verdicts and cross-references.
func _test_journal() -> void:
	GameManager.reset(); JournalManager.reset(); UIManager.reset_ui()
	var book = UIManager.journal_panel
	book.refresh()
	for section in 4:
		book.show_section(section)
	check(true, "empty journal opens on every section")
	JournalManager.add_clue("delivery_slate")
	JournalManager.add_clue("cold_oven")
	check(JournalManager.is_unread("delivery_slate") and JournalManager.is_unread("cold_oven"), "new entries are unread")
	book.show_section(0)
	check(not JournalManager.is_unread("cold_oven") and JournalManager.is_unread("delivery_slate"), "opening shows (and reads) the newest entry")
	book.choose("delivery_slate")
	check(not JournalManager.is_unread("delivery_slate"), "choosing an entry reads it")
	book.show_section(book.SUSPECTS_SECTION)
	book.choose("beatrice")
	book._set_mark("beatrice", 2)
	check(JournalManager.get_mark("beatrice") == 2, "verdict recorded from the book")
	book._open_clue("cold_oven")


## With the dramatic pause on, the verdict arrives late, the clock holds
## meanwhile, and Esc can't dodge it.
func _test_verdict_pause(village: Node) -> void:
	GameManager.reset(); JournalManager.reset(); UIManager.reset_ui()
	var panel = UIManager.dialogue_panel
	var edgar = village.get_node("NPCs/Edgar")
	panel.verdict_delay = 0.2
	UIManager.start_dialogue(edgar.display_name, DialogueDatabase.get_tree("edgar"), edgar)
	panel._start_confrontation()
	for i in 3: panel._on_evidence_presented("masked_figure")
	check(panel.is_awaiting_verdict() and GameManager.clock_paused, "verdict is held back, clock held")
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	UIManager._unhandled_input(esc)
	check(panel.visible, "Esc can't dodge a pending verdict")
	await get_tree().create_timer(1.6).timeout
	check(not panel.is_awaiting_verdict() and not GameManager.clock_paused, "verdict delivered, clock resumes")
	check(JournalManager.get_failed_accusations("edgar") == 1, "delayed failure recorded")
	UIManager.close_dialogue()
	panel.verdict_delay = 0.0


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

	_test_journal()
	await _test_juice(village)
	await _test_verdict_pause(village)

	# -- every villager has a body, every building a sign + floating label
	for npc in get_tree().get_nodes_in_group("npc"):
		check(npc.get_node_or_null("Rig") != null, "character rig for " + npc.npc_id)
	var decor = village.get_node("Decor")
	# No floating labels over the buildings any more -- just the graveyard and the square.
	check(decor._float_labels.size() == 1, "only the graveyard keeps a floating label (%d)" % decor._float_labels.size())
	check(decor._swingers.size() >= 12, "every named building has a swinging hanging sign (%d)" % decor._swingers.size())
	for b in ["Church", "Bakery", "Tavern", "Library", "Smithy"]:
		check(decor.get_node(b).find_children("*", "Label3D", true, false).size() >= 3, "%s has a lintel board and a hanging sign with lettering" % b)

	# --- buildings are individual: varied materials, plenty of detail, interiors ---
	var walls := {}
	var roofs := {}
	for h in decor.get_children():
		if h.name.begins_with("House_") or h.name in ["Church", "Bakery", "Tavern", "Library", "Smithy", "Mill", "Stables", "GreatBarn", "ManorHouse", "ApothecaryHouse", "HerbalistHut", "GravediggerShed"] or h.name.begins_with("Cottage_"):
			var wall = h.get_node_or_null("Wall")
			if wall:
				walls[str(wall.material.get_shader_parameter("color_a"))] = true
			check(h.get_child_count() >= 20, "%s is detailed (%d parts)" % [h.name, h.get_child_count()])
	check(walls.size() >= 10, "buildings use at least 10 different wall looks (%d)" % walls.size())
	check(decor.get_node("Church").get_node_or_null("Apse") != null and decor.get_node("Church").get_node_or_null("Tower") != null, "church has an apse and a bell tower")
	for i in range(7):
		check(decor.get_node_or_null("Cottage_%d" % i) != null, "cottage %d built" % i)

	# --- the player can actually walk in through every door ---------------------
	var space: PhysicsDirectSpaceState3D = village.get_world_3d().direct_space_state
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.8
	var npc_rids: Array[RID] = []
	for npc in get_tree().get_nodes_in_group("npc"):
		npc_rids.append(npc.get_rid())
	for b in decor._buildings:
		var broot: Node3D = null
		for c in decor.get_children():
			if c is Node3D and c.has_meta("door_w") and c.position.distance_to(b["origin"]) < 0.01:
				broot = c
				break
		if broot == null:
			continue
		var hz: float = b["size"].z * 0.5
		var pad: float = broot.get_meta("front_pad", 0.0)
		var from: Vector3 = broot.to_global(Vector3(0, 0.95, hz + 2.5 + pad))
		var to: Vector3 = broot.to_global(Vector3(0, 0.95, hz - 1.2))
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = capsule
		q.transform = Transform3D(Basis(), from)
		q.motion = to - from
		q.exclude = npc_rids
		var res := space.cast_motion(q)
		check(res.size() >= 2 and res[0] >= 0.999, "walk through the door of %s (clear to %.0f%%)" % [broot.name, (res[0] if res.size() >= 1 else 0.0) * 100.0])

	# --- trails link every building; nothing is left stranded ------------------
	var td: Dictionary = decor.trail_data
	check(td.has("edges") and td["edges"].size() >= decor._buildings.size(), "trail network built (%d links)" % td.get("edges", []).size())
	var seen := {0: true}
	var changed := true
	while changed:
		changed = false
		for e in td["edges"]:
			if seen.has(e["a"]) != seen.has(e["b"]):
				seen[e["a"]] = true
				seen[e["b"]] = true
				changed = true
	check(seen.size() == td["nodes"].size(), "every doorstep is reachable by trail (%d of %d)" % [seen.size(), td["nodes"].size()])

	# --- rats run around, and scatter from the player --------------------------------
	var rats: Node = decor.get_node("Rats")
	check(rats.get_child_count() >= 10, "rats are about (%d)" % rats.get_child_count())
	var r0: Node3D = rats.get_child(0)
	var p0: Vector3 = r0.global_position
	for i in 90:
		await get_tree().physics_frame
	check(r0.global_position.distance_to(p0) > 0.1 or r0._state == "sniff", "a rat scurries")

	GameManager.reset(); UIManager.reset_ui()
