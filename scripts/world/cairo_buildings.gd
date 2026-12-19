extends RefCounted
## Buildings for Almaliq, 1345 -- a Chagatai Khanate Silk Road city in
## Khorezm/Transoxianan style: thick, tall, mostly BLANK mud-brick walls in
## a pale sun-dried adobe tan (Surf "mudbrick_almaliq" -- a neutral, less
## saturated tone than both "plaster_ochre" and "plaster_cream" from the
## other two levels, with the turquoise/terracotta tilework trim carrying
## all the color contrast against it), deep REAL recessed iwan portals (a genuine carved-in void with shadow,
## not a surface rib) banded in turquoise/terracotta, a handful of tiny
## deep-set punched windows, flat parapet-topped roofs, LARGE ribbed
## turquoise domes that clear the roofline as a real skyline silhouette,
## and one massively tall banded minaret that dominates the whole city's
## skyline. This is the second structural pass: the first pass (which only
## glued trim onto the same generic shell()-built boxes used everywhere
## else) didn't read as a different city when walked through at eye level,
## so this pass changes the actual mass, height, proportions and wall
## character -- see `shell()`'s PortalRecess for the headline change, and
## `courtyard_house()`/`granary()`/`caravanserai_corner()` for genuinely
## different building silhouettes instead of "box + flat roof + portal"
## repeated everywhere.
##
## Function names and call signatures below are kept identical to the prior
## pass wherever a call site in cairo_decor.gd or cairo_souk.gd depends on
## them (shell(), flat_roof(), tile_band(), string_course(), door_leaf(),
## awning(), dry_fountain(), grave_marker(), street_lamp(), palm(),
## fig_tree(), lane_strip(), potted_plant(), garden_plot(), vine_wall(),
## terrace_dais(), mosque(), clinic(), bakery(), courtyard_house(),
## loom_house(), abandoned_house(), guardpost(), gate(),
## caravanserai_corner(), crier_post(), workshop(), house(), hammam(),
## zawiya(), granary()) -- only their internals, footprints-at-the-same-
## world-coordinates, and visual style changed; none of their external
## footprints grew, so boundary.gd's wall and every hand-placed NPC/clue
## position in Village_Secret.tscn stay valid without moving.

const Surf := preload("res://scripts/world/surf.gd")
const Prims := preload("res://scripts/world/prims.gd")
const Furnish := preload("res://scripts/world/furnish.gd")

const T: float = 0.42          # wall thickness -- thick and monolithic
const FLOOR_Y: float = 0.012
## How far a real iwan portal niche is carved back into the wall mass
## (a genuine void with shadow, not a decorative rib on a flat face).
const RECESS_DEPTH: float = 0.5

# Khorezmian tilework palette -- turquoise and terracotta banding, the
# signature color pair of Khiva/Khorezm minarets, portals and domes.
const TURQUOISE := Color(0.16, 0.55, 0.52)
const TURQUOISE_LIGHT := Color(0.27, 0.68, 0.62)
const TERRACOTTA := Color(0.72, 0.38, 0.22)
const TERRACOTTA_DARK := Color(0.52, 0.27, 0.15)
const DEEP_BLUE := Color(0.13, 0.3, 0.48)


static func turquoise_mat() -> StandardMaterial3D:
	return Surf.color(TURQUOISE, 0.4)


static func terracotta_mat() -> StandardMaterial3D:
	return Surf.color(TERRACOTTA, 0.85)


# ---------------------------------------------------------------------
# Generic mud-brick shell: CSG walls with a walk-through doorway on the
# local +z ("south") face, a hollow interior, a floor, and a warm
# interior light. Every enclosed building below is built on this.
# ---------------------------------------------------------------------
static func shell(parent: Node3D, origin: Vector3, yaw_deg: float, size: Vector3, wall_mat: Material,
		inner_mat: Material, door_w: float, door_h: float, door_x: float = 0.0,
		floor_mat: Material = null, light: float = 0.4) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	root.position = origin
	root.rotation_degrees = Vector3(0, yaw_deg, 0)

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

	# A REAL recessed iwan niche: a deep notch subtracted out of the solid
	# wall mass around the doorway, open to the sky up near the roofline,
	# so from outside you see a genuine shadowed void with real depth (the
	# recess's own back/side faces, painted near-black to read as shadow)
	# instead of a decorative rib glued flush to the flat face. The actual
	# walk-through cut (below) sits at the BACK of this niche, not at the
	# outer wall face, so the doorway itself reads as set deep inside the
	# wall's own thickness.
	var recess_w := door_w + 1.1
	var recess_h := clampf(size.y - 0.3, door_h + 0.9, size.y - 0.15)
	var recess := CSGBox3D.new()
	recess.name = "PortalRecess"
	recess.material = Surf.color(Color(0.09, 0.065, 0.05), 0.95)
	recess.operation = CSGShape3D.OPERATION_SUBTRACTION
	recess.size = Vector3(recess_w, recess_h, RECESS_DEPTH + 0.08)
	recess.position = Vector3(door_x, recess_h * 0.5 - size.y * 0.5, size.z * 0.5 - RECESS_DEPTH * 0.5 + 0.04)
	wall.add_child(recess)

	var door := CSGBox3D.new()
	door.name = "Door"
	door.material = wall_mat
	door.operation = CSGShape3D.OPERATION_SUBTRACTION
	var dh := door_h + 0.15
	door.size = Vector3(door_w, dh, T + 0.8)
	door.position = Vector3(door_x, dh * 0.5 - size.y * 0.5, size.z * 0.5 - RECESS_DEPTH - T * 0.5 + 0.1)
	wall.add_child(door)

	Prims.floor_quad(root, Vector2(size.x - T * 2.0 - 0.02, size.z - T * 2.0 - 0.02),
			floor_mat if floor_mat else Surf.p("flagstone_warm"), Vector3(0, FLOOR_Y, 0))

	# The banded turquoise/terracotta pointed-arch portal trim itself now
	# sits INSIDE the recess (at its back plane), not flush with the outer
	# face, so the whole arch reads as standing in shadow rather than
	# painted on the facade. The rise is capped against the recess's own
	# remaining headroom (with a 0.2m margin) so it never pokes through
	# the roof on the squatter buildings.
	var door_arch_w := door_w + 0.3
	var door_arch_rise := clampf(door_arch_w * 0.42, 0.3, recess_h - dh - 0.2)
	iwan_portal(root, Vector3(door_x, dh, size.z * 0.5 - RECESS_DEPTH + 0.06), door_arch_w, Surf.p("rubble_warm"), door_arch_rise, 0.14)

	if light > 0.0:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.88, 0.68)
		l.light_energy = light
		l.omni_range = maxf(size.x, size.z) * 0.9
		l.position = Vector3(0, size.y - 0.7, 0)
		root.add_child(l)
	return root


## A flat roof slab with a low mud-brick parapet lip -- the skyline's flat
## roofline, instead of a pitched tile roof.
static func flat_roof(root: Node3D, size: Vector3, mat: Material, overhang: float = 0.3, parapet_h: float = 0.3) -> void:
	var pw := size.x + overhang * 2.0
	var pl := size.z + overhang * 2.0
	Prims.box(root, Vector3(pw, 0.18, pl), mat, Vector3(0, size.y + 0.09, 0), Vector3.ZERO, false, true)
	for sx in [-1.0, 1.0]:
		Prims.box(root, Vector3(0.12, parapet_h, pl), mat, Vector3(sx * (pw * 0.5 - 0.06), size.y + 0.18 + parapet_h * 0.5, 0))
	for sz in [-1.0, 1.0]:
		Prims.box(root, Vector3(pw, parapet_h, 0.12), mat, Vector3(0, size.y + 0.18 + parapet_h * 0.5, sz * (pl * 0.5 - 0.06)))


## A deep iwan portal: a banded pointed-arch niche standing proud of the
## wall above an opening -- two raking terracotta/mudbrick ribs meeting at
## a peaked keystone (the Khorezmian horseshoe/pointed-arch silhouette),
## traced by a thinner turquoise accent rib just outside each one, plus a
## turquoise header band across the springline suggesting the rectangular
## frame the whole niche is recessed into. `pos` is the opening's
## springline (the top of the rectangular opening below); the arch rises
## from there. The actual walk-through cut stays a plain rectangle (cut in
## `shell()`); this is what makes it read as a framed portal from outside
## instead of a bare rectangular hole in a flat wall.
static func iwan_portal(root: Node3D, pos: Vector3, w: float, mat: Material,
		rise: float = -1.0, depth: float = 0.16, trim_mat: Material = null) -> void:
	var arch_h: float = rise if rise > 0.0 else w * 0.42
	var tcol: Material = trim_mat if trim_mat else turquoise_mat()
	var len := sqrt(pow(w * 0.5, 2.0) + arch_h * arch_h)
	var ang := rad_to_deg(atan2(w * 0.5, arch_h))
	for sx in [-1.0, 1.0]:
		Prims.box(root, Vector3(0.16, len, depth), mat,
				pos + Vector3(sx * w * 0.25, arch_h * 0.5, 0), Vector3(0, 0, sx * ang))
		# Thin turquoise accent inlay tracing just outside the main rib --
		# offset outward (not flush) so the two bands never share a
		# coincident face.
		Prims.box(root, Vector3(0.05, len, depth + 0.02), tcol,
				pos + Vector3(sx * (w * 0.25 + 0.1), arch_h * 0.5, 0), Vector3(0, 0, sx * ang))
	Prims.box(root, Vector3(0.3, 0.3, depth + 0.04), mat, pos + Vector3(0, arch_h, 0))
	Prims.box(root, Vector3(0.12, 0.12, depth + 0.06), tcol, pos + Vector3(0, arch_h, 0.015))
	# Turquoise header band across the whole width at the springline,
	# suggesting the rectangular frame the arch niche sits inside.
	Prims.box(root, Vector3(w + 0.5, 0.12, depth + 0.03), tcol, pos)


## A geometric tile band -- alternating turquoise/terracotta blocks running
## along a wall's base, the simplest readable version of Khorezmian
## checker tile banding. Runs along the local +z ("front") face only,
## centred under the doorway, at the given height and z-offset (normally
## just proud of the wall face).
static func tile_band(root: Node3D, w: float, y: float, z: float,
		mat_a: Material, mat_b: Material, tile: float = 0.4) -> void:
	var count := maxi(2, int(w / tile))
	for i in range(count):
		var x := -w * 0.5 + w * (float(i) + 0.5) / float(count)
		Prims.box(root, Vector3(w / float(count) - 0.02, 0.22, 0.05), mat_a if i % 2 == 0 else mat_b, Vector3(x, y, z))


## A projecting horizontal string-course -- a thin band standing a little
## proud of the whole wall face, running the building's full width and
## depth, marking a storey line.
static func string_course(root: Node3D, size: Vector3, mat: Material, y: float, proj: float = 0.06) -> void:
	Prims.box(root, Vector3(size.x + proj * 2.0, 0.1, size.z + proj * 2.0), mat, Vector3(0, y, 0))


## A stepped brick-merlon cornice ("kungura"), the Khorezmian equivalent of
## a corbelled cornice: a row of small stepped, pyramidal merlons standing
## on a thin base band -- the signature cresting along Khivan roof edges
## and portal tops, instead of carved muqarnas honeycomb cells. `pos` is
## the cornice's own base-band center at the wall face; `yaw_deg` should
## match the wall it dresses so the merlons stand upright and face outward.
static func kungura_cresting(root: Node3D, pos: Vector3, w: float, mat: Material,
		yaw_deg: float = 0.0, merlon_w: float = 0.42) -> void:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees = Vector3(0, yaw_deg, 0)
	root.add_child(holder)
	Prims.box(holder, Vector3(w + 0.2, 0.12, 0.22), mat, Vector3(0, 0.06, 0.05))
	var count := maxi(3, int(w / merlon_w))
	for i in range(count):
		var x := -w * 0.5 + w * (float(i) + 0.5) / float(count)
		for k in range(3):
			var s: float = 1.0 - float(k) * 0.26
			Prims.box(holder, Vector3(merlon_w * 0.75 * s, 0.1, 0.16), mat,
					Vector3(x, 0.12 + 0.1 * float(k) + 0.05, 0.14 - 0.02 * float(k)))


## A ribbed dome -- a sphere capped with thin radial ribs tracing meridian
## lines from apex to base, the Khorezmian ribbed/fluted turquoise dome
## silhouette (Khiva's mausoleums and mosques), instead of a plain smooth
## dome. Each rib is a short chain of straight segments (the same curved-
## stack technique used for the palm trunk below) standing a hair proud of
## the sphere's own surface so the two never share a coincident face.
## `height_scale` flattens the dome (1.0 = full hemisphere, <1.0 squatter).
static func ribbed_dome(parent: Node3D, pos: Vector3, r: float, height_scale: float,
		dome_mat: Material, rib_mat: Material, ribs: int = 10) -> void:
	Prims.sph(parent, r, dome_mat, pos, Vector3(1.0, height_scale, 1.0))
	var segs := 4
	var proud := 1.015
	for i in range(ribs):
		var ang := TAU * float(i) / float(ribs)
		for s in range(1, segs + 1):
			var phi0 := (float(s - 1) / float(segs)) * (PI * 0.5)
			var phi1 := (float(s) / float(segs)) * (PI * 0.5)
			var p0 := pos + Vector3(sin(phi0) * cos(ang), cos(phi0) * height_scale, sin(phi0) * sin(ang)) * r * proud
			var p1 := pos + Vector3(sin(phi1) * cos(ang), cos(phi1) * height_scale, sin(phi1) * sin(ang)) * r * proud
			var d := p1 - p0
			var horiz := Vector2(d.x, d.z).length()
			var seg_len := d.length()
			if seg_len < 0.001:
				continue
			var pitch := -rad_to_deg(atan2(-d.y, horiz))
			var yaw := rad_to_deg(ang) - 90.0
			var mid := (p0 + p1) * 0.5
			Prims.box(parent, Vector3(0.05, 0.03, seg_len), rib_mat, mid, Vector3(pitch, yaw, 0))


## A tall banded minaret: a tapering mud-brick shaft wrapped in alternating
## turquoise/terracotta horizontal bands, a corbelled balcony ring, a small
## lantern chamber, and a ribbed turquoise dome cap with an iron finial --
## the single tallest, most visually distinct landmark in the city, after
## Khiva/Khorezm's great minarets.
static func minaret(parent: Node3D, pos: Vector3, height: float = 22.0, base_r: float = 1.05) -> void:
	var mud := Surf.p("plaster_ochre")
	var turquoise := turquoise_mat()
	var terracotta := terracotta_mat()

	var plinth_h := height * 0.1
	Prims.cyl(parent, base_r * 1.2, base_r * 1.35, plinth_h, mud, pos + Vector3(0, plinth_h * 0.5, 0), Vector3.ZERO, 14, false, true)

	var shaft_h := height * 0.68
	var shaft_base_r := base_r * 1.05
	var shaft_top_r := base_r * 0.6
	Prims.cyl(parent, shaft_top_r, shaft_base_r, shaft_h, mud, pos + Vector3(0, plinth_h + shaft_h * 0.5, 0), Vector3.ZERO, 14, false, true)

	# Alternating turquoise/terracotta bands wrapping the tapering shaft,
	# each ring's radius matched to (and standing a hair proud of) the
	# shaft's own radius at that height so the bands read as tilework
	# wrapped around the mud-brick core rather than floating free of it.
	var bands := 9
	for i in range(bands):
		var t0 := float(i) / float(bands)
		var t1 := float(i + 1) / float(bands)
		var y0 := plinth_h + shaft_h * t0
		var y1 := plinth_h + shaft_h * t1
		var r0: float = lerpf(shaft_base_r, shaft_top_r, t0) + 0.018
		var r1: float = lerpf(shaft_base_r, shaft_top_r, t1) + 0.018
		var band_mat := turquoise if i % 2 == 0 else terracotta
		Prims.cyl(parent, r1, r0, y1 - y0, band_mat, pos + Vector3(0, (y0 + y1) * 0.5, 0), Vector3.ZERO, 14)

	# Corbelled balcony ring under the lantern.
	var balcony_y := plinth_h + shaft_h
	Prims.cyl(parent, shaft_top_r * 0.92, shaft_top_r * 0.92, 0.12, mud, pos + Vector3(0, balcony_y + 0.06, 0), Vector3.ZERO, 14)
	var gallery_r := base_r * 1.3
	Prims.cyl(parent, gallery_r, gallery_r, 0.16, Surf.p("ashlar_pale"), pos + Vector3(0, balcony_y + 0.22, 0), Vector3.ZERO, 14)

	# Lantern chamber with small dark arched-opening suggestions.
	var lantern_h := height * 0.14
	var lantern_r := base_r * 0.52
	var lantern_y := balcony_y + 0.3 + lantern_h * 0.5
	Prims.cyl(parent, lantern_r, lantern_r, lantern_h, mud, pos + Vector3(0, lantern_y, 0), Vector3.ZERO, 12, false, true)
	var dark := Surf.color(Color(0.05, 0.04, 0.04), 0.9)
	for i in range(8):
		var ang := TAU * float(i) / 8.0
		Prims.box(parent, Vector3(0.18, lantern_h * 0.55, 0.05), dark,
				pos + Vector3(cos(ang) * lantern_r, lantern_y, sin(ang) * lantern_r),
				Vector3(0, rad_to_deg(ang) + 90.0, 0))

	# Ribbed turquoise dome cap with iron finial.
	var dome_y := balcony_y + 0.3 + lantern_h + 0.04
	var dome_r := lantern_r * 1.08
	ribbed_dome(parent, pos + Vector3(0, dome_y, 0), dome_r, 0.85, turquoise, terracotta, 10)
	Prims.cyl(parent, 0.03, 0.03, 0.55, Surf.iron(), pos + Vector3(0, dome_y + dome_r * 0.85 + 0.27, 0))


## A small, deep-set punched window: a recessed wood shutter panel set well
## back from the wall face inside a plain mud-brick reveal, instead of an
## ornate lattice screen. Cuts a real opening through the wall (when
## `parent` is a `shell()`-built room, i.e. has a "Wall" CSGBox3D child --
## true at every call site below), and adds a small warm light behind the
## shutter, tagged into "night_lights" like every other lamp in the level.
## The frame reaches a clear 7-9cm beyond the cut's own edge on every side
## (never flush with it), avoiding the jamb/cutout Z-fighting bug this
## codebase has hit before.
static func punched_window(parent: Node3D, pos: Vector3, yaw_deg: float, w: float = 0.45, h: float = 0.58) -> void:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees = Vector3(0, yaw_deg, 0)
	parent.add_child(holder)
	var frame := Surf.p("rubble_warm")
	var shutter := Surf.p("oak")
	# Recessed shutter panel, set back from the wall face.
	Prims.box(holder, Vector3(w * 0.82, h * 0.82, 0.04), shutter, Vector3(0, 0, -0.1))
	for sx in [-1.0, 1.0]:
		Prims.box(holder, Vector3(0.07, h + 0.12, 0.06), frame, Vector3(sx * (w * 0.5 + 0.065), 0, 0.01))
	Prims.box(holder, Vector3(w + 0.14, 0.07, 0.06), frame, Vector3(0, h * 0.5 + 0.06, 0.01))
	Prims.box(holder, Vector3(w + 0.2, 0.08, 0.1), frame, Vector3(0, -h * 0.5 - 0.07, 0.03))

	var wall := parent.get_node_or_null("Wall") as CSGShape3D
	if wall:
		var cut := CSGBox3D.new()
		cut.name = "WindowCut"
		cut.operation = CSGShape3D.OPERATION_SUBTRACTION
		cut.size = Vector3(w - 0.08, h - 0.08, 0.9)
		cut.position = Vector3(pos.x, pos.y - wall.position.y, pos.z)
		cut.rotation_degrees = Vector3(0, yaw_deg, 0)
		wall.add_child(cut)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.82, 0.5)
		l.light_energy = 0.4
		l.omni_range = 1.6
		l.position = Vector3(0, 0, -0.3)
		holder.add_child(l)
		l.add_to_group("night_lights")
		l.visible = false


## A simple wooden door leaf swung open against the wall, with mud-brick
## jambs. `chained` adds a rusted length of chain across it (the
## abandoned house).
static func door_leaf(root: Node3D, size: Vector3, door_w: float, door_h: float, door_x: float,
		leaf_mat: Material, open: bool = true, chained: bool = false) -> void:
	# Set back by the same RECESS_DEPTH as shell()'s own door cut, so the
	# door leaf and jambs sit at the real back plane of the iwan niche,
	# deep in shadow, instead of floating at the outer wall face while the
	# actual opening is recessed behind them.
	var hz := size.z * 0.5 - RECESS_DEPTH
	var holder := Node3D.new()
	holder.position = Vector3(door_x, 0, hz)
	root.add_child(holder)
	var jamb := Surf.p("rubble_warm")
	# Inner face must land a little inside the solid pier, not exactly on
	# the door cutout's own edge (door_w/2) -- otherwise it shares a
	# coincident, same-facing surface with the CSG cut and Z-fights.
	for sx in [-1.0, 1.0]:
		Prims.box(holder, Vector3(0.22, door_h, 0.2), jamb, Vector3(sx * (door_w * 0.5 + 0.13), door_h * 0.5, 0.05), Vector3.ZERO, true)
	Prims.box(holder, Vector3(door_w + 0.6, 0.22, 0.22), jamb, Vector3(0, door_h + 0.11, 0.05))
	var pivot := Node3D.new()
	pivot.position = Vector3(-door_w * 0.5 + 0.02, 0, 0.08)
	pivot.rotation_degrees = Vector3(0, -95.0 if open else 0.0, 0)
	holder.add_child(pivot)
	Prims.box(pivot, Vector3(door_w * 0.95, door_h - 0.1, 0.06), leaf_mat, Vector3(door_w * 0.475, (door_h - 0.1) * 0.5, 0))
	if chained:
		Prims.torus(holder, 0.02, 0.05, Surf.iron(), Vector3(0, door_h * 0.45, 0.07), Vector3(90, 0, 0))
		Prims.box(holder, Vector3(0.03, 0.03, door_w * 0.8), Surf.iron(), Vector3(0, door_h * 0.45, 0.12), Vector3(0, 0, 25))


## A cloth awning on two posts -- striped canvas over a souk stall or a
## shaded courtyard corner. Geometry unchanged from the prior pass (already
## generic, not Mamluk-specific); the striped-canopy market stall look
## reads just as well over a Silk Road bazaar.
static func awning(parent: Node3D, pos: Vector3, yaw_deg: float, w: float = 2.0, d: float = 1.2,
		color: Color = Color(0.7, 0.35, 0.25)) -> void:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees = Vector3(0, yaw_deg, 0)
	parent.add_child(holder)
	var mat := Surf.color(color, 0.95)
	var stripe := Surf.color(color.lightened(0.3), 0.95)

	var canopy_y := 2.1
	var canopy_th := 0.04
	var tilt_deg := -18.0
	var canopy_z := d * 0.5 - 0.1
	for i in range(5):
		var x := -w * 0.5 + w * (float(i) + 0.5) / 5.0
		Prims.box(holder, Vector3(w / 5.0 - 0.02, canopy_th, d), mat if i % 2 == 0 else stripe,
				Vector3(x, canopy_y, canopy_z), Vector3(tilt_deg, 0, 0))

	var tilt_rad := deg_to_rad(tilt_deg)
	var half_th := canopy_th * 0.5
	var half_d := d * 0.5
	var underside_at_front := canopy_y + (-half_th * cos(tilt_rad) - half_d * sin(tilt_rad))
	var pole_h := underside_at_front + 0.02
	for sx in [-1.0, 1.0]:
		Prims.cyl(holder, 0.04, 0.05, pole_h, Surf.p("oak"), Vector3(sx * w * 0.48, pole_h * 0.5, d - 0.1), Vector3.ZERO, 6, false, true)


## A dry, cracked fountain basin -- no water, in keeping with an abandoned
## house whose well has gone untended.
static func dry_fountain(parent: Node3D, pos: Vector3, r: float = 1.1) -> void:
	var stone := Surf.p("ashlar_pale")
	Prims.cyl(parent, r, r, 0.4, stone, pos + Vector3(0, 0.2, 0), Vector3.ZERO, 12, false, true)
	Prims.cyl(parent, r - 0.15, r - 0.15, 0.3, Surf.p("flagstone"), pos + Vector3(0, 0.42, 0), Vector3.ZERO, 12)
	Prims.cyl(parent, 0.18, 0.22, 0.9, stone, pos + Vector3(0, 0.85, 0), Vector3.ZERO, 8)


## An upright grave stela -- a tall, narrow, weathered stone marker (plain
## or rounded-top), used across both the Mamluk and Central Asian Islamic
## tradition alike, so kept visually as-is from the prior pass. A cool
## grey-green tint keeps it distinct from the warm sandy ground paving.
static func grave_marker(parent: Node3D, pos: Vector3, yaw: float = 0.0, k: int = 0) -> void:
	var stone := Surf.p("ashlar_grey", Color(0.88, 0.95, 0.86))
	var h: float = 0.85 + (float(k % 5) / 4.0) * 0.45    # 0.85m .. 1.3m tall
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees = Vector3(randf_range(-5.0, 5.0), yaw, randf_range(-7.0, 7.0))
	parent.add_child(holder)
	if k % 2 == 0:
		Prims.box(holder, Vector3(0.42, h, 0.13), stone, Vector3(0, h * 0.5, 0), Vector3.ZERO, true, true)
	else:
		var slab_h := h - 0.21
		Prims.box(holder, Vector3(0.42, slab_h, 0.13), stone, Vector3(0, slab_h * 0.5, 0), Vector3.ZERO, true, true)
		Prims.cyl(holder, 0.21, 0.21, 0.13, stone, Vector3(0, slab_h, 0), Vector3(90, 0, 0), 12, true, true)
	Prims.sph(holder, 0.42, Surf.p("earth_floor"), Vector3(0, 0.03, 0), Vector3(1.0, 0.18, 0.75))


## A squat lantern post, its flame tagged for the day/night lamp toggle.
static func street_lamp(parent: Node3D, pos: Vector3) -> void:
	Prims.cyl(parent, 0.04, 0.05, 1.8, Surf.p("oak"), pos + Vector3(0, 0.9, 0), Vector3.ZERO, 6, false, true)
	Prims.flame(parent, pos + Vector3(0, 1.85, 0), 0.6, 4.0, 0.05, "night_lights")


## A slender poplar: a tall, mostly straight trunk and a narrow, columnar
## crown of upswept green blades -- the avenue tree of Central Asian oasis
## cities and caravan roads (Khorezm, Transoxiana), replacing the previous
## date-palm silhouette that read as Mamluk Cairo/Nile-valley rather than
## the Silk Road. Kept under the same function name (`palm`) since
## cairo_decor.gd's call sites depend on that signature; only the visual
## style changed -- this reads as a Lombardy-poplar-like column, not a
## frond-fan palm.
static func palm(parent: Node3D, pos: Vector3, h: float = 4.5) -> void:
	var trunk_mat := Surf.color(Color(0.42, 0.36, 0.28), 0.9)
	var band_mat := Surf.color(Color(0.32, 0.27, 0.2), 0.85)
	var leaf_mat := Surf.color(Color(0.3, 0.46, 0.24), 0.8)
	var leaf_mat_b := Surf.color(Color(0.24, 0.4, 0.2), 0.8)

	# A near-straight trunk, five stacked tapering segments with a thin
	# banding ring at each joint, and only a slight lean -- a poplar's
	# trunk is far straighter than a leaning date palm's.
	var lean_dir := randf_range(0.0, 360.0)
	var lean_amt := randf_range(2.0, 5.0)
	var segs := 5
	var trunk_h := h * 0.55
	var seg_h := trunk_h / float(segs)
	var cursor := pos
	for i in range(segs):
		var t0 := float(i) / float(segs)
		var t1 := float(i + 1) / float(segs)
		var tilt_mid := lean_amt * (t0 + t1) * 0.5
		var rot := Vector3(tilt_mid, lean_dir, 0)
		var dir: Vector3 = Basis.from_euler(Vector3(deg_to_rad(tilt_mid), deg_to_rad(lean_dir), 0)) * Vector3.UP
		var r0: float = lerpf(0.16, 0.06, t0)
		var r1: float = lerpf(0.16, 0.06, t1)
		var mid := cursor + dir * (seg_h * 0.5)
		Prims.cyl(parent, r1, r0, seg_h, trunk_mat, mid, rot, 8, false, true)
		Prims.cyl(parent, r0 + 0.01, r0 + 0.01, 0.04, band_mat, cursor, Vector3(lean_amt * t0, lean_dir, 0), 8)
		cursor += dir * seg_h
	var top := cursor

	# A tall, narrow columnar crown: stacked, slightly overlapping lobes
	# of green rather than a fanned-out frond canopy, giving the upswept
	# poplar silhouette.
	var crown_h := h - trunk_h
	var lobes := 6
	for k in range(lobes):
		var t := float(k) / float(lobes - 1)
		var cy := top + Vector3(0, crown_h * t, 0)
		var lobe_r := lerpf(0.75, 0.22, t) * randf_range(0.85, 1.05)
		var mat := leaf_mat if k % 2 == 0 else leaf_mat_b
		Prims.sph(parent, lobe_r, mat, cy + Vector3(0, lobe_r * 0.3, 0), Vector3(1.0, 1.3, 1.0))


## A short straight stretch of worn walkway between two points -- a thin
## flat strip laid a hair above the ground so it reads as packed earth (or
## flagstone, with `stone = true`) trodden between two neighbouring
## buildings.
static func lane_strip(parent: Node3D, a: Vector2, b: Vector2, width: float, stone: bool = false) -> void:
	# Packed sand/earth for every lane -- `stone` now picks the lighter,
	# more trodden packed-sand tone instead of a cobblestone/flagstone
	# pattern, so the ground never reads as the other levels' stone paving.
	var mat := Surf.p("sand_packed") if stone else Surf.p("dirt")
	var d := b - a
	var mid := (a + b) * 0.5
	var yaw := -rad_to_deg(d.angle())
	Prims.box(parent, Vector3(d.length() + 0.1, 0.03, width), mat, Vector3(mid.x, 0.016, mid.y), Vector3(0, yaw, 0))


## A broadleaf fruit/shade tree (apricot or mulberry, both common in
## Central Asian courtyards and oasis lanes) -- a round, slightly lumpy
## canopy of two overlapping spheres on a short leaning trunk.
static func fig_tree(parent: Node3D, pos: Vector3, h: float = 3.2) -> void:
	var trunk_mat := Surf.color(Color(0.42, 0.33, 0.22), 0.9)
	var leaf_mat := Surf.color(Color(0.26, 0.4, 0.2), 0.85)
	Prims.cyl(parent, 0.1, 0.15, h, trunk_mat, pos + Vector3(0, h * 0.5, 0), Vector3(0, 0, randf_range(-4.0, 4.0)), 7, false, true)
	var top := pos + Vector3(0, h, 0)
	Prims.sph(parent, h * 0.42, leaf_mat, top, Vector3(1.0, 0.8, 1.0))
	Prims.sph(parent, h * 0.3, leaf_mat, top + Vector3(h * 0.22, h * 0.08, h * 0.1), Vector3(1.0, 0.75, 1.0))
	Prims.sph(parent, h * 0.26, leaf_mat, top + Vector3(-h * 0.2, -h * 0.02, -h * 0.12), Vector3(1.0, 0.75, 1.0))


## A small potted plant beside a doorway -- a squat clay pot with a few
## stylised flower heads.
static func potted_plant(parent: Node3D, pos: Vector3, petal_color: Color = Color(0.55, 0.3, 0.18)) -> void:
	var clay := Surf.color(Color(0.62, 0.38, 0.24), 0.85)
	Prims.cyl(parent, 0.14, 0.18, 0.26, clay, pos + Vector3(0, 0.13, 0), Vector3.ZERO, 10, false, true)
	Prims.cyl(parent, 0.15, 0.15, 0.03, clay, pos + Vector3(0, 0.27, 0), Vector3.ZERO, 10)
	for k in 3:
		var ang := TAU * float(k) / 3.0 + randf_range(-0.2, 0.2)
		Prims.flower(parent, pos + Vector3(cos(ang) * 0.06, 0.26, sin(ang) * 0.06), petal_color, 0.07, randf_range(0.14, 0.22))


## A small walled garden plot -- a low mud-brick kerb around a patch of
## dark tilled earth with a couple of potted plants.
static func garden_plot(parent: Node3D, pos: Vector3, size: Vector2 = Vector2(1.6, 1.2), yaw_deg: float = 0.0) -> void:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees = Vector3(0, yaw_deg, 0)
	parent.add_child(holder)
	var kerb := Surf.p("rubble_warm")
	Prims.box(holder, Vector3(size.x, 0.14, size.y), kerb, Vector3(0, 0.07, 0), Vector3.ZERO, false, true)
	Prims.box(holder, Vector3(size.x - 0.18, 0.1, size.y - 0.18), Surf.p("earth_floor"), Vector3(0, 0.1, 0))
	potted_plant(holder, Vector3(-size.x * 0.3, 0, size.y * 0.25), Color(0.5, 0.28, 0.16))
	potted_plant(holder, Vector3(size.x * 0.28, 0, -size.y * 0.2), Color(0.45, 0.32, 0.5))


## Climbing vines on a wall face -- a scatter of thin green blades running
## up a flat panel, for an abandoned or long-untended wall.
static func vine_wall(parent: Node3D, pos: Vector3, yaw_deg: float, h: float = 2.0, w: float = 1.1) -> void:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees = Vector3(0, yaw_deg, 0)
	parent.add_child(holder)
	var vine_mat := Surf.color(Color(0.2, 0.34, 0.16), 0.8)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(pos.x * 71.0 + pos.z * 113.0 + h * 17.0)
	for i in range(int(h * 2.2)):
		var x := rng.randf_range(-w * 0.5, w * 0.5)
		var y := rng.randf_range(0.1, h)
		var s := rng.randf_range(0.12, 0.22)
		Prims.box(holder, Vector3(s, s * 1.6, 0.02), vine_mat, Vector3(x, y, 0.03), Vector3(0, 0, rng.randf_range(-20.0, 20.0)))
	Prims.box(holder, Vector3(w * 0.3, h, 0.03), vine_mat, Vector3(0, h * 0.5, 0.02))


## A low floor cushion/bolster for Persianate-style floor seating (used
## instead of European chairs/benches throughout the housing stock). A
## squat, slightly rounded box with a darker piped edge and a thin top
## accent stripe. Sits on the same y=0 floor baseline convention already
## used by every other floor prop in this file (chest, crate, sack...),
## so it doesn't introduce a new flush-coincidence with the floor quad
## (which sits a hair above, at FLOOR_Y) -- the cushion's own base simply
## continues the established non-flush convention.
static func cushion(parent: Node3D, pos: Vector3, yaw: float, color: Color, size: Vector2 = Vector2(0.5, 0.5)) -> void:
	var holder := _cushion_holder(parent, pos, yaw)
	var h := 0.16
	var mat := Surf.color(color, 0.92)
	var piping := Surf.color(color.darkened(0.3), 0.85)
	Prims.box(holder, Vector3(size.x, h, size.y), mat, Vector3(0, h * 0.5, 0))
	Prims.box(holder, Vector3(size.x + 0.02, 0.03, size.y + 0.02), piping, Vector3(0, 0.03, 0))
	Prims.box(holder, Vector3(size.x * 0.6, 0.02, size.y * 0.6), Surf.color(color.lightened(0.15), 0.9), Vector3(0, h + 0.005, 0))


static func _cushion_holder(parent: Node3D, pos: Vector3, yaw_deg: float) -> Node3D:
	var h := Node3D.new()
	h.position = pos
	h.rotation_degrees = Vector3(0, yaw_deg, 0)
	parent.add_child(h)
	return h


## A mihrab niche: the small prayer-direction (qibla) recess every mosque
## needs, built as a shallow dark backing panel (the shadowed recess) with
## a turquoise-trimmed pointed-arch crown (reusing `iwan_portal`'s arch
## geometry, the same Khorezmian pointed-arch silhouette as the building's
## own entrance portal, just smaller) and a terracotta/turquoise tile band
## at its base. `pos` is the niche's floor-level center on the qibla wall;
## the backing panel is set a real 0.1-0.15m proud of the wall's own inner
## face (passed as `wall_face_z`) so it never shares a coincident plane
## with the CSG wall mass behind it.
static func mihrab(root: Node3D, pos: Vector3, wall_face_z: float, w: float = 1.4, h: float = 2.1) -> void:
	var turquoise := turquoise_mat()
	var clearance := 0.13
	# Absolute z for the niche's own front face: pulled off the wall's
	# inner face by `clearance`, toward the room interior (+z if the wall
	# sits at negative z, -z if it sits at positive z).
	var niche_z: float = wall_face_z + (clearance if wall_face_z < 0.0 else -clearance)
	var inward_sign := 1.0 if wall_face_z < 0.0 else -1.0
	Prims.box(root, Vector3(w * 0.8, h, 0.05), Surf.color(Color(0.08, 0.065, 0.05), 0.95),
			Vector3(pos.x, pos.y + h * 0.5, niche_z), Vector3.ZERO, false, false)
	iwan_portal(root, Vector3(pos.x, pos.y + h, niche_z), w, Surf.p("rubble_warm"), w * 0.4, 0.1, turquoise)
	tile_band(root, w + 0.3, 0.42, niche_z + inward_sign * 0.06, turquoise, terracotta_mat(), 0.3)


# ---------------------------------------------------------------------
# Named buildings
# ---------------------------------------------------------------------

## A modest mosque/madrasa: a plain prayer hall, a ribbed turquoise dome
## over the mihrab end, and a tall banded minaret beside the entrance --
## the city's dignified centerpiece, not a spooky set-piece.
static func mosque(parent: Node3D, pos: Vector3, yaw: float = 0.0) -> Node3D:
	var wall := Surf.p("mudbrick_almaliq")
	var turquoise := turquoise_mat()
	var terracotta := terracotta_mat()
	var size := Vector3(10, 7.2, 9)
	var root := shell(parent, pos, yaw, size, wall, Surf.p("plaster_cream"), 3.0, 2.6, 0.0, Surf.p("flagstone_warm"), 0.5)
	door_leaf(root, size, 3.0, 2.6, 0.0, Surf.p("oak"), true, false)
	flat_roof(root, size, wall)
	# A LARGE ribbed dome, clearly bigger than the room it sits over,
	# rising well above the roofline as an unmistakable skyline silhouette
	# rather than a subtle cap.
	ribbed_dome(root, Vector3(0, size.y + 2.6, -2.0), 3.1, 0.82, turquoise, terracotta, 14)
	Prims.cyl(root, 0.1, 0.1, 0.8, Surf.iron(), Vector3(0, size.y + 7.6, -2.0))
	# The single tallest, loudest structure in the whole city -- visible
	# from any lane, any courtyard, any rooftop.
	minaret(root, Vector3(6.5, 0, 5.7), 24.0, 1.1)
	punched_window(root, Vector3(-3.3, 3.2, size.z * 0.5 - 0.02), 0.0, 0.5, 0.65)
	# Ornamentation: a turquoise/terracotta tile band across the entrance
	# facade's base, a projecting string-course marking the roofline, and
	# a kungura merlon cornice over the door -- the mosque is the level's
	# most dignified building, so it carries the fullest set.
	tile_band(root, 8.0, 0.4, size.z * 0.5 - 0.01, turquoise, terracotta)
	string_course(root, size, Surf.p("ashlar_pale"), size.y * 0.72)
	kungura_cresting(root, Vector3(0, size.y + 0.08, size.z * 0.5 - 0.04), 4.0, Surf.p("rubble_warm"), 0.0)
	# Interior: a mihrab niche set into the qibla (-z, back) wall under the
	# dome end, and three prayer rugs laid out facing it -- the prayer-hall
	# furnishing a mosque actually needs, instead of an empty plastered box.
	# Interior half-extent in z is (size.z - T*2)/2 = 4.08, so the wall's own
	# inner face sits at z=-4.08; the niche is set a real 0.13m proud of it.
	var qibla_wall_z := -(size.z * 0.5 - T)
	mihrab(root, Vector3(0, 0, qibla_wall_z), qibla_wall_z, 1.6, 2.6)
	for rx in [-1.3, 0.0, 1.3]:
		Furnish.rug(root, Vector3(rx, 0, -1.4), 0.0, Vector2(1.0, 2.0), Color(0.55, 0.15, 0.15))
	# The imam's own corner: a plain sleeping divan against the west wall at
	# the qibla end, well clear of the prayer rugs and the doorway.
	Furnish.divan(root, Vector3(-3.7, 0, -2.6), 0.0, Color(0.25, 0.3, 0.45), Vector2(0.9, 1.8))
	return root


## A hakim's modest clinic: one plastered room with a workbench and a
## shelf of bottled remedies.
static func clinic(parent: Node3D, pos: Vector3, yaw: float = 0.0) -> Node3D:
	var wall := Surf.p("mudbrick_almaliq")
	var size := Vector3(7, 5.0, 6)
	var root := shell(parent, pos, yaw, size, wall, Surf.p("plaster_cream"), 2.4, 2.2, 0.0, Surf.p("flagstone_warm"), 0.4)
	door_leaf(root, size, 2.4, 2.2, 0.0, Surf.p("oak"), true, false)
	flat_roof(root, size, wall)
	punched_window(root, Vector3(-2.6, 2.1, size.z * 0.5 - 0.02), 0.0, 0.45, 0.58)
	Furnish.table(root, Vector3(1.2, 0, -1.0), 0.0, Vector2(1.3, 0.7))
	Furnish.shelf(root, Vector3(-2.9, 0, -1.5), 90.0, 2.4, 3, "bottles")
	Furnish.stool(root, Vector3(0.3, 0, -1.6))
	# A hakim's herb stores and a couple of ceramic salve/herb jars by the
	# workbench, clear of the table/shelf/stool footprints above.
	Furnish.hanging_herbs(root, Vector3(1.6, 2.6, -1.8), 4, 0.3, 11)
	Furnish.jar(root, Vector3(2.3, 0, -0.4), Color(0.5, 0.35, 0.25), 0.22)
	Furnish.jar(root, Vector3(2.55, 0, -0.35), Color(0.45, 0.4, 0.3), 0.2)
	# The hakim's own divan in the front corner by the window, clear of the
	# shelf, the workbench and the doorway.
	Furnish.divan(root, Vector3(-2.0, 0, 1.0), 0.0, Color(0.25, 0.3, 0.4), Vector2(0.9, 1.8))
	return root


## A baker's room with a low oven and stacked firewood.
static func bakery(parent: Node3D, pos: Vector3, yaw: float = 0.0) -> Node3D:
	var wall := Surf.p("mudbrick_almaliq")
	var size := Vector3(6, 4.8, 5)
	var root := shell(parent, pos, yaw, size, wall, Surf.p("rubble_dark"), 2.2, 2.1, 0.0, Surf.p("flagstone_warm"), 0.5)
	door_leaf(root, size, 2.2, 2.1, 0.0, Surf.p("oak"), true, false)
	flat_roof(root, size, wall)
	Prims.cyl(root, 0.0, 0.7, 0.8, Surf.p("rubble_dark"), Vector3(-2.0, 0.4, -1.4), Vector3.ZERO, 10)
	Furnish.woodpile(root, Vector3(2.2, 0, -1.6), 0.0, 1.0, 2)
	# A kneading table with fresh loaves, and a sack of flour -- clear of
	# the oven, the woodpile, and the door's own swing path (door_x in
	# [-1.1, 1.1]).
	Furnish.table(root, Vector3(1.5, 0, 0.8), 0.0, Vector2(1.0, 0.6))
	Furnish.loaf(root, Vector3(1.3, 0.85, 0.9), 0.0, 0.09)
	Furnish.loaf(root, Vector3(1.65, 0.85, 0.72), 30.0, 0.08)
	Furnish.loaf(root, Vector3(1.7, 0.85, 1.02), -20.0, 0.085)
	Furnish.sack(root, Vector3(0.6, 0, -1.7), Color(0.85, 0.8, 0.65), 0.26)
	# The baker sleeps beside his oven for the warmth: a divan along the
	# west wall between the oven and the door.
	Furnish.divan(root, Vector3(-1.95, 0, 0.7), 0.0, Color(0.6, 0.45, 0.25), Vector2(0.9, 1.8))
	return root


## A two-tier, stepped-back courtyard house: a tall perimeter wall around
## an open-air courtyard (deliberately roofless), PLUS a real second-storey
## wing set back along the rear wall with its own low parapet terrace --
## a genuinely different massing silhouette from the plain single-storey
## `house()` box, not just the same shape re-textured. Used for Umm
## Kulthum's home. `size` is kept as the caller's perimeter footprint (so
## no call site needs to change), with the wall height itself raised to a
## tall, monolithic minimum regardless of what's passed in.
static func courtyard_house(parent: Node3D, pos: Vector3, yaw: float = 0.0, size: Vector3 = Vector3(8, 3.6, 8)) -> Node3D:
	size.y = maxf(size.y, 4.6)
	var wall := Surf.p("mudbrick_almaliq")
	var turquoise := turquoise_mat()
	var root := shell(parent, pos, yaw, size, wall, Surf.p("mudbrick_almaliq_dark"), 2.4, 2.2, 0.0, Surf.p("flagstone_warm"), 0.35)
	door_leaf(root, size, 2.4, 2.2, 0.0, Surf.p("oak"), true, false)
	punched_window(root, Vector3(-size.x * 0.5 + 0.5, 2.1, size.z * 0.5 - 0.02), 0.0, 0.45, 0.58)
	Furnish.rug(root, Vector3(0, 0, -size.z * 0.2), 0.0, Vector2(1.6, 2.2), Color(0.55, 0.22, 0.2))
	# Sleeping divan along the back wall, nudged forward on the smaller
	# footprint so it never pokes into the wall.
	var divan_z := maxf(-size.z * 0.3, -(size.z * 0.5 - T) + 1.1)
	Furnish.divan(root, Vector3(-size.x * 0.25, 0, divan_z), 0.0, Color(0.4, 0.25, 0.15), Vector2(0.9, 1.8))
	Furnish.chest(root, Vector3(size.x * 0.3, 0, -size.z * 0.3))
	Furnish.hanging_herbs(root, Vector3(size.x * 0.3, size.y - 0.3, 0.0), 5, 0.4, 7)
	tile_band(root, size.x * 0.75, 0.4, size.z * 0.5 - 0.04, turquoise, wall)
	# Persianate floor seating -- cushions rather than chairs -- set to
	# either side of the rug, clear of the bed and chest footprints.
	cushion(root, Vector3(size.x * 0.19, 0, -0.2), 15.0, Color(0.6, 0.28, 0.22))
	cushion(root, Vector3(-size.x * 0.2, 0, -0.2), -20.0, Color(0.5, 0.35, 0.5))

	# The second-storey wing: an inset upper room along the back (north,
	# -z local) wall, stepped back from both side walls, capped with its
	# own low parapet -- a real rooftop terrace, the two-tier silhouette
	# that makes this house read as a different building type from the
	# single-storey housing stock, not just a bigger version of the same
	# box.
	var wing_w := size.x * 0.5
	var wing_d := size.z * 0.4
	var wing_h := 2.5
	var wing_z := -size.z * 0.5 + wing_d * 0.5 + 0.4
	Prims.box(root, Vector3(wing_w, wing_h, wing_d), wall, Vector3(0, size.y + wing_h * 0.5, wing_z), Vector3.ZERO, false, true)
	Prims.box(root, Vector3(wing_w + 0.3, 0.16, wing_d + 0.3), wall, Vector3(0, size.y + wing_h + 0.08, wing_z))
	for sx in [-1.0, 1.0]:
		Prims.box(root, Vector3(0.12, 0.32, wing_d + 0.3), wall, Vector3(sx * (wing_w * 0.5 - 0.06), size.y + wing_h + 0.32, wing_z))
	Prims.box(root, Vector3(wing_w + 0.3, 0.32, 0.12), wall, Vector3(0, size.y + wing_h + 0.32, wing_z + wing_d * 0.5 + 0.09))
	return root


## Zaynab's loom house: a simple wooden loom frame and indigo dye vats.
static func loom_house(parent: Node3D, pos: Vector3, yaw: float = 0.0) -> Node3D:
	var wall := Surf.p("mudbrick_almaliq")
	var size := Vector3(7, 5.0, 6)
	var root := shell(parent, pos, yaw, size, wall, Surf.p("plaster_cream"), 2.3, 2.1, 0.0, Surf.p("flagstone_warm"), 0.4)
	door_leaf(root, size, 2.3, 2.1, 0.0, Surf.p("oak"), true, false)
	flat_roof(root, size, wall)
	punched_window(root, Vector3(2.6, 2.1, size.z * 0.5 - 0.02), 0.0, 0.45, 0.58)
	var loom := Node3D.new()
	loom.position = Vector3(-1.5, 0, -1.6)
	root.add_child(loom)
	for sx in [-1.0, 1.0]:
		Prims.box(loom, Vector3(0.08, 1.4, 0.08), Surf.p("oak"), Vector3(sx * 0.6, 0.7, 0))
	Prims.box(loom, Vector3(1.3, 0.06, 0.06), Surf.p("oak"), Vector3(0, 1.35, 0))
	Prims.box(loom, Vector3(1.1, 0.5, 0.02), Surf.color(Color(0.25, 0.32, 0.55), 0.9), Vector3(0, 0.75, 0.04))
	for i in 2:
		Furnish.barrel(root, Vector3(1.8 + i * 0.9, 0, -1.8), 0.6, 0.32, false)
		Prims.cyl(root, 0.29, 0.29, 0.02, Surf.color(Color(0.12, 0.15, 0.45, 0.9), 0.1), Vector3(1.8 + i * 0.9, 0.58, -1.8), Vector3.ZERO, 12)
	# The weaver's own stool at the loom, and a sack of raw wool/cotton
	# waiting to be spun and dyed.
	Furnish.stool(root, Vector3(-0.9, 0, -0.9))
	Furnish.sack(root, Vector3(0.6, 0, -0.5), Color(0.86, 0.84, 0.76), 0.24)
	# A divan against the east wall, in front of the dye vats.
	Furnish.divan(root, Vector3(2.2, 0, 0.8), 0.0, Color(0.2, 0.25, 0.5), Vector2(0.9, 1.8))
	return root


## An abandoned, once-grand courtyard house: the chained front door, a dry
## fountain in the empty courtyard, and the fallen rubble of a family that
## died or fled. The hidden cellar storeroom itself is built as literal
## scene nodes under SecretRoom in the level, not here.
static func abandoned_house(parent: Node3D, pos: Vector3, yaw: float = 0.0) -> Node3D:
	var wall := Surf.p("mudbrick_almaliq", Color(0.8, 0.82, 0.8))
	var size := Vector3(10, 4.2, 10)
	var root := shell(parent, pos, yaw, size, wall, Surf.p("rubble_warm"), 2.6, 2.3, 0.0, Surf.p("flagstone_warm"), 0.0)
	door_leaf(root, size, 2.6, 2.3, 0.0, Surf.p("plank_weathered"), true, true)
	dry_fountain(root, Vector3(0, 0, 0))
	Furnish.crate(root, Vector3(3.2, 0, 3.0))
	Prims.box(root, Vector3(0.5, 0.5, 0.5), Surf.p("rubble_warm"), Vector3(-3.5, 0.25, 2.0))
	Prims.box(root, Vector3(0.4, 0.3, 0.9), Surf.p("rubble_warm"), Vector3(-3.0, 0.15, -2.8), Vector3(0, 30, 0))
	return root


## A small guard post beside the city gate.
static func guardpost(parent: Node3D, pos: Vector3, yaw: float = 0.0) -> Node3D:
	var wall := Surf.p("mudbrick_almaliq_dark")
	var size := Vector3(5, 4.2, 5)
	var root := shell(parent, pos, yaw, size, wall, Surf.p("plaster_cream"), 2.0, 2.0, 0.0, Surf.p("flagstone_warm"), 0.4)
	door_leaf(root, size, 2.0, 2.0, 0.0, Surf.p("oak"), true, false)
	flat_roof(root, size, wall)
	Furnish.table(root, Vector3(0, 0, -1.4), 0.0, Vector2(1.2, 0.6))
	Furnish.bench(root, Vector3(1.5, 0, 0.6), 90.0, 1.1)
	# A watchman's divan along the west wall for whoever has the night shift.
	Furnish.divan(root, Vector3(-1.5, 0, 0.3), 0.0, Color(0.4, 0.2, 0.15), Vector2(0.9, 1.8))
	return root


## The city gate: two flanking mud-brick pylons, each carrying a turquoise-
## banded iwan niche, and short runs of wall, with an open passage between
## them. No crenellation here -- that motif is reserved for the citadel's
## own curtain wall.
static func gate(parent: Node3D, pos: Vector3, yaw: float = 0.0, opening: float = 4.0) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees = Vector3(0, yaw, 0)
	parent.add_child(root)
	var wall := Surf.p("mudbrick_almaliq_dark")
	var turquoise := turquoise_mat()
	for sz in [-1.0, 1.0]:
		var pylon_pos := Vector3(0, 0, sz * (opening * 0.5 + 1.0))
		Prims.box(root, Vector3(2.2, 6.2, 2.2), wall, pylon_pos + Vector3(0, 3.1, 0), Vector3.ZERO, false, true)
		Prims.box(root, Vector3(2.5, 0.3, 2.5), wall, pylon_pos + Vector3(0, 6.25, 0))
		iwan_portal(root, pylon_pos + Vector3(0, 4.2, sz * 1.11), 1.4, Surf.p("mudbrick_almaliq"), 1.3, 0.12, turquoise)
	for sz in [-1.0, 1.0]:
		Prims.box(root, Vector3(2.0, 4.4, 6.0), wall, Vector3(0, 2.2, sz * (opening * 0.5 + 1.0 + 4.0)), Vector3.ZERO, false, true)
	return root


## A caravanserai corner with a genuinely large, deep arched entrance bay --
## not just four open posts under a canopy. A solid mud-brick wall closes
## the back (north) side into a real gateway facade, with a big iwan
## portal carved deep into it, while the four corner piers and open canopy
## over the traveler's rug stay exactly where they were (same 4.6x4.6
## footprint) so every hand-placed camel/tether/trough position around it
## stays clear.
static func caravanserai_corner(parent: Node3D, pos: Vector3) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	var wall := Surf.p("mudbrick_almaliq")
	var turquoise := turquoise_mat()
	var corners := [Vector3(-2, 0, -2), Vector3(2, 0, -2), Vector3(-2, 0, 2), Vector3(2, 0, 2)]
	for c in corners:
		Prims.box(root, Vector3(0.4, 3.0, 0.4), wall, c + Vector3(0, 1.5, 0), Vector3.ZERO, false, true)
	Prims.box(root, Vector3(4.6, 0.2, 4.6), wall, Vector3(0, 3.1, 0), Vector3.ZERO, false, true)
	# The big gateway facade and its deep arched bay, closing the back
	# (north, -z local) side.
	var bay_h := 3.4
	Prims.box(root, Vector3(4.4, bay_h, 0.5), wall, Vector3(0, bay_h * 0.5, -2.0), Vector3.ZERO, false, true)
	iwan_portal(root, Vector3(0, bay_h * 0.8, -2.0 - 0.32), 2.8, Surf.p("rubble_warm"), bay_h * 0.42, 0.18, turquoise)
	Prims.box(root, Vector3(4.2, 0.18, 0.3), turquoise, Vector3(0, bay_h + 0.08, -1.8))
	Furnish.rug(root, Vector3(0, 0, 0), 0.0, Vector2(2.5, 2.5), Color(0.5, 0.25, 0.15))
	Furnish.crate(root, Vector3(1.6, 0, 1.6))
	Furnish.barrel(root, Vector3(-1.3, 0, 1.3), 0.7, 0.32, true)
	# Two travellers' divans under the canopy, heads to the gateway wall.
	Furnish.divan(root, Vector3(-1.0, 0, -0.65), 0.0, Color(0.5, 0.25, 0.15), Vector2(0.85, 1.8))
	Furnish.divan(root, Vector3(1.0, 0, -0.65), 0.0, Color(0.3, 0.35, 0.5), Vector2(0.85, 1.8))
	return root


## Sa'id the Crier's post: a small mud-brick kiosk where the khan's decrees
## are posted and read aloud -- gives "A Posted Decree" an actual wall to
## be mounted flush against.
static func crier_post(parent: Node3D, pos: Vector3, yaw: float = 0.0) -> Node3D:
	var wall := Surf.p("mudbrick_almaliq_dark")
	var size := Vector3(5, 4.2, 5)
	var root := shell(parent, pos, yaw, size, wall, Surf.p("plaster_cream"), 2.0, 2.0, 0.0, Surf.p("flagstone_warm"), 0.35)
	door_leaf(root, size, 2.0, 2.0, 0.0, Surf.p("oak"), true, false)
	flat_roof(root, size, wall)
	Furnish.table(root, Vector3(0, 0, -1.3), 0.0, Vector2(1.1, 0.6))
	Furnish.book_stack(root, Vector3(0.2, 0.63, -1.3), 4)
	return root


## A small artisan's workshop -- a carpenter's bench, a woodpile, and a
## crate of fittings. Picks up a genuinely different silhouette this
## pass: an open timber loggia lean-to against its east wall (posts and
## a shed roof, no solid wall of its own) where the carpenter works
## outdoors in good weather -- so this reads as a working yard with its
## own lean-to, not just a taller or shorter version of the same box
## every other house uses. The loggia only adds thin posts (0.15m) out
## to x=size.x*0.5+1.2=4.7 world-local, well clear of the nearest
## neighbour in any direction (clinic and loom_house are both 6m+ away,
## the nearest path segment is 4.5m further south) so it costs no
## existing clearance.
static func workshop(parent: Node3D, pos: Vector3, yaw: float = 0.0) -> Node3D:
	var wall := Surf.p("mudbrick_almaliq")
	var size := Vector3(7, 5.0, 6)
	var root := shell(parent, pos, yaw, size, wall, Surf.p("plaster_cream"), 2.3, 2.1, 0.0, Surf.p("flagstone_warm"), 0.4)
	door_leaf(root, size, 2.3, 2.1, 0.0, Surf.p("oak"), true, false)
	flat_roof(root, size, wall)
	punched_window(root, Vector3(-2.6, 2.1, size.z * 0.5 - 0.02), 0.0, 0.45, 0.58)
	Furnish.table(root, Vector3(1.3, 0, -1.6), 0.0, Vector2(1.6, 0.8))
	Furnish.woodpile(root, Vector3(-1.9, 0, -1.7), 0.0, 1.1, 3)
	Furnish.crate(root, Vector3(2.4, 0, 0.6))
	# The carpenter's divan against the west wall, clear of the woodpile.
	Furnish.divan(root, Vector3(-2.2, 0, 0.6), 0.0, Color(0.45, 0.3, 0.18), Vector2(0.9, 1.8))

	# Open loggia lean-to: two posts and a shallow mono-pitch roof
	# jutting out from the east wall, sheltering a second workbench
	# outside -- a real attached-structure silhouette, not just a taller
	# box.
	var loggia_w := 2.4
	var loggia_d := 1.2
	var loggia_x := size.x * 0.5 + loggia_d * 0.5
	var eave_h := 2.6
	for sz in [-1.0, 1.0]:
		Prims.cyl(root, 0.1, 0.13, eave_h, Surf.p("oak"), Vector3(loggia_x + loggia_d * 0.5 - 0.1, eave_h * 0.5, sz * loggia_w * 0.5), Vector3.ZERO, 8, false, true)
	Prims.box(root, Vector3(0.14, 0.14, loggia_w), Surf.p("oak"), Vector3(loggia_x + loggia_d * 0.5 - 0.1, eave_h + 0.07, 0))
	# Mono-pitch roof slab: high at the wall, low at the outer eave.
	var roof_mid_y := (eave_h + size.y * 0.72) * 0.5
	var pitch_deg := rad_to_deg(atan2(size.y * 0.72 - eave_h, loggia_d))
	Prims.box(root, Vector3(loggia_d + 0.3, 0.1, loggia_w + 0.3), wall,
			Vector3(loggia_x, roof_mid_y, 0), Vector3(0, 0, -pitch_deg), false, true)
	Furnish.table(root, Vector3(size.x * 0.5 + loggia_d * 0.5, 0, -0.3), 90.0, Vector2(1.3, 0.6))
	return root


## A plain, unnamed one-room residence -- used several times over to pack
## the lanes with ordinary housing. `variant` swaps the wall/trim tones and
## interior furnishing so a row of these doesn't read as the same stamped-
## out building.
static func house(parent: Node3D, pos: Vector3, yaw: float = 0.0, size: Vector3 = Vector3(5, 3.4, 5), variant: int = 0) -> Node3D:
	size.y = maxf(size.y, 4.1)
	var wall := Surf.p("mudbrick_almaliq") if variant % 2 == 0 else Surf.p("mudbrick_almaliq_dark")
	var inner := Surf.p("mudbrick_almaliq_dark") if variant % 2 == 0 else Surf.p("mudbrick_almaliq")
	var root := shell(parent, pos, yaw, size, wall, inner, 2.0, 2.0, 0.0, Surf.p("flagstone_warm"), 0.3)
	door_leaf(root, size, 2.0, 2.0, 0.0, Surf.p("oak"), true, false)
	flat_roof(root, size, wall)
	# Only half the housing stock gets a window at all -- the rest stays
	# genuinely blank-walled, keeping window count minimal across the
	# neighbourhood rather than one on every single house.
	if variant % 2 == 0:
		punched_window(root, Vector3(-size.x * 0.5 + 0.5, 2.0, size.z * 0.5 - 0.02), 0.0, 0.4, 0.52)
	# Every ordinary house has its family's divan: along the west wall in
	# half of them, the east wall in the rest, clear of the doorway and of
	# whichever furnishing the variant below puts against the back wall.
	var rug_cols := [Color(0.5, 0.2, 0.18), Color(0.25, 0.35, 0.5), Color(0.55, 0.4, 0.15), Color(0.3, 0.4, 0.28)]
	var bed_side := -1.0 if variant % 4 < 2 else 1.0
	Furnish.divan(root, Vector3(bed_side * 1.55, 0, 0.35), 0.0, rug_cols[variant % 4], Vector2(0.85, 1.8))
	match variant % 4:
		0:
			Furnish.rug(root, Vector3(0, 0, -size.z * 0.15), 0.0, Vector2(1.3, 1.7), Color(0.5, 0.2, 0.18))
			Furnish.chest(root, Vector3(size.x * 0.28, 0, -size.z * 0.25))
		1:
			Furnish.table(root, Vector3(0.6, 0, -size.z * 0.25), 0.0, Vector2(1.2, 0.7))
			Furnish.stool(root, Vector3(-0.4, 0, -size.z * 0.3))
		2:
			Furnish.woodpile(root, Vector3(-size.x * 0.25, 0, -size.z * 0.28), 0.0, 0.9, 2)
			Furnish.crate(root, Vector3(size.x * 0.25, 0, -size.z * 0.22))
		_:
			Furnish.jar(root, Vector3(-0.5, 0, -size.z * 0.28), Color(0.55, 0.4, 0.25), 0.3)
			Furnish.jar(root, Vector3(0.1, 0, -size.z * 0.28), Color(0.5, 0.35, 0.22), 0.28)
			Furnish.sack(root, Vector3(0.7, 0, -size.z * 0.25), Color(0.7, 0.5, 0.25), 0.26)
	return root


## A neighbourhood hammam (bathhouse) -- a plastered antechamber under a
## shallow ribbed turquoise dome with a stone basin, standing in for the
## public baths every quarter of a Silk Road city would have had. No water
## running in it now; one more small sign of a city whose routines have
## stopped.
static func hammam(parent: Node3D, pos: Vector3, yaw: float = 0.0) -> Node3D:
	var wall := Surf.p("mudbrick_almaliq", Color(1.12, 1.08, 1.0))
	var size := Vector3(6, 4.4, 6)
	var turquoise := turquoise_mat()
	var terracotta := terracotta_mat()
	var root := shell(parent, pos, yaw, size, wall, Surf.p("plaster_cream"), 2.2, 2.1, 0.0, Surf.p("flagstone_warm"), 0.25)
	door_leaf(root, size, 2.2, 2.1, 0.0, Surf.p("oak"), true, false)
	flat_roof(root, size, wall)
	# A large ribbed dome, clearly bigger than the room beneath it, rising
	# well clear of the roofline.
	ribbed_dome(root, Vector3(0, size.y + 1.5, 0), 2.0, 0.78, turquoise, terracotta, 12)
	Prims.cyl(root, 0.55, 0.6, 0.35, Surf.p("ashlar_pale"), Vector3(0, 0.18, -1.3), Vector3.ZERO, 12, false, true)
	Prims.cyl(root, 0.42, 0.42, 0.04, Surf.p("flagstone"), Vector3(0, 0.37, -1.3), Vector3.ZERO, 12)
	tile_band(root, 5.0, 0.4, size.z * 0.5 - 0.01, turquoise, terracotta)
	# A bench to undress on, and a shelf of oil flasks for the attendant --
	# both clear of the basin and the door's own swing path.
	Furnish.bench(root, Vector3(-1.9, 0, 0.6), 90.0, 1.3)
	Furnish.shelf(root, Vector3(1.9, 0, 0.6), -90.0, 1.2, 2, "bottles")
	# The bath attendant's divan in the dry back corner, well away from the
	# basin and the door.
	Furnish.divan(root, Vector3(-1.95, 0, -1.5), 0.0, Color(0.3, 0.45, 0.45), Vector2(0.9, 1.8))
	return root


## A small zawiya/mausoleum -- a modest shrine room with a shallow ribbed
## turquoise dome and no minaret, distinct from the larger mosque and
## giving its own small waypoint along the lane.
static func zawiya(parent: Node3D, pos: Vector3, yaw: float = 0.0) -> Node3D:
	var wall := Surf.p("mudbrick_almaliq")
	var size := Vector3(5, 4.2, 5)
	var turquoise := turquoise_mat()
	var terracotta := terracotta_mat()
	var root := shell(parent, pos, yaw, size, wall, Surf.p("mudbrick_almaliq_dark"), 2.0, 2.0, 0.0, Surf.p("flagstone_warm"), 0.3)
	door_leaf(root, size, 2.0, 2.0, 0.0, Surf.p("oak"), true, false)
	flat_roof(root, size, wall)
	ribbed_dome(root, Vector3(0, size.y + 1.0, 0), 1.7, 0.74, turquoise, terracotta, 10)
	punched_window(root, Vector3(size.x * 0.5 - 0.5, 1.8, size.z * 0.5 - 0.02), 0.0, 0.4, 0.52)
	tile_band(root, 4.2, 0.4, size.z * 0.5 - 0.01, turquoise, wall)
	# A small prayer rug before the shrine, and a votive candlestand --
	# clear of the window and the door's own swing path.
	Furnish.rug(root, Vector3(0, 0, -1.0), 0.0, Vector2(1.2, 1.6), Color(0.35, 0.3, 0.55))
	Furnish.candlestand(root, Vector3(-1.5, 0, -1.3), 1.1, true)
	# The keeper's divan along the east wall (a dervish's cell).
	Furnish.divan(root, Vector3(1.5, 0, -1.0), 0.0, Color(0.35, 0.3, 0.55), Vector2(0.85, 1.8))
	return root


## A low stepped stone dais with a shallow ramp up one side -- a public
## speaking platform or market weigh-stage.
static func terrace_dais(parent: Node3D, pos: Vector3, yaw_deg: float = 0.0,
		size: Vector2 = Vector2(4.0, 3.0), h: float = 0.55) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees = Vector3(0, yaw_deg, 0)
	parent.add_child(root)
	var stone := Surf.p("ashlar_pale")
	Prims.box(root, Vector3(size.x, h, size.y), stone, Vector3(0, h * 0.5, 0), Vector3.ZERO, false, true)
	var run := h / tan(deg_to_rad(16.0))
	var dz := size.y * 0.5 + run * 0.5
	Prims.box(root, Vector3(size.x * 0.55, h + 0.06, run), stone,
			Vector3(0, h * 0.5 - (h + 0.06) * 0.5 * 0.05, -dz), Vector3(-16.0, 0, 0), false, true)
	for sx in [-1.0, 1.0]:
		Prims.box(root, Vector3(0.14, h * 0.6, size.y - 0.1), stone,
				Vector3(sx * (size.x * 0.5 - 0.1), h * 0.3, 0))
	return root


## A grain and goods cellar-house -- tall, thick, windowless, rubble-based
## mud-brick walls with a single tiny high slit (ventilation, not light),
## stacked inside with sacks and a barrel. Deliberately the blankest,
## most monolithic silhouette in the neighbourhood -- a real storage-block
## massing, distinct from every house's doorway-and-window facade.
##
## This pass adds a lean-to grain-sack lockup against the WEST wall (the
## one side with no door, no window, and no path running along it -- the
## souk-interior path hugs the north face at world z=-6.5..-9.5 and the
## x=13.5 path spur sits at world z=-1.4, both clear of this lean-to's
## own world span, x=12.1..13.5 / z=-6.5..-3.9) -- a stepped-down
## secondary mass instead of just a taller plain box, per the review
## note that the granary read as "the same box as every other house,
## only taller."
static func granary(parent: Node3D, pos: Vector3, yaw: float = 0.0) -> Node3D:
	var wall := Surf.p("mudbrick_almaliq_dark")
	var size := Vector3(5, 4.0, 5)
	var root := shell(parent, pos, yaw, size, wall, Surf.p("rubble_dark"), 2.0, 1.9, 0.0, Surf.p("flagstone_warm"), 0.2)
	door_leaf(root, size, 2.0, 1.9, 0.0, Surf.p("plank_weathered"), true, false)
	flat_roof(root, size, wall)
	var wallnode := root.get_node_or_null("Wall") as CSGShape3D
	if wallnode:
		var slit := CSGBox3D.new()
		slit.name = "VentSlit"
		slit.operation = CSGShape3D.OPERATION_SUBTRACTION
		slit.material = Surf.color(Color(0.04, 0.03, 0.03), 0.9)
		slit.size = Vector3(0.16, 0.55, T + 0.6)
		slit.position = Vector3(size.x * 0.3, size.y * 0.5 - 0.65, size.z * 0.5 - 0.1)
		wallnode.add_child(slit)
	for i in 3:
		Furnish.sack(root, Vector3(-1.0 + i * 0.5, 0, -1.2), Color(0.7, 0.5, 0.25), 0.28)
	Furnish.barrel(root, Vector3(1.2, 0, -1.3), 0.6, 0.3, false)

	# A squat, flat-roofed lean-to lockup butted against the blank west
	# wall -- lower than the main cube (2.4m vs 4.0m), reading as a
	# genuinely secondary volume rather than a repeat of the same box.
	var lean_w := 1.4
	var lean_d := 2.6
	var lean_h := 2.4
	var lean_x := -(size.x * 0.5 + lean_w * 0.5)
	Prims.box(root, Vector3(lean_w, lean_h, lean_d), Surf.p("mudbrick_almaliq"), Vector3(lean_x, lean_h * 0.5, -1.2), Vector3.ZERO, false, true)
	Prims.box(root, Vector3(lean_w + 0.2, 0.14, lean_d + 0.2), Surf.p("mudbrick_almaliq"), Vector3(lean_x, lean_h + 0.07, -1.2))
	var lean_door_w := 0.9
	Prims.box(root, Vector3(0.16, 1.7, 0.16), Surf.p("rubble_warm"), Vector3(lean_x + lean_w * 0.5 - 0.06, 0.85, -1.2 - lean_door_w * 0.5 - 0.1))
	Furnish.sack(root, Vector3(lean_x, 0, -1.6), Color(0.65, 0.45, 0.22), 0.24)
	Furnish.sack(root, Vector3(lean_x, 0, -0.7), Color(0.6, 0.42, 0.2), 0.24)
	return root
