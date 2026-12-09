extends RefCounted
## The stone quay, its sea wall and water, and the moored Genoese galleys
## for "The Port of Messina, 1347".

const Surf := preload("res://scripts/world/surf.gd")
const Prims := preload("res://scripts/world/prims.gd")
const Furnish := preload("res://scripts/world/furnish.gd")


## A dressed strip of the harborfront: bollards, a low sea wall (keeps the
## player from wandering onto the "water"), the water itself, and coiled
## mooring rope and dropped cargo along the stones.
static func quay(parent: Node3D, x0: float, x1: float, wall_z: float) -> void:
	var bollard_mat := Surf.p("ashlar_pale")
	var n := int((x1 - x0) / 4.0)
	for i in range(n + 1):
		var x := lerpf(x0, x1, float(i) / float(maxi(n, 1)))
		Prims.cyl(parent, 0.1, 0.14, 0.55, bollard_mat, Vector3(x, 0.27, wall_z - 0.4), Vector3.ZERO, 10, false, true)
		Prims.sph(parent, 0.12, Surf.iron(), Vector3(x, 0.58, wall_z - 0.4))

	Prims.box(parent, Vector3(x1 - x0 + 2.0, 0.65, 0.5), bollard_mat, Vector3((x0 + x1) * 0.5, 0.32, wall_z), Vector3.ZERO, false, true)

	var water := Surf.color(Color(0.1, 0.22, 0.28, 0.88), 0.15)
	Prims.box(parent, Vector3(x1 - x0 + 40.0, 0.04, 46.0), water, Vector3((x0 + x1) * 0.5, 0.04, wall_z + 24.0))

	for i in range(5):
		var x2 := lerpf(x0 + 1.5, x1 - 1.5, float(i) / 4.0)
		_rope_coil(parent, Vector3(x2, 0.02, wall_z - 1.2 - randf_range(0.0, 1.2)))

	Furnish.crate(parent, Vector3(x0 + 2.0, 0, wall_z - 3.0))
	Furnish.crate(parent, Vector3(x0 + 2.8, 0, wall_z - 2.4))
	Furnish.barrel(parent, Vector3(x0 + 3.6, 0, wall_z - 3.2))
	Furnish.sack(parent, Vector3(x1 - 2.0, 0, wall_z - 3.0), Color(0.68, 0.6, 0.42), 0.32)
	Furnish.sack(parent, Vector3(x1 - 2.8, 0, wall_z - 2.3), Color(0.68, 0.6, 0.42), 0.32)


static func _rope_coil(parent: Node3D, pos: Vector3) -> void:
	var mat := Surf.color(Color(0.5, 0.4, 0.22), 0.9)
	for r in [0.22, 0.15, 0.08]:
		Prims.torus(parent, 0.025, r, mat, pos + Vector3(0, 0.03, 0))


## A single-masted Genoese galley: a long curved hull, a mast with a
## furled sail, and oars along both sides. Reads as "a big wooden ship"
## from ground level without needing a historically exact rig.
static func galley(parent: Node3D, pos: Vector3, yaw: float, length: float = 14.0) -> Node3D:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees = Vector3(0, yaw, 0)
	parent.add_child(holder)
	var hull_mat := Surf.color(Color(0.32, 0.2, 0.12), 0.85)
	var trim_mat := Surf.color(Color(0.55, 0.1, 0.1), 0.7)
	var n := 7
	for i in range(n):
		var t := (float(i) + 0.5) / float(n) - 0.5
		var x := t * length
		var taper := 1.0 - pow(absf(t) * 2.0, 1.6)
		var w := maxf(0.5, 3.2 * taper)
		var h := maxf(0.4, 1.6 * taper)
		Prims.box(holder, Vector3(length / float(n) + 0.05, h, w), hull_mat, Vector3(x, h * 0.5, 0))
	Prims.box(holder, Vector3(length + 0.1, 0.18, 0.3), trim_mat, Vector3(0, 1.55, 1.4))
	Prims.box(holder, Vector3(length + 0.1, 0.18, 0.3), trim_mat, Vector3(0, 1.55, -1.4))
	Prims.box(holder, Vector3(length * 0.9, 0.08, 2.6), Surf.p("plank_weathered"), Vector3(0, 1.3, 0))
	Prims.cyl(holder, 0.14, 0.2, 7.5, Surf.p("oak"), Vector3(0, 1.3 + 3.75, 0), Vector3.ZERO, 10)
	Prims.cyl(holder, 0.18, 0.18, length * 0.6, Surf.color(Color(0.75, 0.68, 0.55), 0.9), Vector3(0, 1.3 + 5.6, 0), Vector3(0, 0, 90), 10)
	for i in range(5):
		var yy := 1.3 + 5.6 + randf_range(-0.3, 0.3)
		Prims.box(holder, Vector3(0.05, 0.4, 0.05), Surf.color(Color(0.4, 0.3, 0.15)), Vector3(lerpf(-length * 0.26, length * 0.26, float(i) / 4.0), yy, 0), Vector3(90, 0, 0))
	for sz in [-1.0, 1.0]:
		for i in range(10):
			var ox := lerpf(-length * 0.42, length * 0.42, float(i) / 9.0)
			Prims.cyl(holder, 0.025, 0.03, 2.4, Surf.p("oak_light"), Vector3(ox, 0.7, sz * 2.0), Vector3(0, 0, sz * 55.0), 6)
	Prims.box(holder, Vector3(0.9, 1.0, 2.2), hull_mat, Vector3(-length * 0.5 - 0.2, 1.1, 0))
	Prims.prism(holder, Vector3(0.6, 1.4, 0.5), hull_mat, Vector3(length * 0.5 + 0.25, 1.2, 0), Vector3(0, 0, 90))
	return holder
