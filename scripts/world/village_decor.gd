extends Node3D
## Procedurally builds the whole look of the village -- every building,
## fence, lamp, grave, field and tree -- from plain primitives and
## materials. Nothing here is gameplay-critical; this script is pure set
## dressing, so it's safe to tweak or regenerate without touching the
## mystery logic in Village.tscn.
##
## Every building built through _build_house() is a real hollow shell
## with a working doorway: it is carved out of the solid wall box with
## CSG subtraction (a "Hollow" box cut from the inside, a "Door" box cut
## through the front wall down to ground level), so collision follows
## the cut and the building is walkable. The floor of that hollow starts
## essentially at ground level, so there's no step/lip blocking the
## player at the threshold.
##
## Every named building also gets a billboard label floating above its
## roofline (_add_name_label) so it reads as what it is from across the
## village, independent of its silhouette.
##
## Layout (world space, origin = the market square / well):
##   Market square   : centered on (0,0,0)
##   Church + graveyard + gravedigger's shed : north  (-z)
##   Manor house                             : east   (+x)
##   Herbalist hut, bakery, tavern, cottages : west/southwest
##   Smithy, stables, barn, mill, farmland   : south   (+z)
##   Library (Brother Anselm)                : east of the square, facing west
##   Apothecary house (Edgar)                : far northwest corner,
##                                              deliberately isolated at
##                                              the treeline
##   Tree line                               : a ring roughly 58-76 units
##                                              out from the market square
##
## Historical note: a village this size realistically had no curtain
## wall -- only towns did. The stone church and manor are the two
## "important" stone buildings; everything else is timber, wattle-and-
## daub and thatch, which is why only the church/manor/mill/smithy skip
## the half-timber accents that the common houses get.

const RNG_SEED: int = 1300
const WALL_THICKNESS: float = 0.3
const DOOR_WIDTH: float = 1.3
const DOOR_HEIGHT: float = 2.15

var _rng := RandomNumberGenerator.new()
var _mat_cache: Dictionary = {}
var _house_counter: int = 0
var _mill_wheel: Node3D = null


func _ready() -> void:
	_rng.seed = RNG_SEED
	_build_market_stalls()
	_build_story_buildings()
	_build_library()
	_build_manor_house()
	_build_tavern()
	_build_interiors()
	_build_smithy()
	_build_stables()
	_build_barn()
	_build_mill()
	_build_graveyard()
	_build_cottages()
	_build_farmland()
	_build_street_lamps()
	_build_tree_line()


func _process(delta: float) -> void:
	if _mill_wheel:
		_mill_wheel.rotate_z(delta * 0.3)


# ---------------------------------------------------------------------
# Shared helpers
# ---------------------------------------------------------------------

func _get_mat(color: Color, rough: float = 0.9) -> StandardMaterial3D:
	var key := "%s_%s" % [color, rough]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = rough
	_mat_cache[key] = mat
	return mat


## Builds one building as a hollow, walkable shell with a real doorway,
## a gable roof that actually sits on top of the walls (not clipped into
## them), and optional windows / timber accents / chimney / plague cross
## / hanging sign / floating name label. Returns the building's root
## node so callers can attach extra bits (a tower, a garden, etc). The
## wall itself is named "Wall" and reachable via root.get_node("Wall")
## if a caller needs to carve another opening into it.
func _build_house(parent: Node3D, origin: Vector3, yaw_deg: float, size: Vector3,
		wall_color: Color, roof_color: Color, timber: bool = true, chimney: bool = false,
		plague_cross: bool = false, sign_text: String = "", label_text: String = "",
		windows: bool = true) -> Node3D:
	var root := Node3D.new()
	root.name = "House_%d" % _house_counter
	_house_counter += 1
	parent.add_child(root)
	root.position = origin
	root.rotation_degrees = Vector3(0, yaw_deg, 0)

	var wall := CSGBox3D.new()
	wall.name = "Wall"
	wall.size = size
	wall.position = Vector3(0, size.y * 0.5, 0)
	wall.use_collision = true
	wall.material = _get_mat(wall_color)
	root.add_child(wall)

	# Hollow the inside out, leaving a shell. The floor of the cavity
	# sits essentially at true ground level (y=0 in the house's own
	# frame) so there's no lip at the door -- the real Ground mesh
	# serves as the interior floor.
	var hollow := CSGBox3D.new()
	hollow.name = "Hollow"
	hollow.operation = CSGShape3D.OPERATION_SUBTRACTION
	var hollow_h: float = size.y - WALL_THICKNESS - 0.05
	hollow.size = Vector3(size.x - WALL_THICKNESS * 2.0, hollow_h, size.z - WALL_THICKNESS * 2.0)
	hollow.position = Vector3(0, (0.05 + size.y - WALL_THICKNESS) * 0.5 - size.y * 0.5, 0)
	wall.add_child(hollow)

	# Cut a doorway through the front (+Z) wall, from just below ground
	# (so there's never a step) up to just past head height, and from
	# outside the wall through into the hollow.
	var door := CSGBox3D.new()
	door.name = "Door"
	door.operation = CSGShape3D.OPERATION_SUBTRACTION
	var door_bottom := -0.15
	var door_top := DOOR_HEIGHT
	var door_outer_z: float = size.z * 0.5 + 0.6
	var door_inner_z: float = size.z * 0.5 - WALL_THICKNESS - 0.4
	door.size = Vector3(DOOR_WIDTH, door_top - door_bottom, door_outer_z - door_inner_z)
	door.position = Vector3(0, (door_bottom + door_top) * 0.5 - size.y * 0.5, (door_outer_z + door_inner_z) * 0.5)
	wall.add_child(door)

	if windows and size.x >= 5.0:
		for x_off in [-size.x * 0.28, size.x * 0.28]:
			var win := CSGBox3D.new()
			win.operation = CSGShape3D.OPERATION_SUBTRACTION
			win.size = Vector3(0.65, 0.75, door_outer_z - door_inner_z)
			win.position = Vector3(x_off, 1.5 - size.y * 0.5, (door_outer_z + door_inner_z) * 0.5)
			wall.add_child(win)

	if timber:
		_add_timber_accents(root, size)

	var roof := MeshInstance3D.new()
	var prism := PrismMesh.new()
	var roof_height: float = max(size.x, size.z) * 0.38
	if size.z >= size.x:
		prism.size = Vector3(size.x + 0.6, roof_height, size.z + 0.6)
	else:
		prism.size = Vector3(size.z + 0.6, roof_height, size.x + 0.6)
		roof.rotation_degrees = Vector3(0, 90, 0)
	roof.mesh = prism
	# The roof's own pivot is centered, so its base (full-width cross
	# section) must sit exactly at the wall top -- not its center --
	# or the box's flat top face pokes out above the roof's slopes.
	roof.position = Vector3(0, size.y + roof_height * 0.5, 0)
	roof.material_override = _get_mat(roof_color, 0.95)
	root.add_child(roof)

	if chimney:
		var chim := CSGBox3D.new()
		chim.size = Vector3(0.55, 1.4, 0.55)
		chim.position = Vector3(size.x * 0.28, size.y + roof_height - 0.3, size.z * 0.15)
		chim.material = _get_mat(Color(0.35, 0.32, 0.3))
		root.add_child(chim)

	if plague_cross:
		_add_plague_cross(root, size)

	if sign_text != "":
		_add_sign(root, size, sign_text)

	if label_text != "":
		_add_name_label(root, size, roof_height, label_text)

	return root


func _add_timber_accents(root: Node3D, size: Vector3) -> void:
	var mat := _get_mat(Color(0.22, 0.15, 0.1))
	var t := 0.08
	for x_off in [-size.x * 0.35, size.x * 0.35]:
		var post := CSGBox3D.new()
		post.size = Vector3(t, size.y, t)
		post.position = Vector3(x_off, size.y * 0.5, size.z * 0.5 + 0.01)
		post.material = mat
		root.add_child(post)

	var beam := CSGBox3D.new()
	beam.size = Vector3(size.x * 0.8, t, t)
	beam.position = Vector3(0, size.y * 0.62, size.z * 0.5 + 0.01)
	beam.material = mat
	root.add_child(beam)

	var brace_len: float = sqrt(pow(size.x * 0.35, 2) + pow(size.y * 0.5, 2))
	var angle_deg: float = rad_to_deg(atan2(size.x * 0.35, size.y * 0.5))
	for sign_x in [-1.0, 1.0]:
		var brace := CSGBox3D.new()
		brace.size = Vector3(t, brace_len, t)
		brace.position = Vector3(sign_x * size.x * 0.17, size.y * 0.5, size.z * 0.5 + 0.01)
		brace.rotation_degrees = Vector3(0, 0, sign_x * angle_deg)
		brace.material = mat
		root.add_child(brace)


## A plague cross painted beside the door (not on it -- the door is a
## real walkable opening on every building now) marking a quarantined
## house.
func _add_plague_cross(root: Node3D, size: Vector3) -> void:
	var mat := _get_mat(Color(0.55, 0.05, 0.05), 0.6)
	var x_off := size.x * 0.3
	for ang in [45.0, -45.0]:
		var bar := CSGBox3D.new()
		bar.size = Vector3(0.06, 0.8, 0.03)
		bar.position = Vector3(x_off, 1.3, size.z * 0.5 + 0.02)
		bar.rotation_degrees = Vector3(0, 0, ang)
		bar.material = mat
		root.add_child(bar)


func _add_sign(root: Node3D, size: Vector3, text: String) -> void:
	var bracket := CSGBox3D.new()
	bracket.size = Vector3(0.08, 0.08, 0.8)
	bracket.position = Vector3(size.x * 0.5 + 0.4, size.y * 0.75, size.z * 0.5)
	bracket.material = _get_mat(Color(0.2, 0.15, 0.1))
	root.add_child(bracket)

	var board := CSGBox3D.new()
	board.size = Vector3(0.05, 0.6, 0.6)
	board.position = Vector3(size.x * 0.5 + 0.75, size.y * 0.6, size.z * 0.5)
	board.material = _get_mat(Color(0.5, 0.38, 0.22))
	root.add_child(board)

	var label := Label3D.new()
	label.text = text
	label.font_size = 26
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Color(0.95, 0.9, 0.8)
	label.position = board.position
	root.add_child(label)


## A plain-language name floating above the roofline, readable from
## across the village -- the main fix for "which building is which".
func _add_name_label(root: Node3D, size: Vector3, roof_height: float, text: String) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = 40
	label.outline_size = 10
	label.outline_modulate = Color(0, 0, 0, 0.85)
	label.modulate = Color(0.97, 0.94, 0.85)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.position = Vector3(0, size.y + roof_height + 0.8, 0)
	root.add_child(label)


func _build_lamp(pos: Vector3) -> void:
	var pole := CSGCylinder3D.new()
	pole.radius = 0.06
	pole.height = 2.2
	pole.position = pos + Vector3(0, 1.1, 0)
	pole.material = _get_mat(Color(0.15, 0.13, 0.12))
	add_child(pole)

	var light := OmniLight3D.new()
	light.position = pos + Vector3(0, 2.3, 0)
	light.light_color = Color(1.0, 0.65, 0.35)
	light.light_energy = 1.3
	light.omni_range = 7.0
	light.add_to_group("night_lights")
	add_child(light)

	var flame := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.12
	sphere.height = 0.24
	flame.mesh = sphere
	flame.position = light.position
	var flame_mat := StandardMaterial3D.new()
	flame_mat.albedo_color = Color(1.0, 0.7, 0.3)
	flame_mat.emission_enabled = true
	flame_mat.emission = Color(1.0, 0.6, 0.2)
	flame_mat.emission_energy_multiplier = 3.0
	flame.material_override = flame_mat
	flame.add_to_group("night_lights")
	add_child(flame)


func _build_tree(pos: Vector3, scale_mult: float) -> void:
	var trunk := CSGCylinder3D.new()
	trunk.radius = 0.25 * scale_mult
	trunk.height = 2.2 * scale_mult
	trunk.use_collision = true
	trunk.position = pos + Vector3(0, 1.1 * scale_mult, 0)
	trunk.material = _get_mat(Color(0.25, 0.18, 0.12))
	add_child(trunk)

	var canopy := CSGCylinder3D.new()
	canopy.radius = 1.6 * scale_mult
	canopy.height = 3.0 * scale_mult
	canopy.cone = true
	canopy.position = pos + Vector3(0, 2.2 * scale_mult + 1.5 * scale_mult, 0)
	canopy.material = _get_mat(Color(0.14, 0.26, 0.15), 0.95)
	add_child(canopy)


## A bare, leafless tree -- used only in the graveyard, to read as
## unmistakably different from the green forest ring.
func _build_dead_tree(pos: Vector3) -> void:
	var trunk := CSGCylinder3D.new()
	trunk.radius = 0.22
	trunk.height = 3.2
	trunk.use_collision = true
	trunk.rotation_degrees = Vector3(0, 0, 4)
	trunk.position = pos + Vector3(0, 1.6, 0)
	trunk.material = _get_mat(Color(0.2, 0.18, 0.17), 0.95)
	add_child(trunk)
	for i in range(4):
		var branch := CSGBox3D.new()
		branch.size = Vector3(0.08, 1.1, 0.08)
		var ang := 45.0 + i * 70.0
		branch.position = pos + Vector3(0, 3.0, 0)
		branch.rotation_degrees = Vector3(0, ang, 35)
		branch.material = _get_mat(Color(0.2, 0.18, 0.17), 0.95)
		add_child(branch)


func _build_fence_run(a: Vector3, b: Vector3) -> void:
	var dist := a.distance_to(b)
	if dist < 0.01:
		return
	var dir := (b - a).normalized()
	var post_spacing := 3.2
	var steps := maxi(1, int(dist / post_spacing))
	var mat := _get_mat(Color(0.3, 0.24, 0.16))
	for i in range(steps + 1):
		var p := a + dir * (dist * float(i) / float(steps))
		var post := CSGBox3D.new()
		post.size = Vector3(0.12, 0.9, 0.12)
		post.position = p + Vector3(0, 0.45, 0)
		post.material = mat
		add_child(post)

	var mid := a.lerp(b, 0.5)
	var yaw: float = rad_to_deg(atan2(dir.x, dir.z))
	for rail_y in [0.3, 0.68]:
		var rail := CSGBox3D.new()
		rail.size = Vector3(0.06, 0.06, dist)
		rail.position = mid + Vector3(0, rail_y, 0)
		rail.rotation_degrees = Vector3(0, yaw, 0)
		rail.material = mat
		add_child(rail)


func _build_fence_rect(center: Vector3, dims: Vector2) -> void:
	var hw := dims.x * 0.5
	var hd := dims.y * 0.5
	_build_fence_run(center + Vector3(-hw, 0, -hd), center + Vector3(hw, 0, -hd))
	_build_fence_run(center + Vector3(-hw, 0, hd), center + Vector3(hw, 0, hd))
	_build_fence_run(center + Vector3(-hw, 0, -hd), center + Vector3(-hw, 0, hd))
	_build_fence_run(center + Vector3(hw, 0, -hd), center + Vector3(hw, 0, hd))


## A low stone wall rectangle with a gap left open on one side for a
## gate (two short pillars mark the opening). Used for the graveyard and
## the manor courtyard -- the two "important stone" precincts.
func _build_stone_wall_rect(center: Vector3, dims: Vector2, gate_side: String, gate_width: float) -> void:
	var hw := dims.x * 0.5
	var hd := dims.y * 0.5
	var corners := {
		"north": [center + Vector3(-hw, 0, -hd), center + Vector3(hw, 0, -hd)],
		"south": [center + Vector3(-hw, 0, hd), center + Vector3(hw, 0, hd)],
		"west": [center + Vector3(-hw, 0, -hd), center + Vector3(-hw, 0, hd)],
		"east": [center + Vector3(hw, 0, -hd), center + Vector3(hw, 0, hd)],
	}
	for side in corners.keys():
		var a: Vector3 = corners[side][0]
		var b: Vector3 = corners[side][1]
		if side == gate_side:
			var mid := a.lerp(b, 0.5)
			var dir := (b - a).normalized()
			var gate_a := mid - dir * gate_width * 0.5
			var gate_b := mid + dir * gate_width * 0.5
			_build_stone_wall_run(a, gate_a)
			_build_stone_wall_run(gate_b, b)
			_build_gate_posts(gate_a, gate_b)
		else:
			_build_stone_wall_run(a, b)


func _build_stone_wall_run(a: Vector3, b: Vector3) -> void:
	var dist := a.distance_to(b)
	if dist < 0.2:
		return
	var dir := (b - a).normalized()
	var mid := a.lerp(b, 0.5)
	var yaw: float = rad_to_deg(atan2(dir.x, dir.z))
	var wall := CSGBox3D.new()
	wall.size = Vector3(0.35, 0.9, dist)
	wall.position = mid + Vector3(0, 0.45, 0)
	wall.rotation_degrees = Vector3(0, yaw, 0)
	wall.use_collision = true
	wall.material = _get_mat(Color(0.45, 0.44, 0.42))
	add_child(wall)


func _build_gate_posts(a: Vector3, b: Vector3) -> void:
	for p in [a, b]:
		var post := CSGBox3D.new()
		post.size = Vector3(0.4, 1.4, 0.4)
		post.position = p + Vector3(0, 0.7, 0)
		post.use_collision = true
		post.material = _get_mat(Color(0.42, 0.41, 0.4))
		add_child(post)


func _build_banner(pos: Vector3, yaw_deg: float, color: Color) -> void:
	var pole := CSGCylinder3D.new()
	pole.radius = 0.07
	pole.height = 4.0
	pole.position = pos + Vector3(0, 2.0, 0)
	pole.material = _get_mat(Color(0.25, 0.18, 0.12))
	add_child(pole)

	var cloth := CSGBox3D.new()
	cloth.size = Vector3(0.03, 1.4, 0.8)
	cloth.position = pos + Vector3(0, 3.0, 0.45)
	cloth.rotation_degrees = Vector3(0, yaw_deg, 0)
	cloth.material = _get_mat(color, 0.7)
	add_child(cloth)


func _build_herb_garden(pos: Vector3) -> void:
	var bed := CSGBox3D.new()
	bed.size = Vector3(3.0, 0.15, 2.0)
	bed.position = pos + Vector3(0, 0.075, 0)
	bed.material = _get_mat(Color(0.2, 0.26, 0.14))
	add_child(bed)
	for i in range(5):
		var plant := CSGCylinder3D.new()
		plant.radius = 0.18
		plant.height = 0.35
		plant.cone = true
		plant.position = pos + Vector3(_rng.randf_range(-1.2, 1.2), 0.17, _rng.randf_range(-0.8, 0.8))
		plant.material = _get_mat(Color(0.3, 0.45, 0.2))
		add_child(plant)


## A domed bread oven bulging from the building's side wall, with a
## dark mouth and a warm glow -- the detail that reads as "bakery" even
## before you see the label.
func _build_oven(pos: Vector3, yaw_deg: float) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees = Vector3(0, yaw_deg, 0)
	add_child(root)

	var dome := CSGCylinder3D.new()
	dome.radius = 1.1
	dome.height = 1.3
	dome.cone = true
	dome.rotation_degrees = Vector3(180, 0, 0)
	dome.position = Vector3(0, 0.9, 0)
	dome.material = _get_mat(Color(0.5, 0.25, 0.16))
	root.add_child(dome)

	var mouth := CSGBox3D.new()
	mouth.size = Vector3(0.5, 0.5, 0.3)
	mouth.position = Vector3(0, 0.45, 0.9)
	mouth.material = _get_mat(Color(0.08, 0.05, 0.04), 0.5)
	root.add_child(mouth)

	var glow := OmniLight3D.new()
	glow.position = Vector3(0, 0.45, 1.0)
	glow.light_color = Color(1.0, 0.5, 0.2)
	glow.light_energy = 0.9
	glow.omni_range = 3.0
	root.add_child(glow)


# ---------------------------------------------------------------------
# Market square
# ---------------------------------------------------------------------

func _build_market_stalls() -> void:
	var stalls := [
		{"pos": Vector3(-7, 0, -7), "yaw": 45.0, "color": Color(0.55, 0.15, 0.15)},
		{"pos": Vector3(7, 0, -7), "yaw": -45.0, "color": Color(0.2, 0.32, 0.5)},
		{"pos": Vector3(-7, 0, 7), "yaw": 135.0, "color": Color(0.5, 0.4, 0.15)},
		{"pos": Vector3(7, 0, 7), "yaw": -135.0, "color": Color(0.25, 0.42, 0.28)},
	]
	for s in stalls:
		_build_stall(s["pos"], s["yaw"], s["color"])


func _build_stall(pos: Vector3, yaw_deg: float, awning_color: Color) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees = Vector3(0, yaw_deg, 0)
	add_child(root)

	var counter := CSGBox3D.new()
	counter.size = Vector3(2.2, 0.9, 1.0)
	counter.position = Vector3(0, 0.45, 0)
	counter.use_collision = true
	counter.material = _get_mat(Color(0.42, 0.3, 0.2))
	root.add_child(counter)

	var awning := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(2.6, 0.9, 1.6)
	awning.mesh = prism
	awning.position = Vector3(0, 2.1, 0)
	awning.material_override = _get_mat(awning_color, 0.85)
	root.add_child(awning)

	for x_off in [-1.1, 1.1]:
		for z_off in [-0.6, 0.6]:
			var leg := CSGBox3D.new()
			leg.size = Vector3(0.08, 1.8, 0.08)
			leg.position = Vector3(x_off, 0.9, z_off)
			leg.material = _get_mat(Color(0.25, 0.18, 0.12))
			root.add_child(leg)


# ---------------------------------------------------------------------
# The five mystery buildings (church, herbalist hut, gravedigger's shed,
# bakery, apothecary house). The NPCs and clue pickups that go with them
# are placed separately in Village.tscn, just inside each door.
# ---------------------------------------------------------------------

func _build_story_buildings() -> void:
	# Church -- the biggest, tallest silhouette in the village, with a
	# bell tower set at one corner of the facade (not perched on the
	# roof) topped with a pyramidal cap and a cross.
	var church := _build_house(self, Vector3(2, 0, -32), 0.0, Vector3(10, 7, 16),
			Color(0.58, 0.58, 0.6), Color(0.22, 0.22, 0.25), false, false, false, "", "Church")
	church.name = "Church"

	var tower := CSGBox3D.new()
	tower.size = Vector3(3.2, 11.0, 3.2)
	tower.position = Vector3(3.8, 5.5, 8.8)
	tower.use_collision = true
	tower.material = _get_mat(Color(0.52, 0.52, 0.55))
	church.add_child(tower)

	var tower_cap := MeshInstance3D.new()
	var cap_cone := CylinderMesh.new()
	cap_cone.top_radius = 0.0
	cap_cone.bottom_radius = 2.4
	cap_cone.height = 3.0
	tower_cap.mesh = cap_cone
	tower_cap.position = Vector3(3.8, 12.5, 8.8)
	tower_cap.material_override = _get_mat(Color(0.18, 0.18, 0.2), 0.95)
	church.add_child(tower_cap)

	var cross_v := CSGBox3D.new()
	cross_v.size = Vector3(0.12, 0.8, 0.12)
	cross_v.position = Vector3(3.8, 14.4, 8.8)
	cross_v.material = _get_mat(Color(0.15, 0.15, 0.16))
	church.add_child(cross_v)
	var cross_h := CSGBox3D.new()
	cross_h.size = Vector3(0.55, 0.1, 0.1)
	cross_h.position = Vector3(3.8, 14.6, 8.8)
	cross_h.material = _get_mat(Color(0.15, 0.15, 0.16))
	church.add_child(cross_h)

	var hearth_light := OmniLight3D.new()
	hearth_light.position = Vector3(2, 1.8, -32)
	hearth_light.light_color = Color(0.8, 0.65, 0.5)
	hearth_light.light_energy = 0.5
	hearth_light.omni_range = 8.0
	add_child(hearth_light)

	var shed := _build_house(self, Vector3(18, 0, -38), -20.0, Vector3(5, 3.0, 4.5),
			Color(0.32, 0.3, 0.28), Color(0.22, 0.19, 0.15), true, false, false, "", "Gravedigger's Shed")
	shed.name = "GravediggerShed"

	var herbhut := _build_house(self, Vector3(-22, 0, 8), 20.0, Vector3(6, 3.4, 5.5),
			Color(0.52, 0.42, 0.28), Color(0.3, 0.24, 0.17), true, true, false, "", "Herbalist's Hut")
	herbhut.name = "HerbalistHut"
	_build_herb_garden(Vector3(-22, 0, 12.5))
	var herb_light := OmniLight3D.new()
	herb_light.position = Vector3(-22, 1.8, 8)
	herb_light.light_color = Color(0.85, 0.7, 0.5)
	herb_light.light_energy = 0.5
	herb_light.omni_range = 6.0
	add_child(herb_light)

	var bakery := _build_house(self, Vector3(-12, 0, -8), -10.0, Vector3(6.5, 3.6, 5.5),
			Color(0.62, 0.48, 0.3), Color(0.32, 0.22, 0.15), true, true, false, "The Wheat Sheaf", "Bakery")
	bakery.name = "Bakery"
	_build_oven(Vector3(-9.0, 0, -5.3), -10.0)
	var bakery_light := OmniLight3D.new()
	bakery_light.position = Vector3(-12, 1.8, -8)
	bakery_light.light_color = Color(0.9, 0.7, 0.45)
	bakery_light.light_energy = 0.5
	bakery_light.omni_range = 6.0
	add_child(bakery_light)

	var apoth := _build_house(self, Vector3(-46, 0, -34), 35.0, Vector3(6.5, 3.8, 6),
			Color(0.24, 0.32, 0.29), Color(0.16, 0.2, 0.18), true, true, false, "", "Apothecary")
	apoth.name = "ApothecaryHouse"
	var apoth_light := OmniLight3D.new()
	apoth_light.position = Vector3(-46, 1.8, -34)
	apoth_light.light_color = Color(0.55, 0.75, 0.6)
	apoth_light.light_energy = 0.4
	apoth_light.omni_range = 6.0
	add_child(apoth_light)


## The village library, where Brother Anselm keeps the books the mystery
## turns on. Shelves line the north, east and south walls; the readable
## books and the lending ledger are Inspectable nodes in Village.tscn,
## placed against these shelves. World-space footprint: x 18..26,
## z -21..-11, door in the west wall at (18, -16).
func _build_library() -> void:
	var lib := _build_house(self, Vector3(22, 0, -16), -90.0, Vector3(10, 5.0, 8),
			Color(0.55, 0.5, 0.44), Color(0.25, 0.22, 0.24), true, true, false, "", "Library")
	lib.name = "Library"

	# Own RNG so adding the library doesn't reshuffle the rest of the village.
	var spine_rng := RandomNumberGenerator.new()
	spine_rng.seed = 77
	var shelf_mat := _get_mat(Color(0.3, 0.2, 0.12))
	var shelves := [
		{"pos": Vector3(25.35, 1.2, -16.0), "size": Vector3(0.6, 2.4, 7.0)},   # east wall
		{"pos": Vector3(22.0, 1.2, -20.35), "size": Vector3(5.5, 2.4, 0.6)},   # north wall
		{"pos": Vector3(22.0, 1.2, -11.65), "size": Vector3(5.5, 2.4, 0.6)},   # south wall
	]
	for sh in shelves:
		var shelf := CSGBox3D.new()
		shelf.size = sh["size"]
		shelf.position = sh["pos"]
		shelf.use_collision = true
		shelf.material = shelf_mat
		add_child(shelf)
		# Rows of decorative book spines along the shelf face.
		var along_z: bool = sh["size"].z > sh["size"].x
		var length: float = sh["size"].z if along_z else sh["size"].x
		for row_y in [0.55, 1.15, 1.75]:
			var x := -length * 0.5 + 0.15
			while x < length * 0.5 - 0.15:
				var w := spine_rng.randf_range(0.06, 0.14)
				# Plain meshes, not CSG -- there are hundreds of these.
				var spine := MeshInstance3D.new()
				var box := BoxMesh.new()
				var hgt := spine_rng.randf_range(0.28, 0.42)
				var face_off := -0.32 if along_z else (0.32 if sh["pos"].z < -16.0 else -0.32)
				if along_z:
					box.size = Vector3(0.08, hgt, w)
					spine.position = sh["pos"] + Vector3(face_off, row_y - 1.2 + hgt * 0.5, x)
				else:
					box.size = Vector3(w, hgt, 0.08)
					spine.position = sh["pos"] + Vector3(x, row_y - 1.2 + hgt * 0.5, face_off)
				spine.mesh = box
				var hue := spine_rng.randf()
				spine.material_override = _get_mat(Color.from_hsv(hue, 0.45, spine_rng.randf_range(0.22, 0.4)))
				add_child(spine)
				x += w + 0.02

	var table := CSGBox3D.new()
	table.size = Vector3(1.2, 0.8, 2.2)
	table.position = Vector3(20.2, 0.4, -18.2)
	table.use_collision = true
	table.material = shelf_mat
	add_child(table)

	var light := OmniLight3D.new()
	light.position = Vector3(22, 3.2, -16)
	light.light_color = Color(0.95, 0.78, 0.55)
	light.light_energy = 0.9
	light.omni_range = 8.0
	add_child(light)
	_build_lamp(Vector3(15.5, 0, -16))


## Interior props for the story buildings (tavern, church). Purely visual.
func _build_interiors() -> void:
	var wood := _get_mat(Color(0.32, 0.22, 0.14))
	# Tavern: a bar counter and a couple of tables, plus a hearth glow.
	var bar := CSGBox3D.new()
	bar.size = Vector3(3.0, 1.05, 0.6)
	bar.position = Vector3(-29.4, 0.52, -10.0)
	bar.rotation_degrees = Vector3(0, 10, 0)
	bar.use_collision = true
	bar.material = wood
	add_child(bar)
	for p in [Vector3(-27.4, 0, -6.9), Vector3(-31.8, 0, -8.6)]:
		var table := CSGCylinder3D.new()
		table.radius = 0.55
		table.height = 0.8
		table.position = p + Vector3(0, 0.4, 0)
		table.use_collision = true
		table.material = wood
		add_child(table)
	var hearth := OmniLight3D.new()
	hearth.position = Vector3(-30.0, 1.2, -9.5)
	hearth.light_color = Color(1.0, 0.6, 0.3)
	hearth.light_energy = 1.1
	hearth.omni_range = 6.5
	add_child(hearth)

	# Church: rows of pews either side of the aisle (no collision, so they
	# never trap the player) and candles at the altar.
	for row in range(5):
		for side in [-1.0, 1.0]:
			var pew := CSGBox3D.new()
			pew.size = Vector3(3.0, 0.5, 0.5)
			pew.position = Vector3(2.0 + side * 2.4, 0.25, -27.5 - row * 1.7)
			pew.material = wood
			add_child(pew)
	var altar := CSGBox3D.new()
	altar.size = Vector3(2.4, 1.0, 1.0)
	altar.position = Vector3(2.0, 0.5, -38.2)
	altar.use_collision = true
	altar.material = _get_mat(Color(0.6, 0.58, 0.55))
	add_child(altar)
	var candles := OmniLight3D.new()
	candles.position = Vector3(2.0, 1.6, -37.6)
	candles.light_color = Color(1.0, 0.75, 0.45)
	candles.light_energy = 0.8
	candles.omni_range = 6.0
	add_child(candles)


# ---------------------------------------------------------------------
# Feature buildings
# ---------------------------------------------------------------------

func _build_manor_house() -> void:
	var manor := _build_house(self, Vector3(46, 0, -2), -90.0, Vector3(15, 6.5, 11),
			Color(0.5, 0.49, 0.47), Color(0.22, 0.22, 0.24), false, true, false, "", "Manor House")
	manor.name = "ManorHouse"
	var tower := CSGBox3D.new()
	tower.size = Vector3(5, 10, 5)
	tower.position = Vector3(6, 5, -4)
	tower.use_collision = true
	tower.material = _get_mat(Color(0.46, 0.45, 0.43))
	manor.add_child(tower)
	var tower_roof := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 3.6
	cone.height = 3.2
	tower_roof.mesh = cone
	tower_roof.position = Vector3(6, 11.6, -4)
	tower_roof.material_override = _get_mat(Color(0.2, 0.2, 0.22), 0.9)
	manor.add_child(tower_roof)

	_build_stone_wall_rect(Vector3(46, 0, -2), Vector2(26, 20), "west", 4.0)
	_build_banner(Vector3(35.5, 0, -6), 0.0, Color(0.5, 0.08, 0.1))
	_build_banner(Vector3(35.5, 0, 2), 0.0, Color(0.5, 0.08, 0.1))
	_build_lamp(Vector3(37, 0, -2))

	var hearth_light := OmniLight3D.new()
	hearth_light.position = Vector3(46, 1.8, -2)
	hearth_light.light_color = Color(0.85, 0.65, 0.45)
	hearth_light.light_energy = 0.5
	hearth_light.omni_range = 8.0
	add_child(hearth_light)


func _build_tavern() -> void:
	var tavern := _build_house(self, Vector3(-30, 0, -8), 10.0, Vector3(9, 4.4, 7),
			Color(0.56, 0.47, 0.34), Color(0.3, 0.24, 0.18), true, true, false,
			"The Crossed Bones", "Tavern")
	tavern.name = "Tavern"
	var window_light := OmniLight3D.new()
	window_light.position = Vector3(-30, 2.2, -4.5)
	window_light.light_color = Color(1.0, 0.75, 0.45)
	window_light.light_energy = 1.0
	window_light.omni_range = 4.0
	add_child(window_light)


func _build_smithy() -> void:
	var smithy := _build_house(self, Vector3(14, 0, 28), -15.0, Vector3(7, 3.6, 6),
			Color(0.4, 0.34, 0.28), Color(0.24, 0.2, 0.17), true, true, false, "", "Smithy")
	smithy.name = "Smithy"
	var forge_light := OmniLight3D.new()
	forge_light.position = Vector3(14, 1.0, 25)
	forge_light.light_color = Color(1.0, 0.45, 0.15)
	forge_light.light_energy = 1.8
	forge_light.omni_range = 5.0
	add_child(forge_light)
	var anvil := CSGBox3D.new()
	anvil.size = Vector3(0.5, 0.5, 0.9)
	anvil.position = Vector3(14, 0.25, 25)
	anvil.material = _get_mat(Color(0.12, 0.12, 0.13), 0.4)
	add_child(anvil)


func _build_stables() -> void:
	var stable := _build_house(self, Vector3(-18, 0, 30), 0.0, Vector3(10, 4.0, 6),
			Color(0.42, 0.33, 0.22), Color(0.3, 0.26, 0.2), true, false, false, "", "Stables")
	stable.name = "Stables"
	_build_fence_rect(Vector3(-18, 0, 38), Vector2(14, 8))


func _build_barn() -> void:
	var barn := _build_house(self, Vector3(24, 0, 40), 20.0, Vector3(13, 6.0, 9),
			Color(0.5, 0.33, 0.22), Color(0.28, 0.22, 0.16), false, false, false, "", "Great Barn")
	barn.name = "GreatBarn"
	for i in range(3):
		var bale := CSGCylinder3D.new()
		bale.radius = 0.7
		bale.height = 1.2
		bale.rotation_degrees = Vector3(90, 0, 0)
		bale.position = Vector3(24 + i * 1.8 - 1.8, 0.7, 45)
		bale.use_collision = true
		bale.material = _get_mat(Color(0.62, 0.52, 0.22))
		add_child(bale)


func _build_mill() -> void:
	var mill := _build_house(self, Vector3(-30, 0, 46), -20.0, Vector3(9, 6.5, 8),
			Color(0.46, 0.4, 0.34), Color(0.26, 0.22, 0.18), true, true, false, "", "Mill")
	mill.name = "Mill"
	var wheel := CSGCylinder3D.new()
	wheel.radius = 2.4
	wheel.height = 0.5
	wheel.sides = 10
	wheel.rotation_degrees = Vector3(0, 0, 90)
	wheel.position = Vector3(-34.5, 2.4, 46)
	wheel.material = _get_mat(Color(0.3, 0.24, 0.17))
	add_child(wheel)
	_mill_wheel = wheel

	var stream := CSGBox3D.new()
	stream.size = Vector3(3.5, 0.08, 18)
	stream.position = Vector3(-34.5, 0.04, 54)
	stream.material = _get_mat(Color(0.18, 0.28, 0.33), 0.2)
	add_child(stream)


func _build_graveyard() -> void:
	var center := Vector3(0, 0, -46)
	_build_stone_wall_rect(center, Vector2(22, 16), "south", 3.0)
	var name_label := Label3D.new()
	name_label.text = "Graveyard"
	name_label.font_size = 40
	name_label.outline_size = 10
	name_label.outline_modulate = Color(0, 0, 0, 0.85)
	name_label.modulate = Color(0.85, 0.85, 0.88)
	name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	name_label.no_depth_test = true
	name_label.position = center + Vector3(0, 3.2, 8.5)
	add_child(name_label)

	_build_dead_tree(center + Vector3(-8.5, 0, -5.5))

	var rows := 3
	var cols := 5
	for r in range(rows):
		for c in range(cols):
			var gx: float = center.x - 8.0 + c * 4.0 + _rng.randf_range(-0.4, 0.4)
			var gz: float = center.z - 5.0 + r * 4.0 + _rng.randf_range(-0.4, 0.4)
			var grave := CSGBox3D.new()
			grave.size = Vector3(0.5, 0.9, 0.12)
			grave.position = Vector3(gx, 0.45, gz)
			grave.rotation_degrees = Vector3(0, _rng.randf_range(-8.0, 8.0), 0)
			grave.material = _get_mat(Color(0.42, 0.42, 0.44))
			add_child(grave)


func _build_cottages() -> void:
	var specs := [
		{"pos": Vector3(-40, 0, 4), "yaw": 15.0, "cross": true},
		{"pos": Vector3(-38, 0, 22), "yaw": -25.0, "cross": false},
		{"pos": Vector3(-18, 0, -22), "yaw": 30.0, "cross": false},
		{"pos": Vector3(6, 0, 18), "yaw": -15.0, "cross": false},
		{"pos": Vector3(-4, 0, 26), "yaw": 5.0, "cross": true},
		{"pos": Vector3(20, 0, 14), "yaw": 40.0, "cross": false},
		{"pos": Vector3(32, 0, 20), "yaw": -20.0, "cross": false},
	]
	var palette := [
		Color(0.72, 0.68, 0.58), Color(0.66, 0.6, 0.5),
		Color(0.75, 0.7, 0.62), Color(0.6, 0.56, 0.46),
	]
	for i in range(specs.size()):
		var s = specs[i]
		var wall_color: Color = palette[i % palette.size()]
		var size := Vector3(_rng.randf_range(4.5, 5.5), _rng.randf_range(2.8, 3.3), _rng.randf_range(4.0, 5.0))
		var cottage := _build_house(self, s["pos"], s["yaw"], size, wall_color,
				Color(0.26, 0.21, 0.15), true, _rng.randf() > 0.5, s["cross"])
		cottage.name = "Cottage_%d" % i


func _build_farmland() -> void:
	_build_field(Vector3(6, 0, 50), Vector2(16, 10))
	_build_field(Vector3(-52, 0, 14), Vector2(14, 10))


func _build_field(pos: Vector3, dims: Vector2) -> void:
	var plot := CSGBox3D.new()
	plot.size = Vector3(dims.x, 0.2, dims.y)
	plot.position = pos + Vector3(0, -0.4, 0)
	plot.material = _get_mat(Color(0.33, 0.26, 0.16))
	add_child(plot)
	_build_fence_rect(pos, dims)


func _build_street_lamps() -> void:
	var positions := [
		Vector3(10, 0, 10), Vector3(-10, 0, 10), Vector3(10, 0, -10), Vector3(-10, 0, -10),
		Vector3(0, 0, -18), Vector3(-20, 0, -2), Vector3(0, 0, 18),
		Vector3(-40, 0, -20), Vector3(14, 0, 10),
	]
	for p in positions:
		_build_lamp(p)


func _build_tree_line() -> void:
	var count := 40
	for i in range(count):
		var angle: float = _rng.randf_range(0.0, TAU)
		var radius: float = _rng.randf_range(58.0, 76.0)
		var pos := Vector3(cos(angle) * radius, 0, sin(angle) * radius)
		_build_tree(pos, _rng.randf_range(0.8, 1.5))
