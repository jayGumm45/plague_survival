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

const Surf := preload("res://scripts/world/surf.gd")
const Prims := preload("res://scripts/world/prims.gd")
const Furnish := preload("res://scripts/world/furnish.gd")
const Architecture := preload("res://scripts/world/architecture.gd")
const StoryBuildings := preload("res://scripts/world/story_buildings.gd")
const FarmBuildings := preload("res://scripts/world/farm_buildings.gd")
const Trails := preload("res://scripts/world/trails.gd")
const RatManager := preload("res://scripts/world/rat_manager.gd")

const RNG_SEED: int = 1300
const WALL_THICKNESS: float = 0.3
const DOOR_WIDTH: float = 1.3
const DOOR_HEIGHT: float = 2.15

const Boundary := preload("res://scripts/world/boundary.gd")

var _rng := RandomNumberGenerator.new()
var _mat_cache: Dictionary = {}
var _house_counter: int = 0
var _mill_wheel: Node3D = null
## Every building's footprint and doorstep, for the trail network and rats.
var _buildings: Array = []
var trail_data: Dictionary = {}

## Buildings with flagstone floors; every other interior is boards.
const STONE_FLOORS: Array[String] = ["Church", "ManorHouse"]


## What is underfoot at `pos`: "stone", "wood", "cobble", "dirt" or "grass".
## Used for the player's footsteps.
func surface_at(pos: Vector3) -> String:
	for b in _buildings:
		var local: Vector3 = Basis(Vector3.UP, deg_to_rad(b["yaw"])).inverse() * (pos - b["origin"])
		if absf(local.x) < b["size"].x * 0.5 and absf(local.z) < b["size"].z * 0.5:
			return "stone" if String(b["name"]) in STONE_FLOORS else "wood"
	var flat := Vector2(pos.x, pos.z)
	if flat.length() < Trails.SQUARE_RADIUS:
		return "cobble"
	for point in trail_data.get("points", []):
		if flat.distance_squared_to(Vector2(point.x, point.z)) < 2.6:
			return "dirt"
	return "grass"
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
	add_to_group("village_decor")
	_rng.seed = RNG_SEED
	_style_ground()
	_build_market_stalls()
	_build_story_buildings()
	_build_library()
	_build_manor_house()
	_build_tavern()
	FarmBuildings.smithy(self)
	_build_stables()
	FarmBuildings.barn(self)
	FarmBuildings.mill(self)
	_build_graveyard()
	_build_cottages()
	_build_farmland()
	_build_street_lamps()
	_build_tree_line()
	_build_well_cover()
	_build_trails_and_signs()
	_build_rats()
	Boundary.village(self)
	_cull_small_details()


## Small detail meshes (mugs, jars, candles, door studs...) are invisible from
## far away, so stop drawing them past a distance. Keeps the draw-call count
## sane with this much detail in the village.
func _cull_small_details() -> void:
	for node in find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null or mi.visibility_range_end > 0.0:
			continue
		var s := mi.global_transform.basis.get_scale()
		var diag := (mi.mesh.get_aabb().size * s).length()
		if diag < 0.8:
			mi.visibility_range_end = 38.0
			mi.visibility_range_end_margin = 6.0
		elif diag < 2.2:
			mi.visibility_range_end = 80.0
			mi.visibility_range_end_margin = 10.0


func _process(delta: float) -> void:
	if _mill_wheel:
		_mill_wheel.rotate_object_local(Vector3.RIGHT, delta * 0.35)
	_time += delta
	for sw in _swingers:
		sw["node"].rotation.z = sin(_time * 1.15 + sw["phase"]) * 0.05
	_update_floating_labels()


## Textured grass for the ground (the village scene gives it a flat colour).
func _style_ground() -> void:
	var ground := get_parent().get_node_or_null("Ground") if get_parent() else null
	if ground:
		ground.material = Surf.p("grass")


## The one entry point every building goes through: builds the shell via
## Architecture, hangs its signs, and records it for trails and rats.
func house(origin: Vector3, yaw_deg: float, size: Vector3, opts: Dictionary,
		sign_text: String = "", label_text: String = "") -> Node3D:
	var root := Architecture.build(self, origin, yaw_deg, size, opts)
	root.name = "House_%d" % _house_counter
	_house_counter += 1
	if label_text != "":
		_add_sign(root, size, sign_text if sign_text != "" else label_text, label_text)
	var pad: float = root.get_meta("front_pad", 0.0)
	_buildings.append({
		"name": label_text if label_text != "" else root.name,
		"origin": origin, "yaw": yaw_deg, "size": size,
		"stoop": root.to_global(Vector3(0, 0, size.z * 0.5 + pad + 1.6)),
	})
	return root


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
			# Same depth (0.05) and z-centre as the upright below -- nudge the
			# crossbar a hair toward the viewer so the two don't Z-fight.
			_em_box(e, Vector3(0.07, 0.38, 0.05), cream, Vector3(0, 0, 0))
			_em_box(e, Vector3(0.24, 0.07, 0.05), cream, Vector3(0, 0.07, 0.01))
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
			# The gold cross's bar and upright share the same depth and
			# z-centre -- nudge the bar forward a touch to stop them Z-fighting.
			_em_box(e, Vector3(0.3, 0.045, 0.05), gold, Vector3(0, 0.06, 0.01))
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
			# Handle and the fork's cross-strap share the same depth (0.035)
			# and z-centre where they overlap -- nudge the strap forward
			# slightly so it doesn't Z-fight with the handle behind it.
			_em_box(e, Vector3(0.035, 0.36, 0.035), Color(0.6, 0.45, 0.25), Vector3(0, -0.03, 0))
			_em_box(e, Vector3(0.2, 0.03, 0.035), iron, Vector3(0, 0.12, 0.008))
			for k in [-1.0, 0.0, 1.0]:
				_em_box(e, Vector3(0.02, 0.13, 0.025), iron, Vector3(k * 0.09, 0.19, 0))
		"wheel":
			_em_ring(e, 0.115, 0.15, Color(0.45, 0.32, 0.18), Vector3.ZERO)
			# All 4 spokes only roll about Z (the sign-normal axis), so their
			# depth faces never move apart on their own -- stagger each one
			# a hair in z or all four would Z-fight across the hub.
			for k in 4:
				_em_box(e, Vector3(0.025, 0.28, 0.03), Color(0.45, 0.32, 0.18), Vector3(0, 0, (k - 1.5) * 0.004), Vector3(0, 0, k * 45.0))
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
	var door_w: float = root.get_meta("door_w", DOOR_WIDTH)
	var door_h: float = root.get_meta("door_h", DOOR_HEIGHT)
	var split: float = root.get_meta("jetty_split", 0.0)
	var pad: float = root.get_meta("front_pad", 0.0)
	var front := size.z * 0.5 + pad
	var wall_top := split if split > 0.0 else size.y

	# --- lintel board over the door --------------------------------------
	var k := clampf(size.x / 7.0, 0.95, 1.5)
	var plank_h := 0.42 * k
	var tw := _text_px(title, 64)
	var ps := minf(plank_h * 0.5 / 45.0, (size.x - 1.0) / tw)
	var plank_w := tw * ps + 0.55
	var py := minf(door_h + 0.35 + plank_h * 0.5, wall_top - plank_h * 0.5 - 0.1)
	var plank := Node3D.new()
	plank.position = Vector3(0, py, front + 0.04)
	root.add_child(plank)
	_em_box(plank, Vector3(plank_w, plank_h, 0.07), wood, Vector3.ZERO)
	_em_box(plank, Vector3(plank_w + 0.08, 0.045, 0.09), dark, Vector3(0, plank_h * 0.5, 0))
	_em_box(plank, Vector3(plank_w + 0.08, 0.045, 0.09), dark, Vector3(0, -plank_h * 0.5, 0))
	# The side trim shares the top/bottom trim's depth (0.09) and z-centre, so
	# at the mitred corners they'd otherwise sit exactly flush and Z-fight.
	for sx in [-1.0, 1.0]:
		_em_box(plank, Vector3(0.045, plank_h, 0.09), dark, Vector3(sx * plank_w * 0.5, 0, 0.006))
		_em_cyl(plank, 0.018, 0.018, 0.02, iron, Vector3(sx * (plank_w * 0.5 - 0.1), 0, 0.045), Vector3(90, 0, 0))
	plank.add_child(_sign_text(title, 64, ps, Vector3(0, 0, 0.041), 0.0, paint))

	# --- hanging sign on an iron bracket -----------------------------------
	var sx := -(door_w * 0.5 + 0.95)
	var arm_y := minf(wall_top - 0.28, 3.1)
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
	# The side strips share the top/bottom strips' depth (0.09) and z-centre,
	# so at the mitred corners they'd otherwise sit exactly flush and Z-fight.
	for d in [-1.0, 1.0]:  # frame
		_em_box(swing, Vector3(0.09, 0.045, board_w + 0.08), dark, Vector3(0, board_y + d * board_h * 0.5, 0))
		_em_box(swing, Vector3(0.09, board_h, 0.045), dark, Vector3(0.006, board_y, d * board_w * 0.5))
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
	pole.use_collision = true
	add_child(pole)

	# Flame quads start at the holder's own origin and grow upward, so
	# placing the holder flush with the pole's tip (y 1.1 + half-height 1.1
	# = 2.2) keeps the flame sitting on the post instead of floating above it.
	Prims.flame(self, pos + Vector3(0, 2.2, 0), 1.3, 7.0, 0.12, "night_lights")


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


## `gate_world`/`gate_width`, when `has_gate` is true, leave a walkable gap
## centred on the point of the run closest to `gate_world` (posts skipped,
## rails split in two) -- used so a paddock fence can have an opening
## instead of blocking whatever it runs past.
func _build_fence_run(a: Vector3, b: Vector3, has_gate: bool = false, gate_world: Vector3 = Vector3.ZERO, gate_width: float = 1.4) -> void:
	var dist := a.distance_to(b)
	if dist < 0.01:
		return
	var dir := (b - a).normalized()
	var post_spacing := 3.2
	var steps := maxi(1, int(dist / post_spacing))
	var mat := Surf.p("plank_weathered")
	var gate_at: float = clampf((gate_world - a).dot(dir), 0.0, dist) if has_gate else -1.0
	var gate_lo := gate_at - gate_width * 0.5
	var gate_hi := gate_at + gate_width * 0.5
	for i in range(steps + 1):
		var t := dist * float(i) / float(steps)
		if has_gate and t > gate_lo and t < gate_hi:
			continue
		var p := a + dir * t
		var post := CSGBox3D.new()
		post.size = Vector3(0.12, 0.9, 0.12)
		post.position = p + Vector3(0, 0.45, 0)
		post.use_collision = true
		post.material = mat
		add_child(post)

	var yaw: float = rad_to_deg(atan2(dir.x, dir.z))
	if has_gate and gate_lo > 0.05 and gate_hi < dist - 0.05:
		var seg_starts: Array[float] = [0.0, gate_hi]
		var seg_ends: Array[float] = [gate_lo, dist]
		for si in range(2):
			var seg_len: float = seg_ends[si] - seg_starts[si]
			var seg_mid: Vector3 = a + dir * (seg_starts[si] + seg_len * 0.5)
			for rail_y in [0.3, 0.68]:
				var rail := CSGBox3D.new()
				rail.size = Vector3(0.06, 0.06, seg_len)
				rail.position = seg_mid + Vector3(0, rail_y, 0)
				rail.rotation_degrees = Vector3(0, yaw, 0)
				rail.use_collision = true
				rail.material = mat
				add_child(rail)
	else:
		var mid := a.lerp(b, 0.5)
		for rail_y in [0.3, 0.68]:
			var rail := CSGBox3D.new()
			rail.size = Vector3(0.06, 0.06, dist)
			rail.position = mid + Vector3(0, rail_y, 0)
			rail.rotation_degrees = Vector3(0, yaw, 0)
			rail.use_collision = true
			rail.material = mat
			add_child(rail)


## `gate_south_world`/`gate_width`: leave a gate-sized gap in the rectangle's
## south run (the `-hd` edge) nearest that world point. Used for the paddock
## fence so its near edge doesn't wall off whatever door it runs past.
func _build_fence_rect(center: Vector3, dims: Vector2, gate_south_world: Vector3 = Vector3.ZERO, gate_width: float = 0.0) -> void:
	var hw := dims.x * 0.5
	var hd := dims.y * 0.5
	if gate_width > 0.0:
		_build_fence_run(center + Vector3(-hw, 0, -hd), center + Vector3(hw, 0, -hd), true, gate_south_world, gate_width)
	else:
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
	wall.material = Surf.p("rubble")
	add_child(wall)


func _build_gate_posts(a: Vector3, b: Vector3) -> void:
	for p in [a, b]:
		var post := CSGBox3D.new()
		post.size = Vector3(0.4, 1.4, 0.4)
		post.position = p + Vector3(0, 0.7, 0)
		post.use_collision = true
		post.material = Surf.p("ashlar_grey")
		add_child(post)


func _build_banner(pos: Vector3, yaw_deg: float, color: Color) -> void:
	var pole := CSGCylinder3D.new()
	pole.radius = 0.07
	pole.height = 4.0
	pole.position = pos + Vector3(0, 2.0, 0)
	pole.use_collision = true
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
	bed.material = Surf.p("earth_floor")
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

	# CSGCylinder3D's cone tapers from full radius at its local -Y end up to a
	# point at +Y (confirmed by _build_tree's canopy, which rests its wide
	# base on the trunk) -- so left at identity rotation this dome is wide at
	# the bottom (world y 0.25) and narrows to a point up top (y 1.55), the
	# shape the mouth box below is sized to sit flush inside near its base.
	var dome := CSGCylinder3D.new()
	dome.radius = 1.1
	dome.height = 1.3
	dome.cone = true
	dome.position = Vector3(0, 0.9, 0)
	dome.use_collision = true
	dome.material = Surf.p("brick_red")
	root.add_child(dome)

	var mouth := CSGBox3D.new()
	mouth.size = Vector3(0.5, 0.5, 0.3)
	mouth.position = Vector3(0, 0.45, 0.9)
	mouth.use_collision = true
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

	# The awning is a PrismMesh (size 2.6 x 0.9 x 1.6) centred at y=2.1: it
	# tapers along local X from a full-width base (world y 1.65) to a
	# zero-width ridge at local x=0 (world y 2.55), with Z unchanged -- a
	# standard gable, confirmed against every other roof in this codebase
	# built the same way (e.g. _roof() in architecture.gd). At the legs'
	# x = +-1.1 (base half-width 1.3), the sloped roof surface sits at
	# world y = 2.1 + (-0.45 + (1 - 1.1/1.3) * 0.9) = 1.78846, independent
	# of z since the taper doesn't vary along Z. The old fixed leg height
	# of 1.8 put the leg top 1.15cm *above* that surface -- the poles
	# poking through the roof the player reported. Shortening the legs to
	# 1.7735 (a 1.5cm embed below the real roof surface, base still at
	# ground level) fixes it without opening a visible gap.
	var leg_h := 1.7735
	for x_off in [-1.1, 1.1]:
		for z_off in [-0.6, 0.6]:
			var leg := CSGBox3D.new()
			leg.size = Vector3(0.08, leg_h, 0.08)
			leg.position = Vector3(x_off, leg_h * 0.5, z_off)
			leg.use_collision = true
			leg.material = _get_mat(Color(0.25, 0.18, 0.12))
			root.add_child(leg)


# ---------------------------------------------------------------------
# Buildings. The shells, signs and furnishings are built in
# story_buildings.gd and farm_buildings.gd; this file lays the village out
# and adds the world-space extras around them.
# ---------------------------------------------------------------------

func _build_story_buildings() -> void:
	StoryBuildings.church(self)
	StoryBuildings.shed(self)
	StoryBuildings.herb_hut(self)
	_build_herb_garden(Vector3(-22, 0, 12.5))
	StoryBuildings.bakery(self)
	_build_oven(Vector3(-9.0, 0, -5.3), -10.0)
	StoryBuildings.apothecary(self)


## The village library, where Brother Anselm keeps the books the mystery
## turns on. Shelves line the north, east and south walls; the readable
## books and the lending ledger are Inspectable nodes in Village.tscn,
## placed against these shelves. World-space footprint: x 18..26,
## z -21..-11, door in the west wall at (18, -16).
func _build_library() -> void:
	StoryBuildings.library(self)

	# Own RNG so adding the library doesn't reshuffle the rest of the village.
	var spine_rng := RandomNumberGenerator.new()
	spine_rng.seed = 77
	var shelf_mat := Surf.p("oak")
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
		# Rows of decorative book spines along the shelf face, with a board
		# between each row.
		var along_z: bool = sh["size"].z > sh["size"].x
		var length: float = sh["size"].z if along_z else sh["size"].x
		for row_y in [0.5, 1.1, 1.7]:
			var board := MeshInstance3D.new()
			var bb := BoxMesh.new()
			bb.size = Vector3(0.1, 0.05, length) if along_z else Vector3(length, 0.05, 0.1)
			board.mesh = bb
			board.material_override = Surf.p("oak_light")
			var f_off := -0.3 if along_z else (0.3 if sh["pos"].z < -16.0 else -0.3)
			board.position = sh["pos"] + (Vector3(f_off, row_y - 1.2 - 0.02, 0) if along_z else Vector3(0, row_y - 1.2 - 0.02, f_off))
			add_child(board)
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
				spine.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(spine)
				x += w + 0.02

	Furnish.table(self, Vector3(20.2, 0, -18.2), 0.0, Vector2(1.2, 2.2), 0.8, Surf.p("oak"))
	var light := OmniLight3D.new()
	light.position = Vector3(22, 3.2, -16)
	light.light_color = Color(0.95, 0.78, 0.55)
	light.light_energy = 0.9
	light.omni_range = 8.0
	add_child(light)
	_build_lamp(Vector3(15.5, 0, -16))


func _build_manor_house() -> void:
	StoryBuildings.manor(self)
	_build_stone_wall_rect(Vector3(46, 0, -2), Vector2(26, 20), "west", 4.0)
	_build_banner(Vector3(35.5, 0, -6), 0.0, Color(0.5, 0.08, 0.1))
	_build_banner(Vector3(35.5, 0, 2), 0.0, Color(0.5, 0.08, 0.1))
	_build_lamp(Vector3(37, 0, -2))


func _build_tavern() -> void:
	StoryBuildings.tavern(self)


func _build_stables() -> void:
	FarmBuildings.stables(self)
	# The paddock's near (south) edge runs right past the stable's own front
	# door at x=-18, z~=33 -- leave a gate there so fixing fence collision
	# (posts/rails previously had none, so this never mattered) didn't wall
	# the player out of the building they're meant to walk into.
	_build_fence_rect(Vector3(-18, 0, 38), Vector2(14, 8), Vector3(-18, 0, 34), 2.0)


## A roof over the village well, with a windlass, rope and bucket, and a
## stone rim round the water.
func _build_well_cover() -> void:
	var w := Node3D.new()
	w.name = "WellCover"
	add_child(w)
	var stone := Surf.p("rubble")
	Prims.torus(w, 0.72, 1.05, stone, Vector3(0, 0.82, 0), Vector3.ZERO, true)
	# Prims.torus has no collider of its own; the stone rim (tube radius
	# (1.05-0.72)*0.5 = 0.165, so it spans y 0.655-0.985) is knee/waist height
	# and would otherwise let the player walk straight through it into the
	# well shaft, so give it a cylinder collider covering the whole rim.
	var rim_body := StaticBody3D.new()
	rim_body.position = Vector3(0, 0.82, 0)
	var rim_shape := CollisionShape3D.new()
	var rim_cyl := CylinderShape3D.new()
	rim_cyl.radius = 1.05
	rim_cyl.height = 0.33
	rim_shape.shape = rim_cyl
	rim_body.add_child(rim_shape)
	w.add_child(rim_body)
	Prims.cyl(w, 0.78, 0.78, 0.02, Surf.color(Color(0.1, 0.18, 0.2, 0.95), 0.05), Vector3(0, 0.8, 0), Vector3.ZERO, 16)
	for sx in [-1.0, 1.0]:
		Prims.box(w, Vector3(0.14, 2.3, 0.14), Surf.p("oak"), Vector3(sx * 0.95, 1.15, 0), Vector3.ZERO, true, true)
	Prims.box(w, Vector3(2.2, 0.14, 0.14), Surf.p("oak"), Vector3(0, 2.3, 0), Vector3.ZERO, true)
	Prims.prism(w, Vector3(2.5, 0.8, 1.9), Surf.p("shingle"), Vector3(0, 2.7, 0), Vector3(0, 90, 0), true)
	Prims.solid(w, Vector3(2.5, 0.8, 1.9), Vector3(0, 2.7, 0), Vector3(0, 90, 0))  # prism() has no collider of its own
	Prims.cyl(w, 0.07, 0.07, 1.9, Surf.p("oak"), Vector3(0, 1.75, 0), Vector3(0, 0, 90), 8, true)
	Prims.box(w, Vector3(0.05, 0.05, 0.4), Surf.p("oak"), Vector3(1.0, 1.75, 0.2))
	Prims.cyl(w, 0.012, 0.012, 0.9, Surf.color(Color(0.5, 0.42, 0.28)), Vector3(0, 1.3, 0), Vector3.ZERO, 4)
	Prims.cyl(w, 0.14, 0.11, 0.2, Surf.p("plank_weathered"), Vector3(0, 0.82, 0), Vector3.ZERO, 10)


# ---------------------------------------------------------------------
# Trails, signposts and rats
# ---------------------------------------------------------------------

func _door_of(label: String) -> Vector3:
	for b in _buildings:
		if b["name"] == label:
			return b["stoop"]
	return Vector3.ZERO


## Moves a point out of any building footprint (signposts must not end up inside one).
func _nudge_out(p: Vector3) -> Vector3:
	for attempt in range(8):
		var hit := false
		for b in _buildings:
			var half := Vector2(b["size"].x * 0.5 + 1.0, b["size"].z * 0.5 + 1.0)
			if Trails._segment_hits_rect(Vector2(p.x, p.z), Vector2(p.x, p.z), Vector2(b["origin"].x, b["origin"].z), b["yaw"], half):
				var away := Vector3(p.x - b["origin"].x, 0, p.z - b["origin"].z).normalized()
				p += away * 2.0
				hit = true
		if not hit:
			break
	return p


func _build_trails_and_signs() -> void:
	var obstacles: Array = []
	obstacles.append({"center": Vector2(0, -46), "yaw": 0.0, "half": Vector2(11.8, 8.8)})   # graveyard walls
	for st in [Vector3(-7, 0, -7), Vector3(7, 0, -7), Vector3(-7, 0, 7), Vector3(7, 0, 7)]:
		obstacles.append({"center": Vector2(st.x, st.z), "yaw": 0.0, "half": Vector2(2.0, 2.0)})
	var church := get_node_or_null("Church")
	if church:
		var t: Vector3 = church.to_global(Vector3(3.8, 0, 8.8))
		obstacles.append({"center": Vector2(t.x, t.z), "yaw": church.rotation_degrees.y, "half": Vector2(2.6, 2.6)})
		var a: Vector3 = church.to_global(Vector3(0, 0, -9.0))
		obstacles.append({"center": Vector2(a.x, a.z), "yaw": church.rotation_degrees.y, "half": Vector2(3.6, 3.6)})
	var manor := get_node_or_null("ManorHouse")
	if manor:
		var mt: Vector3 = manor.to_global(Vector3(9.0, 0, -5.5))
		obstacles.append({"center": Vector2(mt.x, mt.z), "yaw": manor.rotation_degrees.y, "half": Vector2(2.6, 2.6)})
	obstacles.append({"center": Vector2(-35.0, 55.0), "yaw": 0.0, "half": Vector2(2.4, 12.0)})   # the mill stream

	trail_data = Trails.build(self, _buildings, obstacles, [Vector3(-13.0, 0, -46.0)])

	# --- signposts at the square and the crossroads ---------------------------
	var sf := _sign_font()
	var entries_square: Array = []
	for nm in ["Church", "Library", "Manor House", "Tavern", "Bakery", "Smithy", "Stables", "Great Barn", "Mill", "Herbalist's Hut"]:
		entries_square.append({"text": nm, "target": _door_of(nm)})
	Trails.signpost(self, _nudge_out(Vector3(3.0, 0, 4.4)), entries_square, sf)
	var west: Array = []
	for nm in ["Tavern", "Herbalist's Hut", "Apothecary", "Mill", "Bakery"]:
		west.append({"text": nm, "target": _door_of(nm)})
	Trails.signpost(self, _nudge_out(Vector3(-19.0, 0, -2.6)), west, sf)
	var south: Array = []
	for nm in ["Smithy", "Stables", "Great Barn", "Mill"]:
		south.append({"text": nm, "target": _door_of(nm)})
	south.append({"text": "Crossed House", "target": Vector3(-4, 0, 26)})
	Trails.signpost(self, _nudge_out(Vector3(3.5, 0, 15.5)), south, sf)
	var north: Array = []
	for nm in ["Church", "Gravedigger's Shed"]:
		north.append({"text": nm, "target": _door_of(nm)})
	north.append({"text": "Graveyard", "target": Vector3(-13, 0, -46)})
	north.append({"text": "Library", "target": _door_of("Library")})
	Trails.signpost(self, _nudge_out(Vector3(-4.8, 0, -19.5)), north, sf)
	var east: Array = []
	for nm in ["Manor House", "Library", "Great Barn", "Smithy"]:
		east.append({"text": nm, "target": _door_of(nm)})
	Trails.signpost(self, _nudge_out(Vector3(27.0, 0, -6.5)), east, sf)


func _build_rats() -> void:
	var rm := RatManager.new()
	rm.name = "Rats"
	add_child(rm)
	var pts: Array = trail_data.get("points", []).duplicate()
	# a few more spots round the graveyard and market, where rats would gather
	for gp in [Vector3(-6, 0, -46), Vector3(6, 0, -48), Vector3(0, 0, -50), Vector3(-6, 0, 6), Vector3(6, 0, -6)]:
		pts.append(gp)
	var indoor: Array = []
	for pair in [["Bakery", Vector3(-1.0, 0.1, -1.0)], ["Tavern", Vector3(-1.5, 0.1, -2.2)], ["GreatBarn", Vector3(1.0, 0.1, -1.0)],
			["Mill", Vector3(-1.5, 0.1, 0.5)], ["Stables", Vector3(0.0, 0.1, -0.5)]]:
		var b := get_node_or_null(pair[0])
		if b:
			indoor.append({"pos": b.to_global(pair[1]), "radius": 2.5})
	rm.setup(pts, indoor)


func _build_graveyard() -> void:
	var center := Vector3(0, 0, -46)
	# The gate is on the west side: the church's apse fills the old south one.
	_build_stone_wall_rect(center, Vector2(22, 16), "west", 3.0)
	_add_floating_label(self, center + Vector3(0, 1.8, 0), "Graveyard", "", 1.0, 400.0)

	_build_dead_tree(center + Vector3(-8.5, 0, -5.5))

	var rows := 3
	var cols := 5
	for r in range(rows):
		for c in range(cols):
			var gx: float = center.x - 8.0 + c * 4.0 + _rng.randf_range(-0.4, 0.4)
			var gz: float = center.z - 5.0 + r * 4.0 + _rng.randf_range(-0.4, 0.4)
			var gyaw: float = _rng.randf_range(-8.0, 8.0)
			if Vector2(gx, gz).distance_to(Vector2(0, -39.9)) < 3.6:
				continue    # that's under the church's apse
			_build_grave(Vector3(gx, 0, gz), gyaw, r * cols + c)
	# a wooden cross by the gate and a few scattered stones
	_build_grave(Vector3(-9.5, 0, -43.0), 10.0, 1)
	_build_grave(Vector3(7.5, 0, -52.0), -12.0, 2)


## One grave: a headstone (slab, rounded, or a cross), and a mound of earth.
func _build_grave(pos: Vector3, yaw: float, k: int) -> void:
	var h := Node3D.new()
	h.position = pos
	h.rotation_degrees = Vector3(0, yaw, 0)
	add_child(h)
	var stone := Surf.p("ashlar_grey")
	match k % 4:
		0:   # plain slab
			Prims.box(h, Vector3(0.55, 0.9, 0.12), stone, Vector3(0, 0.45, 0), Vector3.ZERO, true, true)
		1:   # round-topped
			Prims.box(h, Vector3(0.55, 0.7, 0.12), stone, Vector3(0, 0.35, 0), Vector3.ZERO, true, true)
			Prims.cyl(h, 0.275, 0.275, 0.12, stone, Vector3(0, 0.7, 0), Vector3(90, 0, 0), 12, true, true)
		2:   # stone cross
			Prims.box(h, Vector3(0.16, 1.0, 0.12), stone, Vector3(0, 0.5, 0), Vector3.ZERO, true, true)
			Prims.box(h, Vector3(0.55, 0.15, 0.12), stone, Vector3(0, 0.75, 0.01), Vector3.ZERO, true, true)
		_:   # a leaning wooden cross
			Prims.box(h, Vector3(0.1, 0.95, 0.1), Surf.p("plank_weathered"), Vector3(0, 0.47, 0), Vector3(0, 0, 8), true, true)
			Prims.box(h, Vector3(0.5, 0.09, 0.09), Surf.p("plank_weathered"), Vector3(0.04, 0.72, 0), Vector3(0, 0, 8), true, true)
	Prims.sph(h, 0.5, Surf.p("earth_floor"), Vector3(0, 0.04, 0.85), Vector3(0.8, 0.25, 1.6))


func _build_cottages() -> void:
	# Positions pulled closer to their nearest neighbor (roughly a third
	# tighter) than the original layout, while keeping clear of the
	# hardcoded story/farm buildings in story_buildings.gd/farm_buildings.gd
	# (those positions aren't ours to move) so the trail network -- built
	# fresh from _buildings in _build_trails_and_signs() -- still reaches
	# every door.
	var specs := [
		{"pos": Vector3(-39.65, 0, 7.15), "yaw": 15.0, "cross": true},
		{"pos": Vector3(-38.35, 0, 18.85), "yaw": -25.0, "cross": false},
		{"pos": Vector3(-18, 0, -22), "yaw": 30.0, "cross": false},
		{"pos": Vector3(4.25, 0, 19.4), "yaw": -15.0, "cross": false},
		{"pos": Vector3(-2.25, 0, 24.6), "yaw": 5.0, "cross": true},
		{"pos": Vector3(22.1, 0, 15.05), "yaw": 40.0, "cross": false},
		{"pos": Vector3(29.9, 0, 18.95), "yaw": -20.0, "cross": false},
	]
	for i in range(specs.size()):
		var s = specs[i]
		# The footprint draws come from the shared RNG, exactly as before, so
		# the rest of the village (trees, graves) stays where it was.
		var size := Vector3(_rng.randf_range(4.5, 5.5), _rng.randf_range(2.8, 3.3), _rng.randf_range(4.0, 5.0))
		_rng.randf()
		FarmBuildings.cottage(self, i, s["pos"], s["yaw"], size, s["cross"])


func _build_farmland() -> void:
	_build_field(Vector3(6, 0, 50), Vector2(16, 10))
	_build_field(Vector3(-52, 0, 14), Vector2(14, 10))


func _build_field(pos: Vector3, dims: Vector2) -> void:
	var plot := CSGBox3D.new()
	plot.size = Vector3(dims.x, 0.2, dims.y)
	# -0.4 buried the whole 0.2-tall slab below ground (top at -0.3): the
	# tilled patch was invisible. -0.04 keeps its top just above y=0.
	plot.position = pos + Vector3(0, -0.04, 0)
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
