extends RefCounted
## The working buildings -- smithy, stables, great barn, watermill -- and
## the seven village cottages, each a different kind of home: a sod-roofed
## hovel, a thatched cottage, a cruck house, a stone cottage, a sealed
## plague house, a jettied townhouse and a plank shack.

const Surf := preload("res://scripts/world/surf.gd")
const Prims := preload("res://scripts/world/prims.gd")
const Furnish := preload("res://scripts/world/furnish.gd")
const Arch := preload("res://scripts/world/architecture.gd")


# ---------------------------------------------------------------------
# Smithy
# ---------------------------------------------------------------------

static func _anvil(parent: Node3D, pos: Vector3, yaw: float = 0.0) -> void:
	var h := Node3D.new()
	h.position = pos
	h.rotation_degrees = Vector3(0, yaw, 0)
	parent.add_child(h)
	var iron := Surf.color(Color(0.14, 0.14, 0.15), 0.4, 0.8)
	Prims.cyl(h, 0.28, 0.32, 0.5, Surf.p("oak"), Vector3(0, 0.25, 0), Vector3.ZERO, 10, false, true)
	Prims.box(h, Vector3(0.3, 0.1, 0.55), iron, Vector3(0, 0.55, 0))
	Prims.box(h, Vector3(0.2, 0.15, 0.3), iron, Vector3(0, 0.66, 0))
	Prims.box(h, Vector3(0.28, 0.1, 0.7), iron, Vector3(0, 0.78, 0))
	Prims.cyl(h, 0.0, 0.06, 0.3, iron, Vector3(0, 0.78, -0.48), Vector3(-90, 0, 0), 8)


static func smithy(d: Node3D) -> Node3D:
	var size := Vector3(7, 3.6, 6)
	var o := {
		"wall": Surf.p("rubble_dark"), "plinth_h": 0.0,
		"door": {"w": 1.9, "h": 2.4, "frame": "timber", "leaf_mat": Surf.p("plank_dark")},
		"windows": [{"side": "left", "off": 0.5, "y": 1.7, "w": 0.8, "h": 0.7, "sill": true},
				{"side": "front", "off": 2.6, "y": 1.7, "w": 0.8, "h": 0.7, "sill": true},
				{"side": "right", "off": 1.0, "y": 1.7, "w": 0.8, "h": 0.7, "sill": true}],
		"roof": {"kind": "gable", "mat": Surf.p("slate_dark"), "overhang": 0.6, "height": 2.2, "ridge": "x", "roll": false},
		"chimney": {"x": 0.0, "z": -2.35, "w": 1.5, "mat": Surf.p("rubble_dark"), "rise": 1.5, "pots": 1},
		"floor": Surf.p("earth_floor"), "beam_mat": Surf.p("plank_dark"), "light": 0.35, "trim_mat": Surf.p("plank_dark"),
		"inner": Surf.p("plaster_grey"),
	}
	var root: Node3D = d.house(Vector3(14, 0, 28), -15.0, size, o, "", "Smithy")
	root.name = "Smithy"
	var hz := 3.0
	var iron := Surf.color(Color(0.14, 0.14, 0.15), 0.4, 0.8)
	# porch roof on two posts, with the working anvil under it
	Prims.box(root, Vector3(6.6, 0.12, 2.3), Surf.p("shingle"), Vector3(0, 3.05, hz + 1.05), Vector3(8, 0, 0), true)
	for sx in [-1.0, 1.0]:
		Prims.box(root, Vector3(0.18, 2.9, 0.18), Surf.p("oak"), Vector3(sx * 3.0, 1.45, hz + 1.9), Vector3.ZERO, true, true)
		Prims.box(root, Vector3(0.12, 0.12, 2.0), Surf.p("oak"), Vector3(sx * 3.0, 2.85, hz + 0.9))
	_anvil(root, Vector3(1.7, 0, hz + 1.2), 30.0)
	Furnish.trough(root, Vector3(-2.2, 0, hz + 1.3), 0.0, 1.5)
	Furnish.woodpile(root, Vector3(-3.9, 0, 0.6), 90.0, 1.8, 3)
	Furnish.sack(root, Vector3(2.9, 0, hz + 0.8), Color(0.2, 0.18, 0.16), 0.3)        # charcoal
	Furnish.sack(root, Vector3(3.3, 0, hz + 0.5), Color(0.2, 0.18, 0.16), 0.28)
	for k in range(3):    # cart-wheel rims leaning on the wall, a pile of horseshoes
		Prims.torus(root, 0.37, 0.43, iron, Vector3(-3.7 + k * 0.12, 0.42 + k * 0.03, -2.2 + k * 0.3), Vector3(90 - 6 * k, 0, 4))
	for k in range(6):
		Prims.torus(root, 0.04, 0.09, iron, Vector3(2.3 + (k % 3) * 0.12, 0.05 + (k / 3) * 0.04, hz + 0.9 + (k % 2) * 0.1), Vector3(0, k * 40.0, 0))
	# --- inside: the forge against the back wall
	Furnish.hearth(root, Vector3(0, 0, -2.35), 0.0, 3.2, 2.2, Surf.p("rubble_dark"), 1.7)
	_anvil(root, Vector3(0.3, 0, -0.5), 0.0)
	var bellows := Node3D.new()
	bellows.position = Vector3(1.9, 0, -2.3)
	root.add_child(bellows)
	Prims.prism(bellows, Vector3(0.7, 0.7, 0.3), Surf.p("plank_warm"), Vector3(0, 0.45, 0), Vector3(0, 0, 90))
	Prims.prism(bellows, Vector3(0.7, 0.7, 0.3), Surf.p("plank_warm"), Vector3(0, 0.95, 0), Vector3(0, 0, -90))
	Prims.box(bellows, Vector3(0.66, 0.32, 0.26), Surf.color(Color(0.3, 0.2, 0.12), 0.9), Vector3(0, 0.7, 0))
	Prims.cyl(bellows, 0.03, 0.05, 0.8, iron, Vector3(-0.6, 0.55, 0), Vector3(0, 0, 80), 6)
	Prims.solid(bellows, Vector3(0.8, 1.2, 0.4), Vector3(0, 0.6, 0))
	for k in range(7):    # coal heap
		Prims.sph(root, 0.16, Surf.color(Color(0.07, 0.07, 0.08), 0.6), Vector3(-2.5 + (k % 3) * 0.22, 0.1 + (k / 4) * 0.12, -2.2 + (k % 2) * 0.2), Vector3(1, 0.8, 1))
	Furnish.trough(root, Vector3(-2.2, 0, -0.9), 90.0, 1.2)
	var wb := Furnish.table(root, Vector3(-2.35, 0, 1.2), 90.0, Vector2(1.5, 0.8), 0.9, Surf.p("plank_dark"))
	Prims.box(wb, Vector3(0.1, 0.25, 0.14), iron, Vector3(0.5, 1.05, 0.0))
	Prims.box(wb, Vector3(0.3, 0.06, 0.06), iron, Vector3(-0.3, 0.97, 0.1), Vector3(0, 20, 0))
	var grind := Node3D.new()
	grind.position = Vector3(2.7, 0, 0.7)
	grind.rotation_degrees = Vector3(0, 90, 0)
	root.add_child(grind)
	Prims.cyl(grind, 0.38, 0.38, 0.14, Surf.p("ashlar_grey"), Vector3(0, 0.7, 0), Vector3(0, 0, 90), 16)
	for sz in [-1.0, 1.0]:
		Prims.box(grind, Vector3(0.08, 0.75, 0.08), Surf.p("oak"), Vector3(sz * 0.25, 0.38, 0), Vector3(0, 0, 0))
	Prims.box(grind, Vector3(0.7, 0.08, 0.5), Surf.p("oak"), Vector3(0, 0.12, 0))
	Prims.solid(grind, Vector3(0.9, 1.0, 0.6), Vector3(0, 0.5, 0))
	for k in range(6):    # tools and horseshoes on the walls
		Prims.box(root, Vector3(0.06, 0.55, 0.05), Surf.p("oak_light"), Vector3(2.9 + 0.0, 1.9, -1.4 + k * 0.28), Vector3(0, 0, 0))
		Prims.box(root, Vector3(0.18, 0.1, 0.07), iron, Vector3(2.9, 2.2, -1.4 + k * 0.28))
	# Was centred at z=-0.6..0.6 (y=1.7, same height as the left window),
	# which put two of the five rings (z=0.3 and z=0.6) inside the window's
	# opening (z=[0.1,0.9]) -- they hung in front of the glass instead of
	# on solid wall. Shifted to z=-1.4..-0.2, clear of the window by 0.3m
	# (including the ring's 0.09 outer radius), on the unbroken wall nearer
	# the back corner.
	for k in range(5):
		Prims.torus(root, 0.04, 0.09, iron, Vector3(-2.95, 1.7, k * 0.3 - 1.4), Vector3(0, 0, 90))
	Furnish.barrel(root, Vector3(2.9, 0, -2.4), 0.85, 0.32)
	Furnish.rug(root, Vector3(0.2, 0, 0.6), 0.0, Vector2(2.0, 1.4), Color(0.18, 0.15, 0.12))
	# the smith's straw pallet, in the corner away from the sparks
	Furnish.bed(root, Vector3(2.15, 0, 2.05), -90.0, Color(0.3, 0.26, 0.22), Vector2(0.8, 1.7), true)
	return root


# ---------------------------------------------------------------------
# Stables
# ---------------------------------------------------------------------

static func stables(d: Node3D) -> Node3D:
	var size := Vector3(10, 4.0, 6)
	var o := {
		"wall": Surf.p("plank_warm"), "frame": true, "braces": true, "frame_mat": Surf.p("oak"),
		"plinth": Surf.p("rubble_dark"), "plinth_h": 0.35,
		"door": {"w": 2.2, "h": 2.6, "frame": "timber", "leaf": false},
		"windows": [{"side": "front", "off": -3.6, "y": 2.3, "w": 0.7, "h": 0.6, "shutters": true},
				{"side": "front", "off": 3.6, "y": 2.3, "w": 0.7, "h": 0.6, "shutters": true},
				{"side": "back", "off": 0.0, "y": 2.3, "w": 0.8, "h": 0.6, "shutters": true},
				{"side": "left", "off": 0.0, "y": 2.2, "w": 0.7, "h": 0.6, "shutters": true}],
		"roof": {"kind": "gable", "mat": Surf.p("shingle"), "overhang": 0.6, "pitch": 0.36, "ridge": "x"},
		"floor": Surf.p("earth_floor"), "beam_mat": Surf.p("oak"), "light": 0.45, "shutter_mat": Surf.p("plank_dark"),
		"inner": Surf.p("plank_warm"),
	}
	var root: Node3D = d.house(Vector3(-18, 0, 30), 0.0, size, o, "", "Stables")
	root.name = "Stables"
	var hz := 3.0
	var iron := Surf.iron()
	# hay-loft hatch with a hoist beam, a weathervane, hitching rails
	Prims.box(root, Vector3(1.1, 0.9, 0.05), Surf.p("plank_dark"), Vector3(0, 3.35, hz + 0.03))
	Prims.box(root, Vector3(0.14, 0.14, 1.1), Surf.p("oak"), Vector3(0, 3.95, hz + 0.5))
	Prims.cyl(root, 0.006, 0.006, 0.7, Surf.color(Color(0.5, 0.42, 0.28)), Vector3(0, 3.55, hz + 0.9), Vector3.ZERO, 4)
	Prims.box(root, Vector3(0.04, 1.0, 0.04), iron, Vector3(0, 6.2, 0))
	Prims.box(root, Vector3(0.7, 0.05, 0.05), iron, Vector3(0, 6.7, 0))
	Prims.prism(root, Vector3(0.18, 0.2, 0.03), iron, Vector3(0.4, 6.7, 0), Vector3(0, 0, -90))
	for sx in [-1.0, 1.0]:
		var hr := Node3D.new()
		hr.position = Vector3(sx * 3.6, 0, hz + 1.5)
		root.add_child(hr)
		Prims.box(hr, Vector3(0.1, 1.2, 0.1), Surf.p("oak"), Vector3(-0.8, 0.6, 0), Vector3.ZERO, false, true)
		Prims.box(hr, Vector3(0.1, 1.2, 0.1), Surf.p("oak"), Vector3(0.8, 0.6, 0), Vector3.ZERO, false, true)
		Prims.box(hr, Vector3(1.8, 0.08, 0.08), Surf.p("oak"), Vector3(0, 1.0, 0))
	# Moved 0.7m further out from the door (was hz+2.6): the trough's own
	# collider [hz+2.35, hz+2.85] used to overlap the door-clearance test's
	# approach path, which starts right at hz+2.5 -- the player could get
	# stuck trying to walk straight in.
	Furnish.trough(root, Vector3(0, 0, hz + 3.3), 0.0, 1.8)
	Furnish.bale(root, Vector3(-4.7, 0, hz + 0.5), 10.0)
	Furnish.bale(root, Vector3(-4.6, 0.5, hz + 0.45), -5.0)
	Furnish.cart(root, Vector3(4.4, 0, hz + 3.5), -20.0, false)
	Furnish.haystack(root, Vector3(-5.2, 0, -2.0), 1.2)
	# a couple of horses out in the paddock
	Furnish.horse(root, Vector3(2.0, 0, 7.5), 40.0, Color(0.45, 0.3, 0.2))
	Furnish.horse(root, Vector3(-2.5, 0, 6.8), -70.0, Color(0.82, 0.8, 0.76), true)
	# --- inside: four stalls off a central aisle, three horses
	for sx in [-1.0, 1.0]:
		Prims.box(root, Vector3(3.6, 1.3, 0.08), Surf.p("plank_warm"), Vector3(sx * 2.9, 0.65, -0.2), Vector3.ZERO, false, true)
		for sz in [-2.7, 2.7]:
			Prims.box(root, Vector3(0.12, 1.6, 0.12), Surf.p("oak"), Vector3(sx * 1.2, 0.8, sz * 0.9), Vector3.ZERO, false, true)
		Prims.box(root, Vector3(0.08, 0.08, 1.9), Surf.p("oak"), Vector3(sx * 1.2, 1.05, -1.55))
		Prims.box(root, Vector3(0.08, 0.08, 1.9), Surf.p("oak"), Vector3(sx * 1.2, 0.6, -1.55))
		# The back-side gate rails (centre -1.55, length 1.9) run from z=-2.5 to
		# z=-0.6, which fully reaches the corner post at z=-2.43 (post spans
		# [-2.49,-2.37], entirely inside the rail). These front-side rails were
		# the mirror image but used center 1.45/length 1.7 (span [0.6, 2.3])
		# instead of 1.55/1.9 (span [0.6, 2.5]) -- 0.07m short of the corner
		# post at z=2.43 (post spans [2.37, 2.49]), so the rail floated clear
		# of the post. Fixed to mirror the back pair exactly.
		Prims.box(root, Vector3(0.08, 0.08, 1.9), Surf.p("oak"), Vector3(sx * 1.2, 1.05, 1.55))
		Prims.box(root, Vector3(0.08, 0.08, 1.9), Surf.p("oak"), Vector3(sx * 1.2, 0.6, 1.55))
		Prims.box(root, Vector3(0.4, 0.3, 1.3), Surf.p("plank_weathered"), Vector3(sx * 1.55, 0.7, -1.45), Vector3.ZERO, false, true)
		Prims.box(root, Vector3(0.36, 0.05, 1.2), Surf.p("straw"), Vector3(sx * 1.55, 0.86, -1.45))
	Furnish.horse(root, Vector3(-3.4, 0, -1.45), -90.0, Color(0.35, 0.22, 0.14))
	Furnish.horse(root, Vector3(-3.4, 0, 1.3), -90.0, Color(0.08, 0.07, 0.07))
	Furnish.horse(root, Vector3(3.4, 0, -1.45), 90.0, Color(0.6, 0.55, 0.5))
	for k in range(3):    # straw bedding
		Prims.box(root, Vector3(3.0, 0.04, 2.2), Surf.p("straw"), Vector3(3.2 * ((k % 2) * 2 - 1), 0.07, -1.45 if k < 2 else 1.4))
	Furnish.bale(root, Vector3(3.4, 0, 1.5), 90.0)
	Furnish.bale(root, Vector3(3.9, 0, 1.0), 80.0)
	Furnish.bale(root, Vector3(3.6, 0.5, 1.3), 100.0)
	# tack on the back wall: bridles, a saddle on a rail, a bucket and pitchfork
	for k in range(4):
		Prims.torus(root, 0.04, 0.12, Surf.color(Color(0.35, 0.22, 0.12), 0.8), Vector3(-1.2 + k * 0.7, 1.6, -2.62), Vector3(0, 0, 0))
	var saddle := Node3D.new()
	saddle.position = Vector3(1.0, 0, -2.45)
	root.add_child(saddle)
	Prims.box(saddle, Vector3(0.1, 1.0, 0.1), Surf.p("oak"), Vector3(-0.4, 0.5, 0))
	Prims.box(saddle, Vector3(0.1, 1.0, 0.1), Surf.p("oak"), Vector3(0.4, 0.5, 0))
	Prims.box(saddle, Vector3(1.0, 0.08, 0.14), Surf.p("oak"), Vector3(0, 1.0, 0))
	Prims.box(saddle, Vector3(0.5, 0.12, 0.34), Surf.color(Color(0.42, 0.25, 0.14), 0.8), Vector3(0, 1.12, 0))
	Prims.solid(saddle, Vector3(0.9, 1.0, 0.3), Vector3(0, 0.5, 0))
	Prims.cyl(root, 0.15, 0.12, 0.25, Surf.p("plank_weathered"), Vector3(-0.95, 0.125, -2.3), Vector3.ZERO, 10)
	Prims.box(root, Vector3(0.04, 1.8, 0.04), Surf.p("oak_light"), Vector3(0.3, 0.9, -2.55), Vector3(0, 0, 6))
	for k in range(3):
		Prims.box(root, Vector3(0.02, 0.28, 0.02), iron, Vector3(0.22 + k * 0.07, 1.9, -2.55))
	# the stable-hand's straw pallet at the end of the aisle
	Furnish.bed(root, Vector3(0.0, 0, -1.55), 0.0, Color(0.35, 0.3, 0.22), Vector2(0.8, 1.7), true)
	Prims.flame(root, Vector3(0.0, 2.9, 0.4), 0.55, 5.0, 0.05).name = "StableLantern"
	return root


# ---------------------------------------------------------------------
# Great barn
# ---------------------------------------------------------------------

static func barn(d: Node3D) -> Node3D:
	var size := Vector3(13, 6.0, 9)
	var o := {
		"wall": Surf.p("plank_weathered"), "frame": true, "braces": true, "frame_mat": Surf.p("oak"),
		"plinth": Surf.p("rubble"), "plinth_h": 0.4,
		"door": {"w": 3.2, "h": 3.6, "frame": "timber", "leaf_mat": Surf.p("plank_weathered")},
		"windows": [{"side": "front", "off": -4.2, "y": 4.6, "w": 0.5, "h": 0.6, "sill": false},
				{"side": "front", "off": 4.2, "y": 4.6, "w": 0.5, "h": 0.6, "sill": false},
				{"side": "back", "off": 0.0, "y": 4.6, "w": 0.5, "h": 0.6, "sill": false},
				{"side": "left", "off": 0.0, "y": 3.0, "w": 0.6, "h": 0.8, "sill": false}],
		"roof": {"kind": "gable", "mat": Surf.p("thatch_old"), "overhang": 0.8, "height": 3.6, "drop": 0.4, "ridge": "x", "roll": true, "barge": false},
		"floor": Surf.p("earth_floor"), "beam_mat": Surf.p("oak"), "light": 0.4,
		"inner": Surf.p("plank_weathered"),
	}
	var root: Node3D = d.house(Vector3(24, 0, 40), 20.0, size, o, "", "Great Barn")
	root.name = "GreatBarn"
	var hz := 4.5
	# a hay-loft door with a hoist beam, outside bales and a stack, a cart, a scarecrow
	Prims.box(root, Vector3(1.6, 1.3, 0.06), Surf.p("plank_dark"), Vector3(0, 5.0, hz + 0.04))
	Prims.box(root, Vector3(0.2, 0.2, 1.8), Surf.p("oak"), Vector3(0, 5.9, hz + 0.8))
	Prims.torus(root, 0.04, 0.1, Surf.iron(), Vector3(0, 5.7, hz + 1.5), Vector3(0, 90, 0))
	Prims.cyl(root, 0.008, 0.008, 1.2, Surf.color(Color(0.5, 0.42, 0.28)), Vector3(0, 5.1, hz + 1.5), Vector3.ZERO, 4)
	Furnish.bale(root, Vector3(3.2, 0, hz + 0.9), 10.0)
	Furnish.bale(root, Vector3(4.0, 0, hz + 0.7), -10.0)
	Furnish.bale(root, Vector3(3.6, 0.5, hz + 0.8), 5.0)
	Furnish.bale(root, Vector3(2.7, 0, hz + 1.4), 20.0)
	Furnish.haystack(root, Vector3(-5.3, 0, hz + 1.8), 1.5)
	Furnish.haystack(root, Vector3(7.4, 0, 1.0), 1.3)
	Furnish.cart(root, Vector3(-3.6, 0, hz + 2.5), 25.0, true)
	Furnish.coop(root, Vector3(5.3, 0, hz + 2.8), -30.0)
	var scare := Node3D.new()
	scare.position = Vector3(-6.0, 0, hz + 4.5)
	root.add_child(scare)
	Prims.box(scare, Vector3(0.07, 1.9, 0.07), Surf.p("oak"), Vector3(0, 0.95, 0), Vector3.ZERO, false, true)
	Prims.box(scare, Vector3(1.3, 0.06, 0.06), Surf.p("oak"), Vector3(0, 1.45, 0))
	Prims.cyl(scare, 0.22, 0.2, 0.5, Surf.color(Color(0.4, 0.3, 0.2), 1.0), Vector3(0, 1.3, 0), Vector3.ZERO, 8)
	Prims.sph(scare, 0.16, Surf.p("straw"), Vector3(0, 1.82, 0))
	Prims.cyl(scare, 0.32, 0.32, 0.02, Surf.color(Color(0.3, 0.22, 0.14), 1.0), Vector3(0, 1.95, 0), Vector3.ZERO, 10)
	Prims.cyl(scare, 0.14, 0.17, 0.16, Surf.color(Color(0.3, 0.22, 0.14), 1.0), Vector3(0, 2.05, 0), Vector3.ZERO, 10)
	for sx in [-1.0, 1.0]:
		Prims.box(scare, Vector3(0.18, 0.05, 0.05), Surf.p("straw"), Vector3(sx * 0.68, 1.45, 0))
	_crow(scare, Vector3(0.55, 1.5, 0), 30)
	# --- inside: stacked hay, a loft, a plough and a cart
	for k in range(3):
		for j in range(3 - k):
			Furnish.bale(root, Vector3(-5.0 + j * 1.0 + k * 0.5, k * 0.5, -3.4), 0.0)
	for k in range(2):
		Furnish.bale(root, Vector3(-3.6 + k * 1.0, 0, -2.4), 90.0)
	var loft := Node3D.new()
	loft.position = Vector3(-1.0, 0, -2.6)
	root.add_child(loft)
	Prims.box(loft, Vector3(8.0, 0.16, 2.3), Surf.p("floor_plank"), Vector3(0, 3.2, 0))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			Prims.box(loft, Vector3(0.18, 3.2, 0.18), Surf.p("oak"), Vector3(sx * 3.9, 1.6, sz * 1.1), Vector3.ZERO, false, true)
	Prims.box(loft, Vector3(8.0, 0.4, 0.5), Surf.p("straw"), Vector3(0, 3.4, 0.9))
	Prims.box(loft, Vector3(0.08, 3.6, 0.08), Surf.p("oak"), Vector3(1.8, 1.8, 1.15), Vector3(0, 0, 10))
	Prims.box(loft, Vector3(0.08, 3.6, 0.08), Surf.p("oak"), Vector3(2.4, 1.8, 1.15), Vector3(0, 0, 10))
	for k in range(7):
		Prims.box(loft, Vector3(0.6, 0.05, 0.05), Surf.p("oak"), Vector3(2.12 - k * 0.07, 0.5 + k * 0.45, 1.15))
	Furnish.cart(root, Vector3(3.6, 0, -1.5), 90.0, false)
	var plough := Node3D.new()
	plough.position = Vector3(4.8, 0, 1.0)
	plough.rotation_degrees = Vector3(0, 70, 0)
	root.add_child(plough)
	Prims.box(plough, Vector3(0.1, 0.1, 2.0), Surf.p("oak"), Vector3(0, 0.55, 0), Vector3(-12, 0, 0))
	Prims.box(plough, Vector3(0.1, 0.9, 0.1), Surf.p("oak"), Vector3(0, 0.55, 0.6), Vector3(0, 0, 0))
	Prims.box(plough, Vector3(0.08, 0.5, 0.45), Surf.iron(), Vector3(0, 0.2, -0.2), Vector3(-20, 0, 0))
	Prims.solid(plough, Vector3(0.5, 0.9, 2.0), Vector3(0, 0.45, 0.1))
	for k in range(3):
		Prims.box(root, Vector3(0.05, 1.6, 0.05), Surf.p("oak_light"), Vector3(5.9, 1.4, -2.0 + k * 0.5), Vector3(0, 0, 0))
		Prims.torus(root, 0.12, 0.35, Surf.iron(), Vector3(5.88, 2.1, -2.0 + k * 0.5), Vector3(0, 0, 90))
	for k in range(4):
		Furnish.sack(root, Vector3(5.5 - (k % 2) * 0.5, 0, -3.5 + (k / 2) * 0.5), Color(0.72, 0.65, 0.48), 0.3)
	Furnish.barrel(root, Vector3(2.4, 0, -3.7))
	Furnish.barrel(root, Vector3(1.7, 0, -3.5))
	for k in range(8):
		Prims.box(root, Vector3(0.5, 0.03, 0.6), Surf.p("straw"), Vector3(-1.0 + (k % 4) * 1.4, 0.07, 0.5 - (k / 4) * 1.8), Vector3(0, k * 33.0, 0))
	# a farmhand's straw pallet against the west wall
	Furnish.bed(root, Vector3(-5.2, 0, 1.4), 0.0, Color(0.35, 0.3, 0.22), Vector2(0.8, 1.7), true)
	Prims.flame(root, Vector3(0.0, 3.4, 1.0), 0.5, 7.0, 0.05).name = "BarnLantern"
	return root


# ---------------------------------------------------------------------
# Watermill
# ---------------------------------------------------------------------

static func mill(d: Node3D) -> Node3D:
	var size := Vector3(9, 6.5, 8)
	var o := {
		"wall": Surf.p("rubble_warm"), "plinth_h": 0.0,
		"jetty": 0.3, "jetty_mat": Surf.p("plaster_cream"),
		"door": {"w": 1.5, "h": 2.2, "frame": "timber"},
		"windows": [{"side": "front", "off": -3.0, "y": 1.6, "w": 0.7, "h": 0.8, "shutters": true},
				{"side": "front", "off": 3.0, "y": 1.6, "w": 0.7, "h": 0.8, "shutters": true},
				{"side": "right", "off": 0.0, "y": 1.6, "w": 0.7, "h": 0.8, "shutters": true}],
		"roof": {"kind": "gable", "mat": Surf.p("shingle"), "overhang": 0.6, "height": 3.2, "ridge": "x"},
		"floor": Surf.p("floor_plank"), "beam_mat": Surf.p("oak"), "light": 0.5, "shutter_mat": Surf.p("plank_warm"),
	}
	var root: Node3D = d.house(Vector3(-30, 0, 46), -20.0, size, o, "", "Mill")
	root.name = "Mill"
	var hx := 4.5
	var hz := 4.0
	# hoist door high on the front with a beam, rope and a hanging sack
	Prims.box(root, Vector3(1.2, 1.3, 0.05), Surf.p("plank_dark"), Vector3(0, 5.2, hz + 0.3))
	Prims.box(root, Vector3(0.16, 0.16, 1.6), Surf.p("oak"), Vector3(0, 6.3, hz + 0.9))
	Prims.cyl(root, 0.008, 0.008, 2.2, Surf.color(Color(0.5, 0.42, 0.28)), Vector3(0, 5.2, hz + 1.6), Vector3.ZERO, 4)
	Prims.sph(root, 0.24, Surf.color(Color(0.85, 0.8, 0.68), 1.0), Vector3(0, 4.05, hz + 1.6), Vector3(1, 1.2, 1))
	Furnish.sack(root, Vector3(1.3, 0, hz + 0.5), Color(0.88, 0.83, 0.7))
	Furnish.sack(root, Vector3(1.8, 0, hz + 0.3), Color(0.88, 0.83, 0.7))
	Furnish.sack(root, Vector3(1.55, 0.5, hz + 0.4), Color(0.85, 0.8, 0.66), 0.26)
	Furnish.cart(root, Vector3(3.2, 0, hz + 2.2), 15.0, true)
	Furnish.barrel(root, Vector3(-1.6, 0, hz + 0.5))
	# the water wheel, on the left (stream) side, turning slowly
	var wheel := Node3D.new()
	wheel.name = "WaterWheel"
	wheel.position = Vector3(-(hx + 0.65), 2.3, 0.8)
	root.add_child(wheel)
	var wood := Surf.p("oak_light")
	var dark := Surf.p("oak")
	Prims.cyl(wheel, 0.16, 0.16, 1.9, dark, Vector3.ZERO, Vector3(0, 0, 90), 10)
	for sx in [-0.5, 0.5]:
		Prims.torus(wheel, 2.05, 2.25, dark, Vector3(sx, 0, 0), Vector3(0, 0, 90))
		for k in range(8):
			Prims.box(wheel, Vector3(0.12, 0.14, 4.3), wood, Vector3(sx, 0, 0), Vector3(k * 22.5, 0, 0))
	for k in range(14):
		var a := TAU * float(k) / 14.0
		var paddle := Prims.box(wheel, Vector3(1.2, 0.07, 0.7), wood, Vector3(0, sin(a) * 2.2, cos(a) * 2.2), Vector3(rad_to_deg(-a) + 90.0, 0, 0))
		paddle.name = "Paddle"
	d.set("_mill_wheel", wheel)
	# the mill-stream (world space) with stone banks, and a plank footbridge
	var wp: Vector3 = wheel.global_position
	var sx0 := wp.x
	var water := Surf.color(Color(0.16, 0.3, 0.34, 0.9), 0.08, 0.2)
	var stream := Prims.box(d, Vector3(2.6, 0.05, 22.0), water, Vector3(sx0 - 0.9, 0.025, wp.z + 9.0))
	stream.name = "Stream"
	for sxn in [-1.0, 1.0]:
		for k in range(11):
			Prims.sph(d, 0.35, Surf.p("rubble"), Vector3(sx0 - 0.9 + sxn * 1.5, 0.12, wp.z - 1.5 + k * 2.0), Vector3(1.2, 0.6, 1.4))
	var br := Node3D.new()
	br.position = Vector3(sx0 - 0.9, 0, wp.z + 9.0)
	d.add_child(br)
	Prims.box(br, Vector3(5.2, 0.12, 1.5), Surf.p("plank_weathered"), Vector3(0, 0.45, 0), Vector3.ZERO, false, true)
	for sz in [-1.0, 1.0]:
		Prims.box(br, Vector3(5.2, 0.08, 0.08), Surf.p("oak"), Vector3(0, 1.05, sz * 0.7))
		for k in range(5):
			Prims.box(br, Vector3(0.08, 0.6, 0.08), Surf.p("oak"), Vector3(-2.4 + k * 1.2, 0.8, sz * 0.7))
	# --- inside: millstones, a hopper, a great cog, flour sacks, a loft
	var stones := Node3D.new()
	stones.position = Vector3(0.5, 0, -0.4)
	root.add_child(stones)
	Prims.cyl(stones, 1.3, 1.3, 0.5, Surf.p("plank_warm"), Vector3(0, 0.25, 0), Vector3.ZERO, 16, false, true)
	Prims.cyl(stones, 1.1, 1.1, 0.28, Surf.p("ashlar_grey"), Vector3(0, 0.62, 0), Vector3.ZERO, 18)
	Prims.cyl(stones, 1.05, 1.05, 0.26, Surf.p("ashlar_pale"), Vector3(0, 0.9, 0), Vector3.ZERO, 18)
	Prims.cyl(stones, 0.22, 0.22, 0.3, Surf.color(Color(0.1, 0.09, 0.08)), Vector3(0, 1.05, 0), Vector3.ZERO, 10)
	var hopper := Prims.cyl(stones, 0.55, 0.12, 0.8, Surf.p("plank_warm"), Vector3(0, 1.7, 0), Vector3(0, 45, 0), 4)
	hopper.name = "Hopper"
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			Prims.box(stones, Vector3(0.1, 1.5, 0.1), Surf.p("oak"), Vector3(sx * 0.7, 1.45, sz * 0.7), Vector3(0, 0, 0))
	Prims.box(stones, Vector3(0.3, 0.1, 0.9), Surf.p("plank_warm"), Vector3(0.0, 0.8, 1.2), Vector3(-25, 0, 0))
	var cog := Node3D.new()
	cog.position = Vector3(-(hx - 0.55), 2.0, 0.8)
	root.add_child(cog)
	Prims.torus(cog, 0.72, 0.9, dark, Vector3.ZERO, Vector3(0, 0, 90))
	for k in range(12):
		var a := TAU * float(k) / 12.0
		Prims.box(cog, Vector3(0.14, 0.2, 0.14), wood, Vector3(0, sin(a) * 1.0, cos(a) * 1.0))
	for k in range(4):
		Prims.box(cog, Vector3(0.1, 0.1, 1.7), dark, Vector3.ZERO, Vector3(k * 45.0, 0, 0))
	Prims.cyl(cog, 0.1, 0.1, 0.5, dark, Vector3.ZERO, Vector3(0, 0, 90), 8)
	Prims.solid(cog, Vector3(2.0, 2.0, 0.6), Vector3.ZERO)
	for k in range(6):
		Furnish.sack(root, Vector3(2.6 + (k % 3) * 0.55, (k / 3) * 0.5, -3.1), Color(0.88, 0.83, 0.7), 0.3)
	Furnish.barrel(root, Vector3(-2.5, 0, -3.2))
	Furnish.barrel(root, Vector3(-1.8, 0, -3.3))
	Furnish.table(root, Vector3(-2.4, 0, 2.0), 90.0, Vector2(1.2, 0.8), 0.85)
	Prims.box(root, Vector3(0.5, 0.04, 0.3), Surf.p("oak"), Vector3(-2.4, 0.9, 2.0))
	Prims.cyl(root, 0.08, 0.08, 0.1, Surf.iron(), Vector3(-2.3, 0.95, 2.3), Vector3.ZERO, 8)
	Prims.box(root, Vector3(3.2, 0.16, 2.0), Surf.p("floor_plank"), Vector3(1.8, 3.3, -2.9))
	for sx in [0.4, 3.2]:
		Prims.box(root, Vector3(0.16, 3.3, 0.16), Surf.p("oak"), Vector3(sx, 1.65, -2.0))
	Prims.box(root, Vector3(0.08, 3.5, 0.08), Surf.p("oak"), Vector3(0.9, 1.75, -1.9), Vector3(0, 0, 8))
	Prims.box(root, Vector3(0.08, 3.5, 0.08), Surf.p("oak"), Vector3(1.4, 1.75, -1.9), Vector3(0, 0, 8))
	for k in range(7):
		Prims.box(root, Vector3(0.5, 0.05, 0.05), Surf.p("oak"), Vector3(1.12 - k * 0.07, 0.5 + k * 0.45, -1.9))
	Furnish.rug(root, Vector3(0.5, 0, 2.2), 0.0, Vector2(1.8, 1.2), Color(0.45, 0.35, 0.22))
	# the miller's cot in the corner by the front window
	Furnish.bed(root, Vector3(3.4, 0, 1.7), 0.0, Color(0.5, 0.42, 0.3), Vector2(0.8, 1.8))
	Prims.flame(root, Vector3(-0.5, 3.6, 1.0), 0.55, 6.0, 0.05).name = "MillLantern"
	return root


static func _crow(parent: Node3D, pos: Vector3, yaw: float) -> void:
	var h := Node3D.new()
	h.position = pos
	h.rotation_degrees = Vector3(0, yaw, 0)
	parent.add_child(h)
	var m := Surf.color(Color(0.05, 0.05, 0.06), 0.7)
	Prims.sph(h, 0.1, m, Vector3(0, 0.12, 0), Vector3(0.9, 0.9, 1.5))
	Prims.sph(h, 0.06, m, Vector3(0, 0.22, 0.14))
	Prims.cyl(h, 0.0, 0.025, 0.1, Surf.color(Color(0.3, 0.25, 0.2)), Vector3(0, 0.21, 0.23), Vector3(90, 0, 0), 5)


# ---------------------------------------------------------------------
# Cottages
# ---------------------------------------------------------------------

## The seven homes. `rng_size` is the random footprint the village layout
## already drew for this cottage (width, height, depth).
static func cottage(d: Node3D, idx: int, pos: Vector3, yaw: float, size: Vector3, cross: bool) -> Node3D:
	match idx:
		0:
			return _hovel(d, pos, yaw, size, cross)
		1:
			return _thatched(d, pos, yaw, size)
		2:
			return _cruck(d, pos, yaw, size)
		3:
			return _stone_cottage(d, pos, yaw, size)
		4:
			return _plague_house(d, pos, yaw, size, cross)
		5:
			return _townhouse(d, pos, yaw, size)
		_:
			return _shack(d, pos, yaw, size)


static func _boarded_window(root: Node3D, size: Vector3, off: float, y: float) -> void:
	var xf := Arch.on_side(size, "front", off, y, 0.0)
	var h := Node3D.new()
	h.transform = xf
	root.add_child(h)
	for k in range(3):
		Prims.box(h, Vector3(0.95, 0.12, 0.05), Surf.p("plank_weathered"), Vector3(0, -0.22 + k * 0.22, 0.09), Vector3(0, 0, (k - 1) * 8.0))
	Prims.box(h, Vector3(0.1, 0.9, 0.05), Surf.p("plank_dark"), Vector3(0.18, 0, 0.12), Vector3(0, 0, 20))


static func _hovel(d: Node3D, pos: Vector3, yaw: float, size: Vector3, cross: bool) -> Node3D:
	size = Vector3(size.x, 2.6, size.z)
	var o := {
		"wall": Surf.p("daub"), "plinth": Surf.p("rubble_dark"), "plinth_h": 0.3, "cross": cross,
		"door": {"w": 0.95, "h": 1.95, "frame": "timber", "leaf_mat": Surf.p("plank_weathered")},
		"windows": [{"side": "front", "off": size.x * 0.28, "y": 1.4, "w": 0.5, "h": 0.5, "sill": false}],
		"roof": {"kind": "gable", "mat": Surf.p("sod"), "overhang": 0.45, "height": 1.3, "drop": 0.35, "ridge": "x", "barge": false},
		"floor": Surf.p("earth_floor"), "beams": false, "light": 0.35, "inner": Surf.p("daub"),
	}
	var root: Node3D = d.house(pos, yaw, size, o, "", "")
	root.name = "Cottage_0"
	var hz := size.z * 0.5
	Prims.cyl(root, 0.15, 0.18, 0.3, Surf.p("rubble_dark"), Vector3(0.9, size.y + 1.0, -0.3), Vector3.ZERO, 8, true)  # smoke hole
	Furnish.barrel(root, Vector3(size.x * 0.5 - 0.4, 0, hz + 0.4), 0.8, 0.3)
	for k in range(5):
		Prims.sph(root, 0.2, Surf.p("earth_floor"), Vector3(-size.x * 0.5 - 0.6 + k * 0.1, 0.1, hz - 0.5 + k * 0.25), Vector3(1.2, 0.5, 1))
	Prims.box(root, Vector3(1.0, 0.05, 0.4), Surf.p("plank_weathered"), Vector3(-0.9, 0.06, hz + 0.6))
	# inside: a fire pit, straw bed, bucket, bench
	for k in range(8):
		var a := TAU * float(k) / 8.0
		Prims.sph(root, 0.1, Surf.p("rubble_dark"), Vector3(cos(a) * 0.35, 0.1, sin(a) * 0.35 - 0.3), Vector3(1, 0.7, 1))
	Prims.sph(root, 0.14, Surf.color(Color(1.0, 0.5, 0.15), 0.4, 0.0, 2.4), Vector3(0, 0.2, -0.3), Vector3(1, 1.5, 1))
	Prims.campfire(root, Vector3(0, 0.2, -0.3), 0.13, 0.7, 5.0).name = "PitFire"
	Furnish.bed(root, Vector3(-size.x * 0.5 + 0.8, 0, -hz + 1.2), 0.0, Color(0.4, 0.33, 0.25), Vector2(0.8, 1.7), true)
	Furnish.bench(root, Vector3(size.x * 0.5 - 0.6, 0, -hz + 1.0), 90.0, 1.2)
	Prims.cyl(root, 0.16, 0.12, 0.25, Surf.p("plank_weathered"), Vector3(1.0, 0.125, 0.8), Vector3.ZERO, 10)
	return root


static func _thatched(d: Node3D, pos: Vector3, yaw: float, size: Vector3) -> Node3D:
	var o := {
		"wall": Surf.p("plaster_white"), "frame": true, "braces": false, "frame_mat": Surf.p("oak"),
		"plinth": Surf.p("rubble"), "plinth_h": 0.35,
		"door": {"w": 1.1, "h": 1.95, "frame": "timber"},
		"windows": [{"side": "front", "off": -size.x * 0.28, "y": 1.5, "w": 0.7, "h": 0.7, "shutters": true},
				{"side": "front", "off": size.x * 0.28, "y": 1.5, "w": 0.7, "h": 0.7, "shutters": true},
				{"side": "left", "off": 0.0, "y": 1.5, "w": 0.6, "h": 0.7, "shutters": true}],
		"roof": {"kind": "gable", "mat": Surf.p("thatch"), "overhang": 0.65, "height": 2.0, "drop": 0.45, "ridge": "x", "roll": true, "barge": false},
		"chimney": {"x": size.x * 0.32, "z": 0.0, "w": 0.7, "mat": Surf.p("rubble"), "rise": 0.7},
		"floor": Surf.p("floor_plank"), "light": 0.45, "shutter_mat": Surf.p("plank_warm"),
	}
	var root: Node3D = d.house(pos, yaw, size, o, "", "")
	root.name = "Cottage_1"
	var hz := size.z * 0.5
	# a cabbage patch behind a low fence, a beehive, flowers under the windows
	for r in range(2):
		for k in range(4):
			Furnish.cabbage(root, Vector3(-1.2 + k * 0.7, 0.02, hz + 1.6 + r * 0.5), Color(0.3, 0.5, 0.25))
	Prims.box(root, Vector3(3.2, 0.04, 1.4), Surf.p("earth_floor"), Vector3(0, 0.03, hz + 1.9))
	for sx in [-1.0, 1.0]:
		Prims.box(root, Vector3(0.06, 0.6, 0.06), Surf.p("oak"), Vector3(sx * 1.7, 0.3, hz + 1.2))
	Prims.box(root, Vector3(3.4, 0.05, 0.05), Surf.p("oak"), Vector3(0, 0.5, hz + 1.2))
	Furnish.beehive(root, Vector3(size.x * 0.5 + 0.7, 0, 0.5))
	for sx in [-1.0, 1.0]:
		Prims.box(root, Vector3(0.7, 0.14, 0.2), Surf.p("plank_warm"), Vector3(sx * size.x * 0.28, 0.9, hz + 0.12))
		for k in range(3):
			var fcolor := Color.from_hsv(0.0 + 0.2 * k + (0.1 if sx > 0 else 0.0), 0.6, 0.85)
			Prims.flower(root, Vector3(sx * size.x * 0.28 - 0.2 + k * 0.2, 0.9, hz + 0.12), fcolor, 0.045, 0.12)
	Furnish.rain_barrel(root, Vector3(-size.x * 0.5 + 0.3, 0, hz + 0.3))
	# inside
	Furnish.hearth(root, Vector3(size.x * 0.5 - 0.65, 0, 0.0), -90.0, size.y - 0.35, 1.3, Surf.p("rubble"), 0.7)
	Furnish.bed(root, Vector3(-size.x * 0.5 + 0.8, 0, -hz + 1.2), 0.0, Color(0.4, 0.3, 0.45))
	Furnish.table(root, Vector3(0.0, 0, -0.4), 0.0, Vector2(1.2, 0.8), 0.8)
	Furnish.stool(root, Vector3(-0.8, 0, -0.4))
	Furnish.stool(root, Vector3(0.8, 0, -0.4))
	Furnish.shelf(root, Vector3(0.0, 0, -hz + 0.45), 0.0, 1.6, 2, "pots")
	Furnish.rug(root, Vector3(0.0, 0, 0.5), 0.0, Vector2(1.6, 1.2), Color(0.45, 0.25, 0.18))
	Prims.cyl(root, 0.02, 0.02, 0.5, Surf.p("oak"), Vector3(-1.4, 0.4, 0.9), Vector3.ZERO, 6)   # a spinning wheel
	Prims.torus(root, 0.19, 0.22, Surf.p("oak"), Vector3(-1.4, 0.55, 0.9), Vector3(0, 0, 90))
	return root


static func _cruck(d: Node3D, pos: Vector3, yaw: float, size: Vector3) -> Node3D:
	var rh := 2.1
	var o := {
		"wall": Surf.p("plaster_ochre"), "plinth": Surf.p("rubble"), "plinth_h": 0.3,
		"door": {"w": 1.15, "h": 1.95, "frame": "timber"},
		"windows": [{"side": "front", "off": -size.x * 0.28, "y": 1.5, "w": 0.6, "h": 0.7, "shutters": true},
				{"side": "front", "off": size.x * 0.28, "y": 1.5, "w": 0.6, "h": 0.7, "shutters": true}],
		"roof": {"kind": "gable", "mat": Surf.p("thatch_old"), "overhang": 0.55, "height": rh, "drop": 0.3, "ridge": "x", "roll": false, "barge": false},
		"chimney": {"x": -size.x * 0.3, "z": 0.0, "w": 0.65, "mat": Surf.p("plaster_grey"), "rise": 0.6},
		"floor": Surf.p("earth_floor"), "light": 0.45, "shutter_mat": Surf.p("plank_dark"),
	}
	var root: Node3D = d.house(pos, yaw, size, o, "", "")
	root.name = "Cottage_2"
	var hx := size.x * 0.5
	var hz := size.z * 0.5
	# the great curved cruck blades, visible on both gable ends
	var oak := Surf.p("oak")
	var peak := size.y + rh - 0.1
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var run := hz * 0.92
			var len := sqrt(run * run + peak * peak)
			var ang := rad_to_deg(atan2(run, peak))
			Prims.box(root, Vector3(0.16, len, 0.16), oak, Vector3(sx * (hx + 0.62), peak * 0.5, sz * run * 0.5), Vector3(-sz * ang, 0, 0))
		Prims.box(root, Vector3(0.14, 0.14, hz * 1.1), oak, Vector3(sx * (hx + 0.62), size.y + 0.5, 0))
	# woodpile, a chicken coop, a drying line, a barrel
	Furnish.woodpile(root, Vector3(-hx - 0.7, 0, 0.3), 90.0, 1.6, 3)
	Furnish.coop(root, Vector3(hx + 1.0, 0, hz + 1.0), -30.0)
	Furnish.drying_line(root, Vector3(-1.5, 0, hz + 1.8), Vector3(1.5, 0, hz + 1.9), [Color(0.8, 0.78, 0.7), Color(0.45, 0.3, 0.2), Color(0.7, 0.7, 0.6)])
	Furnish.barrel(root, Vector3(hx - 0.4, 0, hz + 0.4), 0.8, 0.3)
	# inside
	Furnish.hearth(root, Vector3(-hx + 0.65, 0, 0.0), 90.0, size.y - 0.35, 1.2, Surf.p("plaster_grey"), 0.6)
	Furnish.bed(root, Vector3(hx - 0.7, 0, -hz + 1.3), 0.0, Color(0.5, 0.3, 0.2), Vector2(0.8, 1.8))
	Furnish.table(root, Vector3(0.3, 0, 0.0), 0.0, Vector2(1.4, 0.8), 0.8)
	Furnish.bench(root, Vector3(1.05, 0, 0.7), 0.0, 1.0)
	Furnish.chest(root, Vector3(-0.8, 0, -hz + 0.45), 0.0, Vector3(0.9, 0.5, 0.5))
	Furnish.cauldron(root, Vector3(-hx + 1.4, 0, 0.1), 0.8)
	return root


static func _stone_cottage(d: Node3D, pos: Vector3, yaw: float, size: Vector3) -> Node3D:
	var o := {
		"wall": Surf.p("rubble_warm"),
		"door": {"w": 1.1, "h": 2.0, "arch": "round", "arch_h": 0.55, "frame": "stone", "frame_mat": Surf.p("ashlar_pale"), "pad": 0.1},
		"windows": [{"side": "front", "off": -size.x * 0.3, "y": 1.5, "w": 0.7, "h": 0.8, "shutters": true, "trim": Surf.p("ashlar_pale")},
				{"side": "front", "off": size.x * 0.3, "y": 1.5, "w": 0.7, "h": 0.8, "shutters": true, "trim": Surf.p("ashlar_pale")},
				{"side": "right", "off": 0.0, "y": 1.5, "w": 0.6, "h": 0.7, "trim": Surf.p("ashlar_pale")}],
		"roof": {"kind": "gable", "mat": Surf.p("stone_roof"), "overhang": 0.35, "pitch": 0.45, "ridge": "x", "barge_mat": Surf.p("ashlar_pale")},
		"chimney": {"x": size.x * 0.38, "z": 0.0, "w": 0.8, "mat": Surf.p("ashlar_pale"), "rise": 1.1, "pots": 2},
		"floor": Surf.p("flagstone"), "light": 0.45, "shutter_mat": Surf.p("plank_warm"), "trim_mat": Surf.p("ashlar_pale"),
	}
	var root: Node3D = d.house(pos, yaw, size, o, "", "")
	root.name = "Cottage_3"
	var hx := size.x * 0.5
	var hz := size.z * 0.5
	# a little gabled porch, flower boxes, a bench by the door
	for sx in [-1.0, 1.0]:
		Prims.box(root, Vector3(0.12, 2.3, 0.12), Surf.p("oak"), Vector3(sx * 0.95, 1.15, hz + 0.9), Vector3.ZERO, false, true)
	Prims.prism(root, Vector3(2.2, 0.7, 1.3), Surf.p("stone_roof"), Vector3(0, 2.65, hz + 0.6), Vector3(0, 0, 0), true)
	Prims.box(root, Vector3(2.2, 0.12, 0.12), Surf.p("oak"), Vector3(0, 2.3, hz + 0.9))
	for sx in [-1.0, 1.0]:
		Prims.box(root, Vector3(0.85, 0.16, 0.22), Surf.p("plank_warm"), Vector3(sx * size.x * 0.3, 0.95, hz + 0.14))
		for k in range(4):
			var fcolor2 := Color.from_hsv(0.95 if sx < 0 else 0.13, 0.7, 0.9)
			Prims.flower(root, Vector3(sx * size.x * 0.3 - 0.3 + k * 0.2, 0.95, hz + 0.14), fcolor2, 0.05, 0.14)
	Furnish.bench(root, Vector3(1.6, 0, hz + 0.5), 0.0, 1.0)
	Furnish.woodpile(root, Vector3(hx + 0.5, 0, 0.0), 90.0, 1.4, 2)
	# inside
	Furnish.hearth(root, Vector3(hx - 0.65, 0, 0.0), -90.0, size.y - 0.35, 1.3, Surf.p("ashlar_pale"), 0.7)
	Furnish.bed(root, Vector3(-hx + 0.8, 0, -hz + 1.2), 0.0, Color(0.25, 0.4, 0.3))
	# Table/chairs/rug shifted 0.3m toward the back wall (was centered at
	# z=0.1): the front chair's new collider (added for walk-through-furniture
	# fixes) could otherwise poke into the door-clearance test's approach
	# corridor for this cottage's smaller randomized depths.
	Furnish.table(root, Vector3(-0.2, 0, -0.2), 0.0, Vector2(1.3, 0.8), 0.8)
	Furnish.chair(root, Vector3(-0.2, 0, 0.4), 180.0)
	Furnish.chair(root, Vector3(-0.2, 0, -0.8), 0.0)
	var cup := Prims.box(root, Vector3(0.9, 1.7, 0.4), Surf.p("oak_light"), Vector3(0.8, 0.85, -hz + 0.4), Vector3.ZERO, false, true)
	cup.name = "Cupboard"
	for sx in [-0.22, 0.22]:
		Prims.box(root, Vector3(0.4, 1.4, 0.03), Surf.p("oak"), Vector3(0.8 + sx, 0.85, -hz + 0.62))
	Furnish.rug(root, Vector3(-0.2, 0, -0.2), 0.0, Vector2(1.8, 1.4), Color(0.25, 0.3, 0.4))
	return root


static func _plague_house(d: Node3D, pos: Vector3, yaw: float, size: Vector3, cross: bool) -> Node3D:
	var o := {
		"wall": Surf.p("plaster_grey"), "plinth": Surf.p("rubble_dark"), "plinth_h": 0.3, "cross": cross,
		"door": {"w": 1.1, "h": 1.95, "frame": "timber", "leaf_mat": Surf.p("plank_dark")},
		"windows": [{"side": "front", "off": -size.x * 0.3, "y": 1.5, "w": 0.7, "h": 0.8, "sill": false},
				{"side": "front", "off": size.x * 0.3, "y": 1.5, "w": 0.7, "h": 0.8, "sill": false},
				{"side": "left", "off": 0.0, "y": 1.5, "w": 0.6, "h": 0.7, "sill": false}],
		"roof": {"kind": "gable", "mat": Surf.p("tile_orange"), "overhang": 0.4, "pitch": 0.4, "ridge": "x"},
		"chimney": {"x": -size.x * 0.3, "z": 0.0, "w": 0.7, "mat": Surf.p("rubble_dark"), "rise": 0.6},
		"floor": Surf.p("floor_plank"), "light": 0.35,
	}
	var root: Node3D = d.house(pos, yaw, size, o, "", "")
	root.name = "Cottage_4"
	var hx := size.x * 0.5
	var hz := size.z * 0.5
	# windows nailed shut with boards, a second cross on the side wall, a bundle of rue on the step
	_boarded_window(root, size, -size.x * 0.3, 1.5)
	_boarded_window(root, size, size.x * 0.3, 1.5)
	var mat := Surf.color(Color(0.55, 0.05, 0.05), 0.6)
	# Both planks only roll about their own long axis (ang), so without a
	# per-plank nudge along the wall normal they'd sit at the exact same
	# depth and Z-fight where the X crosses (same issue as the front door's
	# plague cross in architecture.gd).
	for ang in [45.0, -45.0]:
		var dx := 0.006 if ang > 0.0 else -0.006
		Prims.box(root, Vector3(0.07, 0.85, 0.03), mat, Vector3(hx + 0.03 + dx, 1.4, 0.0), Vector3(0, 90, ang))
	Prims.box(root, Vector3(1.4, 0.05, 0.4), Surf.p("plank_weathered"), Vector3(0.0, 0.06, hz + 0.6))
	Furnish.hanging_herbs(root, Vector3(0.9, 2.0, hz + 0.12), 3, 0.1, 51)
	# inside: Agnes lies on her pallet (that comes with the villager); a cold hearth and a few things
	Furnish.hearth(root, Vector3(-hx + 0.65, 0, 0.3), 90.0, size.y - 0.35, 1.2, Surf.p("rubble_dark"), 0.1)
	Furnish.stool(root, Vector3(1.1, 0, -0.5))
	Furnish.chest(root, Vector3(hx - 0.55, 0, -hz + 0.5), 0.0, Vector3(0.8, 0.5, 0.5))
	Prims.cyl(root, 0.07, 0.06, 0.28, Surf.color(Color(0.5, 0.35, 0.22), 0.8), Vector3(1.1, 0.55, -0.5), Vector3.ZERO, 8)
	Furnish.candle(root, Vector3(hx - 0.55, 0.53, -hz + 0.5), 0.14)
	Furnish.barrel(root, Vector3(hx - 0.45, 0, hz - 0.5), 0.8, 0.28)
	# a second straw pallet for whoever nurses the sick
	Furnish.bed(root, Vector3(0.45, 0, -hz + 1.25), 0.0, Color(0.4, 0.38, 0.34), Vector2(0.8, 1.7), true)
	return root


static func _townhouse(d: Node3D, pos: Vector3, yaw: float, size: Vector3) -> Node3D:
	size = Vector3(size.x + 0.5, 4.4, size.z)
	var o := {
		"wall": Surf.p("plaster_cream"), "frame": true, "braces": true, "frame_mat": Surf.p("oak"),
		"jetty": 0.35, "plinth": Surf.p("rubble_warm"), "plinth_h": 0.4,
		"door": {"w": 1.15, "h": 2.05, "frame": "timber"},
		"windows": [{"side": "front", "off": -size.x * 0.3, "y": 1.5, "w": 0.7, "h": 0.8, "shutters": true},
				{"side": "front", "off": size.x * 0.3, "y": 1.5, "w": 0.7, "h": 0.8, "shutters": true},
				{"side": "left", "off": 0.0, "y": 1.5, "w": 0.6, "h": 0.8, "shutters": true}],
		"roof": {"kind": "gable", "mat": Surf.p("tile_red"), "overhang": 0.5, "pitch": 0.42, "ridge": "x"},
		"chimney": {"x": size.x * 0.32, "z": 0.0, "w": 0.8, "mat": Surf.p("brick_red"), "rise": 1.0, "pots": 2},
		"floor": Surf.p("floor_plank"), "light": 0.5, "shutter_mat": Surf.p("plank_dark"),
	}
	var root: Node3D = d.house(pos, yaw, size, o, "", "")
	root.name = "Cottage_5"
	var hx := size.x * 0.5
	var hz := size.z * 0.5
	Furnish.barrel(root, Vector3(-hx + 0.4, 0, hz + 0.5))
	Furnish.sack(root, Vector3(hx - 0.4, 0, hz + 0.6), Color(0.75, 0.68, 0.5))
	Furnish.bench(root, Vector3(1.7, 0, hz + 0.7), 0.0, 1.2)
	# inside: a ground-floor room, hearth and a ladder-stair up
	Furnish.hearth(root, Vector3(hx - 0.65, 0, 0.0), -90.0, 3.9, 1.4, Surf.p("brick_red"), 0.8)
	# Table/chairs/rug shifted 0.35m toward the back wall (was centered at
	# z=0.0), for the same door-clearance reason as the stone cottage above.
	Furnish.table(root, Vector3(-0.3, 0, -0.35), 0.0, Vector2(1.4, 0.85), 0.8)
	Furnish.chair(root, Vector3(-0.3, 0, 0.4), 180.0)
	Furnish.chair(root, Vector3(-0.3, 0, -1.1), 0.0)
	Furnish.bed(root, Vector3(-hx + 0.8, 0, -hz + 1.2), 0.0, Color(0.55, 0.2, 0.2))
	Furnish.chest(root, Vector3(0.5, 0, -hz + 0.45), 0.0, Vector3(0.9, 0.5, 0.5))
	Furnish.shelf(root, Vector3(hx - 0.95, 0, -hz + 0.45), 0.0, 1.2, 3, "jars")
	Furnish.rug(root, Vector3(-0.3, 0, -0.15), 0.0, Vector2(2.0, 1.4), Color(0.2, 0.3, 0.4))
	return root


static func _shack(d: Node3D, pos: Vector3, yaw: float, size: Vector3) -> Node3D:
	size = Vector3(size.x, 2.7, size.z)
	var o := {
		"wall": Surf.p("plank_weathered"), "plinth_h": 0.0,
		"door": {"w": 0.95, "h": 1.95, "frame": "timber", "leaf_mat": Surf.p("plank_dark")},
		"windows": [{"side": "front", "off": size.x * 0.3, "y": 1.5, "w": 0.45, "h": 0.5, "shutters": true, "sill": false}],
		"roof": {"kind": "lean", "mat": Surf.p("shingle"), "overhang": 0.4, "height": 0.9, "lean_dir": "front"},
		"floor": Surf.p("earth_floor"), "beams": true, "light": 0.35, "shutter_mat": Surf.p("plank_dark"),
		"inner": Surf.p("plank_weathered"),
	}
	var root: Node3D = d.house(pos, yaw, size, o, "", "")
	root.name = "Cottage_6"
	var hx := size.x * 0.5
	var hz := size.z * 0.5
	Prims.cyl(root, 0.08, 0.08, 0.9, Surf.iron(), Vector3(-hx + 0.8, size.y + 0.9, hz - 1.0), Vector3.ZERO, 8, true)   # stovepipe
	# an open woodshed built against the side wall, a chopping block and an axe
	var shed := Node3D.new()
	shed.position = Vector3(hx + 0.2, 0, 0.0)
	root.add_child(shed)
	Prims.box(shed, Vector3(1.8, 0.08, hz * 2.0), Surf.p("shingle"), Vector3(0.9, 2.1, 0), Vector3(0, 0, -14), true)
	for sz in [-1.0, 1.0]:
		Prims.box(shed, Vector3(0.1, 2.0, 0.1), Surf.p("oak"), Vector3(1.7, 1.0, sz * (hz - 0.2)), Vector3.ZERO, false, true)
	Furnish.woodpile(shed, Vector3(0.9, 0, 0.0), 90.0, hz * 1.5, 4)
	Prims.cyl(root, 0.22, 0.24, 0.45, Surf.p("oak_light"), Vector3(-1.0, 0.225, hz + 1.0), Vector3.ZERO, 10, false, true)
	Prims.box(root, Vector3(0.05, 0.6, 0.05), Surf.p("oak_light"), Vector3(-1.0, 0.7, hz + 1.0), Vector3(15, 0, 40))
	Prims.box(root, Vector3(0.18, 0.12, 0.04), Surf.iron(), Vector3(-0.9, 0.95, hz + 0.95), Vector3(15, 0, 40))
	Furnish.barrel(root, Vector3(-hx + 0.4, 0, hz + 0.4), 0.8, 0.3)
	Furnish.crate(root, Vector3(0.9, 0, hz + 0.5), Vector3(0.5, 0.4, 0.5))
	# inside
	Furnish.bed(root, Vector3(-hx + 0.8, 0, -hz + 1.1), 0.0, Color(0.35, 0.3, 0.25), Vector2(0.8, 1.7))
	Furnish.table(root, Vector3(hx - 0.8, 0, -hz + 0.7), 90.0, Vector2(1.0, 0.7), 0.78)
	Furnish.stool(root, Vector3(hx - 1.5, 0, -hz + 0.7))
	Furnish.barrel(root, Vector3(hx - 0.4, 0, hz - 0.5), 0.8, 0.28)
	Prims.box(root, Vector3(0.7, 0.8, 0.5), Surf.iron(), Vector3(-hx + 0.8, 0.4, hz - 1.0), Vector3.ZERO, false, true)
	Prims.flame(root, Vector3(-hx + 0.8, 0.6, hz - 0.75), 0.45, 3.5, 0.03).name = "StoveGlow"
	return root
