extends RefCounted
## Furniture and yard props, placed in the parent's local frame (a
## building's root, so they turn with the building). Big pieces get a
## collider so the player can't walk through them; small ones don't.

const Surf := preload("res://scripts/world/surf.gd")
const Prims := preload("res://scripts/world/prims.gd")
const BedSleep := preload("res://scripts/interactables/bed_sleep.gd")


## A solid bed-shaped collider you can interact with to sleep (see bed_sleep.gd).
static func _sleepable(parent: Node3D, size: Vector3, pos: Vector3, label: String, prompt: String) -> StaticBody3D:
	var body := BedSleep.new()
	body.display_name = label
	body.prompt = prompt
	body.position = pos
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	parent.add_child(body)
	return body


static func _holder(parent: Node3D, pos: Vector3, yaw_deg: float) -> Node3D:
	var h := Node3D.new()
	h.position = pos
	h.rotation_degrees = Vector3(0, yaw_deg, 0)
	parent.add_child(h)
	return h


static func table(parent: Node3D, pos: Vector3, yaw: float = 0.0, size: Vector2 = Vector2(1.4, 0.8),
		top_h: float = 0.82, mat: Material = null) -> Node3D:
	var m: Material = mat if mat else Surf.p("oak_light")
	var h := _holder(parent, pos, yaw)
	Prims.box(h, Vector3(size.x, 0.07, size.y), m, Vector3(0, top_h, 0))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			Prims.box(h, Vector3(0.08, top_h, 0.08), m, Vector3(sx * (size.x * 0.5 - 0.1), top_h * 0.5, sz * (size.y * 0.5 - 0.1)))
	Prims.solid(h, Vector3(size.x, top_h + 0.05, size.y), Vector3(0, top_h * 0.5, 0))
	return h


static func bench(parent: Node3D, pos: Vector3, yaw: float = 0.0, length: float = 1.6, mat: Material = null) -> Node3D:
	var m: Material = mat if mat else Surf.p("oak_light")
	var h := _holder(parent, pos, yaw)
	Prims.box(h, Vector3(length, 0.06, 0.34), m, Vector3(0, 0.46, 0))
	for sx in [-1.0, 1.0]:
		Prims.box(h, Vector3(0.07, 0.46, 0.3), m, Vector3(sx * (length * 0.5 - 0.15), 0.23, 0))
	Prims.solid(h, Vector3(length, 0.5, 0.36), Vector3(0, 0.25, 0))
	return h


static func stool(parent: Node3D, pos: Vector3, h_height: float = 0.45, mat: Material = null) -> Node3D:
	var m: Material = mat if mat else Surf.p("oak_light")
	var h := _holder(parent, pos, 0.0)
	Prims.cyl(h, 0.17, 0.17, 0.05, m, Vector3(0, h_height, 0), Vector3.ZERO, 10)
	for k in 3:
		var a := TAU * float(k) / 3.0
		Prims.box(h, Vector3(0.05, h_height, 0.05), m, Vector3(cos(a) * 0.11, h_height * 0.5, sin(a) * 0.11), Vector3(sin(a) * 8.0, 0, -cos(a) * 8.0))
	Prims.solid(h, Vector3(0.36, h_height, 0.36), Vector3(0, h_height * 0.5, 0))
	return h


static func chair(parent: Node3D, pos: Vector3, yaw: float = 0.0, mat: Material = null) -> Node3D:
	var m: Material = mat if mat else Surf.p("oak")
	var h := _holder(parent, pos, yaw)
	Prims.box(h, Vector3(0.5, 0.06, 0.5), m, Vector3(0, 0.48, 0))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			Prims.box(h, Vector3(0.06, 0.48, 0.06), m, Vector3(sx * 0.21, 0.24, sz * 0.21))
		# Back upright: was height 0.55 at y=0.78 (spans 0.505-1.055), leaving
		# a ~2.5cm gap below the short back leg (which tops out at 0.48).
		# Height 0.62 at the same y now starts at 0.47, overlapping it.
		Prims.box(h, Vector3(0.06, 0.62, 0.06), m, Vector3(sx * 0.21, 0.78, -0.21))
	Prims.box(h, Vector3(0.48, 0.2, 0.05), m, Vector3(0, 0.95, -0.21))
	Prims.solid(h, Vector3(0.5, 1.1, 0.5), Vector3(0, 0.55, 0))
	return h


static func bed(parent: Node3D, pos: Vector3, yaw: float = 0.0, blanket: Color = Color(0.5, 0.25, 0.2),
		size: Vector2 = Vector2(0.95, 1.95), straw_only: bool = false) -> Node3D:
	var h := _holder(parent, pos, yaw)
	var wood := Surf.p("oak_light")
	Prims.box(h, Vector3(size.x, 0.12, size.y), wood, Vector3(0, 0.3, 0))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			Prims.box(h, Vector3(0.09, 0.3, 0.09), wood, Vector3(sx * (size.x * 0.5 - 0.05), 0.15, sz * (size.y * 0.5 - 0.05)))
	var straw_mat := Surf.p("straw")
	Prims.box(h, Vector3(size.x - 0.06, 0.12, size.y - 0.06), straw_mat, Vector3(0, 0.42, 0))
	# loose straw wisps poking out along the mattress edge, and a few
	# rumpled tufts on top for a bare cot -- instead of one flat slab.
	var srng := RandomNumberGenerator.new()
	srng.seed = int(pos.x * 41.0 + pos.z * 23.0) + 7
	for i in range(14):
		var side := srng.randi() % 4
		var along := srng.randf_range(-0.46, 0.46)
		var wx: float
		var wz: float
		match side:
			0: wx = along * size.x; wz = -size.y * 0.5
			1: wx = along * size.x; wz = size.y * 0.5
			2: wx = -size.x * 0.5; wz = along * size.y
			_: wx = size.x * 0.5; wz = along * size.y
		Prims.cyl(h, 0.0, 0.012, srng.randf_range(0.12, 0.22), straw_mat,
				Vector3(wx, 0.46, wz), Vector3(srng.randf_range(55.0, 80.0), srng.randf_range(0, 360), 0), 4)
	if straw_only:
		for i in range(5):
			Prims.box(h, Vector3(srng.randf_range(0.2, 0.35), 0.03, srng.randf_range(0.2, 0.35)), straw_mat,
					Vector3(srng.randf_range(-size.x * 0.3, size.x * 0.3), 0.485, srng.randf_range(-size.y * 0.3, size.y * 0.3)),
					Vector3(0, srng.randf_range(0, 360), 0))
	else:
		Prims.box(h, Vector3(size.x - 0.1, 0.1, size.y * 0.62), Surf.color(blanket, 0.95), Vector3(0, 0.5, size.y * 0.17))
		Prims.box(h, Vector3(size.x - 0.2, 0.1, 0.34), Surf.color(Color(0.86, 0.83, 0.74), 0.95), Vector3(0, 0.5, -size.y * 0.36))
		Prims.box(h, Vector3(size.x, 0.5, 0.08), wood, Vector3(0, 0.55, -size.y * 0.5))
	_sleepable(h, Vector3(size.x, 0.6, size.y), Vector3(0, 0.3, 0),
			"Straw Pallet" if straw_only else "Cot", "Sleep on the pallet" if straw_only else "Sleep on the cot")
	return h


## A low Central Asian sleeping divan: a raised mud-brick/wood platform under
## a quilted mattress and a rolled bolster, with a patterned rug throw. The
## Almaliq equivalent of Furnish.bed(). Sleepable.
static func divan(parent: Node3D, pos: Vector3, yaw: float = 0.0, rug: Color = Color(0.55, 0.2, 0.18),
		size: Vector2 = Vector2(0.95, 1.9)) -> Node3D:
	var h := _holder(parent, pos, yaw)
	var wood := Surf.p("oak_light")
	Prims.box(h, Vector3(size.x, 0.2, size.y), wood, Vector3(0, 0.1, 0))
	Prims.box(h, Vector3(size.x - 0.06, 0.12, size.y - 0.06), Surf.color(Color(0.62, 0.55, 0.42), 0.95), Vector3(0, 0.26, 0))
	Prims.box(h, Vector3(size.x - 0.12, 0.06, size.y * 0.6), Surf.color(rug, 0.95), Vector3(0, 0.34, size.y * 0.16))
	Prims.box(h, Vector3(size.x - 0.2, 0.05, size.y * 0.6 - 0.2), Surf.color(rug.lerp(Color(0.9, 0.8, 0.5), 0.45), 0.95), Vector3(0, 0.375, size.y * 0.16))
	Prims.cyl(h, 0.11, 0.11, size.x - 0.2, Surf.color(Color(0.8, 0.76, 0.66), 0.95), Vector3(0, 0.4, -size.y * 0.4), Vector3(0, 0, 90), 10)
	_sleepable(h, Vector3(size.x, 0.5, size.y), Vector3(0, 0.25, 0), "Sleeping Divan", "Sleep on the divan")
	return h


static func chest(parent: Node3D, pos: Vector3, yaw: float = 0.0, size: Vector3 = Vector3(0.9, 0.5, 0.5)) -> Node3D:
	var h := _holder(parent, pos, yaw)
	Prims.box(h, size, Surf.p("oak_light"), Vector3(0, size.y * 0.5, 0))
	Prims.box(h, Vector3(size.x + 0.02, 0.1, size.z + 0.02), Surf.p("oak"), Vector3(0, size.y + 0.03, 0))
	for sx in [-0.3, 0.3]:
		Prims.box(h, Vector3(0.06, size.y + 0.04, size.z + 0.04), Surf.iron(), Vector3(sx * size.x * 1.2, size.y * 0.5, 0))
	Prims.box(h, Vector3(0.08, 0.1, 0.03), Surf.color(Color(0.7, 0.6, 0.3), 0.4, 0.7), Vector3(0, size.y - 0.05, size.z * 0.5 + 0.02))
	Prims.solid(h, size, Vector3(0, size.y * 0.5, 0))
	return h


static func barrel(parent: Node3D, pos: Vector3, h_height: float = 0.9, r: float = 0.36, lid: bool = true) -> Node3D:
	var h := _holder(parent, pos, 0.0)
	var wood := Surf.p("plank_warm")
	Prims.cyl(h, r * 0.9, r * 0.9, h_height, wood, Vector3(0, h_height * 0.5, 0), Vector3.ZERO, 14)
	Prims.cyl(h, r, r, h_height * 0.5, wood, Vector3(0, h_height * 0.5, 0), Vector3.ZERO, 14)
	for y in [0.18, h_height - 0.18]:
		Prims.cyl(h, r * 0.99, r * 0.99, 0.05, Surf.iron(), Vector3(0, y, 0), Vector3.ZERO, 14)
	Prims.cyl(h, r * 1.01, r * 1.01, 0.05, Surf.iron(), Vector3(0, h_height * 0.5, 0), Vector3.ZERO, 14)
	if lid:
		Prims.cyl(h, r * 0.88, r * 0.88, 0.03, Surf.p("oak"), Vector3(0, h_height + 0.0, 0), Vector3.ZERO, 14)
	Prims.solid(h, Vector3(r * 2.0, h_height, r * 2.0), Vector3(0, h_height * 0.5, 0))
	return h


static func crate(parent: Node3D, pos: Vector3, size: Vector3 = Vector3(0.6, 0.5, 0.6), yaw: float = 0.0) -> Node3D:
	var h := _holder(parent, pos, yaw)
	Prims.box(h, size, Surf.p("plank_weathered"), Vector3(0, size.y * 0.5, 0))
	for sx in [-1.0, 1.0]:
		Prims.box(h, Vector3(0.05, size.y + 0.02, size.z + 0.02), Surf.p("oak"), Vector3(sx * (size.x * 0.5 - 0.03), size.y * 0.5, 0))
	Prims.solid(h, size, Vector3(0, size.y * 0.5, 0))
	return h


## A sack of grain or produce: a bulging bag of cloth that narrows into a
## gathered neck tied off with twine, instead of a ball with a smaller
## ball stuck on top.
static func sack(parent: Node3D, pos: Vector3, color: Color = Color(0.75, 0.68, 0.5), r: float = 0.3) -> Node3D:
	var h := _holder(parent, pos, randf_range(0, 360))
	var mat := Surf.color(color, 1.0)
	Prims.sph(h, r, mat, Vector3(0, r * 0.7, 0), Vector3(1.0, 1.1, 0.9))
	Prims.cyl(h, r * 0.1, r * 0.42, r * 0.55, mat, Vector3(0, r * 1.55, 0), Vector3.ZERO, 8)
	Prims.torus(h, r * 0.1, r * 0.24, Surf.color(Color(0.42, 0.32, 0.18), 0.9), Vector3(0, r * 1.33, 0))
	Prims.solid(h, Vector3(r * 1.7, r * 1.9, r * 1.5), Vector3(0, r * 0.8, 0))
	return h


static func rug(parent: Node3D, pos: Vector3, yaw: float, size: Vector2, color: Color) -> void:
	var h := _holder(parent, pos, yaw)
	Prims.box(h, Vector3(size.x, 0.02, size.y), Surf.color(color, 1.0), Vector3(0, 0.07, 0))
	Prims.box(h, Vector3(size.x - 0.25, 0.022, size.y - 0.25), Surf.color(color.lightened(0.18), 1.0), Vector3(0, 0.072, 0))
	Prims.box(h, Vector3(size.x - 0.6, 0.024, size.y - 0.6), Surf.color(color.darkened(0.12), 1.0), Vector3(0, 0.074, 0))


## Wall shelves: `w` wide, `rows` shelves, filled with `kind` items.
static func shelf(parent: Node3D, pos: Vector3, yaw: float, w: float, rows: int, kind: String = "jars",
		row_gap: float = 0.4, depth: float = 0.28, base_y: float = 0.5) -> Node3D:
	var h := _holder(parent, pos, yaw)
	var wood := Surf.p("oak")
	var tall := base_y + row_gap * float(rows)
	for sx in [-1.0, 1.0]:
		Prims.box(h, Vector3(0.05, tall, depth), wood, Vector3(sx * (w * 0.5 - 0.025), tall * 0.5, 0))
	Prims.box(h, Vector3(w, tall, 0.03), Surf.p("plank_dark"), Vector3(0, tall * 0.5, -depth * 0.5 + 0.015))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(pos.x * 100.0 + pos.z * 31.0) + rows
	for r in range(rows):
		var y := base_y + row_gap * float(r)
		Prims.box(h, Vector3(w, 0.04, depth), wood, Vector3(0, y, 0))
		var x := -w * 0.5 + 0.15
		while x < w * 0.5 - 0.12:
			var step := 0.2
			match kind:
				"jars":
					var jh := rng.randf_range(0.14, 0.24)
					var col := Color.from_hsv(rng.randf_range(0.05, 0.12), 0.35, rng.randf_range(0.4, 0.65))
					Prims.cyl(h, 0.06, 0.06, jh, Surf.color(col, 0.6), Vector3(x, y + 0.02 + jh * 0.5, 0), Vector3.ZERO, 8)
					Prims.cyl(h, 0.045, 0.045, 0.03, Surf.p("oak"), Vector3(x, y + 0.02 + jh + 0.01, 0), Vector3.ZERO, 8)
					step = 0.17
				"bottles":
					var bh := rng.randf_range(0.16, 0.28)
					var gc := Color.from_hsv(rng.randf_range(0.25, 0.6), 0.6, rng.randf_range(0.35, 0.7), 0.85)
					Prims.cyl(h, 0.05, 0.05, bh, Surf.color(gc, 0.15, 0.0, 0.25), Vector3(x, y + 0.02 + bh * 0.5, 0), Vector3.ZERO, 8)
					Prims.cyl(h, 0.016, 0.02, 0.07, Surf.color(gc, 0.15), Vector3(x, y + 0.02 + bh + 0.03, 0), Vector3.ZERO, 6)
					step = 0.14
				"bread":
					Prims.sph(h, 0.09, Surf.color(Color(0.7, 0.45, 0.22).lerp(Color(0.85, 0.6, 0.3), rng.randf()), 0.9), Vector3(x, y + 0.08, 0), Vector3(1.3, 0.75, 0.9))
					step = 0.22
				"books":
					var bw := rng.randf_range(0.04, 0.09)
					var bh2 := rng.randf_range(0.2, 0.32)
					Prims.box(h, Vector3(bw, bh2, 0.2), Surf.color(Color.from_hsv(rng.randf(), 0.45, rng.randf_range(0.2, 0.4)), 0.8), Vector3(x, y + 0.02 + bh2 * 0.5, 0))
					step = bw + 0.01
				"pots":
					Prims.cyl(h, 0.1, 0.07, 0.14, Surf.color(Color(0.5, 0.3, 0.2), 0.8), Vector3(x, y + 0.09, 0), Vector3.ZERO, 8)
					step = 0.26
			x += step
	Prims.solid(h, Vector3(w, tall, depth + 0.05), Vector3(0, tall * 0.5, 0))
	return h


## A big open fireplace with a pot on a crane. `h` is the opening's height.
static func hearth(parent: Node3D, pos: Vector3, yaw: float, ceiling_y: float, w: float = 1.8, mat: Material = null,
		light: float = 0.9) -> Node3D:
	var m: Material = mat if mat else Surf.p("rubble_dark")
	var hh := _holder(parent, pos, yaw)
	var oh := 1.25
	Prims.box(hh, Vector3(0.45, ceiling_y, 0.7), m, Vector3(-w * 0.5 - 0.22, ceiling_y * 0.5, 0), Vector3.ZERO, false, true)
	Prims.box(hh, Vector3(0.45, ceiling_y, 0.7), m, Vector3(w * 0.5 + 0.22, ceiling_y * 0.5, 0), Vector3.ZERO, false, true)
	Prims.box(hh, Vector3(w + 0.9, ceiling_y - oh, 0.7), m, Vector3(0, oh + (ceiling_y - oh) * 0.5, 0), Vector3.ZERO, false, true)
	Prims.box(hh, Vector3(w + 1.0, 0.1, 0.8), Surf.p("oak"), Vector3(0, oh + 0.05, 0.03))     # mantel
	Prims.box(hh, Vector3(w, 0.2, 0.6), Surf.p("flagstone"), Vector3(0, 0.1, 0.0))              # hearthstone
	Prims.box(hh, Vector3(w, oh, 0.06), Surf.color(Color(0.08, 0.06, 0.05), 1.0), Vector3(0, oh * 0.5, -0.3))
	# logs, embers, and a flickering flame with rising sparks and smoke
	for k in 3:
		Prims.cyl(hh, 0.06, 0.06, 0.6, Surf.p("oak"), Vector3((k - 1) * 0.2, 0.27, 0.02), Vector3(0, 40.0 * (k - 1), 90))
	Prims.sph(hh, 0.09, Surf.color(Color(0.95, 0.3, 0.1), 0.6, 0.0, 1.2), Vector3(-0.12, 0.18, 0.1), Vector3(1.4, 0.6, 1.1))
	Prims.sph(hh, 0.07, Surf.color(Color(0.95, 0.35, 0.1), 0.6, 0.0, 1.2), Vector3(0.14, 0.17, 0.08), Vector3(1.3, 0.5, 1.0))
	Prims.campfire(hh, Vector3(0, 0.28, 0.1), 0.16, light, 5.5)
	# crane and pot
	Prims.box(hh, Vector3(0.05, 1.0, 0.05), Surf.iron(), Vector3(w * 0.5 - 0.1, 0.8, -0.2))
	Prims.box(hh, Vector3(0.8, 0.04, 0.04), Surf.iron(), Vector3(w * 0.5 - 0.5, 1.28, -0.2))
	Prims.cyl(hh, 0.17, 0.12, 0.2, Surf.iron(), Vector3(0.1, 0.78, -0.2), Vector3.ZERO, 10)
	Prims.box(hh, Vector3(0.02, 0.4, 0.02), Surf.iron(), Vector3(0.1, 1.05, -0.2))
	return hh


static func cauldron(parent: Node3D, pos: Vector3, scale_mult: float = 1.0) -> Node3D:
	var h := _holder(parent, pos, 0.0)
	Prims.sph(h, 0.3 * scale_mult, Surf.iron(), Vector3(0, 0.34 * scale_mult, 0), Vector3(1, 0.85, 1))
	Prims.torus(h, 0.26 * scale_mult, 0.31 * scale_mult, Surf.iron(), Vector3(0, 0.5 * scale_mult, 0))
	for k in 3:
		var a := TAU * float(k) / 3.0
		Prims.box(h, Vector3(0.04, 0.16, 0.04), Surf.iron(), Vector3(cos(a) * 0.2, 0.08, sin(a) * 0.2) * scale_mult)
	Prims.solid(h, Vector3(0.62, 0.55, 0.62) * scale_mult, Vector3(0, 0.28 * scale_mult, 0))
	return h


static func candle(parent: Node3D, pos: Vector3, height: float = 0.25, lit: bool = true) -> void:
	Prims.cyl(parent, 0.02, 0.022, height, Surf.color(Color(0.92, 0.88, 0.75), 0.7), pos + Vector3(0, height * 0.5, 0), Vector3.ZERO, 6)
	if lit:
		Prims.flame_glow(parent, pos + Vector3(0, height + 0.01, 0), 0.022)


static func candlestand(parent: Node3D, pos: Vector3, h: float = 1.4, with_light: bool = true) -> void:
	var holder := _holder(parent, pos, 0.0)
	Prims.cyl(holder, 0.03, 0.05, h, Surf.iron(), Vector3(0, h * 0.5, 0), Vector3.ZERO, 8)
	Prims.cyl(holder, 0.16, 0.2, 0.05, Surf.iron(), Vector3(0, 0.03, 0), Vector3.ZERO, 10)
	Prims.cyl(holder, 0.11, 0.03, 0.04, Surf.iron(), Vector3(0, h, 0), Vector3.ZERO, 10)
	for k in 3:
		var a := TAU * float(k) / 3.0
		candle(holder, Vector3(cos(a) * 0.07, h + 0.02, sin(a) * 0.07), 0.2)
	if with_light:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.72, 0.4)
		l.light_energy = 0.5
		l.omni_range = 3.5
		l.position = Vector3(0, h + 0.4, 0)
		holder.add_child(l)


static func hanging_herbs(parent: Node3D, pos: Vector3, count: int = 5, spread: float = 0.5, seed_val: int = 1) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var cols := [Color(0.35, 0.5, 0.25), Color(0.5, 0.55, 0.28), Color(0.6, 0.45, 0.3), Color(0.55, 0.3, 0.45), Color(0.45, 0.5, 0.2)]
	for i in range(count):
		var p := pos + Vector3(rng.randf_range(-spread, spread), 0, rng.randf_range(-spread, spread))
		var len := rng.randf_range(0.25, 0.4)
		Prims.cyl(parent, 0.005, 0.005, 0.2, Surf.p("oak"), p + Vector3(0, -0.1, 0), Vector3.ZERO, 4)
		Prims.cyl(parent, 0.0, 0.07, len, Surf.color(cols[rng.randi() % cols.size()], 1.0), p + Vector3(0, -0.2 - len * 0.5, 0), Vector3(180, 0, 0), 7)


static func loaf(parent: Node3D, pos: Vector3, yaw: float = 0.0, r: float = 0.1) -> void:
	var c := Color(0.72, 0.46, 0.22).lerp(Color(0.86, 0.62, 0.32), randf())
	var h := _holder(parent, pos, yaw)
	Prims.sph(h, r, Surf.color(c, 0.9), Vector3(0, r * 0.5, 0), Vector3(1.5, 0.7, 1.0))
	for a in [0.0, -35.0, 35.0]:
		Prims.box(h, Vector3(r * 0.85, 0.012, 0.012), Surf.color(c.darkened(0.25), 0.9), Vector3(0, r * 1.12, 0), Vector3(0, a, 0))


static func jar(parent: Node3D, pos: Vector3, color: Color, h: float = 0.2) -> void:
	Prims.cyl(parent, 0.07, 0.06, h, Surf.color(color, 0.5, 0.0, 0.0), pos + Vector3(0, h * 0.5, 0), Vector3.ZERO, 8)
	Prims.cyl(parent, 0.05, 0.05, 0.03, Surf.p("oak"), pos + Vector3(0, h + 0.01, 0), Vector3.ZERO, 8)


static func book_stack(parent: Node3D, pos: Vector3, n: int = 3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(pos.x * 50.0 + pos.z * 17.0)
	var y := 0.0
	for i in range(n):
		var th := rng.randf_range(0.04, 0.08)
		Prims.box(parent, Vector3(rng.randf_range(0.2, 0.3), th, rng.randf_range(0.15, 0.22)),
				Surf.color(Color.from_hsv(rng.randf(), 0.5, rng.randf_range(0.2, 0.4)), 0.8),
				pos + Vector3(0, y + th * 0.5, 0), Vector3(0, rng.randf_range(-20, 20), 0))
		y += th


static func skull(parent: Node3D, pos: Vector3) -> void:
	var b := Surf.color(Color(0.88, 0.85, 0.74), 0.8)
	Prims.sph(parent, 0.07, b, pos + Vector3(0, 0.07, 0), Vector3(1, 1.05, 1.1))
	Prims.box(parent, Vector3(0.07, 0.04, 0.06), b, pos + Vector3(0, 0.02, 0.03))
	for sx in [-1.0, 1.0]:
		Prims.sph(parent, 0.015, Surf.color(Color(0.05, 0.04, 0.04)), pos + Vector3(sx * 0.03, 0.08, 0.06))


## A hay bale.
static func bale(parent: Node3D, pos: Vector3, yaw: float = 0.0, size: Vector3 = Vector3(0.9, 0.5, 0.5)) -> Node3D:
	var h := _holder(parent, pos, yaw)
	Prims.box(h, size, Surf.p("straw"), Vector3(0, size.y * 0.5, 0))
	for sx in [-0.28, 0.28]:
		Prims.box(h, Vector3(0.03, size.y + 0.02, size.z + 0.02), Surf.color(Color(0.4, 0.3, 0.15), 1.0), Vector3(sx * size.x, size.y * 0.5, 0))
	Prims.solid(h, size, Vector3(0, size.y * 0.5, 0))
	return h


## A cabbage/lettuce head: a loose rosette of overlapping leaf lobes
## around a paler, tighter heart, instead of one smooth ball.
static func cabbage(parent: Node3D, pos: Vector3, base_color: Color = Color(0.3, 0.5, 0.25), scale_mult: float = 1.0) -> void:
	var r := 0.15 * scale_mult
	var outer := Surf.color(base_color, 0.85)
	var inner := Surf.color(base_color.lightened(0.35), 0.8)
	for i in 6:
		var ang := TAU * float(i) / 6.0 + randf_range(-0.2, 0.2)
		var lean := randf_range(0.15, 0.3)
		Prims.sph(parent, r * randf_range(0.55, 0.7), outer,
				pos + Vector3(cos(ang) * r * 0.55, r * 0.22, sin(ang) * r * 0.55),
				Vector3(1.0 + lean, 0.55, 1.0 + lean))
	Prims.sph(parent, r * 0.55, inner, pos + Vector3(0, r * 0.4, 0), Vector3(1.0, 0.75, 1.0))


static func haystack(parent: Node3D, pos: Vector3, r: float = 1.3) -> Node3D:
	var h := _holder(parent, pos, 0.0)
	Prims.cyl(h, r * 0.85, r, r * 0.9, Surf.p("straw"), Vector3(0, r * 0.45, 0), Vector3.ZERO, 12, true, true)
	Prims.cyl(h, 0.0, r * 0.88, r * 0.7, Surf.p("straw"), Vector3(0, r * 0.9 + r * 0.35, 0), Vector3.ZERO, 12, true)
	return h


static func woodpile(parent: Node3D, pos: Vector3, yaw: float = 0.0, w: float = 1.4, rows: int = 3) -> Node3D:
	var h := _holder(parent, pos, yaw)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(pos.x * 7.0 + pos.z * 13.0)
	for r in range(rows):
		var n := int(w / 0.17) - r
		for i in range(n):
			var x := -w * 0.5 + 0.1 + float(i) * 0.17 + float(r) * 0.085
			Prims.cyl(h, 0.075, 0.075, 0.7, Surf.p("plank_weathered") if rng.randf() > 0.3 else Surf.p("oak_light"),
					Vector3(x, 0.08 + float(r) * 0.15, 0), Vector3(90, 0, 0), 8)
	for sx in [-1.0, 1.0]:
		Prims.box(h, Vector3(0.06, 0.15 * rows + 0.1, 0.06), Surf.p("oak"), Vector3(sx * (w * 0.5 + 0.05), (0.15 * rows + 0.1) * 0.5, 0.36))
		Prims.box(h, Vector3(0.06, 0.15 * rows + 0.1, 0.06), Surf.p("oak"), Vector3(sx * (w * 0.5 + 0.05), (0.15 * rows + 0.1) * 0.5, -0.36))
	Prims.solid(h, Vector3(w, 0.15 * rows + 0.1, 0.75), Vector3(0, (0.15 * rows + 0.1) * 0.5, 0))
	return h


static func trough(parent: Node3D, pos: Vector3, yaw: float = 0.0, length: float = 1.6, water: bool = true) -> Node3D:
	var h := _holder(parent, pos, yaw)
	var wood := Surf.p("plank_weathered")
	Prims.box(h, Vector3(length, 0.1, 0.5), wood, Vector3(0, 0.3, 0))
	Prims.box(h, Vector3(length, 0.35, 0.06), wood, Vector3(0, 0.45, 0.22))
	Prims.box(h, Vector3(length, 0.35, 0.06), wood, Vector3(0, 0.45, -0.22))
	for sx in [-1.0, 1.0]:
		Prims.box(h, Vector3(0.06, 0.35, 0.5), wood, Vector3(sx * (length * 0.5 - 0.03), 0.45, 0))
		Prims.box(h, Vector3(0.08, 0.3, 0.46), Surf.p("oak"), Vector3(sx * (length * 0.4), 0.15, 0))
	if water:
		Prims.box(h, Vector3(length - 0.1, 0.02, 0.4), Surf.color(Color(0.18, 0.3, 0.34, 0.85), 0.1), Vector3(0, 0.55, 0))
	Prims.solid(h, Vector3(length, 0.6, 0.5), Vector3(0, 0.3, 0))
	return h


## A two-wheeled hand cart.
static func cart(parent: Node3D, pos: Vector3, yaw: float = 0.0, loaded: bool = true) -> Node3D:
	var h := _holder(parent, pos, yaw)
	var wood := Surf.p("plank_weathered")
	Prims.box(h, Vector3(1.4, 0.08, 0.9), wood, Vector3(0, 0.6, 0))
	for sz in [-1.0, 1.0]:
		Prims.box(h, Vector3(1.4, 0.3, 0.05), wood, Vector3(0, 0.78, sz * 0.43))
		Prims.cyl(h, 0.5, 0.5, 0.07, Surf.p("oak"), Vector3(0, 0.5, sz * 0.52), Vector3(90, 0, 0), 14)
		Prims.cyl(h, 0.08, 0.08, 0.1, Surf.iron(), Vector3(0, 0.5, sz * 0.52), Vector3(90, 0, 0), 8)
	for sz in [-1.0, 1.0]:
		Prims.box(h, Vector3(1.2, 0.05, 0.05), wood, Vector3(1.25, 0.62, sz * 0.3), Vector3(0, 0, sz * -4.0))
	Prims.box(h, Vector3(0.05, 0.3, 0.9), wood, Vector3(-0.7, 0.78, 0))
	if loaded:
		for k in 3:
			sack(h, Vector3(-0.35 + k * 0.4, 0.64, randf_range(-0.15, 0.15)), Color(0.7, 0.62, 0.42), 0.22)
	Prims.solid(h, Vector3(1.5, 1.0, 1.1), Vector3(0, 0.5, 0))
	return h


static func rain_barrel(parent: Node3D, pos: Vector3) -> Node3D:
	var b := barrel(parent, pos, 0.95, 0.36, false)
	Prims.cyl(b, 0.31, 0.31, 0.02, Surf.color(Color(0.16, 0.28, 0.32, 0.9), 0.1), Vector3(0, 0.88, 0), Vector3.ZERO, 12)
	return b


static func beehive(parent: Node3D, pos: Vector3) -> void:
	var h := _holder(parent, pos, 0.0)
	Prims.box(h, Vector3(0.5, 0.45, 0.5), Surf.p("plank_weathered"), Vector3(0, 0.225, 0))
	for k in 4:
		Prims.cyl(h, 0.16 - k * 0.035, 0.2 - k * 0.03, 0.12, Surf.p("straw"), Vector3(0, 0.51 + k * 0.1, 0), Vector3.ZERO, 10)
	Prims.solid(h, Vector3(0.5, 0.9, 0.5), Vector3(0, 0.45, 0))


## A rough-hewn horse: body, neck, head, legs, tail, mane.
static func horse(parent: Node3D, pos: Vector3, yaw: float, coat: Color, head_down: bool = false) -> Node3D:
	var h := _holder(parent, pos, yaw)
	var m := Surf.color(coat, 0.9)
	var dark := Surf.color(coat.darkened(0.55), 0.95)
	Prims.sph(h, 0.4, m, Vector3(0, 1.15, 0), Vector3(0.95, 0.9, 2.0))
	Prims.sph(h, 0.3, m, Vector3(0, 1.18, -0.55), Vector3(1.0, 1.0, 1.1))
	Prims.sph(h, 0.32, m, Vector3(0, 1.2, 0.5), Vector3(1.0, 1.0, 1.1))
	var neck := Node3D.new()
	neck.position = Vector3(0, 1.3, -0.75)
	neck.rotation_degrees = Vector3(-20 if not head_down else 40, 0, 0)
	h.add_child(neck)
	Prims.capsule(neck, 0.17, 0.75, m, Vector3(0, 0.35, 0))
	var head := Node3D.new()
	# The head's joint sits where the head capsule's own near end actually
	# meets the neck capsule's tip, worked out from both local transforms
	# (neck tip is local (0,0.725,0); the head capsule's near-end tip is
	# local (0,0.164,0.244) before the head's own tilt) -- not an eyeballed
	# offset, which previously left the head floating ~0.3 above the neck.
	head.position = Vector3(0, 0.375, -0.106) if not head_down else Vector3(0, 0.508, -0.258)
	head.rotation_degrees = Vector3(-35 if not head_down else 5, 0, 0)
	neck.add_child(head)
	Prims.capsule(head, 0.12, 0.5, m, Vector3(0, 0.1, -0.12), Vector3(80, 0, 0))
	Prims.sph(head, 0.075, dark, Vector3(0, 0.02, -0.4), Vector3(1, 0.9, 1))
	for sx in [-1.0, 1.0]:
		Prims.cyl(head, 0.0, 0.04, 0.13, m, Vector3(sx * 0.07, 0.26, 0.05), Vector3(0, 0, sx * -10))
		Prims.sph(head, 0.02, Surf.color(Color(0.04, 0.03, 0.03)), Vector3(sx * 0.1, 0.12, -0.14))
	Prims.box(neck, Vector3(0.05, 0.65, 0.12), dark, Vector3(0, 0.4, 0.14), Vector3(0, 0, 0))   # mane
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			# Leg height 0.95 (was 0.85) and raised to y=0.48 (was 0.43) so the
			# top actually reaches the torso's belly: at z=+-0.62 the torso
			# ellipsoids' lowest point is y~=0.89-0.90, but the old leg top
			# only reached y=0.855, leaving a ~4cm gap at every leg.
			Prims.cyl(h, 0.07, 0.055, 0.95, m, Vector3(sx * 0.25, 0.48, sz * 0.62), Vector3.ZERO, 8)
			Prims.cyl(h, 0.07, 0.07, 0.1, dark, Vector3(sx * 0.25, 0.05, sz * 0.62), Vector3.ZERO, 8)
	# Tail base moved from z=1.0 to z=0.9: at z=1.0 it sat just past the rear
	# hump's z-extent (max z=0.852), floating behind the rump; at 0.9 it's
	# back inside the hump's silhouette.
	Prims.cyl(h, 0.04, 0.0, 0.6, dark, Vector3(0, 0.85, 0.9), Vector3(-20, 0, 0), 6)
	Prims.solid(h, Vector3(0.8, 1.6, 2.0), Vector3(0, 0.8, 0))
	return h


## A potted/standing sign of life for the yard: a chicken coop on legs.
static func coop(parent: Node3D, pos: Vector3, yaw: float = 0.0) -> Node3D:
	var h := _holder(parent, pos, yaw)
	Prims.box(h, Vector3(1.0, 0.6, 0.7), Surf.p("plank_weathered"), Vector3(0, 0.65, 0))
	Prims.prism(h, Vector3(1.2, 0.35, 0.85), Surf.p("shingle"), Vector3(0, 1.12, 0), Vector3.ZERO, true)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			Prims.box(h, Vector3(0.06, 0.35, 0.06), Surf.p("oak"), Vector3(sx * 0.45, 0.17, sz * 0.3))
	Prims.box(h, Vector3(0.3, 0.3, 0.03), Surf.color(Color(0.05, 0.04, 0.03)), Vector3(0, 0.6, 0.355))
	Prims.box(h, Vector3(0.3, 0.04, 0.5), Surf.p("oak"), Vector3(0, 0.25, 0.55), Vector3(-20, 0, 0))
	Prims.solid(h, Vector3(1.0, 1.0, 0.8), Vector3(0, 0.5, 0))
	return h


## Laundry/drying line between two posts.
static func drying_line(parent: Node3D, a: Vector3, b: Vector3, cloth_cols: Array) -> void:
	for p in [a, b]:
		Prims.box(parent, Vector3(0.08, 2.0, 0.08), Surf.p("oak"), p + Vector3(0, 1.0, 0), Vector3.ZERO, false, true)
	var mid := (a + b) * 0.5 + Vector3(0, 1.85, 0)
	var len := a.distance_to(b)
	var dir := (b - a)
	var yaw := rad_to_deg(atan2(dir.x, dir.z))
	Prims.box(parent, Vector3(0.012, 0.012, len), Surf.color(Color(0.7, 0.65, 0.5)), mid, Vector3(0, yaw, 0))
	for i in range(cloth_cols.size()):
		var t := (float(i) + 0.5) / float(cloth_cols.size())
		var p := a.lerp(b, t) + Vector3(0, 1.62, 0)
		Prims.box(parent, Vector3(0.04, 0.45, 0.35), Surf.color(cloth_cols[i], 1.0), p, Vector3(0, yaw, 0))
