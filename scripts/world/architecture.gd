extends RefCounted
## Builds one walkable building: a hollow CSG shell with a real doorway
## (so the player can walk in), a roof, framing, windows with shutters, a
## door frame and open door leaf, a chimney, a plinth, an interior floor and
## ceiling beams. Everything stylistic comes from an options dictionary, so
## each building can look quite different. Detail is plain meshes; only the
## wall is CSG (it needs carving).
##
## The building faces +Z (the door is in the +Z wall); `build` returns the
## root Node3D, positioned at `origin` and turned by `yaw_deg`, with metadata
## the sign code needs (door_w, door_h, jetty_split, front_pad).
##
## Options (all optional):
##   wall: Material            plinth: Material      plinth_h: float
##   frame: bool (half-timber) frame_mat: Material
##   roof: {kind: gable|hip|lean, mat, overhang, pitch, drop, ridge: auto|x|z,
##          roll: bool, barge: bool, lean_dir: "front"|"back"}
##   door: {w, h, arch: none|round|pointed, frame: timber|stone|none, leaf: bool}
##   windows: [{side, off, y, w, h, arch, shutters, sill}]
##   chimney: {x, z, w, mat, h} | false         cross: bool (plague cross)
##   jetty: float (upper storey overhang)       floor: Material
##   beams: bool                                light: float (interior light, 0=none)

const Surf := preload("res://scripts/world/surf.gd")
const Prims := preload("res://scripts/world/prims.gd")

const T: float = 0.3          # wall thickness
const FLOOR_Y: float = 0.012  # interior floor art sits just above the ground (which is the real floor)


static func build(parent: Node3D, origin: Vector3, yaw_deg: float, size: Vector3, o: Dictionary) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	root.position = origin
	root.rotation_degrees = Vector3(0, yaw_deg, 0)

	var hx := size.x * 0.5
	var hz := size.z * 0.5
	var wall_mat: Material = o.get("wall", Surf.p("plaster_cream"))
	var dd: Dictionary = {"w": 1.3, "h": 2.15, "arch": "none", "frame": "timber", "leaf": true}
	dd.merge(o.get("door", {}), true)
	var door_w: float = dd["w"]
	var door_h: float = dd["h"]
	var jetty: float = o.get("jetty", 0.0)
	var jetty_split := 0.0
	if jetty > 0.0:
		jetty_split = maxf(door_h + 0.95, size.y * 0.62)
	root.set_meta("door_w", door_w)
	root.set_meta("door_h", door_h)
	root.set_meta("jetty_split", jetty_split)
	root.set_meta("front_pad", float(dd.get("pad", 0.0)))

	var windows: Array = o.get("windows", _default_windows(size, door_w))

	# ---- the shell ------------------------------------------------------
	var wall := CSGBox3D.new()
	wall.name = "Wall"
	wall.size = size
	wall.position = Vector3(0, size.y * 0.5, 0)
	wall.use_collision = true
	wall.material = wall_mat
	root.add_child(wall)

	# Faces left by a CSG cut take the *cutter's* material, so the hollow
	# carries the interior finish (limewash/plaster by default) and every
	# door/window cutter carries the wall's own.
	var hollow := CSGBox3D.new()
	hollow.name = "Hollow"
	hollow.material = o.get("inner", Surf.p("plaster_cream"))
	hollow.operation = CSGShape3D.OPERATION_SUBTRACTION
	# Carved from just below ground level so there is no slab or lip: the
	# ground itself is the floor and the player walks straight in.
	var hollow_h := size.y - T + 0.1
	hollow.size = Vector3(size.x - T * 2.0, hollow_h, size.z - T * 2.0)
	hollow.position = Vector3(0, (-0.1 + size.y - T) * 0.5 - size.y * 0.5, 0)
	wall.add_child(hollow)

	_carve_opening(wall, size, "front", 0.0, -0.15, door_w, door_h + 0.15, dd["arch"], "Door", float(dd.get("arch_h", -1.0)))
	for w in windows:
		_carve_opening(wall, size, w["side"], w["off"], w["y"] - w["h"] * 0.5, w["w"], w["h"], w.get("arch", "none"), "Win", float(w.get("arch_h", -1.0)))
	for po in o.get("plain_openings", []):
		_carve_opening(wall, size, po["side"], po["off"], po["y0"], po["w"], po["h"], po.get("arch", "none"), "Opening", float(po.get("arch_h", -1.0)))
	for extra in o.get("carve", []):
		wall.add_child(extra)

	# ---- exterior dressing ----------------------------------------------
	var plinth_h: float = o.get("plinth_h", 0.0)
	if o.has("plinth"):
		plinth_h = maxf(plinth_h, 0.55)
		_plinth(root, size, o["plinth"], plinth_h, door_w)

	if jetty > 0.0:
		_jetty(root, size, o.get("jetty_mat", wall_mat), jetty, jetty_split, o)

	if o.get("frame", false):
		var fm: Material = o.get("frame_mat", Surf.p("oak"))
		var top := jetty_split - 0.05 if jetty > 0.0 else size.y
		_frame(root, size, fm, plinth_h, top, door_w, door_h, windows, o.get("braces", true))

	_door_dressing(root, size, dd, o)
	for w in windows:
		_window_dressing(root, size, w, o)

	if o.get("cross", false):
		_plague_cross(root, size, door_w)

	# ---- roof, chimney ----------------------------------------------------
	var rd: Dictionary = {"kind": "gable", "mat": Surf.p("thatch"), "overhang": 0.35, "pitch": 0.38,
			"drop": 0.0, "ridge": "auto", "roll": false, "barge": true}
	rd.merge(o.get("roof", {}), true)
	var roof_h := _roof(root, size, rd, jetty)
	root.set_meta("roof_h", roof_h)

	var ch = o.get("chimney", false)
	if ch is Dictionary:
		_chimney(root, size, roof_h, ch)

	# ---- interior shell ---------------------------------------------------
	var floor_mat: Material = o.get("floor", Surf.p("floor_plank"))
	Prims.floor_quad(root, Vector2(size.x - T * 2.0 - 0.02, size.z - T * 2.0 - 0.02), floor_mat, Vector3(0, FLOOR_Y, 0))
	if o.get("beams", true):
		_ceiling_beams(root, size, o.get("beam_mat", Surf.p("oak")))
	var lt: float = o.get("light", 0.5)
	if lt > 0.0:
		var l := OmniLight3D.new()
		l.light_color = o.get("light_color", Color(1.0, 0.78, 0.5))
		l.light_energy = lt
		l.omni_range = maxf(size.x, size.z) * 0.9
		l.position = Vector3(0, size.y - 0.9, 0)
		root.add_child(l)
	return root


# ---------------------------------------------------------------------
# Openings
# ---------------------------------------------------------------------

static func _default_windows(size: Vector3, door_w: float) -> Array:
	var out: Array = []
	if size.x >= 5.0:
		for sx in [-0.28, 0.28]:
			out.append({"side": "front", "off": size.x * sx, "y": 1.5, "w": 0.7, "h": 0.8, "shutters": true})
	return out


static func _arch_height(arch: String, w: float, override: float) -> float:
	if arch == "none":
		return 0.0
	if override > 0.0:
		return override
	return w * 0.5 if arch == "round" else w * 0.95


## Cuts a doorway/window through the wall on `side`, from y0 up h, centred
## `off` along the wall, with an optional round/pointed arch on top.
static func _carve_opening(wall: CSGBox3D, size: Vector3, side: String, off: float, y0: float,
		w: float, h: float, arch: String, nm: String, arch_override: float = -1.0) -> void:
	var hx := size.x * 0.5
	var hz := size.z * 0.5
	var depth := T + 0.8
	var arch_h := _arch_height(arch, w, arch_override)
	var rect_h := maxf(h - arch_h, 0.3)
	var yc := y0 + rect_h * 0.5 - size.y * 0.5

	var c := CSGBox3D.new()
	c.name = nm
	c.material = wall.material
	c.operation = CSGShape3D.OPERATION_SUBTRACTION
	var spring := y0 + rect_h - size.y * 0.5      # y (wall-relative) where the arch starts
	match side:
		"front", "back":
			var sz := 1.0 if side == "front" else -1.0
			c.size = Vector3(w, rect_h, depth)
			c.position = Vector3(off, yc, sz * (hz - T * 0.5))
		_:
			var sx := 1.0 if side == "right" else -1.0
			c.size = Vector3(depth, rect_h, w)
			c.position = Vector3(sx * (hx - T * 0.5), yc, off)
	wall.add_child(c)

	if arch == "round":
		var cy := CSGCylinder3D.new()
		cy.material = wall.material
		cy.operation = CSGShape3D.OPERATION_SUBTRACTION
		cy.radius = w * 0.5
		cy.height = depth
		cy.sides = 16
		match side:
			"front", "back":
				var sz2 := 1.0 if side == "front" else -1.0
				cy.rotation_degrees = Vector3(90, 0, 0)
				cy.position = Vector3(off, spring, sz2 * (hz - T * 0.5))
			_:
				var sx2 := 1.0 if side == "right" else -1.0
				cy.rotation_degrees = Vector3(0, 0, 90)
				cy.position = Vector3(sx2 * (hx - T * 0.5), spring, off)
		wall.add_child(cy)
	elif arch == "pointed":
		var poly := CSGPolygon3D.new()
		poly.material = wall.material
		poly.operation = CSGShape3D.OPERATION_SUBTRACTION
		poly.polygon = PackedVector2Array([Vector2(-w * 0.5, 0.0), Vector2(w * 0.5, 0.0), Vector2(0.0, arch_h)])
		poly.mode = CSGPolygon3D.MODE_DEPTH
		poly.depth = depth
		# The polygon extrudes along its local -Z, from 0 to -depth.
		match side:
			"front":
				poly.position = Vector3(off, spring - 0.01, (hz - T * 0.5) + depth * 0.5)
			"back":
				poly.rotation_degrees = Vector3(0, 180, 0)
				poly.position = Vector3(off, spring - 0.01, -(hz - T * 0.5) - depth * 0.5)
			"right":
				poly.rotation_degrees = Vector3(0, -90, 0)
				poly.position = Vector3((hx - T * 0.5) - depth * 0.5, spring - 0.01, off)
			_:
				poly.rotation_degrees = Vector3(0, 90, 0)
				poly.position = Vector3(-(hx - T * 0.5) + depth * 0.5, spring - 0.01, off)
		wall.add_child(poly)


## World-ish placement helper: position and yaw for something hung on a wall
## face (`out` metres proud of the surface), `off` along the wall, at height y.
static func on_side(size: Vector3, side: String, off: float, y: float, out: float = 0.0) -> Transform3D:
	var hx := size.x * 0.5
	var hz := size.z * 0.5
	match side:
		"front":
			return Transform3D(Basis(Vector3.UP, 0.0), Vector3(off, y, hz + out))
		"back":
			return Transform3D(Basis(Vector3.UP, PI), Vector3(off, y, -hz - out))
		"right":
			return Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(hx + out, y, off))
		_:
			return Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-hx - out, y, off))


static func _side_len(size: Vector3, side: String) -> float:
	return size.x if side == "front" or side == "back" else size.z


static func _window_dressing(root: Node3D, size: Vector3, w: Dictionary, o: Dictionary) -> void:
	var xf := on_side(size, w["side"], w["off"], w["y"], 0.0)
	var holder := Node3D.new()
	holder.transform = xf
	root.add_child(holder)
	var ww: float = w["w"]
	var wh: float = w["h"]
	var arch: String = w.get("arch", "none")
	var arch_h := _arch_height(arch, ww, float(w.get("arch_h", -1.0)))
	var rect_h := wh - arch_h
	var trim: Material = w.get("trim", o.get("trim_mat", Surf.p("oak")))
	var rect_cy := -arch_h * 0.5          # centre of the rectangular part, relative to the window centre
	var spring := wh * 0.5 - arch_h       # where the arch starts

	# jambs and (for flat-topped windows) a lintel. The inner face must land
	# a little inside the solid wall rather than exactly on the window
	# cutout's own edge (ww/2), which would otherwise Z-fight against it.
	for sx in [-1.0, 1.0]:
		Prims.box(holder, Vector3(0.1, rect_h, 0.12), trim, Vector3(sx * (ww * 0.5 + 0.07), rect_cy, 0.03))
	if arch == "none":
		Prims.box(holder, Vector3(ww + 0.2, 0.1, 0.12), trim, Vector3(0, wh * 0.5 + 0.03, 0.03))
	elif arch == "round":
		_voussoirs_small(holder, ww * 0.5, spring, trim)
	else:
		var len := sqrt(pow(ww * 0.5, 2.0) + arch_h * arch_h)
		var ang := rad_to_deg(atan2(ww * 0.5, arch_h))
		for sx in [-1.0, 1.0]:
			Prims.box(holder, Vector3(0.1, len, 0.12), trim, Vector3(sx * (ww * 0.25 + 0.02), spring + arch_h * 0.5, 0.03), Vector3(0, 0, sx * ang))
	if w.get("sill", true):
		Prims.box(holder, Vector3(ww + 0.3, 0.07, 0.2), o.get("sill_mat", Surf.p("rubble")), Vector3(0, -wh * 0.5 - 0.035, 0.08))
	# mullion and a transom
	if ww > 0.55:
		Prims.box(holder, Vector3(0.04, rect_h, 0.06), trim, Vector3(0, rect_cy, -0.02))
	if rect_h > 1.0:
		Prims.box(holder, Vector3(ww, 0.04, 0.06), trim, Vector3(0, rect_cy + rect_h * 0.2, -0.02))
	# glass (coloured / dark)
	if w.has("glass"):
		var gm := Surf.color(w["glass"], 0.2, 0.0, float(w.get("glass_emit", 0.6)))
		Prims.box(holder, Vector3(ww, rect_h, 0.02), gm, Vector3(0, rect_cy, -T * 0.4))
		if arch == "pointed":
			Prims.prism(holder, Vector3(ww, arch_h, 0.02), gm, Vector3(0, spring + arch_h * 0.5, -T * 0.4))
	# shutters, hinged open against the wall
	if w.get("shutters", false):
		var sm: Material = w.get("shutter_mat", o.get("shutter_mat", Surf.p("plank_warm")))
		for sx in [-1.0, 1.0]:
			var pivot := Node3D.new()
			pivot.position = Vector3(sx * (ww * 0.5 + 0.11), 0, 0.07)
			pivot.rotation_degrees = Vector3(0, -sx * 75.0, 0)
			holder.add_child(pivot)
			Prims.box(pivot, Vector3(ww * 0.5, wh * 0.98, 0.035), sm, Vector3(sx * ww * 0.25, 0, 0))
			Prims.box(pivot, Vector3(ww * 0.5, 0.04, 0.045), Surf.iron(), Vector3(sx * ww * 0.25, wh * 0.28, 0.0))
			Prims.box(pivot, Vector3(ww * 0.5, 0.04, 0.045), Surf.iron(), Vector3(sx * ww * 0.25, -wh * 0.28, 0.0))


static func _voussoirs_small(holder: Node3D, radius: float, spring_y: float, mat: Material) -> void:
	var n := 7
	for k in range(n):
		var a := PI * (float(k) + 0.5) / float(n)
		var pos := Vector3(cos(a) * (radius + 0.05), spring_y + sin(a) * (radius + 0.05), 0.03)
		Prims.box(holder, Vector3(0.16, 0.13, 0.12), mat, pos, Vector3(0, 0, rad_to_deg(a) - 90.0))


static func _door_dressing(root: Node3D, size: Vector3, dd: Dictionary, o: Dictionary) -> void:
	var hz := size.z * 0.5
	var w: float = dd["w"]
	var h: float = dd["h"]
	var kind: String = dd["frame"]
	var holder := Node3D.new()
	holder.position = Vector3(0, 0, hz)
	root.add_child(holder)
	if kind == "stone":
		var sm: Material = dd.get("frame_mat", Surf.p("ashlar_pale"))
		var arch_h := _arch_height(dd["arch"], w, float(dd.get("arch_h", -1.0)))
		var jamb_h: float = h - arch_h
		for sx in [-1.0, 1.0]:
			# Inner face must land a little inside the solid pier, not exactly
			# on the door cutout's own edge (door_w/2) -- otherwise it shares
			# a coincident, same-facing surface with the CSG cut and Z-fights.
			Prims.box(holder, Vector3(0.28, jamb_h, 0.22), sm, Vector3(sx * (w * 0.5 + 0.16), jamb_h * 0.5, 0.05), Vector3.ZERO, true)
		if dd["arch"] == "none":
			Prims.box(holder, Vector3(w + 0.8, 0.3, 0.24), sm, Vector3(0, h + 0.15, 0.05), Vector3.ZERO, true)
		elif dd["arch"] == "round":
			_voussoirs(holder, w * 0.5, jamb_h, sm)
		else:
			var ah: float = arch_h
			for sx in [-1.0, 1.0]:
				var len := sqrt(pow(w * 0.5 + 0.1, 2.0) + ah * ah)
				var ang := rad_to_deg(atan2(w * 0.5 + 0.1, ah))
				Prims.box(holder, Vector3(0.24, len, 0.22), sm, Vector3(sx * (w * 0.25 + 0.05), jamb_h + ah * 0.5, 0.05), Vector3(0, 0, sx * ang), true)
	elif kind == "timber":
		var tm: Material = o.get("trim_mat", Surf.p("oak"))
		for sx in [-1.0, 1.0]:
			# Same reasoning as the stone jamb above: embed 2cm past the
			# door cutout's edge instead of sitting exactly on it.
			Prims.box(holder, Vector3(0.14, h, 0.14), tm, Vector3(sx * (w * 0.5 + 0.09), h * 0.5, 0.04))
		Prims.box(holder, Vector3(w + 0.5, 0.2, 0.18), tm, Vector3(0, h + 0.1, 0.04))
		# threshold stone
		Prims.box(holder, Vector3(w + 0.3, 0.06, 0.4), Surf.p("rubble"), Vector3(0, 0.03, 0.16))
	# the door itself, swung open against the wall
	if dd.get("leaf", true):
		var lm: Material = dd.get("leaf_mat", Surf.p("plank_dark"))
		var lh := h - 0.12 if dd["arch"] == "none" else minf(h - 0.12, 2.4)
		var pivot := Node3D.new()
		pivot.position = Vector3(-w * 0.5 + 0.02, 0, 0.09)
		pivot.rotation_degrees = Vector3(0, -104, 0)
		holder.add_child(pivot)
		Prims.box(pivot, Vector3(w * 0.96, lh, 0.07), lm, Vector3(w * 0.48, lh * 0.5, 0))
		for y in [0.4, lh - 0.4]:
			Prims.box(pivot, Vector3(w * 0.55, 0.07, 0.085), Surf.iron(), Vector3(w * 0.28, y, 0))
		Prims.sph(pivot, 0.035, Surf.iron(), Vector3(w * 0.86, lh * 0.5, 0.06))


## A semicircular arch of wedge stones (a half-ring) over an opening.
static func _voussoirs(holder: Node3D, radius: float, spring_y: float, mat: Material) -> void:
	var n := 9
	for k in range(n):
		var a := PI * (float(k) + 0.5) / float(n)
		var pos := Vector3(cos(a) * (radius + 0.14), spring_y + sin(a) * (radius + 0.14), 0.05)
		var blk := Prims.box(holder, Vector3(0.3, 0.3, 0.24), mat, pos, Vector3(0, 0, rad_to_deg(a) - 90.0), true)
		blk.name = "Voussoir"


static func _plague_cross(root: Node3D, size: Vector3, door_w: float) -> void:
	var mat := Surf.color(Color(0.55, 0.05, 0.05), 0.6)
	var x_off := minf(size.x * 0.3, door_w * 0.5 + 1.4)
	# The two planks only rotate about Z (the wall-normal axis), so a
	# rotation never moves their depth faces -- without a per-plank nudge
	# both would sit at the exact same z and Z-fight where the X crosses.
	for ang in [45.0, -45.0]:
		var dz := 0.006 if ang > 0.0 else -0.006
		Prims.box(root, Vector3(0.07, 0.85, 0.03), mat, Vector3(x_off, 1.4, size.z * 0.5 + 0.03 + dz), Vector3(0, 0, ang))


static func _plinth(root: Node3D, size: Vector3, mat: Material, h: float, door_w: float) -> void:
	var hx := size.x * 0.5
	var hz := size.z * 0.5
	var t := 0.1
	# front: two pieces either side of the doorway
	var side_w := hx - door_w * 0.5 - 0.1
	for sx in [-1.0, 1.0]:
		Prims.box(root, Vector3(side_w + t, h, t * 2.0), mat, Vector3(sx * (door_w * 0.5 + 0.1 + side_w * 0.5 + t * 0.5), h * 0.5, hz + t * 0.4), Vector3.ZERO, true)
	Prims.box(root, Vector3(size.x + t * 2, h, t * 2.0), mat, Vector3(0, h * 0.5, -hz - t * 0.4), Vector3.ZERO, true)
	for sx in [-1.0, 1.0]:
		Prims.box(root, Vector3(t * 2.0, h, size.z), mat, Vector3(sx * (hx + t * 0.4), h * 0.5, 0), Vector3.ZERO, true)


static func _jetty(root: Node3D, size: Vector3, wall_mat: Material, j: float, split: float, o: Dictionary) -> void:
	var h := size.y - split
	var sz := Vector3(size.x + j * 2.0, h, size.z + j * 2.0)
	var upper := Prims.box(root, sz, wall_mat, Vector3(0, split + h * 0.5, 0), Vector3.ZERO, true)
	upper.name = "Jetty"
	# a dark sill beam under the overhang and corbels
	var beam: Material = o.get("frame_mat", Surf.p("oak"))
	Prims.box(root, Vector3(sz.x + 0.06, 0.2, sz.z + 0.06), beam, Vector3(0, split - 0.0, 0))
	var n := int(size.x / 1.6)
	for i in range(n + 1):
		var x := lerpf(-size.x * 0.5 + 0.3, size.x * 0.5 - 0.3, float(i) / float(maxi(n, 1)))
		Prims.box(root, Vector3(0.14, 0.14, j * 1.6), beam, Vector3(x, split - 0.18, size.z * 0.5 + j * 0.4), Vector3(-32, 0, 0))
	# upper-storey windows (dark, shuttered) on the long faces
	var wm := Surf.color(Color(0.05, 0.05, 0.06), 0.9)
	for side in ["front", "back"]:
		var cnt := int(size.x / 2.4)
		for i in range(maxi(cnt, 1)):
			var x := lerpf(-size.x * 0.5 + 1.0, size.x * 0.5 - 1.0, (float(i) + 0.5) / float(maxi(cnt, 1))) if cnt > 1 else 0.0
			var xf := on_side(Vector3(sz.x, sz.y, sz.z), side, x, split + h * 0.5, 0.0)
			var holder := Node3D.new()
			holder.transform = xf
			root.add_child(holder)
			Prims.box(holder, Vector3(0.7, 0.65, 0.03), wm, Vector3(0, 0, 0.015))
			Prims.box(holder, Vector3(0.82, 0.08, 0.08), beam, Vector3(0, 0.36, 0.03))
			Prims.box(holder, Vector3(0.82, 0.08, 0.1), Surf.p("rubble"), Vector3(0, -0.36, 0.05))
			for sx in [-1.0, 1.0]:
				Prims.box(holder, Vector3(0.08, 0.65, 0.08), beam, Vector3(sx * 0.41, 0, 0.03))
				var pivot := Node3D.new()
				pivot.position = Vector3(sx * 0.42, 0, 0.05)
				pivot.rotation_degrees = Vector3(0, -sx * 70.0, 0)
				holder.add_child(pivot)
				Prims.box(pivot, Vector3(0.36, 0.64, 0.03), o.get("shutter_mat", Surf.p("plank_warm")), Vector3(sx * 0.18, 0, 0))


## Half-timber framing: posts, rails and braces laid over the walls, left
## out wherever there's a door or window.
static func _frame(root: Node3D, size: Vector3, mat: Material, y0: float, y1: float, door_w: float,
		door_h: float, windows: Array, braces: bool) -> void:
	var t := 0.1
	for side in ["front", "back", "right", "left"]:
		var L := _side_len(size, side)
		var blocked: Array = []
		if side == "front":
			blocked.append(Vector2(-door_w * 0.5 - 0.15, door_w * 0.5 + 0.15))
		for w in windows:
			if w["side"] == side:
				blocked.append(Vector2(w["off"] - w["w"] * 0.5 - 0.12, w["off"] + w["w"] * 0.5 + 0.12))
		var holder := Node3D.new()
		holder.transform = on_side(size, side, 0.0, 0.0, 0.0)
		root.add_child(holder)
		var n := maxi(2, int(round(L / 1.35)))
		var panel := L / float(n)
		var h := y1 - y0
		# posts
		for i in range(n + 1):
			var x := -L * 0.5 + panel * i
			if _in_blocked(x, blocked, 0.06):
				continue
			Prims.box(holder, Vector3(t, h, 0.07), mat, Vector3(x, y0 + h * 0.5, 0.02))
		# rails (split around openings)
		var rails := [y0 + 0.07, y0 + h * 0.56, y1 - 0.07]
		for ry in rails:
			for seg in _free_segments(L, blocked if (ry < door_h + 0.1 or true) else []):
				if seg.y - seg.x < 0.15:
					continue
				Prims.box(holder, Vector3(seg.y - seg.x, 0.1, 0.07), mat, Vector3((seg.x + seg.y) * 0.5, ry, 0.02))
		# braces in some panels
		if braces:
			for i in range(n):
				if i % 2 == 1:
					continue
				var x0 := -L * 0.5 + panel * i
				var x1 := x0 + panel
				if _overlaps_blocked(x0, x1, blocked):
					continue
				var bh := h * 0.56 - 0.07
				var len := sqrt(panel * panel + bh * bh)
				var ang := rad_to_deg(atan2(panel, bh))
				var dir := 1.0 if (i / 2) % 2 == 0 else -1.0
				Prims.box(holder, Vector3(0.07, len, 0.06), mat, Vector3((x0 + x1) * 0.5, y0 + 0.07 + bh * 0.5, 0.02), Vector3(0, 0, dir * ang))


static func _in_blocked(x: float, blocked: Array, pad: float) -> bool:
	for b in blocked:
		if x > b.x - pad and x < b.y + pad:
			return true
	return false


static func _overlaps_blocked(a: float, b: float, blocked: Array) -> bool:
	for r in blocked:
		if a < r.y and b > r.x:
			return true
	return false


static func _free_segments(L: float, blocked: Array) -> Array:
	var segs: Array = [Vector2(-L * 0.5, L * 0.5)]
	for b in blocked:
		var next: Array = []
		for s in segs:
			if b.y <= s.x or b.x >= s.y:
				next.append(s)
				continue
			if b.x > s.x:
				next.append(Vector2(s.x, b.x))
			if b.y < s.y:
				next.append(Vector2(b.y, s.y))
		segs = next
	return segs


# ---------------------------------------------------------------------
# Roofs
# ---------------------------------------------------------------------

## Builds the roof, returning its height above the wall top.
static func _roof(root: Node3D, size: Vector3, r: Dictionary, jetty: float) -> float:
	var mat: Material = r["mat"]
	var ov: float = r["overhang"]
	var sx := size.x + jetty * 2.0
	var sz := size.z + jetty * 2.0
	var along_z: bool = sz >= sx
	if r["ridge"] == "x":
		along_z = false
	elif r["ridge"] == "z":
		along_z = true
	var span: float = sx if along_z else sz       # width across the ridge
	var length: float = sz if along_z else sx     # length along the ridge
	var roof_h: float = r.get("height", maxf(size.x, size.z) * float(r["pitch"]))
	var drop: float = r["drop"]
	var kind: String = r["kind"]
	var base_y := size.y - drop
	var yaw := 0.0 if along_z else 90.0
	var holder := Node3D.new()
	holder.position = Vector3(0, base_y, 0)
	holder.rotation_degrees = Vector3(0, yaw, 0)
	root.add_child(holder)
	var full_h := roof_h + drop
	var pw := span + ov * 2.0
	var pl := length + ov * 2.0
	if kind == "gable":
		Prims.prism(holder, Vector3(pw, full_h, pl), mat, Vector3(0, full_h * 0.5, 0), Vector3.ZERO, true)
		# ridge: a roll of thatch or a ridge cap
		var rm: Material = r.get("ridge_mat", Surf.p("oak"))
		if r["roll"]:
			Prims.cyl(holder, 0.16, 0.16, pl + 0.1, mat, Vector3(0, full_h + 0.02, 0), Vector3(90, 0, 0), 8, true)
		else:
			Prims.box(holder, Vector3(0.16, 0.12, pl + 0.06), rm, Vector3(0, full_h, 0), Vector3.ZERO, true)
		if r["barge"]:
			var half := pw * 0.5
			var slope_len := sqrt(half * half + full_h * full_h)
			var ang := rad_to_deg(atan2(full_h, half))
			for gz in [-1.0, 1.0]:
				for sxn in [-1.0, 1.0]:
					Prims.box(holder, Vector3(slope_len, 0.1, 0.1), r.get("barge_mat", Surf.p("oak")),
							Vector3(sxn * half * 0.5, full_h * 0.5 + 0.02, gz * (pl * 0.5)), Vector3(0, 0, -sxn * ang), true)
	elif kind == "hip":
		var m := _hip_mesh(pw, pl, full_h, r.get("ridge_frac", 0.35))
		Prims.mesh(holder, m, mat, Vector3.ZERO, Vector3.ZERO, true)
		var rl := maxf(pl - pw, 0.3)
		Prims.box(holder, Vector3(0.14, 0.1, rl * 0.9), r.get("ridge_mat", Surf.p("oak")), Vector3(0, full_h, 0), Vector3.ZERO, true)
	elif kind == "lean":
		# one slope, high at the back wall, falling toward the front
		var m2 := _lean_mesh(size.x + ov * 2.0, size.z + ov * 2.0, full_h)
		holder.rotation_degrees = Vector3.ZERO
		holder.position = Vector3(0, base_y, 0)
		if r.get("lean_dir", "front") == "back":
			holder.rotation_degrees = Vector3(0, 180, 0)
		Prims.mesh(holder, m2, mat, Vector3.ZERO, Vector3.ZERO, true)
	return roof_h


static func _hip_mesh(w: float, l: float, h: float, ridge_frac: float) -> ArrayMesh:
	# base rectangle w (x) by l (z); ridge along z at height h
	var hw := w * 0.5
	var hl := l * 0.5
	var rl := maxf(hl - hw, 0.05) * 1.0       # half ridge length
	var ridge_a := Vector3(0, h, -rl)
	var ridge_b := Vector3(0, h, rl)
	var c1 := Vector3(-hw, 0, -hl)
	var c2 := Vector3(hw, 0, -hl)
	var c3 := Vector3(hw, 0, hl)
	var c4 := Vector3(-hw, 0, hl)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_tri(st, c2, c1, ridge_a)   # back hip
	_tri(st, c4, c3, ridge_b)   # front hip
	_quad(st, c1, c4, ridge_b, ridge_a)   # left slope
	_quad(st, c3, c2, ridge_a, ridge_b)   # right slope
	st.generate_normals()
	return st.commit()


static func _lean_mesh(w: float, l: float, h: float) -> ArrayMesh:
	var hw := w * 0.5
	var hl := l * 0.5
	var a := Vector3(-hw, h, -hl)
	var b := Vector3(hw, h, -hl)
	var c := Vector3(hw, 0, hl)
	var d := Vector3(-hw, 0, hl)
	var a0 := Vector3(-hw, 0, -hl)
	var b0 := Vector3(hw, 0, -hl)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_quad(st, d, c, b, a)          # the slope
	_quad(st, a0, a, b, b0)        # back face (outward = -z)
	_tri(st, a0, d, a)             # left side
	_tri(st, b0, b, c)             # right side
	st.generate_normals()
	return st.commit()


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	# winding is chosen so the face looks outward for the shapes above
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	_tri(st, a, b, c)
	_tri(st, a, c, d)


static func _chimney(root: Node3D, size: Vector3, roof_h: float, ch: Dictionary) -> void:
	var mat: Material = ch.get("mat", Surf.p("rubble_dark"))
	var w: float = ch.get("w", 0.7)
	var x: float = ch.get("x", size.x * 0.28)
	var z: float = ch.get("z", 0.0)
	var top: float = size.y + roof_h + float(ch.get("rise", 0.7))
	var base := size.y - 0.4
	Prims.box(root, Vector3(w, top - base, w), mat, Vector3(x, (top + base) * 0.5, z), Vector3.ZERO, true)
	Prims.box(root, Vector3(w + 0.14, 0.12, w + 0.14), mat, Vector3(x, top, z), Vector3.ZERO, true)
	var pots: int = ch.get("pots", 1)
	for i in range(pots):
		var px := x + (float(i) - float(pots - 1) * 0.5) * 0.3
		Prims.cyl(root, 0.1, 0.12, 0.3, Surf.p("brick_red"), Vector3(px, top + 0.2, z), Vector3.ZERO, 8, true)


static func _ceiling_beams(root: Node3D, size: Vector3, mat: Material) -> void:
	# Beam top sits just under the Hollow subtraction's own ceiling plane
	# (size.y - T, derived in build()). The two must never be exactly
	# coincident -- real, if small, vertical clearance here (2cm) is what
	# keeps the beam tops from Z-fighting with the underside of the ceiling
	# slab in every building, in every level, since this helper is shared.
	var top := size.y - T - 0.12
	var span_x := size.x >= size.z
	var inner_x := size.x - T * 2.0
	var inner_z := size.z - T * 2.0
	if span_x:
		var n := maxi(2, int(inner_z / 1.7))
		for i in range(n):
			var z := lerpf(-inner_z * 0.5 + 0.4, inner_z * 0.5 - 0.4, float(i) / float(maxi(n - 1, 1)))
			Prims.box(root, Vector3(inner_x, 0.2, 0.2), mat, Vector3(0, top, z))
	else:
		var n2 := maxi(2, int(inner_x / 1.7))
		for i in range(n2):
			var x := lerpf(-inner_x * 0.5 + 0.4, inner_x * 0.5 - 0.4, float(i) / float(maxi(n2 - 1, 1)))
			Prims.box(root, Vector3(0.2, 0.2, inner_z), mat, Vector3(x, top, 0))
