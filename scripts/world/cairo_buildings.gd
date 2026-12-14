extends RefCounted
## Buildings for Cairo, in the winter of 1347-1348 -- flat-roofed sandstone
## and mudbrick courtyard houses, a modest mosque, and the structures
## around a souk (the stalls themselves are in cairo_souk.gd). Written
## entirely from scratch for this level: warm ochre/cream plaster, flat
## parapet rooflines and mashrabiya lattice screens, instead of the
## original village's half-timber-and-thatch look or Messina's grey
## ashlar and pitched terracotta tile.

const Surf := preload("res://scripts/world/surf.gd")
const Prims := preload("res://scripts/world/prims.gd")
const Furnish := preload("res://scripts/world/furnish.gd")

const T: float = 0.28          # wall thickness
const FLOOR_Y: float = 0.012


# ---------------------------------------------------------------------
# Generic mudbrick shell: CSG walls with a walk-through doorway on the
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

	# A pointed-arch stone surround proud of the wall above every doorway --
	# the single most common Mamluk portal motif, put on `shell()` itself
	# so it's a default on every building that uses it rather than a rare
	# one-off, per the style pass's "arches should be common, not rare".
	# The rise is capped against each building's own remaining headroom up
	# to its roofline (with a 0.25m margin) so it never pokes through the
	# roof on the squatter buildings -- a flat w*0.4 rise cleared every
	# building here with room to spare except the 3.2m-tall abandoned
	# house, where it would have broken the roofline without this cap.
	var door_arch_w := door_w + 0.3
	var door_arch_rise := clampf(door_arch_w * 0.4, 0.3, size.y - dh - 0.25)
	pointed_arch(root, Vector3(door_x, dh, size.z * 0.5 - 0.02), door_arch_w, Surf.p("ashlar_pale"), door_arch_rise)

	if light > 0.0:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.88, 0.68)
		l.light_energy = light
		l.omni_range = maxf(size.x, size.z) * 0.9
		l.position = Vector3(0, size.y - 0.7, 0)
		root.add_child(l)
	return root


## A flat roof slab with a low mudbrick parapet lip -- the Cairo skyline's
## flat roofline, instead of a pitched tile roof.
static func flat_roof(root: Node3D, size: Vector3, mat: Material, overhang: float = 0.3, parapet_h: float = 0.3) -> void:
	var pw := size.x + overhang * 2.0
	var pl := size.z + overhang * 2.0
	Prims.box(root, Vector3(pw, 0.18, pl), mat, Vector3(0, size.y + 0.09, 0), Vector3.ZERO, false, true)
	for sx in [-1.0, 1.0]:
		Prims.box(root, Vector3(0.12, parapet_h, pl), mat, Vector3(sx * (pw * 0.5 - 0.06), size.y + 0.18 + parapet_h * 0.5, 0))
	for sz in [-1.0, 1.0]:
		Prims.box(root, Vector3(pw, parapet_h, 0.12), mat, Vector3(0, size.y + 0.18 + parapet_h * 0.5, sz * (pl * 0.5 - 0.06)))


## A pointed-arch stone surround standing proud of the wall above an
## opening -- two raking ribs meeting at a peaked keystone, the signature
## Mamluk portal/window silhouette. `pos` is the opening's springline (the
## top of the rectangular opening below); the arch rises from there. The
## actual walk-through cut stays a plain rectangle (cut in `shell()`); this
## is what makes it read as a pointed arch from outside instead of a bare
## rectangular hole in a flat wall.
static func pointed_arch(root: Node3D, pos: Vector3, w: float, mat: Material,
		rise: float = -1.0, depth: float = 0.12) -> void:
	var arch_h: float = rise if rise > 0.0 else w * 0.4
	var len := sqrt(pow(w * 0.5, 2.0) + arch_h * arch_h)
	var ang := rad_to_deg(atan2(w * 0.5, arch_h))
	for sx in [-1.0, 1.0]:
		Prims.box(root, Vector3(0.14, len, depth), mat,
				pos + Vector3(sx * w * 0.25, arch_h * 0.5, 0), Vector3(0, 0, sx * ang))
	Prims.box(root, Vector3(0.24, 0.24, depth + 0.03), mat, pos + Vector3(0, arch_h, 0))


## A geometric tile band -- alternating light/dark blocks running along a
## wall's base, the simplest readable version of the checker/zigzag bands
## common on Mamluk facades. Runs along the local +z ("front") face only,
## centred under the doorway, at the given height and z-offset (normally
## just proud of the wall face).
static func tile_band(root: Node3D, w: float, y: float, z: float,
		mat_a: Material, mat_b: Material, tile: float = 0.4) -> void:
	var count := maxi(2, int(w / tile))
	for i in range(count):
		var x := -w * 0.5 + w * (float(i) + 0.5) / float(count)
		Prims.box(root, Vector3(w / float(count) - 0.02, 0.22, 0.05), mat_a if i % 2 == 0 else mat_b, Vector3(x, y, z))


## A projecting horizontal stone string-course -- a thin band standing a
## little proud of the whole wall face, running the building's full width
## and depth, marking a storey line the way real Mamluk facades do.
static func string_course(root: Node3D, size: Vector3, mat: Material, y: float, proj: float = 0.06) -> void:
	Prims.box(root, Vector3(size.x + proj * 2.0, 0.1, size.z + proj * 2.0), mat, Vector3(0, y, 0))


## A simplified muqarnas-style corbelled cornice: a short stack of
## progressively wider tiers stepping outward from the wall face, capped
## with a row of small corbel blocks hinting at the honeycomb cells real
## muqarnas carve. Full carved muqarnas cells are well beyond what's
## sensible to build from Prims primitives; this reduced stepped-
## projection silhouette reads the same way from normal play distance.
## `pos` is where the TOP (narrowest) tier sits; tiers step down and
## outward from there. `yaw_deg` should match the wall it dresses so the
## projection faces outward (local +z of the holder).
static func muqarnas_cornice(root: Node3D, pos: Vector3, w: float, mat: Material,
		tiers: int = 3, yaw_deg: float = 0.0) -> void:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees = Vector3(0, yaw_deg, 0)
	root.add_child(holder)
	var hgt := 0.16
	var bottom_proj := 0.0
	for i in range(tiers):
		var proj: float = 0.2 + float(i) * 0.13
		bottom_proj = proj
		Prims.box(holder, Vector3(w + proj * 2.0, hgt, proj * 2.0), mat, Vector3(0, -float(i) * hgt, proj * 0.5 - 0.05))
	var count := maxi(3, int(w / 0.5))
	for i in range(count):
		var x := -w * 0.5 + w * (float(i) + 0.5) / float(count)
		Prims.box(holder, Vector3(0.22, 0.12, 0.14), mat,
				Vector3(x, -float(tiers - 1) * hgt - hgt * 0.5, bottom_proj * 2.0 - 0.05))


## A simple wooden door leaf swung open against the wall, with stone
## jambs. `chained` adds a rusted length of chain across it (the
## abandoned house).
static func door_leaf(root: Node3D, size: Vector3, door_w: float, door_h: float, door_x: float,
		leaf_mat: Material, open: bool = true, chained: bool = false) -> void:
	var hz := size.z * 0.5
	var holder := Node3D.new()
	holder.position = Vector3(door_x, 0, hz)
	root.add_child(holder)
	var jamb := Surf.p("rubble_warm")
	# Inner face must land a little inside the solid pier, not exactly on
	# the door cutout's own edge (door_w/2) -- otherwise it shares a
	# coincident, same-facing surface with the CSG cut and Z-fights (the
	# exact bug confirmed and fixed the same way in Messina's door_leaf).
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


## A geometric lattice window screen (mashrabiya) -- a dark wood backing
## panel with a grid of crossing slats, instead of ornate carved detail.
##
## A prior pass found these were placed flush against the outer wall face
## but with no actual opening cut behind them, so the lattice sat fully
## embedded inside solid masonry -- invisible from both outside and in.
## This carves a real window hole through the wall at the same spot (when
## `parent` is a `shell()`-built room, i.e. has a "Wall" CSGBox3D child --
## true at every call site below, all of which place the panel on that
## room's own front wall at yaw 0), and adds a small warm light behind the
## lattice, tagged into "night_lights" like every other lamp in the level,
## so the screen actually glows through after dark instead of just sitting
## there as a flat dark panel.
static func mashrabiya(parent: Node3D, pos: Vector3, yaw_deg: float, w: float = 0.8, h: float = 1.0) -> void:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees = Vector3(0, yaw_deg, 0)
	parent.add_child(holder)
	var back := Surf.p("plank_dark")
	var bar := Surf.p("oak")
	Prims.box(holder, Vector3(w, h, 0.05), back, Vector3.ZERO)
	for cxi in range(5):
		var x := -w * 0.5 + w * (float(cxi) + 0.5) / 5.0
		Prims.box(holder, Vector3(0.025, h - 0.05, 0.06), bar, Vector3(x, 0, 0.01))
	for ryi in range(6):
		var y := -h * 0.5 + h * (float(ryi) + 0.5) / 6.0
		Prims.box(holder, Vector3(w - 0.05, 0.025, 0.06), bar, Vector3(0, y, 0.01))
	Prims.box(holder, Vector3(w + 0.08, 0.06, 0.08), bar, Vector3(0, h * 0.5, 0.02))
	Prims.box(holder, Vector3(w + 0.08, 0.06, 0.08), bar, Vector3(0, -h * 0.5, 0.02))

	var wall := parent.get_node_or_null("Wall") as CSGShape3D
	if wall:
		var cut := CSGBox3D.new()
		cut.name = "MashrabiyaCut"
		cut.operation = CSGShape3D.OPERATION_SUBTRACTION
		cut.size = Vector3(w - 0.1, h - 0.1, 0.9)
		cut.position = Vector3(pos.x, pos.y - wall.position.y, pos.z)
		cut.rotation_degrees = Vector3(0, yaw_deg, 0)
		wall.add_child(cut)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.82, 0.5)
		l.light_energy = 0.5
		l.omni_range = 1.8
		l.position = Vector3(0, 0, -0.3)
		holder.add_child(l)
		l.add_to_group("night_lights")
		l.visible = false


## A cloth awning on two posts -- striped canvas over a souk stall or a
## shaded courtyard corner.
##
## The old version placed the tilted canopy stripes with their pivot at
## local z = d*0.5 - 0.3, which (worked through the -18 degree tilt) put
## the canopy's own front edge at local z = d*0.5 - 0.3 + d*0.5*cos(18) =
## roughly d - 0.19 to d - 0.23 depending on d -- short of the poles at
## z = d - 0.1 by about 0.2-0.24m. The poles stood just past the canvas's
## own reach, not under it at all, which is the real reason the two never
## looked connected (the claimed "~0.1m vertical gap" was only part of
## it). This version pulls the canopy's pivot forward so its front edge
## lands exactly on the poles' z, then derives the poles' height from the
## tilted box's actual underside height at that edge (half-thickness and
## half-depth projected through the tilt -- see `underside_at_front`
## below) instead of a guessed constant, and extends the poles 2cm past
## that surface so they're embedded rather than just coincident with it
## (coincident, same-facing faces Z-fight).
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
	# Pivot pulled forward (was d*0.5 - 0.3) so the canopy's own front
	# edge coincides with the poles' z = d - 0.1 instead of stopping well
	# short of them.
	var canopy_z := d * 0.5 - 0.1
	for i in range(5):
		var x := -w * 0.5 + w * (float(i) + 0.5) / 5.0
		Prims.box(holder, Vector3(w / 5.0 - 0.02, canopy_th, d), mat if i % 2 == 0 else stripe,
				Vector3(x, canopy_y, canopy_z), Vector3(tilt_deg, 0, 0))

	# The tilted box's underside height directly above the poles (its own
	# local z = +d/2, y = -canopy_th/2, rotated by tilt_deg about X).
	var tilt_rad := deg_to_rad(tilt_deg)
	var half_th := canopy_th * 0.5
	var half_d := d * 0.5
	var underside_at_front := canopy_y + (-half_th * cos(tilt_rad) - half_d * sin(tilt_rad))
	var pole_h := underside_at_front + 0.02
	for sx in [-1.0, 1.0]:
		Prims.cyl(holder, 0.04, 0.05, pole_h, Surf.p("oak"), Vector3(sx * w * 0.48, pole_h * 0.5, d - 0.1), Vector3.ZERO, 6, false, true)


## A dry, cracked fountain basin -- no water, in keeping with an
## abandoned house whose well has gone untended.
static func dry_fountain(parent: Node3D, pos: Vector3, r: float = 1.1) -> void:
	var stone := Surf.p("ashlar_pale")
	Prims.cyl(parent, r, r, 0.4, stone, pos + Vector3(0, 0.2, 0), Vector3.ZERO, 12, false, true)
	Prims.cyl(parent, r - 0.15, r - 0.15, 0.3, Surf.p("flagstone"), pos + Vector3(0, 0.42, 0), Vector3.ZERO, 12)
	Prims.cyl(parent, 0.18, 0.22, 0.9, stone, pos + Vector3(0, 0.85, 0), Vector3.ZERO, 8)


## An upright tombstone -- a tall, narrow, weathered stone stela (plain or
## rounded-top, after period Islamic grave markers), instead of a low flat
## slab that reads as another cobblestone. A cool grey-green "ashlar_grey"
## keeps it visually distinct from the warm sandstone ground paving, and a
## random tilt plus a low earth mound at the base give it an aged, daunting,
## slightly unkempt cemetery look. `k` varies the height and picks the
## plain-slab vs. rounded-top silhouette so a row of graves doesn't repeat.
static func grave_marker(parent: Node3D, pos: Vector3, yaw: float = 0.0, k: int = 0) -> void:
	var stone := Surf.p("ashlar_grey", Color(0.88, 0.95, 0.86))
	var h: float = 0.85 + (float(k % 5) / 4.0) * 0.45    # 0.85m .. 1.3m tall
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees = Vector3(randf_range(-5.0, 5.0), yaw, randf_range(-7.0, 7.0))
	parent.add_child(holder)
	if k % 2 == 0:
		# A plain upright slab.
		Prims.box(holder, Vector3(0.42, h, 0.13), stone, Vector3(0, h * 0.5, 0), Vector3.ZERO, true, true)
	else:
		# A rounded-top stela, a shorter slab capped with a half-round top.
		var slab_h := h - 0.21
		Prims.box(holder, Vector3(0.42, slab_h, 0.13), stone, Vector3(0, slab_h * 0.5, 0), Vector3.ZERO, true, true)
		Prims.cyl(holder, 0.21, 0.21, 0.13, stone, Vector3(0, slab_h, 0), Vector3(90, 0, 0), 12, true, true)
	Prims.sph(holder, 0.42, Surf.p("earth_floor"), Vector3(0, 0.03, 0), Vector3(1.0, 0.18, 0.75))


## A squat lantern post, its flame tagged for the day/night lamp toggle.
static func street_lamp(parent: Node3D, pos: Vector3) -> void:
	Prims.cyl(parent, 0.04, 0.05, 1.8, Surf.p("oak"), pos + Vector3(0, 0.9, 0), Vector3.ZERO, 6, false, true)
	Prims.flame(parent, pos + Vector3(0, 1.85, 0), 0.6, 4.0, 0.05, "night_lights")


## A date palm: a leaning trunk and a crown of flattened frond blades
## fanned out around the top, instead of the original village's round
## oak canopy or Messina's cypress/olive.
static func palm(parent: Node3D, pos: Vector3, h: float = 4.5) -> void:
	var trunk_mat := Surf.color(Color(0.5, 0.38, 0.26), 0.9)
	var band_mat := Surf.color(Color(0.4, 0.3, 0.19), 0.85)
	var frond_mat := Surf.color(Color(0.26, 0.46, 0.22), 0.8)
	var dry_mat := Surf.color(Color(0.52, 0.44, 0.24), 0.75)
	var date_mat := Surf.color(Color(0.45, 0.22, 0.08), 0.6)

	# The trunk curves rather than tilting as one rigid straight pole: five
	# stacked segments, each picking up a little more lean (about the same
	# compass direction, `lean_dir`) than the last, tapering as they go,
	# with a thin banding ring at each joint for a bit of bark texture.
	# `dir` is derived from the same Euler angles used to rotate each
	# segment's mesh (via Basis.from_euler), so the stacking position and
	# the rendered tilt always agree.
	var lean_dir := randf_range(0.0, 360.0)
	var lean_amt := randf_range(9.0, 15.0)
	var segs := 5
	var seg_h := h / float(segs)
	var cursor := pos
	for i in range(segs):
		var t0 := float(i) / float(segs)
		var t1 := float(i + 1) / float(segs)
		var tilt_mid := lean_amt * (t0 + t1) * 0.5
		var rot := Vector3(tilt_mid, lean_dir, 0)
		var dir: Vector3 = Basis.from_euler(Vector3(deg_to_rad(tilt_mid), deg_to_rad(lean_dir), 0)) * Vector3.UP
		var r0: float = lerpf(0.2, 0.08, t0)
		var r1: float = lerpf(0.2, 0.08, t1)
		var mid := cursor + dir * (seg_h * 0.5)
		Prims.cyl(parent, r1, r0, seg_h, trunk_mat, mid, rot, 8, false, true)
		Prims.cyl(parent, r0 + 0.012, r0 + 0.012, 0.045, band_mat, cursor, Vector3(lean_amt * t0, lean_dir, 0), 8)
		cursor += dir * seg_h
	var top := cursor

	# A crown of 8 unevenly fanned, drooping green frond blades (was 7
	# identical, perfectly even blades -- the "stiff toy palm" the style
	# pass flagged), each sized to actually reach its own tip instead of a
	# fixed-length box paired with a fixed droop.
	for k in range(8):
		var ang := TAU * float(k) / 8.0 + randf_range(-0.22, 0.22)
		var length := randf_range(1.5, 2.15)
		var droop := randf_range(0.5, 1.0)
		var fdir := Vector3(cos(ang), 0, sin(ang))
		var tip := top + fdir * length + Vector3(0, -droop, 0)
		var mid := (top + tip) * 0.5 + Vector3(0, 0.22, 0)
		var pitch := -rad_to_deg(atan2(droop, length))
		Prims.box(parent, Vector3(0.17, 0.035, sqrt(length * length + droop * droop)), frond_mat, mid,
				Vector3(pitch, rad_to_deg(ang) - 90.0, 0))

	# A few dried, lower fronds drooping further down under the green
	# crown -- a real date palm sheds its old fronds rather than keeping
	# one uniform green pom-pom.
	for k in range(3):
		var ang := TAU * float(k) / 3.0 + randf_range(-0.3, 0.3) + 0.4
		var length := randf_range(1.1, 1.5)
		var fdir := Vector3(cos(ang), 0, sin(ang))
		var tip := top + fdir * length + Vector3(0, -1.15, 0)
		var mid := (top + tip) * 0.5 + Vector3(0, -0.12, 0)
		var pitch := -rad_to_deg(atan2(1.15, length))
		Prims.box(parent, Vector3(0.12, 0.03, sqrt(length * length + 1.15 * 1.15)), dry_mat, mid,
				Vector3(pitch, rad_to_deg(ang) - 90.0, 0))

	# A small hanging cluster of dates just under where the fronds meet
	# the trunk.
	for k in range(5):
		var ang := TAU * float(k) / 5.0
		var dp := top + Vector3(cos(ang), 0, sin(ang)) * 0.22 + Vector3(0, -0.32, 0)
		Prims.sph(parent, 0.045, date_mat, dp, Vector3(1.0, 1.3, 1.0))


## A short straight stretch of worn walkway between two points -- a thin
## flat strip laid a hair above the ground so it reads as packed earth
## (or flagstone, with `stone = true`) trodden between two neighbouring
## buildings, instead of a literal dirt-trail mesh network like the
## original village's (that system is owned elsewhere; this is a much
## simpler purpose-built equivalent for Cairo's named lanes).
static func lane_strip(parent: Node3D, a: Vector2, b: Vector2, width: float, stone: bool = false) -> void:
	var mat := Surf.p("flagstone_warm") if stone else Surf.p("dirt")
	var d := b - a
	var mid := (a + b) * 0.5
	var yaw := -rad_to_deg(d.angle())
	Prims.box(parent, Vector3(d.length() + 0.1, 0.03, width), mat, Vector3(mid.x, 0.016, mid.y), Vector3(0, yaw, 0))


## A broadleaf tree (fig or sycamore) -- a round, slightly lumpy canopy of
## two overlapping spheres on a short leaning trunk, distinct from the
## date palm's fan of frond blades. Used sparingly (courtyards, the
## caravanserai lane) alongside the palms rather than replacing them --
## this is a famine-winter city quarter, not an orchard.
static func fig_tree(parent: Node3D, pos: Vector3, h: float = 3.2) -> void:
	var trunk_mat := Surf.color(Color(0.42, 0.33, 0.22), 0.9)
	var leaf_mat := Surf.color(Color(0.22, 0.38, 0.18), 0.85)
	Prims.cyl(parent, 0.1, 0.15, h, trunk_mat, pos + Vector3(0, h * 0.5, 0), Vector3(0, 0, randf_range(-4.0, 4.0)), 7, false, true)
	var top := pos + Vector3(0, h, 0)
	Prims.sph(parent, h * 0.42, leaf_mat, top, Vector3(1.0, 0.8, 1.0))
	Prims.sph(parent, h * 0.3, leaf_mat, top + Vector3(h * 0.22, h * 0.08, h * 0.1), Vector3(1.0, 0.75, 1.0))
	Prims.sph(parent, h * 0.26, leaf_mat, top + Vector3(-h * 0.2, -h * 0.02, -h * 0.12), Vector3(1.0, 0.75, 1.0))


## A small potted plant beside a doorway -- a squat clay pot with a few
## stylised flower heads, a plainer and more domestic touch than a full
## garden bed, for the ordinary houses lining the lanes.
static func potted_plant(parent: Node3D, pos: Vector3, petal_color: Color = Color(0.55, 0.3, 0.18)) -> void:
	var clay := Surf.color(Color(0.62, 0.38, 0.24), 0.85)
	Prims.cyl(parent, 0.14, 0.18, 0.26, clay, pos + Vector3(0, 0.13, 0), Vector3.ZERO, 10, false, true)
	Prims.cyl(parent, 0.15, 0.15, 0.03, clay, pos + Vector3(0, 0.27, 0), Vector3.ZERO, 10)
	for k in 3:
		var ang := TAU * float(k) / 3.0 + randf_range(-0.2, 0.2)
		Prims.flower(parent, pos + Vector3(cos(ang) * 0.06, 0.26, sin(ang) * 0.06), petal_color, 0.07, randf_range(0.14, 0.22))


## A small walled garden plot -- a low mudbrick kerb around a patch of dark
## tilled earth with a couple of potted plants, for a courtyard corner
## rather than an open flowerbed (water is too scarce in this winter for
## anything grander).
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
## up a flat panel, for an abandoned or long-untended wall. `pos` is the
## base of the growth against the wall; `yaw_deg` should match the wall's
## own facing so the leaves lie flush against it.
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


# ---------------------------------------------------------------------
# Named buildings
# ---------------------------------------------------------------------

## A modest mosque: a plain prayer hall, a single shallow dome over the
## mihrab end, and a slender minaret beside the entrance -- dignified,
## not a spooky set-piece.
static func mosque(parent: Node3D, pos: Vector3, yaw: float = 0.0) -> Node3D:
	var wall := Surf.p("plaster_cream")
	var dome_mat := Surf.color(Color(0.3, 0.55, 0.45), 0.5)
	var root := shell(parent, pos, yaw, Vector3(10, 5, 9), wall, Surf.p("plaster_ochre"), 3.0, 2.6, 0.0, Surf.p("flagstone_warm"), 0.5)
	door_leaf(root, Vector3(10, 5, 9), 3.0, 2.6, 0.0, Surf.p("oak"), true, false)
	flat_roof(root, Vector3(10, 5, 9), wall, 0.3, 0.3)
	Prims.sph(root, 1.6, dome_mat, Vector3(0, 5.5, -2.0), Vector3(1.0, 0.85, 1.0))
	Prims.cyl(root, 0.08, 0.08, 0.5, Surf.iron(), Vector3(0, 7.3, -2.0))
	var mpos := Vector3(4.2, 0, 3.8)
	Prims.cyl(root, 0.55, 0.65, 6.0, wall, mpos + Vector3(0, 3.0, 0), Vector3.ZERO, 10, false, true)
	Prims.cyl(root, 0.0, 0.7, 1.1, dome_mat, mpos + Vector3(0, 6.5, 0), Vector3.ZERO, 10)
	Prims.box(root, Vector3(0.05, 0.6, 0.05), Surf.iron(), mpos + Vector3(0, 7.3, 0))
	for sx in [-1.0, 1.0]:
		mashrabiya(root, Vector3(sx * 3.0, 2.6, 4.45), 0.0, 1.0, 1.3)
	# Ornamentation: a geometric tile band across the entrance facade's
	# base, a projecting string-course marking the roofline, and a
	# corbelled muqarnas-style cornice over the door -- the mosque is the
	# level's most dignified building, so it carries the fullest set.
	tile_band(root, 8.0, 0.4, 4.54, Surf.p("ashlar_pale"), Surf.p("rubble_warm"))
	string_course(root, Vector3(10, 5, 9), Surf.p("ashlar_pale"), 3.6)
	muqarnas_cornice(root, Vector3(0, 4.55, 4.5), 3.6, Surf.p("ashlar_pale"), 3, 0.0)
	return root


## A hakim's modest clinic: one plastered room with a workbench and a
## shelf of bottled remedies.
static func clinic(parent: Node3D, pos: Vector3, yaw: float = 0.0) -> Node3D:
	var wall := Surf.p("plaster_ochre")
	var root := shell(parent, pos, yaw, Vector3(7, 4, 6), wall, Surf.p("plaster_cream"), 2.4, 2.2, 0.0, Surf.p("flagstone_warm"), 0.4)
	door_leaf(root, Vector3(7, 4, 6), 2.4, 2.2, 0.0, Surf.p("oak"), true, false)
	flat_roof(root, Vector3(7, 4, 6), wall)
	mashrabiya(root, Vector3(-2.6, 2.0, 2.95), 0.0, 0.9, 1.1)
	Furnish.table(root, Vector3(1.2, 0, -1.0), 0.0, Vector2(1.3, 0.7))
	Furnish.shelf(root, Vector3(-2.9, 0, -1.5), 90.0, 2.4, 3, "bottles")
	Furnish.stool(root, Vector3(0.3, 0, -1.6))
	return root


## A baker's room with a low oven and stacked firewood.
static func bakery(parent: Node3D, pos: Vector3, yaw: float = 0.0) -> Node3D:
	var wall := Surf.p("plaster_ochre")
	var root := shell(parent, pos, yaw, Vector3(6, 4, 5), wall, Surf.p("rubble_dark"), 2.2, 2.1, 0.0, Surf.p("flagstone_warm"), 0.5)
	door_leaf(root, Vector3(6, 4, 5), 2.2, 2.1, 0.0, Surf.p("oak"), true, false)
	flat_roof(root, Vector3(6, 4, 5), wall)
	Prims.cyl(root, 0.0, 0.7, 0.8, Surf.p("rubble_dark"), Vector3(-2.0, 0.4, -1.4), Vector3.ZERO, 10)
	Furnish.woodpile(root, Vector3(2.2, 0, -1.6), 0.0, 1.0, 2)
	return root


## A generic enclosed courtyard house: a low perimeter wall around an
## open-air courtyard (deliberately roofless), furnished around the
## edge. Used for Umm Kulthum's home.
static func courtyard_house(parent: Node3D, pos: Vector3, yaw: float = 0.0, size: Vector3 = Vector3(8, 3.6, 8)) -> Node3D:
	var wall := Surf.p("plaster_cream")
	var root := shell(parent, pos, yaw, size, wall, Surf.p("plaster_ochre"), 2.4, 2.2, 0.0, Surf.p("flagstone_warm"), 0.35)
	door_leaf(root, size, 2.4, 2.2, 0.0, Surf.p("oak"), true, false)
	mashrabiya(root, Vector3(-size.x * 0.5 + 0.5, 2.0, size.z * 0.5 - 0.02), 0.0, 0.9, 1.1)
	Furnish.rug(root, Vector3(0, 0, -size.z * 0.2), 0.0, Vector2(1.6, 2.2), Color(0.55, 0.22, 0.2))
	Furnish.bed(root, Vector3(-size.x * 0.25, 0, -size.z * 0.3), 0.0, Color(0.4, 0.25, 0.15))
	Furnish.chest(root, Vector3(size.x * 0.3, 0, -size.z * 0.3))
	Furnish.hanging_herbs(root, Vector3(size.x * 0.3, size.y - 0.3, 0.0), 5, 0.4, 7)
	tile_band(root, size.x * 0.75, 0.4, size.z * 0.5 - 0.04, Surf.p("ashlar_pale"), wall)
	return root


## Zaynab's loom house: a simple wooden loom frame and indigo dye vats.
static func loom_house(parent: Node3D, pos: Vector3, yaw: float = 0.0) -> Node3D:
	var wall := Surf.p("plaster_ochre")
	var root := shell(parent, pos, yaw, Vector3(7, 4, 6), wall, Surf.p("plaster_cream"), 2.3, 2.1, 0.0, Surf.p("flagstone_warm"), 0.4)
	door_leaf(root, Vector3(7, 4, 6), 2.3, 2.1, 0.0, Surf.p("oak"), true, false)
	flat_roof(root, Vector3(7, 4, 6), wall)
	mashrabiya(root, Vector3(2.6, 2.0, 2.95), 0.0, 0.8, 1.0)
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
	return root


## An abandoned, once-grand courtyard house: the chained front door, a
## dry fountain in the empty courtyard, and the fallen rubble of a
## family that died or fled -- true to al-Maqrizi's account of whole
## quarters left empty. The hidden cellar storeroom itself is built as
## literal scene nodes under SecretRoom in the level, not here.
static func abandoned_house(parent: Node3D, pos: Vector3, yaw: float = 0.0) -> Node3D:
	var wall := Surf.p("plaster_ochre", Color(0.82, 0.8, 0.76))
	var root := shell(parent, pos, yaw, Vector3(10, 3.2, 10), wall, Surf.p("rubble_warm"), 2.6, 2.3, 0.0, Surf.p("flagstone_warm"), 0.0)
	door_leaf(root, Vector3(10, 3.2, 10), 2.6, 2.3, 0.0, Surf.p("plank_weathered"), true, true)
	dry_fountain(root, Vector3(0, 0, 0))
	Furnish.crate(root, Vector3(3.2, 0, 3.0))
	Prims.box(root, Vector3(0.5, 0.5, 0.5), Surf.p("rubble_warm"), Vector3(-3.5, 0.25, 2.0))
	Prims.box(root, Vector3(0.4, 0.3, 0.9), Surf.p("rubble_warm"), Vector3(-3.0, 0.15, -2.8), Vector3(0, 30, 0))
	return root


## A small guard post beside the city gate.
static func guardpost(parent: Node3D, pos: Vector3, yaw: float = 0.0) -> Node3D:
	var wall := Surf.p("rubble_warm")
	var root := shell(parent, pos, yaw, Vector3(5, 3.5, 5), wall, Surf.p("plaster_cream"), 2.0, 2.0, 0.0, Surf.p("flagstone_warm"), 0.4)
	door_leaf(root, Vector3(5, 3.5, 5), 2.0, 2.0, 0.0, Surf.p("oak"), true, false)
	flat_roof(root, Vector3(5, 3.5, 5), wall)
	Furnish.table(root, Vector3(0, 0, -1.4), 0.0, Vector2(1.2, 0.6))
	return root


## The city gate: two flanking mudbrick pylons and short runs of wall,
## with an open passage between them.
static func gate(parent: Node3D, pos: Vector3, yaw: float = 0.0, opening: float = 4.0) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees = Vector3(0, yaw, 0)
	parent.add_child(root)
	var wall := Surf.p("rubble_warm")
	for sz in [-1.0, 1.0]:
		var pylon_pos := Vector3(0, 0, sz * (opening * 0.5 + 1.0))
		Prims.box(root, Vector3(2.0, 5.0, 2.0), wall, pylon_pos + Vector3(0, 2.5, 0), Vector3.ZERO, false, true)
		Prims.box(root, Vector3(2.3, 0.3, 2.3), wall, pylon_pos + Vector3(0, 5.15, 0))
	for sz in [-1.0, 1.0]:
		Prims.box(root, Vector3(2.0, 3.6, 6.0), wall, Vector3(0, 1.8, sz * (opening * 0.5 + 1.0 + 4.0)), Vector3.ZERO, false, true)
	return root


## An open colonnaded corner of a caravanserai: four posts and a flat
## canopy over a traveler's rug.
static func caravanserai_corner(parent: Node3D, pos: Vector3) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	var wall := Surf.p("plaster_cream")
	var corners := [Vector3(-2, 0, -2), Vector3(2, 0, -2), Vector3(-2, 0, 2), Vector3(2, 0, 2)]
	for c in corners:
		Prims.cyl(root, 0.22, 0.26, 3.0, wall, c + Vector3(0, 1.5, 0), Vector3.ZERO, 10, false, true)
	Prims.box(root, Vector3(4.6, 0.2, 4.6), wall, Vector3(0, 3.1, 0), Vector3.ZERO, false, true)
	Furnish.rug(root, Vector3(0, 0, 0), 0.0, Vector2(2.5, 2.5), Color(0.5, 0.25, 0.15))
	Furnish.crate(root, Vector3(1.6, 0, 1.6))
	return root


## Sa'id the Crier's post: a small rubble-walled kiosk where the sultan's
## decrees are posted and read aloud -- gives "A Posted Decree" an actual
## wall to be mounted flush against instead of floating in the open souk.
static func crier_post(parent: Node3D, pos: Vector3, yaw: float = 0.0) -> Node3D:
	var wall := Surf.p("rubble_warm")
	var root := shell(parent, pos, yaw, Vector3(5, 3.5, 5), wall, Surf.p("plaster_cream"), 2.0, 2.0, 0.0, Surf.p("flagstone_warm"), 0.35)
	door_leaf(root, Vector3(5, 3.5, 5), 2.0, 2.0, 0.0, Surf.p("oak"), true, false)
	flat_roof(root, Vector3(5, 3.5, 5), wall)
	Furnish.table(root, Vector3(0, 0, -1.3), 0.0, Vector2(1.1, 0.6))
	Furnish.book_stack(root, Vector3(0.2, 0.63, -1.3), 4)
	return root


## A small artisan's workshop -- a carpenter's bench, a woodpile, and a
## crate of fittings, added to fill out and densify the residential
## quarter between Hakim Butrus's clinic and the sultan's old grand house.
static func workshop(parent: Node3D, pos: Vector3, yaw: float = 0.0) -> Node3D:
	var wall := Surf.p("plaster_ochre")
	var root := shell(parent, pos, yaw, Vector3(7, 4, 6), wall, Surf.p("plaster_cream"), 2.3, 2.1, 0.0, Surf.p("flagstone_warm"), 0.4)
	door_leaf(root, Vector3(7, 4, 6), 2.3, 2.1, 0.0, Surf.p("oak"), true, false)
	flat_roof(root, Vector3(7, 4, 6), wall)
	mashrabiya(root, Vector3(-2.6, 2.0, 2.95), 0.0, 0.8, 1.0)
	Furnish.table(root, Vector3(1.3, 0, -1.6), 0.0, Vector2(1.6, 0.8))
	Furnish.woodpile(root, Vector3(-1.9, 0, -1.7), 0.0, 1.1, 3)
	Furnish.crate(root, Vector3(2.4, 0, 0.6))
	return root


## A plain, unnamed one-room residence -- used several times over to pack
## the lanes between the souk, the mosque, and the caravanserai quarter
## with ordinary housing rather than empty ground. `variant` swaps the
## wall/trim tones and interior furnishing so a row of these doesn't
## read as the same stamped-out building.
static func house(parent: Node3D, pos: Vector3, yaw: float = 0.0, size: Vector3 = Vector3(5, 3.4, 5), variant: int = 0) -> Node3D:
	var wall := Surf.p("plaster_cream") if variant % 2 == 0 else Surf.p("plaster_ochre")
	var inner := Surf.p("plaster_ochre") if variant % 2 == 0 else Surf.p("plaster_cream")
	var root := shell(parent, pos, yaw, size, wall, inner, 2.0, 2.0, 0.0, Surf.p("flagstone_warm"), 0.3)
	door_leaf(root, size, 2.0, 2.0, 0.0, Surf.p("oak"), true, false)
	flat_roof(root, size, wall)
	mashrabiya(root, Vector3(-size.x * 0.5 + 0.5, 1.8, size.z * 0.5 - 0.02), 0.0, 0.7, 0.9)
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
## shallow dome with a stone basin, standing in for the public baths every
## quarter of medieval Cairo would have had. No water running in it now;
## one more small sign of a city whose routines have stopped.
static func hammam(parent: Node3D, pos: Vector3, yaw: float = 0.0) -> Node3D:
	var wall := Surf.p("ashlar_pale")
	var size := Vector3(6, 3.6, 6)
	var root := shell(parent, pos, yaw, size, wall, Surf.p("plaster_cream"), 2.2, 2.1, 0.0, Surf.p("flagstone_warm"), 0.25)
	door_leaf(root, size, 2.2, 2.1, 0.0, Surf.p("oak"), true, false)
	flat_roof(root, size, wall)
	var dome_mat := Surf.color(Color(0.5, 0.48, 0.42), 0.5)
	Prims.sph(root, 1.1, dome_mat, Vector3(0, 4.1, 0), Vector3(1.0, 0.7, 1.0))
	Prims.cyl(root, 0.55, 0.6, 0.35, Surf.p("ashlar_pale"), Vector3(0, 0.18, -1.3), Vector3.ZERO, 12, false, true)
	Prims.cyl(root, 0.42, 0.42, 0.04, Surf.p("flagstone"), Vector3(0, 0.37, -1.3), Vector3.ZERO, 12)
	tile_band(root, 5.0, 0.4, 3.04, Surf.p("ashlar_pale"), Surf.p("rubble"))
	return root


## A small zawiya -- a modest neighbourhood prayer room, one room with a
## shallow dome and no minaret, distinct from Imam Rashid's larger mosque
## and giving the mosque-lane approach its own smaller waypoints.
static func zawiya(parent: Node3D, pos: Vector3, yaw: float = 0.0) -> Node3D:
	var wall := Surf.p("plaster_cream")
	var size := Vector3(5, 3.4, 5)
	var root := shell(parent, pos, yaw, size, wall, Surf.p("plaster_ochre"), 2.0, 2.0, 0.0, Surf.p("flagstone_warm"), 0.3)
	door_leaf(root, size, 2.0, 2.0, 0.0, Surf.p("oak"), true, false)
	flat_roof(root, size, wall)
	var dome_mat := Surf.color(Color(0.3, 0.55, 0.45), 0.5)
	Prims.sph(root, 0.9, dome_mat, Vector3(0, 3.7, 0), Vector3(1.0, 0.7, 1.0))
	mashrabiya(root, Vector3(size.x * 0.5 - 0.5, 1.7, size.z * 0.5 - 0.02), 0.0, 0.6, 0.8)
	tile_band(root, 4.2, 0.4, 2.54, Surf.p("ashlar_pale"), Surf.p("plaster_ochre"))
	return root


## A low stepped stone dais with a shallow ramp up one side -- a public
## speaking platform or market weigh-stage. Added for a little elevation
## variety outside the citadel's own raised ground, since the rest of the
## city is otherwise flat; kept modest and ramped (not stepped) so it's
## reliably walkable, and sited clear of every existing building.
static func terrace_dais(parent: Node3D, pos: Vector3, yaw_deg: float = 0.0,
		size: Vector2 = Vector2(4.0, 3.0), h: float = 0.55) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees = Vector3(0, yaw_deg, 0)
	parent.add_child(root)
	var stone := Surf.p("ashlar_pale")
	Prims.box(root, Vector3(size.x, h, size.y), stone, Vector3(0, h * 0.5, 0), Vector3.ZERO, false, true)
	# A shallow ramp up the south (local -z) face, well under the
	# player's default floor_max_angle so it reads as an easy stone slope.
	var run := h / tan(deg_to_rad(16.0))
	var dz := size.y * 0.5 + run * 0.5
	Prims.box(root, Vector3(size.x * 0.55, h + 0.06, run), stone,
			Vector3(0, h * 0.5 - (h + 0.06) * 0.5 * 0.05, -dz), Vector3(-16.0, 0, 0), false, true)
	for sx in [-1.0, 1.0]:
		Prims.box(root, Vector3(0.14, h * 0.6, size.y - 0.1), stone,
				Vector3(sx * (size.x * 0.5 - 0.1), h * 0.3, 0))
	return root


## A grain and goods cellar-house -- squat, rubble-walled, stacked inside
## with sacks and a barrel, filling out the lanes with the ordinary
## storage a crowded quarter needs rather than another dwelling.
static func granary(parent: Node3D, pos: Vector3, yaw: float = 0.0) -> Node3D:
	var wall := Surf.p("rubble_warm")
	var size := Vector3(5, 3.2, 5)
	var root := shell(parent, pos, yaw, size, wall, Surf.p("rubble_dark"), 2.0, 1.9, 0.0, Surf.p("flagstone_warm"), 0.2)
	door_leaf(root, size, 2.0, 1.9, 0.0, Surf.p("plank_weathered"), true, false)
	flat_roof(root, size, wall)
	for i in 3:
		Furnish.sack(root, Vector3(-1.0 + i * 0.5, 0, -1.2), Color(0.7, 0.5, 0.25), 0.28)
	Furnish.barrel(root, Vector3(1.2, 0, -1.3), 0.6, 0.3, false)
	return root
