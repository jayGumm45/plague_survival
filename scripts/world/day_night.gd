extends Node
## Drives the look of the day/night cycle from GameManager's clock: the
## sun's arc and strength, a dim blue moon, sky/ambient/fog colours, and
## switching the street lamps on after dusk. Pure visuals -- gameplay
## schedules listen to GameManager.period_changed instead.

@export var sun_path: NodePath
@export var environment_path: NodePath

const NIGHT_SKY := Color(0.025, 0.03, 0.06)
const DAY_SKY := Color(0.5, 0.55, 0.6)
const DUSK_SKY := Color(0.6, 0.34, 0.2)
const NIGHT_AMBIENT := Color(0.24, 0.29, 0.48)
const DAY_AMBIENT := Color(0.62, 0.6, 0.58)
const NIGHT_FOG := Color(0.06, 0.07, 0.11)
const DAY_FOG := Color(0.55, 0.56, 0.58)

var _sun: DirectionalLight3D
var _moon: DirectionalLight3D
var _env: Environment
var _lamps_on: int = -1


func _ready() -> void:
	_sun = get_node_or_null(sun_path)
	var world_env: WorldEnvironment = get_node_or_null(environment_path)
	if world_env:
		_env = world_env.environment

	_moon = DirectionalLight3D.new()
	_moon.name = "Moon"
	_moon.light_color = Color(0.55, 0.65, 0.95)
	_moon.rotation_degrees = Vector3(-55, -140, 0)
	_moon.shadow_enabled = false
	add_child(_moon)
	# Deferred so the decor's street lamps exist before we switch them.
	_update.call_deferred()


func _process(_delta: float) -> void:
	_update()


func _update() -> void:
	var h := GameManager.get_hour_of_day()
	# -1 at midnight, 0 at 06:00 / 18:00, +1 at noon.
	var elev := sin((h - 6.0) / 24.0 * TAU)
	var daylight := smoothstep(-0.45, 0.2, elev)
	var dusk := clampf(1.0 - absf(elev) / 0.3, 0.0, 1.0)

	if _sun:
		var elev_deg := rad_to_deg(asin(clampf(elev, -1.0, 1.0)))
		var yaw := 90.0 - (h - 6.0) / 12.0 * 180.0
		_sun.rotation_degrees = Vector3(-maxf(elev_deg, 4.0), yaw, 0.0)
		_sun.light_energy = 0.95 * smoothstep(0.0, 0.25, elev)
		_sun.light_color = Color(1.0, 0.72, 0.5).lerp(Color(0.95, 0.9, 0.82), smoothstep(0.1, 0.5, elev))
		_sun.visible = _sun.light_energy > 0.01

	_moon.light_energy = 0.45 * (1.0 - daylight)
	_moon.visible = _moon.light_energy > 0.01

	if _env:
		var sky := NIGHT_SKY.lerp(DAY_SKY, daylight).lerp(DUSK_SKY, dusk * 0.45)
		_env.background_color = sky
		_env.ambient_light_color = NIGHT_AMBIENT.lerp(DAY_AMBIENT, daylight)
		_env.ambient_light_energy = lerpf(0.8, 0.85, daylight)
		_env.fog_light_color = NIGHT_FOG.lerp(DAY_FOG, daylight).lerp(DUSK_SKY, dusk * 0.3)
		_env.fog_density = lerpf(0.014, 0.006, daylight)

	var lamps := 1 if daylight < 0.55 else 0
	if lamps != _lamps_on:
		_lamps_on = lamps
		for node in get_tree().get_nodes_in_group("night_lights"):
			node.visible = lamps == 1
