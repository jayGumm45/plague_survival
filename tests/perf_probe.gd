extends Node
# Measures node count, draw calls and frame time at a few viewpoints.

func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	var village: Node = load("res://scenes/levels/Village.tscn").instantiate()
	add_child(village)
	print("PERF load_ms=", Time.get_ticks_msec() - t0)
	var cam := Camera3D.new()
	add_child(cam)
	cam.make_current()
	village.get_node("Player").process_mode = Node.PROCESS_MODE_DISABLED
	UIManager.hud.visible = false
	print("PERF nodes=", get_tree().get_node_count())
	var spots := [
		["square", Vector3(0, 1.7, 9), Vector3(0, 1.5, -20)],
		["church_inside", Vector3(2, 1.6, -26), Vector3(2, 1.8, -38)],
		["overview", Vector3(0, 40, 60), Vector3(0, 0, 0)],
		["tavern_inside", Vector3(-30, 1.6, -5), Vector3(-30, 1.5, -12)],
	]
	for s in spots:
		cam.look_at_from_position(s[1], s[2], Vector3.UP)
		for i in 40:
			await get_tree().process_frame
		var ft := 0.0
		var n := 60
		var t1 := Time.get_ticks_msec()
		for i in n:
			await get_tree().process_frame
		ft = float(Time.get_ticks_msec() - t1) / float(n)
		print("PERF ", s[0], " frame_ms=", snappedf(ft, 0.1), " draws=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
				" prims=", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), " objs=", Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
	get_tree().quit()
