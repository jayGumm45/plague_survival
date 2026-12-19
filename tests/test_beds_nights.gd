extends Node
## Headless check of the beds (sleeping) and the per-night variation of
## villagers, for every level, or just one:
##
##   godot --headless --path . res://tests/test_beds_nights.tscn
##   godot --headless --path . res://tests/test_beds_nights.tscn -- level=secret
##
## level = original | hard | secret. Prints a summary table of beds and of
## where each villager stands on each night.

const LEVEL_SCENES := {
	"original": "res://scenes/levels/Village.tscn",
	"hard": "res://scenes/levels/Village_Hard.tscn",
	"secret": "res://scenes/levels/Village_Secret.tscn",
}

var failures := 0
var warnings := 0


func check(cond: bool, msg: String) -> void:
	if cond:
		print("PASS ", msg)
	else:
		failures += 1
		printerr("FAIL ", msg)


func warn(msg: String) -> void:
	warnings += 1
	print("WARN ", msg)


func _ready() -> void:
	await get_tree().process_frame
	UIManager.show_story_intro = false
	UIManager.skip_intro()
	var only := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("level="):
			only = arg.substr(6)
	for level_id in LEVEL_SCENES:
		if only == "" or only == level_id:
			await _test_level(level_id)
	print("RESULT failures=%d warnings=%d" % [failures, warnings])
	get_tree().quit(1 if failures > 0 else 0)


func _space_query(world: Node3D, shape: Shape3D, xf: Transform3D, exclude: Array[RID]) -> Array[Dictionary]:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = xf
	q.collision_mask = 1
	q.exclude = exclude
	return world.get_world_3d().direct_space_state.intersect_shape(q, 16)


func _describe(col: Node) -> String:
	var d := str(col.name)
	if col is Node3D:
		d += "@" + str((col as Node3D).global_position.snapped(Vector3(0.1, 0.1, 0.1)))
		for ch in col.get_children():
			if ch is CollisionShape3D and ch.shape is BoxShape3D:
				d += " box" + str((ch.shape as BoxShape3D).size.snapped(Vector3(0.1, 0.1, 0.1)))
				break
	return d


func _test_level(level_id: String) -> void:
	print("\n===== LEVEL ", level_id, " =====")
	LevelManager.set_current(level_id)
	GameManager.reset()
	JournalManager.reset()
	var level: Node3D = load(LEVEL_SCENES[level_id]).instantiate()
	add_child(level)
	for i in 6:
		await get_tree().physics_frame
	await get_tree().process_frame

	# ------------------------------------------------------------ beds
	var beds := get_tree().get_nodes_in_group("bed")
	print("beds in level: ", beds.size())
	check(beds.size() >= 5, "%s has plenty of beds (%d)" % [level_id, beds.size()])
	var tree_id := DialogueDatabase.bed_tree_id()
	var bed_tree := DialogueDatabase.get_object_tree(tree_id)
	check(not bed_tree.is_empty(), "bed tree exists: " + tree_id)
	var actions := []
	for c in bed_tree.get("start", {}).get("choices", []):
		actions.append(c.get("action", ""))
	check("rest_for" in actions and "rest_until" in actions, "sleeping offers rest_for and rest_until")
	for bed in beds:
		var cs: CollisionShape3D = bed.get_child(0)
		var box: BoxShape3D = cs.shape
		var small := BoxShape3D.new()
		# Only the part of the bed above the floor slab (building floors are
		# thin collision slabs a few cm thick), and a little inside its edges.
		small.size = Vector3(box.size.x - 0.2, 0.25, box.size.z - 0.2)
		var hits := _space_query(level, small, (bed.global_transform * cs.transform).translated_local(Vector3(0, 0.1, 0)), [bed.get_rid()])
		var blockers: Array[String] = []
		for h in hits:
			var col: Object = h["collider"]
			if col is Node and (col as Node).is_in_group("npc"):
				continue
			blockers.append(_describe(col as Node))
		check(blockers.is_empty(), "bed at %s is clear of walls/furniture %s" % [str(bed.global_position.snapped(Vector3(0.1, 0.1, 0.1))), str(blockers)])
		check(bed.has_method("interact") and bed.is_in_group("interactable"), "bed is interactable")
	if not beds.is_empty():
		var b = beds[0]
		UIManager.start_dialogue(b.display_name, DialogueDatabase.get_object_tree(tree_id), b)
		check(UIManager.dialogue_panel.visible, "interacting with a bed opens the sleep menu")
		UIManager.close_dialogue()
		var t0 := GameManager.game_hours
		UIManager.rest_for(1.0)
		await get_tree().create_timer(2.6).timeout
		check(GameManager.game_hours - t0 >= GameManager.MIN_REST_HOURS - 0.01, "sleeping skips at least four hours")
		GameManager.reset()

	# ------------------------------------------------------------ nights
	var npcs := get_tree().get_nodes_in_group("npc")
	var positions := {}   # npc_id -> [pos night1, pos night2, pos night3]
	var presents := {}
	var panel = UIManager.dialogue_panel
	var moved_or_changed := 0
	var full_variants := 0
	for night in [1, 2, 3]:
		GameManager.game_hours = 6.0 + 24.0 * (night - 1) + 16.0  # 22:00
		check(GameManager.is_night() and GameManager.get_night_number() == night, "clock set to night %d" % night)
		for npc in npcs:
			npc._apply_schedule()
		for i in 3:
			await get_tree().physics_frame
		for npc in npcs:
			var id: String = npc.npc_id
			if not positions.has(id):
				positions[id] = []
				presents[id] = []
			positions[id].append(npc.position)
			presents[id].append(npc.visible)
			if npc.visible:
				var cap := CapsuleShape3D.new()
				cap.radius = 0.32
				cap.height = 1.6
				var xf := Transform3D(Basis(), npc.global_position + Vector3(0, 0.9, 0))
				var hits := _space_query(level, cap, xf, [npc.get_rid()])
				var blockers: Array[String] = []
				for h in hits:
					var col: Object = h["collider"]
					if col is Node and (col as Node).is_in_group("npc"):
						continue
					blockers.append(_describe(col as Node))
				if not blockers.is_empty():
					var entry := NightSchedule.get_override(level_id, id, night)
					var msg := "night %d: %s stands clear of solid geometry %s at %s" % [night, id, str(blockers), str(npc.global_position)]
					if entry.has("pos"):
						check(false, msg)   # a spot we chose: must be clear
					else:
						warn(msg)           # the scene's own spot: pre-existing
			# The opening node for this night exists and every link in the merged tree resolves.
			var tree := DialogueDatabase.get_tree(id)
			if tree.is_empty():
				continue
			panel.open(npc.display_name, tree, npc)
			var start_id: String = panel._start_node
			check(tree.has(start_id) or start_id == "start" and tree.has("start"), "%s night %d opens on '%s'" % [id, night, start_id])
			panel.close()
			for nid in tree:
				for c in tree[nid].get("choices", []):
					if c.has("next"):
						check(tree.has(c["next"]) or c["next"] == "start", "%s/%s -> %s resolves" % [id, nid, c["next"]])
					for key in ["requires_clue", "requires_any_clue", "requires_not_clue", "give_clue"]:
						if c.has(key):
							var v = c[key]
							for cid in (v if v is Array else [v]):
								check(JournalManager.CLUE_DB.has(cid), "clue exists: " + str(cid))
				if tree[nid].has("give_clue"):
					check(JournalManager.CLUE_DB.has(tree[nid]["give_clue"]), "clue exists: " + str(tree[nid]["give_clue"]))

	print("\n--- where everyone is (n1 | n2 | n3), '-' = gone ---")
	for npc in npcs:
		var id: String = npc.npc_id
		var cells := []
		for n in 3:
			cells.append(("%d,%d" % [roundi(positions[id][n].x), roundi(positions[id][n].z)]) if presents[id][n] else "-")
		var vary := false
		if positions[id][0] != positions[id][1] or positions[id][1] != positions[id][2] \
				or presents[id][0] != presents[id][1] or presents[id][1] != presents[id][2]:
			vary = true
		var tree := DialogueDatabase.get_tree(id)
		var texts := []
		for n in [1, 2, 3]:
			var key := "night%d" % n
			if tree.has(key):
				texts.append(String(tree[key].get("text", "")))
		var distinct_lines: bool = texts.size() == 3 and texts[0] != texts[1] and texts[1] != texts[2] and texts[0] != texts[2]
		if vary or distinct_lines:
			moved_or_changed += 1
		if distinct_lines:
			full_variants += 1
		print("%-22s %-14s %-14s %-14s  moves:%s  3 distinct lines:%s" % [id, cells[0], cells[1], cells[2], str(vary), str(distinct_lines)])
		# Anyone who can be accused (they have an accuse option) must have
		# different lines on each night.
		var accusable := false
		for nid in tree:
			for c in tree[nid].get("choices", []):
				if c.get("action", "") == "accuse":
					accusable = true
		if accusable:
			check(distinct_lines, "%s (a suspect) says something different on each of the three nights" % id)
			check(vary, "%s (a suspect) is somewhere different on at least one night" % id)
	print("villagers who change by night: %d of %d; with three distinct lines: %d" % [moved_or_changed, npcs.size(), full_variants])
	level.queue_free()
	await get_tree().process_frame
	GameManager.reset()
