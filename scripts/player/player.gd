extends CharacterBody3D
## First-person player controller: WASD movement, mouse look, jump, sprint,
## and a forward interaction ray used to talk to NPCs and pick up clues.

@export var walk_speed: float = 3.2
@export var sprint_speed: float = 5.6
@export var jump_velocity: float = 4.5
@export var mouse_sensitivity: float = 0.0025
@export var interact_range: float = 2.5
## Two presses of forward within this window (seconds) starts a sprint that
## lasts until forward is released.
@export var double_tap_window: float = 0.3
## Jumping while moving launches the player forward at this multiple of
## their current ground speed, held until they land.
@export var jump_speed_boost: float = 1.4
## Extra field of view while moving fast, so the speed-up is felt.
@export var sprint_fov_bonus: float = 8.0
## Swimming speed (slower than walking) and vertical kick speed once
## submerged in a level's water -- see `enter_water`/`exit_water`.
@export var swim_speed: float = 2.0
@export var swim_vertical_speed: float = 1.6

const GRAVITY: float = 9.8

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D

var _current_interactable: Node = null

var _last_forward_tap_ms: int = -100000
var _double_tap_sprint: bool = false
var _air_speed: float = 0.0  # > 0 while airborne from a boosted jump
var _base_fov: float = 75.0
## Ground covered since the last footfall.
var _stride: float = 0.0
var _was_airborne: bool = false
# Conversation framing: while `_focused`, the view eases onto `_focus_point`.
var _focused: bool = false
var _focus_point: Vector3
var _pitch_before: float = 0.0
var _restoring: float = 0.0

const TALK_FOV: float = 52.0
## The speaker's face sits this far above the middle of the screen (radians),
## clear of the dialogue box.
const TALK_FRAMING: float = 0.25


var _lantern: OmniLight3D

## Anything below this is under the world; the sea floor is well above it.
const FALL_LIMIT: float = -8.0
## Last place the player stood on solid ground, to return to after a fall.
var _safe_position: Vector3

## True while standing inside a level's water Area3D (set by `enter_water`/
## `exit_water`, called from that zone -- see `messina_harbor.gd`). Swapped
## in by whichever level has open water; on levels without any, this never
## becomes true and movement is unaffected.
var _in_water: bool = false
static var _underwater_env: Environment

## Occasional unsettling glance down at the player's own sore-marked
## forearm (a view-model mesh attached to the camera -- see
## `_build_arm_mesh`). No camera sway/jolt is used elsewhere any more
## (it was nauseating); this is the one deliberate, brief camera-down beat.
var _arm_mesh: MeshInstance3D
## Counts down (seconds) to the next glance; reset with some randomness
## after each one, shorter while fever is high.
var _arm_timer: float = 0.0
## True while a glance is playing; `_arm_t` is seconds into it.
var _arm_active: bool = false
var _arm_t: float = 0.0
const _ARM_GLANCE_DURATION: float = 2.2
const _ARM_TILT: float = 18.0  # degrees the camera pitches down at full glance


func _ready() -> void:
	_safe_position = global_position
	add_to_group("player")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_base_fov = camera.fov
	# A hand lantern that lights itself after dark, so the night is
	# explorable rather than pitch black.
	_lantern = OmniLight3D.new()
	_lantern.light_color = Color(1.0, 0.72, 0.42)
	_lantern.light_energy = 1.1
	_lantern.omni_range = 9.0
	_lantern.shadow_enabled = false
	_lantern.position = Vector3(0.3, -0.35, -0.2)
	camera.add_child(_lantern)
	_lantern.visible = GameManager.is_night()
	GameManager.period_changed.connect(func(is_night: bool): _lantern.visible = is_night)
	# Re-render the interact prompt when stamina changes (cost hint / exhausted).
	GameManager.stamina_changed.connect(func(_v: float, _m: float): _current_interactable = null)
	_build_arm_mesh()
	_arm_timer = randf_range(45.0, 90.0)
	AudioManager.coughed.connect(func():
		# A cough is a plausible moment to glance down at yourself, but
		# shouldn't guarantee it every time -- that would feel gimmicky.
		if not _arm_active and randf() < 0.35:
			_arm_timer = minf(_arm_timer, randf_range(2.5, 6.0))
	)


## Builds a simple camera-locked view-model forearm: a skin-toned capsule
## with a few small dark, blotchy "sore" spheres fused onto it. Stays a
## child of the camera so it moves with the head but never the aim ray.
## Hidden until `_update_arm_glance` reveals it.
func _build_arm_mesh() -> void:
	_arm_mesh = MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.055
	capsule.height = 0.55
	_arm_mesh.mesh = capsule
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(0.68, 0.53, 0.44)
	skin.roughness = 0.95
	_arm_mesh.material_override = skin
	_arm_mesh.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	_arm_mesh.position = Vector3(0.12, -0.75, -0.35)
	_arm_mesh.visible = false
	camera.add_child(_arm_mesh)
	for i in range(4):
		var sore := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.026 + randf() * 0.016
		sphere.height = sphere.radius * 2.0
		sore.mesh = sphere
		var sore_mat := StandardMaterial3D.new()
		sore_mat.albedo_color = Color(0.22, 0.07, 0.08).lerp(Color(0.08, 0.04, 0.05), randf())
		sore_mat.roughness = 1.0
		sore.material_override = sore_mat
		sore.position = Vector3(randf_range(-0.2, 0.2), randf_range(-0.03, 0.03), randf_range(-0.05, 0.05))
		_arm_mesh.add_child(sore)


## Eases the view in on a speaker's face.
func focus_on(point: Vector3) -> void:
	if not _focused:
		_pitch_before = head.rotation.x
	_focused = true
	_focus_point = point
	velocity = Vector3.ZERO


## Lets the view go again: zoom out and return to the old eye line.
func clear_focus() -> void:
	if _focused:
		_focused = false
		_restoring = 0.6


func _update_focus(delta: float) -> void:
	var k := 1.0 - exp(-6.0 * delta)
	if _focused:
		var to := _focus_point - head.global_position
		var flat := Vector2(to.x, to.z).length()
		rotation.y = lerp_angle(rotation.y, atan2(-to.x, -to.z), k)
		head.rotation.x = lerpf(head.rotation.x, clampf(atan2(to.y, flat) - TALK_FRAMING, -1.2, 1.2), k)
		camera.fov = lerpf(camera.fov, TALK_FOV, k)
	elif _restoring > 0.0:
		_restoring -= delta
		head.rotation.x = lerpf(head.rotation.x, _pitch_before, k)
		camera.fov = lerpf(camera.fov, _base_fov, k)


## Footfalls paced by distance walked, voiced by the ground underfoot.
func _update_footsteps(delta: float) -> void:
	if not is_on_floor():
		_was_airborne = true
		return
	var speed := Vector2(velocity.x, velocity.z).length()
	if _was_airborne:
		_was_airborne = false
		_footfall(3.0)
		return
	if speed < 0.5:
		_stride = 0.6  # so the first step lands soon after setting off
		return
	_stride += speed * delta
	if _stride >= (1.15 if speed > walk_speed + 0.5 else 0.85):
		_stride = 0.0
		_footfall(2.0 if speed > walk_speed + 0.5 else 0.0)


func _footfall(extra_db: float) -> void:
	var decor := get_tree().get_first_node_in_group("village_decor")
	var surface: String = decor.surface_at(global_position) if decor else "dirt"
	AudioManager.step(surface, extra_db)


func _process(delta: float) -> void:
	_update_focus(delta)
	_update_arm_glance(delta)


## Periodically (roughly every 30-90s, sooner as fever climbs or right
## after a cough) pitches the camera down for a couple of seconds and
## raises the sore-marked forearm into view, like the character glancing
## down at themselves, then eases back up. Deliberately rare and brief --
## this replaces the old constant sway/jolt, which was nauseating.
func _update_arm_glance(delta: float) -> void:
	if _arm_active:
		_arm_t += delta
		var hold_end := _ARM_GLANCE_DURATION - 0.5
		var w: float
		if _arm_t < 0.5:
			w = _arm_t / 0.5
		elif _arm_t < hold_end:
			w = 1.0
		elif _arm_t < _ARM_GLANCE_DURATION:
			w = (_ARM_GLANCE_DURATION - _arm_t) / 0.5
		else:
			w = 0.0
		w = clampf(w, 0.0, 1.0)
		var eased := w * w * (3.0 - 2.0 * w)  # smoothstep, so it isn't a linear snap
		camera.rotation.x = -deg_to_rad(_ARM_TILT) * eased
		_arm_mesh.position.y = lerpf(-0.75, -0.42, eased)
		_arm_mesh.visible = eased > 0.01
		if _arm_t >= _ARM_GLANCE_DURATION:
			_arm_active = false
			_arm_t = 0.0
			camera.rotation.x = 0.0
			_arm_mesh.visible = false
			var fever := GameManager.get_fever()
			_arm_timer = randf_range(30.0, 90.0) * clampf(1.0 - fever * 0.5, 0.35, 1.0)
	else:
		_arm_timer -= delta
		var can_trigger := not _focused and not GameManager.input_locked \
			and GameManager.state == GameManager.State.PLAYING
		if _arm_timer <= 0.0 and can_trigger:
			_arm_active = true
			_arm_t = 0.0


func _unhandled_input(event: InputEvent) -> void:
	if GameManager.input_locked:
		return
	_restoring = 0.0  # the player has the reins again
	if event is InputEventMouseMotion:
		rotate_y(-event.relative.x * mouse_sensitivity)
		head.rotate_x(-event.relative.y * mouse_sensitivity)
		head.rotation.x = clampf(head.rotation.x, deg_to_rad(-85), deg_to_rad(85))
	if event.is_action_pressed("move_forward") and not event.is_echo():
		var now := Time.get_ticks_msec()
		if now - _last_forward_tap_ms <= int(double_tap_window * 1000.0):
			_double_tap_sprint = true
			_last_forward_tap_ms = -100000  # a third tap shouldn't re-trigger
		else:
			_last_forward_tap_ms = now
	if event.is_action_pressed("interact"):
		_try_interact()


func _physics_process(delta: float) -> void:
	if GameManager.input_locked:
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		return

	if _in_water:
		_swim_physics(delta)
	else:
		_land_physics(delta)
	_guard_against_falling()
	_update_interact_prompt()


func _land_physics(delta: float) -> void:
	# Double-tap sprint lasts only while forward stays held.
	if _double_tap_sprint and not Input.is_action_pressed("move_forward"):
		_double_tap_sprint = false

	if is_on_floor():
		_air_speed = 0.0
	else:
		velocity.y -= GRAVITY * delta

	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()
	var sprinting := Input.is_action_pressed("sprint") or _double_tap_sprint
	var speed := sprint_speed if sprinting else walk_speed

	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity
		if direction:
			_air_speed = speed * jump_speed_boost
	if _air_speed > 0.0:
		speed = _air_speed

	var fast := direction != Vector3.ZERO and (sprinting or _air_speed > 0.0)
	var target_fov := _base_fov + (sprint_fov_bonus if fast else 0.0)
	camera.fov = lerpf(camera.fov, target_fov, clampf(8.0 * delta, 0.0, 1.0))

	if direction:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	else:
		velocity.x = move_toward(velocity.x, 0.0, speed)
		velocity.z = move_toward(velocity.z, 0.0, speed)

	move_and_slide()
	_update_footsteps(delta)


## A safety net in case anything ever slips through the world.
func _guard_against_falling() -> void:
	if global_position.y < FALL_LIMIT:
		global_position = _safe_position + Vector3.UP * 0.2
		velocity = Vector3.ZERO
	elif is_on_floor() and global_position.y > -0.5:
		_safe_position = global_position


## Full-3D swimming: no gravity, no fall damage/landing logic, slower than
## walking. Forward/back follow where the player is looking (so looking
## down and swimming "forward" dives), left/right stay level; jump/sprint
## (there's no dedicated up/down input mapped) give an extra vertical kick
## to surface or dive.
func _swim_physics(delta: float) -> void:
	_air_speed = 0.0
	_was_airborne = false
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var look_basis := head.global_transform.basis
	var move := look_basis.x * input_dir.x + (-look_basis.z) * input_dir.y
	if move.length() > 0.001:
		move = move.normalized()
	var vertical := 0.0
	if Input.is_action_pressed("jump"):
		vertical += 1.0
	if Input.is_action_pressed("sprint"):
		vertical -= 1.0
	var target_vel := move * swim_speed + Vector3.UP * vertical * swim_vertical_speed
	velocity = velocity.lerp(target_vel, clampf(6.0 * delta, 0.0, 1.0))
	camera.fov = lerpf(camera.fov, _base_fov, clampf(8.0 * delta, 0.0, 1.0))
	move_and_slide()


## Called by a level's water Area3D (see `messina_harbor.gd`) when the
## player's body enters it: switches to swim movement and tints the view.
func enter_water() -> void:
	if _in_water:
		return
	_in_water = true
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	camera.environment = _get_underwater_environment()


## Called by a level's water Area3D when the player's body leaves it:
## back to normal on-land movement and the ordinary view.
func exit_water() -> void:
	if not _in_water:
		return
	_in_water = false
	motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED
	camera.environment = null


## A murky teal tint and heavier fog, applied only as this camera's own
## environment override so it never touches the level's shared
## WorldEnvironment (which the day/night system keeps adjusting).
static func _get_underwater_environment() -> Environment:
	if _underwater_env == null:
		var env := Environment.new()
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color(0.04, 0.16, 0.2)
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.12, 0.32, 0.38)
		env.ambient_light_energy = 0.9
		env.fog_enabled = true
		env.fog_light_color = Color(0.08, 0.28, 0.34)
		env.fog_density = 0.09
		_underwater_env = env
	return _underwater_env


func _update_interact_prompt() -> void:
	var target := _get_interactable()
	if target == _current_interactable:
		return
	_current_interactable = target
	if target and target.has_method("get_interact_prompt"):
		UIManager.set_interact_prompt(_prompt_with_cost(target))
	elif target:
		UIManager.set_interact_prompt("Interact")
	else:
		UIManager.set_interact_prompt("")


## "Talk to Hal  (-8 stamina)", or a warning when the player can't afford it.
func _prompt_with_cost(target: Node) -> String:
	var prompt: String = target.get_interact_prompt()
	if prompt == "" or not target.has_method("get_stamina_cost"):
		return prompt
	var cost: float = target.get_stamina_cost()
	if cost <= 0.0:
		return prompt
	if not GameManager.can_afford(cost):
		return "%s  (too exhausted -- rest first)" % prompt
	return "%s  (-%d stamina)" % [prompt, roundi(cost)]


func _try_interact() -> void:
	var target := _get_interactable()
	if target and target.has_method("interact"):
		target.interact(self)


func _get_interactable() -> Node:
	var from := camera.global_position
	var to := from - camera.global_transform.basis.z * interact_range
	var space_state := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [self]
	var result := space_state.intersect_ray(query)
	if result.is_empty():
		return null
	var collider = result.get("collider")
	if collider and collider.is_in_group("interactable"):
		return collider
	return null
