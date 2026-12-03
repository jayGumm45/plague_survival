extends RefCounted
## Small helpers for building the village from primitives. Everything takes
## the parent to add to and a position/rotation in the parent's own frame,
## so a building's furniture can be placed in the building's local frame and
## turn with it. Detail meshes don't cast shadows unless asked (interiors are
## walled off from the sun anyway, and it keeps the shadow pass cheap).

const Surf := preload("res://scripts/world/surf.gd")


static func mesh(parent: Node3D, m: Mesh, mat: Material, pos: Vector3 = Vector3.ZERO,
		rot_deg: Vector3 = Vector3.ZERO, shadow: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func box(parent: Node3D, size: Vector3, mat: Material, pos: Vector3 = Vector3.ZERO,
		rot_deg: Vector3 = Vector3.ZERO, shadow: bool = false, solid: bool = false) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	var mi := mesh(parent, b, mat, pos, rot_deg, shadow)
	if solid:
		_collider(mi, BoxShape3D.new(), size)
	return mi


static func cyl(parent: Node3D, top_r: float, bottom_r: float, h: float, mat: Material,
		pos: Vector3 = Vector3.ZERO, rot_deg: Vector3 = Vector3.ZERO, sides: int = 12,
		shadow: bool = false, solid: bool = false) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = top_r
	c.bottom_radius = bottom_r
	c.height = h
	c.radial_segments = sides
	c.rings = 1
	var mi := mesh(parent, c, mat, pos, rot_deg, shadow)
	if solid:
		var shape := CylinderShape3D.new()
		shape.radius = maxf(top_r, bottom_r)
		shape.height = h
		_attach(mi, shape)
	return mi


static func sph(parent: Node3D, r: float, mat: Material, pos: Vector3 = Vector3.ZERO,
		scl: Vector3 = Vector3.ONE, shadow: bool = false) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 12
	s.rings = 6
	var mi := mesh(parent, s, mat, pos, Vector3.ZERO, shadow)
	mi.scale = scl
	return mi


static func capsule(parent: Node3D, r: float, h: float, mat: Material, pos: Vector3 = Vector3.ZERO,
		rot_deg: Vector3 = Vector3.ZERO, shadow: bool = false) -> MeshInstance3D:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = maxf(h, r * 2.0)
	c.radial_segments = 10
	c.rings = 3
	return mesh(parent, c, mat, pos, rot_deg, shadow)


static func torus(parent: Node3D, inner: float, outer: float, mat: Material, pos: Vector3 = Vector3.ZERO,
		rot_deg: Vector3 = Vector3.ZERO, shadow: bool = false) -> MeshInstance3D:
	var t := TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	t.rings = 14
	t.ring_segments = 6
	return mesh(parent, t, mat, pos, rot_deg, shadow)


static func prism(parent: Node3D, size: Vector3, mat: Material, pos: Vector3 = Vector3.ZERO,
		rot_deg: Vector3 = Vector3.ZERO, shadow: bool = false) -> MeshInstance3D:
	var p := PrismMesh.new()
	p.size = size
	return mesh(parent, p, mat, pos, rot_deg, shadow)


## An invisible collider (box) at a position, for furniture the player can't walk through.
static func solid(parent: Node3D, size: Vector3, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation_degrees = rot_deg
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	parent.add_child(body)
	return body


static func _collider(mi: MeshInstance3D, shape: BoxShape3D, size: Vector3) -> void:
	shape.size = size
	_attach(mi, shape)


static func _attach(mi: MeshInstance3D, shape: Shape3D) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	mi.add_child(body)


## A flat quad lying on the floor/ground facing up, centred at pos.
static func floor_quad(parent: Node3D, size: Vector2, mat: Material, pos: Vector3) -> MeshInstance3D:
	var q := PlaneMesh.new()
	q.size = size
	return mesh(parent, q, mat, pos)


## The flame shape alone -- two tapered cones, tilted slightly apart, that
## narrow to a point (a wide warm outer tongue and a slimmer brighter inner
## core) instead of a round blob -- with no light. Used where the flame
## sits inside something already lit, like a decorative hanging lantern.
## Pass `group` to also tag the meshes for day/night toggling.
static func flame_glow(parent: Node3D, pos: Vector3, radius: float = 0.04, group: String = "") -> void:
	var outer_h := radius * 6.0
	var inner_h := radius * 4.2
	var outer := cyl(parent, radius * 0.08, radius * 1.1, outer_h,
			Surf.color(Color(1.0, 0.4, 0.1), 0.3, 0.0, 2.0),
			pos + Vector3(radius * 0.15, outer_h * 0.5, 0), Vector3(0, 0, 5), 6)
	var inner := cyl(parent, radius * 0.04, radius * 0.55, inner_h,
			Surf.color(Color(1.0, 0.85, 0.42), 0.3, 0.0, 3.6),
			pos + Vector3(-radius * 0.1, inner_h * 0.5 + radius * 0.4, 0), Vector3(0, 0, -6), 6)
	if group != "":
		outer.add_to_group(group)
		inner.add_to_group(group)


## A flame-shaped glow (see `flame_glow`) with a small warm light attached.
## Pass `group` to tag the meshes and the light for day/night toggling.
## Returns the OmniLight3D.
static func flame(parent: Node3D, pos: Vector3, energy: float = 0.8, light_range: float = 4.0,
		radius: float = 0.04, group: String = "") -> OmniLight3D:
	flame_glow(parent, pos, radius, group)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.68, 0.36)
	l.light_energy = energy
	l.omni_range = light_range
	l.position = pos + Vector3(0, radius * 1.5, 0)
	parent.add_child(l)
	if group != "":
		l.add_to_group(group)
	return l


## A tiny stylised flower on a short stem -- four flattened "petal" blades
## fanned out around a small contrasting centre, instead of a bare coloured
## dot. Used for window boxes and garden beds.
static func flower(parent: Node3D, pos: Vector3, petal_color: Color, head_r: float = 0.05,
		stem_h: float = 0.12) -> void:
	cyl(parent, 0.01, 0.015, stem_h, Surf.color(Color(0.25, 0.4, 0.18), 0.9), pos + Vector3(0, stem_h * 0.5, 0))
	var head := pos + Vector3(0, stem_h, 0)
	var petal_mat := Surf.color(petal_color, 0.75)
	for k in 4:
		var ang := deg_to_rad(45.0 + k * 90.0)
		box(parent, Vector3(head_r * 1.7, head_r * 0.35, head_r * 0.9), petal_mat,
				head + Vector3(cos(ang) * head_r * 0.55, 0, sin(ang) * head_r * 0.55),
				Vector3(0, rad_to_deg(ang), 0))
	sph(parent, head_r * 0.4, Surf.color(Color(0.92, 0.78, 0.25), 0.6),
			head + Vector3(0, head_r * 0.15, 0), Vector3(1.0, 0.6, 1.0))
