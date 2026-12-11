extends RefCounted
## The stone quay, its sea wall and water, and the moored Genoese galleys
## for "The Port of Messina, 1347". The water itself is still a real,
## carved-out basin with a sandy floor several metres down and a school of
## fish plus a jellyfish drifting in the deep (see `sea_life.gd`) -- it still
## looks good viewed from the quay. But the player can no longer reach it:
## a solid stone parapet runs the water's entire width for looks, backed by
## a separate invisible collision-only barrier (tall enough to clear the
## player's jump apex, so it can't be hopped over) so nobody can walk,
## jump, or climb off the edge into the water. The swim-trigger Area3D and `player.gd`'s
## `enter_water`/`exit_water` are consequently dead code now (left in place,
## harmless) since the zone they tag can no longer be entered on foot.

const Surf := preload("res://scripts/world/surf.gd")
const Prims := preload("res://scripts/world/prims.gd")
const Furnish := preload("res://scripts/world/furnish.gd")
const SeaLife := preload("res://scripts/world/sea_life.gd")

## How far below the quay's water-line the sea floor sits.
const WATER_FLOOR_Y: float = -3.6
## The water's visual surface height (matches the old purely-cosmetic plane).
const WATER_SURFACE_Y: float = 0.04


## A dressed strip of the harborfront: bollards, a low sea-wall lip
## (cosmetic only now -- it no longer blocks the player, who can walk
## straight off the quay into the water), the water itself (a real, deep,
## swimmable volume with fish), and coiled mooring rope and dropped cargo
## along the stones.
## `x0`..`x1` is the dressed quay; the sea itself runs from `sea_x0` to
## `sea_x1`, wall to wall.
static func quay(parent: Node3D, x0: float, x1: float, wall_z: float, sea_x0: float, sea_x1: float) -> void:
	var bollard_mat := Surf.p("ashlar_pale")
	var n := int((x1 - x0) / 4.0)
	for i in range(n + 1):
		var x := lerpf(x0, x1, float(i) / float(maxi(n, 1)))
		Prims.cyl(parent, 0.1, 0.14, 0.55, bollard_mat, Vector3(x, 0.27, wall_z - 0.4), Vector3.ZERO, 10, false, true)
		Prims.sph(parent, 0.12, Surf.iron(), Vector3(x, 0.58, wall_z - 0.4))

	# Solid stone parapet along the water's full width (sea_x0..sea_x1, the
	# same span as the carved basin below) -- chest-high and cosmetic/
	# collidable dressing. By itself this used to be the ONLY thing keeping
	# the player out of the water, and it isn't enough: the player's jump
	# apex is ~1.03m (jump_velocity 4.5, gravity 9.8), almost exactly this
	# parapet's 1.05m height, and the parapet is 0.55m thick -- wide enough
	# to land on top of and simply hop or walk off the far side into the
	# sea. The rope cordon that used to run behind it ("a wooden rail that
	# does nothing," per the report) added no collision of its own and is
	# removed below. The real stop is the invisible barrier a few lines
	# down.
	Prims.box(parent, Vector3(sea_x1 - sea_x0, 1.05, 0.55), bollard_mat, Vector3((sea_x0 + sea_x1) * 0.5, 0.525, wall_z), Vector3.ZERO, false, true)

	# The actual barrier: an invisible, mesh-less collider running the
	# water's full width with margin at both ends (so there's no gap to
	# sidestep around), well taller than the ~1.03m jump apex above, so it
	# cannot be jumped, climbed onto, or walked around. Placed right behind
	# the visible parapet so it's never seen, just felt.
	Prims.solid(parent, Vector3(sea_x1 - sea_x0 + 4.0, 3.0, 0.4), Vector3((sea_x0 + sea_x1) * 0.5, 1.5, wall_z + 0.05))

	var water_cx := (sea_x0 + sea_x1) * 0.5
	var water_cz := wall_z + 24.0
	var water_w := sea_x1 - sea_x0
	var water_d := 46.0

	# Translucent enough to see fish from above (and the surface from below).
	var water := Surf.color(Color(0.1, 0.24, 0.3, 0.55), 0.1)
	Prims.box(parent, Vector3(water_w, 0.04, water_d), water, Vector3(water_cx, WATER_SURFACE_Y, water_cz))

	_carve_basin(parent, water_cx, water_cz, water_w, water_d)
	_sea_floor(parent, water_cx, water_cz, water_w, water_d)
	_water_zone(parent, water_cx, water_cz, water_w, water_d)
	SeaLife.populate(parent, Vector3(water_cx, WATER_FLOOR_Y + 1.4, water_cz), Vector3(water_w * 0.5 - 3.0, 1.1, water_d * 0.5 - 3.0))

	for i in range(5):
		var x2 := lerpf(x0 + 1.5, x1 - 1.5, float(i) / 4.0)
		_rope_coil(parent, Vector3(x2, 0.02, wall_z - 1.2 - randf_range(0.0, 1.2)))

	Furnish.crate(parent, Vector3(x0 + 2.0, 0, wall_z - 3.0))
	Furnish.crate(parent, Vector3(x0 + 2.8, 0, wall_z - 2.4))
	Furnish.barrel(parent, Vector3(x0 + 3.6, 0, wall_z - 3.2))
	Furnish.sack(parent, Vector3(x1 - 2.0, 0, wall_z - 3.0), Color(0.68, 0.6, 0.42), 0.32)
	Furnish.sack(parent, Vector3(x1 - 2.8, 0, wall_z - 2.3), Color(0.68, 0.6, 0.42), 0.32)


## Hollows a hole, the size of the water's footprint, straight through the
## level's "Ground" slab (a single flat CSGBox3D covering the whole town)
## so there is no solid collision under the water. The sea floor built by
## `_sea_floor` sits well below the bottom of this hole.
static func _carve_basin(parent: Node3D, cx: float, cz: float, w: float, d: float) -> void:
	var ground := parent.get_node_or_null("../Ground")
	if not ground:
		return
	var pit := CSGBox3D.new()
	pit.operation = CSGShape3D.OPERATION_SUBTRACTION
	pit.size = Vector3(w, 3.0, d)
	pit.position = Vector3(cx, -0.5, cz) - ground.position
	ground.add_child(pit)


## A sandy sea floor a few metres down, with real collision, so swimming
## has a bottom instead of an endless drop.
static func _sea_floor(parent: Node3D, cx: float, cz: float, w: float, d: float) -> void:
	var sand := Surf.color(Color(0.56, 0.5, 0.36), 0.95)
	var thickness := 0.6
	Prims.box(parent, Vector3(w + 2.0, thickness, d + 2.0), sand,
			Vector3(cx, WATER_FLOOR_Y - thickness * 0.5, cz), Vector3.ZERO, false, true)


## The swim-trigger: an Area3D spanning the water's full depth (sea floor to
## just above the surface). Tells anything with `enter_water`/`exit_water`
## methods (the player) when it's submerged, without touching movement
## physics itself -- no collision shape here blocks the player at all.
static func _water_zone(parent: Node3D, cx: float, cz: float, w: float, d: float) -> void:
	var zone_top := WATER_SURFACE_Y + 1.0
	var zone_bottom := WATER_FLOOR_Y
	var zone := Area3D.new()
	zone.collision_layer = 0
	zone.collision_mask = 1
	zone.position = Vector3(cx, (zone_top + zone_bottom) * 0.5, cz)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(w - 1.0, zone_top - zone_bottom, d - 1.0)
	shape.shape = box
	zone.add_child(shape)
	parent.add_child(zone)
	zone.body_entered.connect(func(body: Node) -> void:
		if body.has_method("enter_water"):
			body.enter_water())
	zone.body_exited.connect(func(body: Node) -> void:
		if body.has_method("exit_water"):
			body.exit_water())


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
