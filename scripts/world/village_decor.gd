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
## Every named building gets three layers of "which building is this":
##   * a painted lintel board over the door (head-on, close up),
##   * a rustic hanging sign on an iron bracket with a carved emblem
##     (a loaf, a mug, an anvil...) that swings in the breeze, and
##   * a parchment label floating above the roofline that grows with
##     distance so it stays readable from across the village.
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
var _sign_font_cache: Font = null
var _float_labels: Array = []   # {node, scale, max_dist, parts:[{mat|label, base}]}
var _swingers: Array = []       # {node, phase}
var _time: float = 0.0

## Plain building name -> emblem painted on its hanging sign.
const EMBLEMS: Dictionary = {
	"Church": "cross", "Gravedigger's Shed": "shovel", "Herbalist's Hut": "herb",
	"Bakery": "wheat", "Apothecary": "flask", "Library": "book", "Manor House": "shield",
	"Tavern": "mug", "Smithy": "anvil", "Stables": "horseshoe", "Great Barn": "pitchfork",
	"Mill": "wheel",
}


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
	_time += delta
	for sw in _swingers:
		sw["node"].rotation.z = sin(_time * 1.15 + sw["phase"]) * 0.05
	_update_floating_labels()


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

	if label_text != "":
		_add_sign(root, size, sign_text if sign_text != "" else label_text, label_text)
		_add_name_label(root, size, roof_height, label_text, sign_text)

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


# ---------------------------------------------------------------------
# Signs and labels
# ---------------------------------------------------------------------

## A serif face for painted lettering, falling back to the default font.
func _sign_font() -> Font:
	if _sign_font_cache == null:
		var f := SystemFont.new()
		f.font_names = PackedStringArray(["Palatino Linotype", "Book Antiqua", "Garamond", "Georgia", "Times New Roman"])
		f.font_weight = 700
		f.fallbacks = [ThemeDB.fallback_font]
		_sign_font_cache = f
	return _sign_font_cache


func _text_px(text: String, font_size: int) -> float:
	var widest := 0.0
	for line in text.split("\n"):
		widest = maxf(widest, _sign_font().get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
	return maxf(widest, 1.0)


func _roof_height(size: Vector3) -> float:
	return maxf(size.x, size.z) * 0.38


## A little mesh piece for sign emblems.
func _em(parent: Node3D, mesh: Mesh, color: Color, pos: Vector3,
		rot_deg: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _get_mat(color, 0.8)
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = scl
	parent.add_child(mi)


func _em_box(parent: Node3D, size: Vector3, color: Color, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO) -> void:
	var m := BoxMesh.new()
	m.size = size
	_em(parent, m, color, pos, rot_deg)


func _em_sphere(parent: Node3D, r: float, color: Color, pos: Vector3, scl: Vector3 = Vector3.ONE) -> void:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 12
	m.rings = 6
	_em(parent, m, color, pos, Vector3.ZERO, scl)


func _em_cyl(parent: Node3D, top_r: float, bottom_r: float, h: float, color: Color, pos: Vector3,
		rot_deg: Vector3 = Vector3.ZERO) -> void:
	var m := CylinderMesh.new()
	m.top_radius = top_r
	m.bottom_radius = bottom_r
	m.height = h
	m.radial_segments = 12
	_em(parent, m, color, pos, rot_deg)


func _em_ring(parent: Node3D, inner: float, outer: float, color: Color, pos: Vector3, scl: Vector3 = Vector3.ONE) -> void:
	var m := TorusMesh.new()
	m.inner_radius = inner
	m.outer_radius = outer
	m.rings = 16
	m.ring_segments = 8
	_em(parent, m, color, pos, Vector3(90, 0, 0), scl)  # lay it flat against the sign


## A small painted/carved emblem about 0.4 units tall, facing +Z, for the
## hanging signs -- the way an inn or shop told you what it was in an age
## when most people couldn't read.
func _build_emblem(key: String) -> Node3D:
	var e := Node3D.new()
	var iron := Color(0.18, 0.17, 0.17)
	var gold := Color(0.85, 0.68, 0.25)
	var cream := Color(0.9, 0.85, 0.7)
	match key:
		"cross":
			_em_box(e, Vector3(0.07, 0.38, 0.05), cream, Vector3(0, 0, 0))
			_em_box(e, Vector3(0.24, 0.07, 0.05), cream, Vector3(0, 0.07, 0))
		"shovel":
			_em_box(e, Vector3(0.04, 0.36, 0.04), Color(0.6, 0.45, 0.25), Vector3(0, 0.04, 0), Vector3(0, 0, 18))
			_em_box(e, Vector3(0.15, 0.17, 0.03), Color(0.55, 0.55, 0.58), Vector3(-0.06, -0.16, 0), Vector3(0, 0, 18))
		"herb":
			for k in [-1.0, 0.0, 1.0]:
				_em_box(e, Vector3(0.014, 0.3, 0.014), Color(0.3, 0.5, 0.22), Vector3(k * 0.05, -0.03, 0), Vector3(0, 0, -k * 14))
				_em_sphere(e, 0.06, Color(0.35, 0.6, 0.25), Vector3(k * 0.12, 0.13 - absf(k) * 0.03, 0), Vector3(0.55, 1.0, 0.25))
				_em_sphere(e, 0.045, Color(0.35, 0.6, 0.25), Vector3(k * 0.07, 0.02, 0), Vector3(0.55, 1.0, 0.25))
		"wheat":
			for k in [-1.0, 0.0, 1.0]:
				_em_box(e, Vector3(0.016, 0.34, 0.016), Color(0.7, 0.55, 0.2), Vector3(k * 0.045, -0.03, 0), Vector3(0, 0, -k * 16))
				for j in 4:
					var yy := 0.04 + j * 0.05
					_em_sphere(e, 0.03, gold, Vector3(k * (0.06 + j * 0.018) - 0.0, yy + 0.02, 0), Vector3(0.6, 1.2, 0.5))
		"flask":
			_em_sphere(e, 0.11, Color(0.4, 0.75, 0.5), Vector3(0, -0.07, 0))
			_em_cyl(e, 0.032, 0.04, 0.17, Color(0.5, 0.8, 0.6), Vector3(0, 0.1, 0))
			_em_cyl(e, 0.036, 0.036, 0.04, Color(0.55, 0.38, 0.22), Vector3(0, 0.2, 0))
		"book":
			_em_box(e, Vector3(0.3, 0.24, 0.07), Color(0.5, 0.12, 0.1), Vector3.ZERO)
			_em_box(e, Vector3(0.27, 0.21, 0.075), cream, Vector3(0.012, 0, 0))
			_em_box(e, Vector3(0.04, 0.24, 0.08), Color(0.42, 0.1, 0.09), Vector3(-0.15, 0, 0))
		"shield":
			_em_box(e, Vector3(0.28, 0.2, 0.04), Color(0.55, 0.1, 0.1), Vector3(0, 0.07, 0))
			var tip := PrismMesh.new()
			tip.size = Vector3(0.28, 0.17, 0.04)
			_em(e, tip, Color(0.55, 0.1, 0.1), Vector3(0, -0.115, 0), Vector3(0, 0, 180))
			_em_box(e, Vector3(0.3, 0.045, 0.05), gold, Vector3(0, 0.06, 0))
			_em_box(e, Vector3(0.045, 0.36, 0.05), gold, Vector3(0, 0, 0))
		"mug":
			_em_cyl(e, 0.1, 0.09, 0.22, Color(0.62, 0.45, 0.25), Vector3(0, -0.02, 0))
			_em_sphere(e, 0.105, Color(0.96, 0.94, 0.86), Vector3(0, 0.1, 0), Vector3(1, 0.5, 1))
			_em_ring(e, 0.03, 0.065, Color(0.5, 0.35, 0.2), Vector3(0.13, -0.02, 0), Vector3(1, 1, 1))
		"anvil":
			_em_box(e, Vector3(0.22, 0.06, 0.1), iron, Vector3(0, -0.14, 0))
			_em_box(e, Vector3(0.11, 0.1, 0.09), iron, Vector3(0, -0.07, 0))
			_em_box(e, Vector3(0.32, 0.08, 0.11), iron, Vector3(0, 0.0, 0))
			_em_cyl(e, 0.0, 0.05, 0.14, iron, Vector3(-0.22, 0.0, 0), Vector3(0, 0, 90))
			_em_box(e, Vector3(0.03, 0.2, 0.03), Color(0.6, 0.45, 0.25), Vector3(0.1, 0.17, 0), Vector3(0, 0, -25))
		"horseshoe":
			_em_ring(e, 0.085, 0.145, iron, Vector3(0, 0, 0))
			_em_box(e, Vector3(0.09, 0.09, 0.07), Color(0.42, 0.3, 0.18), Vector3(0, 0.11, 0))
			for k in [-1.0, 0.0, 1.0]:
				_em_sphere(e, 0.014, Color(0.6, 0.6, 0.6), Vector3(sin(k * 1.0) * 0.12, -cos(k * 1.0) * 0.12 + 0.0, 0.03))
		"pitchfork":
			_em_box(e, Vector3(0.035, 0.36, 0.035), Color(0.6, 0.45, 0.25), Vector3(0, -0.03, 0))
			_em_box(e, Vector3(0.2, 0.03, 0.035), iron, Vector3(0, 0.12, 0))
			for k in [-1.0, 0.0, 1.0]:
				_em_box(e, Vector3(0.02, 0.13, 0.025), iron, Vector3(k * 0.09, 0.19, 0))
		"wheel":
			_em_ring(e, 0.115, 0.15, Color(0.45, 0.32, 0.18), Vector3.ZERO)
			for k in 4:
				_em_box(e, Vector3(0.025, 0.28, 0.03), Color(0.45, 0.32, 0.18), Vector3.ZERO, Vector3(0, 0, k * 45.0))
			_em_cyl(e, 0.03, 0.03, 0.05, iron, Vector3.ZERO, Vector3(90, 0, 0))
	return e


## Weathered painted lettering on a plank: cream paint with a dark edge.
func _sign_text(text: String, font_size: int, pixel_size: float, pos: Vector3, yaw_deg: float, paint: Color) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = _sign_font()
	l.font_size = font_size
	l.pixel_size = pixel_size
	l.modulate = paint
	l.outline_size = 8
	l.outline_modulate = Color(0.12, 0.07, 0.03)
	l.double_sided = false
	l.shaded = true
	l.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
	l.position = pos
	l.rotation_degrees = Vector3(0, yaw_deg, 0)
	return l


## The two rustic signs on a building's front (+Z) wall:
##  * a painted lintel board across the wall above the door, and
##  * a hanging sign on an iron bracket beside it with an emblem and the
##    plain name, swinging a little in the breeze.
func _add_sign(root: Node3D, size: Vector3, title: String, plain: String) -> void:
	var jitter := RandomNumberGenerator.new()  # own RNG: never touch the village's
	jitter.seed = hash(title)
	var wood := Color(0.4, 0.28, 0.17).lerp(Color(0.5, 0.36, 0.2), jitter.randf())
	var dark := Color(0.2, 0.13, 0.08)
	var iron := Color(0.16, 0.15, 0.15)
	var paint := Color(0.94, 0.86, 0.62)
	var front := size.z * 0.5

	# --- lintel board over the door --------------------------------------
	var k := clampf(size.x / 7.0, 0.95, 1.5)
	var plank_h := 0.42 * k
	var tw := _text_px(title, 64)
	var ps := minf(plank_h * 0.5 / 45.0, (size.x - 1.0) / tw)
	var plank_w := tw * ps + 0.55
	var py := minf(DOOR_HEIGHT + 0.35 + plank_h * 0.5, size.y - plank_h * 0.5 - 0.1)
	var plank := Node3D.new()
	plank.position = Vector3(0, py, front + 0.04)
	root.add_child(plank)
	_em_box(plank, Vector3(plank_w, plank_h, 0.07), wood, Vector3.ZERO)
	_em_box(plank, Vector3(plank_w + 0.08, 0.045, 0.09), dark, Vector3(0, plank_h * 0.5, 0))
	_em_box(plank, Vector3(plank_w + 0.08, 0.045, 0.09), dark, Vector3(0, -plank_h * 0.5, 0))
	for sx in [-1.0, 1.0]:
		_em_box(plank, Vector3(0.045, plank_h, 0.09), dark, Vector3(sx * plank_w * 0.5, 0, 0))
		_em_cyl(plank, 0.018, 0.018, 0.02, iron, Vector3(sx * (plank_w * 0.5 - 0.1), 0, 0.045), Vector3(90, 0, 0))
	plank.add_child(_sign_text(title, 64, ps, Vector3(0, 0, 0.041), 0.0, paint))

	# --- hanging sign on an iron bracket -----------------------------------
	var sx := -(DOOR_WIDTH * 0.5 + 0.95)
	var arm_y := minf(size.y - 0.28, 3.1)
	var board_w := 1.25
	var board_h := 0.85 if arm_y >= 3.0 else 0.72  # keep low signs above head height
	var reach := 1.3  # how far the bracket sticks out from the wall
	# wall plate + arm + a small scroll at the tip (fixed)
	_em_box(root, Vector3(0.06, 0.26, 0.1), iron, Vector3(sx, arm_y - 0.04, front + 0.03))
	_em_box(root, Vector3(0.045, 0.045, reach), iron, Vector3(sx, arm_y, front + reach * 0.5))
	_em_box(root, Vector3(0.035, 0.035, 0.95), iron, Vector3(sx, arm_y - 0.38, front + 0.42), Vector3(-37, 0, 0))
	var curl := TorusMesh.new()
	curl.inner_radius = 0.03
	curl.outer_radius = 0.06
	_em(root, curl, iron, Vector3(sx, arm_y + 0.05, front + reach), Vector3(0, 0, 90))

	# the board swings about the bracket's axis
	var swing := Node3D.new()
	swing.position = Vector3(sx, arm_y - 0.02, front + 0.72)
	root.add_child(swing)
	_swingers.append({"node": swing, "phase": jitter.randf() * TAU})
	var board_y := -0.14 - board_h * 0.5
	_em_box(swing, Vector3(0.07, board_h, board_w), wood, Vector3(0, board_y, 0))
	for d in [-1.0, 1.0]:  # frame
		_em_box(swing, Vector3(0.09, 0.045, board_w + 0.08), dark, Vector3(0, board_y + d * board_h * 0.5, 0))
		_em_box(swing, Vector3(0.09, board_h, 0.045), dark, Vector3(0, board_y, d * board_w * 0.5))
		_em_box(swing, Vector3(0.012, 0.16, 0.012), iron, Vector3(0, -0.07, d * board_w * 0.4))  # chains
	# plain name, wrapped onto two lines when long
	var lines := plain
	if _text_px(plain, 56) > 330.0 and plain.contains(" "):
		var sp := plain.rfind(" ") if plain.count(" ") == 1 else plain.find(" ", plain.length() / 3)
		lines = plain.substr(0, sp) + "\n" + plain.substr(sp + 1)
	var lps := minf(0.0033, (board_w - 0.16) / _text_px(lines, 56))
	# Lay the board out bottom-up: the name along the bottom, the emblem
	# centred in whatever room is left above it.
	var text_h := float(lines.count("
") + 1) * 56.0 * 1.15 * lps
	var text_mid := -board_h * 0.5 + 0.07 + text_h * 0.5
	var free_lo := text_mid + text_h * 0.5 + 0.04
	var free_hi := board_h * 0.5 - 0.06
	var em_scale := clampf((free_hi - free_lo) / 0.42, 0.5, 1.3)
	var emblem_key: String = EMBLEMS.get(plain, "")
	for d in [-1.0, 1.0]:
		var yaw: float = 90.0 * d
		if emblem_key != "":
			var em := _build_emblem(emblem_key)
			em.position = Vector3(d * 0.045, board_y + (free_lo + free_hi) * 0.5, 0)
			em.rotation_degrees = Vector3(0, yaw, 0)
			em.scale = Vector3.ONE * em_scale
			swing.add_child(em)
		swing.add_child(_sign_text(lines, 56, lps, Vector3(d * 0.042, board_y + text_mid, 0), yaw, paint))


## The parchment banner floating above a building's roof.
func _add_name_label(root: Node3D, size: Vector3, roof_height: float, text: String, flavor: String = "") -> void:
	var sub := flavor if flavor != "" and flavor != text else ""
	_add_floating_label(root, Vector3(0, size.y + roof_height + 0.5, 0), text, sub, 1.0, 400.0)


## A parchment label that always faces the camera and grows with distance
## (see _update_floating_labels), so a building can be read from afar.
## Buildings in front of it hide it like anything else; it floats above its
## own roof, so it is normally visible from anywhere with a line of sight.
func _add_floating_label(parent: Node3D, local_pos: Vector3, title: String, subtitle: String = "",
		variant: float = 1.0, max_dist: float = 400.0) -> void:
	var ps := 0.0062
	var title_w := _text_px(title, 64) * ps
	var sub_w := _text_px(subtitle, 38) * ps if subtitle != "" else 0.0
	var title_h := 64.0 * 1.15 * ps
	var sub_h := 38.0 * 1.15 * ps if subtitle != "" else 0.0
	var w := maxf(title_w, sub_w) + 0.75
	var h := title_h + sub_h + 0.32

	var holder := Node3D.new()
	holder.position = local_pos
	parent.add_child(holder)
	var parts: Array = []

	# The holder's origin is the pointer's tip; the banner sits above it, so
	# scaling the label up with distance grows it upward, clear of the roof.
	var pointer_h := 0.45
	var cy := pointer_h + h * 0.5
	var layers := [
		{"size": Vector2(w + 0.16, h + 0.16), "color": Color(0.2, 0.12, 0.06, 0.95), "prio": 1},
		{"size": Vector2(w, h), "color": Color(0.88, 0.79, 0.6, 0.96), "prio": 2},
	]
	for layer in layers:
		var quad := QuadMesh.new()
		quad.size = layer["size"]
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.albedo_color = layer["color"]
		m.render_priority = layer["prio"]
		var mi := MeshInstance3D.new()
		mi.mesh = quad
		mi.material_override = m
		mi.position = Vector3(0, cy, 0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(mi)
		parts.append({"mat": m, "base": layer["color"]})

	# a pointer under the banner, aimed at the building
	var tri := PrismMesh.new()
	tri.size = Vector3(0.6, pointer_h, 0.02)
	var tm := StandardMaterial3D.new()
	tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tm.cull_mode = BaseMaterial3D.CULL_DISABLED
	tm.albedo_color = Color(0.2, 0.12, 0.06, 0.95)
	tm.render_priority = 1
	var tmi := MeshInstance3D.new()
	tmi.mesh = tri
	tmi.material_override = tm
	tmi.position = Vector3(0, pointer_h * 0.5, 0)
	tmi.rotation_degrees = Vector3(0, 0, 180)
	tmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(tmi)
	parts.append({"mat": tm, "base": tm.albedo_color})

	var ink := Color(0.16, 0.08, 0.03)
	var title_label := _float_text(title, 64, ps, ink)
	title_label.position = Vector3(0, cy + sub_h * 0.5, 0.001)
	holder.add_child(title_label)
	parts.append({"label": title_label, "base": ink})
	if subtitle != "":
		var sub_ink := Color(0.35, 0.2, 0.1)
		var sub_label := _float_text(subtitle, 38, ps, sub_ink)
		sub_label.position = Vector3(0, cy - title_h * 0.5 + 0.02, 0.001)
		holder.add_child(sub_label)
		parts.append({"label": sub_label, "base": sub_ink})

	_float_labels.append({"node": holder, "scale": variant, "max_dist": max_dist, "parts": parts})


func _float_text(text: String, font_size: int, pixel_size: float, color: Color) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = _sign_font()
	l.font_size = font_size
	l.pixel_size = pixel_size
	l.modulate = color
	l.outline_size = 0
	l.double_sided = true
	l.render_priority = 3
	l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return l


## Faces every floating label at the camera, scales it up with distance so
## it keeps a roughly constant size on screen beyond ~18 units, and fades it
## out when you're close enough that the building's own signs take over.
func _update_floating_labels() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var dim := 0.8 if GameManager.is_night() else 1.0
	for fl in _float_labels:
		var n: Node3D = fl["node"]
		var d := cam.global_position.distance_to(n.global_position)
		var s := clampf(d / 18.0, 0.7, 5.0) * float(fl["scale"])
		n.global_basis = cam.global_basis.scaled(Vector3.ONE * s)
		var a := clampf(inverse_lerp(8.0, 15.0, d), 0.0, 1.0)
		var far := float(fl["max_dist"])
		a *= 1.0 - smoothstep(far - 12.0, far, d)
		n.visible = a > 0.01
		if not n.visible:
			continue
		for part in fl["parts"]:
			var c: Color = part["base"]
			c = Color(c.r * dim, c.g * dim, c.b * dim, c.a * a)
			if part.has("mat"):
				part["mat"].albedo_color = c
			else:
				part["label"].modulate = c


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
	_add_floating_label(self, Vector3(0, 3.0, 0), "Market Square & Well", "", 0.9, 400.0)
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
	# Lift the name above the bell tower so the tower never hides it.
	var church_label: Node3D = _float_labels.back()["node"]
	church_label.position = Vector3(3.8, 15.6, 8.8)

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
	_add_floating_label(self, center + Vector3(0, 1.8, 0), "Graveyard", "", 1.0, 400.0)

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
		# Small label, only visible within sight of the lane. The painted
		# cross marks the quarantined "crossed houses" on the map.
		_add_floating_label(cottage, Vector3(0, size.y + _roof_height(size) + 0.4, 0),
				"Crossed House" if s["cross"] else "Cottage", "", 0.6, 55.0)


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
