extends RefCounted
## Oppressive weather for "The Port of Messina, 1347": steady grey rain
## over the whole town plus a slow drifting ground mist. Purely additive
## GPUParticles3D nodes parented under the level's own Decor node -- they
## touch nothing shared (day_night.gd, the other levels' scenes), just this
## level's own scene tree, on top of the WorldEnvironment's new volumetric
## fog and desaturating colour adjustment (see Village_Hard.tscn).

const Surf := preload("res://scripts/world/surf.gd")


## Steady rain over the whole playable town: thin falling streaks, cheap
## enough to run continuously (a few hundred quads, no shadows, no collision).
static func rain(parent: Node3D) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = "Rain"
	p.amount = 260
	p.lifetime = 1.8
	p.preprocess = 1.8
	p.visibility_aabb = AABB(Vector3(-80, -4, -70), Vector3(160, 36, 170))

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.75, 0.8, 0.86, 0.35)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED

	var quad := QuadMesh.new()
	quad.size = Vector2(0.025, 0.55)
	quad.material = mat
	p.draw_pass_1 = quad
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, -1, 0)
	pm.spread = 2.0
	pm.initial_velocity_min = 15.0
	pm.initial_velocity_max = 19.0
	pm.gravity = Vector3.ZERO
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(70.0, 0.5, 85.0)
	pm.damping_min = 0.0
	pm.damping_max = 0.0
	p.process_material = pm

	p.position = Vector3(-2, 24, 10)
	parent.add_child(p)
	return p


## A low, slow-drifting ground mist -- soft grey billboards hugging the
## streets, independent of (and thicker-reading on top of) the volumetric
## fog on the WorldEnvironment. Few enough particles to stay cheap.
static func ground_fog(parent: Node3D) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = "GroundFog"
	p.amount = 36
	p.lifetime = 14.0
	p.preprocess = 14.0
	p.visibility_aabb = AABB(Vector3(-80, -2, -70), Vector3(160, 10, 170))

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.55, 0.57, 0.58, 0.1)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var quad := QuadMesh.new()
	quad.size = Vector2(9.0, 9.0)
	quad.material = mat
	p.draw_pass_1 = quad
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(1, 0, 0.3)
	pm.spread = 25.0
	pm.initial_velocity_min = 0.3
	pm.initial_velocity_max = 0.9
	pm.gravity = Vector3.ZERO
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(70.0, 0.6, 85.0)
	pm.scale_min = 0.6
	pm.scale_max = 1.6
	p.process_material = pm

	p.position = Vector3(-2, 1.0, 10)
	parent.add_child(p)
	return p
