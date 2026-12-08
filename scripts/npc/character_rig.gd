extends Node3D
## A procedural villager built from primitives: tapered robe or tunic, a
## round head with a face (eyes that blink, brows and a mouth that set the
## mood), hair, hats, beards, a held prop, and two-segment arms. It idles
## with a little personality (praying, kneading dough, reading, wiping a
## mug, wringing hands...), turns to face the player when they come near,
## and gestures while a conversation is open.
##
## Nothing here is gameplay-critical. NPC.gd builds one from a "look"
## dictionary (see npc_looks.gd) and drives `talking` / the lantern.
##
## The rig faces +Z; feet are at y = 0. Poses are Vector3(shoulder pitch,
## shoulder swing outward, elbow bend) in radians, with negative pitch /
## bend raising the arm forward.

const HIP_Y: float = 0.72
const SEAT_DROP: float = 0.42
const REST_POSE := Vector3(0.04, 0.10, -0.15)

const DEFAULTS: Dictionary = {
	"body_color": Color(0.5, 0.45, 0.4),
	"trim_color": Color(0.25, 0.18, 0.12),
	"legs_color": Color(0.25, 0.2, 0.16),
	"skin": Color(0.87, 0.68, 0.55),
	"hand_color": Color(0, 0, 0, 0),  # alpha 0 -> same as skin
	"outfit": "tunic",        # tunic | robe | cassock | dress | coat
	"build": "average",       # slim | average | stout
	"height_scale": 1.0,
	"hair": "short",          # none | short | long | bun | braid | tonsure | wild
	"hair_color": Color(0.25, 0.17, 0.1),
	"headwear": "none",       # hood | coif | kerchief | broad_hat | cap | straw_hat | plague_hat
	"headwear_color": Color(0.3, 0.22, 0.15),
	"beard": "none",          # short | long | goatee
	"beard_color": Color(0.3, 0.22, 0.15),
	"mustache": false,
	"apron": false,
	"apron_color": Color(0.9, 0.88, 0.8),
	"prop": "none",           # book | mug | shovel | basket | flask | dough | wand
	"idle": "sway",           # pray | sway | lean | knead | fidget | read | wipe | wring | still
	"brow": 0.0,              # -1 worried ... +1 stern
	"mouth": 0.2,             # -1 frown ... +1 grin
	"eyes": "normal",         # normal | milky | tired
	"blush": false,
	"flour": false,
	"mask": false,            # plague doctor's beaked mask
	"cross": false,           # pectoral cross
	"seated": false,
	"carries_lantern": false,
	"turn_speed": 3.0,        # how quickly they turn to face you
	"gaze_offset": 0.0,       # radians they look off-target (e.g. nearly blind)
}

## Which arm is free to gesture while talking (-1: none).
const GESTURE_ARM: Dictionary = {
	"pray": 1, "sway": 1, "lean": 0, "knead": 1, "fidget": 0,
	"read": 1, "wipe": 0, "wring": 1, "still": -1,
}

## Set by NPC.gd each frame: true while their dialogue is open.
var talking: bool = false
var lantern_light: OmniLight3D = null

var spec: Dictionary = {}

var _mats: Dictionary = {}
var _turn: Node3D
var _upper: Node3D
var _head: Node3D
var _shoulders: Array[Node3D] = []
var _elbows: Array[Node3D] = []
var _hands: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _eyes: Array[Node3D] = []
var _lantern: Node3D
var _dough: Node3D
var _top_height: float = 1.72

var _t: float = 0.0
var _phase: float = 0.0
var _blink_timer: float = 2.0
var _blink_left: float = 0.0
var _poses: Array[Vector3] = [REST_POSE, REST_POSE]
var _lean: Vector3 = Vector3.ZERO
var _head_pose: Vector3 = Vector3.ZERO
var _head_yaw_track: float = 0.0


# ---------------------------------------------------------------------
# Public API
# ---------------------------------------------------------------------

func build(look: Dictionary) -> void:
	spec = DEFAULTS.duplicate()
	spec.merge(look, true)
	if spec["hand_color"].a <= 0.0:
		spec["hand_color"] = spec["skin"]

	var w: float = {"slim": 0.9, "average": 1.0, "stout": 1.25}.get(spec["build"], 1.0)
	var hs: float = spec["height_scale"]
	scale = Vector3(lerpf(1.0, hs, 0.5), hs, lerpf(1.0, hs, 0.5))
	_phase = randf() * TAU
	_blink_timer = randf_range(1.0, 4.0)

	_turn = Node3D.new()
	add_child(_turn)
	_build_lower(w)
	_upper = Node3D.new()
	_upper.position = Vector3(0, HIP_Y - (SEAT_DROP if spec["seated"] else 0.0), 0)
	_turn.add_child(_upper)
	_build_torso(w)
	_build_head()
	_build_arms(w)
	_build_props(w)
	if spec["carries_lantern"]:
		_build_lantern()
	if spec["seated"]:
		_build_pallet(w)


## Height of the top of their head/hat in the rig's own units (before the
## NPC's height_scale), used to float the name tag.
## Middle of the face in the world, wherever the pose has put it.
func get_face_position() -> Vector3:
	return _head.global_position + Vector3(0, 0.1, 0)


func get_top_height() -> float:
	return _top_height


func set_lantern_lit(lit: bool) -> void:
	if _lantern:
		_lantern.visible = lit


# ---------------------------------------------------------------------
# Mesh helpers
# ---------------------------------------------------------------------

func _mat(color: Color, rough: float = 0.9, emit: float = 0.0) -> StandardMaterial3D:
	var key := "%s_%s_%s" % [color, rough, emit]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	if color.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emit
	_mats[key] = m
	return m


func _add(parent: Node3D, mesh: Mesh, color: Color, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO,
		scl: Vector3 = Vector3.ONE, rough: float = 0.9, emit: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat(color, rough, emit)
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = scl
	parent.add_child(mi)
	return mi


func _sphere(parent: Node3D, r: float, color: Color, pos: Vector3, scl: Vector3 = Vector3.ONE,
		rough: float = 0.9, emit: float = 0.0) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 16
	m.rings = 8
	return _add(parent, m, color, pos, Vector3.ZERO, scl, rough, emit)


func _cyl(parent: Node3D, top_r: float, bottom_r: float, h: float, color: Color, pos: Vector3,
		rot_deg: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE, rough: float = 0.9) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = top_r
	m.bottom_radius = bottom_r
	m.height = h
	m.radial_segments = 16
	m.rings = 1
	return _add(parent, m, color, pos, rot_deg, scl, rough)


func _box(parent: Node3D, size: Vector3, color: Color, pos: Vector3,
		rot_deg: Vector3 = Vector3.ZERO, rough: float = 0.9) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	return _add(parent, m, color, pos, rot_deg, Vector3.ONE, rough)


func _capsule(parent: Node3D, r: float, h: float, color: Color, pos: Vector3,
		rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = maxf(h, r * 2.0)
	m.radial_segments = 12
	m.rings = 4
	return _add(parent, m, color, pos, rot_deg)


## y in world-from-feet terms -> y inside the (hip-pivoted) upper body.
func _y(y: float) -> float:
	return y - HIP_Y


# ---------------------------------------------------------------------
# Body
# ---------------------------------------------------------------------

func _build_lower(w: float) -> void:
	var body: Color = spec["body_color"]
	var trim: Color = spec["trim_color"]
	var seated: bool = spec["seated"]
	var drop := SEAT_DROP if seated else 0.0

	if not seated:
		for i in 2:
			var sg := 1.0 if i == 0 else -1.0
			var leg := Node3D.new()
			leg.position = Vector3(sg * 0.085 * w, HIP_Y, 0)
			_turn.add_child(leg)
			var leg_len := HIP_Y - 0.05
			_cyl(leg, 0.068, 0.055, leg_len, spec["legs_color"], Vector3(0, -leg_len * 0.5, 0))
			_box(leg, Vector3(0.1, 0.06, 0.21), Color(0.14, 0.1, 0.08), Vector3(0, -HIP_Y + 0.03, 0.045))
			_legs.append(leg)

	var outfit: String = spec["outfit"]
	match outfit:
		"robe", "cassock", "dress":
			var top_y := 0.96 - drop
			var bottom_y := 0.04
			var h := top_y - bottom_y
			var bottom_r := (0.36 if not seated else 0.3) * w
			_cyl(_turn, 0.2 * w, bottom_r, h, body, Vector3(0, bottom_y + h * 0.5, 0))
			_cyl(_turn, bottom_r + 0.004, bottom_r + 0.004, 0.05, trim, Vector3(0, bottom_y + 0.03, 0))
		"coat":
			_cyl(_turn, 0.2 * w, 0.3 * w, 0.7, body, Vector3(0, 0.62, 0))
			_cyl(_turn, 0.304 * w, 0.304 * w, 0.04, trim, Vector3(0, 0.29, 0))
		_:  # tunic
			_cyl(_turn, 0.2 * w, 0.245 * w, 0.4, body, Vector3(0, 0.8, 0))
			_cyl(_turn, 0.248 * w, 0.248 * w, 0.04, trim, Vector3(0, 0.62, 0))


func _front_radius(w: float, y: float) -> float:
	match spec["outfit"]:
		"robe", "cassock", "dress":
			return (0.36 - (y - 0.04) / 0.92 * 0.16) * w
		"coat":
			return (0.3 - (y - 0.27) / 0.7 * 0.1) * w
		_:
			return (0.245 - (y - 0.6) / 0.4 * 0.045) * w


## A curved panel (an apron) wrapped round the front of the body, built
## from a few narrow slats so it follows the robe instead of poking out as
## a flat board. `fixed_r` > 0 uses that radius; otherwise the radius of
## the skirt at each height (`use_skirt`).
func _wrap_panel(color: Color, y_top: float, y_bottom: float, half_angle: float, slices: int,
		fixed_r: float, slope: float, squash: float, use_skirt: bool = false) -> void:
	var w: float = {"slim": 0.9, "average": 1.0, "stout": 1.25}.get(spec["build"], 1.0)
	var y_mid := (y_top + y_bottom) * 0.5
	var r := fixed_r
	if use_skirt:
		var ry := y_mid
		if spec["outfit"] == "tunic":
			ry = clampf(y_mid, 0.6, 1.0)
		r = _front_radius(w, ry)
	r += 0.012
	var slat_w := 2.0 * r * sin(half_angle / float(slices)) * 1.08
	for j in slices:
		var a := lerpf(-half_angle, half_angle, (float(j) + 0.5) / float(slices))
		var slat := _box(_upper, Vector3(slat_w, y_top - y_bottom, 0.018), color,
				Vector3(r * sin(a), _y(y_mid), r * cos(a) * squash))
		slat.rotation = Vector3(-slope, a, 0)


func _build_torso(w: float) -> void:
	var body: Color = spec["body_color"]
	var trim: Color = spec["trim_color"]
	var chest := _cyl(_upper, 0.165 * w, 0.2 * w, 0.5, body, Vector3(0, _y(1.12), 0), Vector3.ZERO, Vector3(1, 1, 0.85))
	chest.name = "Chest"
	for sg in [1.0, -1.0]:
		_sphere(_upper, 0.085, body, Vector3(sg * 0.19 * w, _y(1.31), 0), Vector3(1, 0.8, 0.9))

	# belt (a plain cord on the cassock)
	var belt_col: Color = Color(0.85, 0.82, 0.7) if spec["outfit"] == "cassock" else trim
	var belt_h := 0.035 if spec["outfit"] == "cassock" else 0.055
	_cyl(_upper, 0.2 * w, 0.2 * w, belt_h, belt_col, Vector3(0, _y(0.97), 0), Vector3.ZERO, Vector3(1, 1, 0.9))
	if spec["outfit"] != "cassock":
		_box(_upper, Vector3(0.045, 0.045, 0.02), Color(0.7, 0.6, 0.3), Vector3(0, _y(0.97), 0.185 * w), Vector3.ZERO, 0.4)

	if spec["apron"]:
		var ac: Color = spec["apron_color"]
		if spec["seated"]:
			_wrap_panel(ac, 0.95, 0.55, 0.5, 3, 0.2 * w, 0.0, 0.85)
		else:
			# skirt panel hanging from the belt, bib across the chest
			var drop_to := 0.12 if spec["outfit"] != "tunic" else 0.42
			var slope := atan(0.16 * w / 0.92) if spec["outfit"] != "tunic" else 0.0
			_wrap_panel(ac, 0.95, drop_to, 0.55, 5, 0.0, slope, 1.0, true)
			_wrap_panel(ac, 1.32, 0.97, 0.5, 3, 0.18 * w, 0.07, 0.85)
		# apron ties at the back
		_box(_upper, Vector3(0.03, 0.03, 0.14), ac, Vector3(0.12 * w, _y(0.97), -0.14 * w))

	if spec["cross"]:
		_box(_upper, Vector3(0.016, 0.075, 0.012), Color(0.85, 0.7, 0.25), Vector3(0, _y(1.2), 0.17 * w), Vector3.ZERO, 0.3)
		_box(_upper, Vector3(0.05, 0.016, 0.012), Color(0.85, 0.7, 0.25), Vector3(0, _y(1.215), 0.17 * w), Vector3.ZERO, 0.3)

	_cyl(_upper, 0.045, 0.05, 0.1, spec["skin"], Vector3(0, _y(1.38), 0))


func _build_head() -> void:
	var skin: Color = spec["skin"]
	_head = Node3D.new()
	_head.position = Vector3(0, _y(1.4), 0)
	_upper.add_child(_head)
	_sphere(_head, 0.125, skin, Vector3(0, 0.13, 0), Vector3(1, 1.1, 1))
	for sg in [1.0, -1.0]:
		_sphere(_head, 0.024, skin, Vector3(sg * 0.122, 0.125, -0.005), Vector3(0.6, 1.0, 0.9))

	_top_height = 1.4 + 0.27
	if spec["mask"]:
		_build_mask()
	else:
		_build_face(skin)
	_build_hair()
	_build_beard()
	_build_headwear()


func _build_face(skin: Color) -> void:
	var milky: bool = spec["eyes"] == "milky"
	var white := Color(0.8, 0.86, 0.92) if milky else Color(0.95, 0.93, 0.88)
	var pupil := Color(0.62, 0.7, 0.78) if milky else Color(0.09, 0.06, 0.05)
	var brow_col: Color = spec["hair_color"] if spec["hair"] != "none" else skin.darkened(0.35)

	_sphere(_head, 0.026, skin.lightened(0.04), Vector3(0, 0.108, 0.125), Vector3(0.9, 1.15, 1.0))
	for i in 2:
		var sg := 1.0 if i == 0 else -1.0
		var eye := Node3D.new()
		eye.position = Vector3(sg * 0.046, 0.15, 0.108)
		_head.add_child(eye)
		_sphere(eye, 0.021, white, Vector3.ZERO, Vector3(1, 1, 0.6))
		_sphere(eye, 0.012, pupil, Vector3(0, 0, 0.011), Vector3(1, 1, 0.5))
		_eyes.append(eye)

		var brow := _box(_head, Vector3(0.052, 0.013, 0.013), brow_col, Vector3(sg * 0.047, 0.19, 0.106))
		brow.rotation.z = sg * float(spec["brow"]) * 0.35
		# mouth: two short segments forming a smile (>0) or frown (<0)
		var seg := _box(_head, Vector3(0.034, 0.01, 0.01), Color(0.5, 0.22, 0.2), Vector3(sg * 0.0165, 0.07, 0.113))
		seg.rotation.z = sg * float(spec["mouth"]) * 0.5

		if spec["eyes"] == "tired":
			_sphere(_head, 0.019, Color(0.55, 0.42, 0.48), Vector3(sg * 0.046, 0.123, 0.104), Vector3(1.2, 0.55, 0.5))
		if spec["blush"]:
			_sphere(_head, 0.021, Color(0.92, 0.5, 0.45), Vector3(sg * 0.074, 0.098, 0.088), Vector3(1, 1, 0.4))
		if spec["flour"]:
			_sphere(_head, 0.014, Color(0.97, 0.96, 0.92), Vector3(sg * 0.06, 0.12, 0.1), Vector3(1, 1, 0.4))
	if spec["flour"]:
		_sphere(_head, 0.012, Color(0.97, 0.96, 0.92), Vector3(0.015, 0.215, 0.094), Vector3(1, 0.8, 0.4))


func _build_mask() -> void:
	var leather := Color(0.17, 0.13, 0.1)
	_sphere(_head, 0.137, leather, Vector3(0, 0.13, 0.012), Vector3(1, 1.1, 1.0), 0.6)
	for sg in [1.0, -1.0]:
		_cyl(_head, 0.04, 0.04, 0.016, Color(0.08, 0.07, 0.06), Vector3(sg * 0.052, 0.165, 0.128),
				Vector3(90, 0, 0), Vector3.ONE, 0.4)
		_sphere(_head, 0.029, Color(1.0, 0.78, 0.3), Vector3(sg * 0.052, 0.165, 0.134), Vector3(1, 1, 0.55), 0.2, 1.4)
	var beak := CylinderMesh.new()
	beak.top_radius = 0.0
	beak.bottom_radius = 0.05
	beak.height = 0.3
	beak.radial_segments = 14
	_add(_head, beak, leather, Vector3(0, 0.07, 0.265), Vector3(100, 0, 0), Vector3.ONE, 0.5)
	_top_height = 1.4 + 0.27


func _build_hair() -> void:
	var style: String = spec["hair"]
	if style == "none" or spec["mask"] or spec["headwear"] in ["hood"]:
		return
	var c: Color = spec["hair_color"]
	if style == "tonsure":
		_cyl(_head, 0.132, 0.132, 0.075, c, Vector3(0, 0.1, -0.004), Vector3.ZERO, Vector3(1, 1, 1.0))
		return
	_sphere(_head, 0.133, c, Vector3(0, 0.146, -0.032), Vector3(1.0, 1.0, 1.0))
	match style:
		"long":
			_capsule(_head, 0.085, 0.42, c, Vector3(0, -0.04, -0.095))
		"bun":
			_sphere(_head, 0.06, c, Vector3(0, 0.275, -0.085))
		"braid":
			_capsule(_head, 0.034, 0.5, c, Vector3(0.05, -0.08, -0.13), Vector3(8, 0, -6))
			_sphere(_head, 0.04, Color(0.7, 0.2, 0.2), Vector3(0.056, -0.31, -0.14))
		"wild":
			for k in 5:
				var a := float(k) / 5.0 * TAU
				var spike := CylinderMesh.new()
				spike.top_radius = 0.0
				spike.bottom_radius = 0.035
				spike.height = 0.13
				_add(_head, spike, c, Vector3(cos(a) * 0.09, 0.25, sin(a) * 0.09 - 0.03),
						Vector3(sin(a) * 40.0, 0, -cos(a) * 40.0))


func _build_beard() -> void:
	if spec["mask"]:
		return
	var c: Color = spec["beard_color"]
	match spec["beard"]:
		"long":
			var cone := CylinderMesh.new()
			cone.top_radius = 0.1
			cone.bottom_radius = 0.0
			cone.height = 0.34
			_add(_head, cone, c, Vector3(0, -0.07, 0.07), Vector3(-6, 0, 0))
		"short":
			_sphere(_head, 0.085, c, Vector3(0, 0.035, 0.05), Vector3(1.05, 0.95, 0.95))
			_sphere(_head, 0.07, spec["skin"], Vector3(0, 0.085, 0.07), Vector3(0.9, 0.8, 0.8))
		"goatee":
			var tip := CylinderMesh.new()
			tip.top_radius = 0.04
			tip.bottom_radius = 0.0
			tip.height = 0.13
			_add(_head, tip, c, Vector3(0, 0.0, 0.1), Vector3(-12, 0, 0))
	if spec["mustache"]:
		for sg in [1.0, -1.0]:
			_capsule(_head, 0.014, 0.085, c, Vector3(sg * 0.03, 0.094, 0.12), Vector3(0, 0, 90 - sg * -12))


func _build_headwear() -> void:
	var c: Color = spec["headwear_color"]
	var trim: Color = spec["trim_color"]
	match spec["headwear"]:
		"hood":
			_sphere(_head, 0.158, c, Vector3(0, 0.135, -0.075), Vector3(1, 1.06, 1.05))
			_cyl(_head, 0.13, 0.24, 0.15, c, Vector3(0, -0.01, 0.0))
			_top_height = 1.4 + 0.3
		"coif":
			_sphere(_head, 0.138, c, Vector3(0, 0.138, -0.05), Vector3(1, 1.03, 1.0))
			_top_height = 1.4 + 0.29
		"kerchief":
			_sphere(_head, 0.138, c, Vector3(0, 0.14, -0.045), Vector3(1, 1.03, 1.0))
			_sphere(_head, 0.035, c, Vector3(0, 0.16, -0.18))
			for sg in [1.0, -1.0]:
				_box(_head, Vector3(0.03, 0.12, 0.012), c, Vector3(sg * 0.025, 0.1, -0.2), Vector3(0, 0, sg * 12))
			_top_height = 1.4 + 0.29
		"broad_hat":
			_cyl(_head, 0.27, 0.27, 0.02, c, Vector3(0, 0.245, 0))
			_cyl(_head, 0.105, 0.128, 0.13, c, Vector3(0, 0.31, 0))
			_cyl(_head, 0.13, 0.13, 0.025, trim, Vector3(0, 0.265, 0))
			_top_height = 1.4 + 0.38
		"cap":
			_sphere(_head, 0.14, c, Vector3(0, 0.2, -0.012), Vector3(1, 0.62, 1.05))
			_box(_head, Vector3(0.13, 0.014, 0.06), c, Vector3(0, 0.205, 0.13))
			_top_height = 1.4 + 0.31
		"straw_hat":
			_cyl(_head, 0.31, 0.31, 0.012, Color(0.82, 0.7, 0.4), Vector3(0, 0.235, 0))
			_cyl(_head, 0.1, 0.115, 0.1, Color(0.82, 0.7, 0.4), Vector3(0, 0.285, 0))
			_cyl(_head, 0.116, 0.116, 0.025, c, Vector3(0, 0.26, 0))
			_top_height = 1.4 + 0.34
		"plague_hat":
			_cyl(_head, 0.33, 0.33, 0.018, Color(0.05, 0.05, 0.06), Vector3(0, 0.255, 0))
			_cyl(_head, 0.095, 0.127, 0.17, Color(0.05, 0.05, 0.06), Vector3(0, 0.34, 0))
			_cyl(_head, 0.13, 0.13, 0.03, Color(0.2, 0.18, 0.16), Vector3(0, 0.285, 0))
			_cyl(_head, 0.13, 0.25, 0.14, Color(0.05, 0.05, 0.06), Vector3(0, -0.01, 0))
			_top_height = 1.4 + 0.44


func _build_arms(w: float) -> void:
	var body: Color = spec["body_color"]
	var trim: Color = spec["trim_color"]
	for i in 2:
		var sg := 1.0 if i == 0 else -1.0
		var sh := Node3D.new()
		sh.position = Vector3(sg * 0.235 * w, _y(1.31), 0)
		_upper.add_child(sh)
		_capsule(sh, 0.046, 0.34, body, Vector3(0, -0.14, 0))
		var el := Node3D.new()
		el.position = Vector3(0, -0.28, 0)
		sh.add_child(el)
		_capsule(el, 0.041, 0.32, body, Vector3(0, -0.13, 0))
		_cyl(el, 0.044, 0.044, 0.03, trim, Vector3(0, -0.245, 0))
		var hand := Node3D.new()
		hand.position = Vector3(0, -0.29, 0)
		el.add_child(hand)
		_sphere(hand, 0.043, spec["hand_color"], Vector3.ZERO, Vector3(1, 1.1, 0.8))
		_shoulders.append(sh)
		_elbows.append(el)
		_hands.append(hand)


func _build_pallet(w: float) -> void:
	var straw := Color(0.72, 0.62, 0.36)
	_box(_turn, Vector3(1.0, 0.12, 2.0), straw, Vector3(0, 0.06, 0.28))
	var blanket := CapsuleMesh.new()
	blanket.radius = 0.24
	blanket.height = 1.15
	_add(_turn, blanket, Color(0.56, 0.42, 0.34), Vector3(0, 0.27, 0.62), Vector3(90, 0, 0), Vector3(1.35, 1.0, 0.7))
	_sphere(_turn, 0.17, Color(0.8, 0.77, 0.7), Vector3(0, 0.2, -0.5), Vector3(1.4, 0.55, 1.0))


# ---------------------------------------------------------------------
# Props
# ---------------------------------------------------------------------

func _build_props(w: float) -> void:
	var wood := Color(0.4, 0.28, 0.16)
	match spec["prop"]:
		"book":
			var book := Node3D.new()
			book.position = Vector3(0, _y(1.08), 0.3)
			book.rotation_degrees = Vector3(-62, 0, 0)
			_upper.add_child(book)
			_box(book, Vector3(0.24, 0.04, 0.3), Color(0.45, 0.12, 0.1), Vector3.ZERO, Vector3.ZERO, 0.6)
			_box(book, Vector3(0.22, 0.032, 0.28), Color(0.93, 0.88, 0.74), Vector3(0, 0.005, 0.0))
		"mug":
			var mug := Node3D.new()
			mug.position = Vector3(0, -0.01, 0.05)
			_hands[1].add_child(mug)
			_cyl(mug, 0.042, 0.038, 0.11, Color(0.6, 0.45, 0.28), Vector3(0, 0.02, 0), Vector3.ZERO, Vector3.ONE, 0.5)
			_sphere(mug, 0.043, Color(0.97, 0.95, 0.88), Vector3(0, 0.075, 0), Vector3(1, 0.5, 1))
			var handle := TorusMesh.new()
			handle.inner_radius = 0.016
			handle.outer_radius = 0.034
			_add(mug, handle, Color(0.5, 0.36, 0.22), Vector3(0.05, 0.02, 0), Vector3(90, 0, 0))
		"shovel":
			var shovel := Node3D.new()
			shovel.position = Vector3(-0.2 * w, 0.0, 0.3)
			shovel.rotation_degrees = Vector3(-16, 0, 0)
			_turn.add_child(shovel)
			_box(shovel, Vector3(0.045, 1.35, 0.045), wood, Vector3(0, 0.68, 0))
			_box(shovel, Vector3(0.14, 0.04, 0.04), wood, Vector3(0, 1.35, 0))
			_box(shovel, Vector3(0.2, 0.3, 0.02), Color(0.4, 0.4, 0.42), Vector3(0, 0.12, 0.03), Vector3.ZERO, 0.4)
		"basket":
			var basket := Node3D.new()
			basket.position = Vector3(0.0, -0.1, 0.0)
			_hands[0].add_child(basket)
			_cyl(basket, 0.14, 0.1, 0.12, Color(0.62, 0.46, 0.25), Vector3(0, -0.1, 0))
			var arc := TorusMesh.new()
			arc.inner_radius = 0.125
			arc.outer_radius = 0.14
			_add(basket, arc, Color(0.55, 0.4, 0.22), Vector3(0, -0.03, 0), Vector3(0, 0, 90), Vector3(0.6, 1.0, 1.0))
			for k in 4:
				var a := float(k) / 4.0 * TAU
				_sphere(basket, 0.05, Color(0.32, 0.5, 0.25), Vector3(cos(a) * 0.05, -0.04, sin(a) * 0.05), Vector3(1, 1.3, 1))
			_sphere(basket, 0.03, Color(0.65, 0.4, 0.7), Vector3(0.02, -0.02, 0.0))
		"flask":
			var flask := Node3D.new()
			flask.position = Vector3(0, -0.03, 0.05)
			_hands[1].add_child(flask)
			_sphere(flask, 0.05, Color(0.5, 0.85, 0.6, 0.7), Vector3(0, 0.03, 0), Vector3.ONE, 0.1, 0.5)
			_cyl(flask, 0.016, 0.02, 0.09, Color(0.7, 0.85, 0.75, 0.7), Vector3(0, 0.1, 0), Vector3.ZERO, Vector3.ONE, 0.1)
			_cyl(flask, 0.02, 0.02, 0.02, Color(0.6, 0.42, 0.25), Vector3(0, 0.155, 0))
		"dough":
			_dough = Node3D.new()
			_dough.position = Vector3(0, _y(0.98), 0.34)
			_upper.add_child(_dough)
			_sphere(_dough, 0.09, Color(0.93, 0.87, 0.7), Vector3.ZERO, Vector3(1.2, 0.8, 1.0), 0.95)
		"wand":
			var wand := Node3D.new()
			wand.position = Vector3(0, 0.0, 0.0)
			_hands[1].add_child(wand)
			_cyl(wand, 0.012, 0.014, 1.05, Color(0.12, 0.1, 0.08), Vector3(0, -0.22, 0))
			_sphere(wand, 0.03, Color(0.3, 0.26, 0.2), Vector3(0, 0.31, 0))


func _build_lantern() -> void:
	_lantern = Node3D.new()
	_lantern.position = Vector3(0, -0.02, 0.02)
	_hands[0].add_child(_lantern)
	_cyl(_lantern, 0.005, 0.005, 0.14, Color(0.2, 0.18, 0.15), Vector3(0, -0.07, 0))
	_box(_lantern, Vector3(0.1, 0.02, 0.1), Color(0.15, 0.13, 0.12), Vector3(0, -0.15, 0), Vector3.ZERO, 0.4)
	_box(_lantern, Vector3(0.1, 0.02, 0.1), Color(0.15, 0.13, 0.12), Vector3(0, -0.27, 0), Vector3.ZERO, 0.4)
	_sphere(_lantern, 0.05, Color(1.0, 0.72, 0.3), Vector3(0, -0.21, 0), Vector3(1, 1.2, 1), 0.3, 3.0)
	lantern_light = OmniLight3D.new()
	lantern_light.light_color = Color(1.0, 0.7, 0.4)
	lantern_light.light_energy = 1.2
	lantern_light.omni_range = 6.0
	lantern_light.position = Vector3(0, -0.21, 0)
	_lantern.add_child(lantern_light)
	_lantern.visible = false


# ---------------------------------------------------------------------
# Animation
# ---------------------------------------------------------------------

func _process(delta: float) -> void:
	if _head == null or not is_visible_in_tree():
		return
	_t += delta
	var t := _t + _phase
	var idle: String = spec["idle"]

	var lean := Vector3.ZERO
	var head := Vector3.ZERO          # extra head rotation on top of the gaze
	var pose_l := REST_POSE
	var pose_r := REST_POSE
	var bob_scale := 1.0

	match idle:
		"pray":
			pose_l = Vector3(-0.38, -0.48, -1.4)
			pose_r = pose_l
			lean = Vector3(0.05 + sin(t * 0.5) * 0.02, 0, 0)
			head = Vector3(0.2 + sin(t * 0.35) * 0.05, 0, 0)
		"sway":
			lean = Vector3(0, 0, sin(t * 0.8) * 0.03)
			head = Vector3(sin(t * 0.6) * 0.05, sin(t * 0.45) * 0.3, sin(t * 0.8) * 0.04)
			pose_l = Vector3(0.1, 0.3, -0.85)
			pose_r = Vector3(-0.45 + sin(t * 1.2) * 0.08, -0.15, -1.2 + sin(t * 1.2) * 0.15)
		"lean":
			var cyc := fposmod(t, 10.0)
			var wipe := smoothstep(0.0, 0.5, cyc) * (1.0 - smoothstep(1.8, 2.4, cyc))
			lean = Vector3(0.1 + sin(t * 0.4) * 0.015, 0, 0.04)
			head = Vector3(0.1 - wipe * 0.1, sin(t * 0.3) * 0.15, 0)
			pose_r = Vector3(-0.2, -0.1, -1.0)
			pose_l = REST_POSE.lerp(Vector3(-1.75, 0.2, -2.3), wipe)
			pose_l.x += sin(t * 10.0) * 0.06 * wipe
		"knead":
			var a := sin(t * 3.6)
			pose_l = Vector3(-0.5 + a * 0.12, -0.28, -1.15 + a * 0.2)
			pose_r = Vector3(-0.5 - a * 0.12, -0.28, -1.15 - a * 0.2)
			lean = Vector3(0.1 + a * 0.03, sin(t * 1.8) * 0.04, 0)
			head = Vector3(0.1, 0, sin(t * 1.8) * 0.06)
			if _dough:
				_dough.scale = Vector3(1.0 + a * 0.12, 1.0 - a * 0.18, 1.0 + a * 0.05)
		"fidget":
			var cyc := fposmod(t, 7.0)
			var chin := smoothstep(0.0, 0.6, cyc) * (1.0 - smoothstep(2.4, 3.0, cyc))
			pose_r = Vector3(-0.4 + sin(t * 1.3) * 0.1, -0.2, -1.3 + sin(t * 1.9) * 0.15)
			pose_l = REST_POSE.lerp(Vector3(-1.1, -0.1, -2.3), chin)
			pose_l.z += sin(t * 5.0) * 0.1 * chin
			var dart := 1.0 if sin(t * 0.37) > 0.3 else 0.25
			head = Vector3(sin(t * 0.8) * 0.05, sin(t * 0.9) * 0.45 * dart, 0)
			lean = Vector3(0, 0, sin(t * 0.5) * 0.03)
			if _legs.size() == 2:
				_legs[1].rotation.x = maxf(0.0, sin(t * 6.0)) * 0.14 * smoothstep(-0.2, 0.4, sin(t * 0.3))
		"read":
			pose_l = Vector3(-0.42, -0.32, -1.5)
			pose_r = Vector3(-0.42, -0.32, -1.5)
			var turn := smoothstep(5.5, 6.0, fposmod(t, 8.0)) * (1.0 - smoothstep(6.4, 7.0, fposmod(t, 8.0)))
			pose_r.y += turn * 0.2
			pose_r.z += turn * 0.2
			lean = Vector3(0.14, 0, 0.02)
			head = Vector3(0.28 + sin(t * 0.7) * 0.03, sin(t * 0.5) * 0.08, 0)
		"wipe":
			pose_r = Vector3(-0.5, -0.15, -1.3)
			pose_l = Vector3(-0.5 + sin(t * 5.0) * 0.12, -0.2 + cos(t * 5.0) * 0.1, -1.45)
			lean = Vector3(sin(t * 1.2) * 0.02, sin(t * 0.6) * 0.05, sin(t * 0.7) * 0.02)
			head = Vector3(sin(t * 1.1) * 0.05, sin(t * 0.5) * 0.3, sin(t * 0.9) * 0.05)
		"wring":
			var wr := t * 5.0
			pose_l = Vector3(-0.5 + sin(wr) * 0.07, -0.42 + cos(wr) * 0.06, -1.6)
			pose_r = Vector3(-0.5 - sin(wr) * 0.07, -0.42 - cos(wr) * 0.06, -1.6)
			lean = Vector3(0.14, 0, sin(t * 0.4) * 0.03)
			head = Vector3(0.12, sin(t * 0.7) * 0.4, sin(t * 0.5) * 0.06)
			var cyc := fposmod(t, 13.0)
			if cyc < 1.4:  # a weak cough, hand to mouth
				var fade := 1.0 - cyc / 1.4
				lean.x += sin(cyc * 16.0) * 0.05 * fade
				pose_l = pose_l.lerp(Vector3(-1.5, -0.1, -2.3), minf(cyc * 3.0, 1.0) * fade)
		"still":
			pose_l = Vector3(-0.1, 0.15, -0.45)
			pose_r = Vector3(-0.1, 0.12, -0.2)
			var snap := fposmod(t, 7.0)
			var tilt := 0.0
			if snap > 3.0 and snap < 5.2:
				tilt = 0.32
			head = Vector3(0.03, 0, tilt)
			bob_scale = 0.4

	if _lantern and _lantern.visible:
		pose_l = Vector3(-0.35, 0.15, -0.9)
		_lantern.global_basis = Basis.IDENTITY

	if talking:
		var arm: int = GESTURE_ARM.get(idle, 1)
		var g := sin(t * 2.6)
		var gesture := Vector3(-0.75 + g * 0.2, 0.35 + sin(t * 1.7) * 0.1, -0.9 + g * 0.35)
		if arm == 0 and not (_lantern and _lantern.visible):
			pose_l = gesture
		elif arm == 1:
			pose_r = gesture
		head.x += 0.02 + sin(t * 3.2) * 0.05
		lean.x += sin(t * 1.6) * 0.02

	var k := 1.0 - exp(-9.0 * delta)
	_poses[0] = _poses[0].lerp(pose_l, k)
	_poses[1] = _poses[1].lerp(pose_r, k)
	for i in 2:
		var sg := 1.0 if i == 0 else -1.0
		_shoulders[i].rotation = Vector3(_poses[i].x, 0.0, sg * _poses[i].y)
		_elbows[i].rotation = Vector3(_poses[i].z, 0.0, 0.0)

	_lean = _lean.lerp(lean, k)
	_upper.rotation = _lean
	_upper.scale.y = 1.0 + sin(t * 1.7) * 0.007 * bob_scale

	var gaze := _update_gaze(delta)
	var head_target := Vector3(gaze.x + head.x, gaze.y + head.y, head.z)
	_head_pose = _head_pose.lerp(head_target, 1.0 - exp(-7.0 * delta))
	_head.rotation = _head_pose

	_update_blink(delta)


## Turns the body to face the player when they're close (or talking), and
## the head to follow them from further off. Returns (head pitch, head yaw).
func _update_gaze(delta: float) -> Vector2:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return Vector2.ZERO
	var to := cam.global_position - _head.global_position
	var dist := Vector2(to.x, to.z).length()
	var want := wrapf(atan2(to.x, to.z) - global_rotation.y, -PI, PI)
	var engaged := talking or dist < 5.0
	var target_turn := 0.0
	if engaged:
		target_turn = want + float(spec["gaze_offset"])
	_turn.rotation.y = lerp_angle(_turn.rotation.y, target_turn, 1.0 - exp(-float(spec["turn_speed"]) * delta))

	var head_yaw := 0.0
	var head_pitch := 0.0
	if dist < 11.0:
		var rel := wrapf(want - _turn.rotation.y, -PI, PI)
		var strength := clampf((11.0 - dist) / 4.0, 0.0, 1.0)
		head_yaw = clampf(rel, -1.0, 1.0) * strength
		head_pitch = clampf(-atan2(to.y, maxf(dist, 0.5)), -0.5, 0.5) * strength
	return Vector2(head_pitch, head_yaw)


func _update_blink(delta: float) -> void:
	_blink_timer -= delta
	if _blink_timer <= 0.0:
		_blink_left = 0.13
		_blink_timer = randf_range(2.5, 6.0)
	_blink_left = maxf(_blink_left - delta, 0.0)
	var s := 0.1 if _blink_left > 0.0 else 1.0
	for e in _eyes:
		e.scale.y = s
