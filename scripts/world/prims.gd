extends RefCounted
## Small helpers for building the village from primitives. Everything takes
## the parent to add to and a position/rotation in the parent's own frame,
## so a building's furniture can be placed in the building's local frame and
## turn with it. Detail meshes don't cast shadows unless asked (interiors are
## walled off from the sun anyway, and it keeps the shadow pass cheap).

const Surf := preload("res://scripts/world/surf.gd")
const FireFx := preload("res://scripts/world/fire_fx.gd")


static func mesh(parent: Node3D, m: Mesh, mat: Material, pos: Vector3 = Vector3.ZERO,
		rot_deg: Vector3 = Vector3.ZERO, shadow: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func box(parent: Node3D, size: Vector3, mat: Material, pos: Vector3 = Vector3.ZERO,
		rot_deg: Vector3 = Vector3.ZERO, shadow: bool = false, solid: bool = false) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	var mi := mesh(parent, b, mat, pos, rot_deg, shadow)
	if solid:
		_collider(mi, BoxShape3D.new(), size)
	return mi


static func cyl(parent: Node3D, top_r: float, bottom_r: float, h: float, mat: Material,
		pos: Vector3 = Vector3.ZERO, rot_deg: Vector3 = Vector3.ZERO, sides: int = 12,
		shadow: bool = false, solid: bool = false) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = top_r
	c.bottom_radius = bottom_r
	c.height = h
	c.radial_segments = sides
	c.rings = 1
	var mi := mesh(parent, c, mat, pos, rot_deg, shadow)
	if solid:
		var shape := CylinderShape3D.new()
		shape.radius = maxf(top_r, bottom_r)
		shape.height = h
		_attach(mi, shape)
	return mi


static func sph(parent: Node3D, r: float, mat: Material, pos: Vector3 = Vector3.ZERO,
		scl: Vector3 = Vector3.ONE, shadow: bool = false) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 12
	s.rings = 6
	var mi := mesh(parent, s, mat, pos, Vector3.ZERO, shadow)
	mi.scale = scl
	return mi


static func capsule(parent: Node3D, r: float, h: float, mat: Material, pos: Vector3 = Vector3.ZERO,
		rot_deg: Vector3 = Vector3.ZERO, shadow: bool = false) -> MeshInstance3D:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = maxf(h, r * 2.0)
	c.radial_segments = 10
	c.rings = 3
	return mesh(parent, c, mat, pos, rot_deg, shadow)


static func torus(parent: Node3D, inner: float, outer: float, mat: Material, pos: Vector3 = Vector3.ZERO,
		rot_deg: Vector3 = Vector3.ZERO, shadow: bool = false) -> MeshInstance3D:
	var t := TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	t.rings = 14
	t.ring_segments = 6
	return mesh(parent, t, mat, pos, rot_deg, shadow)


static func prism(parent: Node3D, size: Vector3, mat: Material, pos: Vector3 = Vector3.ZERO,
		rot_deg: Vector3 = Vector3.ZERO, shadow: bool = false) -> MeshInstance3D:
	var p := PrismMesh.new()
	p.size = size
	return mesh(parent, p, mat, pos, rot_deg, shadow)


## An invisible collider (box) at a position, for furniture the player can't walk through.
static func solid(parent: Node3D, size: Vector3, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation_degrees = rot_deg
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	parent.add_child(body)
	return body


static func _collider(mi: MeshInstance3D, shape: BoxShape3D, size: Vector3) -> void:
	shape.size = size
	_attach(mi, shape)


static func _attach(mi: MeshInstance3D, shape: Shape3D) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	mi.add_child(body)


## A flat quad lying on the floor/ground facing up, centred at pos.
static func floor_quad(parent: Node3D, size: Vector2, mat: Material, pos: Vector3) -> MeshInstance3D:
	var q := PlaneMesh.new()
	q.size = size
	return mesh(parent, q, mat, pos)


const FireShader := preload("res://shaders/fire.gdshader")
static var _shared_fire_noise: NoiseTexture2D
static var _shared_fire_ramp: GradientTexture1D


## One noise texture shared by every flame in the village (generated
## once and cached), so dozens of torches don't each bake their own.
static func _fire_noise() -> NoiseTexture2D:
	if _shared_fire_noise == null:
		var noise := FastNoiseLite.new()
		noise.seed = 1300
		noise.frequency = 0.045
		noise.fractal_octaves = 3
		var tex := NoiseTexture2D.new()
		tex.seamless = true
		tex.width = 64
		tex.height = 64
		tex.noise = noise
		_shared_fire_noise = tex
	return _shared_fire_noise


## The fire's heat gradient -- white-hot core, through yellow and
## orange, to dark red -- shared by every flame.
static func _fire_ramp() -> GradientTexture1D:
	if _shared_fire_ramp == null:
		var grad := Gradient.new()
		grad.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0])
		grad.colors = PackedColorArray([
			Color(1.0, 0.95, 0.6), Color(1.0, 0.65, 0.15),
			Color(0.9, 0.3, 0.08), Color(0.5, 0.08, 0.03),
		])
		var tex := GradientTexture1D.new()
		tex.gradient = grad
		_shared_fire_ramp = tex
	return _shared_fire_ramp


## Three crossed quads (60 degrees apart, visible from both sides) carrying
## the stylized fire shader, so the flame reads from any angle without
## needing to billboard toward the camera every frame.
static func _flame_quads(holder: Node3D, radius: float) -> void:
	var w := radius * 2.4
	var hgt := radius * 7.0
	for i in 3:
		var mat := ShaderMaterial.new()
		mat.shader = FireShader
		mat.set_shader_parameter("noise_tex", _fire_noise())
		mat.set_shader_parameter("ramp_tex", _fire_ramp())
		mat.set_shader_parameter("speed", randf_range(1.1, 1.5))
		mat.set_shader_parameter("distortion", 0.4)
		mat.set_shader_parameter("brightness", 3.2)
		mat.set_shader_parameter("time_offset", randf() * 10.0)
		var qm := QuadMesh.new()
		qm.size = Vector2(w, hgt)
		qm.material = mat
		var quad := MeshInstance3D.new()
		quad.mesh = qm
		quad.position = Vector3(0, hgt * 0.5, 0)
		quad.rotation_degrees = Vector3(0, float(i) * 60.0, 0)
		quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(quad)


## A flickering flame holder: three crossed quads carrying a stylized
## fire shader (a scrolling noise mask that cuts the flame's taper into
## licking tongues, colored by a heat gradient) instead of a static
## colored blob. No light. Used where the flame sits inside something
## already lit, like a decorative hanging lantern. Pass `group` to tag
## the quads for day/night toggling. Returns the holder Node3D (already
## added to `parent`).
static func flame_glow(parent: Node3D, pos: Vector3, radius: float = 0.04, group: String = "") -> Node3D:
	var holder := FireFx.new()
	holder.position = pos
	parent.add_child(holder)
	_flame_quads(holder, radius)
	if group != "":
		for child in holder.get_children():
			child.add_to_group(group)
	return holder


## A flickering flame (see `flame_glow`) with a small warm light that
## flickers along with it. Pass `group` to tag the quads and the light
## for day/night toggling. Returns the holder Node3D.
static func flame(parent: Node3D, pos: Vector3, energy: float = 0.8, light_range: float = 4.0,
		radius: float = 0.04, group: String = "") -> Node3D:
	var holder := flame_glow(parent, pos, radius, group)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.68, 0.36)
	l.light_energy = energy
	l.omni_range = light_range
	l.position = Vector3(0, radius * 2.2, 0)
	holder.add_child(l)
	holder.register_light(l)
	if group != "":
		l.add_to_group(group)
	return holder


## A small open fire with flickering flames, rising sparks and drifting
## smoke -- for hearths, fire pits and braziers where the fire is the
## focal point, not just a light source. Returns the holder Node3D.
static func campfire(parent: Node3D, pos: Vector3, radius: float = 0.17, energy: float = 0.9,
		light_range: float = 5.5, group: String = "") -> Node3D:
	var holder := flame(parent, pos, energy, light_range, radius, group)
	_sparks(holder, Vector3(0, radius * 0.6, 0), radius)
	_smoke(holder, Vector3(0, radius * 3.2, 0), radius)
	return holder


## Small bright embers that pop up out of the fire and fade as they rise.
static func _sparks(parent: Node3D, pos: Vector3, radius: float) -> void:
	var p := GPUParticles3D.new()
	p.position = pos
	p.amount = 16
	p.lifetime = 1.3
	p.randomness = 0.6
	p.local_coords = true
	p.draw_order = GPUParticles3D.DRAW_ORDER_LIFETIME

	var draw := SphereMesh.new()
	draw.radius = radius * 0.06
	draw.height = radius * 0.12
	draw.radial_segments = 6
	draw.rings = 3
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.6, 0.2)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.55, 0.15)
	mat.emission_energy_multiplier = 4.5
	draw.material = mat
	p.draw_pass_1 = draw

	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 28.0
	pm.initial_velocity_min = radius * 4.0
	pm.initial_velocity_max = radius * 8.0
	pm.gravity = Vector3(0, 0.8, 0)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 1.4
	pm.turbulence_noise_scale = 2.5
	pm.turbulence_noise_speed = Vector3(0.3, 0.6, 0.3)
	pm.scale_min = 0.5
	pm.scale_max = 1.4
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	ramp.colors = PackedColorArray([Color(1.0, 0.9, 0.5, 1.0), Color(1.0, 0.5, 0.15, 0.85), Color(0.5, 0.15, 0.05, 0.0)])
	var ramp_tex := GradientTexture1D.new()
	ramp_tex.gradient = ramp
	pm.color_ramp = ramp_tex
	var scale_curve := Curve.new()
	scale_curve.add_point(Vector2(0, 1.0))
	scale_curve.add_point(Vector2(1, 0.15))
	var scale_tex := CurveTexture.new()
	scale_tex.curve = scale_curve
	pm.scale_curve = scale_tex
	p.process_material = pm
	parent.add_child(p)


## Soft grey smoke that drifts upward, swells and fades out above the fire.
static func _smoke(parent: Node3D, pos: Vector3, radius: float) -> void:
	var p := GPUParticles3D.new()
	p.position = pos
	p.amount = 7
	p.lifetime = 3.2
	p.randomness = 0.6
	p.local_coords = true
	p.draw_order = GPUParticles3D.DRAW_ORDER_LIFETIME

	var draw := SphereMesh.new()
	draw.radius = radius * 0.6
	draw.height = radius * 1.2
	draw.radial_segments = 8
	draw.rings = 4
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.4, 0.39, 0.37, 0.4)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.disable_receive_shadows = true
	draw.material = mat
	p.draw_pass_1 = draw

	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 18.0
	pm.initial_velocity_min = radius * 0.8
	pm.initial_velocity_max = radius * 1.8
	pm.gravity = Vector3(0, 0.2, 0)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.7
	pm.turbulence_noise_scale = 1.3
	pm.turbulence_noise_speed = Vector3(0.15, 0.25, 0.15)
	pm.scale_min = 0.6
	pm.scale_max = 1.2
	var scale_curve := Curve.new()
	scale_curve.add_point(Vector2(0, 0.4))
	scale_curve.add_point(Vector2(1, 2.0))
	var scale_tex := CurveTexture.new()
	scale_tex.curve = scale_curve
	pm.scale_curve = scale_tex
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	ramp.colors = PackedColorArray([Color(0.3, 0.29, 0.27, 0.0), Color(0.42, 0.41, 0.39, 0.45), Color(0.5, 0.5, 0.5, 0.0)])
	var ramp_tex := GradientTexture1D.new()
	ramp_tex.gradient = ramp
	pm.color_ramp = ramp_tex
	p.process_material = pm
	parent.add_child(p)


## A tiny stylised flower on a short stem -- four flattened "petal" blades
## fanned out around a small contrasting centre, instead of a bare coloured
## dot. Used for window boxes and garden beds.
static func flower(parent: Node3D, pos: Vector3, petal_color: Color, head_r: float = 0.05,
		stem_h: float = 0.12) -> void:
	cyl(parent, 0.01, 0.015, stem_h, Surf.color(Color(0.25, 0.4, 0.18), 0.9), pos + Vector3(0, stem_h * 0.5, 0))
	var head := pos + Vector3(0, stem_h, 0)
	var petal_mat := Surf.color(petal_color, 0.75)
	for k in 4:
		var ang := deg_to_rad(45.0 + k * 90.0)
		box(parent, Vector3(head_r * 1.7, head_r * 0.35, head_r * 0.9), petal_mat,
				head + Vector3(cos(ang) * head_r * 0.55, 0, sin(ang) * head_r * 0.55),
				Vector3(0, rad_to_deg(ang), 0))
	sph(parent, head_r * 0.4, Surf.color(Color(0.92, 0.78, 0.25), 0.6),
			head + Vector3(0, head_r * 0.15, 0), Vector3(1.0, 0.6, 1.0))
