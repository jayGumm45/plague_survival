extends Node
## Dev tool: renders screenshots of the real Village scene so visual work
## (characters, signs, labels, HUD) can be checked without playing.
##
##   godot --path . res://tests/preview_shots.tscn -- <mode> <out_dir> [building,tags]
##
## Modes:
##   gallery  every villager in a lineup, then close-ups of each
##   village  the building signs and floating labels from the street
##   hud      the HUD with the stamina bar at full / half / low
##   buildings every building: outside (front and 3/4) and inside
##   trails   aerial and street views of the trail network, rats
## Needs a real window (not --headless).

const GALLERY_ORIGIN := Vector3(0, 0, 400)

var _out := ""
var _only: PackedStringArray = PackedStringArray()   # optional building-name filter
var _village: Node
var _cam: Camera3D


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var mode: String = args[0] if args.size() > 0 else "gallery"
	_out = args[1] if args.size() > 1 else OS.get_user_data_dir()
	if args.size() > 2:
		_only = args[2].split(",")
	DirAccess.make_dir_recursive_absolute(_out)

	_village = load("res://scenes/levels/Village.tscn").instantiate()
	add_child(_village)
	_cam = Camera3D.new()
	_cam.fov = 60.0
	add_child(_cam)
	_cam.make_current()
	await _frames(3)
	_village.get_node("Player").process_mode = Node.PROCESS_MODE_DISABLED
	UIManager.hud.hide_title_card()
	UIManager.hud.visible = false

	match mode:
		"gallery":
			await _gallery()
		"village":
			await _village_shots()
		"hud":
			await _hud_shots()
		"buildings":
			await _building_shots()
		"trails":
			await _trail_shots()
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(shot_name: String, wait_frames: int = 30) -> void:
	await _frames(wait_frames)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [_out, shot_name])
	print("saved ", shot_name)


func _look(from: Vector3, at: Vector3) -> void:
	_cam.look_at_from_position(from, at, Vector3.UP)


func _gallery() -> void:
	GameManager.advance_time(5.0)  # midday
	# floor + light for the stage
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 40)
	floor_mesh.mesh = plane
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.28, 0.3, 0.22)
	floor_mesh.material_override = fm
	floor_mesh.position = GALLERY_ORIGIN
	add_child(floor_mesh)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-35, 160, 0)
	key.light_energy = 1.2
	add_child(key)

	var npcs: Array = get_tree().get_nodes_in_group("npc")
	var order := ["aldric", "mira", "tomas", "beatrice", "edgar", "anselm", "hal", "agnes", "masked_figure"]
	npcs.sort_custom(func(a, b): return order.find(a.npc_id) < order.find(b.npc_id))
	var i := 0
	_place(npcs)
	await _frames(1)
	_look(GALLERY_ORIGIN + Vector3(0, 1.6, 12.5), GALLERY_ORIGIN + Vector3(0, 0.95, 0))
	await _shot("00_lineup", 60)

	for n in npcs:
		var p: Vector3 = n.position
		_look(p + Vector3(0.5, 1.5, 3.2), p + Vector3(0, 1.1, 0))
		await _shot("npc_%s" % n.npc_id, 50)

	# Night: lanterns lit.
	GameManager.advance_time(GameManager.hours_until(22.0))
	await _frames(5)
	_place(npcs)
	_look(GALLERY_ORIGIN + Vector3(0, 1.6, 12.5), GALLERY_ORIGIN + Vector3(0, 0.95, 0))
	await _shot("01_lineup_night", 40)


## Lines the villagers up (schedules move them whenever the clock crosses
## dusk or dawn, so this is redone after advancing time).
func _place(npcs: Array) -> void:
	var i := 0
	for n in npcs:
		n.visible = true
		n.position = GALLERY_ORIGIN + Vector3((i - 4) * 1.7, 0, 0)
		i += 1


func _village_shots() -> void:
	# [name, camera position, look-at]
	var shots := [
		["market_north", Vector3(0, 1.7, 6), Vector3(0, 6, -40)],
		["market_west", Vector3(-4, 1.7, 0), Vector3(-30, 5, -8)],
		["market_east", Vector3(4, 1.7, 0), Vector3(30, 5, 5)],
		["market_south", Vector3(0, 1.7, 0), Vector3(0, 5, 40)],
		["bakery_front", Vector3(-10, 1.7, 5), Vector3(-12, 2.2, -8)],
		["bakery_side", Vector3(-6.5, 1.7, -3.5), Vector3(-12, 2.5, -8)],
		["tavern_front", Vector3(-27, 1.7, 3), Vector3(-30, 2.4, -8)],
		["church_front", Vector3(2, 1.7, -17), Vector3(2, 3.0, -32)],
		["smithy_front", Vector3(15, 1.7, 36), Vector3(14, 2.4, 28)],
		["shed_front", Vector3(20, 1.7, -31), Vector3(18, 2.2, -38)],
		["library_front", Vector3(9, 1.7, -16), Vector3(22, 2.4, -16)],
		["herbalist_front", Vector3(-24, 1.7, 17), Vector3(-22, 2.2, 8)],
		["apothecary_front", Vector3(-40, 1.7, -23), Vector3(-46, 2.2, -34)],
	]
	for s in shots:
		_look(s[1], s[2])
		await _shot("v_%s" % s[0], 20)
	# Night look at the same market view.
	GameManager.advance_time(GameManager.hours_until(22.0))
	await _frames(5)
	_look(Vector3(-4, 1.7, 0), Vector3(-30, 5, -8))
	await _shot("v_night_market_west", 30)
	_look(Vector3(-10, 1.7, 5), Vector3(-12, 2.2, -8))
	await _shot("v_night_bakery_front", 30)


func _hud_shots() -> void:
	UIManager.hud.visible = true
	_look(Vector3(0, 1.6, 9), Vector3(-30, 4, -8))
	await _shot("hud_full", 30)
	GameManager.spend_stamina(50.0)
	await _shot("hud_half", 40)
	GameManager.spend_stamina(35.0)
	await _shot("hud_low", 40)
	UIManager.try_spend_stamina(8.0)
	await _shot("hud_refused", 12)


func _building_shots() -> void:
	var decor: Node = _village.get_node("Decor")
	GameManager.advance_time(4.0)  # late morning
	for b in decor._buildings:
		var nm: String = b["name"]
		var root: Node3D = null
		for c in decor.get_children():
			if c is Node3D and c.has_meta("door_w") and c.position.distance_to(b["origin"]) < 0.01:
				root = c
				break
		if root == null:
			continue
		var tag: String = root.name.to_lower().replace(" ", "_")
		if not _only.is_empty() and not (tag in _only):
			continue
		var size: Vector3 = b["size"]
		var hx := size.x * 0.5
		var hz := size.z * 0.5
		var h := size.y
		_look(root.to_global(Vector3(hx + 4.5, h * 0.55 + 1.4, hz + 7.5 + size.x * 0.25)), root.to_global(Vector3(0, h * 0.45, 0)))
		await _shot("b_%s_ext" % tag, 12)
		_look(root.to_global(Vector3(0.0, 1.7, hz + 5.5)), root.to_global(Vector3(0, 1.8, 0)))
		await _shot("b_%s_front" % tag, 6)
		_look(root.to_global(Vector3(0.0, 1.6, hz - 0.6)), root.to_global(Vector3(-0.6, 1.2, -hz + 0.5)))
		await _shot("b_%s_in1" % tag, 6)
		_look(root.to_global(Vector3(-hx + 1.0, 1.6, -hz + 1.0)), root.to_global(Vector3(hx - 1.0, 1.1, hz - 1.0)))
		await _shot("b_%s_in2" % tag, 6)


func _trail_shots() -> void:
	GameManager.advance_time(5.0)
	_look(Vector3(0, 95, 70), Vector3(0, 0, 0))
	_cam.fov = 60.0
	await _shot("t_aerial", 20)
	_look(Vector3(0, 1.7, 9), Vector3(0, 1.4, -20))
	await _shot("t_square_north", 20)
	_look(Vector3(0, 1.7, -6), Vector3(0, 1.0, 10))
	await _shot("t_square_south", 10)
	_look(Vector3(-20, 1.7, 2), Vector3(-40, 1.5, -6))
	await _shot("t_west_road", 10)
	_look(Vector3(0, 28, 25), Vector3(-30, 0, 40))
	await _shot("t_overlook_sw", 10)
	# the same views after dark
	GameManager.advance_time(GameManager.hours_until(22.0))
	await _frames(5)
	_look(Vector3(0, 1.7, 9), Vector3(0, 1.4, -20))
	await _shot("t_night_north", 30)
	_look(Vector3(-20, 1.7, 2), Vector3(-40, 1.5, -6))
	await _shot("t_night_west", 20)
	# rats close up: find one and put the camera by it
	var rats: Node = _village.get_node("Decor/Rats")
	for i in range(mini(3, rats.get_child_count())):
		var r: Node3D = rats.get_child(i)
		_look(r.global_position + Vector3(0.45, 0.35, 0.8), r.global_position + Vector3(0, 0.1, 0))
		await _shot("t_rat_%d" % i, 6)
