extends RefCounted
## The buildings the mystery happens in -- church, gravedigger's shed,
## herbalist's hut, bakery, apothecary, library, tavern and manor -- each
## given its own construction, silhouette and furnishings. Footprints and
## doorways are fixed (NPCs and clues are placed inside them in
## Village.tscn); everything else is free to vary.
##
## Each builder takes the VillageDecor node `d` and uses d.house() to build
## the shell and its signs, then adds exterior and interior detail in the
## building's own local frame (+Z = the door side).

const Surf := preload("res://scripts/world/surf.gd")
const Prims := preload("res://scripts/world/prims.gd")
const Furnish := preload("res://scripts/world/furnish.gd")
const Arch := preload("res://scripts/world/architecture.gd")


# ---------------------------------------------------------------------
# shared bits
# ---------------------------------------------------------------------

static func _crow(parent: Node3D, pos: Vector3, yaw: float = 0.0) -> void:
	var h := Node3D.new()
	h.position = pos
	h.rotation_degrees = Vector3(0, yaw, 0)
	parent.add_child(h)
	var m := Surf.color(Color(0.05, 0.05, 0.06), 0.7)
	Prims.sph(h, 0.1, m, Vector3(0, 0.12, 0), Vector3(0.9, 0.9, 1.5))
	Prims.sph(h, 0.06, m, Vector3(0, 0.22, 0.14))
	Prims.cyl(h, 0.0, 0.025, 0.1, Surf.color(Color(0.3, 0.25, 0.2)), Vector3(0, 0.21, 0.23), Vector3(90, 0, 0), 5)
	Prims.box(h, Vector3(0.08, 0.02, 0.2), m, Vector3(0, 0.14, -0.2), Vector3(15, 0, 0))


static func _arch_frame(parent: Node3D, w: float, rect_h: float, arch_h: float, mat: Material,
		pos: Vector3, thick: float = 0.3, depth: float = 0.3) -> void:
	for sx in [-1.0, 1.0]:
		Prims.box(parent, Vector3(thick, rect_h, depth), mat, pos + Vector3(sx * (w * 0.5 + thick * 0.5), rect_h * 0.5, 0), Vector3.ZERO, true)
		var len := sqrt(pow(w * 0.5 + thick * 0.5, 2.0) + arch_h * arch_h)
		var ang := rad_to_deg(atan2(w * 0.5 + thick * 0.5, arch_h))
		Prims.box(parent, Vector3(thick, len, depth), mat, pos + Vector3(sx * (w * 0.25 + thick * 0.25), rect_h + arch_h * 0.5, 0), Vector3(0, 0, sx * ang), true)


static func _crenellate(parent: Node3D, center: Vector3, size: Vector2, mat: Material, merlon: float = 0.5) -> void:
	var hx := size.x * 0.5
	var hz := size.y * 0.5
	var n_x := int(size.x / (merlon * 2.0))
	var n_z := int(size.y / (merlon * 2.0))
	for i in range(n_x):
		var x := -hx + merlon * 0.5 + (size.x - merlon) * float(i) / float(maxi(n_x - 1, 1))
		for sz in [-1.0, 1.0]:
			Prims.box(parent, Vector3(merlon, 0.55, 0.3), mat, center + Vector3(x, 0.0, sz * (hz - 0.15)), Vector3.ZERO, true)
	for j in range(n_z):
		var z := -hz + merlon * 0.5 + (size.y - merlon) * float(j) / float(maxi(n_z - 1, 1))
		for sx in [-1.0, 1.0]:
			Prims.box(parent, Vector3(0.3, 0.55, merlon), mat, center + Vector3(sx * (hx - 0.15), 0.0, z), Vector3.ZERO, true)


# ---------------------------------------------------------------------
# Church
# ---------------------------------------------------------------------

static func church(d: Node3D) -> Node3D:
	var size := Vector3(10, 7, 16)
	var hx := 5.0
	var hz := 8.0
	var ashlar := Surf.p("ashlar_pale")
	var glass := [Color(0.12, 0.25, 0.7), Color(0.7, 0.12, 0.12), Color(0.9, 0.62, 0.15), Color(0.15, 0.55, 0.3), Color(0.55, 0.2, 0.6)]

	var windows: Array = []
	var gi := 0
	for side in ["left", "right"]:
		for z in [4.0, 0.0, -4.0]:
			windows.append({"side": side, "off": z, "y": 3.7, "w": 0.9, "h": 3.3, "arch": "pointed", "arch_h": 1.1,
					"sill": false, "glass": glass[gi % 5], "glass_emit": 0.5, "trim": ashlar})
			gi += 1
	windows.append({"side": "front", "off": -3.2, "y": 3.4, "w": 0.8, "h": 2.8, "arch": "pointed", "arch_h": 0.9,
			"sill": false, "glass": glass[2], "glass_emit": 0.5, "trim": ashlar})
	for bx in [-3.9, 3.9]:
		windows.append({"side": "back", "off": bx, "y": 3.7, "w": 0.9, "h": 3.3, "arch": "pointed", "arch_h": 1.1,
				"sill": false, "glass": glass[gi % 5], "glass_emit": 0.5, "trim": ashlar})
		gi += 1

	# rose window: a circular hole cut above the door
	var rose := CSGCylinder3D.new()
	rose.material = Surf.p("rubble")
	rose.operation = CSGShape3D.OPERATION_SUBTRACTION
	rose.radius = 0.95
	rose.height = Arch.T + 0.8
	rose.sides = 20
	rose.rotation_degrees = Vector3(90, 0, 0)
	rose.position = Vector3(0, 5.5 - 3.5, hz - Arch.T * 0.5)

	var o := {
		"wall": Surf.p("rubble"), "plinth": Surf.p("ashlar_grey"), "plinth_h": 0.7,
		"door": {"w": 1.9, "h": 3.5, "arch": "pointed", "arch_h": 1.3, "frame": "stone", "frame_mat": ashlar,
				"leaf_mat": Surf.p("plank_dark"), "pad": 0.3},
		"windows": windows, "carve": [rose],
		"plain_openings": [{"side": "back", "off": 0.0, "y0": -0.1, "w": 3.6, "h": 5.0, "arch": "pointed", "arch_h": 1.9}],
		"roof": {"kind": "gable", "mat": Surf.p("slate"), "overhang": 0.45, "height": 4.8, "ridge": "z",
				"ridge_mat": ashlar, "barge_mat": ashlar, "roll": false},
		"floor": Surf.p("flagstone"), "beam_mat": Surf.p("oak"), "light": 0.45,
		"trim_mat": ashlar, "chimney": false, "inner": Surf.p("plaster_white"),
	}
	var root: Node3D = d.house(Vector3(2, 0, -32), 0.0, size, o, "", "Church")
	root.name = "Church"

	# --- buttresses (stepped, with sloped caps) and gargoyles ---------------
	for sx in [-1.0, 1.0]:
		for z in [6.0, 2.0, -2.0, -6.0]:
			Prims.box(root, Vector3(0.9, 3.4, 0.8), ashlar, Vector3(sx * (hx + 0.45), 1.7, z), Vector3.ZERO, true, true)
			Prims.box(root, Vector3(0.62, 2.0, 0.62), ashlar, Vector3(sx * (hx + 0.31), 4.3, z), Vector3.ZERO, true)
			# Box top sits at 4.3+1.0=5.3. A 90-degree Y rotation only swaps
			# the prism's X/Z, so its flat (non-ridge) face is still a full
			# 0.62x0.62 rectangle at local y=-0.25 -- at y=5.55 that lands
			# exactly on 5.3, flush with the box top (a Z-fight). Sunk 2cm,
			# same fix as low_roof()/campanile() in messina_buildings.gd.
			var cap := Prims.prism(root, Vector3(0.62, 0.5, 0.62), ashlar, Vector3(sx * (hx + 0.31), 5.53, z), Vector3(0, 90, 0), true)
			cap.name = "ButtressCap"
		for z in [4.0, 0.0, -4.0]:
			Prims.cyl(root, 0.0, 0.13, 0.55, ashlar, Vector3(sx * (hx + 0.3), 6.2, z), Vector3(0, 0, -sx * 90.0), 8, true)
	# stone string course round the outside of the nave
	for sz in [-1.0, 1.0]:
		Prims.box(root, Vector3(size.x + 0.3, 0.2, 0.14), ashlar, Vector3(0, 6.4, sz * (hz + 0.05)), Vector3.ZERO, true)
	for sx in [-1.0, 1.0]:
		Prims.box(root, Vector3(0.14, 0.2, size.z + 0.3), ashlar, Vector3(sx * (hx + 0.05), 6.4, 0), Vector3.ZERO, true)

	# --- portal: stepped orders, hood mould and a rose window ---------------
	for k in range(2):
		var wd := 1.9 + 0.55 * float(k + 1)
		_arch_frame(root, wd - 0.25, 2.2, 1.45 + 0.1 * k, ashlar, Vector3(0, 0, hz + 0.05 + 0.04 * k), 0.22, 0.2)
	# rose window tracery
	var rw := Node3D.new()
	rw.position = Vector3(0, 5.5, hz + 0.02)
	root.add_child(rw)
	Prims.torus(rw, 0.9, 1.1, ashlar, Vector3.ZERO, Vector3(90, 0, 0), true)
	for k in range(8):
		Prims.box(rw, Vector3(0.07, 1.8, 0.1), ashlar, Vector3.ZERO, Vector3(0, 0, k * 22.5))
	Prims.cyl(rw, 0.14, 0.14, 0.14, ashlar, Vector3(0, 0, 0.0), Vector3(90, 0, 0), 10)
	var rose_glass := Surf.color(Color(0.55, 0.2, 0.55), 0.2, 0.0, 0.55)
	Prims.cyl(rw, 0.92, 0.92, 0.03, rose_glass, Vector3(0, 0, -0.1), Vector3(90, 0, 0), 20)
	# a gable cross on the front and back apex -- the upright and the
	# crossbar share the same z-thickness (0.14), so without a small
	# forward nudge the crossbar's front face would sit exactly flush
	# with the upright's and Z-fight.
	for gz in [hz + 0.2, -hz - 0.2]:
		var cross_dz := 0.012 if gz > 0.0 else -0.012
		Prims.box(root, Vector3(0.14, 1.0, 0.14), ashlar, Vector3(0, 12.4, gz), Vector3.ZERO, true)
		Prims.box(root, Vector3(0.6, 0.14, 0.14), ashlar, Vector3(0, 12.6, gz + cross_dz), Vector3.ZERO, true)

	# --- bell tower, set at the front-right corner --------------------------
	var tower := CSGBox3D.new()
	tower.name = "Tower"
	tower.size = Vector3(3.2, 11.0, 3.2)
	tower.position = Vector3(3.8, 5.5, 8.8)
	tower.use_collision = true
	tower.material = Surf.p("rubble")
	root.add_child(tower)
	var belfry_a := CSGBox3D.new()
	belfry_a.material = tower.material
	belfry_a.operation = CSGShape3D.OPERATION_SUBTRACTION
	belfry_a.size = Vector3(3.6, 1.7, 0.9)
	belfry_a.position = Vector3(0, 4.1, 0)
	tower.add_child(belfry_a)
	var belfry_b := CSGBox3D.new()
	belfry_b.material = tower.material
	belfry_b.operation = CSGShape3D.OPERATION_SUBTRACTION
	belfry_b.size = Vector3(0.9, 1.7, 3.6)
	belfry_b.position = Vector3(0, 4.1, 0)
	tower.add_child(belfry_b)
	var tc := Vector3(3.8, 0, 8.8)
	for sx in [-1.0, 1.0]:      # corner quoins
		for sz in [-1.0, 1.0]:
			Prims.box(root, Vector3(0.42, 11.0, 0.42), ashlar, tc + Vector3(sx * 1.6, 5.5, sz * 1.6), Vector3.ZERO, true)
	for y in [3.6, 7.6]:        # string courses
		Prims.box(root, Vector3(3.5, 0.16, 3.5), ashlar, tc + Vector3(0, y, 0), Vector3.ZERO, true)
	# narrow window slits and a little pointed window per face
	for k in range(4):
		var holder := Node3D.new()
		holder.position = tc + Vector3(0, 0, 0)
		holder.rotation_degrees = Vector3(0, k * 90.0, 0)
		root.add_child(holder)
		for y in [2.2, 5.6]:
			Prims.box(holder, Vector3(0.14, 0.9, 0.06), Surf.color(Color(0.03, 0.03, 0.04)), Vector3(0, y, 1.62))
		Prims.box(holder, Vector3(0.55, 1.1, 0.05), Surf.color(Color(0.03, 0.03, 0.04)), Vector3(0, 8.6, 1.62))
		Prims.prism(holder, Vector3(0.55, 0.35, 0.05), Surf.color(Color(0.03, 0.03, 0.04)), Vector3(0, 9.33, 1.62))
	# bell and louvre hints in the open belfry
	Prims.cyl(root, 0.18, 0.45, 0.8, Surf.color(Color(0.62, 0.45, 0.2), 0.4, 0.8), tc + Vector3(0, 9.4, 0), Vector3.ZERO, 12)
	Prims.box(root, Vector3(0.08, 0.1, 1.6), Surf.p("oak"), tc + Vector3(0, 9.95, 0))
	# parapet, pinnacles, spire, weathercock
	Prims.box(root, Vector3(3.5, 0.3, 3.5), ashlar, tc + Vector3(0, 11.1, 0), Vector3.ZERO, true)
	_crenellate(root, tc + Vector3(0, 11.5, 0), Vector2(3.4, 3.4), ashlar)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			Prims.cyl(root, 0.0, 0.2, 0.7, ashlar, tc + Vector3(sx * 1.65, 12.1, sz * 1.65), Vector3.ZERO, 6, true)
	var spire := Prims.cyl(root, 0.0, 1.7, 5.4, Surf.p("slate_dark"), tc + Vector3(0, 14.0, 0), Vector3(0, 22.5, 0), 8, true)
	spire.name = "Spire"
	Prims.box(root, Vector3(0.06, 1.2, 0.06), Surf.iron(), tc + Vector3(0, 17.2, 0))
	Prims.box(root, Vector3(0.7, 0.06, 0.06), Surf.iron(), tc + Vector3(0, 17.5, 0))
	Prims.sph(root, 0.1, Surf.iron(), tc + Vector3(0, 17.8, 0), Vector3(1, 1.4, 1))

	# --- the apse behind the altar: a half-ring of stone ---------------------
	var apse := CSGCylinder3D.new()
	apse.name = "Apse"
	apse.radius = 2.7
	apse.height = 5.4
	apse.sides = 10
	apse.position = Vector3(0, 2.7, -7.9)
	apse.use_collision = true
	apse.material = Surf.p("rubble")
	root.add_child(apse)
	var inner := CSGCylinder3D.new()
	inner.material = Surf.p("plaster_white")
	inner.operation = CSGShape3D.OPERATION_SUBTRACTION
	inner.radius = 2.2
	inner.height = 5.4
	inner.sides = 10
	inner.position = Vector3(0, 0.08, 0)
	apse.add_child(inner)
	var cutaway := CSGBox3D.new()
	cutaway.material = Surf.p("rubble")
	cutaway.operation = CSGShape3D.OPERATION_SUBTRACTION
	cutaway.size = Vector3(7.0, 6.0, 3.0)
	cutaway.position = Vector3(0, 0, 1.5)
	apse.add_child(cutaway)
	for k in range(3):
		var phi := deg_to_rad(-52.0 + 52.0 * k)
		var slit := CSGBox3D.new()
		slit.material = Surf.p("rubble")
		slit.operation = CSGShape3D.OPERATION_SUBTRACTION
		slit.size = Vector3(0.7, 2.7, 1.4)
		slit.position = Vector3(sin(phi) * 2.45, 0.35, -cos(phi) * 2.45)
		slit.rotation_degrees = Vector3(0, 180.0 - rad_to_deg(phi), 0)
		apse.add_child(slit)
		var g := Prims.box(root, Vector3(0.7, 2.7, 0.03), Surf.color(glass[(k + 1) % 5], 0.2, 0.0, 0.55),
				Vector3(sin(phi) * 2.45, 3.05, -7.9 - cos(phi) * 2.45), Vector3(0, 180.0 - rad_to_deg(phi), 0))
		g.name = "ApseGlass"
	Prims.cyl(root, 0.0, 3.1, 2.4, Surf.p("slate"), Vector3(0, 6.6, -7.9), Vector3.ZERO, 10, true).name = "ApseRoof"
	Prims.cyl(root, 2.2, 2.2, 0.02, Surf.p("flagstone"), Vector3(0, 0.065, -7.9), Vector3.ZERO, 20)
	# the chancel arch, dressed on the nave side
	_arch_frame(root, 3.6, 3.1, 1.9, ashlar, Vector3(0, 0, -hz + Arch.T + 0.08), 0.35, 0.3)

	_church_interior(root, ashlar)
	return root


static func _church_interior(root: Node3D, ashlar: Material) -> void:
	var oak := Surf.p("oak")
	var oak_l := Surf.p("oak_light")
	# --- red runner down the nave
	Furnish.rug(root, Vector3(0, 0, 0.5), 0.0, Vector2(1.3, 12.5), Color(0.5, 0.1, 0.1))
	# --- pews: seat, back and carved end panels (no collider: never traps you)
	for row in range(5):
		var z := 4.5 - 1.7 * float(row)
		for sx in [-1.0, 1.0]:
			var p := Node3D.new()
			p.position = Vector3(sx * 2.4, 0, z)
			root.add_child(p)
			Prims.box(p, Vector3(3.0, 0.06, 0.46), oak_l, Vector3(0, 0.46, 0))
			Prims.box(p, Vector3(3.0, 0.55, 0.06), oak_l, Vector3(0, 0.78, -0.22))
			for ex in [-1.0, 1.0]:
				Prims.box(p, Vector3(0.08, 0.95, 0.52), oak, Vector3(ex * 1.5, 0.47, 0))
				Prims.sph(p, 0.07, oak, Vector3(ex * 1.5, 0.99, 0.18))
	# --- altar in the apse, with cloth, cross and candles
	var altar := Node3D.new()
	altar.position = Vector3(0, 0, -9.0)
	root.add_child(altar)
	Prims.box(altar, Vector3(2.4, 1.0, 1.0), ashlar, Vector3(0, 0.5, 0), Vector3.ZERO, false, true)
	Prims.box(altar, Vector3(2.5, 0.08, 1.1), Surf.p("ashlar_grey"), Vector3(0, 1.02, 0))
	Prims.box(altar, Vector3(2.0, 0.04, 1.14), Surf.color(Color(0.92, 0.9, 0.84), 0.95), Vector3(0, 1.07, 0))
	Prims.box(altar, Vector3(1.4, 0.5, 0.04), Surf.color(Color(0.6, 0.1, 0.12), 0.9), Vector3(0, 0.7, 0.52))
	Prims.box(altar, Vector3(0.07, 0.5, 0.07), Surf.color(Color(0.85, 0.7, 0.3), 0.3, 0.8), Vector3(0, 1.35, -0.1))
	Prims.box(altar, Vector3(0.3, 0.07, 0.07), Surf.color(Color(0.85, 0.7, 0.3), 0.3, 0.8), Vector3(0, 1.5, -0.09))
	for sx in [-0.8, 0.8]:
		Furnish.candle(altar, Vector3(sx, 1.09, 0.0), 0.3)
	var alt_l := OmniLight3D.new()
	alt_l.light_color = Color(1.0, 0.75, 0.45)
	alt_l.light_energy = 0.9
	alt_l.omni_range = 7.0
	alt_l.position = Vector3(0, 2.0, 0.4)
	altar.add_child(alt_l)
	# a painted retable behind it
	Prims.box(root, Vector3(2.8, 1.5, 0.12), oak, Vector3(0, 2.0, -10.0))
	Prims.box(root, Vector3(0.9, 1.2, 0.04), Surf.color(Color(0.2, 0.3, 0.6), 0.8), Vector3(0, 2.0, -9.93))
	for sx in [-1.0, 1.0]:
		Prims.box(root, Vector3(0.7, 1.2, 0.04), Surf.color(Color(0.65, 0.15, 0.12), 0.8), Vector3(sx * 0.95, 2.0, -9.93))
		Prims.box(root, Vector3(0.7, 1.2, 0.04), Surf.color(Color(0.75, 0.6, 0.2), 0.7), Vector3(sx * 0.95, 2.0, -9.92)).scale = Vector3(0.5, 0.9, 1)
	# --- rood beam and crucifix across the chancel arch
	Prims.box(root, Vector3(4.4, 0.25, 0.25), oak, Vector3(0, 5.0, -7.45))
	Prims.box(root, Vector3(0.12, 1.3, 0.1), oak, Vector3(0, 5.8, -7.45))
	Prims.box(root, Vector3(0.85, 0.12, 0.1), oak, Vector3(0, 6.1, -7.44))
	Prims.capsule(root, 0.07, 0.6, Surf.color(Color(0.85, 0.75, 0.62), 0.9), Vector3(0, 5.85, -7.38))
	# --- pulpit, font, candle stands
	var pulpit := Node3D.new()
	pulpit.position = Vector3(-4.2, 0, 0.1)
	root.add_child(pulpit)
	Prims.cyl(pulpit, 0.26, 0.2, 0.95, oak, Vector3(0, 0.48, 0), Vector3.ZERO, 8, false, true)
	Prims.cyl(pulpit, 0.46, 0.34, 0.5, oak_l, Vector3(0, 1.22, 0), Vector3.ZERO, 8)
	Prims.cyl(pulpit, 0.5, 0.5, 0.06, oak, Vector3(0, 1.5, 0), Vector3.ZERO, 8)
	var font := Node3D.new()
	font.position = Vector3(3.6, 0, 5.9)
	root.add_child(font)
	Prims.cyl(font, 0.2, 0.28, 0.8, ashlar, Vector3(0, 0.4, 0), Vector3.ZERO, 8, false, true)
	Prims.cyl(font, 0.5, 0.3, 0.3, ashlar, Vector3(0, 0.95, 0), Vector3.ZERO, 8)
	Prims.cyl(font, 0.4, 0.4, 0.02, Surf.color(Color(0.14, 0.26, 0.3, 0.9), 0.1), Vector3(0, 1.1, 0), Vector3.ZERO, 10)
	Furnish.candlestand(root, Vector3(-1.9, 0, -6.2), 1.5)
	Furnish.candlestand(root, Vector3(1.9, 0, -6.2), 1.5)
	Furnish.candlestand(root, Vector3(4.0, 0, -1.0), 1.2, false)
	# the cleric's cot, tucked in the corner of the nave before the chancel arch
	Furnish.bed(root, Vector3(-3.7, 0, -6.55), 90.0, Color(0.22, 0.2, 0.22), Vector2(0.8, 1.7), true)
	# --- an iron crown chandelier over the nave
	var ch := Node3D.new()
	ch.position = Vector3(0, 5.0, 0.0)
	root.add_child(ch)
	Prims.torus(ch, 0.84, 0.9, Surf.iron(), Vector3.ZERO, Vector3.ZERO)
	for k in range(8):
		var a := TAU * float(k) / 8.0
		Furnish.candle(ch, Vector3(cos(a) * 0.87, 0.02, sin(a) * 0.87), 0.18)
	for k in range(3):
		var a2 := TAU * float(k) / 3.0 + 0.5
		var cb := Vector3(cos(a2) * 0.6, 0.0, sin(a2) * 0.6)
		Prims.box(ch, Vector3(0.02, 1.8, 0.02), Surf.iron(), cb + Vector3(0, 0.9, 0), Vector3(0, 0, 0))
	var cl := OmniLight3D.new()
	cl.light_color = Color(1.0, 0.8, 0.5)
	cl.light_energy = 0.7
	cl.omni_range = 9.0
	cl.position = Vector3(0, 0.4, 0)
	ch.add_child(cl)
	# --- banners between the windows
	for sx in [-1.0, 1.0]:
		for z in [2.0, -2.0]:
			var col := Color(0.6, 0.12, 0.14) if z > 0 else Color(0.14, 0.25, 0.55)
			Prims.box(root, Vector3(0.05, 2.0, 0.85), Surf.color(col, 0.95), Vector3(sx * 4.66, 3.0, z))
			Prims.box(root, Vector3(0.07, 0.1, 1.0), oak, Vector3(sx * 4.66, 4.05, z))
			Prims.box(root, Vector3(0.06, 0.45, 0.4), Surf.color(Color(0.85, 0.7, 0.3), 0.7), Vector3(sx * 4.64, 3.4, z))
	# --- a worn tomb slab in the floor and wall-mounted votive niche
	Prims.box(root, Vector3(1.0, 0.04, 2.0), Surf.p("ashlar_grey"), Vector3(-2.6, 0.07, -5.6))
	Prims.box(root, Vector3(0.5, 0.05, 1.2), Surf.p("ashlar_pale"), Vector3(-2.6, 0.1, -5.6))


# ---------------------------------------------------------------------
# Gravedigger's shed
# ---------------------------------------------------------------------

static func shed(d: Node3D) -> Node3D:
	var size := Vector3(5, 3.0, 4.5)
	var o := {
		"wall": Surf.p("plank_grey"), "frame": false,
		"plinth": Surf.p("rubble_dark"), "plinth_h": 0.4,
		"door": {"w": 1.1, "h": 1.95, "frame": "timber", "leaf_mat": Surf.p("plank_dark")},
		"windows": [{"side": "front", "off": -1.65, "y": 1.6, "w": 0.5, "h": 0.5, "shutters": true, "sill": false},
				{"side": "left", "off": 0.4, "y": 1.6, "w": 0.5, "h": 0.5, "shutters": true, "sill": false}],
		"roof": {"kind": "lean", "mat": Surf.p("sod"), "overhang": 0.45, "height": 0.8, "lean_dir": "back"},
		"floor": Surf.p("earth_floor"), "beam_mat": Surf.p("plank_dark"), "light": 0.35,
		"shutter_mat": Surf.p("plank_dark"), "inner": Surf.p("plank_grey"),
	}
	var root: Node3D = d.house(Vector3(18, 0, -38), -20.0, size, o, "", "Gravedigger's Shed")
	root.name = "GravediggerShed"
	var hz := size.z * 0.5
	# tin chimney pipe, a crow on the roof, a lantern on a hook
	Prims.cyl(root, 0.09, 0.09, 1.0, Surf.iron(), Vector3(1.4, 3.7, -0.8), Vector3.ZERO, 8, true)
	Prims.cyl(root, 0.15, 0.1, 0.1, Surf.iron(), Vector3(1.4, 4.22, -0.8), Vector3.ZERO, 8)
	_crow(root, Vector3(-1.2, 3.2, 0.6), 40)
	Prims.box(root, Vector3(0.05, 0.05, 0.3), Surf.iron(), Vector3(0.95, 2.2, hz + 0.15))
	Prims.box(root, Vector3(0.14, 0.2, 0.14), Surf.iron(), Vector3(0.95, 2.0, hz + 0.3))
	Prims.flame_glow(root, Vector3(0.95, 2.0, hz + 0.3), 0.045)
	# a fresh heap of grave earth, tools in the ground, a coffin lid leaning on the wall
	Prims.sph(root, 1.1, Surf.p("earth_floor"), Vector3(-3.4, 0.1, 1.2), Vector3(1.4, 0.45, 1.0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	Prims.box(root, Vector3(0.7, 1.9, 0.06), Surf.p("plank_dark"), Vector3(-2.6, 0.95, hz - 0.2), Vector3(-10, 0, 8))
	Prims.box(root, Vector3(0.08, 0.6, 0.02), Surf.color(Color(0.6, 0.55, 0.45)), Vector3(-2.6, 1.3, hz - 0.15), Vector3(-10, 0, 8))
	Prims.box(root, Vector3(0.4, 0.08, 0.02), Surf.color(Color(0.6, 0.55, 0.45)), Vector3(-2.62, 1.45, hz - 0.15), Vector3(-10, 0, 8))
	Prims.box(root, Vector3(0.05, 1.5, 0.05), Surf.p("oak_light"), Vector3(2.8, 0.7, 2.6), Vector3(0, 0, 12))
	Prims.box(root, Vector3(0.3, 0.2, 0.03), Surf.iron(), Vector3(2.9, 1.45, 2.6))
	Prims.box(root, Vector3(0.05, 1.5, 0.05), Surf.p("oak_light"), Vector3(3.15, 0.7, 2.4), Vector3(0, 0, -12))
	Prims.box(root, Vector3(0.5, 0.05, 0.05), Surf.iron(), Vector3(3.1, 1.43, 2.4))
	Furnish.barrel(root, Vector3(-2.9, 0, -0.8), 0.8, 0.32, false)
	Furnish.cart(root, Vector3(3.6, 0, 0.4), 70.0, false)
	# --- inside: a workbench for the beaked mask, a coffin on trestles, a straw cot
	Furnish.table(root, Vector3(1.2, 0, -1.5), 0.0, Vector2(1.3, 0.8), 0.95, Surf.p("plank_dark"))
	Furnish.bed(root, Vector3(-1.6, 0, -1.05), 0.0, Color(0.3, 0.28, 0.25), Vector2(0.8, 1.8), true)
	var coffin := Node3D.new()
	coffin.position = Vector3(-1.5, 0, 0.95)
	coffin.rotation_degrees = Vector3(0, 90, 0)
	root.add_child(coffin)
	var cw := Surf.p("plank_warm")
	for sx in [-0.55, 0.55]:
		Prims.box(coffin, Vector3(0.08, 0.5, 0.5), Surf.p("oak"), Vector3(sx, 0.25, 0))
	Prims.box(coffin, Vector3(1.9, 0.3, 0.6), cw, Vector3(0, 0.6, 0))
	Prims.box(coffin, Vector3(1.8, 0.05, 0.55), Surf.p("plank_dark"), Vector3(0, 0.78, 0))
	Prims.solid(coffin, Vector3(1.9, 0.9, 0.6), Vector3(0, 0.45, 0))
	# planks and tools
	for k in range(4):
		Prims.box(root, Vector3(0.9, 0.06, 0.28), cw, Vector3(2.0, 0.05 + k * 0.07, -0.2), Vector3(0, 8.0 * k, 0))
	Prims.solid(root, Vector3(0.9, 0.35, 0.3), Vector3(2.0, 0.17, -0.2))
	for k in range(3):
		Prims.box(root, Vector3(0.05, 1.3, 0.05), Surf.p("oak_light"), Vector3(-2.35, 1.2, -0.2 + k * 0.45), Vector3(0, 0, 4))
		Prims.box(root, Vector3(0.22, 0.2, 0.04), Surf.iron(), Vector3(-2.32, 1.9, -0.2 + k * 0.45))
	Prims.box(root, Vector3(0.1, 0.08, 1.4), Surf.p("oak"), Vector3(-2.4, 1.95, 0.0))
	Furnish.skull(root, Vector3(1.0, 0.95, -1.45))
	Furnish.sack(root, Vector3(2.0, 0, -1.7), Color(0.55, 0.5, 0.4), 0.28)
	return root


# ---------------------------------------------------------------------
# Herbalist's hut
# ---------------------------------------------------------------------

static func herb_hut(d: Node3D) -> Node3D:
	var size := Vector3(6, 3.4, 5.5)
	var o := {
		"wall": Surf.p("daub"), "frame": true, "braces": false, "frame_mat": Surf.p("oak"),
		"plinth": Surf.p("rubble"), "plinth_h": 0.4,
		"door": {"w": 1.2, "h": 2.0, "frame": "timber"},
		"windows": [{"side": "front", "off": -1.9, "y": 1.5, "w": 0.7, "h": 0.7, "shutters": true},
				{"side": "front", "off": 1.9, "y": 1.5, "w": 0.7, "h": 0.7, "shutters": true},
				{"side": "left", "off": -0.6, "y": 1.5, "w": 0.7, "h": 0.7, "shutters": true}],
		"roof": {"kind": "gable", "mat": Surf.p("thatch"), "overhang": 0.75, "height": 2.3, "drop": 0.55, "roll": true, "barge": false},
		"chimney": {"x": 2.35, "z": 0.0, "w": 0.8, "mat": Surf.p("rubble"), "rise": 0.5},
		"floor": Surf.p("earth_floor"), "beam_mat": Surf.p("oak"), "light": 0.5,
		"shutter_mat": Surf.p("plank_warm"),
	}
	var root: Node3D = d.house(Vector3(-22, 0, 8), 20.0, size, o, "", "Herbalist's Hut")
	root.name = "HerbalistHut"
	var hz := size.z * 0.5
	# bundles of herbs drying under the eaves
	Prims.box(root, Vector3(4.4, 0.06, 0.06), Surf.p("oak"), Vector3(0, 2.9, hz + 0.35))
	Furnish.hanging_herbs(root, Vector3(-1.5, 2.9, hz + 0.35), 4, 0.12, 3)
	Furnish.hanging_herbs(root, Vector3(0.0, 2.9, hz + 0.35), 3, 0.1, 5)
	Furnish.hanging_herbs(root, Vector3(1.6, 2.9, hz + 0.35), 4, 0.12, 8)
	Furnish.rain_barrel(root, Vector3(-3.4, 0, hz - 0.5))
	Furnish.beehive(root, Vector3(-3.6, 0, -1.2))
	Furnish.beehive(root, Vector3(-3.7, 0, -2.2))
	Furnish.bench(root, Vector3(1.6, 0, hz + 0.6), 0.0, 1.3)
	for k in range(3):   # baskets by the door
		Prims.cyl(root, 0.2, 0.15, 0.2, Surf.color(Color(0.6, 0.45, 0.25), 1.0), Vector3(-1.2 - 0.35 * k, 0.1, hz + 0.55), Vector3.ZERO, 8)
	# wattle panel showing through a patch of the wall
	Prims.box(root, Vector3(0.9, 0.7, 0.04), Surf.p("plank_weathered"), Vector3(-0.9, 2.3, hz + 0.02))
	# --- inside
	Furnish.hearth(root, Vector3(2.45, 0, 0.0), -90.0, 3.0, 1.8, Surf.p("rubble"), 0.8)
	Furnish.cauldron(root, Vector3(1.5, 0, -0.1), 1.1)
	Furnish.shelf(root, Vector3(-1.5, 0, -2.45), 0.0, 2.2, 3, "jars")
	Furnish.shelf(root, Vector3(-2.82, 0, 0.7), 90.0, 2.0, 3, "bottles")
	Furnish.bed(root, Vector3(1.5, 0, -1.6), 0.0, Color(0.35, 0.45, 0.3), Vector2(0.85, 1.7))
	Furnish.table(root, Vector3(-2.0, 0, 1.9), 90.0, Vector2(1.2, 0.7), 0.8)
	Furnish.chair(root, Vector3(-0.4, 0, -0.1), 180.0)
	Furnish.rug(root, Vector3(0.0, 0, 0.5), 0.0, Vector2(2.0, 1.5), Color(0.38, 0.3, 0.2))
	for k in range(5):
		Furnish.hanging_herbs(root, Vector3(-1.5 + k * 0.85, 3.0, -0.6 + (k % 2) * 1.4), 3, 0.25, 20 + k)
	Prims.cyl(root, 0.06, 0.07, 0.04, Surf.p("ashlar_grey"), Vector3(-2.0, 0.85, 1.7), Vector3.ZERO, 8)
	Prims.box(root, Vector3(0.03, 0.14, 0.03), Surf.p("oak"), Vector3(-2.0, 0.95, 1.7), Vector3(0, 0, 20))
	Furnish.jar(root, Vector3(-2.05, 0.835, 2.2), Color(0.4, 0.55, 0.3))
	Furnish.jar(root, Vector3(-1.85, 0.835, 2.25), Color(0.65, 0.5, 0.3), 0.15)
	Furnish.barrel(root, Vector3(2.4, 0, 2.0), 0.8, 0.3, true)
	return root


# ---------------------------------------------------------------------
# Bakery
# ---------------------------------------------------------------------

static func bakery(d: Node3D) -> Node3D:
	var size := Vector3(6.5, 3.6, 5.5)
	var o := {
		"wall": Surf.p("plaster_cream"), "frame": true, "braces": true, "frame_mat": Surf.p("oak"),
		"plinth": Surf.p("rubble_warm"), "plinth_h": 0.5,
		"door": {"w": 1.3, "h": 2.15, "frame": "timber"},
		"windows": [{"side": "front", "off": -2.15, "y": 1.45, "w": 1.1, "h": 0.8, "shutters": true, "sill": true},
				{"side": "front", "off": 2.2, "y": 1.5, "w": 0.7, "h": 0.8, "shutters": true},
				{"side": "left", "off": 0.4, "y": 1.5, "w": 0.7, "h": 0.8, "shutters": true},
				{"side": "right", "off": -1.0, "y": 1.5, "w": 0.7, "h": 0.8, "shutters": true}],
		"roof": {"kind": "gable", "mat": Surf.p("tile_red"), "overhang": 0.5, "pitch": 0.4, "roll": false},
		"chimney": {"x": 2.55, "z": 0.5, "w": 0.95, "mat": Surf.p("brick_red"), "rise": 1.1, "pots": 2},
		"floor": Surf.p("flagstone_warm"), "beam_mat": Surf.p("oak"), "light": 0.55,
		"shutter_mat": Surf.p("plank_warm"),
	}
	var root: Node3D = d.house(Vector3(-12, 0, -8), -10.0, size, o, "The Wheat Sheaf", "Bakery")
	root.name = "Bakery"
	var hz := size.z * 0.5
	# striped awning over the shop window, with a counter and loaves
	var awn_x := -2.15
	for k in range(7):
		var col := Color(0.72, 0.18, 0.16) if k % 2 == 0 else Color(0.9, 0.86, 0.76)
		Prims.box(root, Vector3(0.22, 0.04, 1.0), Surf.color(col, 0.95), Vector3(awn_x - 0.66 + k * 0.22, 2.35 - 0.0, hz + 0.5), Vector3(-22, 0, 0))
	for sx in [-1.0, 1.0]:
		Prims.box(root, Vector3(0.06, 2.2, 0.06), Surf.p("oak"), Vector3(awn_x + sx * 0.78, 1.15, hz + 0.9), Vector3.ZERO, false, true)
	Prims.box(root, Vector3(1.7, 0.08, 0.5), Surf.p("oak_light"), Vector3(awn_x, 1.0, hz + 0.3))
	Prims.box(root, Vector3(0.08, 0.9, 0.4), Surf.p("oak"), Vector3(awn_x - 0.75, 0.5, hz + 0.3))
	Prims.box(root, Vector3(0.08, 0.9, 0.4), Surf.p("oak"), Vector3(awn_x + 0.75, 0.5, hz + 0.3))
	Prims.solid(root, Vector3(1.66, 1.0, 0.44), Vector3(awn_x, 0.5, hz + 0.3))
	for k in range(5):
		Furnish.loaf(root, Vector3(awn_x - 0.6 + k * 0.3, 1.06, hz + 0.3 + (k % 2) * 0.05), k * 20.0)
	# flour sacks, a wood pile for the oven, a bench, a barrel
	Furnish.sack(root, Vector3(0.95, 0, hz + 0.55), Color(0.85, 0.8, 0.68))
	Furnish.sack(root, Vector3(1.4, 0, hz + 0.4), Color(0.85, 0.8, 0.68))
	Furnish.sack(root, Vector3(1.2, 0.5, hz + 0.45), Color(0.8, 0.74, 0.62), 0.26)
	Furnish.woodpile(root, Vector3(3.7, 0, 0.2), 90.0, 1.5, 3)
	Furnish.barrel(root, Vector3(-3.5, 0, hz - 0.2))
	Furnish.bench(root, Vector3(2.5, 0, hz + 0.7), 0.0, 1.2)
	# --- inside
	Furnish.hearth(root, Vector3(2.6, 0, 0.5), -90.0, 3.2, 1.7, Surf.p("brick_red"), 1.0)
	Furnish.table(root, Vector3(-1.7, 0, 0.1), 90.0, Vector2(2.0, 0.95), 0.9)
	for k in range(3):
		Prims.sph(root, 0.1, Surf.color(Color(0.93, 0.87, 0.7), 0.95), Vector3(-1.7, 0.98, -0.5 + k * 0.45), Vector3(1.2, 0.7, 1))
	Prims.box(root, Vector3(0.5, 0.02, 0.3), Surf.color(Color(0.95, 0.94, 0.9), 1.0), Vector3(-1.5, 0.94, 0.3))
	Furnish.shelf(root, Vector3(-2.8, 0, -0.2), 90.0, 3.2, 4, "bread", 0.45)
	Furnish.table(root, Vector3(-0.4, 0, -2.15), 0.0, Vector2(2.4, 0.7), 0.82)   # back counter under the slate
	Furnish.barrel(root, Vector3(2.3, 0, -2.1), 0.8, 0.3, true)
	Furnish.sack(root, Vector3(0.9, 0, -2.2), Color(0.85, 0.8, 0.68), 0.27)
	Furnish.stool(root, Vector3(-0.6, 0, 0.7))
	for k in range(3):   # peels and paddles on the wall
		Prims.box(root, Vector3(0.05, 1.3, 0.05), Surf.p("oak_light"), Vector3(1.6 + k * 0.22, 1.6, -2.65), Vector3(0, 0, 3))
		Prims.box(root, Vector3(0.28, 0.3, 0.03), Surf.p("oak_light"), Vector3(1.6 + k * 0.22, 0.85, -2.65))
	Furnish.rug(root, Vector3(0.0, 0, 1.2), 0.0, Vector2(1.8, 1.2), Color(0.5, 0.35, 0.2))
	# the baker's cot, in the front corner beside the bread shelf
	Furnish.bed(root, Vector3(-2.05, 0, 1.95), 90.0, Color(0.7, 0.6, 0.35), Vector2(0.8, 1.7))
	return root


# ---------------------------------------------------------------------
# Apothecary
# ---------------------------------------------------------------------

static func apothecary(d: Node3D) -> Node3D:
	var size := Vector3(6.5, 3.8, 6)
	var bottle := Color(0.1, 0.35, 0.25)
	var o := {
		"wall": Surf.p("plaster_green"), "frame": true, "braces": true, "frame_mat": Surf.p("plank_dark"),
		"plinth": Surf.p("rubble_dark"), "plinth_h": 0.5,
		"door": {"w": 1.2, "h": 2.1, "frame": "timber", "leaf_mat": Surf.p("plank_dark")},
		"windows": [{"side": "front", "off": -2.0, "y": 1.55, "w": 0.9, "h": 0.9, "shutters": true, "glass": bottle, "glass_emit": 0.35},
				{"side": "front", "off": 2.0, "y": 1.55, "w": 0.9, "h": 0.9, "shutters": true, "glass": bottle, "glass_emit": 0.35},
				{"side": "left", "off": 0.0, "y": 1.6, "w": 0.7, "h": 0.8, "shutters": true},
				{"side": "right", "off": -1.5, "y": 1.6, "w": 0.7, "h": 0.8, "shutters": true}],
		"roof": {"kind": "gable", "mat": Surf.p("slate_dark"), "overhang": 0.5, "height": 3.4, "ridge": "x", "barge_mat": Surf.p("plank_dark")},
		"chimney": {"x": -2.2, "z": 0.5, "w": 0.8, "mat": Surf.p("rubble_dark"), "rise": 1.6, "pots": 3},
		"floor": Surf.p("floor_plank"), "beam_mat": Surf.p("plank_dark"), "light": 0.45,
		"light_color": Color(0.7, 0.85, 0.7), "shutter_mat": Surf.p("plank_dark"),
	}
	var root: Node3D = d.house(Vector3(-46, 0, -34), 35.0, size, o, "", "Apothecary")
	root.name = "ApothecaryHouse"
	var hx := 3.25
	var hz := 3.0
	# a dormer on the front slope, crows, a skull over the door
	var dorm := Node3D.new()
	dorm.position = Vector3(0, 4.4, 1.0)
	root.add_child(dorm)
	Prims.box(dorm, Vector3(1.2, 1.0, 1.0), Surf.p("plaster_green"), Vector3(0, 0.0, 0.0), Vector3.ZERO, true)
	# Box top at 0+0.5=0.5. The 90-degree Y rotation leaves the prism's
	# flat face (local y=-0.35) a full rectangle, landing exactly on 0.5
	# at y=0.85 -- flush with the box top. Sunk 2cm like the other caps.
	Prims.prism(dorm, Vector3(1.5, 0.7, 1.2), Surf.p("slate_dark"), Vector3(0, 0.83, 0.0), Vector3(0, 90, 0), true)
	Prims.box(dorm, Vector3(0.5, 0.55, 0.04), Surf.color(Color(0.03, 0.05, 0.04)), Vector3(0, 0.0, 0.52))
	_crow(root, Vector3(1.8, 5.1, -0.6), -30)
	_crow(root, Vector3(2.3, 5.0, -1.2), 20)
	Furnish.skull(root, Vector3(0, 2.28, hz + 0.18))
	# lean-to herb-drying shed on the right-hand side
	var lean := Node3D.new()
	lean.position = Vector3(hx, 0, 0.5)
	root.add_child(lean)
	Prims.box(lean, Vector3(2.6, 0.1, 3.6), Surf.p("shingle"), Vector3(1.3, 2.35, 0), Vector3(0, 0, -12), true)
	for sz in [-1.0, 1.0]:
		Prims.box(lean, Vector3(0.1, 2.5, 0.1), Surf.p("plank_dark"), Vector3(2.5, 1.25, sz * 1.7), Vector3.ZERO, false, true)
	Furnish.hanging_herbs(lean, Vector3(1.3, 2.3, -1.0), 5, 0.6, 31)
	Furnish.hanging_herbs(lean, Vector3(1.3, 2.3, 0.8), 5, 0.6, 32)
	Furnish.table(lean, Vector3(1.4, 0, 0.0), 0.0, Vector2(1.0, 2.2), 0.85, Surf.p("plank_dark"))
	for k in range(4):
		Furnish.jar(lean, Vector3(1.2 + (k % 2) * 0.3, 0.87, -0.7 + k * 0.4), Color.from_hsv(0.1 + k * 0.15, 0.5, 0.5))
	Furnish.cauldron(root, Vector3(-hx - 1.0, 0, 1.4))
	Prims.campfire(root, Vector3(-hx - 1.0, 0.1, 1.4), 0.13, 0.6, 4.0).name = "CauldronFire"
	Furnish.crate(root, Vector3(-1.9, 0, hz + 0.5), Vector3(0.7, 0.5, 0.5))
	Furnish.barrel(root, Vector3(-2.5, 0, hz + 0.3), 0.8, 0.3)
	# --- inside
	Furnish.shelf(root, Vector3(1.4, 0, -2.84), 0.0, 2.6, 4, "bottles", 0.45)
	Furnish.shelf(root, Vector3(2.98, 0, 0.5), -90.0, 3.0, 4, "jars", 0.45)
	Furnish.hearth(root, Vector3(-2.65, 0, 0.5), 90.0, 3.4, 1.5, Surf.p("rubble_dark"), 0.7)
	var still := Furnish.table(root, Vector3(1.5, 0, 0.7), 90.0, Vector2(1.2, 0.7), 0.9, Surf.p("plank_dark"))
	var copper := Surf.color(Color(0.72, 0.42, 0.22), 0.35, 0.8)
	Prims.sph(still, 0.2, copper, Vector3(-0.25, 1.15, 0), Vector3(1, 1.1, 1))
	Prims.cyl(still, 0.0, 0.1, 0.35, copper, Vector3(-0.25, 1.5, 0), Vector3.ZERO, 8)
	Prims.cyl(still, 0.025, 0.025, 0.55, copper, Vector3(0.0, 1.55, 0), Vector3(0, 0, 70), 6)
	Prims.sph(still, 0.12, Surf.color(Color(0.5, 0.8, 0.6, 0.8), 0.15, 0.0, 0.3), Vector3(0.3, 1.0, 0))
	Furnish.book_stack(root, Vector3(-1.95, 0.9, -1.75), 4)
	Furnish.skull(root, Vector3(-0.95, 0.9, -1.75))
	Furnish.candle(root, Vector3(-1.3, 0.9, -2.05), 0.22)
	Furnish.chair(root, Vector3(-1.4, 0, -0.8), 200.0)
	Furnish.rug(root, Vector3(0.0, 0, 0.6), 0.0, Vector2(2.2, 1.6), Color(0.25, 0.3, 0.28))
	Furnish.chest(root, Vector3(-2.3, 0, -2.4), 0.0, Vector3(0.8, 0.5, 0.5))
	Furnish.bed(root, Vector3(1.5, 0, 2.1), -90.0, Color(0.2, 0.32, 0.28), Vector2(0.8, 1.7))
	Furnish.hanging_herbs(root, Vector3(0.2, 3.0, -0.6), 6, 0.5, 41)
	Furnish.hanging_herbs(root, Vector3(-0.6, 3.0, 1.2), 5, 0.5, 42)
	# a stuffed bird dangling from a beam
	Prims.cyl(root, 0.004, 0.004, 0.5, Surf.color(Color(0.4, 0.35, 0.25)), Vector3(0.9, 2.85, -0.2), Vector3.ZERO, 4)
	_crow(root, Vector3(0.9, 2.45, -0.2), 0)
	return root


# ---------------------------------------------------------------------
# Library
# ---------------------------------------------------------------------

static func library(d: Node3D) -> Node3D:
	var size := Vector3(10, 5.0, 8)
	var stone := Surf.p("ashlar_pale")
	var gr := Surf.p("ashlar_grey")
	var o := {
		"wall": stone, "plinth": gr, "plinth_h": 0.6,
		"door": {"w": 1.4, "h": 2.5, "arch": "round", "arch_h": 0.7, "frame": "stone", "frame_mat": gr,
				"leaf_mat": Surf.p("plank_dark"), "pad": 0.1},
		"windows": [{"side": "front", "off": -3.4, "y": 2.8, "w": 0.9, "h": 2.2, "arch": "round", "sill": true, "trim": gr,
				"glass": Color(0.35, 0.5, 0.45), "glass_emit": 0.2},
				{"side": "front", "off": 3.4, "y": 2.8, "w": 0.9, "h": 2.2, "arch": "round", "sill": true, "trim": gr,
				"glass": Color(0.35, 0.5, 0.45), "glass_emit": 0.2}],
		"roof": {"kind": "gable", "mat": Surf.p("slate"), "overhang": 0.5, "height": 3.1, "ridge": "x", "barge_mat": gr, "ridge_mat": gr},
		"chimney": {"x": 3.3, "z": -2.6, "w": 0.8, "mat": gr, "rise": 0.9, "pots": 2},
		"floor": Surf.p("flagstone_warm"), "beam_mat": Surf.p("oak"), "light": 0.55, "trim_mat": gr,
		"inner": Surf.p("plaster_white"),
	}
	var root: Node3D = d.house(Vector3(22, 0, -16), -90.0, size, o, "", "Library")
	root.name = "Library"
	var hx := 5.0
	var hz := 4.0
	# corner buttresses, stone string courses, a cross on each gable
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			Prims.box(root, Vector3(0.7, 3.6, 0.7), gr, Vector3(sx * (hx + 0.2), 1.8, sz * (hz + 0.2)), Vector3.ZERO, true, true)
			# Box top at 1.8+1.8=3.6, exactly where this Y-rotated prism's
			# flat (non-ridge) face would land at y=3.85 -- same flush
			# Z-fight as the church's ButtressCap above. Sunk 2cm.
			Prims.prism(root, Vector3(0.7, 0.5, 0.7), gr, Vector3(sx * (hx + 0.2), 3.83, sz * (hz + 0.2)), Vector3(0, 90, 0), true)
	for sx in [-1.0, 1.0]:
		Prims.box(root, Vector3(0.14, 0.18, size.z + 0.3), gr, Vector3(sx * (hx + 0.05), 4.3, 0), Vector3.ZERO, true)
		Prims.box(root, Vector3(0.14, 1.0, 0.14), gr, Vector3(sx * (hx + 0.3), 7.9, 0), Vector3.ZERO, true)
		Prims.box(root, Vector3(0.14, 0.14, 0.6), gr, Vector3(sx * (hx + 0.3), 8.1, 0), Vector3.ZERO, true)
	for sz in [-1.0, 1.0]:
		Prims.box(root, Vector3(size.x + 0.3, 0.18, 0.14), gr, Vector3(0, 4.3, sz * (hz + 0.05)), Vector3.ZERO, true)
	# low steps up to the door (visual only, so they never snag the player)
	for k in range(2):
		Prims.box(root, Vector3(2.4 + 0.3 * k, 0.05, 0.5), gr, Vector3(0, 0.025 + 0.04 * (1 - k), hz + 0.45 + 0.4 * k))
	# a sundial on the wall
	Prims.cyl(root, 0.26, 0.26, 0.03, stone, Vector3(-1.9, 3.9, hz + 0.03), Vector3(90, 0, 0), 16)
	Prims.box(root, Vector3(0.02, 0.2, 0.05), Surf.iron(), Vector3(-1.9, 3.95, hz + 0.07), Vector3(0, 0, 15))
	# --- inside (the shelves along three walls come with the world-space build)
	Furnish.rug(root, Vector3(0, 0, -0.8), 0.0, Vector2(3.4, 2.4), Color(0.4, 0.15, 0.15))
	var desk := Furnish.table(root, Vector3(3.2, 0, 2.9), 90.0, Vector2(1.3, 0.8), 0.9, Surf.p("oak"))
	Prims.box(desk, Vector3(0.7, 0.04, 0.5), Surf.p("oak_light"), Vector3(0, 1.0, 0), Vector3(-14, 0, 0))
	Prims.box(desk, Vector3(0.5, 0.04, 0.38), Surf.color(Color(0.92, 0.88, 0.76), 0.95), Vector3(0, 1.03, 0), Vector3(-14, 0, 0))
	Furnish.candle(desk, Vector3(0.5, 0.88, 0.2), 0.2)
	Furnish.stool(root, Vector3(3.2, 0, 3.4))
	Furnish.book_stack(root, Vector3(-2.2, 0.8, 1.35), 4)
	Furnish.candle(root, Vector3(-2.2, 0.8, 2.15), 0.22)
	Furnish.candlestand(root, Vector3(-3.7, 0, 3.4), 1.5)
	Furnish.candlestand(root, Vector3(3.8, 0, -3.0), 1.5, false)
	Furnish.chest(root, Vector3(-3.4, 0, 3.3), 0.0, Vector3(0.9, 0.5, 0.5))
	Furnish.chair(root, Vector3(-2.2, 0, 3.0), 180.0)
	# a monk's cell cot beside the lectern
	Furnish.bed(root, Vector3(2.9, 0, -1.2), 0.0, Color(0.35, 0.28, 0.2), Vector2(0.8, 1.8))
	var ch := Node3D.new()
	ch.position = Vector3(0, 4.0, -0.8)
	root.add_child(ch)
	Prims.torus(ch, 0.6, 0.65, Surf.iron(), Vector3.ZERO)
	for k in range(6):
		var a := TAU * float(k) / 6.0
		Furnish.candle(ch, Vector3(cos(a) * 0.63, 0.02, sin(a) * 0.63), 0.16)
	Prims.cyl(ch, 0.01, 0.01, 0.9, Surf.iron(), Vector3(0, 0.45, 0), Vector3.ZERO, 4)
	# a globe in the corner
	Prims.cyl(root, 0.05, 0.12, 0.8, Surf.p("oak"), Vector3(-3.6, 0.4, -3.2), Vector3.ZERO, 8)
	Prims.sph(root, 0.3, Surf.color(Color(0.4, 0.55, 0.5), 0.5), Vector3(-3.6, 1.1, -3.2))
	Prims.torus(root, 0.3, 0.33, Surf.color(Color(0.75, 0.6, 0.25), 0.3, 0.8), Vector3(-3.6, 1.1, -3.2), Vector3(0, 0, 25))
	Prims.solid(root, Vector3(0.6, 1.5, 0.6), Vector3(-3.6, 0.75, -3.2))
	return root


# ---------------------------------------------------------------------
# Tavern
# ---------------------------------------------------------------------

static func tavern(d: Node3D) -> Node3D:
	var size := Vector3(9, 4.4, 7)
	var o := {
		"wall": Surf.p("plaster_white"), "frame": true, "braces": true, "frame_mat": Surf.p("oak"),
		"jetty": 0.45, "plinth": Surf.p("rubble"), "plinth_h": 0.5,
		"door": {"w": 1.4, "h": 2.15, "frame": "timber"},
		"windows": [{"side": "front", "off": -2.9, "y": 1.5, "w": 0.95, "h": 0.9, "shutters": true},
				{"side": "front", "off": 2.9, "y": 1.5, "w": 0.95, "h": 0.9, "shutters": true},
				{"side": "left", "off": -1.8, "y": 1.5, "w": 0.8, "h": 0.9, "shutters": true},
				{"side": "back", "off": 2.5, "y": 1.5, "w": 0.8, "h": 0.9, "shutters": true}],
		"roof": {"kind": "gable", "mat": Surf.p("tile_orange"), "overhang": 0.55, "pitch": 0.38, "ridge": "x"},
		"chimney": {"x": 4.0, "z": 0.3, "w": 1.0, "mat": Surf.p("brick_red"), "rise": 1.2, "pots": 2},
		"floor": Surf.p("floor_plank"), "beam_mat": Surf.p("oak"), "light": 0.6, "shutter_mat": Surf.p("plank_warm"),
	}
	var root: Node3D = d.house(Vector3(-30, 0, -8), 10.0, size, o, "The Crossed Bones", "Tavern")
	root.name = "Tavern"
	var hz := 3.5
	var mug := Surf.color(Color(0.6, 0.45, 0.28), 0.5)
	# an ale-stake: a bush on a pole, the old sign of a tavern
	Prims.box(root, Vector3(0.07, 0.07, 1.4), Surf.p("oak"), Vector3(1.7, 2.7, hz + 0.65), Vector3(-6, 0, 0))
	Prims.sph(root, 0.4, Surf.color(Color(0.2, 0.42, 0.18), 1.0), Vector3(1.7, 2.65, hz + 1.3), Vector3(1.1, 0.9, 1.1))
	Prims.sph(root, 0.28, Surf.color(Color(0.26, 0.5, 0.2), 1.0), Vector3(1.9, 2.8, hz + 1.2))
	# a hanging lantern by the door and an outdoor table
	Prims.box(root, Vector3(0.05, 0.05, 0.35), Surf.iron(), Vector3(-1.0, 2.5, hz + 0.2))
	Prims.box(root, Vector3(0.14, 0.22, 0.14), Surf.iron(), Vector3(-1.0, 2.25, hz + 0.38))
	Prims.flame_glow(root, Vector3(-1.0, 2.25, hz + 0.38), 0.045)
	Furnish.table(root, Vector3(3.4, 0, hz + 1.5), 20.0, Vector2(1.5, 0.8), 0.8)
	Furnish.bench(root, Vector3(3.4, 0, hz + 2.15), 20.0, 1.4)
	Furnish.bench(root, Vector3(3.2, 0, hz + 0.9), 20.0, 1.4)
	Prims.cyl(root, 0.045, 0.04, 0.1, mug, Vector3(3.2, 0.87, hz + 1.5), Vector3.ZERO, 8)
	Furnish.barrel(root, Vector3(-3.8, 0, hz + 0.45), 1.0, 0.42)
	Furnish.barrel(root, Vector3(-3.2, 0, hz + 0.75), 1.0, 0.42)
	Furnish.barrel(root, Vector3(-3.5, 1.0, hz + 0.6), 0.9, 0.4)
	Furnish.trough(root, Vector3(-4.6, 0, hz + 2.0), 80.0, 1.5)
	Furnish.bale(root, Vector3(-4.9, 0, hz + 3.2), 20.0)
	# --- inside: bar with bottle shelves, casks, tables, a hearth, a loft
	var bar := Node3D.new()
	bar.position = Vector3(0.94, 0, -1.9)
	root.add_child(bar)
	Prims.box(bar, Vector3(3.2, 1.0, 0.6), Surf.p("plank_warm"), Vector3(0, 0.5, 0), Vector3.ZERO, false, true)
	Prims.box(bar, Vector3(3.3, 0.07, 0.72), Surf.p("oak"), Vector3(0, 1.04, 0))
	for k in range(4):
		Prims.cyl(bar, 0.04, 0.035, 0.1, mug, Vector3(-1.2 + k * 0.6, 1.12, 0.0), Vector3.ZERO, 8)
	Furnish.shelf(root, Vector3(0.9, 0, -3.04), 0.0, 3.2, 3, "pots", 0.42, 0.28, 1.0)
	Furnish.shelf(root, Vector3(-1.6, 0, -3.04), 0.0, 1.6, 3, "jars", 0.42, 0.28, 0.9)
	Furnish.barrel(root, Vector3(3.55, 0, -2.5), 1.15, 0.5)
	Furnish.barrel(root, Vector3(3.55, 0, -1.4), 1.15, 0.5)
	Furnish.barrel(root, Vector3(3.55, 1.15, -2.0), 0.9, 0.42)
	for k in range(3):
		Furnish.stool(root, Vector3(-0.4 + k * 1.0, 0, -0.95))
	var t1 := Furnish.table(root, Vector3(2.37, 0, 1.53), 0.0, Vector2(1.6, 0.9), 0.82)
	Furnish.stool(root, Vector3(1.5, 0, 1.53))
	Furnish.stool(root, Vector3(3.2, 0, 1.0))
	Furnish.stool(root, Vector3(3.0, 0, 2.2))
	Prims.cyl(t1, 0.045, 0.04, 0.1, mug, Vector3(-0.3, 0.9, 0.1), Vector3.ZERO, 8)
	Prims.cyl(t1, 0.045, 0.04, 0.1, mug, Vector3(0.4, 0.9, -0.2), Vector3.ZERO, 8)
	Furnish.candle(t1, Vector3(0.0, 0.86, 0.0), 0.15)
	var t2 := Furnish.table(root, Vector3(-1.67, 0, -0.9), 0.0, Vector2(1.5, 0.8), 0.82)
	Furnish.bench(root, Vector3(-1.67, 0, -0.2), 0.0, 1.5)
	Furnish.stool(root, Vector3(-1.67, 0, -1.6))
	Prims.cyl(t2, 0.045, 0.04, 0.1, mug, Vector3(0.2, 0.9, 0.0), Vector3.ZERO, 8)
	Furnish.hearth(root, Vector3(4.0, 0, 0.3), -90.0, 4.0, 2.0, Surf.p("rubble"), 1.1)
	Furnish.rug(root, Vector3(0.0, 0, 1.2), 0.0, Vector2(2.0, 2.4), Color(0.45, 0.2, 0.15))
	# the keeper's own bed, in the back corner under the loft
	Furnish.bed(root, Vector3(-3.2, 0, -2.2), 0.0, Color(0.5, 0.25, 0.18), Vector2(0.9, 1.8))
	# hanging pots and antlers
	for k in range(3):
		Prims.cyl(root, 0.008, 0.008, 0.6, Surf.iron(), Vector3(-0.8 + k * 1.1, 3.8, -2.6), Vector3.ZERO, 4)
		Prims.cyl(root, 0.12, 0.09, 0.14, Surf.iron(), Vector3(-0.8 + k * 1.1, 3.45, -2.6), Vector3.ZERO, 8)
	for sx in [-1.0, 1.0]:
		Prims.cyl(root, 0.02, 0.03, 0.7, Surf.p("oak_light"), Vector3(0.94 + sx * 0.3, 3.0, -3.1), Vector3(0, 0, sx * 35.0), 5)
		Prims.cyl(root, 0.012, 0.02, 0.4, Surf.p("oak_light"), Vector3(0.94 + sx * 0.5, 3.3, -3.1), Vector3(0, 0, sx * 12.0), 5)
	Prims.box(root, Vector3(0.4, 0.3, 0.12), Surf.p("oak"), Vector3(0.94, 2.7, -3.12))
	# the loft over the back corner
	Prims.box(root, Vector3(2.4, 0.14, 2.8), Surf.p("floor_plank"), Vector3(-3.2, 2.7, -1.8))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			Prims.box(root, Vector3(0.14, 2.7, 0.14), Surf.p("oak"), Vector3(-3.2 + sx * 1.1, 1.35, -1.8 + sz * 1.3), Vector3.ZERO, false, true)
	Prims.box(root, Vector3(2.4, 0.07, 0.07), Surf.p("oak"), Vector3(-3.2, 3.3, -0.4))
	for k in range(5):
		Prims.box(root, Vector3(0.05, 0.6, 0.05), Surf.p("oak"), Vector3(-4.2 + k * 0.5, 3.0, -0.4))
	# lanterns with a bit of real light
	for lx in [-2.0, 2.2]:
		var lt := Prims.flame(root, Vector3(lx, 3.4, 0.4), 0.7, 5.0, 0.05)
		lt.name = "TavernLantern"
		Prims.cyl(root, 0.006, 0.006, 0.4, Surf.iron(), Vector3(lx, 3.65, 0.4), Vector3.ZERO, 4)
	return root


# ---------------------------------------------------------------------
# Manor house
# ---------------------------------------------------------------------

static func manor(d: Node3D) -> Node3D:
	var size := Vector3(15, 6.5, 11)
	var stone := Surf.p("ashlar_grey")
	var pale := Surf.p("ashlar_pale")
	var wins: Array = []
	for fx in [-5.6, -3.2, 3.2, 5.6]:
		wins.append({"side": "front", "off": fx, "y": 2.6, "w": 0.9, "h": 1.6, "sill": true, "trim": pale,
				"glass": Color(0.3, 0.4, 0.45), "glass_emit": 0.15})
	for side in ["left", "right"]:
		for sz in [-3.0, 0.0, 3.0]:
			wins.append({"side": side, "off": sz, "y": 3.0, "w": 0.9, "h": 1.8, "arch": "round", "sill": true, "trim": pale})
	for bx in [-4.0, 0.0, 4.0]:
		wins.append({"side": "back", "off": bx, "y": 3.0, "w": 0.9, "h": 1.8, "arch": "round", "sill": true, "trim": pale})
	var o := {
		"wall": stone, "plinth": Surf.p("rubble_dark"), "plinth_h": 0.8,
		"door": {"w": 1.9, "h": 3.0, "arch": "round", "arch_h": 0.95, "frame": "stone", "frame_mat": pale,
				"leaf_mat": Surf.p("plank_dark"), "pad": 0.1},
		"windows": wins,
		"roof": {"kind": "hip", "mat": Surf.p("slate"), "overhang": 0.6, "height": 3.6, "ridge_mat": pale},
		"chimney": {"x": -6.7, "z": 0.0, "w": 1.1, "mat": Surf.p("brick_red"), "rise": 1.3, "pots": 3},
		"floor": Surf.p("flagstone"), "beam_mat": Surf.p("oak"), "light": 0.6, "trim_mat": pale,
		"inner": Surf.p("plaster_white"),
	}
	var root: Node3D = d.house(Vector3(46, 0, -2), -90.0, size, o, "", "Manor House")
	root.name = "ManorHouse"
	var hx := 7.5
	var hz := 5.5
	# a corner tower with arrow slits, battlements and a conical roof
	var tp := Vector3(9.0, 0, -5.5)
	var tower := CSGBox3D.new()
	tower.name = "Tower"
	tower.size = Vector3(3.6, 10.0, 3.6)
	tower.position = tp + Vector3(0, 5.0, 0)
	tower.use_collision = true
	tower.material = stone
	root.add_child(tower)
	Prims.box(root, Vector3(4.0, 0.3, 4.0), pale, tp + Vector3(0, 10.1, 0), Vector3.ZERO, true)
	_crenellate(root, tp + Vector3(0, 10.55, 0), Vector2(3.9, 3.9), pale)
	Prims.cyl(root, 0.0, 2.4, 3.2, Surf.p("slate_dark"), tp + Vector3(0, 11.9, 0), Vector3.ZERO, 12, true)
	Prims.sph(root, 0.12, Surf.iron(), tp + Vector3(0, 13.6, 0))
	for k in range(4):
		var holder := Node3D.new()
		holder.position = tp
		holder.rotation_degrees = Vector3(0, k * 90.0, 0)
		root.add_child(holder)
		for y in [3.0, 6.0]:
			Prims.box(holder, Vector3(0.14, 1.0, 0.06), Surf.color(Color(0.03, 0.03, 0.04)), Vector3(0, y, 1.82))
		Prims.box(holder, Vector3(0.9, 0.9, 0.06), Surf.color(Color(0.03, 0.03, 0.04)), Vector3(0, 8.6, 1.82))
	# coat of arms over the door, string courses and corner quoins
	var red := Surf.color(Color(0.5, 0.08, 0.1), 0.8)
	var gold := Surf.color(Color(0.85, 0.68, 0.25), 0.4, 0.7)
	var shield := Node3D.new()
	shield.position = Vector3(0, 4.3, hz + 0.1)
	root.add_child(shield)
	Prims.box(shield, Vector3(0.8, 0.6, 0.08), red, Vector3(0, 0.15, 0))
	# Flipped 180 about Z, the prism's wide (non-ridge) face -- a full
	# 0.8x0.08 rectangle -- ends up at y=-0.4+0.25=-0.15, exactly meeting
	# the box's bottom (0.15-0.3=-0.15): same width, same depth, same y,
	# a flush Z-fight. A Z-only nudge doesn't touch that coincidence (the
	# two faces still share the same Y plane over ~90% of their overlap);
	# nudging the prism up 1cm in Y instead embeds its flat face into the
	# box (new face height -0.39+0.25=-0.14, above the box's -0.15 bottom)
	# which kills the z-fight without opening a seam, and is small enough
	# not to disturb the Y seam that reads as one continuous silhouette.
	Prims.prism(shield, Vector3(0.8, 0.5, 0.08), red, Vector3(0, -0.39, 0), Vector3(0, 0, 180))
	Prims.box(shield, Vector3(0.1, 1.0, 0.1), gold, Vector3(0, -0.05, 0.02))
	Prims.box(shield, Vector3(0.8, 0.1, 0.1), gold, Vector3(0, 0.2, 0.03))
	for sz in [-1.0, 1.0]:
		Prims.box(root, Vector3(size.x + 0.3, 0.2, 0.16), pale, Vector3(0, 4.9, sz * (hz + 0.05)), Vector3.ZERO, true)
	for sx in [-1.0, 1.0]:
		Prims.box(root, Vector3(0.16, 0.2, size.z + 0.3), pale, Vector3(sx * (hx + 0.05), 4.9, 0), Vector3.ZERO, true)
		for sz in [-1.0, 1.0]:
			Prims.box(root, Vector3(0.7, 6.5, 0.7), pale, Vector3(sx * hx, 3.25, sz * hz), Vector3.ZERO, true, true)
	# a second tall chimney
	Prims.box(root, Vector3(1.1, 2.6, 1.1), Surf.p("brick_red"), Vector3(6.7, 7.5, 0.0), Vector3.ZERO, true)
	Prims.box(root, Vector3(1.25, 0.14, 1.25), Surf.p("brick_red"), Vector3(6.7, 8.8, 0.0), Vector3.ZERO, true)
	for k in range(3):
		Prims.cyl(root, 0.11, 0.13, 0.35, Surf.p("brick_red"), Vector3(6.7 + (k - 1) * 0.33, 9.05, 0.0), Vector3.ZERO, 8, true)
	# a well and a cart in the forecourt
	var well := Node3D.new()
	well.position = Vector3(3.5, 0, hz + 3.2)
	root.add_child(well)
	Prims.cyl(well, 0.7, 0.7, 0.8, Surf.p("rubble"), Vector3(0, 0.4, 0), Vector3.ZERO, 12, true, true)
	for sx in [-1.0, 1.0]:
		Prims.box(well, Vector3(0.08, 1.8, 0.08), Surf.p("oak"), Vector3(sx * 0.65, 1.3, 0))
	Prims.box(well, Vector3(1.6, 0.08, 0.08), Surf.p("oak"), Vector3(0, 2.15, 0))
	Prims.prism(well, Vector3(1.8, 0.5, 1.3), Surf.p("tile_red"), Vector3(0, 2.4, 0), Vector3(0, 90, 0), true)
	Furnish.cart(root, Vector3(-4.5, 0, hz + 3.0), 20.0, true)
	Furnish.barrel(root, Vector3(-2.5, 0, hz + 0.5))
	Furnish.barrel(root, Vector3(-2.0, 0, hz + 0.8))
	# --- inside: the great hall
	Furnish.rug(root, Vector3(0, 0, 0.5), 0.0, Vector2(2.6, 9.0), Color(0.4, 0.1, 0.12))
	var dais := Prims.box(root, Vector3(11.0, 0.25, 2.6), Surf.p("floor_plank"), Vector3(0, 0.125, -4.1), Vector3.ZERO, false, true)
	dais.name = "Dais"
	Furnish.table(root, Vector3(0, 0.25, -4.4), 0.0, Vector2(4.6, 0.9), 0.85, Surf.p("oak"))
	for k in range(3):
		Furnish.chair(root, Vector3(-1.4 + k * 1.4, 0.25, -5.0), 0.0)
		Furnish.candle(root, Vector3(-1.4 + k * 1.4, 1.14, -4.4), 0.3)
		Prims.cyl(root, 0.04, 0.03, 0.12, Surf.color(Color(0.8, 0.7, 0.35), 0.3, 0.8), Vector3(-1.1 + k * 1.4, 1.16, -4.2), Vector3.ZERO, 8)
	Furnish.table(root, Vector3(0, 0, 0.3), 0.0, Vector2(6.0, 1.0), 0.88, Surf.p("oak_light"))
	Furnish.bench(root, Vector3(0, 0, 1.15), 0.0, 5.6)
	Furnish.bench(root, Vector3(0, 0, -0.55), 0.0, 5.6)
	for k in range(5):
		Prims.cyl(root, 0.045, 0.04, 0.1, Surf.color(Color(0.75, 0.68, 0.4), 0.3, 0.7), Vector3(-2.3 + k * 1.15, 0.92, 0.2 + (k % 2) * 0.25), Vector3.ZERO, 8)
	Furnish.hearth(root, Vector3(-6.85, 0, 0.0), 90.0, 6.1, 2.8, stone, 1.2)
	var tcols := [Color(0.5, 0.1, 0.12), Color(0.15, 0.25, 0.5), Color(0.2, 0.4, 0.22)]
	for k in range(3):   # tapestries on the back wall
		Prims.box(root, Vector3(1.7, 2.8, 0.05), Surf.color(tcols[k], 0.95), Vector3(-4.2 + k * 4.2, 3.4, -5.18))
		Prims.box(root, Vector3(1.9, 0.1, 0.1), Surf.p("oak"), Vector3(-4.2 + k * 4.2, 4.85, -5.15))
		Prims.box(root, Vector3(1.0, 0.5, 0.04), Surf.color(Color(0.85, 0.7, 0.3), 0.8), Vector3(-4.2 + k * 4.2, 3.4, -5.14))
	for cx in [-2.6, 2.6]:
		var ch := Node3D.new()
		ch.position = Vector3(cx, 4.8, 0.3)
		root.add_child(ch)
		Prims.torus(ch, 0.85, 0.92, Surf.iron(), Vector3.ZERO)
		for k in range(8):
			var a := TAU * float(k) / 8.0
			Furnish.candle(ch, Vector3(cos(a) * 0.88, 0.02, sin(a) * 0.88), 0.2)
		Prims.cyl(ch, 0.012, 0.012, 1.6, Surf.iron(), Vector3(0, 0.8, 0), Vector3.ZERO, 4)
		var cl := OmniLight3D.new()
		cl.light_color = Color(1.0, 0.8, 0.5)
		cl.light_energy = 0.8
		cl.omni_range = 8.0
		cl.position = Vector3(0, 0.4, 0)
		ch.add_child(cl)
	var steel := Surf.color(Color(0.55, 0.57, 0.6), 0.35, 0.85)
	for sx in [-1.0, 1.0]:   # suits of armour either side of the door
		var ar := Node3D.new()
		ar.position = Vector3(sx * 3.4, 0, 4.7)
		root.add_child(ar)
		Prims.cyl(ar, 0.28, 0.28, 0.5, stone, Vector3(0, 0.25, 0), Vector3.ZERO, 8, false, true)
		Prims.cyl(ar, 0.16, 0.14, 0.4, steel, Vector3(0, 0.7, 0), Vector3.ZERO, 8)
		Prims.cyl(ar, 0.22, 0.17, 0.55, steel, Vector3(0, 1.1, 0), Vector3.ZERO, 8)
		Prims.sph(ar, 0.13, steel, Vector3(0, 1.55, 0))
		Prims.box(ar, Vector3(0.2, 0.04, 0.04), Surf.color(Color(0.05, 0.05, 0.05)), Vector3(0, 1.57, 0.12))
		Prims.box(ar, Vector3(0.04, 1.9, 0.04), Surf.p("oak"), Vector3(sx * 0.3, 1.2, 0))
		Prims.cyl(ar, 0.0, 0.05, 0.25, steel, Vector3(sx * 0.3, 2.27, 0), Vector3.ZERO, 6)
	Furnish.chest(root, Vector3(-6.4, 0, 3.8), 90.0, Vector3(1.1, 0.55, 0.55))
	Furnish.chest(root, Vector3(6.4, 0, 3.8), -90.0, Vector3(1.1, 0.55, 0.55))
	# two guest beds along the east wall of the hall
	Furnish.bed(root, Vector3(6.55, 0, 1.5), 0.0, Color(0.45, 0.1, 0.14))
	Furnish.bed(root, Vector3(6.55, 0, -0.6), 0.0, Color(0.15, 0.25, 0.45))
	return root
