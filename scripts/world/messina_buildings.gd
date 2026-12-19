extends RefCounted
## Buildings for "The Port of Messina, 1347": sun-bleached plaster and
## ashlar walls, low-pitched terracotta roofs, and (on Donna Isabella's
## villa) a free-standing round-arch loggia -- the Norman-Arab-Byzantine
## note the brief asked for. Written from scratch for this level: no
## half-timber framing, no jetties, no thatch. Doors are plain rectangular
## CSG cuts (same subtraction technique every CSG building in this game
## uses -- it's how Godot's CSGBox3D carves a doorway, not a borrowed
## design) so the player can always walk straight in.

const Surf := preload("res://scripts/world/surf.gd")
const Prims := preload("res://scripts/world/prims.gd")
const Furnish := preload("res://scripts/world/furnish.gd")

const T: float = 0.28          # wall thickness
const FLOOR_Y: float = 0.012


# ---------------------------------------------------------------------
# Generic shell: CSG walls with a walk-through doorway, an interior
# floor, and an interior light. Every building below is built on this.
# ---------------------------------------------------------------------
static func shell(parent: Node3D, origin: Vector3, yaw_deg: float, size: Vector3, wall_mat: Material,
		inner_mat: Material, door_w: float, door_h: float, door_x: float = 0.0,
		floor_mat: Material = null, light: float = 0.45) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	root.position = origin
	root.rotation_degrees = Vector3(0, yaw_deg, 0)
	root.set_meta("size", size)
	root.set_meta("door_w", door_w)
	root.set_meta("door_h", door_h)

	var wall := CSGBox3D.new()
	wall.name = "Wall"
	wall.size = size
	wall.position = Vector3(0, size.y * 0.5, 0)
	wall.use_collision = true
	wall.material = wall_mat
	root.add_child(wall)

	var hollow := CSGBox3D.new()
	hollow.name = "Hollow"
	hollow.material = inner_mat
	hollow.operation = CSGShape3D.OPERATION_SUBTRACTION
	var hollow_h := size.y - T + 0.1
	hollow.size = Vector3(size.x - T * 2.0, hollow_h, size.z - T * 2.0)
	hollow.position = Vector3(0, (-0.1 + size.y - T) * 0.5 - size.y * 0.5, 0)
	wall.add_child(hollow)

	var door := CSGBox3D.new()
	door.name = "Door"
	door.material = wall_mat
	door.operation = CSGShape3D.OPERATION_SUBTRACTION
	var dh := door_h + 0.15
	door.size = Vector3(door_w, dh, T + 0.8)
	door.position = Vector3(door_x, dh * 0.5 - size.y * 0.5, size.z * 0.5 - T * 0.5)
	wall.add_child(door)

	Prims.floor_quad(root, Vector2(size.x - T * 2.0 - 0.02, size.z - T * 2.0 - 0.02),
			floor_mat if floor_mat else Surf.p("flagstone_warm"), Vector3(0, FLOOR_Y, 0))

	if light > 0.0:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.86, 0.62)
		l.light_energy = light
		l.omni_range = maxf(size.x, size.z) * 0.9
		l.position = Vector3(0, size.y - 0.9, 0)
		root.add_child(l)
	return root


## A small square window cut through a side wall (reuses the same
## CSGBox3D subtraction as the doorway).
static func window_cut(wall: CSGBox3D, size: Vector3, side: String, off: float, y_center: float, w: float, h: float) -> void:
	var hx := size.x * 0.5
	var hz := size.z * 0.5
	var depth := T + 0.8
	var yc := y_center - size.y * 0.5
	var c := CSGBox3D.new()
	c.material = wall.material
	c.operation = CSGShape3D.OPERATION_SUBTRACTION
	match side:
		"front", "back":
			var sz := 1.0 if side == "front" else -1.0
			c.size = Vector3(w, h, depth)
			c.position = Vector3(off, yc, sz * (hz - T * 0.5))
		_:
			var sx := 1.0 if side == "right" else -1.0
			c.size = Vector3(depth, h, w)
			c.position = Vector3(sx * (hx - T * 0.5), yc, off)
	wall.add_child(c)


static func _on_side(size: Vector3, side: String, off: float, y: float) -> Transform3D:
	var hx := size.x * 0.5
	var hz := size.z * 0.5
	match side:
		"front":
			return Transform3D(Basis(Vector3.UP, 0.0), Vector3(off, y, hz))
		"back":
			return Transform3D(Basis(Vector3.UP, PI), Vector3(off, y, -hz))
		"right":
			return Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(hx, y, off))
		_:
			return Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-hx, y, off))


## Stone door jambs, a lintel, and the door leaf swung open against the wall.
static func door_dressing(root: Node3D, size: Vector3, door_w: float, door_h: float, door_x: float,
		jamb_mat: Material, leaf_mat: Material) -> void:
	var hz := size.z * 0.5
	var holder := Node3D.new()
	holder.position = Vector3(door_x, 0, hz)
	root.add_child(holder)
	for sx in [-1.0, 1.0]:
		# Inner face nudged 2cm further out than the raw door_w*0.5 hole edge:
		# shell()'s "Door" CSG subtraction is exactly door_w wide, so a jamb
		# box whose inner face sat at door_w*0.5 would be exactly coplanar
		# (same x, same -x/+x facing) with the CSG's own cut-reveal face over
		# the z-range where the jamb overlaps the wall thickness -- a Z-fight
		# in every doorway in every building. The 2cm offset embeds the jamb
		# into the solid pier instead, off that plane.
		Prims.box(holder, Vector3(0.26, door_h, 0.22), jamb_mat, Vector3(sx * (door_w * 0.5 + 0.15), door_h * 0.5, 0.05), Vector3.ZERO, true)
	Prims.box(holder, Vector3(door_w + 0.7, 0.26, 0.24), jamb_mat, Vector3(0, door_h + 0.13, 0.05))
	Prims.box(holder, Vector3(door_w + 0.4, 0.06, 0.4), Surf.p("flagstone"), Vector3(0, 0.03, 0.18))
	var pivot := Node3D.new()
	pivot.position = Vector3(-door_w * 0.5 + 0.02, 0, 0.09)
	pivot.rotation_degrees = Vector3(0, -100.0, 0)
	holder.add_child(pivot)
	Prims.box(pivot, Vector3(door_w * 0.95, door_h - 0.1, 0.07), leaf_mat, Vector3(door_w * 0.475, (door_h - 0.1) * 0.5, 0))


## Shutters, a stone sill and lintel on an exterior window.
static func window_dressing(root: Node3D, size: Vector3, side: String, off: float, y: float, w: float,
		h: float, shutter_mat: Material) -> void:
	var xf := _on_side(size, side, off, y)
	var holder := Node3D.new()
	holder.transform = xf
	root.add_child(holder)
	var stone := Surf.p("ashlar_pale")
	# Lintel/sill nudged 2cm further from the window's y-center than the raw
	# h*0.5 hole edge: window_cut()'s CSG subtraction top/bottom lands exactly
	# at y_center +/- h*0.5, so a lintel bottom (or sill top) sitting flush at
	# that same y would be exactly coplanar and same-facing with the CSG
	# hole's own cut face -- the same Z-fight as the door jamb above, but on
	# every window in every building. The 2cm offset embeds each stone into
	# the solid wall above/below the opening instead of sitting flush on it.
	Prims.box(holder, Vector3(w + 0.16, 0.08, 0.1), stone, Vector3(0, h * 0.5 + 0.06, 0.03))
	Prims.box(holder, Vector3(w + 0.22, 0.08, 0.16), stone, Vector3(0, -h * 0.5 - 0.06, 0.06))
	for sx in [-1.0, 1.0]:
		var pivot := Node3D.new()
		pivot.position = Vector3(sx * (w * 0.5 + 0.09), 0, 0.06)
		pivot.rotation_degrees = Vector3(0, -sx * 70.0, 0)
		holder.add_child(pivot)
		Prims.box(pivot, Vector3(w * 0.5, h * 0.96, 0.03), shutter_mat, Vector3(sx * w * 0.25, 0, 0))


## A shallow, low-pitched tile roof (nothing like the original village's
## steep thatch gables) with a plain ridge cap.
static func low_roof(root: Node3D, size: Vector3, mat: Material, pitch: float = 0.2, overhang: float = 0.45) -> float:
	var along_z := size.z >= size.x
	var span: float = size.x if along_z else size.z
	var length: float = size.z if along_z else size.x
	var roof_h: float = maxf(span, 2.0) * pitch
	var yaw := 0.0 if along_z else 90.0
	var holder := Node3D.new()
	# Sunk 2cm below the wall top on purpose: the roof prism's underside
	# would otherwise sit exactly flush with the CSG wall's top face (same
	# y, and the overhanging roof footprint fully overlaps the wall's), a
	# textbook Z-fight. The tiny embed is invisible but kills the flicker.
	holder.position = Vector3(0, size.y - 0.02, 0)
	holder.rotation_degrees = Vector3(0, yaw, 0)
	root.add_child(holder)
	var pw := span + overhang * 2.0
	var pl := length + overhang * 2.0
	Prims.prism(holder, Vector3(pw, roof_h, pl), mat, Vector3(0, roof_h * 0.5, 0), Vector3.ZERO, true)
	Prims.box(holder, Vector3(0.18, 0.12, pl + 0.08), Surf.p("plaster_cream"), Vector3(0, roof_h, 0))
	return roof_h


## A squat bell tower (campanile) beside a church, with a little pyramidal
## tile cap and an iron cross -- not enterable, just a silhouette.
static func campanile(parent: Node3D, local_pos: Vector3, w: float, h: float, mat: Material) -> void:
	var holder := Node3D.new()
	holder.position = local_pos
	parent.add_child(holder)
	Prims.box(holder, Vector3(w, h, w), mat, Vector3(0, h * 0.5, 0), Vector3.ZERO, false, true)
	Prims.box(holder, Vector3(w * 0.5, w * 0.6, w * 0.5), Surf.color(Color(0.05, 0.05, 0.06)), Vector3(0, h - w * 0.4, 0))
	# The cap prism is wider than the tower, so its bottom face would sit
	# exactly flush with (and fully cover) the tower's top face at y=h --
	# a Z-fight. Sunk 2cm into the tower top to kill it.
	Prims.prism(holder, Vector3(w + 0.3, w * 0.9, w + 0.3), Surf.p("tile_red"), Vector3(0, h + w * 0.45 - 0.02, 0), Vector3.ZERO, true)
	Prims.box(holder, Vector3(0.06, 0.5, 0.06), Surf.iron(), Vector3(0, h + w * 0.9 + 0.25, 0))
	Prims.box(holder, Vector3(0.3, 0.06, 0.06), Surf.iron(), Vector3(0, h + w * 0.9 + 0.4, 0))


## A free-standing round-arch arcade (a loggia): columns, semicircular
## voussoir arches between them, an architrave, and a small tiled canopy.
## Decorative only -- the nod to Sicily's Norman-Arab-Byzantine arches.
static func loggia(parent: Node3D, local_pos: Vector3, n: int, bay_w: float, h: float, mat: Material) -> void:
	var holder := Node3D.new()
	holder.position = local_pos
	parent.add_child(holder)
	var total_w := bay_w * float(n)
	var col_r := 0.22
	for i in range(n + 1):
		var x := -total_w * 0.5 + bay_w * float(i)
		Prims.cyl(holder, col_r, col_r * 1.15, h, mat, Vector3(x, h * 0.5, 0), Vector3.ZERO, 10, false, true)
		Prims.cyl(holder, col_r * 1.3, col_r * 1.3, 0.12, mat, Vector3(x, 0.06, 0), Vector3.ZERO, 10)
		# Shifted up 2cm so its top disc doesn't land exactly flush with the
		# shaft's own top disc (same y, capital wider -- a Z-fight otherwise).
		Prims.cyl(holder, col_r * 1.2, col_r * 1.2, 0.1, mat, Vector3(x, h - 0.03, 0), Vector3.ZERO, 10)
	for i in range(n):
		var xc := -total_w * 0.5 + bay_w * (float(i) + 0.5)
		var r := bay_w * 0.5 - col_r
		var k := 9
		for j in range(k):
			var a := PI * (float(j) + 0.5) / float(k)
			var apos := Vector3(xc + cos(a) * r, h + sin(a) * r, 0)
			Prims.box(holder, Vector3(0.26, 0.26, 0.22), mat, apos, Vector3(0, 0, rad_to_deg(a) - 90.0))
	Prims.box(holder, Vector3(total_w + 0.4, 0.18, 0.5), mat, Vector3(0, h + bay_w * 0.5 + 0.1, 0))
	Prims.box(holder, Vector3(total_w + 0.6, 0.08, 1.4), Surf.p("tile_orange"), Vector3(0, h + bay_w * 0.5 + 0.25, -0.3))


## Posts and a taut rope line -- a quarantine cordon.
static func rope_cordon(parent: Node3D, points: Array) -> void:
	var post_mat := Surf.p("oak")
	var rope_mat := Surf.color(Color(0.55, 0.42, 0.22), 0.9)
	for p in points:
		Prims.cyl(parent, 0.05, 0.06, 1.0, post_mat, p + Vector3(0, 0.5, 0), Vector3.ZERO, 8, false, true)
	for i in range(points.size() - 1):
		var a: Vector3 = points[i]
		var b: Vector3 = points[i + 1]
		var mid := (a + b) * 0.5 + Vector3(0, 0.85, 0)
		var length := a.distance_to(b)
		var dir := b - a
		var yaw := rad_to_deg(atan2(dir.x, dir.z))
		Prims.box(parent, Vector3(0.03, 0.03, length), rope_mat, mid, Vector3(0, yaw, 0))


# ---------------------------------------------------------------------
# Specific buildings
# ---------------------------------------------------------------------

## Chiesa di San Nicola -- the harbor church. Padre Costantino's domain.
static func church(parent: Node3D, pos: Vector3, yaw: float) -> Node3D:
	var size := Vector3(7.0, 6.5, 12.0)
	var root := shell(parent, pos, yaw, size, Surf.p("plaster_white"), Surf.p("plaster_white"),
			1.6, 2.3, 0.0, Surf.p("flagstone"), 0.5)
	var wall: CSGBox3D = root.get_node("Wall")
	window_cut(wall, size, "right", 3.0, 3.2, 0.6, 1.0)
	window_cut(wall, size, "right", -1.0, 3.2, 0.6, 1.0)
	window_cut(wall, size, "left", 3.0, 3.2, 0.6, 1.0)
	window_cut(wall, size, "left", -1.0, 3.2, 0.6, 1.0)
	door_dressing(root, size, 1.6, 2.3, 0.0, Surf.p("ashlar_pale"), Surf.p("plank_dark"))
	window_dressing(root, size, "right", 3.0, 3.2, 0.6, 1.0, Surf.p("plank_weathered"))
	window_dressing(root, size, "right", -1.0, 3.2, 0.6, 1.0, Surf.p("plank_weathered"))
	window_dressing(root, size, "left", 3.0, 3.2, 0.6, 1.0, Surf.p("plank_weathered"))
	window_dressing(root, size, "left", -1.0, 3.2, 0.6, 1.0, Surf.p("plank_weathered"))
	low_roof(root, size, Surf.p("tile_red"), 0.18, 0.5)
	campanile(root, Vector3(size.x * 0.5 + 1.3, 0, -size.z * 0.28), 1.6, 9.0, Surf.p("plaster_white"))
	Furnish.bench(root, Vector3(-1.2, 0, 0.5), 0.0, 2.0)
	Furnish.bench(root, Vector3(1.2, 0, 0.5), 0.0, 2.0)
	Furnish.bench(root, Vector3(-1.2, 0, -2.0), 0.0, 2.0)
	Furnish.bench(root, Vector3(1.2, 0, -2.0), 0.0, 2.0)
	Furnish.candlestand(root, Vector3(0, 0, -4.6))
	Furnish.cauldron(root, Vector3(1.5, 0, -5.4), 0.55)
	# A cleric's cot in the back corner, behind the last bench (the sacristy end).
	Furnish.bed(root, Vector3(-2.4, 0, -4.7), 0.0, Color(0.28, 0.28, 0.32), Vector2(0.85, 1.7))
	return root


## Donna Isabella's hillside villa, set apart from the harbor's grime --
## this building carries the loggia (the brief's "arch moment").
static func villa_isabella(parent: Node3D, pos: Vector3, yaw: float) -> Node3D:
	var size := Vector3(9.0, 5.6, 8.0)
	var root := shell(parent, pos, yaw, size, Surf.p("plaster_ochre"), Surf.p("plaster_cream"),
			1.5, 2.3, 0.0, Surf.p("flagstone_warm"), 0.5)
	var wall: CSGBox3D = root.get_node("Wall")
	window_cut(wall, size, "right", 1.6, 2.6, 0.7, 1.0)
	window_cut(wall, size, "left", 1.6, 2.6, 0.7, 1.0)
	door_dressing(root, size, 1.5, 2.3, 0.0, Surf.p("ashlar_pale"), Surf.p("plank_dark"))
	window_dressing(root, size, "right", 1.6, 2.6, 0.7, 1.0, Surf.p("plank_warm"))
	window_dressing(root, size, "left", 1.6, 2.6, 0.7, 1.0, Surf.p("plank_warm"))
	low_roof(root, size, Surf.p("tile_orange"), 0.16, 0.55)
	loggia(root, Vector3(0, 0, size.z * 0.5 + 2.3), 3, 1.8, 2.6, Surf.p("ashlar_pale"))
	Furnish.table(root, Vector3(0, 0, -1.0), 0.0, Vector2(1.3, 0.8))
	Furnish.chair(root, Vector3(0.9, 0, -1.0), -90.0)
	Furnish.chair(root, Vector3(-0.9, 0, -1.0), 90.0)
	Furnish.rug(root, Vector3(0, 0, 0.5), 0.0, Vector2(2.2, 1.6), Color(0.5, 0.1, 0.15))
	Furnish.chest(root, Vector3(-3.0, 0, -2.0))
	# Isabella's own bed, against the far east wall.
	Furnish.bed(root, Vector3(3.2, 0, -2.6), 0.0, Color(0.5, 0.1, 0.15), Vector2(0.95, 1.9))
	return root


## The Dogana -- the customs house. Notaio Ruggero's office, and this
## level's "library": a lectern plus a shelf of four books.
static func dogana(parent: Node3D, pos: Vector3, yaw: float) -> Node3D:
	var size := Vector3(7.0, 5.4, 8.0)
	var root := shell(parent, pos, yaw, size, Surf.p("plaster_cream"), Surf.p("plaster_white"),
			1.5, 2.2, 0.0, Surf.p("flagstone"), 0.55)
	var wall: CSGBox3D = root.get_node("Wall")
	window_cut(wall, size, "right", 2.0, 2.3, 0.6, 0.9)
	door_dressing(root, size, 1.5, 2.2, 0.0, Surf.p("ashlar_pale"), Surf.p("plank_dark"))
	window_dressing(root, size, "right", 2.0, 2.3, 0.6, 0.9, Surf.p("plank_weathered"))
	low_roof(root, size, Surf.p("tile_red"), 0.18, 0.45)
	Furnish.shelf(root, Vector3(0, 0, -size.z * 0.5 + 0.3), 0.0, 3.0, 3, "books")
	Furnish.table(root, Vector3(-1.4, 0, 0.5), 90.0, Vector2(1.6, 0.8))
	Furnish.book_stack(root, Vector3(-1.4, 0.82, 0.5), 3)
	Furnish.crate(root, Vector3(2.4, 0, 1.5))
	Furnish.barrel(root, Vector3(2.4, 0, 0.0))
	# The notary's cot in the back-west corner, for the nights the ledgers run late.
	Furnish.bed(root, Vector3(-2.4, 0, -2.4), 0.0, Color(0.3, 0.32, 0.4), Vector2(0.85, 1.7))
	return root


## Mastro Cecco's bakery, right in the market square.
static func bakery(parent: Node3D, pos: Vector3, yaw: float) -> Node3D:
	var size := Vector3(5.5, 5.0, 6.0)
	var root := shell(parent, pos, yaw, size, Surf.p("plaster_cream"), Surf.p("plaster_white"),
			1.4, 2.1, 0.0, Surf.p("flagstone_warm"), 0.6)
	var wall: CSGBox3D = root.get_node("Wall")
	window_cut(wall, size, "left", 1.4, 2.1, 0.55, 0.8)
	door_dressing(root, size, 1.4, 2.1, 0.0, Surf.p("ashlar_pale"), Surf.p("plank_dark"))
	window_dressing(root, size, "left", 1.4, 2.1, 0.55, 0.8, Surf.p("plank_warm"))
	low_roof(root, size, Surf.p("tile_red"), 0.2, 0.4)
	Prims.box(root, Vector3(1.3, 1.1, 0.9), Surf.p("rubble_warm"), Vector3(1.7, 0.55, -size.z * 0.5 + 0.6), Vector3.ZERO, false, true)
	Prims.cyl(root, 0.35, 0.35, 0.5, Surf.color(Color(0.1, 0.08, 0.07)), Vector3(1.7, 0.75, -size.z * 0.5 + 1.05), Vector3(90, 0, 0), 10)
	Furnish.table(root, Vector3(-1.2, 0, 0.5), 0.0, Vector2(1.2, 0.7))
	Furnish.loaf(root, Vector3(-1.3, 0.86, 0.3))
	Furnish.loaf(root, Vector3(-1.0, 0.86, 0.65))
	Furnish.sack(root, Vector3(1.8, 0, 1.6), Color(0.75, 0.65, 0.4), 0.3)
	# Cecco sleeps beside the warm ovens.
	Furnish.bed(root, Vector3(1.6, 0, -0.6), 0.0, Color(0.6, 0.5, 0.3), Vector2(0.9, 1.8))
	return root


## Pino's harbor tavern -- hearth, benches and a straw cot to rest on.
static func tavern(parent: Node3D, pos: Vector3, yaw: float) -> Node3D:
	var size := Vector3(6.5, 5.2, 8.0)
	var root := shell(parent, pos, yaw, size, Surf.p("plaster_white"), Surf.p("plaster_cream"),
			1.5, 2.15, 0.0, Surf.p("flagstone"), 0.55)
	var wall: CSGBox3D = root.get_node("Wall")
	window_cut(wall, size, "right", 2.5, 2.1, 0.6, 0.8)
	window_cut(wall, size, "left", 2.5, 2.1, 0.6, 0.8)
	door_dressing(root, size, 1.5, 2.15, 0.0, Surf.p("ashlar_pale"), Surf.p("plank_dark"))
	window_dressing(root, size, "right", 2.5, 2.1, 0.6, 0.8, Surf.p("plank_weathered"))
	window_dressing(root, size, "left", 2.5, 2.1, 0.6, 0.8, Surf.p("plank_weathered"))
	low_roof(root, size, Surf.p("tile_orange"), 0.18, 0.45)
	Furnish.hearth(root, Vector3(0, 0, -size.z * 0.5 + 0.45), 0.0, size.y - 0.5, 1.4)
	Furnish.table(root, Vector3(-1.6, 0, 1.0), 0.0, Vector2(1.2, 0.8))
	Furnish.bench(root, Vector3(-1.6, 0, 0.3), 0.0, 1.1)
	Furnish.barrel(root, Vector3(2.4, 0, 1.8))
	Furnish.barrel(root, Vector3(2.4, 0, 0.6))
	Furnish.bed(root, Vector3(1.8, 0, -2.2), 0.0, Color(0.5, 0.45, 0.4), Vector2(0.9, 1.7), true)
	return root


## Nino and Turi's dockhands' shed, right on the quay.
static func dockhands_shed(parent: Node3D, pos: Vector3, yaw: float) -> Node3D:
	var size := Vector3(6.0, 4.3, 7.0)
	var root := shell(parent, pos, yaw, size, Surf.p("plank_weathered"), Surf.p("plank_dark"),
			1.4, 2.0, 0.0, Surf.p("dirt"), 0.4)
	var wall: CSGBox3D = root.get_node("Wall")
	window_cut(wall, size, "left", 2.0, 1.9, 0.5, 0.6)
	door_dressing(root, size, 1.4, 2.0, 0.0, Surf.p("oak"), Surf.p("plank_dark"))
	window_dressing(root, size, "left", 2.0, 1.9, 0.5, 0.6, Surf.p("plank_dark"))
	low_roof(root, size, Surf.p("tile_orange"), 0.16, 0.4)
	Furnish.chest(root, Vector3(1.6, 0, 1.6))
	Furnish.bale(root, Vector3(-1.8, 0, 1.6))
	Furnish.rain_barrel(root, Vector3(2.2, 0, -1.6))
	Furnish.crate(root, Vector3(-2.0, 0, -1.3))
	# Two straw pallets for Nino and Turi.
	Furnish.bed(root, Vector3(-0.9, 0, -2.2), 0.0, Color(0.4, 0.35, 0.3), Vector2(0.85, 1.7), true)
	Furnish.bed(root, Vector3(0.5, 0, -2.2), 0.0, Color(0.4, 0.35, 0.3), Vector2(0.85, 1.7), true)
	return root


## Donna Agata's herbalist hut.
static func herbalist_hut(parent: Node3D, pos: Vector3, yaw: float) -> Node3D:
	var size := Vector3(4.2, 3.8, 5.0)
	var root := shell(parent, pos, yaw, size, Surf.p("plaster_ochre"), Surf.p("plaster_cream"),
			1.2, 1.95, 0.0, Surf.p("dirt"), 0.45)
	var wall: CSGBox3D = root.get_node("Wall")
	window_cut(wall, size, "right", 1.3, 1.6, 0.5, 0.6)
	door_dressing(root, size, 1.2, 1.95, 0.0, Surf.p("rubble"), Surf.p("plank_weathered"))
	window_dressing(root, size, "right", 1.3, 1.6, 0.5, 0.6, Surf.p("plank_warm"))
	low_roof(root, size, Surf.p("tile_red"), 0.2, 0.35)
	Furnish.hanging_herbs(root, Vector3(0, size.y - 0.4, 0), 8, 1.2, 4)
	Furnish.shelf(root, Vector3(-1.6, 0, -1.8), 0.0, 2.0, 2, "jars")
	Furnish.table(root, Vector3(0.8, 0, 1.0), 0.0, Vector2(1.0, 0.6))
	# Agata's cot along the east wall, clear of the table and the doorway.
	Furnish.bed(root, Vector3(1.25, 0, -1.2), 0.0, Color(0.35, 0.45, 0.3), Vector2(0.8, 1.7))
	return root


## Fra Benedetto's infirmary -- a canvas lean-to, not a walled building.
static func infirmary_tent(parent: Node3D, pos: Vector3, yaw: float) -> Node3D:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees = Vector3(0, yaw, 0)
	parent.add_child(holder)
	var cloth := Surf.color(Color(0.75, 0.7, 0.58), 0.9)
	var poles := Surf.p("oak")
	for sx in [-1.8, 1.8]:
		for sz in [-2.2, 2.2]:
			Prims.cyl(holder, 0.06, 0.06, 2.4, poles, Vector3(sx, 1.2, sz), Vector3.ZERO, 8, false, true)
	Prims.box(holder, Vector3(4.0, 0.08, 4.8), cloth, Vector3(0, 2.3, 0), Vector3(8, 0, 0))
	Prims.box(holder, Vector3(4.0, 2.2, 0.1), cloth, Vector3(0, 1.1, 2.4))
	Furnish.bed(holder, Vector3(-1.0, 0, 0.5), 0.0, Color(0.5, 0.25, 0.2), Vector2(0.9, 1.9), true)
	Furnish.bed(holder, Vector3(1.0, 0, 0.5), 0.0, Color(0.5, 0.25, 0.2), Vector2(0.9, 1.9), true)
	Furnish.crate(holder, Vector3(1.8, 0, -1.6))
	Furnish.jar(holder, Vector3(1.6, 0.0, -1.0), Color(0.5, 0.3, 0.2))
	return holder


## The lazaretto -- the quarantine hospital, set apart from the rest of
## the town. Rows of straw pallets instead of beds.
static func lazaretto(parent: Node3D, pos: Vector3, yaw: float) -> Node3D:
	var size := Vector3(7.0, 3.6, 9.0)
	var root := shell(parent, pos, yaw, size, Surf.p("plank_weathered"), Surf.p("plank_dark"),
			1.4, 1.95, 0.0, Surf.p("straw"), 0.35)
	var wall: CSGBox3D = root.get_node("Wall")
	window_cut(wall, size, "right", 2.5, 1.7, 0.5, 0.6)
	window_cut(wall, size, "left", 2.5, 1.7, 0.5, 0.6)
	door_dressing(root, size, 1.4, 1.95, 0.0, Surf.p("oak"), Surf.p("plank_dark"))
	window_dressing(root, size, "right", 2.5, 1.7, 0.5, 0.6, Surf.p("plank_dark"))
	window_dressing(root, size, "left", 2.5, 1.7, 0.5, 0.6, Surf.p("plank_dark"))
	low_roof(root, size, Surf.p("tile_orange"), 0.14, 0.4)
	for i in range(4):
		var z := -size.z * 0.5 + 1.5 + float(i) * 1.9
		Furnish.bed(root, Vector3(-size.x * 0.5 + 1.4, 0, z), 0.0, Color(0.4, 0.4, 0.4), Vector2(0.85, 1.7), true)
	return root


## An open plague pit outside the town core -- mounded earth, rough
## crosses, bones. Cola's grim post.
static func graveyard(parent: Node3D, pos: Vector3, yaw: float) -> Node3D:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees = Vector3(0, yaw, 0)
	parent.add_child(holder)
	var dirt := Surf.p("dirt")
	Prims.box(holder, Vector3(6.0, 0.05, 2.6), Surf.color(Color(0.08, 0.07, 0.06)), Vector3(0, -0.2, -1.0))
	for i in range(10):
		var x := -5.0 + float(i) * 1.1 + randf_range(-0.2, 0.2)
		Prims.box(holder, Vector3(0.9, 0.3, 0.6), dirt, Vector3(x, 0.1, -2.0 + randf_range(-0.3, 0.3)), Vector3(0, randf_range(-10, 10), 0))
	for i in range(6):
		var x2 := -4.0 + float(i) * 1.6
		Prims.box(holder, Vector3(0.08, 0.9, 0.05), Surf.p("oak"), Vector3(x2, 0.45, 2.2), Vector3(0, 0, randf_range(-6, 6)))
		# Crossbar nudged 3cm forward in Z: at identical depth to the post
		# it would share an exact coincident front/back face -- the classic
		# "decorative cross nailed flush" Z-fight -- instead of reading as
		# lashed on top of it.
		Prims.box(holder, Vector3(0.5, 0.08, 0.05), Surf.p("oak"), Vector3(x2, 0.75, 2.23), Vector3(0, 0, randf_range(-6, 6)))
	Furnish.skull(holder, Vector3(2.0, 0.0, 0.6))
	Furnish.skull(holder, Vector3(-1.4, 0.0, 1.0))
	Furnish.crate(holder, Vector3(3.6, 0, 1.4))
	return holder


## A shuttered, boarded-up house marked with a plague cross -- nobody
## goes in or out. Where the masked figure is glimpsed after dark.
static func quarantined_house(parent: Node3D, pos: Vector3, yaw: float) -> Node3D:
	var size := Vector3(4.0, 3.6, 4.5)
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees = Vector3(0, yaw, 0)
	parent.add_child(holder)
	Prims.box(holder, size, Surf.p("plaster_grey"), Vector3(0, size.y * 0.5, 0), Vector3.ZERO, false, true)
	low_roof(holder, size, Surf.p("slate_dark"), 0.2, 0.35)
	Prims.box(holder, Vector3(1.1, 2.0, 0.08), Surf.p("plank_dark"), Vector3(0, 1.0, size.z * 0.5 + 0.04))
	for a in [35.0, -35.0]:
		Prims.box(holder, Vector3(0.06, 1.3, 0.03), Surf.color(Color(0.5, 0.05, 0.05)), Vector3(0, 1.0, size.z * 0.5 + 0.06), Vector3(0, 0, a))
	for sx in [-1.0, 1.0]:
		Prims.box(holder, Vector3(0.6, 0.7, 0.06), Surf.p("plank_dark"), Vector3(sx * 1.3, 1.8, size.z * 0.5 + 0.04))
	return holder


## A harbor warehouse -- bigger than the dockhands' shed, stacked with the
## crates, barrels, sacks and baled goods a working 1347 port would be
## piled with. Built on the same shell as every other building here, just
## scaled up. Used twice (east and west harbor flanks) to make the quay
## read as a crowded working waterfront instead of two lonely sheds.
static func warehouse(parent: Node3D, pos: Vector3, yaw: float) -> Node3D:
	var size := Vector3(9.0, 6.0, 11.0)
	var root := shell(parent, pos, yaw, size, Surf.p("plank_weathered"), Surf.p("plank_dark"),
			1.8, 2.6, 0.0, Surf.p("dirt"), 0.4)
	var wall: CSGBox3D = root.get_node("Wall")
	window_cut(wall, size, "left", 3.0, 2.2, 0.6, 0.7)
	window_cut(wall, size, "right", 3.0, 2.2, 0.6, 0.7)
	door_dressing(root, size, 1.8, 2.6, 0.0, Surf.p("oak"), Surf.p("plank_dark"))
	window_dressing(root, size, "left", 3.0, 2.2, 0.6, 0.7, Surf.p("plank_dark"))
	window_dressing(root, size, "right", 3.0, 2.2, 0.6, 0.7, Surf.p("plank_dark"))
	low_roof(root, size, Surf.p("tile_orange"), 0.14, 0.45)
	Furnish.crate(root, Vector3(2.6, 0, 2.2))
	Furnish.crate(root, Vector3(3.1, 0, 1.1))
	Furnish.barrel(root, Vector3(-2.6, 0, 2.6))
	Furnish.barrel(root, Vector3(-2.6, 0, 1.3))
	Furnish.sack(root, Vector3(-3.0, 0, -2.2), Color(0.68, 0.6, 0.42), 0.32)
	Furnish.sack(root, Vector3(-2.3, 0, -2.7), Color(0.68, 0.6, 0.42), 0.3)
	Furnish.bale(root, Vector3(2.8, 0, -2.7))
	Furnish.chest(root, Vector3(-2.8, 0, 0.0))
	# A sailor's straw pallet in the back corner, for a dockhand sleeping off a watch.
	Furnish.bed(root, Vector3(-3.3, 0, -4.3), 0.0, Color(0.45, 0.4, 0.38), Vector2(0.85, 1.7), true)
	return root


## Mastro Gino's chandlery -- the second shop, selling pitch, cordage and
## ships' stores to Capitano Grimaldi's crews, in the empty gap west of
## the square.
static func chandlery(parent: Node3D, pos: Vector3, yaw: float) -> Node3D:
	var size := Vector3(5.0, 4.6, 6.0)
	var root := shell(parent, pos, yaw, size, Surf.p("plaster_cream"), Surf.p("plaster_white"),
			1.3, 2.0, 0.0, Surf.p("flagstone_warm"), 0.5)
	var wall: CSGBox3D = root.get_node("Wall")
	window_cut(wall, size, "right", 1.5, 2.0, 0.55, 0.75)
	door_dressing(root, size, 1.3, 2.0, 0.0, Surf.p("ashlar_pale"), Surf.p("plank_dark"))
	window_dressing(root, size, "right", 1.5, 2.0, 0.55, 0.75, Surf.p("plank_weathered"))
	low_roof(root, size, Surf.p("tile_red"), 0.2, 0.4)
	Furnish.shelf(root, Vector3(-1.4, 0, -1.6), 0.0, 2.0, 2, "jars")
	Furnish.table(root, Vector3(0.9, 0, 0.9), 0.0, Vector2(1.0, 0.6))
	Furnish.crate(root, Vector3(1.6, 0, -1.6))
	Furnish.barrel(root, Vector3(-1.6, 0, 1.4))
	# Mastro Gino's cot, wedged along the west wall between shelf and barrel.
	Furnish.bed(root, Vector3(-1.7, 0, -0.2), 0.0, Color(0.45, 0.35, 0.25), Vector2(0.8, 1.7))
	return root


## A small open-air market stall: four posts, a tilted canvas awning, and
## a table of wares. Reads as crowding/liveliness in the square without
## needing a full walled shell -- the player can see straight through and
## walk between the posts, so it adds no door to check clearance for.
static func market_stall(parent: Node3D, pos: Vector3, yaw: float, canopy: Color) -> Node3D:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees = Vector3(0, yaw, 0)
	parent.add_child(holder)
	var post_mat := Surf.p("oak")
	var cloth := Surf.color(canopy, 0.85)
	# The canopy box is tilted 6 deg about X, so its underside's height
	# varies with z even though all 4 posts used to share one height (2.0).
	# Solving the tilted plane at z=+-0.7 (post x doesn't matter -- an
	# X-rotation only mixes Y and Z) gives an underside height of ~1.9463
	# at z=+0.7 and ~2.0934 at z=-0.7. The uniform 2.0 post let the +z
	# posts poke ~5.4cm through the cloth while the -z posts fell ~9.3cm
	# short of it. Matching each post's height to its own side (minus a
	# 1.5cm embed) fixes both.
	var post_h := {1.0: 1.9463 - 0.015, -1.0: 2.0934 - 0.015}
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var h: float = post_h[sz]
			Prims.cyl(holder, 0.05, 0.06, h, post_mat, Vector3(sx * 0.9, h * 0.5, sz * 0.7), Vector3.ZERO, 8, false, true)
	Prims.box(holder, Vector3(2.0, 0.06, 1.6), cloth, Vector3(0, 2.05, 0), Vector3(6, 0, 0))
	Furnish.table(holder, Vector3(0, 0, 0), 0.0, Vector2(1.6, 0.7))
	Furnish.crate(holder, Vector3(0.9, 0, 0.6))
	Furnish.sack(holder, Vector3(-0.9, 0, 0.5), Color(0.7, 0.6, 0.4), 0.28)
	return holder


## A small roadside shrine: a stone niche, a plaster recess, a tiled little
## gable cap, an iron cross, and a candlestand -- added in the density pass
## to fill a gap in the town core. Not enterable, no NPC or clue tied to it.
static func wayside_shrine(parent: Node3D, pos: Vector3, yaw: float) -> Node3D:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees = Vector3(0, yaw, 0)
	parent.add_child(holder)
	var stone := Surf.p("ashlar_pale")
	Prims.box(holder, Vector3(1.6, 2.2, 0.5), stone, Vector3(0, 1.1, 0), Vector3.ZERO, false, true)
	Prims.box(holder, Vector3(1.1, 1.5, 0.3), Surf.p("plaster_white"), Vector3(0, 1.1, 0.12))
	# Cap sunk 2cm into the niche's top face (same Z-fight fix as low_roof())
	# instead of sitting exactly flush with it.
	Prims.prism(holder, Vector3(1.7, 0.6, 0.55), stone, Vector3(0, 2.48, 0), Vector3.ZERO)
	Prims.box(holder, Vector3(0.05, 0.6, 0.03), Surf.iron(), Vector3(0, 2.85, 0))
	Prims.box(holder, Vector3(0.22, 0.05, 0.03), Surf.iron(), Vector3(0, 3.0, 0))
	Furnish.candlestand(holder, Vector3(0, 0, 0.5))
	return holder


## A tall narrow watch-tower by the quay -- not enterable, just a silhouette.
static func watchtower(parent: Node3D, pos: Vector3, yaw: float) -> Node3D:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees = Vector3(0, yaw, 0)
	parent.add_child(holder)
	var mat := Surf.p("rubble_warm")
	Prims.box(holder, Vector3(2.2, 8.0, 2.2), mat, Vector3(0, 4.0, 0), Vector3.ZERO, false, true)
	Prims.box(holder, Vector3(2.6, 0.3, 2.6), mat, Vector3(0, 8.1, 0))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			Prims.box(holder, Vector3(0.1, 1.0, 0.1), Surf.p("oak"), Vector3(sx * 1.1, 8.7, sz * 1.1))
	Prims.box(holder, Vector3(2.6, 0.08, 2.6), Surf.p("oak"), Vector3(0, 8.75, 0))
	Prims.prism(holder, Vector3(2.8, 1.4, 2.8), Surf.p("tile_red"), Vector3(0, 9.5, 0), Vector3.ZERO, true)
	return holder
