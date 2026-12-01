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

const GRAVITY: float = 9.8

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D

var _current_interactable: Node = null

var _last_forward_tap_ms: int = -100000
var _double_tap_sprint: bool = false
var _air_speed: float = 0.0  # > 0 while airborne from a boosted jump
var _base_fov: float = 75.0


var _lantern: OmniLight3D


func _ready() -> void:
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


func _unhandled_input(event: InputEvent) -> void:
	if GameManager.input_locked:
		return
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
	_update_interact_prompt()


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
