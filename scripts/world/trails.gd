extends RefCounted
## Worn dirt trails between the buildings, a cobbled market square, round
## dirt patches on every doorstep, and signposts at the crossroads.
##
## The network is a minimum spanning tree over the market square and every
## building's doorstep (so everything is connected by the shortest trails),
## plus a few extra links wherever the tree would force a long detour.
## Trails never cut through a building: a link is only allowed if it clears
## every footprint, so they bend around instead.

const Surf := preload("res://scripts/world/surf.gd")
const Prims := preload("res://scripts/world/prims.gd")
const TRAIL_SHADER := preload("res://shaders/trail.gdshader")

const Y: float = 0.03
const SQUARE_RADIUS: float = 11.0

static var _mats: Dictionary = {}


static func _mat(mode: int) -> ShaderMaterial:
	if _mats.has(mode):
		return _mats[mode]
	var m := ShaderMaterial.new()
	m.shader = TRAIL_SHADER
	m.set_shader_parameter("mode", mode)
	_mats[mode] = m
	return m


## Builds everything and returns {"points": [Vector3...], "edges": [{a, b, pts}]}.
## `buildings`: [{name, origin, yaw, size, stoop}], `extra_obstacles`: [{center: Vector2, yaw, half: Vector2}],
## `extra_nodes`: [Vector3] additional junctions to connect (e.g. the graveyard gate).
static func build(d: Node3D, buildings: Array, extra_obstacles: Array, extra_nodes: Array) -> Dictionary:
	var obstacles: Array = []
	for b in buildings:
		var half := Vector2(b["size"].x * 0.5 + 1.0, b["size"].z * 0.5 + 1.0)
		obstacles.append({"center": Vector2(b["origin"].x, b["origin"].z), "yaw": b["yaw"], "half": half, "owner": b["name"]})
	for o in extra_obstacles:
		obstacles.append(o)

	# --- nodes: the square, each doorstep, and any extra junctions ------------
	var nodes: Array = [Vector3(0, Y, 0)]
	var node_widths: Array = [3.2]
	for b in buildings:
		nodes.append(Vector3(b["stoop"].x, Y, b["stoop"].z))
		node_widths.append(1.9)
	for e in extra_nodes:
		nodes.append(Vector3(e.x, Y, e.z))
		node_widths.append(1.9)

	# --- minimum spanning tree (Prim), skipping links that cross a building ----
	var n := nodes.size()
	var in_tree: Array = [0]
	var edges: Array = []
	var remaining: Array = range(1, n)
	while not remaining.is_empty():
		var best_d := INF
		var best_a := -1
		var best_b := -1
		for j in remaining:
			for i in in_tree:
				var dd := Vector2(nodes[i].x, nodes[i].z).distance_to(Vector2(nodes[j].x, nodes[j].z))
				if dd < best_d and _clear(nodes[i], nodes[j], obstacles):
					best_d = dd
					best_a = i
					best_b = j
		if best_a == -1:
			# nothing clear -- fall back to the nearest connected node, ignoring obstacles
			for j in remaining:
				for i in in_tree:
					var dd2 := Vector2(nodes[i].x, nodes[i].z).distance_to(Vector2(nodes[j].x, nodes[j].z))
					if dd2 < best_d:
						best_d = dd2
						best_a = i
						best_b = j
		edges.append([best_a, best_b])
		in_tree.append(best_b)
		remaining.erase(best_b)

	# --- extra links where the tree forces a long detour ------------------------
	var cand: Array = []
	for i in range(n):
		for j in range(i + 1, n):
			var dd3 := Vector2(nodes[i].x, nodes[i].z).distance_to(Vector2(nodes[j].x, nodes[j].z))
			if dd3 < 22.0 and not _has_edge(edges, i, j):
				cand.append([dd3, i, j])
	cand.sort_custom(func(a, b): return a[0] < b[0])
	var extras := 0
	for c in cand:
		if extras >= 8:
			break
		var path_len := _tree_distance(nodes, edges, c[1], c[2])
		if path_len > 2.1 * c[0] and _clear(nodes[c[1]], nodes[c[2]], obstacles):
			edges.append([c[1], c[2]])
			extras += 1

	# --- draw ---------------------------------------------------------------
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var out_edges: Array = []
	var all_pts: Array = []
	for e in edges:
		var a: Vector3 = nodes[e[0]]
		var b2: Vector3 = nodes[e[1]]
		var width: float = 3.0 if (e[0] == 0 or e[1] == 0) else 1.9
		var ctrl: Array = [a]
		var dist := a.distance_to(b2)
		if dist > 6.0:
			var dir := (b2 - a).normalized()
			var perp := Vector3(-dir.z, 0, dir.x)
			var off := rng.randf_range(-1.0, 1.0) * minf(dist * 0.07, 2.2)
			var mid := (a + b2) * 0.5 + perp * off
			if _clear(a, mid, obstacles) and _clear(mid, b2, obstacles):
				ctrl.append(mid)
		ctrl.append(b2)
		var pts := _spline(ctrl, 1.3)
		_ribbon(d, pts, width)
		out_edges.append({"a": e[0], "b": e[1], "pts": pts})
		all_pts.append_array(pts)

	# --- doorstep patches and junction blobs -------------------------------------
	for i in range(1, n):
		_patch(d, nodes[i], 2.6 if i <= buildings.size() else 2.2)
	# --- the cobbled square -------------------------------------------------------
	var disc := PlaneMesh.new()
	disc.size = Vector2(SQUARE_RADIUS * 2.0, SQUARE_RADIUS * 2.0)
	var mi := Prims.mesh(d, disc, _mat(2), Vector3(0, Y + 0.004, 0))
	mi.name = "MarketCobbles"
	return {"points": all_pts, "nodes": nodes, "edges": out_edges}


static func _has_edge(edges: Array, a: int, b: int) -> bool:
	for e in edges:
		if (e[0] == a and e[1] == b) or (e[0] == b and e[1] == a):
			return true
	return false


## Length of the shortest path between two nodes through the current edges.
static func _tree_distance(nodes: Array, edges: Array, a: int, b: int) -> float:
	var n := nodes.size()
	var dist: Array = []
	dist.resize(n)
	dist.fill(INF)
	dist[a] = 0.0
	var done: Array = []
	done.resize(n)
	done.fill(false)
	for _step in range(n):
		var u := -1
		var best := INF
		for i in range(n):
			if not done[i] and dist[i] < best:
				best = dist[i]
				u = i
		if u == -1:
			break
		done[u] = true
		for e in edges:
			var v := -1
			if e[0] == u:
				v = e[1]
			elif e[1] == u:
				v = e[0]
			if v != -1:
				var w := Vector2(nodes[u].x, nodes[u].z).distance_to(Vector2(nodes[v].x, nodes[v].z))
				if dist[u] + w < dist[v]:
					dist[v] = dist[u] + w
	return dist[b]


## True if the straight line a->b clears every obstacle rectangle.
static func _clear(a: Vector3, b: Vector3, obstacles: Array) -> bool:
	for o in obstacles:
		if _segment_hits_rect(Vector2(a.x, a.z), Vector2(b.x, b.z), o["center"], o["yaw"], o["half"]):
			return false
	return true


static func _segment_hits_rect(p0: Vector2, p1: Vector2, center: Vector2, yaw_deg: float, half: Vector2) -> bool:
	# rotate the segment into the rectangle's own frame, then slab-test an AABB
	var t := deg_to_rad(yaw_deg)
	var c := cos(t)
	var s := sin(t)
	var a := p0 - center
	var b := p1 - center
	var la := Vector2(a.x * c - a.y * s, a.x * s + a.y * c)
	var lb := Vector2(b.x * c - b.y * s, b.x * s + b.y * c)
	var d := lb - la
	var tmin := 0.0
	var tmax := 1.0
	for axis in range(2):
		var o := la[axis]
		var dv := d[axis]
		var lo := -half[axis]
		var hi := half[axis]
		if absf(dv) < 0.00001:
			if o < lo or o > hi:
				return false
		else:
			var t1 := (lo - o) / dv
			var t2 := (hi - o) / dv
			if t1 > t2:
				var tmp := t1
				t1 = t2
				t2 = tmp
			tmin = maxf(tmin, t1)
			tmax = minf(tmax, t2)
			if tmin > tmax:
				return false
	return true


## Smooth Catmull-Rom through the control points, sampled about every `step` metres.
static func _spline(ctrl: Array, step: float) -> Array:
	var pts: Array = []
	var m := ctrl.size()
	for i in range(m - 1):
		var p0: Vector3 = ctrl[maxi(i - 1, 0)]
		var p1: Vector3 = ctrl[i]
		var p2: Vector3 = ctrl[i + 1]
		var p3: Vector3 = ctrl[mini(i + 2, m - 1)]
		var seg := p1.distance_to(p2)
		var count := maxi(2, int(seg / step))
		for k in range(count):
			var t := float(k) / float(count)
			var t2 := t * t
			var t3 := t2 * t
			var p := 0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3)
			pts.append(Vector3(p.x, Y, p.z))
	pts.append(ctrl[m - 1])
	return pts


static func _ribbon(d: Node3D, pts: Array, width: float) -> void:
	if pts.size() < 2:
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var along := 0.0
	var left: Array = []
	var right: Array = []
	for i in range(pts.size()):
		var prev: Vector3 = pts[maxi(i - 1, 0)]
		var next: Vector3 = pts[mini(i + 1, pts.size() - 1)]
		var tan := (next - prev)
		tan.y = 0.0
		tan = tan.normalized()
		var nrm := Vector3(-tan.z, 0, tan.x)
		var w := width * 0.5
		left.append(pts[i] + nrm * w)
		right.append(pts[i] - nrm * w)
	for i in range(pts.size() - 1):
		var seg: float = (pts[i] as Vector3).distance_to(pts[i + 1])
		var v0 := along
		var v1 := along + seg
		along = v1
		_vtx(st, left[i], 0.0, v0)
		_vtx(st, right[i], 1.0, v0)
		_vtx(st, right[i + 1], 1.0, v1)
		_vtx(st, left[i], 0.0, v0)
		_vtx(st, right[i + 1], 1.0, v1)
		_vtx(st, left[i + 1], 0.0, v1)
	st.generate_normals()
	var mesh := st.commit()
	var mi := Prims.mesh(d, mesh, _mat(0))
	mi.name = "Trail"


static func _vtx(st: SurfaceTool, p: Vector3, u: float, v: float) -> void:
	st.set_uv(Vector2(u, v))
	st.set_normal(Vector3.UP)
	st.add_vertex(p)


static func _patch(d: Node3D, p: Vector3, radius: float) -> void:
	var q := PlaneMesh.new()
	q.size = Vector2(radius * 2.0, radius * 2.0)
	var mi := Prims.mesh(d, q, _mat(1), Vector3(p.x, Y - 0.002, p.z))
	mi.name = "DoorPatch"


# ---------------------------------------------------------------------
# Signposts
# ---------------------------------------------------------------------

## A rustic signpost: a post with a stack of arrow boards, each pointing at
## its destination and naming it on both faces. `entries`: [{text, target: Vector3}].
static func signpost(d: Node3D, pos: Vector3, entries: Array, sign_font: Font) -> void:
	var root := Node3D.new()
	root.position = pos
	root.name = "Signpost"
	d.add_child(root)
	var wood := Surf.p("oak_light")
	var dark := Surf.p("oak")
	var n := entries.size()
	var top := 1.7 + 0.34 * float(n)
	Prims.box(root, Vector3(0.18, top, 0.18), dark, Vector3(0, top * 0.5, 0), Vector3.ZERO, true, true)
	Prims.box(root, Vector3(0.26, 0.1, 0.26), dark, Vector3(0, top + 0.05, 0), Vector3.ZERO, true)
	Prims.box(root, Vector3(0.7, 0.22, 0.7), Surf.p("rubble"), Vector3(0, 0.11, 0), Vector3.ZERO, true)
	for i in range(n):
		var e: Dictionary = entries[i]
		var dir: Vector3 = e["target"] - pos
		dir.y = 0.0
		var yaw := rad_to_deg(atan2(-dir.z, dir.x)) + (i % 2) * 0.0
		var arm := Node3D.new()
		arm.position = Vector3(0, top - 0.3 - 0.34 * float(i), 0.0)
		arm.rotation_degrees = Vector3(0, yaw, 0)
		root.add_child(arm)
		var len := clampf(0.55 + 0.1 * float(String(e["text"]).length()), 1.3, 2.4)
		Prims.box(arm, Vector3(len, 0.26, 0.05), wood, Vector3(len * 0.5 + 0.05, 0, 0), Vector3.ZERO, true)
		Prims.prism(arm, Vector3(0.26, 0.28, 0.05), wood, Vector3(len + 0.18, 0, 0), Vector3(0, 0, -90), true)
		# The post itself has a collider, but these arrow boards stick out up to
		# 2.4m and are the most visually prominent part of the sign -- without
		# this, a player walks straight through them.
		Prims.solid(arm, Vector3(len + 0.3, 0.26, 0.1), Vector3((len + 0.3) * 0.5, 0, 0))
		for side in [-1.0, 1.0]:
			var l := Label3D.new()
			l.text = String(e["text"])
			l.font = sign_font
			l.font_size = 48
			l.pixel_size = minf(0.0034, (len - 0.2) / maxf(sign_font.get_string_size(String(e["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 48).x, 1.0))
			l.modulate = Color(0.94, 0.86, 0.62)
			l.outline_size = 6
			l.outline_modulate = Color(0.12, 0.07, 0.03)
			l.shaded = true
			l.double_sided = false
			l.position = Vector3(len * 0.5 + 0.02, 0, side * 0.029)
			l.rotation_degrees = Vector3(0, 0 if side > 0 else 180, 0)
			arm.add_child(l)
