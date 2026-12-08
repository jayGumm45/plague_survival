extends Node
## Drives the look of the day/night cycle from GameManager's clock: a
## procedural sky (shaders/sky.gdshader) with a moving sun, sunrise and
## sunset glow, moon and stars; the sun and moon lights; ambient and fog
## colours; and switching the street lamps on after dusk. Pure visuals --
## gameplay schedules listen to GameManager.period_changed instead.

@export var sun_path: NodePath
@export var environment_path: NodePath
## Turns the whole sky around the village. At 50 the sun comes up ahead and
## to the right of where the player spawns, so the opening sunrise is seen.
@export var sky_rotation_deg: float = 50.0

const SKY_SHADER := preload("res://shaders/sky.gdshader")
const SUN_MAX_ELEVATION := 62.0
const MOON_MAX_ELEVATION := 55.0
## > 1 makes the sun linger near the horizon, stretching sunrise and sunset.
const ARC_SHAPE := 1.5

## Sky colours keyed by the sun's elevation in degrees. Sampled with
## linear blending between neighbouring keys.
const SKY_KEYS := [
	{"elev": -30.0, "zenith": Color(0.012, 0.016, 0.04), "horizon": Color(0.05, 0.06, 0.1),
		"glow": Color(0.1, 0.08, 0.15), "glow_amt": 0.0, "ambient": Color(0.24, 0.29, 0.48)},
	{"elev": -12.0, "zenith": Color(0.03, 0.04, 0.1), "horizon": Color(0.09, 0.09, 0.17),
		"glow": Color(0.3, 0.15, 0.3), "glow_amt": 0.3, "ambient": Color(0.24, 0.29, 0.48)},
	{"elev": -5.0, "zenith": Color(0.1, 0.13, 0.28), "horizon": Color(0.45, 0.3, 0.38),
		"glow": Color(0.85, 0.38, 0.3), "glow_amt": 0.7, "ambient": Color(0.36, 0.33, 0.48)},
	{"elev": 0.0, "zenith": Color(0.2, 0.27, 0.48), "horizon": Color(0.85, 0.55, 0.38),
		"glow": Color(1.0, 0.45, 0.18), "glow_amt": 0.95, "ambient": Color(0.55, 0.45, 0.45)},
	{"elev": 6.0, "zenith": Color(0.26, 0.38, 0.62), "horizon": Color(0.92, 0.7, 0.5),
		"glow": Color(1.0, 0.62, 0.3), "glow_amt": 0.6, "ambient": Color(0.7, 0.58, 0.5)},
	{"elev": 15.0, "zenith": Color(0.3, 0.45, 0.7), "horizon": Color(0.75, 0.75, 0.72),
		"glow": Color(1.0, 0.8, 0.55), "glow_amt": 0.15, "ambient": Color(0.64, 0.6, 0.56)},
	{"elev": 30.0, "zenith": Color(0.3, 0.46, 0.72), "horizon": Color(0.68, 0.73, 0.78),
		"glow": Color(1.0, 0.9, 0.7), "glow_amt": 0.0, "ambient": Color(0.62, 0.6, 0.58)},
]

var _sun: DirectionalLight3D
var _moon: DirectionalLight3D
var _env: Environment
var _sky_mat: ShaderMaterial
var _lamps_on: int = -1


func _ready() -> void:
	_sun = get_node_or_null(sun_path)
	var world_env: WorldEnvironment = get_node_or_null(environment_path)
	if world_env:
		_env = world_env.environment

	_moon = DirectionalLight3D.new()
	_moon.name = "Moon"
	_moon.light_color = Color(0.55, 0.65, 0.95)
	_moon.shadow_enabled = false
	add_child(_moon)

	if _env:
		_sky_mat = ShaderMaterial.new()
		_sky_mat.shader = SKY_SHADER
		var sky := Sky.new()
		sky.sky_material = _sky_mat
		sky.radiance_size = Sky.RADIANCE_SIZE_64
		sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
		_env.background_mode = Environment.BG_SKY
		_env.sky = sky
		# Fog colour is matched to the horizon instead, so the sky itself
		# (stars especially) stays clear.
		_env.fog_sky_affect = 0.0
	# Deferred so the decor's street lamps exist before we switch them.
	_update.call_deferred()


func _process(_delta: float) -> void:
	_update()


## Direction *towards* a body at the given elevation and yaw (degrees),
## with the whole sky turned by sky_rotation_deg. Yaw 90 = rising point,
## 0 = highest point, -90 = setting point.
func _sky_dir(elev_deg: float, yaw_deg: float) -> Vector3:
	var e := deg_to_rad(elev_deg)
	var a := deg_to_rad(yaw_deg + sky_rotation_deg)
	return Vector3(cos(e) * sin(a), sin(e), cos(e) * cos(a))


func _arc_height(progress: float) -> float:
	return pow(sin(progress * PI), ARC_SHAPE)


func _sample_sky(elev: float) -> Dictionary:
	if elev <= SKY_KEYS[0].elev:
		return SKY_KEYS[0]
	for i in range(1, SKY_KEYS.size()):
		var b: Dictionary = SKY_KEYS[i]
		if elev <= b.elev:
			var a: Dictionary = SKY_KEYS[i - 1]
			var t: float = (elev - a.elev) / (b.elev - a.elev)
			var out := {}
			for key in a:
				out[key] = lerp(a[key], b[key], t)
			return out
	return SKY_KEYS[-1]


func _aim_light(light: DirectionalLight3D, to_body: Vector3) -> void:
	light.basis = Basis.looking_at(-to_body, Vector3.UP)


func _update() -> void:
	var arc := GameManager.get_sky_arc()
	var p: float = arc.progress
	var sun_elev: float
	var sun_yaw: float
	var moon_elev: float
	var moon_yaw: float
	if arc.is_sun:
		sun_elev = SUN_MAX_ELEVATION * _arc_height(p)
		sun_yaw = 90.0 - p * 180.0
		moon_elev = -MOON_MAX_ELEVATION * _arc_height(p)
		moon_yaw = -90.0 - p * 180.0
	else:
		sun_elev = -SUN_MAX_ELEVATION * _arc_height(p)
		sun_yaw = -90.0 - p * 180.0
		moon_elev = MOON_MAX_ELEVATION * _arc_height(p)
		moon_yaw = 90.0 - p * 180.0

	var sun_dir := _sky_dir(sun_elev, sun_yaw)
	var moon_dir := _sky_dir(moon_elev, moon_yaw)
	var daylight := smoothstep(-12.0, 6.0, sun_elev)
	var look := _sample_sky(sun_elev)
	var low_sun := 1.0 - smoothstep(0.0, 20.0, sun_elev)
	var sun_tint := Color(0.95, 0.9, 0.82).lerp(Color(1.0, 0.55, 0.28), low_sun)

	if _sun:
		# The light never drops below a few degrees, so shadows stay sane
		# while the visible disc sits right on the horizon.
		_aim_light(_sun, _sky_dir(maxf(sun_elev, 5.0), sun_yaw))
		_sun.light_energy = 0.95 * smoothstep(-2.0, 8.0, sun_elev)
		_sun.light_color = sun_tint
		_sun.visible = _sun.light_energy > 0.01

	_aim_light(_moon, _sky_dir(maxf(moon_elev, 20.0), moon_yaw))
	_moon.light_energy = 0.45 * (1.0 - daylight)
	_moon.visible = _moon.light_energy > 0.01

	if _sky_mat:
		_sky_mat.set_shader_parameter("sun_dir", sun_dir)
		_sky_mat.set_shader_parameter("moon_dir", moon_dir)
		_sky_mat.set_shader_parameter("zenith_color", look.zenith)
		_sky_mat.set_shader_parameter("horizon_color", look.horizon)
		_sky_mat.set_shader_parameter("ground_color", look.horizon.darkened(0.35))
		_sky_mat.set_shader_parameter("glow_color", look.glow)
		_sky_mat.set_shader_parameter("glow_strength", look.glow_amt)
		_sky_mat.set_shader_parameter("sun_color", sun_tint)
		_sky_mat.set_shader_parameter("sun_strength", smoothstep(-3.0, 0.5, sun_elev))
		_sky_mat.set_shader_parameter("moon_strength", smoothstep(-3.0, 3.0, moon_elev))
		_sky_mat.set_shader_parameter("star_strength", 1.0 - smoothstep(-14.0, -4.0, sun_elev))
		_sky_mat.set_shader_parameter("star_time", Time.get_ticks_msec() / 1000.0)

	if _env:
		_env.ambient_light_color = look.ambient
		_env.ambient_light_energy = lerpf(0.8, 0.85, daylight)
		_env.fog_light_color = look.horizon.lerp(look.glow, look.glow_amt * 0.25)
		_env.fog_density = lerpf(0.014, 0.006, daylight)
		# A low mist that hugs the ground, thickening once the lamps are lit
		# -- cheap atmosphere (height fog on the existing Environment, no
		# extra nodes) that reads as plague-night damp rather than haze.
		_env.fog_height = 1.1
		_env.fog_height_density = lerpf(1.8, 0.1, daylight)

	var lamps := 1 if sun_elev < -3.0 else 0
	if lamps != _lamps_on:
		_lamps_on = lamps
		for node in get_tree().get_nodes_in_group("night_lights"):
			node.visible = lamps == 1
