extends RefCounted
## The edge of each town. Every level gets an unseen barrier around its play
## area, dressed as something that belongs there (deep forest, city walls, a
## harbour breakwater), plus scenery beyond it so the world appears to go on.

const Surf := preload("res://scripts/world/surf.gd")
const Prims := preload("res://scripts/world/prims.gd")

## The village clearing: radius of the point where the forest closes in.
const FOREST_RADIUS := 66.0

## Messina: landward walls, and the breakwater out in the harbour.
const MESSINA_WEST := -66.0
const MESSINA_EAST := 62.0
const MESSINA_NORTH := -58.0
const MESSINA_MOLE := 92.0
const MESSINA_SHORE := 52.0

## Cairo: the wall's corners, clockwise. The step in the west wall takes in
## the graveyard, and the city gate sits in the stretch at x = -63.
## Pulled in further this pass on every side except the gate's own x = -63
## (left untouched -- the gate's pylons, lintel and door assembly are all
## built at that exact x, in both this file and cairo_decor.gd's
## Buildings.gate() call, so moving it means reworking the whole gate, not
## just the wall) now that the interior itself has been packed with six
## more infill buildings and a widened market: the east wall comes in from
## x=58 to x=55, the south wall from z=-54 to z=-52, the graveyard bite
## from x=-70 to x=-68 (and its kink point from z=-22 to z=-20), while the
## gate-side west wall and the whole north wall (z=26) are left exactly as
## they were -- the citadel's own outcrop already sits only ~0.5m clear of
## the z=26 line (see cairo_citadel.gd ORIGIN/TIER1_TOP), so that margin is
## not touched in either direction.
## Re-checked by hand against every building, the graveyard scatter, and
## the six new infill buildings added this pass -- worst-case clearances:
## the loom house to the new x=55 east wall, ~2.1m; the mosque's own south
## face to the new z=-52 south wall, ~1.8m; the graveyard's westmost marker
## (rng-extreme) to the new x=-68 graveyard wall, ~2.2m. All real, all
## outside the wall's own collision box.
const CAIRO_WALL: Array[Vector2] = [
	Vector2(-63, 26), Vector2(-63, -20), Vector2(-68, -20), Vector2(-68, -52),
	Vector2(55, -52), Vector2(55, 26),
]


# ---------------------------------------------------------------- village

static func village(parent: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6600

	var ring: Array[Vector2] = []
	for i in range(48):
		ring.append(Vector2.from_angle(TAU * i / 48.0) * (FOREST_RADIUS + 0.6))
	_barrier(parent, ring)

	var trunks: Array[Transform3D] = []
	var crowns: Array[Transform3D] = []
	var tops: Array[Transform3D] = []
	var bushes: Array[Transform3D] = []

	# Brambles packed along the edge: this is what stops you.
	for i in range(520):
		var a := TAU * i / 520.0 + rng.randf_range(-0.01, 0.01)
		var r := FOREST_RADIUS + rng.randf_range(0.0, 2.6)
		var s := rng.randf_range(0.8, 1.6)
		var p := Vector2.from_angle(a) * r
		bushes.append(_xf(Vector3(p.x, 0.45 * s, p.y), Vector3(s, s * rng.randf_range(0.7, 1.2), s), rng.randf() * TAU))

	# The forest behind them, thick enough that you cannot see through it.
	var r := FOREST_RADIUS + 1.8
	while r < 94.0:
		var n := int(TAU * r / 3.1)
		for i in range(n):
			var a := TAU * (i + rng.randf_range(-0.4, 0.4)) / n
			var p := Vector2.from_angle(a) * (r + rng.randf_range(-1.2, 1.2))
			var s := rng.randf_range(0.9, 1.7)
			var yaw := rng.randf() * TAU
			trunks.append(_xf(Vector3(p.x, 1.3 * s, p.y), Vector3(s, s, s), yaw))
			crowns.append(_xf(Vector3(p.x, 3.3 * s, p.y), Vector3(s, s, s), yaw))
			tops.append(_xf(Vector3(p.x, 4.9 * s, p.y), Vector3(s, s, s), yaw))
		r += 3.4

	_scatter(parent, _cone(0.18, 0.28, 2.6), Surf.color(Color(0.2, 0.14, 0.09), 1.0), trunks)
	_scatter(parent, _cone(0.0, 2.1, 3.6), Surf.color(Color(0.09, 0.17, 0.1), 1.0), crowns)
	_scatter(parent, _cone(0.0, 1.4, 2.8), Surf.color(Color(0.11, 0.2, 0.12), 1.0), tops)
	_scatter(parent, _lump(1.0), Surf.color(Color(0.12, 0.2, 0.09), 1.0), bushes)

	_outer_land(parent, Surf.color(Color(0.13, 0.19, 0.09), 1.0))
	_hills(parent, Color(0.13, 0.2, 0.17), 150.0, 0.0, TAU, rng)


# ---------------------------------------------------------------- Messina

static func messina(parent: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1347
	var w := MESSINA_WEST
	var e := MESSINA_EAST
	var n := MESSINA_NORTH
	var m := MESSINA_MOLE
	_barrier(parent, [Vector2(w, n), Vector2(e, n), Vector2(e, m), Vector2(w, m)])

	var stone := Surf.p("rubble")
	# City walls on land, running down into the sea on both sides.
	_wall(parent, Vector2(w, n), Vector2(e, n), stone, 6.5)
	_wall(parent, Vector2(e, n), Vector2(e, m), stone, 6.5)
	_wall(parent, Vector2(w, m), Vector2(w, n), stone, 6.5)
	for c in [Vector2(w, n), Vector2(e, n), Vector2(w, MESSINA_SHORE), Vector2(e, MESSINA_SHORE),
			Vector2((w + e) * 0.5, n)]:
		_tower(parent, c, stone, Surf.p("tile_red"), 9.5)

	# The breakwater: tumbled rock, with a harbour light at each end.
	var rocks: Array[Transform3D] = []
	var x := w - 4.0
	while x < e + 4.0:
		for row in range(5):
			var s := rng.randf_range(1.0, 2.4) * (1.0 if row > 0 else 0.7)
			var pos := Vector3(x + rng.randf_range(-0.8, 0.8), rng.randf_range(-0.5, 0.4) + (0.7 if row in [1, 2] else 0.0),
					m + 0.6 + row * 2.6 + rng.randf_range(-0.6, 0.6))
			rocks.append(_xf(pos, Vector3(s, s * rng.randf_range(0.6, 1.0), s), rng.randf() * TAU))
		x += 1.6
	_scatter(parent, _rock(), Surf.p("rubble_dark"), rocks)
	for tx in [w, e]:
		_tower(parent, Vector2(tx, m + 4.0), stone, Surf.p("tile_red"), 10.0)
		Prims.flame(parent, Vector3(tx, 13.6, m + 4.0), 1.5, 16.0, 0.5, "night_lights")

	# Open sea past the breakwater, with ships riding at anchor.
	var sea := Surf.color(Color(0.08, 0.19, 0.26), 0.15)
	Prims.box(parent, Vector3(1000, 0.1, 400), sea, Vector3(0, -0.08, 305))
	for ship in [Vector3(-48, 0, 135), Vector3(14, 0, 165), Vector3(70, 0, 128)]:
		_far_ship(parent, ship, rng.randf_range(-40.0, 40.0))

	# The rest of the city climbing away behind the walls, then mountains.
	_outer_land(parent, Surf.color(Color(0.42, 0.36, 0.27), 1.0), 105.0)
	var walls := Surf.color(Color(0.74, 0.66, 0.5), 0.95)
	var roofs := Surf.color(Color(0.55, 0.24, 0.15), 0.9)
	_far_town(parent, Rect2(w, n - 40.0, e - w, 34.0), 70, walls, roofs, rng)
	_far_town(parent, Rect2(w - 28.0, n, 23.0, 100.0), 40, walls, roofs, rng)
	_far_town(parent, Rect2(e + 5.0, n, 17.0, 100.0), 30, walls, roofs, rng)
	_hills(parent, Color(0.27, 0.3, 0.3), 170.0, PI * 0.85, PI * 2.15, rng)
	_hills(parent, Color(0.3, 0.38, 0.47), 330.0, PI * 0.2, PI * 0.8, rng)


# ---------------------------------------------------------------- Cairo

static func cairo(parent: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1348
	_barrier(parent, CAIRO_WALL)

	var stone := Surf.p("rubble_warm")
	for i in range(CAIRO_WALL.size()):
		var a := CAIRO_WALL[i]
		var b := CAIRO_WALL[(i + 1) % CAIRO_WALL.size()]
		if i == 0:
			# Leave room for the gatehouse built by the level itself.
			_wall(parent, a, Vector2(a.x, 9.0), stone, 6.0)
			_wall(parent, Vector2(a.x, -9.0), b, stone, 6.0)
		else:
			_wall(parent, a, b, stone, 6.0)
		_tower(parent, a, stone, stone, 8.0)
	# Mid-wall watchtowers along the south, east and north stretches -- kept
	# on the wall line itself after the perimeter was pulled in again this
	# pass (south z=-54->-52, east x=58->55; north z=26 and the gate-side
	# west wall are unchanged, so those two towers keep their positions)
	# rather than left floating outside the smaller footprint.
	for c in [Vector2(-24, -52), Vector2(24, -52), Vector2(55, -12), Vector2(10, 26), Vector2(-30, 26)]:
		_tower(parent, c, stone, stone, 8.0)

	# The great doors, barred by order of the qadi, under a stone lintel.
	var gx := CAIRO_WALL[0].x
	var wood := Surf.p("plank_dark")
	for sz in [-1.0, 1.0]:
		Prims.box(parent, Vector3(0.35, 4.0, 1.98), wood, Vector3(gx, 2.0, sz * 1.0))
		for y in [0.8, 2.0, 3.2]:
			Prims.box(parent, Vector3(0.42, 0.14, 1.9), Surf.iron(), Vector3(gx, y, sz * 1.0))
	Prims.box(parent, Vector3(0.5, 0.3, 4.4), wood, Vector3(gx + 0.3, 1.5, 0))
	Prims.box(parent, Vector3(2.0, 1.4, 6.2), stone, Vector3(gx, 4.7, 0))

	# The city goes on: roofs, domes and minarets, and far off the pyramids.
	_outer_land(parent, Surf.color(Color(0.5, 0.42, 0.29), 1.0))
	var walls := Surf.color(Color(0.72, 0.57, 0.37), 0.95)
	var domes := Surf.color(Color(0.78, 0.7, 0.55), 0.8)
	for area in [Rect2(-66, -100, 134, 34), Rect2(72, -62, 26, 104), Rect2(-66, 42, 134, 34), Rect2(-100, 8, 31, 34)]:
		_far_town(parent, area, int(area.get_area() / 90.0), walls, null, rng)
		for i in range(2):
			var p := Vector3(rng.randf_range(area.position.x, area.end.x), 0, rng.randf_range(area.position.y, area.end.y))
			_minaret(parent, p, walls, domes, rng.randf_range(13.0, 19.0))
			var q := Vector3(rng.randf_range(area.position.x, area.end.x), 0, rng.randf_range(area.position.y, area.end.y))
			Prims.box(parent, Vector3(7, 6, 7), walls, q + Vector3(0, 3, 0))
			Prims.sph(parent, 3.2, domes, q + Vector3(0, 6, 0))
	var sand := Surf.color(Color(0.68, 0.55, 0.36), 1.0)
	for spec in [[Vector3(-270, 0, -60), 46.0], [Vector3(-290, 0, 20), 40.0], [Vector3(-300, 0, 85), 22.0]]:
		var h: float = spec[1]
		var pyramid := _cone(0.0, h * 1.1, h)
		pyramid.radial_segments = 4
		pyramid.rings = 0
		Prims.mesh(parent, pyramid, sand, spec[0] + Vector3(0, h * 0.5, 0))


# ---------------------------------------------------------------- shared

## An unseen wall along a closed outline, reaching well below the sea floor
## and far above anything the player can jump.
static func _barrier(parent: Node3D, points: Array) -> void:
	var body := StaticBody3D.new()
	body.name = "Boundary"
	parent.add_child(body)
	for i in range(points.size()):
		var a: Vector2 = points[i]
		var b: Vector2 = points[(i + 1) % points.size()]
		var d := b - a
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(d.length() + 1.6, 30.0, 1.6)
		shape.shape = box
		var mid := (a + b) * 0.5
		shape.position = Vector3(mid.x, 7.0, mid.y)
		shape.rotation.y = -d.angle()
		body.add_child(shape)


## A crenellated stretch of wall from `a` to `b`.
static func _wall(parent: Node3D, a: Vector2, b: Vector2, mat: Material, h: float) -> void:
	var d := b - a
	var mid := (a + b) * 0.5
	var yaw := -rad_to_deg(d.angle())
	# Sunk well below ground so it still reads as a wall where it meets water.
	Prims.box(parent, Vector3(d.length(), h + 4.0, 1.4), mat, Vector3(mid.x, h * 0.5 - 2.0, mid.y), Vector3(0, yaw, 0))
	var merlons: Array[Transform3D] = []
	var count := int(d.length() / 1.8)
	for i in range(count):
		var p := a.lerp(b, (i + 0.5) / count)
		merlons.append(_xf(Vector3(p.x, h + 0.4, p.y), Vector3.ONE, -d.angle()))
	var tooth := BoxMesh.new()
	tooth.size = Vector3(0.9, 0.8, 1.4)
	_scatter(parent, tooth, mat, merlons)


static func _tower(parent: Node3D, at: Vector2, mat: Material, cap: Material, h: float) -> void:
	Prims.cyl(parent, 2.2, 2.5, h + 4.0, mat, Vector3(at.x, h * 0.5 - 2.0, at.y), Vector3.ZERO, 12)
	Prims.cyl(parent, 2.6, 2.6, 0.6, mat, Vector3(at.x, h + 0.3, at.y), Vector3.ZERO, 12)
	if cap != mat:
		Prims.cyl(parent, 0.0, 2.7, 2.6, cap, Vector3(at.x, h + 1.9, at.y), Vector3.ZERO, 12)


## Plain house shapes seen over the walls. `roof` null means flat roofs.
static func _far_town(parent: Node3D, area: Rect2, count: int, wall: Material, roof: Material,
		rng: RandomNumberGenerator) -> void:
	var bodies: Array[Transform3D] = []
	var caps: Array[Transform3D] = []
	for i in range(count):
		var size := Vector3(rng.randf_range(4.0, 8.0), rng.randf_range(4.5, 9.5), rng.randf_range(4.0, 8.0))
		var p := Vector3(rng.randf_range(area.position.x, area.end.x), 0, rng.randf_range(area.position.y, area.end.y))
		var yaw := rng.randf_range(-0.25, 0.25)
		bodies.append(_xf(p + Vector3(0, size.y * 0.5, 0), size, yaw))
		if roof:
			caps.append(_xf(p + Vector3(0, size.y + 0.9, 0), Vector3(size.x * 1.08, 1.8, size.z * 1.08), yaw))
		else:
			caps.append(_xf(p + Vector3(0, size.y + 0.2, 0), Vector3(size.x * 1.06, 0.4, size.z * 1.06), yaw))
	_scatter(parent, BoxMesh.new(), wall, bodies)
	_scatter(parent, PrismMesh.new() if roof else BoxMesh.new(), roof if roof else wall, caps)


static func _minaret(parent: Node3D, pos: Vector3, wall: Material, cap: Material, h: float) -> void:
	Prims.cyl(parent, 0.9, 1.3, h, wall, pos + Vector3(0, h * 0.5, 0), Vector3.ZERO, 8)
	Prims.cyl(parent, 1.5, 1.5, 0.4, wall, pos + Vector3(0, h * 0.82, 0), Vector3.ZERO, 8)
	Prims.sph(parent, 1.1, cap, pos + Vector3(0, h + 0.4, 0), Vector3(1, 1.3, 1))


static func _far_ship(parent: Node3D, pos: Vector3, yaw: float) -> void:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees.y = yaw
	parent.add_child(holder)
	var hull := Surf.color(Color(0.2, 0.13, 0.08), 0.9)
	Prims.box(holder, Vector3(14, 2.0, 3.6), hull, Vector3(0, 0.7, 0))
	Prims.box(holder, Vector3(3, 1.4, 3.8), hull, Vector3(-5.5, 2.2, 0))
	Prims.cyl(holder, 0.2, 0.25, 11.0, hull, Vector3(0, 6.5, 0), Vector3.ZERO, 6)
	Prims.box(holder, Vector3(7.0, 0.5, 0.5), Surf.color(Color(0.75, 0.68, 0.55), 0.9), Vector3(0, 10.0, 0))


## Land stretching to the horizon around the level's own ground slab.
## `south_limit` stops it short where there is sea instead.
static func _outer_land(parent: Node3D, mat: Material, south_limit: float = INF) -> void:
	var ground := parent.get_node_or_null("../Ground") as CSGBox3D
	if not ground:
		return
	var c := ground.position
	var x0 := c.x - ground.size.x * 0.5
	var x1 := c.x + ground.size.x * 0.5
	var z0 := c.z - ground.size.z * 0.5
	var z1 := c.z + ground.size.z * 0.5
	var far := 500.0
	var south := minf(far, south_limit)
	var rects := [Rect2(-far, -far, far * 2.0, z0 + far),
			Rect2(-far, z0, x0 + far, south - z0),
			Rect2(x1, z0, far - x1, south - z0)]
	if south > z1:
		rects.append(Rect2(x0, z1, x1 - x0, south - z1))
	for r: Rect2 in rects:
		Prims.box(parent, Vector3(r.size.x, 0.1, r.size.y), mat,
				Vector3(r.get_center().x, -0.07, r.get_center().y))


## A ring (or arc) of hills on the skyline, hiding where the world stops.
static func _hills(parent: Node3D, tint: Color, radius: float, from: float, to: float,
		rng: RandomNumberGenerator) -> void:
	var hills: Array[Transform3D] = []
	var count := int(radius * (to - from) / 26.0)
	for i in range(count):
		var a := lerpf(from, to, (i + rng.randf_range(0.1, 0.9)) / count)
		var p := Vector2.from_angle(a) * (radius + rng.randf_range(-14.0, 22.0))
		var size := Vector3(rng.randf_range(24.0, 44.0), rng.randf_range(12.0, 30.0) * radius / 170.0, rng.randf_range(24.0, 44.0))
		hills.append(_xf(Vector3(p.x, -1.0, p.y), size, rng.randf() * TAU))
	var dome := _lump(1.0)
	_scatter(parent, dome, Surf.color(tint, 1.0), hills)


static func _xf(pos: Vector3, scale: Vector3, yaw: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(scale), pos)


static func _cone(top: float, bottom: float, h: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = h
	m.radial_segments = 7
	m.rings = 1
	return m


static func _lump(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 9
	m.rings = 5
	return m


static func _rock() -> SphereMesh:
	var m := _lump(1.0)
	m.radial_segments = 6
	m.rings = 3
	return m


## Many copies of one mesh in a single draw call.
static func _scatter(parent: Node3D, mesh: Mesh, mat: Material, transforms: Array) -> void:
	if transforms.is_empty():
		return
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = transforms.size()
	for i in range(transforms.size()):
		multi.set_instance_transform(i, transforms[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.material_override = mat
	parent.add_child(node)
