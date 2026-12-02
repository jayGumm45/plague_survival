extends CharacterBody3D
## A plague-era rat. It scuttles between spots along the village trails,
## stops to sniff, and bolts when the player gets close. Purely atmosphere:
## it has no collision layer (nothing collides *with* it) but it does bump
## into walls and furniture, so it never runs through them.

const Surf := preload("res://scripts/world/surf.gd")
const Prims := preload("res://scripts/world/prims.gd")

## Where this rat lives and which points it may run to.
var home: Vector3 = Vector3.ZERO
var roam_radius: float = 20.0
var spots: Array = []            # Vector3 destinations (trail points, corners...)

var _state: String = "sniff"
var _timer: float = 1.0
var _target: Vector3 = Vector3.ZERO
var _speed: float = 3.0
var _t: float = 0.0
var _stuck: float = 0.0
var _last_pos: Vector3 = Vector3.ZERO
var _tail: Node3D
var _body: Node3D
var _legs: Array[Node3D] = []
var _head: Node3D


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	_build()
	var cs := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.1
	cs.shape = shape
	cs.position = Vector3(0, 0.1, 0)
	add_child(cs)
	_t = randf() * 10.0
	_timer = randf_range(0.2, 3.0)
	_last_pos = global_position
	rotation.y = randf() * TAU
	scale = Vector3.ONE * 1.35


func _build() -> void:
	var fur := Surf.color(Color(0.27, 0.22, 0.19).lerp(Color(0.42, 0.36, 0.3), randf()), 0.95)
	var pink := Surf.color(Color(0.8, 0.55, 0.55), 0.9)
	_body = Node3D.new()
	add_child(_body)
	Prims.sph(_body, 0.09, fur, Vector3(0, 0.11, 0), Vector3(0.85, 0.75, 1.7))
	_head = Node3D.new()
	_head.position = Vector3(0, 0.12, 0.15)
	_body.add_child(_head)
	Prims.sph(_head, 0.055, fur, Vector3(0, 0, 0.03), Vector3(0.85, 0.85, 1.2))
	Prims.cyl(_head, 0.0, 0.03, 0.09, fur, Vector3(0, -0.005, 0.11), Vector3(90, 0, 0), 6)
	Prims.sph(_head, 0.013, Surf.color(Color(0.05, 0.03, 0.03), 0.4), Vector3(0, -0.005, 0.155))
	for sx in [-1.0, 1.0]:
		Prims.sph(_head, 0.028, pink, Vector3(sx * 0.04, 0.045, -0.005), Vector3(1, 1.1, 0.35))
		Prims.sph(_head, 0.009, Surf.color(Color(0.02, 0.02, 0.02), 0.3), Vector3(sx * 0.03, 0.02, 0.07))
	_tail = Node3D.new()
	_tail.position = Vector3(0, 0.09, -0.15)
	_body.add_child(_tail)
	Prims.cyl(_tail, 0.004, 0.012, 0.22, pink, Vector3(0, 0, -0.11), Vector3(-90, 0, 0), 5)
	for i in 4:
		var leg := Node3D.new()
		leg.position = Vector3((i % 2) * 0.08 - 0.04, 0.045, 0.08 if i < 2 else -0.08)
		_body.add_child(leg)
		Prims.cyl(leg, 0.012, 0.012, 0.07, pink, Vector3(0, -0.02, 0), Vector3.ZERO, 5)
		_legs.append(leg)


func _physics_process(delta: float) -> void:
	_t += delta
	var player_pos := _player_pos()
	var to_player := player_pos - global_position
	to_player.y = 0.0
	var dist := to_player.length()

	if dist < 4.5 and _state != "flee":
		_flee_from(to_player)
	_timer -= delta

	match _state:
		"sniff":
			velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
			_head.rotation.x = sin(_t * 9.0) * 0.12
			_head.rotation.y = sin(_t * 1.7) * 0.5
			if _timer <= 0.0:
				_pick_target()
				_state = "run"
				_speed = randf_range(2.4, 3.6)
		"run", "flee":
			var to := _target - global_position
			to.y = 0.0
			if to.length() < 0.35 or _timer <= 0.0:
				_state = "sniff"
				_timer = randf_range(0.8, 4.0)
			else:
				var dir := to.normalized()
				var sp := _speed * (1.7 if _state == "flee" else 1.0)
				velocity.x = dir.x * sp
				velocity.z = dir.z * sp
				var want := atan2(dir.x, dir.z)
				rotation.y = lerp_angle(rotation.y, want, 1.0 - exp(-14.0 * delta))
				_head.rotation = Vector3.ZERO
			if _state == "flee" and dist > 7.0:
				_state = "run"
	if not is_on_floor():
		velocity.y -= 9.8 * delta
	else:
		velocity.y = 0.0
	move_and_slide()

	# animate: little scampering legs, a bobbing body, a swishing tail
	var moving := Vector2(velocity.x, velocity.z).length()
	var phase := _t * (18.0 if _state != "sniff" else 0.0)
	for i in range(_legs.size()):
		_legs[i].rotation.x = sin(phase + float(i) * PI * 0.5 + float(i % 2) * PI) * 0.8 * clampf(moving, 0.0, 1.0)
	_body.position.y = absf(sin(phase * 0.5)) * 0.012 * clampf(moving, 0.0, 1.0)
	_tail.rotation.y = sin(_t * 5.0) * 0.4
	_tail.rotation.x = 0.35 + sin(_t * 3.0) * 0.1

	# unstick: if we're meant to be running but not getting anywhere, choose again
	if _state != "sniff":
		_stuck += delta
		if _stuck > 0.6:
			if global_position.distance_to(_last_pos) < 0.25:
				_state = "sniff"
				_timer = randf_range(0.2, 1.0)
			_stuck = 0.0
			_last_pos = global_position


func _player_pos() -> Vector3:
	var cam := get_viewport().get_camera_3d()
	return cam.global_position if cam else Vector3(1e6, 0, 1e6)


func _pick_target() -> void:
	var choices: Array = []
	for s in spots:
		var v: Vector3 = s
		if v.distance_to(home) <= roam_radius and v.distance_to(global_position) < 14.0 and v.distance_to(global_position) > 1.5:
			choices.append(v)
	if choices.is_empty():
		var a := randf() * TAU
		_target = home + Vector3(cos(a), 0, sin(a)) * randf_range(1.0, minf(roam_radius, 5.0))
	else:
		_target = choices[randi() % choices.size()] + Vector3(randf_range(-1.0, 1.0), 0, randf_range(-1.0, 1.0))
	_timer = 8.0


func _flee_from(away: Vector3) -> void:
	_state = "flee"
	_speed = 3.2
	var dir := -away.normalized()
	# bolt for the nearest known spot roughly away from the player, else straight away
	var best: Vector3 = global_position + dir * 6.0
	var best_score := -INF
	for s in spots:
		var v: Vector3 = s
		var d := v.distance_to(global_position)
		if d < 2.0 or d > 12.0 or v.distance_to(home) > roam_radius + 4.0:
			continue
		var score := (v - global_position).normalized().dot(dir) * 2.0 - d * 0.05
		if score > best_score:
			best_score = score
			best = v
	_target = best
	_timer = 4.0
